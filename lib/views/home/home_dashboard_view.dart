import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/services/app_release_helper.dart';
import '../../core/services/coptic_calendar_service.dart';
import '../../core/services/coptic_fast_service.dart';
import '../../core/services/home_widget_sync_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/patron_saint_service.dart';
import '../../core/services/reading_state_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/luxe_widgets.dart';
import 'widgets/share_verse_dialog.dart';
import '../../core/widgets/sacred_artwork_cards.dart';
import '../../core/widgets/sacred_celebration_overlay.dart';
import '../../core/widgets/saint_icon_avatar.dart';
import '../../core/widgets/sapphire_home_widgets.dart';
import '../../models/agpeya_model.dart';
import '../../models/katameros_model.dart';
import '../../providers/bible_provider.dart';
import '../../providers/spiritual_tracker_provider.dart';
import '../../providers/theme_provider.dart';
import '../bible/bible_reader_view.dart';
import '../bible/bible_reading_plans_view.dart';
import '../search/global_smart_search_view.dart';
import '../spiritual/daily_quiet_time_view.dart';
import '../spiritual/jesus_prayer_rope_view.dart';
import '../spiritual/seasonal_challenges_view.dart';
import '../spiritual/spiritual_pharmacy_view.dart';
import '../spiritual/widgets/nativity_kiahk_seasonal_cards.dart';
import '../community/church_resources_view.dart';
import '../community/prayer_wall_view.dart';
import '../community/trivia_game_view.dart';
import '../confession/fathers_directory_view.dart';
import '../confession/my_father_schedule_view.dart';
import '../conscience/conscience_exam_view.dart';
import '../coptic_academy/coptic_academy_view.dart';
import '../icons/christ_icons_gallery_view.dart';
import '../liturgical/agpeya_reader_view.dart';
import '../liturgical/fractions_library_view.dart';
import '../liturgical/katameros_view.dart';
import '../liturgical/raising_of_incense_view.dart';
import '../liturgical/remember_them_view.dart';
import '../liturgical/tasbeha_pascha_view.dart';
import '../liturgies/learn_response_view.dart';
import '../onboarding/auth_view.dart';
import '../prayer_rope/coptic_prayer_rope_view.dart';
import '../priest/priest_navigation_shell.dart';
import '../profile/profile_settings_view.dart';
import '../spiritual_tracker/communion_readiness_view.dart';
import '../spiritual_tracker/spiritual_tracker_view.dart';
import '../synaxarium/coptic_birthday_saints_view.dart';
import '../synaxarium/my_patron_saint_view.dart';
import '../synaxarium/synaxarium_daily_view.dart';
import '../treasures/church_history_view.dart';
import '../treasures/church_time_travel_view.dart';
import '../treasures/liturgical_encyclopedia_view.dart';
import '../treasures/madayeh_library_view.dart';
import '../treasures/patristic_sayings_view.dart';
import '../treasures/sermons_library_view.dart';
import '../treasures/service_notebook_view.dart';

/// Concept #2 («ليالي السماء» — Midnight Royal Sapphire & Soft Gold) Home Screen:
/// - Dynamic Morning / Midday / Evening / Night sky atmosphere & greeting
/// - Scroll-driven Parallax Hero Sanctuary Card with Animated Progress Ring
/// - Staggered card entrance animations & Hero transitions to destination screens
/// - Offline Lottie celebration when completing prayers / spiritual habits
/// - Crisp Haptic Feedback + IBM Plex Sans Arabic (UI) & Amiri (Verses/Spiritual)
class HomeDashboardView extends StatefulWidget {
  final void Function(int tabIndex, {int? subTab}) onNavigateTab;

  const HomeDashboardView({super.key, required this.onNavigateTab});

  @override
  State<HomeDashboardView> createState() => _HomeDashboardViewState();
}

class _HomeDashboardViewState extends State<HomeDashboardView>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  late final AnimationController _staggerCtrl;

  KatamerosDay? _katameros;
  List<AgpeyaHour> _agpeyaHours = [];
  AppUpdateNotice? _updateNotice;
  bool _updateDialogShown = false;
  bool _showReviewCard = false;
  String _treasureFilter = 'all'; // 'all' | 'worship' | 'heritage' | 'spiritual' | 'service'

  static const Map<String, String> _agpeyaLabels = {
    'prime': 'صلاة باكر',
    'terce': 'صلاة الثالثة',
    'sext': 'صلاة السادسة',
    'none': 'صلاة التاسعة',
    'vespers': 'صلاة الغروب',
    'compline': 'صلاة النوم',
    'midnight': 'صلاة نصف الليل',
  };

  @override
  void initState() {
    super.initState();
    _staggerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 860),
    )..forward();
    _loadData();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _maybeAskNotificationPermission(),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _staggerCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      await Future.wait([
        CopticCalendarService.ensureLectionaryLoaded(),
        PatronSaintService.ensureLoaded(),
        ReadingStateService().ensureLoaded(),
      ]);
      final katamerosRaw =
          await rootBundle.loadString('assets/data/katameros.json');
      _katameros = KatamerosDay.fromJson(jsonDecode(katamerosRaw));

      try {
        final agpeyaRaw =
            await rootBundle.loadString('assets/data/agpeya.json');
        _agpeyaHours = (jsonDecode(agpeyaRaw) as List)
            .map((e) => AgpeyaHour.fromJson(e))
            .toList();
      } catch (_) {}

      final releaseHelper = AppReleaseHelper();
      _updateNotice = await releaseHelper.checkForSoftUpdate();
      _showReviewCard = await releaseHelper.recordActiveDayAndCheckReview();
      if (mounted) {
        final tp = context.read<SpiritualTrackerProvider>();
        HomeWidgetSyncService().syncToHomeWidget(
          streakDays: tp.activeStreakDays,
          prayedToday: tp.todayLog.hasAnyActivity,
        );
      }
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() {});
        if (_updateNotice != null && !_updateDialogShown) {
          _updateDialogShown = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _updateNotice != null) {
              _showBigUpdateDialog(_updateNotice!);
            }
          });
        }
      }
    }
  }

  void _showBigUpdateDialog(AppUpdateNotice notice) {
    final p = context.palette;
    showDialog<void>(
      context: context,
      barrierDismissible: !notice.forceUpdate,
      barrierColor: const Color(0xFF040814).withValues(alpha: 0.78),
      builder: (ctx) => PopScope(
        canPop: !notice.forceUpdate,
        child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: p.isDark
                    ? const [Color(0xFF132247), Color(0xFF0A1329)]
                    : [p.surface, p.surfaceElevated],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: p.gold.withValues(alpha: 0.65),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF000000).withValues(alpha: 0.45),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Glowing App Crest
                Container(
                  width: 82,
                  height: 82,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: p.gold, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: p.gold.withValues(alpha: 0.35),
                        blurRadius: 22,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/app_launcher_icon.png',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: p.goldSoft,
                        child: Icon(Icons.system_update_rounded, color: p.gold, size: 38),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (notice.latestVersionName.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: p.goldSoft,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: p.goldBorder),
                    ),
                    child: Text(
                      'الإصدار الجديد ${notice.latestVersionName} ✨',
                      style: AppTypography.ui(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: p.gold,
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                Text(
                  'في تحديث جديد نزل لأرثوذكسيا!',
                  textAlign: TextAlign.center,
                  style: AppTypography.sacred(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.surfaceSubtle.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.border),
                  ),
                  child: Text(
                    notice.whatsNewAr,
                    textAlign: TextAlign.center,
                    style: AppTypography.ui(
                      fontSize: 13.8,
                      fontWeight: FontWeight.w600,
                      color: p.inkSecondary,
                      height: 1.65,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      AppReleaseHelper().openStoreListing(notice.storeUrl);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: p.gold,
                      foregroundColor: const Color(0xFF0A1224),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.download_rounded, size: 22),
                    label: Text(
                      'حدّث التطبيق دلوقتي من Google Play',
                      style: AppTypography.ui(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0A1224),
                      ),
                    ),
                  ),
                ),
                if (!notice.forceUpdate) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      if (mounted) setState(() => _updateNotice = null);
                    },
                    child: Text(
                      'خليني أحدّث بعدين.. بس الأحسن ليك إنك تحدّث دلوقتي',
                      textAlign: TextAlign.center,
                      style: AppTypography.ui(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.inkMuted,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _firstNameOrEmpty() {
    final storage = StorageService();
    if (!storage.hasCustomUserName()) return '';
    final raw = storage.getUserName().trim();
    if (raw.isEmpty || raw == 'ضيف أرثوذكسيا' || raw == 'صديق أرثوذكسيا') {
      return '';
    }
    return raw.split(RegExp(r'\s+')).first;
  }

  void _openRecommendedAgpeyaHour(String hourId) {
    HapticFeedback.mediumImpact();
    final matched = _agpeyaHours.where((h) => h.id == hourId).toList();
    if (matched.isNotEmpty) {
      Navigator.push(
        context,
        luxeRoute(
          AgpeyaReaderView(hour: matched.first, allHours: _agpeyaHours),
        ),
      );
      return;
    }
    widget.onNavigateTab(1, subTab: 1);
  }

  Future<void> _maybeAskNotificationPermission() async {
    final storage = StorageService();
    if (storage.isNotificationPromptShown()) return;
    await storage.setNotificationPromptShown(true);
    if (!mounted) return;

    bool wantDailyVerse = true;
    bool wantFamilyPrayer = false;
    final p = context.palette;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: p.surface,
          title: Text(
            'تذكير هادي لصلاتك ويومك',
            style: AppTypography.sacred(
              fontWeight: FontWeight.bold,
              fontSize: 22,
              color: p.ink,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'اختار التنبيهات الهادية اللي تفكّرك بربنا من غير إزعاج:',
                style: AppTypography.ui(fontSize: 13, color: p.inkSecondary),
              ),
              const SizedBox(height: 10),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: p.accent,
                checkColor: p.onAccent,
                value: wantDailyVerse,
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  setDlg(() => wantDailyVerse = v ?? false);
                },
                title: Text(
                  'آية النهاردة وقول شفيعك',
                  style: AppTypography.ui(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: p.ink,
                  ),
                ),
                subtitle: Text(
                  'الصبح الساعة ٨:٠٠ ص',
                  style: AppTypography.ui(fontSize: 11.5, color: p.inkMuted),
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: p.accent,
                checkColor: p.onAccent,
                value: wantFamilyPrayer,
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  setDlg(() => wantFamilyPrayer = v ?? false);
                },
                title: Text(
                  'تذكير صلاة البيت بالليل',
                  style: AppTypography.ui(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: p.ink,
                  ),
                ),
                subtitle: Text(
                  'بالليل الساعة ٩:٠٠ م (اختياري)',
                  style: AppTypography.ui(fontSize: 11.5, color: p.inkMuted),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('بعدين', style: AppTypography.ui(color: p.inkMuted)),
            ),
            ElevatedButton(
              onPressed: () async {
                HapticFeedback.mediumImpact();
                Navigator.pop(ctx);
                if (wantDailyVerse || wantFamilyPrayer) {
                  await NotificationService().requestPermission();
                }
                await storage.setDailyVerseNotificationEnabled(wantDailyVerse);
                await storage.setFamilyPrayerReminderEnabled(wantFamilyPrayer);
                await NotificationService().syncScheduledNotifications();
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  /// Sleek 1-Tap Quick Daily Rule Bottom Sheet triggered by tapping the Progress Ring!
  void _showQuickRuleCheckInSheet(BuildContext context) {
    final p = context.palette;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Consumer<SpiritualTrackerProvider>(
        builder: (_, prov, _) {
          final rule = prov.spiritualRule;
          final today = prov.todayLog;
          final done = prov.todayRuleCompletedCount;
          final total = prov.todayRuleTotalCount;

          return ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
                decoration: BoxDecoration(
                  color: p.surface.withValues(alpha: p.isDark ? 0.94 : 0.98),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(28)),
                  border: Border(
                    top: BorderSide(color: p.goldBorder, width: 1.1),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 4,
                          decoration: BoxDecoration(
                            color: p.border,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'قانوني النهاردة',
                                  style: AppTypography.sacred(
                                    fontSize: 23,
                                    fontWeight: FontWeight.bold,
                                    color: p.ink,
                                  ),
                                ),
                                Text(
                                  'علّم بضغطة واحدة — أنجزت ${toArabicDigits('$done من $total')}',
                                  style: AppTypography.ui(
                                    fontSize: 12.5,
                                    color: p.inkSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              Navigator.pop(ctx);
                              Navigator.push(
                                context,
                                luxeRoute(const SpiritualTrackerView()),
                              );
                            },
                            icon: Icon(Icons.edit_note_rounded,
                                size: 18, color: p.gold),
                            label: Text(
                              'النوتة كاملة',
                              style: AppTypography.ui(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: p.gold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final hourId in rule.agpeyaHourIds)
                            _quickToggleTile(
                              p: p,
                              label: _agpeyaLabels[hourId] ?? hourId,
                              done:
                                  today.completedAgpeyaHourIds.contains(hourId),
                              onTap: () {
                                final wasDone = today.completedAgpeyaHourIds
                                    .contains(hourId);
                                prov.toggleAgpeyaHour(hourId);
                                if (!wasDone) {
                                  final completedAll =
                                      prov.todayProgressScore >= 1.0;
                                  SacredCelebrationOverlay.show(
                                    context,
                                    title: completedAll
                                        ? 'أتممت قانونك اليوم ☦'
                                        : 'الرب يتقبل صلاتك ☦',
                                    subtitle: _agpeyaLabels[hourId],
                                  );
                                } else {
                                  HapticFeedback.selectionClick();
                                }
                              },
                            ),
                          if (rule.trackBible)
                            _quickToggleTile(
                              p: p,
                              label: 'قراءة الإنجيل',
                              done: today.bibleChaptersRead > 0,
                              onTap: () {
                                final wasDone = today.bibleChaptersRead > 0;
                                prov.toggleBibleToday();
                                if (!wasDone) {
                                  SacredCelebrationOverlay.show(
                                    context,
                                    title: 'بارك الرب قراءتك ☦',
                                    subtitle: 'كلمة الله سراج لرجلك',
                                  );
                                } else {
                                  HapticFeedback.selectionClick();
                                }
                              },
                            ),
                          if (rule.trackHeartPrayer)
                            _quickToggleTile(
                              p: p,
                              label: 'خلوة وصلاة خاصة',
                              done: today.personalPrayerMinutes > 0,
                              onTap: () {
                                final wasDone = today.personalPrayerMinutes > 0;
                                prov.toggleHeartPrayerToday();
                                if (!wasDone) {
                                  SacredCelebrationOverlay.show(
                                    context,
                                    title: 'الرب يتقبل صلاتك ☦',
                                  );
                                } else {
                                  HapticFeedback.selectionClick();
                                }
                              },
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _quickToggleTile({
    required AppPalette p,
    required String label,
    required bool done,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: done
              ? p.gold.withValues(alpha: p.isDark ? 0.22 : 0.16)
              : p.surfaceSubtle,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: done ? p.gold : p.border,
            width: done ? 1.3 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              done
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 18,
              color: done ? p.gold : p.inkMuted,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: AppTypography.ui(
                fontSize: 13,
                fontWeight: done ? FontWeight.w700 : FontWeight.w500,
                color: done ? p.ink : p.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openPersonalGuarded(BuildContext context, String label, Widget page) {
    HapticFeedback.lightImpact();
    if (StorageService().isGuestMode()) {
      final p = context.palette;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: p.surface,
          title: Text(
            'قسم خاص ($label)',
            style: AppTypography.sacred(
              fontWeight: FontWeight.bold,
              color: p.ink,
              fontSize: 21,
            ),
          ),
          content: Text(
            'أنت داخل كزائر دلوقتي. عشان تحفظ نوتة الاعتراف ونوتتك الروحية بخصوصية وأمان على موبايلك، سجّل دخول الأول.',
            style: AppTypography.ui(
              color: p.inkSecondary,
              fontSize: 13,
              height: 1.55,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('بعدين', style: AppTypography.ui(color: p.inkMuted)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(context, luxeRoute(const AuthView()));
              },
              child: const Text('تسجيل الدخول'),
            ),
          ],
        ),
      );
      return;
    }
    Navigator.push(context, luxeRoute(page));
  }

  void _showFastingInfoSheet(BuildContext context, CopticFastStatus fast) {
    HapticFeedback.selectionClick();
    final p = context.palette;
    showModalBottomSheet(
      context: context,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              fast.title.isNotEmpty
                  ? fast.title
                  : (fast.isFastingToday
                      ? (fast.fishAllowed
                          ? 'النهاردة صوم مسموح فيه بالسمك'
                          : 'النهاردة صوم نباتي')
                      : 'النهاردة فطار'),
              style: AppTypography.sacred(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              fast.abstinenceGuide.isNotEmpty
                  ? '${fast.abstinenceGuide}\n${fast.spiritualMessage}'
                  : 'حسب تقويم الكنيسة القبطية الأرثوذكسية.',
              style: AppTypography.ui(
                fontSize: 13.5,
                color: p.inkSecondary,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final themeProv = context.watch<ThemeProvider>();
    final trackerProv = context.watch<SpiritualTrackerProvider>();

    final now = DateTime.now();
    final atmosphere =
        SkyAtmosphere.forTime(now, firstName: _firstNameOrEmpty());
    final copticCivil = CopticCalendarService.todayCivil(now);
    final copticToday = CopticCalendarService.todayLiturgical(now);
    final isAfterVespers = CopticCalendarService.isAfterVespers(now);
    final fast = CopticFastService.getTodayFastStatus(now);
    final todayVerse = NotificationService.getTodayVerse(
      now,
      StorageService().getUserVerseSalt(),
    );

    final saint =
        PatronSaintService.getSaintById(StorageService().getPatronSaintId());
    final saintImgUrl = PatronSaintService.getImageUrlForSaint(saint);
    final dailyQuote = PatronSaintService.getDailyQuote(saint.id);

    final doneCount = trackerProv.todayRuleCompletedCount;
    final totalCount = trackerProv.todayRuleTotalCount;

    final st = StorageService();
    final isPriest = st.isPriestRole();
    final hasFather = st.getConfessionFatherUid().isNotEmpty;

    return Scaffold(
      backgroundColor: p.canvas,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 0. Dynamic Sky Atmosphere Gradient + Parallax Starlight Motes
          AnimatedBuilder(
            animation: _scrollController,
            builder: (_, _) {
              final offset =
                  _scrollController.hasClients ? _scrollController.offset : 0.0;
              return Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, -0.78 - (offset * 0.0005).clamp(-0.2, 0.25)),
                    radius: 1.25,
                    colors: p.isDark
                        ? atmosphere.skyGlowColorsDark
                        : atmosphere.skyGlowColorsLight,
                  ),
                ),
                child: CustomPaint(
                  painter: SapphireStarlightPainter(
                    scrollOffset: offset,
                    isDark: p.isDark,
                  ),
                ),
              );
            },
          ),

          // Main Scrollable Sanctuary Content
          SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: SingleChildScrollView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 118),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. TOP HEADER — Dynamic Greeting + Date + Fasting Pill + Glass Action Circles
                      StaggeredReveal(
                        controller: _staggerCtrl,
                        index: 0,
                        child: _buildHeader(
                          p: p,
                          themeProv: themeProv,
                          atmosphere: atmosphere,
                          copticCivil: copticCivil,
                          copticToday: copticToday,
                          isAfterVespers: isAfterVespers,
                          fast: fast,
                          saintImgUrl: saintImgUrl,
                        ),
                      ),

                      if (_updateNotice != null) ...[
                        const SizedBox(height: 12),
                        _buildSoftUpdateBanner(p),
                      ],

                      const SizedBox(height: 14),

                      // 1A. ROYAL UNIVERSAL COPTIC SEARCH ENTRY PILL (11 Engines)
                      StaggeredReveal(
                        controller: _staggerCtrl,
                        index: 1,
                        child: _buildUniversalSearchSpotlight(p),
                      ),

                      const SizedBox(height: 14),

                      // 1B. AUTOMATIC SEASONAL NATIVITY FAST & KIAHK SANCTUARY CARD
                      StaggeredReveal(
                        controller: _staggerCtrl,
                        index: 1,
                        child: const NativityKiahkHomeCard(),
                      ),

                      // 2. CALM ROYAL SANCTUARY HERO CARD (Parallax + Amiri Verse + Animated Ring + Gold CTA)
                      StaggeredReveal(
                        controller: _staggerCtrl,
                        index: 1,
                        child: _buildHeroSanctuaryCard(
                          p: p,
                          atmosphere: atmosphere,
                          verseText: todayVerse.text,
                          verseRef: todayVerse.reference,
                          doneCount: doneCount,
                          totalCount: totalCount,
                        ),
                      ),

                      const SizedBox(height: 16),

                      // 3. WIDE FEATURED CARD — «الخولاجي المقدس والقداسات»
                      StaggeredReveal(
                        controller: _staggerCtrl,
                        index: 2,
                        child: _buildWideLiturgiesCard(p),
                      ),

                      const SizedBox(height: 14),

                      // 4. TWO SIDE-BY-SIDE ILLUSTRATED CARDS — «القطمارس اليومي» & «السنكسار اليومي» (Hero Transitions!)
                      StaggeredReveal(
                        controller: _staggerCtrl,
                        index: 3,
                        child: SizedBox(
                          height: (148 *
                                  MediaQuery.textScalerOf(context)
                                      .scale(1.0)
                                      .clamp(1.0, 1.4))
                              .ceilToDouble(),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: _buildTwinReadingCard(
                                  p: p,
                                  heroTag: 'hero_katameros_icon',
                                  imageAsset: 'assets/images/thumb_katameros.jpg',
                                  icon: Icons.menu_book_rounded,
                                  title: 'القطمارس اليومي',
                                  subtitle: 'قراءات القداس والمزامير',
                                  onTap: () {
                                    if (_katameros != null) {
                                      Navigator.push(
                                        context,
                                        luxeRoute(
                                          KatamerosView(katameros: _katameros!),
                                        ),
                                      );
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildTwinReadingCard(
                                  p: p,
                                  heroTag: 'hero_synaxarium_icon',
                                  imageAsset:
                                      'assets/images/thumb_synaxarium.jpg',
                                  icon: Icons.history_edu_rounded,
                                  title: 'السنكسار اليومي',
                                  subtitle: isAfterVespers
                                      ? 'تذكار بكرة (عشية)'
                                      : toArabicDigits(copticToday.formatted),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      luxeRoute(const SynaxariumDailyView()),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // 5. FOUR CIRCULAR QUICK-ACCESS GLASS TILES (Concept #2 Signature Row)
                      StaggeredReveal(
                        controller: _staggerCtrl,
                        index: 4,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _buildCircularQuickTile(
                                p: p,
                                icon: Icons.auto_stories_rounded,
                                label: 'الأجبية',
                                onTap: () =>
                                    widget.onNavigateTab(1, subTab: 1),
                              ),
                            ),
                            Expanded(
                              child: _buildCircularQuickTile(
                                p: p,
                                heroTag: 'hero_tracker_icon',
                                icon: Icons.edit_note_rounded,
                                label: 'نوتتي الروحية',
                                onTap: () => Navigator.push(
                                  context,
                                  luxeRoute(const SpiritualTrackerView()),
                                ),
                              ),
                            ),
                            Expanded(
                              child: _buildCircularQuickTile(
                                p: p,
                                icon: Icons.event_available_rounded,
                                label: isPriest ? 'لوحة أبونا' : 'مواعيد أبونا',
                                onTap: () async {
                                  if (isPriest) {
                                    Navigator.of(context).pushAndRemoveUntil(
                                      luxeRoute(const PriestNavigationShell()),
                                      (_) => false,
                                    );
                                    return;
                                  }
                                  await Navigator.push(
                                    context,
                                    luxeRoute(
                                      hasFather
                                          ? const MyFatherScheduleView()
                                          : const FathersDirectoryView(),
                                    ),
                                  );
                                  if (mounted) setState(() {});
                                },
                              ),
                            ),
                            Expanded(
                              child: _buildCircularQuickTile(
                                p: p,
                                heroTag: 'hero_retreat_icon',
                                icon: Icons.schedule_rounded,
                                label: 'خلوة ٥ دقايق',
                                onTap: () => Navigator.push(
                                  context,
                                  luxeRoute(const DailyQuietTimeView()),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // 6. CONTEXTUAL STRIPS (Only shown when relevant) + PATRON SAINT + ALL TREASURES
                      StaggeredReveal(
                        controller: _staggerCtrl,
                        index: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildDailySpiritualHubGrid(p),
                            _buildUpcomingFeastStrip(p),
                            _buildAbounaExerciseStrip(p),
                            _buildBibleResumeStrip(p),
                            _buildPatronSaintCard(
                              p: p,
                              saintName: saint.shortName,
                              saintImgUrl: saintImgUrl,
                              quote: dailyQuote.quote,
                            ),
                            if (_showReviewCard) ...[
                              const SizedBox(height: 12),
                              _buildReviewCard(p),
                            ],
                            const SizedBox(height: 24),
                            _buildTreasuresAndServiceShowcase(p),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUniversalSearchSpotlight(AppPalette p) {
    return PressScale(
      scale: 0.985,
      onTap: () {
        HapticFeedback.lightImpact();
        Navigator.push(
          context,
          luxeRoute(const GlobalSmartSearchView()),
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: p.gold.withValues(alpha: p.isDark ? 0.55 : 0.42),
              width: 1.15,
            ),
            boxShadow: [
              BoxShadow(
                color: p.gold.withValues(alpha: p.isDark ? 0.12 : 0.08),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Opacity(
                  opacity: p.isDark ? 0.28 : 0.14,
                  child: Image.asset(
                    'assets/images/banner_universal_search.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerRight,
                      end: Alignment.centerLeft,
                      colors: p.isDark
                          ? [
                              const Color(0xFF162447).withValues(alpha: 0.88),
                              const Color(0xFF0E1730).withValues(alpha: 0.92),
                            ]
                          : [
                              const Color(0xFFFFFCF5).withValues(alpha: 0.90),
                              const Color(0xFFF6EDD9).withValues(alpha: 0.92),
                            ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [p.gold, p.gold.withValues(alpha: 0.78)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.search_rounded,
                        color: Color(0xFF0A1224),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ابحث في كل كنوز أرثوذكسيا...',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.ui(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: p.ink,
                            ),
                          ),
                          Text(
                            'الكتاب المقدس • الخولاجي • الإبصلمودية • ٧٥٦ كتاب • الألحان',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.ui(
                              fontSize: 10.5,
                              color: p.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: p.gold.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: p.gold.withValues(alpha: 0.45),
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        '١١ قسماً',
                        style: AppTypography.ui(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: p.gold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader({
    required AppPalette p,
    required ThemeProvider themeProv,
    required SkyAtmosphere atmosphere,
    required CopticDate copticCivil,
    required CopticDate copticToday,
    required bool isAfterVespers,
    required CopticFastStatus fast,
    required String saintImgUrl,
  }) {
    final fastLabel = !fast.isFastingToday
        ? 'فطار'
        : (fast.fishAllowed ? 'صوم بسمك' : 'صوم نباتي');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                atmosphere.greeting,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.ui(
                  fontSize: 22.5,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${toArabicDigits(copticCivil.formatted)} • ${copticCivil.seasonName}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.ui(
                  fontSize: 12.5,
                  color: p.inkSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () => _showFastingInfoSheet(context, fast),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            p.gold,
                            p.gold.withValues(alpha: 0.85),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: p.gold.withValues(alpha: 0.24),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Text(
                        fastLabel,
                        style: AppTypography.ui(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: p.onAccent,
                        ),
                      ),
                    ),
                  ),
                  if (isAfterVespers && copticToday.day != copticCivil.day)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: p.surface.withValues(alpha: 0.82),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: p.border, width: 0.9),
                      ),
                      child: Text(
                        'عشية ${toArabicDigits('${copticToday.day}')} ${copticToday.monthName}',
                        style: AppTypography.ui(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: p.inkSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _glassCircleIcon(
              p: p,
              icon: Icons.search_rounded,
              tooltip: 'دوّر في التطبيق',
              onTap: () => Navigator.push(
                context,
                luxeRoute(const GlobalSmartSearchView()),
              ),
            ),
            const SizedBox(width: 8),
            _glassCircleIcon(
              p: p,
              icon: p.isDark
                  ? Icons.wb_sunny_outlined
                  : Icons.dark_mode_outlined,
              tooltip: p.isDark ? 'الوضع النهاري' : 'وضع ليالي السماء',
              onTap: () {
                themeProv.setThemeMode(
                  p.isDark ? AppThemeMode.lightParchment : AppThemeMode.darkGold,
                );
              },
            ),
            const SizedBox(width: 8),
            Tooltip(
              message: 'حسابي والإعدادات',
              child: PressScale(
                onTap: () async {
                  await Navigator.push(
                    context,
                    luxeRoute(const ProfileSettingsView()),
                  );
                  if (mounted) setState(() {});
                },
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: p.gold.withValues(alpha: 0.85),
                      width: 1.4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: p.gold.withValues(alpha: 0.16),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: SaintIconAvatar(
                    imageUrl: saintImgUrl,
                    size: 35,
                    shape: SaintAvatarShape.circle,
                    showBorder: false,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _glassCircleIcon({
    required AppPalette p,
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: PressScale(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: p.isDark
                ? const Color(0xFF18243E).withValues(alpha: 0.82)
                : p.surface,
            border: Border.all(
              color: p.isDark
                  ? Colors.white.withValues(alpha: 0.14)
                  : p.border,
              width: 1,
            ),
          ),
          child: Icon(
            icon,
            size: 19,
            color: p.isDark ? p.gold : p.ink,
          ),
        ),
      ),
    );
  }

  Widget _buildHeroSanctuaryCard({
    required AppPalette p,
    required SkyAtmosphere atmosphere,
    required String verseText,
    required String verseRef,
    required int doneCount,
    required int totalCount,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: const Color(0xFFEAC774).withValues(alpha: p.isDark ? 0.42 : 0.55),
          width: 1.15,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF050A18).withValues(alpha: p.isDark ? 0.52 : 0.18),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
          BoxShadow(
            color: const Color(0xFFEAC774).withValues(alpha: p.isDark ? 0.10 : 0.08),
            blurRadius: 22,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(27),
        child: Stack(
          children: [
            // Deep Midnight Royal Sapphire Gradient Canvas
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF1B2E58),
                      Color(0xFF142244),
                      Color(0xFF0E1730),
                    ],
                  ),
                ),
              ),
            ),

            // Parallax Sacred Backdrop Image (subtle depth on scroll!)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _scrollController,
                builder: (_, child) {
                  final scrollOffset = _scrollController.hasClients
                      ? _scrollController.offset
                      : 0.0;
                  final dy = (scrollOffset * 0.28).clamp(-36.0, 48.0);
                  return Transform.translate(
                    offset: Offset(0, dy),
                    child: Transform.scale(
                      scale: 1.16,
                      child: child,
                    ),
                  );
                },
                child: Opacity(
                  opacity: 0.24,
                  child: SafeAssetImage(
                    atmosphere.heroImageAsset,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),

            // Top Luminous Champagne-Gold Horizon Glow (Concept #2 signature sheen!)
            Positioned(
              top: -38,
              left: 0,
              right: 0,
              height: 92,
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.topCenter,
                      radius: 0.9,
                      colors: [
                        const Color(0xFFF6DF9E).withValues(alpha: 0.42),
                        const Color(0xFFEAC774).withValues(alpha: 0.12),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Subtle Share Verse Button in top-left corner
            Positioned(
              top: 10,
              left: 10,
              child: IconButton(
                tooltip: 'شارك الآية كصورة',
                onPressed: () {
                  HapticFeedback.lightImpact();
                  ShareVerseDialog.show(
                    context,
                    headerBadge: 'آية النهاردة من أرثوذكسيا',
                    verseText: verseText,
                    reference: verseRef,
                  );
                },
                icon: Icon(
                  Icons.ios_share_rounded,
                  size: 18,
                  color: const Color(0xFFEAC774).withValues(alpha: 0.85),
                ),
              ),
            ),

            // Calm Centered Hero Sanctuary Content
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 28, 22, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    verseText,
                    textAlign: TextAlign.center,
                    style: AppTypography.sacred(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFFAF6EE),
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    toArabicDigits(verseRef),
                    textAlign: TextAlign.center,
                    style: AppTypography.ui(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFFAEC0E0),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Animated Progress Ring (tap for 1-tap rule check-in + Lottie celebration!)
                  Center(
                    child: Tooltip(
                      message: 'اضغط لتحديث قانونك اليومي',
                      child: AnimatedProgressRing(
                        completed: doneCount,
                        total: totalCount,
                        size: 86,
                        onTap: () => _showQuickRuleCheckInSheet(context),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Signature Champagne-Gold Pill CTA Button
                  PressScale(
                    scale: 0.97,
                    onTap: () =>
                        _openRecommendedAgpeyaHour(atmosphere.agpeyaHourId),
                    child: Container(
                      height: 52,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        gradient: const LinearGradient(
                          begin: Alignment.centerRight,
                          end: Alignment.centerLeft,
                          colors: [
                            Color(0xFFF1D489),
                            Color(0xFFE3BC63),
                            Color(0xFFD6A84C),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFEAC774).withValues(alpha: 0.34),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          atmosphere.ctaLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.ui(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF0A1224),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Prominent Direct Button for «نوتتي الروحية» right in the Hero!
                  PressScale(
                    scale: 0.98,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.push(
                        context,
                        luxeRoute(const SpiritualTrackerView()),
                      );
                    },
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        color: const Color(0xFF0B152C).withValues(alpha: 0.62),
                        border: Border.all(
                          color: const Color(0xFFEAC774).withValues(alpha: 0.55),
                          width: 1.15,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.edit_note_rounded,
                            size: 19,
                            color: Color(0xFFF6DF9E),
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              'افتح نوتتي الروحية ✦',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.ui(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFFFAF6EE),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWideLiturgiesCard(AppPalette p) {
    return SacredArtworkBannerCard(
      title: 'الخولاجي المقدس والقداسات',
      subtitle: 'رفع البخور • الباسيلي • الغريغوري • الكيرلسي',
      imageAsset: 'assets/images/home_liturgies_sanctuary.jpg',
      icon: Icons.church_outlined,
      badge: 'الهيكل والقداس الإلهي',
      minHeight: 112,
      onTap: () => widget.onNavigateTab(1, subTab: 0),
    );
  }

  Widget _buildTwinReadingCard({
    required AppPalette p,
    required String heroTag,
    required String imageAsset,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return PressScale(
      scale: 0.97,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 144),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: p.isDark
                ? const Color(0xFFEAC774).withValues(alpha: 0.30)
                : p.goldBorder.withValues(alpha: 0.55),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF050A18)
                  .withValues(alpha: p.isDark ? 0.44 : 0.15),
              blurRadius: 15,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: Stack(
            children: [
              Positioned.fill(
                child: SafeAssetImage(imageAsset, fit: BoxFit.cover),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.46, 1.0],
                      colors: [
                        const Color(0xFF0A1328).withValues(alpha: 0.36),
                        const Color(0xFF0B152C).withValues(alpha: 0.78),
                        const Color(0xFF081022).withValues(alpha: 0.95),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 15),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Hero(
                      tag: heroTag,
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0A1328).withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color:
                                const Color(0xFFEAC774).withValues(alpha: 0.50),
                          ),
                        ),
                        child: Icon(
                          icon,
                          color: const Color(0xFFF3D891),
                          size: 23,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: AppTypography.ui(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFFFAF6EE),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: AppTypography.ui(
                        fontSize: 11,
                        color: const Color(0xFFC8D6EC),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCircularQuickTile({
    required AppPalette p,
    String? heroTag,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final circleBadge = Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: p.isDark
            ? const Color(0xFF17223B).withValues(alpha: 0.90)
            : p.surface,
        border: Border.all(
          color: p.isDark
              ? Colors.white.withValues(alpha: 0.13)
              : p.border,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, color: p.gold, size: 24),
    );

    return PressScale(
      scale: 0.94,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          heroTag != null
              ? Hero(tag: heroTag, child: circleBadge)
              : circleBadge,
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTypography.ui(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: p.inkSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPatronSaintCard({
    required AppPalette p,
    required String saintName,
    required String saintImgUrl,
    required String quote,
  }) {
    return PressScale(
      scale: 0.985,
      onTap: () async {
        await Navigator.push(context, luxeRoute(const MyPatronSaintView()));
        if (mounted) setState(() {});
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.isDark
              ? const Color(0xFF131D34).withValues(alpha: 0.88)
              : p.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.border),
        ),
        child: Row(
          children: [
            Hero(
              tag: 'hero_patron_saint',
              child: SaintIconAvatar(
                imageUrl: saintImgUrl,
                size: 52,
                shape: SaintAvatarShape.arch,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'شفيعي • $saintName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.ui(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: p.gold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '«$quote»',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.sacred(
                      fontSize: 16,
                      height: 1.45,
                      color: p.ink,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_left_rounded, size: 19, color: p.inkMuted),
          ],
        ),
      ),
    );
  }

  Widget _buildTreasuresAndServiceShowcase(AppPalette p) {
    final worshipItems = <SacredShowcaseItem>[
      SacredShowcaseItem(
        title: 'التسبحة والبصخة',
        subtitle: 'الإبصلمودية السنوية وكيهك والبصخة',
        imageAsset: 'assets/images/banner_tasbeha.jpg',
        icon: Icons.auto_awesome_rounded,
        badge: 'الإبصلمودية',
        onTap: () => widget.onNavigateTab(1, subTab: 2),
      ),
      SacredShowcaseItem(
        title: 'رفع بخور عشية وباكر',
        subtitle: 'الخدمة كاملة بالقبطي والمعرّب والعربي',
        imageAsset: 'assets/images/home_liturgies_sanctuary.jpg',
        icon: Icons.local_fire_department_rounded,
        badge: 'قبطي ومعرّب',
        onTap: () =>
            Navigator.push(context, luxeRoute(const RaisingOfIncenseView())),
      ),
      SacredShowcaseItem(
        title: 'صلوات القِسَم (٣٩)',
        subtitle: 'قسمة كل عيد وصوم وموسم كنسي',
        imageAsset: 'assets/images/thumb_cyril.jpg',
        icon: Icons.format_list_bulleted_rounded,
        badge: '٣٩ قسمة',
        onTap: () =>
            Navigator.push(context, luxeRoute(const FractionsLibraryView())),
      ),
      SacredShowcaseItem(
        title: 'الطقوس والأسرار',
        subtitle: 'المعمودية • الإكليل • القنديل • اللقان',
        imageAsset: 'assets/images/banner_sacraments.jpg',
        icon: Icons.volunteer_activism_rounded,
        badge: '٨ أسرار',
        onTap: () => widget.onNavigateTab(1, subTab: 3),
      ),
      SacredShowcaseItem(
        title: 'اتعلّم المرد معايا',
        subtitle: 'اتدرّب على مردات القداس والألحان',
        imageAsset: 'assets/images/thumb_hymns.jpg',
        icon: Icons.school_rounded,
        badge: '٣٠٥ لحن',
        onTap: () =>
            Navigator.push(context, luxeRoute(const LearnResponseView())),
      ),
      SacredShowcaseItem(
        title: 'شرح الطقس القبطي',
        subtitle: 'معاني رموز وأدوات المذبح والكنيسة',
        imageAsset: 'assets/images/home_treasures_manuscript.jpg',
        icon: Icons.menu_book_rounded,
        badge: 'الموسوعة',
        onTap: () => Navigator.push(
          context,
          luxeRoute(const LiturgicalEncyclopediaView()),
        ),
      ),
    ];

    final heritageItems = <SacredShowcaseItem>[
      SacredShowcaseItem(
        title: 'الكنيسة عبر الزمن ٣٦٠°',
        subtitle: 'شاهد الأديرة والكنائس بين الماضي واليوم',
        imageAsset: 'assets/images/home_church_history.jpg',
        icon: Icons.vrpano_rounded,
        badge: 'جولة ٣٦٠°',
        onTap: () =>
            Navigator.push(context, luxeRoute(const ChurchTimeTravelView())),
      ),
      SacredShowcaseItem(
        title: 'أيقونات السيد المسيح',
        subtitle: 'أيقونات قبطية وتأملات هادية',
        imageAsset: 'assets/images/christ_pantocrator.jpg',
        icon: Icons.collections_outlined,
        badge: '٨ أيقونات',
        onTap: () => Navigator.push(
          context,
          luxeRoute(const ChristIconsGalleryView()),
        ),
      ),
      SacredShowcaseItem(
        title: 'المدائح والتماجيد',
        subtitle: 'مدائح العذراء والقديسين بفلترة الحروف',
        imageAsset: 'assets/images/banner_madayeh.jpg',
        icon: Icons.library_music_rounded,
        badge: '٣٨٥ مديحاً',
        onTap: () =>
            Navigator.push(context, luxeRoute(const MadayehLibraryView())),
      ),
      SacredShowcaseItem(
        title: 'أقوال الآباء',
        subtitle: 'بستان الرهبان وتعاليم قديسي الكنيسة',
        imageAsset: 'assets/images/thumb_fathers.jpg',
        icon: Icons.format_quote_rounded,
        badge: '١٤٠ قول',
        onTap: () =>
            Navigator.push(context, luxeRoute(const PatristicSayingsView())),
      ),
      SacredShowcaseItem(
        title: 'مكتبة العظات الصوتية',
        subtitle: 'البابا شنودة • أبونا داود • أبونا بيشوي',
        imageAsset: 'assets/images/banner_sermons.jpg',
        icon: Icons.headphones_rounded,
        badge: '٧٦ عظة',
        onTap: () =>
            Navigator.push(context, luxeRoute(const SermonsLibraryView())),
      ),
      SacredShowcaseItem(
        title: 'تاريخ الكنيسة والمجامع',
        subtitle: 'من مارمرقس الرسول عبر العصور',
        imageAsset: 'assets/images/home_cathedral_dome.jpg',
        icon: Icons.account_balance_rounded,
        badge: 'التاريخ',
        onTap: () =>
            Navigator.push(context, luxeRoute(const ChurchHistoryView())),
      ),
    ];

    final spiritualGridItems = <SacredShowcaseItem>[
      SacredShowcaseItem(
        title: 'نوتة الاعتراف',
        subtitle: 'خاصة ومشفّرة بخصوصية تامة على موبايلك',
        imageAsset: 'assets/images/banner_confession.jpg',
        icon: Icons.lock_outline_rounded,
        badge: 'مشفّرة',
        onTap: () => _openPersonalGuarded(
          context,
          'نوتة الاعتراف',
          const ConscienceExamView(),
        ),
      ),
      SacredShowcaseItem(
        title: 'الاستعداد للتناول',
        subtitle: 'تابع آخر اعتراف وتناول واستعدادك',
        imageAsset: 'assets/images/thumb_basil.jpg',
        icon: Icons.checklist_rounded,
        badge: 'متابعة',
        onTap: () => Navigator.push(
          context,
          luxeRoute(const CommunionReadinessView()),
        ),
      ),
      SacredShowcaseItem(
        title: 'اذكرهم يا رب',
        subtitle: 'دفتر صلاتك لحبايبك بالاسم',
        imageAsset: 'assets/images/home_cathedral_dome.jpg',
        icon: Icons.favorite_outline_rounded,
        badge: 'دفتر صلاة',
        onTap: () =>
            Navigator.push(context, luxeRoute(const RememberThemView())),
      ),
      SacredShowcaseItem(
        title: 'قديسين يوم ميلادك',
        subtitle: 'اعرف ميلادك القبطي وشفعاء يومك',
        imageAsset: 'assets/images/thumb_synaxarium.jpg',
        icon: Icons.cake_rounded,
        badge: 'ميلادك القبطي',
        onTap: () => Navigator.push(
          context,
          luxeRoute(const CopticBirthdaySaintsView()),
        ),
      ),
    ];

    final serviceGridItems = <SacredShowcaseItem>[
      SacredShowcaseItem(
        title: 'كشكول الخدمة',
        subtitle: 'أفكار وتحضير دروس مدارس الأحد والاجتماعات',
        imageAsset: 'assets/images/bible_cover.jpg',
        icon: Icons.edit_note_rounded,
        badge: 'مدارس الأحد',
        onTap: () =>
            Navigator.push(context, luxeRoute(const ServiceNotebookView())),
      ),
      SacredShowcaseItem(
        title: 'حائط الصلاة',
        subtitle: 'اطلب صلاة وصلّي مع إخوتك',
        imageAsset: 'assets/images/christ_calming_storm.jpg',
        icon: Icons.groups_rounded,
        badge: 'شركة صلاة',
        onTap: () => Navigator.push(context, luxeRoute(const PrayerWallView())),
      ),
      SacredShowcaseItem(
        title: 'اتعلّم القبطي',
        subtitle: '٣٢ حرف قبطي بالبطاقات والتدريبات',
        imageAsset: 'assets/images/banner_coptic_academy.jpg',
        icon: Icons.translate_rounded,
        badge: '٣٢ حرفاً',
        onTap: () =>
            Navigator.push(context, luxeRoute(const CopticAcademyView())),
      ),
      SacredShowcaseItem(
        title: 'مسابقات مع أصحابك',
        subtitle: 'أونلاين • التحدي اليومي • تلمذة الشمامسة',
        imageAsset: 'assets/images/banner_trivia.jpg',
        icon: Icons.emoji_events_rounded,
        badge: 'أونلاين',
        onTap: () => Navigator.push(
          context,
          luxeRoute(
            const TitledPage(
              title: 'المسابقات القبطية',
              child: TriviaGameView(),
            ),
          ),
        ),
      ),
    ];

    const filters = <({String id, String label})>[
      (id: 'all', label: 'الكل (٢٢)'),
      (id: 'worship', label: 'الطقس والعبادة'),
      (id: 'heritage', label: 'التراث والمكتبة'),
      (id: 'spiritual', label: 'حياتي الروحية'),
      (id: 'service', label: 'الخدمة والكنيسة'),
    ];

    final showWorship =
        _treasureFilter == 'all' || _treasureFilter == 'worship';
    final showHeritage =
        _treasureFilter == 'all' || _treasureFilter == 'heritage';
    final showSpiritual =
        _treasureFilter == 'all' || _treasureFilter == 'spiritual';
    final showService =
        _treasureFilter == 'all' || _treasureFilter == 'service';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Main Banner Header for All Church Treasures & Service
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: p.isDark
                ? const Color(0xFF131D34).withValues(alpha: 0.85)
                : p.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: p.goldBorder.withValues(alpha: 0.65)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'كنوز كنيستنا القبطية والخدمة',
                style: AppTypography.sacred(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'كل أقسام العبادة والتراث وحياتك الروحية والخدمة واضحة ومنظّمة قدامك',
                style: AppTypography.ui(
                  fontSize: 12,
                  color: p.inkSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (final f in filters)
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _treasureFilter = f.id);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: _treasureFilter == f.id
                              ? p.gold
                              : p.surfaceSubtle,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: _treasureFilter == f.id ? p.gold : p.border,
                          ),
                        ),
                        child: Text(
                          f.label,
                          style: AppTypography.ui(
                            fontSize: 11.5,
                            fontWeight: _treasureFilter == f.id
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: _treasureFilter == f.id
                                ? const Color(0xFF0A1224)
                                : p.inkSecondary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),

        if (showWorship) ...[
          const SizedBox(height: 20),
          const SacredSectionHeader(
            title: 'كنوز الطقس والعبادة',
            subtitle: 'التسبحة • رفع البخور • القِسَم • الأسرار • المردات',
            countLabel: '٦ كنوز',
          ),
          const SizedBox(height: 12),
          SacredArtworkTwoColumnGrid(items: worshipItems),
        ],

        if (showHeritage) ...[
          const SizedBox(height: 22),
          const SacredSectionHeader(
            title: 'التراث والمدائح والمكتبة',
            subtitle: '٣٦٠° • الأيقونات • المدائح • أقوال الآباء • العظات',
            countLabel: '٦ كنوز',
          ),
          const SizedBox(height: 12),
          SacredArtworkTwoColumnGrid(items: heritageItems),
        ],

        if (showSpiritual) ...[
          const SizedBox(height: 22),
          const SacredSectionHeader(
            title: 'حياتي الروحية مع الله',
            subtitle: 'صلاة يسوع • الاعتراف • الاستعداد للتناول • شفعاء ميلادك',
            countLabel: '٥ أدوات',
          ),
          const SizedBox(height: 12),
          SacredArtworkBannerCard(
            title: 'صلاة يسوع والمطانيات',
            subtitle: 'خيط صلاة يسوع • ٤١ كيرياليسون • عداد المطانيات الهادئ',
            imageAsset: 'assets/images/home_prayer_rope.jpg',
            icon: Icons.spa_rounded,
            badge: 'صلاة يسوع القبطية',
            minHeight: 114,
            onTap: () => Navigator.push(
              context,
              luxeRoute(const CopticPrayerRopeView()),
            ),
          ),
          const SizedBox(height: 11),
          SacredArtworkTwoColumnGrid(items: spiritualGridItems),
        ],

        if (showService) ...[
          const SizedBox(height: 22),
          const SacredSectionHeader(
            title: 'الخدمة والشركة الكنسية',
            subtitle: 'شبكة الكنائس • كشكول الخدمة • حائط الصلاة • القبطي • المسابقات',
            countLabel: '٥ خدمات',
          ),
          const SizedBox(height: 12),
          SacredArtworkBannerCard(
            title: 'محتاجين / عندنا — شبكة موارد الكنائس',
            subtitle: 'تشارك الكتب والمعدات وخدام الإشارة بين الكنائس بأمان بدون أرقام شخصية',
            imageAsset: 'assets/images/home_service_fellowship.jpg',
            icon: Icons.handshake_rounded,
            badge: 'الخدمة المشتركة',
            minHeight: 114,
            onTap: () => Navigator.push(
              context,
              luxeRoute(const ChurchResourcesView()),
            ),
          ),
          const SizedBox(height: 11),
          SacredArtworkTwoColumnGrid(items: serviceGridItems),
        ],
      ],
    );
  }

  Widget _buildSoftUpdateBanner(AppPalette p) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: p.goldSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.gold.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          Icon(Icons.system_update_rounded, color: p.gold, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'إصدار جديد من أرثوذكسيا${_updateNotice!.latestVersionName.isNotEmpty ? ' (${_updateNotice!.latestVersionName})' : ''}',
                  style: AppTypography.ui(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                  ),
                ),
                Text(
                  _updateNotice!.whatsNewAr,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.ui(fontSize: 11, color: p.inkSecondary),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              HapticFeedback.lightImpact();
              AppReleaseHelper().openStoreListing(_updateNotice!.storeUrl);
            },
            child: Text(
              'تحديث',
              style: AppTypography.ui(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: p.accent,
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.close_rounded, size: 17, color: p.inkMuted),
            onPressed: () {
              final code = _updateNotice!.latestVersionCode;
              setState(() => _updateNotice = null);
              AppReleaseHelper().dismissUpdateNotice(code);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(AppPalette p) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.goldBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.star_rounded, color: p.gold, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'لو «أرثوذكسيا» بتساعدك في صلاتك اليومية',
                  style: AppTypography.ui(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'تقييمك السريع على Google Play بيساعد أسر وشباب أكتر يلاقوا التطبيق بسهولة.',
            style: AppTypography.ui(fontSize: 11.5, color: p.inkSecondary),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    setState(() => _showReviewCard = false);
                    AppReleaseHelper().markReviewHandled();
                    AppReleaseHelper().openStoreListing(
                      'https://play.google.com/store/apps/details?id=com.philo626.copticcompanion',
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.star_rate_rounded, size: 18),
                  label: Text(
                    'تقييم على المتجر',
                    style: AppTypography.ui(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () {
                  setState(() => _showReviewCard = false);
                  AppReleaseHelper().markReviewHandled();
                },
                child: Text(
                  'لاحقاً',
                  style: AppTypography.ui(fontSize: 12, color: p.inkMuted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAbounaExerciseStrip(AppPalette p) {
    final st = StorageService();
    final isPriest = st.isPriestRole();
    final exercise = st.getActiveSpiritualExercise().trim();
    if (isPriest || exercise.isEmpty) return const SizedBox.shrink();

    final now = DateTime.now();
    final todayIso =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final doneDays = st.getSpiritualExerciseDoneDays();
    final doneToday = doneDays.contains(todayIso);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: doneToday ? p.sage.withValues(alpha: 0.14) : p.goldSoft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: doneToday ? p.sage : p.goldBorder),
        ),
        child: Row(
          children: [
            Icon(
              doneToday ? Icons.task_alt_rounded : Icons.spa_rounded,
              size: 20,
              color: doneToday ? p.sage : p.gold,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doneDays.isNotEmpty
                        ? 'تدريبك من أبونا • واظبت ${toArabicDigits('${doneDays.length}')} يوم'
                        : 'تدريبك الروحي من قدس أبونا',
                    style: AppTypography.ui(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: doneToday ? p.sage : p.gold,
                    ),
                  ),
                  Text(
                    exercise,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.ui(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: p.ink,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () async {
                final wasDone = doneToday;
                await st.toggleSpiritualExerciseDoneToday(todayIso);
                if (!mounted) return;
                setState(() {});
                if (!wasDone) {
                  SacredCelebrationOverlay.show(
                    context,
                    title: 'بارك الله جهادك ☦',
                    subtitle: 'تم تسجيل تدريبك الروحي اليوم',
                  );
                } else {
                  HapticFeedback.selectionClick();
                }
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: doneToday ? p.sage : p.accent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  doneToday ? 'تم ✓' : 'عملته',
                  style: AppTypography.ui(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: doneToday ? Colors.white : p.onAccent,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDailySpiritualHubGrid(AppPalette p) {
    final items = [
      (
        icon: Icons.favorite_outline_rounded,
        title: 'حاسس بإيه دلوقتي؟',
        subtitle: 'مزمور وآية لحالتك',
        color: const Color(0xFF3A7BB8),
        onTap: () => Navigator.push(context, luxeRoute(const SpiritualPharmacyView())),
      ),
      (
        icon: Icons.radio_button_checked_rounded,
        title: 'صلاة يسوع',
        subtitle: 'عُقد صلاة تفاعلية',
        color: p.gold,
        onTap: () => Navigator.push(context, luxeRoute(const JesusPrayerRopeView())),
      ),
      (
        icon: Icons.emoji_events_outlined,
        title: 'تحديات المواسم',
        subtitle: 'الصوم الكبير • كيهك',
        color: const Color(0xFF8B5CF6),
        onTap: () => Navigator.push(context, luxeRoute(const SeasonalChallengesView())),
      ),
      (
        icon: Icons.auto_stories_outlined,
        title: 'خطط الكتاب المقدس',
        subtitle: 'صمّم خطتك ومع صحابك',
        color: const Color(0xFF3E8E63),
        onTap: () => Navigator.push(context, luxeRoute(const BibleReadingPlansView())),
      ),
    ];

    Widget buildCard(({IconData icon, String title, String subtitle, Color color, VoidCallback onTap}) it) {
      return Expanded(
        child: PressScale(
          onTap: () {
            HapticFeedback.selectionClick();
            it.onTap();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: it.color.withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: it.color.withValues(alpha: p.isDark ? 0.20 : 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(it.icon, size: 18, color: it.color),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        it.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.ui(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                        ),
                      ),
                      Text(
                        it.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.ui(
                          fontSize: 9.8,
                          color: p.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        children: [
          Row(
            children: [
              buildCard(items[0]),
              const SizedBox(width: 9),
              buildCard(items[1]),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              buildCard(items[2]),
              const SizedBox(width: 9),
              buildCard(items[3]),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingFeastStrip(AppPalette p) {
    final now = DateTime.now();
    final todayUtc = DateTime.utc(now.year, now.month, now.day);
    final events = <Map<String, dynamic>>[
      ...CopticCalendarService.getMovableFeastsForYear(now.year),
      ...CopticCalendarService.getMovableFeastsForYear(now.year + 1),
    ];

    Map<String, dynamic>? upcoming;
    int? daysUntil;
    for (final ev in events) {
      final dt = ev['date'] as DateTime?;
      if (dt == null) continue;
      final evUtc = DateTime.utc(dt.year, dt.month, dt.day);
      final diff = evUtc.difference(todayUtc).inDays;
      if (diff >= 0 && diff <= 14) {
        if (daysUntil == null || diff < daysUntil) {
          daysUntil = diff;
          upcoming = ev;
        }
      }
    }

    if (upcoming == null || daysUntil == null) {
      return const SizedBox.shrink();
    }

    final name = '${upcoming['name'] ?? ''}';
    final type = '${upcoming['type'] ?? 'feast'}';
    final isFast = type == 'fast';
    final badgeText = daysUntil == 0
        ? 'النهاردة ☦'
        : (daysUntil == 1
            ? 'بكرا'
            : (daysUntil == 2
                ? 'باقي يومين'
                : 'باقي ${toArabicDigits('$daysUntil')} أيام'));
    final accentColor = isFast ? p.crimson : p.gold;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PressScale(
        scale: 0.985,
        onTap: () {
          Navigator.push(
            context,
            luxeRoute(const TasbehaPaschaView(initialTab: 2)),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: isFast ? p.crimsonSoft : p.goldSoft,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: accentColor.withValues(alpha: 0.45),
              width: 1.1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isFast ? Icons.spa_rounded : Icons.celebration_rounded,
                  size: 18,
                  color: accentColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      daysUntil == 0
                          ? 'مناسبة النهاردة في الكنيسة'
                          : 'المناسبة القبطية القادمة',
                      style: AppTypography.ui(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                      ),
                    ),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.ui(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: p.ink,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badgeText,
                  style: AppTypography.ui(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isFast ? Colors.white : const Color(0xFF0A1224),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBibleResumeStrip(AppPalette p) {
    return ValueListenableBuilder<int>(
      valueListenable: ReadingStateService().revisionNotifier,
      builder: (context, _, _) {
        final last = ReadingStateService().lastBible;
        if (last == null) return const SizedBox.shrink();
        final lastAbbrev = '${last['abbrev'] ?? ''}';
        final lastName = '${last['name'] ?? ''}';
        final lastChapter = (last['chapter'] as num?)?.toInt() ?? 1;
        if (lastAbbrev.isEmpty || lastName.isEmpty) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: PressScale(
            scale: 0.985,
            onTap: () async {
              final bibleProv = context.read<BibleProvider>();
              await bibleProv.loadBible();
              final matched =
                  bibleProv.allBooks.where((b) => b.abbrev == lastAbbrev);
              if (matched.isNotEmpty) {
                bibleProv.setCurrentBookAndChapter(matched.first, lastChapter);
                if (!context.mounted) return;
                Navigator.push(context, luxeRoute(const BibleReaderView()));
              }
            },
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.goldBorder),
              ),
              child: Row(
                children: [
                  Icon(Icons.bookmark_added_rounded, size: 19, color: p.gold),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'كمّل قراية: $lastName — أصحاح ${toArabicDigits('$lastChapter')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.ui(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: p.ink,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_left_rounded, size: 18, color: p.inkMuted),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
