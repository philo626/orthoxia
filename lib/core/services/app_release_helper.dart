import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'firebase_service.dart';
import 'security_guard_service.dart';

class AppUpdateNotice {
  final int latestVersionCode;
  final String latestVersionName;
  final String whatsNewAr;
  final String storeUrl;
  final bool forceUpdate;

  const AppUpdateNotice({
    required this.latestVersionCode,
    required this.latestVersionName,
    required this.whatsNewAr,
    required this.storeUrl,
    this.forceUpdate = false,
  });
}

/// Senior Play Store Release Helper:
/// 1) Non-blocking Soft Update Banner backed by optional Firestore `app_config/android`.
/// 2) Respectful, non-intrusive Play Store Review prompt shown AT MOST ONCE after
///    the user has genuinely used the app across 4+ distinct calendar days.
class AppReleaseHelper {
  static final AppReleaseHelper _instance = AppReleaseHelper._internal();
  factory AppReleaseHelper() => _instance;
  AppReleaseHelper._internal();

  static const int currentBuildNumber = 34;
  static const String defaultPlayStoreUrl =
      'https://play.google.com/store/apps/details?id=com.philo626.copticcompanion';

  static const String _kActiveDaysKey = 'orthodoxia_active_days_v1';
  static const String _kReviewDoneKey = 'orthodoxia_review_prompt_handled_v1';
  static const String _kDismissedUpdateKey = 'orthodoxia_dismissed_update_code_v1';

  /// Fetches optional `app_config/android` doc from Firestore.
  /// Returns an [AppUpdateNotice] ONLY if `latestVersionCode > currentBuildNumber`
  /// and the user hasn't dismissed this version code yet.
  Future<AppUpdateNotice?> checkForSoftUpdate() async {
    if (!FirebaseService().isFirebaseReady) return null;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('app_config')
          .doc('android')
          .get();
      if (!snap.exists) return null;
      final data = snap.data();
      if (data == null) return null;

      final latestCode = (data['latestVersionCode'] as num?)?.toInt() ?? 0;
      if (latestCode <= currentBuildNumber) return null;

      final forceUpdate = data['forceUpdate'] == true;
      if (!forceUpdate) {
        final prefs = await SharedPreferences.getInstance();
        final dismissed = prefs.getInt(_kDismissedUpdateKey) ?? 0;
        if (dismissed >= latestCode) return null;
      }

      final rawUrl = '${data['storeUrl'] ?? defaultPlayStoreUrl}'.trim();
      final safeUrl = SecurityGuardService.isSafeExternalUrl(rawUrl)
          ? rawUrl
          : defaultPlayStoreUrl;

      return AppUpdateNotice(
        latestVersionCode: latestCode,
        latestVersionName: '${data['latestVersionName'] ?? ''}'.trim(),
        whatsNewAr: '${data['whatsNewAr'] ?? 'تحسينات وميزات جديدة متاحة الآن على Google Play'}'.trim(),
        storeUrl: safeUrl,
        forceUpdate: forceUpdate,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> dismissUpdateNotice(int versionCode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kDismissedUpdateKey, versionCode);
    } catch (_) {}
  }

  /// Tracks distinct calendar days of use; returns true only once when >= 4 days reached.
  Future<bool> recordActiveDayAndCheckReview({DateTime? nowOverride}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_kReviewDoneKey) == true) return false;

      final now = nowOverride ?? DateTime.now();
      final dayKey =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final days = (prefs.getStringList(_kActiveDaysKey) ?? const <String>[]).toSet();
      if (!days.contains(dayKey)) {
        days.add(dayKey);
        await prefs.setStringList(_kActiveDaysKey, days.toList());
      }
      return days.length >= 4;
    } catch (_) {
      return false;
    }
  }

  Future<void> markReviewHandled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kReviewDoneKey, true);
    } catch (_) {}
  }

  Future<void> openStoreListing([String? customUrl]) async {
    final target = (customUrl != null && SecurityGuardService.isSafeExternalUrl(customUrl))
        ? customUrl
        : defaultPlayStoreUrl;
    try {
      await launchUrl(Uri.parse(target), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }
}
