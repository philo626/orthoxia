import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../firebase_options.dart';
import 'notification_service.dart';

/// Top-level background FCM handler invoked by Android/iOS when a push arrives
/// while the phone is LOCKED or the app is terminated/in background.
/// NOTE: Notification payloads from FCM HTTP v1 are already shown directly by
/// Android OS on the lock screen via `orthodoxia_queue_updates` / `orthodoxia_priest_service`.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    }
    // If a data-only push ever arrives in the background, raise a strictly
    // privacy-safe local lock-screen alert with ZERO personal names or notes.
    if (message.notification == null && message.data.isNotEmpty) {
      final type = '${message.data['type'] ?? ''}';
      if (type == 'priest_attendance' || type == 'priest_altar_request') {
        await NotificationService().showPrivacySafePriestAlert(
          isCancellation: message.data['event'] == 'cancelled',
        );
      } else {
        await NotificationService().showPrivacySafeQueueAlert(
          sessionId: '${message.data['sessionId'] ?? 'bg'}',
        );
      }
    }
  } catch (_) {}
}

/// Real Firebase Cloud Messaging (FCM) Service for BOTH Priests (أبونا) AND
/// Congregation Members (الشعب) — guarantees locked-screen & killed-app push delivery!
///
/// Privacy Guarantees:
/// - Saves ONLY the opaque device FCM token under `users/{uid}/push_tokens/{docId}`.
/// - Lock-screen payloads NEVER carry names, confession notes, or personal details.
/// - Linked father broadcast topic uses a one-way opaque hash (`father_<hex>`).
class FcmPushService {
  static final FcmPushService _instance = FcmPushService._internal();
  factory FcmPushService() => _instance;
  FcmPushService._internal();

  static const String _linkedTopicPrefKey = 'fcm_linked_father_topic_v1';
  static const String _lastTokenDocIdPrefKey = 'fcm_last_token_doc_id_v1';

  bool _initialized = false;
  StreamSubscription<String>? _tokenSub;
  StreamSubscription<RemoteMessage>? _msgSub;

  /// Pure deterministic opaque topic name shared identically with `vercel-api/api/queue-push.js`.
  /// Never exposes raw UID or priest name in FCM topics.
  static String priestBroadcastTopic(String priestUid) {
    final clean = priestUid.trim();
    if (clean.isEmpty) return '';
    int h1 = 0x811c9dc5;
    int h2 = 0x9e3779b9;
    for (int i = 0; i < clean.length; i++) {
      final c = clean.codeUnitAt(i);
      h1 ^= c;
      h1 = (h1 * 0x01000193) & 0xFFFFFFFF;
      h2 ^= (c + i * 31) & 0xFF;
      h2 = (h2 * 0x01000193) & 0xFFFFFFFF;
    }
    final hex1 = h1.toUnsigned(32).toRadixString(16).padLeft(8, '0');
    final hex2 = h2.toUnsigned(32).toRadixString(16).padLeft(8, '0');
    return 'father_$hex1$hex2';
  }

  /// Safe deterministic Firestore doc ID for a device FCM token.
  static String tokenDocId(String token) {
    int h1 = 0x811c9dc5;
    for (int i = 0; i < token.length; i++) {
      h1 ^= token.codeUnitAt(i);
      h1 = (h1 * 0x01000193) & 0xFFFFFFFF;
    }
    return 'dev_${h1.toUnsigned(32).toRadixString(16).padLeft(8, '0')}';
  }

  Future<void> initSafely() async {
    if (_initialized || kIsWeb) return;
    try {
      if (Firebase.apps.isEmpty) return;

      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      final messaging = FirebaseMessaging.instance;
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // Request notification permission on Android 13+ & iOS
      try {
        await messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
          provisional: false,
        );
      } catch (_) {}

      // Foreground push display (using strictly privacy-safe local alerts)
      _msgSub?.cancel();
      _msgSub = FirebaseMessaging.onMessage.listen((RemoteMessage msg) {
        final type = '${msg.data['type'] ?? ''}';
        if (type == 'priest_attendance' || type == 'priest_altar_request') {
          NotificationService().showPrivacySafePriestAlert(
            isCancellation: msg.data['event'] == 'cancelled',
          );
        } else {
          NotificationService().showPrivacySafeQueueAlert(
            sessionId: '${msg.data['sessionId'] ?? 'fg'}',
          );
        }
      });

      // Automatic token refresh registration
      _tokenSub?.cancel();
      _tokenSub = messaging.onTokenRefresh.listen((newToken) {
        unawaited(_saveTokenToFirestore(newToken));
      });

      // Handle taps on FCM notifications (both background-resume & cold-launch)
      void routeFcmMessage(RemoteMessage msg) {
        final type = '${msg.data['type'] ?? ''}';
        if (type == 'priest_attendance' || type == 'priest_altar_request') {
          NotificationService.dispatchPayload('priest_service');
        } else if (type.isNotEmpty || msg.data.containsKey('sessionId')) {
          NotificationService.dispatchPayload('confession_queue');
        }
      }

      FirebaseMessaging.onMessageOpenedApp.listen(routeFcmMessage);
      final initialMsg = await messaging.getInitialMessage();
      if (initialMsg != null) {
        routeFcmMessage(initialMsg);
      }

      _initialized = true;

      // Immediately register token if already signed in
      if (FirebaseAuth.instance.currentUser != null) {
        unawaited(registerCurrentDeviceToken());
      }
    } catch (e) {
      if (kDebugMode) debugPrint('FcmPushService init skipped: $e');
    }
  }

  /// Registers the current device's FCM token under `users/{uid}/push_tokens/{docId}`.
  /// Works identically for BOTH Abouna (priest) AND Congregation Members (member).
  Future<bool> registerCurrentDeviceToken() async {
    if (kIsWeb) return false;
    try {
      if (Firebase.apps.isEmpty) return false;
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return false;
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.trim().length < 20) return false;
      return await _saveTokenToFirestore(token.trim());
    } catch (e) {
      if (kDebugMode) debugPrint('FCM token registration skipped: $e');
      return false;
    }
  }

  Future<bool> _saveTokenToFirestore(String token) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || token.length < 20) return false;
      final docId = tokenDocId(token);
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('push_tokens')
          .doc(docId)
          .set({
        'token': token,
        'platform': defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastTokenDocIdPrefKey, docId);
      return true;
    } catch (e) {
      if (kDebugMode) debugPrint('Save FCM token err: $e');
      return false;
    }
  }

  /// Removes this device's FCM token and unsubscribes topics on Sign-Out.
  Future<void> unregisterCurrentDeviceToken() async {
    if (kIsWeb) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final docId = prefs.getString(_lastTokenDocIdPrefKey);
      final user = Firebase.apps.isNotEmpty ? FirebaseAuth.instance.currentUser : null;
      if (user != null && docId != null && docId.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('push_tokens')
            .doc(docId)
            .delete();
      }
      await syncLinkedFatherTopic(null);
    } catch (_) {}
  }

  /// Subscribes a congregation member's device to their linked Father's opaque FCM topic
  /// so whenever Abouna publishes or postpones a confession session, the member's
  /// locked phone receives a privacy-safe alert with ZERO server Firestore fan-out cost!
  Future<void> syncLinkedFatherTopic(String? priestUid) async {
    if (kIsWeb) return;
    try {
      if (Firebase.apps.isEmpty) return;
      final prefs = await SharedPreferences.getInstance();
      final prevTopic = prefs.getString(_linkedTopicPrefKey) ?? '';
      final nextTopic =
          (priestUid != null && priestUid.trim().isNotEmpty) ? priestBroadcastTopic(priestUid) : '';

      if (prevTopic.isNotEmpty && prevTopic != nextTopic) {
        try {
          await FirebaseMessaging.instance.unsubscribeFromTopic(prevTopic);
        } catch (_) {}
      }
      if (nextTopic.isNotEmpty && nextTopic != prevTopic) {
        await FirebaseMessaging.instance.subscribeToTopic(nextTopic);
        await prefs.setString(_linkedTopicPrefKey, nextTopic);
      } else if (nextTopic.isEmpty && prevTopic.isNotEmpty) {
        await prefs.remove(_linkedTopicPrefKey);
      }
    } catch (_) {}
  }
}
