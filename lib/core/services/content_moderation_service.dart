import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_palette.dart';
import 'firebase_service.dart';
import 'security_guard_service.dart';

/// Google Play UGC Compliance & Community Safety Service:
/// - Immediately hides reported/offensive items locally (`SharedPreferences`)
/// - Submits structured abuse reports to Firestore `content_reports` (write-only)
///   for review across «محتاجين / عندنا» and «حائط الصلوات».
class ContentModerationService {
  static final ContentModerationService _instance =
      ContentModerationService._internal();
  factory ContentModerationService() => _instance;
  ContentModerationService._internal();

  static const String _hiddenPrefsKey = 'ugc_hidden_items_v1';
  final FirebaseService _firebase = FirebaseService();
  final Set<String> _hiddenKeys = {};
  bool _loaded = false;

  static const List<({String id, String label})> reportReasons = [
    (id: 'personal_phone_or_data', label: 'رقم تليفون أو بيانات شخصية'),
    (id: 'inappropriate_content', label: 'محتوى غير لائق أو مسيء'),
    (id: 'spam_or_commercial', label: 'إعلان تجاري أو سبام'),
    (id: 'hide_only', label: 'إخفاء من قائمتي فقط'),
  ];

  static String _compositeKey(String targetType, String targetId) =>
      '$targetType::$targetId';

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_hiddenPrefsKey) ?? const <String>[];
      _hiddenKeys.addAll(saved);
    } catch (_) {}
  }

  bool isHidden(String targetType, String targetId) {
    return _hiddenKeys.contains(_compositeKey(targetType, targetId));
  }

  Future<void> hideLocally(String targetType, String targetId) async {
    await ensureLoaded();
    _hiddenKeys.add(_compositeKey(targetType, targetId));
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_hiddenPrefsKey, _hiddenKeys.toList());
    } catch (_) {}
  }

  Future<void> clearHiddenForTests() async {
    _hiddenKeys.clear();
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_hiddenPrefsKey);
    } catch (_) {}
  }

  Future<bool> submitReportAndHide({
    required String targetType, // 'church_resource' | 'prayer_request'
    required String targetId,
    required String reasonId,
  }) async {
    await hideLocally(targetType, targetId);
    if (reasonId == 'hide_only') return true;

    final uid = _firebase.currentUser?.uid;
    if (!_firebase.isFirebaseReady || uid == null) {
      // Already hidden locally even if user is offline or browsing anonymously
      return true;
    }

    if (!SecurityGuardService().allowAction('ugc_report',
        cooldown: const Duration(seconds: 3))) {
      return true;
    }

    try {
      await FirebaseFirestore.instance.collection('content_reports').add({
        'targetType': targetType == 'prayer_request'
            ? 'prayer_request'
            : 'church_resource',
        'targetId': SecurityGuardService.sanitizeText(targetId, maxLength: 100),
        'reason': SecurityGuardService.sanitizeText(reasonId, maxLength: 60),
        'reporterUid': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) {
      return true;
    }
  }

  /// Displays a clean Arabic report-and-hide dialog and invokes [onHidden] immediately on confirm.
  static Future<void> showReportAndHideDialog(
    BuildContext context, {
    required String targetType,
    required String targetId,
    required String itemTitle,
    required VoidCallback onHidden,
  }) async {
    final p = context.palette;
    String selectedReason = reportReasons.first.id;
    HapticFeedback.selectionClick();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: p.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: p.goldBorder),
          ),
          title: Row(
            children: [
              Icon(Icons.flag_outlined, color: p.crimson, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'إبلاغ أو إخفاء المنشور',
                  style: GoogleFonts.amiri(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'سيتم إخفاء هذا المنشور فوراً من جهازك، وإرسال البلاغ لمراجعة الإدارة عند اختيار سبب:',
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    color: p.inkSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 10),
                for (final r in reportReasons)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setDialogState(() => selectedReason = r.id),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 9),
                        decoration: BoxDecoration(
                          color: selectedReason == r.id
                              ? p.goldSoft
                              : p.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selectedReason == r.id ? p.gold : p.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              selectedReason == r.id
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              size: 18,
                              color: selectedReason == r.id
                                  ? p.accent
                                  : p.inkMuted,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                r.label,
                                style: GoogleFonts.cairo(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: p.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('إلغاء',
                  style: GoogleFonts.cairo(color: p.inkSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: p.crimson,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                selectedReason == 'hide_only' ? 'إخفاء الآن' : 'إبلاغ وإخفاء',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;
    await ContentModerationService().submitReportAndHide(
      targetType: targetType,
      targetId: targetId,
      reasonId: selectedReason,
    );
    onHidden();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          selectedReason == 'hide_only'
              ? 'تم إخفاء المنشور من قائمتك ✓'
              : 'تم إرسال البلاغ وإخفاء المنشور فوراً — شكراً لحرصك على أمان المجتمع 🛡️',
          style: GoogleFonts.cairo(fontSize: 12.5),
        ),
      ),
    );
  }
}
