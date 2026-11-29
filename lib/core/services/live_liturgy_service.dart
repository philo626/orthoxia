import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_service.dart';
import 'security_guard_service.dart';

/// Represents a church-isolated live liturgy tracking session («إحنا فين في القداس؟»).
class LiveLiturgySession {
  final String sessionId;
  final String churchKey;
  final String churchName;
  final String diocese;
  final String priestUid;
  final String priestName;
  final String liturgyId; // 'liturgy_basil' | 'liturgy_gregory' | 'liturgy_cyril'
  final String serviceTitleAr;
  final int currentSectionIndex;
  final String currentSectionTitle;
  final String status; // 'live' | 'ended'
  final String deaconInviteCode; // e.g. 'DM-4821' (single-service delegation only!)
  final String delegatedDeaconUid;
  final String delegatedDeaconName;
  final bool isFromOfflineCache;
  final DateTime? updatedAt;

  const LiveLiturgySession({
    required this.sessionId,
    required this.churchKey,
    required this.churchName,
    required this.diocese,
    required this.priestUid,
    required this.priestName,
    required this.liturgyId,
    required this.serviceTitleAr,
    required this.currentSectionIndex,
    required this.currentSectionTitle,
    required this.status,
    this.deaconInviteCode = '',
    this.delegatedDeaconUid = '',
    this.delegatedDeaconName = '',
    this.isFromOfflineCache = false,
    this.updatedAt,
  });

  bool get isLive => status == 'live';
  bool get isEnded => status == 'ended';
  bool get hasDelegatedDeacon => delegatedDeaconUid.isNotEmpty;

  Map<String, dynamic> toLocalJson() => {
        'sessionId': sessionId,
        'churchKey': churchKey,
        'churchName': churchName,
        'diocese': diocese,
        'priestUid': priestUid,
        'priestName': priestName,
        'liturgyId': liturgyId,
        'serviceTitleAr': serviceTitleAr,
        'currentSectionIndex': currentSectionIndex,
        'currentSectionTitle': currentSectionTitle,
        'status': status,
        'updatedAtIso': updatedAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
      };

  factory LiveLiturgySession.fromLocalJson(Map<String, dynamic> m) {
    return LiveLiturgySession(
      sessionId: '${m['sessionId'] ?? ''}',
      churchKey: '${m['churchKey'] ?? ''}',
      churchName: '${m['churchName'] ?? ''}',
      diocese: '${m['diocese'] ?? ''}',
      priestUid: '${m['priestUid'] ?? ''}',
      priestName: '${m['priestName'] ?? ''}',
      liturgyId: '${m['liturgyId'] ?? 'liturgy_basil'}',
      serviceTitleAr: '${m['serviceTitleAr'] ?? 'القداس الإلهي'}',
      currentSectionIndex: (m['currentSectionIndex'] as num?)?.toInt() ?? 0,
      currentSectionTitle: '${m['currentSectionTitle'] ?? ''}',
      status: '${m['status'] ?? 'live'}',
      isFromOfflineCache: true,
      updatedAt: DateTime.tryParse('${m['updatedAtIso'] ?? ''}'),
    );
  }

  factory LiveLiturgySession.fromFirestore(
    String id,
    Map<String, dynamic> data, {
    bool isFromCache = false,
  }) {
    final ts = data['updatedAt'];
    return LiveLiturgySession(
      sessionId: id,
      churchKey: '${data['churchKey'] ?? ''}',
      churchName: '${data['churchName'] ?? ''}',
      diocese: '${data['diocese'] ?? ''}',
      priestUid: '${data['priestUid'] ?? ''}',
      priestName: '${data['priestName'] ?? ''}',
      liturgyId: '${data['liturgyId'] ?? 'liturgy_basil'}',
      serviceTitleAr: '${data['serviceTitleAr'] ?? 'القداس الإلهي'}',
      currentSectionIndex: (data['currentSectionIndex'] as num?)?.toInt() ?? 0,
      currentSectionTitle: '${data['currentSectionTitle'] ?? ''}',
      status: '${data['status'] ?? 'live'}',
      deaconInviteCode: '${data['deaconInviteCode'] ?? ''}',
      delegatedDeaconUid: '${data['delegatedDeaconUid'] ?? ''}',
      delegatedDeaconName: '${data['delegatedDeaconName'] ?? ''}',
      isFromOfflineCache: isFromCache,
      updatedAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}

/// Manages real-time church-isolated liturgy sync («إحنا فين في القداس؟»):
/// - Priest starts a live service for a specific church & liturgy.
/// - Optional single-service Deacon delegation (`DM-XXXX`) grants ONLY part-changing rights
///   on that ONE service — ZERO access to confession/attendance data.
/// - Persists last received part locally so offline congregation members always keep reading
///   with a clear «آخر جزء وصلك» indicator.
class LiveLiturgyService {
  static final LiveLiturgyService _instance = LiveLiturgyService._internal();
  factory LiveLiturgyService() => _instance;
  LiveLiturgyService._internal();

  static const String _lastSnapshotPrefix = 'live_liturgy_last_v1_';
  final FirebaseService _firebase = FirebaseService();

  FirebaseFirestore? get _db =>
      _firebase.isFirebaseReady ? FirebaseFirestore.instance : null;
  String? get currentUid => _firebase.currentUser?.uid;

  /// Deterministic, collision-safe key isolating each church's live sessions & visitor guide.
  static String buildChurchKey(String diocese, String churchName) {
    final raw = '${diocese.trim()}__${churchName.trim()}';
    // Deterministic FNV-1a 64-bit-like hex hash so Arabic church names map to clean Firestore doc IDs
    int h1 = 0x811c9dc5;
    int h2 = 0x01000193;
    for (final unit in raw.codeUnits) {
      h1 = ((h1 ^ unit) * 16777619) & 0x7fffffff;
      h2 = ((h2 ^ (unit * 31)) * 2246822519) & 0x7fffffff;
    }
    return 'ch_${h1.toRadixString(16)}_${h2.toRadixString(16)}';
  }

  static String _generateDeaconCode() {
    final r = Random.secure();
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final suffix = List.generate(4, (_) => chars[r.nextInt(chars.length)]).join();
    return 'DM-$suffix';
  }

  static String normalizeDeaconCode(String raw) {
    var s = raw.trim().toUpperCase();
    const ar = '٠١٢٣٤٥٦٧٨٩';
    for (int i = 0; i < ar.length; i++) {
      s = s.replaceAll(ar[i], '$i');
    }
    s = s.replaceAll(RegExp(r'[\s_–—]+'), '-');
    if (s.isEmpty) return '';
    if (!s.contains('-')) {
      if (s.startsWith('DM') && s.length > 2) {
        s = 'DM-${s.substring(2)}';
      } else if (s.length == 4) {
        s = 'DM-$s';
      }
    }
    return s;
  }

  /// Persists the last received live part locally per church for seamless offline reading.
  Future<void> saveOfflineSnapshot(LiveLiturgySession session) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        '$_lastSnapshotPrefix${session.churchKey}',
        jsonEncode(session.toLocalJson()),
      );
    } catch (_) {}
  }

  Future<LiveLiturgySession?> loadOfflineSnapshot(String churchKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_lastSnapshotPrefix$churchKey');
      if (raw == null || raw.isEmpty) return null;
      return LiveLiturgySession.fromLocalJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  /// Priest starts a brand-new live liturgy session isolated to [churchName] + [diocese].
  Future<(LiveLiturgySession?, String)> startLiveService({
    required String diocese,
    required String churchName,
    required String priestName,
    required String liturgyId,
    required String serviceTitleAr,
    required String initialSectionTitle,
  }) async {
    final db = _db;
    final uid = currentUid;
    if (db == null || uid == null) {
      return (null, 'من فضلك سجّل دخول واتأكد من الاتصال بالإنترنت لبدء المتابعة المباشرة.');
    }

    final safeChurch = SecurityGuardService.sanitizeText(churchName, maxLength: 120, allowNewlines: false);
    final safeDiocese = SecurityGuardService.sanitizeText(diocese, maxLength: 80, allowNewlines: false);
    final safePriest = SecurityGuardService.sanitizeText(priestName, maxLength: 80, allowNewlines: false);
    final safeTitle = SecurityGuardService.sanitizeText(serviceTitleAr, maxLength: 80, allowNewlines: false);
    final safeSecTitle = SecurityGuardService.sanitizeText(initialSectionTitle, maxLength: 120, allowNewlines: false);
    final churchKey = buildChurchKey(safeDiocese, safeChurch);
    final deaconCode = _generateDeaconCode();
    final sessionId = '${churchKey}_${DateTime.now().millisecondsSinceEpoch}';

    try {
      // End any previous live session for THIS church owned by THIS priest cleanly
      try {
        final prev = await db
            .collection('live_liturgy_sessions')
            .where('churchKey', isEqualTo: churchKey)
            .where('priestUid', isEqualTo: uid)
            .where('status', isEqualTo: 'live')
            .get();
        for (final doc in prev.docs) {
          await doc.reference.update({
            'status': 'ended',
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      } catch (_) {}

      await db.collection('live_liturgy_sessions').doc(sessionId).set({
        'churchKey': churchKey,
        'churchName': safeChurch,
        'diocese': safeDiocese,
        'priestUid': uid,
        'priestName': safePriest.isEmpty ? 'قدس أبونا' : safePriest,
        'liturgyId': liturgyId,
        'serviceTitleAr': safeTitle,
        'currentSectionIndex': 0,
        'currentSectionTitle': safeSecTitle,
        'status': 'live',
        'deaconInviteCode': deaconCode,
        'delegatedDeaconUid': '',
        'delegatedDeaconName': '',
        'claimedInviteCode': '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final created = LiveLiturgySession(
        sessionId: sessionId,
        churchKey: churchKey,
        churchName: safeChurch,
        diocese: safeDiocese,
        priestUid: uid,
        priestName: safePriest.isEmpty ? 'قدس أبونا' : safePriest,
        liturgyId: liturgyId,
        serviceTitleAr: safeTitle,
        currentSectionIndex: 0,
        currentSectionTitle: safeSecTitle,
        status: 'live',
        deaconInviteCode: deaconCode,
        updatedAt: DateTime.now(),
      );
      await saveOfflineSnapshot(created);
      return (created, 'بدأت المتابعة المباشرة لـ $safeTitle في $safeChurch ✓');
    } catch (e) {
      if (kDebugMode) debugPrint('startLiveService err: $e');
      return (null, 'تعذر فتح المتابعة المباشرة حالياً. تأكد من الاتصال بالإنترنت.');
    }
  }

  /// Priest OR single-service delegated Deacon changes the current liturgical part.
  Future<bool> updateCurrentPart({
    required String sessionId,
    required int sectionIndex,
    required String sectionTitle,
  }) async {
    final db = _db;
    if (db == null || sessionId.isEmpty) return false;
    final safeSec = SecurityGuardService.sanitizeText(sectionTitle, maxLength: 120, allowNewlines: false);
    try {
      await db.collection('live_liturgy_sessions').doc(sessionId).update({
        'currentSectionIndex': sectionIndex.clamp(0, 30),
        'currentSectionTitle': safeSec,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      if (kDebugMode) debugPrint('updateCurrentPart err: $e');
      return false;
    }
  }

  /// Priest revokes deacon delegation on this service (can immediately reissue a fresh code).
  Future<bool> revokeDeaconDelegation(String sessionId) async {
    final db = _db;
    if (db == null || sessionId.isEmpty) return false;
    try {
      await db.collection('live_liturgy_sessions').doc(sessionId).update({
        'delegatedDeaconUid': '',
        'delegatedDeaconName': '',
        'claimedInviteCode': '',
        'deaconInviteCode': _generateDeaconCode(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Priest ends the live service (automatically ends deacon delegation for this service).
  Future<bool> endLiveService(String sessionId) async {
    final db = _db;
    if (db == null || sessionId.isEmpty) return false;
    try {
      await db.collection('live_liturgy_sessions').doc(sessionId).update({
        'status': 'ended',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Deacon claims single-service delegation using Abouna's `DM-XXXX` code for THIS service only.
  Future<(LiveLiturgySession?, String)> claimDeaconDelegation({
    required String rawCode,
    required String deaconName,
  }) async {
    final db = _db;
    final uid = currentUid;
    if (db == null || uid == null) {
      return (null, 'من فضلك سجّل دخول الأول لتفعيل تفويض الشماس.');
    }
    final code = normalizeDeaconCode(rawCode);
    if (code.length < 6) {
      return (null, 'أدخل كود تفويض الشماس بشكل صحيح (مثال: DM-4821).');
    }
    final safeName = SecurityGuardService.sanitizeText(
      deaconName.trim().isEmpty ? 'شماس الخدمة' : deaconName,
      maxLength: 60,
      allowNewlines: false,
    );

    try {
      final snap = await db
          .collection('live_liturgy_sessions')
          .where('deaconInviteCode', isEqualTo: code)
          .where('status', isEqualTo: 'live')
          .limit(1)
          .get();
      if (snap.docs.isEmpty) {
        return (null, 'لم نجد خدمة مباشرة نشطة بهذا الكود ($code).');
      }
      final doc = snap.docs.first;
      final session = LiveLiturgySession.fromFirestore(doc.id, doc.data());
      if (session.delegatedDeaconUid.isNotEmpty && session.delegatedDeaconUid != uid) {
        return (null, 'هذا الكود مُفعّل بالفعل لشماس آخر لهذه الخدمة.');
      }
      if (session.delegatedDeaconUid != uid) {
        await doc.reference.update({
          'delegatedDeaconUid': uid,
          'delegatedDeaconName': safeName,
          'claimedInviteCode': code,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      final updated = LiveLiturgySession(
        sessionId: session.sessionId,
        churchKey: session.churchKey,
        churchName: session.churchName,
        diocese: session.diocese,
        priestUid: session.priestUid,
        priestName: session.priestName,
        liturgyId: session.liturgyId,
        serviceTitleAr: session.serviceTitleAr,
        currentSectionIndex: session.currentSectionIndex,
        currentSectionTitle: session.currentSectionTitle,
        status: session.status,
        deaconInviteCode: session.deaconInviteCode,
        delegatedDeaconUid: uid,
        delegatedDeaconName: safeName,
        updatedAt: DateTime.now(),
      );
      return (updated, 'تم تفعيل تفويض الشماس لهذه الخدمة فقط ✓ (صلاحية تغيير الجزء الحالي فقط)');
    } catch (e) {
      if (kDebugMode) debugPrint('claimDeaconDelegation err: $e');
      return (null, 'تعذر تفعيل كود التفويض حالياً. تأكد من الاتصال بالإنترنت.');
    }
  }

  /// Watches a specific live session by ID (for Priest/Deacon controller screen).
  Stream<LiveLiturgySession?> watchSessionById(String sessionId) {
    final db = _db;
    if (db == null || sessionId.isEmpty) return Stream.value(null);
    return db
        .collection('live_liturgy_sessions')
        .doc(sessionId)
        .snapshots(includeMetadataChanges: true)
        .map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      final s = LiveLiturgySession.fromFirestore(
        snap.id,
        snap.data()!,
        isFromCache: snap.metadata.isFromCache,
      );
      saveOfflineSnapshot(s);
      return s;
    });
  }

  /// Watches the latest session strictly for ONE specific church (`churchKey`),
  /// completely isolated from all other churches!
  Stream<LiveLiturgySession?> watchChurchActiveSession(String churchKey) {
    final db = _db;
    if (db == null || churchKey.isEmpty) return Stream.value(null);
    return db
        .collection('live_liturgy_sessions')
        .where('churchKey', isEqualTo: churchKey)
        .snapshots(includeMetadataChanges: true)
        .map((snap) {
      if (snap.docs.isEmpty) return null;
      final list = snap.docs
          .map((d) => LiveLiturgySession.fromFirestore(
                d.id,
                d.data(),
                isFromCache: snap.metadata.isFromCache,
              ))
          .toList();
      // Prefer active 'live' session, newest updatedAt first
      list.sort((a, b) {
        if (a.isLive != b.isLive) return a.isLive ? -1 : 1;
        return (b.updatedAt ?? DateTime(2000)).compareTo(a.updatedAt ?? DateTime(2000));
      });
      final latest = list.first;
      saveOfflineSnapshot(latest);
      return latest;
    });
  }
}
