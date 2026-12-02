import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../firebase_options.dart';
import '../../models/prayer_request_model.dart';
import 'fcm_push_service.dart';
import 'security_guard_service.dart';
import 'storage_service.dart';

class FirebaseAuthResult {
  final bool success;
  final bool isCloudBacked;
  final String? uid;
  final String? displayName;
  final String? email;
  final String? phone;
  final String? errorCode;
  final String message;

  const FirebaseAuthResult({
    required this.success,
    required this.isCloudBacked,
    this.uid,
    this.displayName,
    this.email,
    this.phone,
    this.errorCode,
    this.message = '',
  });
}

/// Unified Firebase Service (Auth + Cloud Firestore) with safe offline-first fallback.
/// Privacy Guarantee: Confession notes & spiritual tracker logs are NEVER uploaded to Firestore.
class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  bool _isInitialized = false;
  bool get isFirebaseReady => _isInitialized;

  User? get currentUser =>
      _isInitialized ? FirebaseAuth.instance.currentUser : null;

  /// Safely initializes Firebase using DefaultFirebaseOptions & google-services.json
  Future<void> initSafely() async {
    if (_isInitialized) return;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _isInitialized = true;
      try {
        await FirebaseAuth.instance.setLanguageCode('ar');
      } catch (_) {}
      if (kDebugMode) {
        debugPrint('Firebase initialized successfully.');
      }
      // Restore cloud public profile silently if already signed in
      if (FirebaseAuth.instance.currentUser != null) {
        await fetchAndRestorePublicProfile();
      }
    } catch (e) {
      _isInitialized = false;
      if (kDebugMode) {
        debugPrint('Firebase running in local offline-first mode: $e');
      }
    }
  }

  /// Cleans accidental spaces, invisible BiDi marks, and uppercase letters from emails.
  static String normalizeEmail(String raw) {
    return raw
        .replaceAll(RegExp(r'[\u200E\u200F\u202A-\u202E\u2066-\u2069\uFEFF\s]'), '')
        .toLowerCase();
  }

  /// Syncs ONLY sanitized non-sensitive public profile fields (display name,
  /// patron saint, and optional Bible reading progress).
  /// Strictly matches Firestore zero-trust schema; NEVER syncs confession notes.
  Future<void> syncPublicProfile({
    required String displayName,
    String? patronSaintId,
    String? role,
    List<String>? completedChapters,
  }) async {
    if (!_isInitialized) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final safeName = SecurityGuardService.sanitizeText(
      displayName,
      maxLength: 60,
      allowNewlines: false,
    );
    final resolvedSaint = patronSaintId ?? StorageService().getPatronSaintId();
    final safeSaint = SecurityGuardService.sanitizeText(
      resolvedSaint,
      maxLength: 60,
      allowNewlines: false,
    );
    if (safeName.isEmpty) return;

    final payload = <String, dynamic>{
      'displayName': safeName,
      'patronSaintId': safeSaint.isEmpty ? 'virgin_mary' : safeSaint,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (role == 'member' || role == 'priest') {
      payload['role'] = role;
    }
    if (completedChapters != null && completedChapters.length <= 1500) {
      payload['completedChapters'] = completedChapters;
    }

    try {
      await user.updateDisplayName(safeName);
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set(payload, SetOptions(merge: true));
    } catch (e) {
      if (kDebugMode) debugPrint('Firestore profile sync skipped: $e');
    }
  }

  /// Checks if the signed-in user already has a saved account role ('member' | 'priest')
  /// in Firestore (or an existing priest document) so we prevent accidental role mix-ups on login.
  Future<String?> fetchSavedAccountRole() async {
    if (!_isInitialized) return null;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    try {
      final priestDoc = await FirebaseFirestore.instance
          .collection('priests')
          .doc(user.uid)
          .get();
      if (priestDoc.exists) return 'priest';
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final r = (userDoc.data()?['role'] as String? ?? '').trim();
      if (r == 'priest' || r == 'member') return r;
    } catch (_) {}
    return null;
  }

  /// Restores user's public display name, patron saint, and Bible completed chapters
  /// from Firestore on sign-in or new device startup.
  Future<void> fetchAndRestorePublicProfile() async {
    if (!_isInitialized) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (!doc.exists) return;
      final data = doc.data();
      if (data == null) return;

      final storage = StorageService();
      final cloudName = (data['displayName'] as String? ?? '').trim();
      final cloudSaint = (data['patronSaintId'] as String? ?? '').trim();
      final cloudRole = (data['role'] as String? ?? '').trim();
      if (cloudName.isNotEmpty) {
        await storage.setUserName(cloudName);
      }
      if (cloudSaint.isNotEmpty) {
        await storage.setPatronSaintId(cloudSaint);
      }
      if (cloudRole == 'priest' || cloudRole == 'member') {
        await storage.setUserRole(cloudRole);
      }
      if (user.email != null && user.email!.isNotEmpty) {
        await storage.setUserEmail(user.email!);
      }

      final cloudChapters = data['completedChapters'];
      if (cloudChapters is List && cloudChapters.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        final local =
            (prefs.getStringList('bible_completed_chapters_v1') ?? []).toSet();
        for (final item in cloudChapters) {
          if (item is String && item.isNotEmpty) local.add(item);
        }
        await prefs.setStringList('bible_completed_chapters_v1', local.toList());
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Firestore profile restore skipped: $e');
    }
  }

  /// Syncs Bible completed chapters list to user's Firestore profile if signed in.
  Future<void> syncBibleCompletedChapters(List<String> chapters) async {
    if (!_isInitialized) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final storage = StorageService();
    await syncPublicProfile(
      displayName: storage.getUserName(),
      patronSaintId: storage.getPatronSaintId(),
      completedChapters: chapters.take(1500).toList(),
    );
  }

  /// Email & Password Login or Registration via Firebase Auth (with brute-force rate limiting)
  Future<FirebaseAuthResult> signInOrRegisterWithEmail({
    required String email,
    required String password,
    required String displayName,
    required bool isLogin,
  }) async {
    final cleanEmail = normalizeEmail(email);
    if (cleanEmail.isEmpty || !cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      return const FirebaseAuthResult(
        success: false,
        isCloudBacked: false,
        errorCode: 'invalid-email',
        message: 'من فضلك اكتب الإيميل بشكل صحيح (مثال: name@gmail.com).',
      );
    }

    if (!SecurityGuardService().allowAction(
      'auth_email',
      cooldown: const Duration(seconds: 1),
      maxPerWindow: 10,
      window: const Duration(minutes: 5),
    )) {
      return const FirebaseAuthResult(
        success: false,
        isCloudBacked: true,
        errorCode: 'too-many-requests',
        message: 'محاولات كتير ورا بعض — استنى شوية وحاول تاني.',
      );
    }

    if (!isLogin) {
      final pwdErr = SecurityGuardService.validateNewPassword(password);
      if (pwdErr != null) {
        return FirebaseAuthResult(
          success: false,
          isCloudBacked: _isInitialized,
          errorCode: 'weak-password',
          message: pwdErr,
        );
      }
    }

    if (!_isInitialized) {
      return FirebaseAuthResult(
        success: true,
        isCloudBacked: false,
        displayName: displayName,
        email: cleanEmail,
        message: 'تم حفظ بياناتك بنجاح على جهازك.',
      );
    }

    try {
      try {
        await FirebaseAuth.instance.setLanguageCode('ar');
      } catch (_) {}

      UserCredential cred;
      if (isLogin) {
        cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: cleanEmail,
          password: password,
        );
        await fetchAndRestorePublicProfile();
      } else {
        cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: cleanEmail,
          password: password,
        );
        if (displayName.trim().isNotEmpty) {
          await cred.user?.updateDisplayName(displayName.trim());
        }
        // Automatically send Arabic email verification link on new account creation
        try {
          await cred.user?.sendEmailVerification();
        } catch (_) {}
      }

      final resolvedName = displayName.trim().isNotEmpty
          ? displayName.trim()
          : (cred.user?.displayName ??
              (StorageService().hasCustomUserName()
                  ? StorageService().getUserName()
                  : cleanEmail.split('@').first));

      if (!isLogin || displayName.trim().isNotEmpty) {
        await syncPublicProfile(displayName: resolvedName);
      }
      unawaited(FcmPushService().registerCurrentDeviceToken());

      return FirebaseAuthResult(
        success: true,
        isCloudBacked: true,
        uid: cred.user?.uid,
        displayName: resolvedName,
        email: cred.user?.email ?? cleanEmail,
        message:
            isLogin ? 'أهلاً بعودتك إلى أرثوذكسيا.' : 'تم إنشاء حسابك بنجاح.',
      );
    } on FirebaseAuthException catch (e) {
      return FirebaseAuthResult(
        success: false,
        isCloudBacked: true,
        errorCode: e.code.toLowerCase(),
        message: _arabicAuthError(e.code, isLogin: isLogin),
      );
    } catch (_) {
      return const FirebaseAuthResult(
        success: false,
        isCloudBacked: true,
        errorCode: 'network-error',
        message: 'حصلت مشكلة في الاتصال بالإنترنت، اتأكد من الشبكة وحاول تاني.',
      );
    }
  }

  /// Real Google Sign-In via GoogleSignIn + FirebaseAuth
  Future<FirebaseAuthResult> signInWithGoogle() async {
    if (!_isInitialized) {
      return const FirebaseAuthResult(
        success: false,
        isCloudBacked: false,
        message: 'تعذر الاتصال بخدمة تسجيل الدخول حالياً.',
      );
    }

    try {
      final googleSignIn = GoogleSignIn(
        serverClientId:
            '374506508479-1oq4tomh0rjrp2o6voevcvta7l1qa47k.apps.googleusercontent.com',
      );
      final googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        return const FirebaseAuthResult(
          success: false,
          isCloudBacked: true,
          message: 'تم إلغاء تسجيل الدخول بحساب Google',
        );
      }

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCred =
          await FirebaseAuth.instance.signInWithCredential(credential);
      await fetchAndRestorePublicProfile();

      final name = StorageService().hasCustomUserName()
          ? StorageService().getUserName()
          : (userCred.user?.displayName ?? googleUser.displayName ?? '');
      if (name.isNotEmpty) {
        await syncPublicProfile(displayName: name);
      }
      unawaited(FcmPushService().registerCurrentDeviceToken());

      return FirebaseAuthResult(
        success: true,
        isCloudBacked: true,
        uid: userCred.user?.uid,
        displayName: name,
        email: userCred.user?.email ?? googleUser.email,
        message: 'أهلاً بك يا $name!',
      );
    } catch (_) {
      return const FirebaseAuthResult(
        success: false,
        isCloudBacked: true,
        message: 'تعذر إتمام تسجيل الدخول بحساب Google حالياً. حاول مرة أخرى.',
      );
    }
  }

  /// Real Phone OTP initiation via FirebaseAuth.verifyPhoneNumber
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required void Function(String verificationId) onCodeSent,
    required void Function(String errorMessage) onError,
    required void Function(FirebaseAuthResult result) onAutoVerified,
  }) async {
    if (!_isInitialized) {
      onError('تعذر إرسال رمز التحقق دون اتصال بالإنترنت.');
      return;
    }

    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          final userCred =
              await FirebaseAuth.instance.signInWithCredential(credential);
          await fetchAndRestorePublicProfile();
          onAutoVerified(FirebaseAuthResult(
            success: true,
            isCloudBacked: true,
            uid: userCred.user?.uid,
            phone: phoneNumber,
            displayName: userCred.user?.displayName,
          ));
        },
        verificationFailed: (FirebaseAuthException e) {
          onError(_arabicAuthError(e.code));
        },
        codeSent: (String verificationId, int? resendToken) {
          onCodeSent(verificationId);
        },
        codeAutoRetrievalTimeout: (_) {},
      );
    } catch (_) {
      onError('تعذر إرسال رمز التحقق حالياً.');
    }
  }

  /// Confirm SMS OTP Code with FirebaseAuth
  Future<FirebaseAuthResult> confirmPhoneOtp({
    required String verificationId,
    required String smsCode,
    required String displayName,
    required String phoneNumber,
  }) async {
    if (!_isInitialized) {
      return const FirebaseAuthResult(
        success: false,
        isCloudBacked: false,
        message: 'تعذر التحقق من الرمز حالياً.',
      );
    }

    try {
      final cred = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode.trim(),
      );
      final userCred = await FirebaseAuth.instance.signInWithCredential(cred);
      await fetchAndRestorePublicProfile();
      if (displayName.trim().isNotEmpty) {
        await syncPublicProfile(displayName: displayName.trim());
      }
      return FirebaseAuthResult(
        success: true,
        isCloudBacked: true,
        uid: userCred.user?.uid,
        displayName: displayName,
        phone: phoneNumber,
      );
    } on FirebaseAuthException catch (e) {
      return FirebaseAuthResult(
        success: false,
        isCloudBacked: true,
        message: _arabicAuthError(e.code),
      );
    }
  }

  static const String _defaultOtpBaseUrl =
      'https://orthoxia-otpserver.vercel.app';
  static String? _cachedRemoteOtpBaseUrl;

  /// Normalizes and validates an HTTPS OTP endpoint base URL (returns null if invalid).
  static String? normalizeOtpBaseUrl(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (!trimmed.startsWith('https://')) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.host.isEmpty) return null;
    return trimmed.endsWith('/') ? trimmed.substring(0, trimmed.length - 1) : trimmed;
  }

  /// Resolves the active OTP server URL: reads `app_config/otp_service.baseUrl` from Firestore
  /// (so switching to a free Vercel domain works live with zero app rebuild!) with safe default fallback.
  Future<String> _resolveOtpBaseUrl() async {
    if (_cachedRemoteOtpBaseUrl != null && _cachedRemoteOtpBaseUrl!.isNotEmpty) {
      return _cachedRemoteOtpBaseUrl!;
    }
    if (_isInitialized) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('app_config')
            .doc('otp_service')
            .get()
            .timeout(const Duration(seconds: 4));
        final valid = normalizeOtpBaseUrl(doc.data()?['baseUrl']?.toString());
        if (valid != null) {
          _cachedRemoteOtpBaseUrl = valid;
          return valid;
        }
      } catch (_) {}
    }
    return _defaultOtpBaseUrl;
  }

  /// Requests a 6-digit OTP verification code to be emailed from Orthodoxia's custom SMTP email.
  Future<FirebaseAuthResult> requestPasswordResetOtp(String email) async {
    final trimmed = normalizeEmail(email);
    if (trimmed.isEmpty || !trimmed.contains('@') || !trimmed.contains('.')) {
      return const FirebaseAuthResult(
        success: false,
        isCloudBacked: false,
        errorCode: 'invalid-email',
        message: 'من فضلك اكتب الإيميل بتاعك بشكل صحيح الأول.',
      );
    }
    if (!SecurityGuardService().allowAction(
      'auth_pwd_otp_req',
      cooldown: const Duration(seconds: 15),
      maxPerWindow: 6,
      window: const Duration(minutes: 10),
    )) {
      return const FirebaseAuthResult(
        success: false,
        isCloudBacked: true,
        errorCode: 'too-many-requests',
        message: 'لسه باعتينلك كود من ثواني — راجع الإيميل (أو Spam) أو استنى شوية وحاول تاني.',
      );
    }

    try {
      final baseUrl = await _resolveOtpBaseUrl();
      final uri = Uri.parse('$baseUrl/requestPasswordResetOtp');
      final response = await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'email': trimmed}),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 404 || response.statusCode == 503) {
        return const FirebaseAuthResult(
          success: false,
          isCloudBacked: false,
          errorCode: 'otp-endpoint-not-deployed',
          message:
              'خدمة إرسال الكود من الإيميل المخصص لسه بتتجهز على السيرفر — تقدر تستخدم زر «إرسال رابط فوري» تحت لحد ما تتفعل.',
        );
      }

      Map<String, dynamic> data = {};
      try {
        data = jsonDecode(response.body) as Map<String, dynamic>;
      } catch (_) {}

      final ok = response.statusCode >= 200 &&
          response.statusCode < 300 &&
          data['success'] == true;
      return FirebaseAuthResult(
        success: ok,
        isCloudBacked: true,
        email: trimmed,
        errorCode: data['errorCode']?.toString(),
        message: data['message']?.toString() ??
            (ok
                ? 'بعتنالك كود التحقق (٦ أرقام) على الإيميل ✓ راجع البريد الوارد أو Spam.'
                : 'تعذّر إرسال كود التحقق حالياً. حاول مرة أخرى.'),
      );
    } catch (_) {
      return const FirebaseAuthResult(
        success: false,
        isCloudBacked: false,
        errorCode: 'otp-endpoint-not-deployed',
        message:
            'تعذّر الوصول لسيرفر الكود دلوقتي — تقدر تتأكد من الإنترنت أو تستخدم «إرسال رابط فوري» تحت.',
      );
    }
  }

  /// Verifies the 6-digit email OTP code and resets the user's password directly inside the app.
  Future<FirebaseAuthResult> confirmPasswordResetOtp({
    required String email,
    required String otpCode,
    required String newPassword,
  }) async {
    final trimmed = normalizeEmail(email);
    final cleanOtp = otpCode.replaceAll(RegExp(r'[^0-9]'), '');
    if (trimmed.isEmpty || !trimmed.contains('@') || !trimmed.contains('.')) {
      return const FirebaseAuthResult(
        success: false,
        isCloudBacked: false,
        errorCode: 'invalid-email',
        message: 'من فضلك اكتب الإيميل بشكل صحيح.',
      );
    }
    if (cleanOtp.length != 6) {
      return const FirebaseAuthResult(
        success: false,
        isCloudBacked: false,
        errorCode: 'invalid-otp',
        message: 'من فضلك اكتب كود التحقق كامل (٦ أرقام).',
      );
    }
    final pwdErr = SecurityGuardService.validateNewPassword(newPassword);
    if (pwdErr != null) {
      return FirebaseAuthResult(
        success: false,
        isCloudBacked: false,
        errorCode: 'weak-password',
        message: pwdErr,
      );
    }

    try {
      final baseUrl = await _resolveOtpBaseUrl();
      final uri = Uri.parse('$baseUrl/confirmPasswordResetOtp');
      final response = await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': trimmed,
              'otpCode': cleanOtp,
              'newPassword': newPassword,
            }),
          )
          .timeout(const Duration(seconds: 15));

      Map<String, dynamic> data = {};
      try {
        data = jsonDecode(response.body) as Map<String, dynamic>;
      } catch (_) {}

      final ok = response.statusCode >= 200 &&
          response.statusCode < 300 &&
          data['success'] == true;
      return FirebaseAuthResult(
        success: ok,
        isCloudBacked: true,
        email: trimmed,
        errorCode: data['errorCode']?.toString(),
        message: data['message']?.toString() ??
            (ok
                ? 'تم تغيير كلمة المرور بنجاح ✓ تقدر تدخل دلوقتي بكلمة المرور الجديدة.'
                : 'الكود غير صحيح أو انتهت صلاحيته. حاول مرة أخرى.'),
      );
    } catch (_) {
      return const FirebaseAuthResult(
        success: false,
        isCloudBacked: false,
        errorCode: 'network-error',
        message: 'تعذّر الاتصال بالخادم. اتأكد من الإنترنت وحاول تاني.',
      );
    }
  }

  /// Sends an Arabic password reset link to the user's registered email address.
  Future<FirebaseAuthResult> sendPasswordResetEmail(String email) async {
    final trimmed = normalizeEmail(email);
    if (trimmed.isEmpty || !trimmed.contains('@') || !trimmed.contains('.')) {
      return const FirebaseAuthResult(
        success: false,
        isCloudBacked: false,
        errorCode: 'invalid-email',
        message: 'من فضلك اكتب الإيميل بتاعك بشكل صحيح الأول.',
      );
    }
    if (!SecurityGuardService().allowAction(
      'auth_pwd_reset',
      cooldown: const Duration(seconds: 10),
      maxPerWindow: 6,
      window: const Duration(minutes: 10),
    )) {
      return const FirebaseAuthResult(
        success: false,
        isCloudBacked: true,
        errorCode: 'too-many-requests',
        message: 'لسه باعتينلك رابط من ثواني — راجع الإيميل (أو Spam) أو استنى شوية وحاول تاني.',
      );
    }
    if (!_isInitialized) {
      return const FirebaseAuthResult(
        success: false,
        isCloudBacked: false,
        message: 'مفيش اتصال بالإنترنت دلوقتي. اتأكد من الشبكة وحاول تاني.',
      );
    }
    try {
      try {
        await FirebaseAuth.instance.setLanguageCode('ar');
      } catch (_) {}
      await FirebaseAuth.instance.sendPasswordResetEmail(email: trimmed);
      return const FirebaseAuthResult(
        success: true,
        isCloudBacked: true,
        message:
            'بعتنالك رسالة استعادة كلمة المرور على الإيميل ✓ راجع الوارد (أو الرسائل غير المرغوب فيها Spam). ولو الرابط مفتحش معاك في المتصفح، انسخه والصقه هنا في «عندي رابط الاستعادة».',
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        return const FirebaseAuthResult(
          success: true,
          isCloudBacked: true,
          message:
              'لو الإيميل ده متسجّل عندنا هتوصلّك رسالة استعادة خلال لحظات. راجع البريد الوارد أو Spam.',
        );
      }
      return FirebaseAuthResult(
        success: false,
        isCloudBacked: true,
        errorCode: e.code.toLowerCase(),
        message: _arabicAuthError(e.code),
      );
    } catch (_) {
      return const FirebaseAuthResult(
        success: false,
        isCloudBacked: true,
        message: 'مقدرناش نبعت رابط الاستعادة دلوقتي. اتأكد من الإنترنت وحاول تاني.',
      );
    }
  }

  /// Extracts Firebase `oobCode` either from a pasted email reset URL or directly as a raw code.
  static String? extractResetCode(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.queryParameters.containsKey('oobCode')) {
      final code = uri.queryParameters['oobCode']?.trim() ?? '';
      return code.isNotEmpty ? code : null;
    }
    // Check if the user pasted the entire email snippet containing a reset URL
    final match = RegExp(r'oobCode=([A-Za-z0-9_\-\.%]+)').firstMatch(trimmed);
    if (match != null) {
      return Uri.decodeComponent(match.group(1)!);
    }
    // Otherwise treat a clean single-token string as raw code
    if (!trimmed.contains(' ') && trimmed.length >= 16) {
      return trimmed;
    }
    return null;
  }

  /// Resets password directly INSIDE the app using the native Android Firebase Auth SDK
  /// (works 100% reliably even if a browser link is blocked or misconfigured).
  Future<FirebaseAuthResult> confirmPasswordResetFromLink({
    required String linkOrCode,
    required String newPassword,
  }) async {
    final code = extractResetCode(linkOrCode);
    if (code == null || code.isEmpty) {
      return const FirebaseAuthResult(
        success: false,
        isCloudBacked: false,
        errorCode: 'invalid-action-code',
        message: 'الرابط أو الكود ده مش مظبوط. انسخ الرابط كامل من الإيميل اللي وصلك والصقه هنا.',
      );
    }
    final pwdErr = SecurityGuardService.validateNewPassword(newPassword);
    if (pwdErr != null) {
      return FirebaseAuthResult(
        success: false,
        isCloudBacked: false,
        errorCode: 'weak-password',
        message: pwdErr,
      );
    }
    if (!_isInitialized) {
      return const FirebaseAuthResult(
        success: false,
        isCloudBacked: false,
        message: 'مفيش اتصال بالإنترنت دلوقتي.',
      );
    }
    try {
      await FirebaseAuth.instance.confirmPasswordReset(
        code: code,
        newPassword: newPassword,
      );
      return const FirebaseAuthResult(
        success: true,
        isCloudBacked: true,
        message: 'تم تغيير كلمة المرور بنجاح ✓ تقدر دلوقتي تسجل الدخول بكلمة المرور الجديدة.',
      );
    } on FirebaseAuthException catch (e) {
      return FirebaseAuthResult(
        success: false,
        isCloudBacked: true,
        errorCode: e.code.toLowerCase(),
        message: _arabicAuthError(e.code),
      );
    } catch (_) {
      return const FirebaseAuthResult(
        success: false,
        isCloudBacked: true,
        message: 'مقدرناش نغير كلمة المرور. اتأكد إنك ناسخ أحدث رابط استعادة وحاول تاني.',
      );
    }
  }

  Future<void> signOut() async {
    if (_isInitialized) {
      await FcmPushService().unregisterCurrentDeviceToken();
      try {
        await GoogleSignIn().signOut();
      } catch (_) {}
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}
    }
    final storage = StorageService();
    await storage.setGuestMode(true);
    await storage.setUserRole('member');
    await storage.setUserEmail('');
    await storage.setUserPhone('');
  }

  /// Permanently deletes the user's cloud profile doc, Firebase Auth account,
  /// and ALL local encrypted device data & hardware encryption key.
  /// Returns `null` on success, or an Arabic explanation message on error.
  Future<String?> deleteAccountCompletely() async {
    if (_isInitialized) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        try {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .delete();
        } catch (_) {}
        try {
          await user.delete();
        } on FirebaseAuthException catch (e) {
          if (e.code == 'requires-recent-login') {
            return 'لحماية حسابك، يُرجى تسجيل الخروج ثم الدخول مجدداً قبل حذف الحساب السحابي نهائياً.';
          }
          return _arabicAuthError(e.code);
        } catch (_) {}
      }
      try {
        await GoogleSignIn().signOut();
      } catch (_) {}
    }
    await StorageService().deleteAllUserData();
    return null;
  }

  // ==================== CLOUD FIRESTORE PRAYER WALL ====================

  Stream<List<PrayerRequest>>? watchPrayerWall() {
    if (!_isInitialized) return null;
    try {
      return FirebaseFirestore.instance
          .collection('prayer_requests')
          .orderBy('createdAt', descending: true)
          .limit(50)
          .snapshots()
          .map((snap) => snap.docs.map((doc) {
                final d = doc.data();
                final ts = d['createdAt'];
                final created = ts is Timestamp ? ts.toDate() : DateTime.now();
                return PrayerRequest(
                  id: doc.id,
                  authorName: '${d['authorName'] ?? ''}',
                  authorUid: '${d['authorUid'] ?? ''}',
                  isAnonymous: d['isAnonymous'] == true,
                  title: '${d['title'] ?? ''}',
                  content: '${d['content'] ?? ''}',
                  createdAt: created,
                  prayedCount: (d['prayedCount'] as num?)?.toInt() ?? 1,
                );
              }).toList());
    } catch (_) {
      return null;
    }
  }

  /// Posts a prayer request to Firestore. Returns `null` on success or an Arabic
  /// error message if blocked/unauthenticated/offline.
  Future<String?> addPrayerRequestToCloud({
    required String title,
    required String content,
    required bool isAnonymous,
    required String authorName,
  }) async {
    if (!_isInitialized) {
      return 'تعذر الاتصال بالسحابة حالياً. تأكد من اتصالك بالإنترنت.';
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return 'يرجى تسجيل الدخول بحسابك أولاً لنشر طلبة صلاة على حائط الصلاة المشترك.';
    }

    if (!SecurityGuardService().allowAction(
      'prayer_wall_post',
      cooldown: const Duration(seconds: 15),
      maxPerWindow: 4,
      window: const Duration(minutes: 10),
    )) {
      return 'يرجى الانتظار بضع ثوانٍ قبل إرسال طلبة صلاة جديدة.';
    }

    final safeTitle = SecurityGuardService.sanitizeText(title,
        maxLength: 120, allowNewlines: false);
    final safeContent = SecurityGuardService.sanitizeText(content,
        maxLength: 800, allowNewlines: true);
    final safeAuthor = isAnonymous
        ? ''
        : SecurityGuardService.sanitizeText(authorName,
            maxLength: 60, allowNewlines: false);
    if (safeTitle.length < 3) {
      return 'يرجى كتابة عنوان واضح لطلبة الصلاة (٣ أحرف على الأقل).';
    }
    if (safeContent.length < 5) {
      return 'يرجى كتابة تفاصيل طلبة الصلاة (٥ أحرف على الأقل).';
    }

    try {
      await FirebaseFirestore.instance.collection('prayer_requests').add({
        'title': safeTitle,
        'content': safeContent,
        'isAnonymous': isAnonymous,
        'authorName': safeAuthor,
        'authorUid': user.uid,
        'prayedCount': 1,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return null;
    } catch (e) {
      if (kDebugMode) debugPrint('Firestore addPrayerRequest error: $e');
      return 'تعذر نشر طلبة الصلاة حالياً. تأكد من اتصالك بالإنترنت.';
    }
  }

  Future<bool> deletePrayerRequestFromCloud(String docId) async {
    if (!_isInitialized || docId.startsWith('req_')) return false;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    try {
      await FirebaseFirestore.instance
          .collection('prayer_requests')
          .doc(docId)
          .delete();
      return true;
    } catch (e) {
      if (kDebugMode) debugPrint('Firestore deletePrayerRequest error: $e');
      return false;
    }
  }

  Future<void> incrementPrayedCountInCloud(String docId, int delta) async {
    if (!_isInitialized || docId.startsWith('req_')) return;
    if (FirebaseAuth.instance.currentUser == null) return;
    final safeDelta = delta >= 0 ? 1 : -1;
    try {
      await FirebaseFirestore.instance
          .collection('prayer_requests')
          .doc(docId)
          .update({'prayedCount': FieldValue.increment(safeDelta)});
    } catch (_) {}
  }

  String _arabicAuthError(String code, {bool isLogin = true}) {
    final normalized = code.trim().toLowerCase();
    switch (normalized) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid_login_credentials':
        return isLogin
            ? 'الإيميل أو كلمة المرور مش صح. لو دي أول مرة ليك اختار «حساب جديد»، ولو سجّلت قبل كده بـ Google ادخل من زر Google فوق.'
            : 'تأكد من كتابة الإيميل وكلمة المرور بشكل صحيح.';
      case 'email-already-in-use':
        return 'الإيميل ده متسجّل عندنا بالفعل — اضغط على «تسجيل الدخول» أو «نسيت كلمة المرور؟».';
      case 'weak-password':
        return 'كلمة المرور ضعيفة، اختار ٨ أحرف على الأقل فيها حروف وأرقام.';
      case 'invalid-email':
        return 'صيغة الإيميل مش صح — اتأكد إنه مكتوب صح بدون مسافات (مثال: name@gmail.com).';
      case 'too-many-requests':
        return 'حصلت محاولات كتير في وقت قصير لحماية حسابك — استنى دقيقة وحاول تاني.';
      case 'network-request-failed':
        return 'مفيش اتصال بالإنترنت حالياً — اتأكد من الشبكة وحاول تاني.';
      case 'user-disabled':
        return 'الحساب ده موقوف مؤقتاً. تواصل مع الدعم.';
      case 'operation-not-allowed':
        return 'طريقة الدخول دي غير مفعّلة حالياً على السيرفر — جرب الدخول بحساب Google.';
      case 'expired-action-code':
        return 'انتهت صلاحية رابط الاستعادة — اطلب رابط جديد.';
      case 'invalid-action-code':
        return 'رابط الاستعادة ده اتستخدم قبل كده أو غير صالح — اطلب رابط جديد.';
      case 'invalid-verification-code':
        return 'رمز التحقق غير صحيح.';
      default:
        return 'مقدرناش نكمل دلوقتي ($normalized). اتأكد من الإنترنت وحاول تاني.';
    }
  }
}
