import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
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
import '../../core/widgets/blessing_poster_studio_sheet.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sacred_section_banner.dart';
import '../../core/widgets/saint_icon_avatar.dart';
import '../../models/katameros_model.dart';
import '../../providers/bible_provider.dart';
import '../../providers/spiritual_tracker_provider.dart';
import '../../providers/theme_provider.dart';
import '../bible/bible_reader_view.dart';
import '../community/church_resources_view.dart';
import '../community/prayer_wall_view.dart';
import '../community/trivia_game_view.dart';
import '../confession/fathers_directory_view.dart';
import '../confession/my_father_schedule_view.dart';
import '../conscience/conscience_exam_view.dart';
import '../coptic_academy/coptic_academy_view.dart';
import '../icons/christ_icons_gallery_view.dart';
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
import '../search/global_search_view.dart';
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
import 'spiritual_prescription_view.dart';

class HomeDashboardView extends StatefulWidget {
  final void Function(int tabIndex, {int? subTab}) onNavigateTab;

  const HomeDashboardView({super.key, required this.onNavigateTab});

  @override
  State<HomeDashboardView> createState() => _HomeDashboardViewState();
}

class _HomeDashboardViewState extends State<HomeDashboardView> {
  KatamerosDay? _katameros;
  AppUpdateNotice? _updateNotice;
  bool _showReviewCard = false;

  @override
  void initState() {
    super.initState();
    _loadData();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAskNotificationPermission());
  }

  Future<void> _loadData() async {
    try {
      await Future.wait([
        CopticCalendarService.ensureLectionaryLoaded(),
        PatronSaintService.ensureLoaded(),
        ReadingStateService().ensureLoaded(),
      ]);
      final katamerosRaw = await rootBundle.loadString('assets/data/katameros.json');
      _katameros = KatamerosDay.fromJson(jsonDecode(katamerosRaw));
      final releaseHelper = AppReleaseHelper();
      _updateNotice = await releaseHelper.checkForSoftUpdate();
      _showReviewCard = await releaseHelper.recordActiveDayAndCheckReview();
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() {});
      }
    }
  }

  ({String hourTitle, String subtitle, String imageAsset}) _currentLiturgicalMoment() {
    final h = DateTime.now().hour;
    if (h >= 5 && h < 9) {
      return (
        hourTitle: 'صلاة باكر',
        subtitle: 'ابدأ يومك بهدوء ومزامير الصبح',
        imageAsset: 'assets/images/christ_good_shepherd.jpg',
      );
    } else if (h >= 9 && h < 12) {
      return (
        hourTitle: 'صلاة التالتة',
        subtitle: 'وقفة صلاة سريعة في وسط الشغل',
        imageAsset: 'assets/images/christ_pantocrator.jpg',
      );
    } else if (h >= 12 && h < 15) {
      return (
        hourTitle: 'صلاة السادسة',
        subtitle: 'دقيقة سلام في نص اليوم',
        imageAsset: 'assets/images/christ_pantocrator.jpg',
      );
    } else if (h >= 15 && h < 17) {
      return (
        hourTitle: 'صلاة التاسعة',
        subtitle: 'خلوة هادية آخر النهار',
        imageAsset: 'assets/images/christ_good_shepherd.jpg',
      );
    } else if (h >= 17 && h < 20) {
      return (
        hourTitle: 'صلاة الغروب',
        subtitle: 'بداية يوم قبطي جديد بسلام',
        imageAsset: 'assets/images/christ_resurrection.jpg',
      );
    } else if (h >= 20 && h < 23) {
      return (
        hourTitle: 'صلاة النوم',
        subtitle: 'سلّم يومك في إيد ربنا قبل ما تنام',
        imageAsset: 'assets/images/christ_resurrection.jpg',
      );
    }
    return (
      hourTitle: 'صلاة نص الليل',
      subtitle: 'سهرة هادية وتسبيح حلو مع الكنيسة',
      imageAsset: 'assets/images/christ_resurrection.jpg',
    );
  }

  String _timeGreeting() {
    final storage = StorageService();
    final hasName = storage.hasCustomUserName();
    final firstName = hasName ? storage.getUserName().split(' ').first : '';
    final h = DateTime.now().hour;
    final prefix = (h >= 5 && h < 12)
        ? 'صباح الخير والبركة'
        : (h >= 12 && h < 17)
            ? 'سلام ونعمة'
            : 'مساء السلام والبركة';
    return firstName.isNotEmpty ? '$prefix يا $firstName' : prefix;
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
            style: GoogleFonts.amiri(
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
                style: GoogleFonts.cairo(fontSize: 13, color: p.inkSecondary),
              ),
              const SizedBox(height: 10),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: p.accent,
                checkColor: p.onAccent,
                value: wantDailyVerse,
                onChanged: (v) => setDlg(() => wantDailyVerse = v ?? false),
                title: Text(
                  'آية النهاردة وقول شفيعك',
                  style: GoogleFonts.cairo(fontSize: 13.5, fontWeight: FontWeight.w600, color: p.ink),
                ),
                subtitle: Text(
                  'الصبح الساعة ٨:٠٠ ص',
                  style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkMuted),
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: p.accent,
                checkColor: p.onAccent,
                value: wantFamilyPrayer,
                onChanged: (v) => setDlg(() => wantFamilyPrayer = v ?? false),
                title: Text(
                  'تذكير صلاة البيت بالليل',
                  style: GoogleFonts.cairo(fontSize: 13.5, fontWeight: FontWeight.w600, color: p.ink),
                ),
                subtitle: Text(
                  'بالليل الساعة ٩:٠٠ م (اختياري)',
                  style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkMuted),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('بعدين', style: GoogleFonts.cairo(color: p.inkMuted)),
            ),
            ElevatedButton(
              onPressed: () async {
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

  void _openPersonalGuarded(BuildContext context, String label, Widget page) {
    if (StorageService().isGuestMode()) {
      final p = context.palette;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: p.surface,
          title: Text(
            'قسم خاص ($label)',
            style: GoogleFonts.amiri(
              fontWeight: FontWeight.bold,
              color: p.ink,
              fontSize: 21,
            ),
          ),
          content: Text(
            'أنت داخل كزائر دلوقتي. عشان تحفظ نوتة الاعتراف ونوتتك الروحية بخصوصية وأمان على موبايلك، سجّل دخول الأول.',
            style: GoogleFonts.cairo(color: p.inkSecondary, fontSize: 13, height: 1.55),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('بعدين', style: GoogleFonts.cairo(color: p.inkMuted)),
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
                decoration: BoxDecoration(color: p.border, borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              fast.title.isNotEmpty
                  ? fast.title
                  : (fast.isFastingToday
                      ? (fast.fishAllowed ? 'النهاردة صوم مسموح فيه بالسمك' : 'النهاردة صوم نباتي')
                      : 'النهاردة فطار'),
              style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.bold, color: p.ink),
            ),
            const SizedBox(height: 8),
            Text(
              fast.abstinenceGuide.isNotEmpty
                  ? '${fast.abstinenceGuide}\n${fast.spiritualMessage}'
                  : 'حسب تقويم الكنيسة القبطية الأرثوذكسية.',
              style: GoogleFonts.cairo(fontSize: 13.5, color: p.inkSecondary, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }

  /// Organized categorized directory sheet keeping ALL 20+ extra treasures & tools
  /// neatly grouped in 1 calm place so the Home screen stays peaceful & breathable!
  void _showAllTreasuresSheet(BuildContext context) {
    final p = context.palette;

    final groups = <({
      String title,
      List<({String title, String sub, IconData icon, VoidCallback onTap})> items
    })>[
      (
        title: 'الصلوات والطقوس',
        items: [
          (
            title: 'القداسات والأجبية',
            sub: 'الباسيلي • الغريغوري • الكيرلسي • السبع صلوات',
            icon: Icons.church_rounded,
            onTap: () {
              Navigator.pop(context);
              widget.onNavigateTab(1, subTab: 0);
            },
          ),
          (
            title: 'التسبحة والبصخة',
            sub: 'الإبصلمودية الكيهكية والسنوية وأسبوع الآلام',
            icon: Icons.auto_awesome_rounded,
            onTap: () {
              Navigator.pop(context);
              widget.onNavigateTab(1, subTab: 2);
            },
          ),
          (
            title: 'رفع بخور عشية وباكر',
            sub: 'الخدمة كاملة بالقبطي والمعرّب والعربي',
            icon: Icons.local_fire_department_rounded,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, luxeRoute(const RaisingOfIncenseView()));
            },
          ),
          (
            title: 'صلوات القِسَم (٣٩)',
            sub: 'قسمة كل عيد وصوم وموسم',
            icon: Icons.format_list_bulleted_rounded,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, luxeRoute(const FractionsLibraryView()));
            },
          ),
          (
            title: 'الطقوس والأسرار',
            sub: 'المعمودية • الإكليل • القنديل • اللقان',
            icon: Icons.volunteer_activism_rounded,
            onTap: () {
              Navigator.pop(context);
              widget.onNavigateTab(1, subTab: 3);
            },
          ),
          (
            title: 'شرح الطقس القبطي',
            sub: 'معاني رموز وأدوات المذبح والكنيسة',
            icon: Icons.menu_book_rounded,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, luxeRoute(const LiturgicalEncyclopediaView()));
            },
          ),
        ],
      ),
      (
        title: 'المكتبة والمدائح والعظات',
        items: [
          (
            title: 'الكتاب المقدس والتفسير',
            sub: '٧٣ سفر بالتفسير الفوري لكل آية',
            icon: Icons.auto_stories_rounded,
            onTap: () {
              Navigator.pop(context);
              widget.onNavigateTab(2, subTab: 0);
            },
          ),
          (
            title: 'المدائح والتماجيد (٣٨٥)',
            sub: 'مدائح العذراء وأبو سيفين والقديسين بفلترة الحروف بنظام أورذوكسي',
            icon: Icons.library_music_rounded,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, luxeRoute(const MadayehLibraryView()));
            },
          ),
          (
            title: 'أقوال الآباء',
            sub: 'بستان الرهبان وتعاليم قديسي الكنيسة',
            icon: Icons.format_quote_rounded,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, luxeRoute(const PatristicSayingsView()));
            },
          ),
          (
            title: 'مكتبة العظات الصوتية',
            sub: 'البابا شنودة • أبونا داود لمعي • أبونا بيشوي كامل',
            icon: Icons.headphones_rounded,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, luxeRoute(const SermonsLibraryView()));
            },
          ),
          (
            title: 'الكنيسة عبر الزمن (٣٦٠° وأرشيف)',
            sub: 'اسحب الشريط الزمني وشاهد المعلقة ومارجرجس والأنبا أنطونيوس وأبو سرجة في عصرين',
            icon: Icons.vrpano_rounded,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, luxeRoute(const ChurchTimeTravelView()));
            },
          ),
          (
            title: 'تاريخ الكنيسة والمجامع',
            sub: 'من مارمرقس الرسول عبر العصور',
            icon: Icons.account_balance_rounded,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, luxeRoute(const ChurchHistoryView()));
            },
          ),
        ],
      ),
      (
        title: 'حياتي الروحية والخدمة',
        items: [
          (
            title: 'محتاجين / عندنا — شبكة موارد الكنائس',
            sub: 'تشارك المعدات والكتب وخدام الإشارة بين الكنائس بدون أرقام شخصية',
            icon: Icons.handshake_rounded,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, luxeRoute(const ChurchResourcesView()));
            },
          ),
          (
            title: 'اتولدت إمتى؟ قديسين يوم ميلادك',
            sub: 'اعرف تاريخ ميلادك القبطي وقديسين السنكسار في يومك',
            icon: Icons.cake_rounded,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, luxeRoute(const CopticBirthdaySaintsView()));
            },
          ),
          (
            title: 'صلاة يسوع والمطانيات',
            sub: 'خيط صلاة يسوع • ٤١ كيرياليسون • عداد المطانيات',
            icon: Icons.spa_rounded,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, luxeRoute(const CopticPrayerRopeView()));
            },
          ),
          (
            title: 'اذكرهم يا رب',
            sub: 'دفتر صلاتك لحبايبك بالاسم',
            icon: Icons.favorite_outline_rounded,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, luxeRoute(const RememberThemView()));
            },
          ),
          (
            title: 'حائط الصلاة',
            sub: 'اطلب صلاة وصلّي مع إخوتك',
            icon: Icons.groups_rounded,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, luxeRoute(const PrayerWallView()));
            },
          ),
          (
            title: 'الاستعداد للتناول',
            sub: 'تابع آخر اعتراف وتناول واستعدادك للقداس',
            icon: Icons.checklist_rounded,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, luxeRoute(const CommunionReadinessView()));
            },
          ),
          (
            title: 'اتعلّم القبطي',
            sub: '٣٢ حرف قبطي بالبطاقات والتدريبات',
            icon: Icons.school_rounded,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, luxeRoute(const CopticAcademyView()));
            },
          ),
          (
            title: 'كشكول الخدمة',
            sub: 'أفكار وتحضير دروس مدارس الأحد والاجتماعات',
            icon: Icons.edit_note_rounded,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, luxeRoute(const ServiceNotebookView()));
            },
          ),
          (
            title: 'مسابقات مع أصحابك',
            sub: 'العب أونلاين والتحدي اليومي وتلمذة الشمامسة',
            icon: Icons.emoji_events_rounded,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                luxeRoute(const TitledPage(title: 'المسابقات القبطية', child: TriviaGameView())),
              );
            },
          ),
          (
            title: 'معرض أيقونات السيد المسيح',
            sub: 'أيقونات وتأملات هادية',
            icon: Icons.collections_outlined,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, luxeRoute(const ChristIconsGalleryView()));
            },
          ),
        ],
      ),
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        maxChildSize: 0.92,
        minChildSize: 0.5,
        builder: (_, scrollCtrl) => Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(color: p.border, borderRadius: BorderRadius.circular(10)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'كل كنوز الكنيسة والخدمة',
                      style: GoogleFonts.amiri(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: p.inkMuted),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
                children: [
                  for (final g in groups) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 8),
                      child: Text(
                        g.title,
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: p.gold,
                        ),
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: p.surfaceSubtle,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: p.border),
                      ),
                      child: Column(
                        children: [
                          for (int i = 0; i < g.items.length; i++) ...[
                            if (i > 0) Divider(height: 1, color: p.border, indent: 54),
                            ListTile(
                              onTap: g.items[i].onTap,
                              leading: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: p.goldSoft,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(g.items[i].icon, size: 19, color: p.gold),
                              ),
                              title: Text(
                                g.items[i].title,
                                style: GoogleFonts.cairo(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: p.ink,
                                ),
                              ),
                              subtitle: Text(
                                g.items[i].sub,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
                              ),
                              trailing: Icon(Icons.chevron_left_rounded, size: 18, color: p.inkMuted),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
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
    final copticCivil = CopticCalendarService.todayCivil();
    final copticToday = CopticCalendarService.todayLiturgical();
    final isAfterVespers = CopticCalendarService.isAfterVespers();
    final fast = CopticFastService.getTodayFastStatus();
    final moment = _currentLiturgicalMoment();
    final dailyCompanion = HomeWidgetSyncService.todayMoment();

    final saint = PatronSaintService.getSaintById(StorageService().getPatronSaintId());
    final saintImgUrl = PatronSaintService.getImageUrlForSaint(saint);
    final dailyQuote = PatronSaintService.getDailyQuote(saint.id);

    final todayLog = trackerProv.todayLog;
    final streak = trackerProv.activeStreakDays;
    final progressRatio = HomeWidgetSyncService.weeklyProgressRatio(streak);
    final milestoneText = HomeWidgetSyncService.milestoneLabelAr(streak);
    final streakLabel = HomeWidgetSyncService.streakTitleAr(streak);

    final st = StorageService();
    final isPriest = st.isPriestRole();
    final fatherName = st.getConfessionFatherName();
    final fatherChurch = st.getConfessionFatherChurch();
    final hasFather = st.getConfessionFatherUid().isNotEmpty;

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(0, 10, 0, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. CALM WARM MASTHEAD
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _timeGreeting(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.amiri(
                                  fontSize: 25,
                                  fontWeight: FontWeight.bold,
                                  color: p.ink,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    '${copticCivil.formatted} • ${copticCivil.seasonName}',
                                    style: GoogleFonts.cairo(
                                      fontSize: 11.5,
                                      color: p.inkSecondary,
                                    ),
                                  ),
                                  if (isAfterVespers &&
                                      copticToday.day != copticCivil.day)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: p.surfaceElevated,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                            color: p.border, width: 0.8),
                                      ),
                                      child: Text(
                                        'عشية ${copticToday.day} ${copticToday.monthName}',
                                        style: GoogleFonts.cairo(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: p.inkMuted,
                                        ),
                                      ),
                                    ),
                                  GestureDetector(
                                    onTap: () => _showFastingInfoSheet(context, fast),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: p.goldSoft,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(color: p.goldBorder, width: 0.8),
                                      ),
                                      child: Text(
                                        !fast.isFastingToday
                                            ? 'فطار'
                                            : (fast.fishAllowed ? 'صوم بسمك' : 'صوم نباتي'),
                                        style: GoogleFonts.cairo(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.bold,
                                          color: p.gold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        LuxeCircleButton(
                          icon: Icons.search_rounded,
                          size: 38,
                          tooltip: 'دوّر في التطبيق',
                          onTap: () => Navigator.push(context, luxeRoute(const GlobalSearchView())),
                        ),
                        const SizedBox(width: 6),
                        LuxeCircleButton(
                          icon: p.isDark ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined,
                          size: 38,
                          tooltip: p.isDark ? 'الوضع النهاري' : 'الوضع الليلي',
                          onTap: () {
                            themeProv.setThemeMode(
                              p.isDark ? AppThemeMode.lightParchment : AppThemeMode.darkGold,
                            );
                          },
                        ),
                        const SizedBox(width: 6),
                        Tooltip(
                          message: 'حسابي والإعدادات',
                          child: GestureDetector(
                            onTap: () async {
                              HapticFeedback.selectionClick();
                              await Navigator.push(context, luxeRoute(const ProfileSettingsView()));
                              if (mounted) setState(() {});
                            },
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: p.gold, width: 1.4),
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
                  ),

                  // Optional Soft Update Banner (when newer Play Store release is published in app_config/android)
                  if (_updateNotice != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                        decoration: BoxDecoration(
                          color: p.goldSoft,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: p.gold),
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
                                    style: GoogleFonts.cairo(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: p.ink,
                                    ),
                                  ),
                                  Text(
                                    _updateNotice!.whatsNewAr,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.cairo(fontSize: 11, color: p.inkSecondary),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () =>
                                  AppReleaseHelper().openStoreListing(_updateNotice!.storeUrl),
                              child: Text(
                                'تحديث',
                                style: GoogleFonts.cairo(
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
                      ),
                    ),

                  // 2. ZONE 1 — ATMOSPHERIC «نوتتي الروحية • وسط الدوشة اطلب سلامه» HERO CARD
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                          color: const Color(0xFFF0C665).withValues(alpha: 0.35),
                          width: 1.1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: p.isDark ? 0.48 : 0.18),
                            blurRadius: 22,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(25),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: SafeAssetImage(
                                moment.imageAsset,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned.fill(
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    stops: const [0.0, 0.42, 1.0],
                                    colors: [
                                      const Color(0xFF14110D).withValues(alpha: 0.68),
                                      const Color(0xFF1B1610).withValues(alpha: 0.62),
                                      const Color(0xFF120F0C).withValues(alpha: 0.94),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Top comfort headline + share poster
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              dailyCompanion.headline,
                                              style: GoogleFonts.cairo(
                                                fontSize: 19,
                                                fontWeight: FontWeight.w800,
                                                color: const Color(0xFFFAF4E8),
                                                height: 1.25,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              dailyCompanion.arrowPrayer,
                                              style: GoogleFonts.cairo(
                                                fontSize: 12.5,
                                                color: const Color(0xFFE7D8BC),
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'شارك الآية كصورة',
                                        onPressed: () {
                                          BlessingPosterStudioSheet.show(
                                            context,
                                            title: dailyCompanion.headline,
                                            bodyText: dailyCompanion.verse,
                                            reference: dailyCompanion.verseRef,
                                          );
                                        },
                                        icon: const Icon(
                                          Icons.ios_share_rounded,
                                          size: 19,
                                          color: Color(0xFFF0C665),
                                        ),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 18),

                                  // Center Streak & Arrow Prayer
                                  Center(
                                    child: Text(
                                      'خطوة بخطوة مع ربنا • وصلت لـ',
                                      style: GoogleFonts.cairo(
                                        fontSize: 11.5,
                                        color: const Color(0xFFD9CBB2),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        streakLabel,
                                        style: GoogleFonts.cairo(
                                          fontSize: 28,
                                          fontWeight: FontWeight.w900,
                                          color: const Color(0xFFF3CA6A),
                                          height: 1.15,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Icon(
                                        Icons.local_fire_department_rounded,
                                        color: Color(0xFFF3CA6A),
                                        size: 28,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    dailyCompanion.verse,
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.amiri(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFFF7F1E5),
                                      height: 1.5,
                                    ),
                                  ),
                                  Text(
                                    '— ${dailyCompanion.verseRef} —',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.cairo(
                                      fontSize: 11,
                                      color: const Color(0xFFCBBBA0),
                                    ),
                                  ),

                                  const SizedBox(height: 12),

                                  // Weekly Golden Progress Bar
                                  Text(
                                    milestoneText,
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.cairo(
                                      fontSize: 11.5,
                                      color: const Color(0xFFE7D9BE),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: LinearProgressIndicator(
                                      value: progressRatio,
                                      minHeight: 7,
                                      backgroundColor: Colors.white.withValues(alpha: 0.16),
                                      valueColor: const AlwaysStoppedAnimation<Color>(
                                        Color(0xFFF2C968),
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 14),

                                  // 1-Tap Daily Spiritual Note Check-ins (Zero Friction!)
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    alignment: WrapAlignment.center,
                                    children: [
                                      _quickCheckPill(
                                        label: todayLog.agpeyaHoursCompleted > 0
                                            ? 'صليت (${todayLog.agpeyaHoursCompleted}) ✓'
                                            : 'صليت دلوقتي',
                                        done: todayLog.agpeyaHoursCompleted > 0,
                                        onTap: () {
                                          HapticFeedback.lightImpact();
                                          trackerProv.incrementAgpeyaHours();
                                        },
                                      ),
                                      _quickCheckPill(
                                        label: todayLog.bibleChaptersRead > 0
                                            ? 'قرأت (${todayLog.bibleChaptersRead}) ✓'
                                            : 'قرأت إصحاح',
                                        done: todayLog.bibleChaptersRead > 0,
                                        onTap: () {
                                          HapticFeedback.lightImpact();
                                          trackerProv.incrementBibleChapters();
                                        },
                                      ),
                                      _quickCheckPill(
                                        label: todayLog.tookCommunion ? 'قداس وتناول ✓' : 'قداس النهاردة',
                                        done: todayLog.tookCommunion,
                                        onTap: () {
                                          HapticFeedback.lightImpact();
                                          trackerProv.toggleCommunion();
                                        },
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 14),

                                  // 2 Clear Action Buttons: Start Current Prayer Hour | Open Full Spiritual Note
                                  Row(
                                    children: [
                                      Expanded(
                                        flex: 3,
                                        child: ElevatedButton.icon(
                                          onPressed: () => widget.onNavigateTab(1, subTab: 1),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFFF0C665),
                                            foregroundColor: const Color(0xFF1A140A),
                                            minimumSize: const Size(0, 44),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(13),
                                            ),
                                          ),
                                          icon: const Icon(Icons.auto_stories_rounded, size: 17),
                                          label: Text(
                                            'صلّي ${moment.hourTitle}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.cairo(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        flex: 2,
                                        child: OutlinedButton(
                                          onPressed: () => Navigator.push(
                                            context,
                                            luxeRoute(const SpiritualTrackerView()),
                                          ),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: const Color(0xFFF5EFE4),
                                            side: BorderSide(
                                              color: const Color(0xFFF0C665).withValues(alpha: 0.55),
                                            ),
                                            minimumSize: const Size(0, 44),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(13),
                                            ),
                                          ),
                                          child: Text(
                                            'نوتتي الروحية',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.cairo(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Daily Personalized Spiritual Encouragement Strip
                  Builder(
                    builder: (context) {
                      final dailyEnc = trackerProv.getDailyEncouragement();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => Navigator.push(
                            context,
                            luxeRoute(const SpiritualTrackerView()),
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: p.surfaceElevated,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: p.goldBorder),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: p.goldSoft,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: p.goldBorder),
                                  ),
                                  child: Icon(
                                    Icons.wb_sunny_outlined,
                                    size: 18,
                                    color: p.accent,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'تشجيع يومك • ${dailyEnc.title}',
                                        style: GoogleFonts.cairo(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: p.accent,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        dailyEnc.body,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.cairo(
                                          fontSize: 11.8,
                                          color: p.ink,
                                          height: 1.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_left_rounded,
                                  size: 18,
                                  color: p.inkMuted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  // Automatic Upcoming Feast / Fast Countdown Strip (within 14 days)
                  _buildUpcomingFeastStrip(p),

                  // Optional Abouna Offline Exercise Strip (if active)
                  _buildAbounaExerciseStrip(p),

                  // Optional Bible Resume Strip (if active)
                  _buildBibleResumeStrip(p),

                  // 3. ZONE 2 — «قراءات النهاردة» (2 Clean Cards)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                    child: Text(
                      'قراءات النهاردة',
                      style: GoogleFonts.amiri(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      children: [
                        Expanded(
                          child: SacredThumbItemCard(
                            imageAsset: 'assets/images/thumb_katameros.jpg',
                            title: 'قراءات القداس',
                            subtitle: 'القطمارس النهاردة',
                            onTap: () {
                              if (_katameros != null) {
                                Navigator.push(
                                  context,
                                  luxeRoute(KatamerosView(katameros: _katameros!)),
                                );
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SacredThumbItemCard(
                            imageAsset: 'assets/images/thumb_synaxarium.jpg',
                            title: 'سنكسار النهاردة',
                            subtitle: CopticCalendarService.isAfterVespers()
                                ? 'تذكار بكرة (عشية)'
                                : copticToday.formatted,
                            onTap: () => Navigator.push(
                              context,
                              luxeRoute(const SynaxariumDailyView()),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // 4. ZONE 3 — «كنيستي وأبونا» (1 Clean Grouped Sanctuary Card!)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: Text(
                      'كنيستي وأبونا',
                      style: GoogleFonts.amiri(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Container(
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: p.goldBorder),
                      ),
                      child: Column(
                        children: [
                          _sanctuaryMenuRow(
                            p: p,
                            icon: Icons.menu_book_rounded,
                            title: 'القداسات الإلهية (الخولاجي الكامل)',
                            subtitle: 'الباسيلي والغريغوري والكيرلسي — اختر عرضك: عربي • قبطي • English • خط كبير • إشارة',
                            onTap: () => widget.onNavigateTab(1, subTab: 0),
                          ),
                          Divider(height: 1, color: p.border, indent: 58),
                          _sanctuaryMenuRow(
                            p: p,
                            icon: Icons.handshake_rounded,
                            title: 'محتاجين / عندنا • شبكة موارد الكنائس',
                            subtitle: 'بروجيكتور، صوتيات، كتب مدارس أحد أو خادم إشارة — بدون أرقام شخصية',
                            onTap: () => Navigator.push(
                              context,
                              luxeRoute(const ChurchResourcesView()),
                            ),
                          ),
                          Divider(height: 1, color: p.border, indent: 58),
                          _sanctuaryMenuRow(
                            p: p,
                            icon: Icons.vrpano_rounded,
                            title: 'الكنيسة عبر الزمن • ١٢ كنيسة بجولة ٣٦٠°',
                            subtitle: 'استكشف ٣٦٠° داخل المعلقة والبطرسية والمرقسية وأديرة الأنبا أنطونيوس وبولا والمحرق والمزيد',
                            onTap: () => Navigator.push(
                              context,
                              luxeRoute(const ChurchTimeTravelView()),
                            ),
                          ),
                          Divider(height: 1, color: p.border, indent: 58),
                          _sanctuaryMenuRow(
                            p: p,
                            icon: Icons.event_available_rounded,
                            title: isPriest
                                ? 'لوحة أبونا • خدمتي النهاردة'
                                : (hasFather ? 'مواعيد أبونا • $fatherName' : 'مواعيد أبونا'),
                            subtitle: isPriest
                                ? 'إدارة مواعيد الاعتراف والقداس والافتقاد'
                                : (hasFather && fatherChurch.isNotEmpty
                                    ? '$fatherChurch • سجّل حضورك بخصوصية'
                                    : 'اربط حسابك بكود أب اعترافك بخصوصية تامة'),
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
                          Divider(height: 1, color: p.border, indent: 58),
                          _sanctuaryMenuRow(
                            p: p,
                            icon: Icons.school_rounded,
                            title: 'اتعلّم المرد معايا (٣٠٥ مرد ولحن)',
                            subtitle: 'اتدرّب على مردات القداس والألحان بالقبطي والنطق + «جرّب لوحدك»',
                            onTap: () => Navigator.push(
                              context,
                              luxeRoute(const LearnResponseView()),
                            ),
                          ),
                          Divider(height: 1, color: p.border, indent: 58),
                          _sanctuaryMenuRow(
                            p: p,
                            icon: Icons.cake_rounded,
                            title: 'اتولدت إمتى؟ • قديسين يوم ميلادك',
                            subtitle: 'اكتب تاريخ ميلادك واعرف يومك القبطي وقديسين السنكسار في نفس التاريخ',
                            onTap: () async {
                              await Navigator.push(
                                context,
                                luxeRoute(const CopticBirthdaySaintsView()),
                              );
                              if (mounted) setState(() {});
                            },
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // 5. ZONE 4 — 4 CALM CORE SHORTCUTS + «كل باقي كنوز الكنيسة»
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: Text(
                      'معاك طول اليوم',
                      style: GoogleFonts.amiri(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.95,
                      children: [
                        SacredThumbItemCard(
                          imageAsset: 'assets/images/christ_good_shepherd.jpg',
                          title: 'خلوة ٥ دقايق',
                          subtitle: 'كلام يريح قلبك دلوقتي',
                          onTap: () => Navigator.push(
                            context,
                            luxeRoute(const SpiritualPrescriptionView()),
                          ),
                        ),
                        SacredThumbItemCard(
                          imageAsset: 'assets/images/banner_confession.jpg',
                          title: 'نوتة الاعتراف',
                          subtitle: 'خاصة ومشفّرة على موبايلك',
                          onTap: () => _openPersonalGuarded(
                            context,
                            'نوتة الاعتراف',
                            const ConscienceExamView(),
                          ),
                        ),
                        SacredThumbItemCard(
                          imageAsset: 'assets/images/banner_pascha.jpg',
                          title: 'البصخة والتسبحة',
                          subtitle: '٩ أيام أسبوع الآلام كاملة',
                          onTap: () => widget.onNavigateTab(1, subTab: 2),
                        ),
                        SacredThumbItemCard(
                          imageAsset: 'assets/images/bible_cover.jpg',
                          title: 'الكتاب والتفسير',
                          subtitle: '٧٣ سفر بالتفسير الفوري',
                          onTap: () => widget.onNavigateTab(2, subTab: 0),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Personal Patron Saint Compact Card
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: PressScale(
                      scale: 0.985,
                      onTap: () async {
                        await Navigator.push(context, luxeRoute(const MyPatronSaintView()));
                        if (mounted) setState(() {});
                      },
                      child: Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: p.border),
                        ),
                        child: Row(
                          children: [
                            SaintIconAvatar(
                              imageUrl: saintImgUrl,
                              size: 54,
                              shape: SaintAvatarShape.arch,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'شفيعي • ${saint.shortName}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: p.gold,
                                    ),
                                  ),
                                  Text(
                                    '«${dailyQuote.quote}»',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.amiri(
                                      fontSize: 15.5,
                                      height: 1.45,
                                      color: p.ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_left_rounded, size: 18, color: p.inkMuted),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Gentle Play Store Review Card (shown AT MOST ONCE after 4+ distinct days of use)
                  if (_showReviewCard) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                      child: Container(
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
                                    style: GoogleFonts.cairo(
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
                              'تقييمك السريع على Google Play بيساعد أسر وشباب أكتر يلاقوا التطبيق ويستفيدوا منه ☦',
                              style: GoogleFonts.cairo(
                                fontSize: 11.5,
                                color: p.inkSecondary,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      setState(() => _showReviewCard = false);
                                      AppReleaseHelper().markReviewHandled();
                                      AppReleaseHelper().openStoreListing();
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: p.accent,
                                      foregroundColor: p.onAccent,
                                      padding: const EdgeInsets.symmetric(vertical: 9),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    icon: const Icon(Icons.star_rate_rounded, size: 18),
                                    label: Text(
                                      'تقييم على المتجر',
                                      style: GoogleFonts.cairo(
                                          fontSize: 12, fontWeight: FontWeight.bold),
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
                                    style: GoogleFonts.cairo(
                                        fontSize: 12, color: p.inkMuted),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // 1 Clean Button to Explore All Remaining Organized Church Treasures
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: OutlinedButton.icon(
                      onPressed: () => _showAllTreasuresSheet(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: p.ink,
                        side: BorderSide(color: p.goldBorder),
                        backgroundColor: p.surface,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      icon: Icon(Icons.grid_view_rounded, color: p.gold, size: 19),
                      label: Text(
                        'باقي كنوز الكنيسة والخدمة (المدائح، صلاة يسوع، العظات، المسابقات...)',
                        style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _quickCheckPill({
    required String label,
    required bool done,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: done
              ? const Color(0xFFF0C665).withValues(alpha: 0.24)
              : Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: done
                ? const Color(0xFFF0C665)
                : Colors.white.withValues(alpha: 0.22),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 11.5,
            fontWeight: FontWeight.bold,
            color: done ? const Color(0xFFF5D47D) : const Color(0xFFF5EFE4),
          ),
        ),
      ),
    );
  }

  Widget _sanctuaryMenuRow({
    required AppPalette p,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: p.goldSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: p.gold),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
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
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: doneToday ? p.sage.withValues(alpha: 0.14) : p.goldSoft,
          borderRadius: BorderRadius.circular(16),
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
                        ? 'تدريبك من أبونا • واظبت ${doneDays.length} يوم'
                        : 'تدريبك الروحي من قدس أبونا',
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: doneToday ? p.sage : p.gold,
                    ),
                  ),
                  Text(
                    exercise,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.ink),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () async {
                HapticFeedback.lightImpact();
                await st.toggleSpiritualExerciseDoneToday(todayIso);
                if (mounted) setState(() {});
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: doneToday ? p.sage : p.accent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  doneToday ? 'تم ✓' : 'عملته',
                  style: GoogleFonts.cairo(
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
            : (daysUntil == 2 ? 'باقي يومين' : 'باقي $daysUntil أيام'));
    final accentColor = isFast ? p.crimson : p.gold;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
      child: PressScale(
        scale: 0.985,
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(
            context,
            luxeRoute(const TasbehaPaschaView(initialTab: 2)),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isFast ? p.crimsonSoft : p.goldSoft,
            borderRadius: BorderRadius.circular(16),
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
                      daysUntil == 0 ? 'مناسبة النهاردة في الكنيسة' : 'المناسبة القبطية القادمة',
                      style: GoogleFonts.cairo(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                      ),
                    ),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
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
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badgeText,
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isFast ? Colors.white : const Color(0xFF1A140A),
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
        if (lastAbbrev.isEmpty || lastName.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
          child: PressScale(
            scale: 0.985,
            onTap: () async {
              final bibleProv = context.read<BibleProvider>();
              await bibleProv.loadBible();
              final matched = bibleProv.allBooks.where((b) => b.abbrev == lastAbbrev);
              if (matched.isNotEmpty) {
                bibleProv.setCurrentBookAndChapter(matched.first, lastChapter);
                if (!context.mounted) return;
                Navigator.push(context, luxeRoute(const BibleReaderView()));
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.goldBorder),
              ),
              child: Row(
                children: [
                  Icon(Icons.bookmark_added_rounded, size: 19, color: p.gold),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'كمّل قراية: $lastName — أصحاح $lastChapter',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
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
