import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/services/confession_service.dart';
import '../../core/services/coptic_calendar_service.dart';
import '../../core/services/coptic_fast_service.dart';
import '../../core/services/priest_ministry_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/priest_qr_poster_sheet.dart';
import '../../models/confession_models.dart';
import '../../models/katameros_model.dart';
import '../../providers/church_mode_provider.dart';
import '../../providers/liturgy_provider.dart';
import '../../providers/theme_provider.dart';
import '../community/church_resources_view.dart';
import '../liturgical/church_sacraments_rites_view.dart';
import '../liturgical/fractions_library_view.dart';
import '../liturgical/katameros_view.dart';
import '../liturgical/raising_of_incense_view.dart';
import '../liturgies/liturgy_reader_view.dart';
import '../profile/profile_settings_view.dart';
import '../search/global_search_view.dart';
import '../spiritual/widgets/nativity_kiahk_seasonal_cards.dart';
import 'priest_pocket_prayers_view.dart';

/// Dedicated Sanctuary Home Screen for the Coptic Orthodox Priest («خدمتي اليوم»)
class PriestHomeDashboardView extends StatefulWidget {
  final void Function(int tab, {int? subTab}) onNavigateTab;

  const PriestHomeDashboardView({super.key, required this.onNavigateTab});

  @override
  State<PriestHomeDashboardView> createState() => _PriestHomeDashboardViewState();
}

class _PriestHomeDashboardViewState extends State<PriestHomeDashboardView> {
  final StorageService _storage = StorageService();
  final ConfessionService _confession = ConfessionService();
  KatamerosDay? _katameros;
  String _localCode = '';
  int _altarNamesCount = 0;
  int _pendingVisitationsCount = 0;
  List<PriestQuickReminder> _reminders = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final code = await _confession.ensureLocalPrivateCode();
    final reminders = await PriestMinistryService.loadReminders();
    int altarCount = 0;
    int visitsCount = 0;
    try {
      final rawAltar = _storage.getEncryptedAltarNamesJson();
      if (rawAltar != null && rawAltar.isNotEmpty) {
        altarCount = (jsonDecode(rawAltar) as List).length;
      }
    } catch (_) {}
    try {
      final rawVisits = _storage.getEncryptedVisitationJson();
      if (rawVisits != null && rawVisits.isNotEmpty) {
        visitsCount = (jsonDecode(rawVisits) as List)
            .where((e) => (e as Map<String, dynamic>)['visited'] != true)
            .length;
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _localCode = code;
        _reminders = reminders;
        _altarNamesCount = altarCount;
        _pendingVisitationsCount = visitsCount;
      });
    }
    try {
      final raw = await rootBundle.loadString('assets/data/katameros.json');
      if (mounted) {
        setState(() => _katameros = KatamerosDay.fromJson(jsonDecode(raw)));
      }
    } catch (_) {}
  }

  void _openAddQuickReminderSheet() {
    final p = context.palette;
    final ctrl = TextEditingController();
    String selectedCat = 'افتقاد';
    const cats = ['افتقاد', 'إكليل', 'معمودية', 'قداس', 'عام'];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(top: BorderSide(color: p.goldBorder)),
            ),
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
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'إضافة تذكير سريع في مفكرة قدسك',
                  style: GoogleFonts.amiri(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: cats.map((cat) {
                    final sel = selectedCat == cat;
                    return ChoiceChip(
                      showCheckmark: false,
                      selected: sel,
                      selectedColor: p.gold,
                      backgroundColor: p.surfaceSubtle,
                      label: Text(
                        cat,
                        style: GoogleFonts.cairo(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: sel ? const Color(0xFF141008) : p.ink,
                        ),
                      ),
                      onSelected: (_) => setSheet(() => selectedCat = cat),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: ctrl,
                  autofocus: true,
                  style: GoogleFonts.cairo(color: p.ink, fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: 'مثال: افتقاد عم جرجس الساعة ٥ • إكليل الجمعة',
                    prefixIcon: Icon(Icons.event_note_rounded, size: 20),
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: () async {
                    final txt = ctrl.text.trim();
                    if (txt.isEmpty) return;
                    HapticFeedback.lightImpact();
                    final item = PriestQuickReminder(
                      id: DateTime.now().microsecondsSinceEpoch.toString(),
                      text: txt,
                      category: selectedCat,
                      createdAtIso: DateTime.now().toIso8601String(),
                    );
                    final updated = [item, ..._reminders];
                    setState(() => _reminders = updated);
                    await PriestMinistryService.saveReminders(updated);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: p.gold,
                    foregroundColor: const Color(0xFF141008),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const Icon(Icons.check_rounded, size: 19),
                  label: Text(
                    'حفظ في مفكرة قدسك',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _priestGreetingName() {
    final raw = _storage.hasCustomUserName() ? _storage.getUserName() : '';
    final prefix = _storage.getPriestTitlePrefix();
    if (raw.isEmpty) return 'قدس أبونا';
    if (raw.startsWith('أبونا') || raw.startsWith('القس') || raw.startsWith('القمص')) {
      return raw;
    }
    return '$prefix $raw';
  }

  Future<void> _openLiturgy(String id, String title) async {
    await _storage.savePriestBookmark(
      bookKey: id,
      title: title,
      note: 'آخر موضع قراءة لقدسك في الكنيسة',
    );
    if (!mounted) return;
    final prov = context.read<LiturgyProvider>();
    await prov.loadLiturgies();
    prov.selectLiturgyById(id);
    if (!mounted) return;
    await Navigator.push(context, luxeRoute(const LiturgyReaderView()));
    if (mounted) setState(() {});
  }

  String _priestWarmBlessing(CopticDate copticToday) {
    final now = DateTime.now();
    if (now.weekday == DateTime.sunday || copticToday.seasonName.contains('عيد')) {
      return 'كل سنة وقدسك طيب يا أبونا! ربنا يديم كهنوتك ويبارك خدمتك ويديك صحة وقوة دايماً.';
    }
    if (now.hour < 12) {
      return 'صباح الخير والبركة يا قدس أبونا — ربنا يقويك على خدمة المذبح والشعب النهارده.';
    }
    return 'مساء الفل والسلام يا قدس أبونا — ربنا يبارك تعب محبتك ويفرح قلبك بأولادك.';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final themeProv = context.watch<ThemeProvider>();
    final churchMode = context.watch<ChurchModeProvider>();
    final copticToday = CopticCalendarService.todayLiturgical();
    final fast = CopticFastService.getTodayFastStatus();
    final bookmark = _storage.getPriestBookmark();
    final churchName = _storage.getPriestChurch();
    final priestName = _priestGreetingName();

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 36),
              children: [
                // 1. DIGNIFIED PRIESTLY MASTHEAD WITH NEO-COPTIC SACRED ART
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: const Color(0xFFD8B46C).withValues(alpha: 0.55),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: p.isDark ? 0.35 : 0.14),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: Image.asset(
                            'assets/images/banner_priest_confession.jpg',
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topRight,
                                end: Alignment.bottomLeft,
                                colors: [
                                  const Color(0xFF132245).withValues(alpha: 0.78),
                                  const Color(0xFF0A1224).withValues(alpha: 0.94),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFFE5C175).withValues(alpha: 0.16),
                              border: Border.all(
                                color: const Color(0xFFE5C175).withValues(alpha: 0.5),
                              ),
                            ),
                            child: const Center(
                              child: CopticCross(size: 22, color: Color(0xFFF3D591)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'سلام ونعمة يا $priestName',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.amiri(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFFFDF5E6),
                                    height: 1.15,
                                  ),
                                ),
                                Text(
                                  churchName.isNotEmpty
                                      ? churchName
                                      : '${copticToday.formatted} • ${copticToday.seasonName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.cairo(
                                    fontSize: 11.5,
                                    color: const Color(0xFFD8C5A5),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'بحث شامل',
                            onPressed: () => Navigator.push(
                              context,
                              luxeRoute(const GlobalSearchView()),
                            ),
                            icon: const Icon(Icons.search_rounded, color: Color(0xFFF3D591)),
                          ),
                          IconButton(
                            tooltip: 'الإعدادات والحساب',
                            onPressed: () async {
                              await Navigator.push(
                                context,
                                luxeRoute(const ProfileSettingsView()),
                              );
                              if (mounted) setState(() {});
                            },
                            icon: const Icon(Icons.tune_rounded, color: Color(0xFFF3D591)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE5C175).withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: const Color(0xFFE5C175).withValues(alpha: 0.28),
                          ),
                        ),
                        child: Text(
                          _priestWarmBlessing(copticToday),
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            color: const Color(0xFFF6E6C4),
                            fontWeight: FontWeight.w600,
                            height: 1.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _darkChip(
                            Icons.calendar_today_rounded,
                            '${copticToday.formatted} • ${copticToday.seasonName}',
                          ),
                          _darkChip(
                            Icons.spa_outlined,
                            !fast.isFastingToday
                                ? 'فطار'
                                : (fast.fishAllowed ? 'صوم بسمك' : 'صوم نباتي'),
                          ),
                          GestureDetector(
                            onTap: () => churchMode.toggleChurchMode(),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: churchMode.isChurchMode
                                    ? const Color(0xFFE5C175)
                                    : Colors.white.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFFE5C175).withValues(alpha: 0.45),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.nights_stay_rounded,
                                    size: 14,
                                    color: churchMode.isChurchMode
                                        ? const Color(0xFF19130A)
                                        : const Color(0xFFF3D591),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    churchMode.isChurchMode ? 'وضع المذبح مُفعّل' : 'وضع المذبح الصامت',
                                    style: GoogleFonts.cairo(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: churchMode.isChurchMode
                                          ? const Color(0xFF19130A)
                                          : const Color(0xFFF8EEDB),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => themeProv.setThemeMode(
                              p.isDark ? AppThemeMode.lightParchment : AppThemeMode.darkGold,
                            ),
                            child: _darkChip(
                              p.isDark ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined,
                              p.isDark ? 'نهاري' : 'ليلي',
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

                const SizedBox(height: 12),

                // 1A. ROYAL UNIVERSAL SEARCH BAR FOR ABOUNA (11 LITURGICAL & LIBRARY ENGINES)
                PressScale(
                  scale: 0.985,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Navigator.push(
                      context,
                      luxeRoute(const GlobalSearchView()),
                    );
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: p.gold.withValues(alpha: p.isDark ? 0.52 : 0.40),
                          width: 1.1,
                        ),
                      ),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: Opacity(
                              opacity: p.isDark ? 0.25 : 0.14,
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
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [p.gold, p.gold.withValues(alpha: 0.8)],
                                    ),
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: const Icon(
                                    Icons.search_rounded,
                                    color: Color(0xFF0A1224),
                                    size: 19,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'بحث شامل في كل كتب وطقوس الكنيسة...',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.cairo(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: p.ink,
                                        ),
                                      ),
                                      Text(
                                        'الخولاجي • الإبصلمودية • ١٣ سراً • ٧٥٦ كتاباً • الكتاب المقدس',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.cairo(
                                          fontSize: 10.5,
                                          color: p.inkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // 1B. LIVE PRIEST OFFICE KPI STRIP (4 QUICK-TAP METRICS!)
                _buildLivePriestOfficeStrip(p),

                const SizedBox(height: 14),

                // 1C. «مصباح المذبح» — AUTOMATED DAILY LITURGICAL ALTAR RUBRIC CARD!
                _buildDailyAltarRubricCard(p),

                const SizedBox(height: 14),

                // 2A. SEASONAL NATIVITY FAST & KIAHK PASTORAL PACK FOR ABOUNA
                PriestNativityKiahkCard(
                  priestFullName: priestName,
                  churchName: churchName,
                ),

                // 2B. FLAGSHIP PRIEST POCKET PRAYERS CARD («حقيبة صلوات أبونا السريعة — جيب الكاهن»)
                PressScale(
                  scale: 0.985,
                  onTap: () => Navigator.push(
                    context,
                    luxeRoute(const PriestPocketPrayersView()),
                  ),
                  child: Container(
                    height: 112,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFFEAC774).withValues(alpha: 0.65),
                        width: 1.2,
                      ),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          'assets/images/banner_priest_altar.jpg',
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              Container(color: const Color(0xFF132245)),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [
                                const Color(0xFF0A142C).withValues(alpha: 0.48),
                                const Color(0xFF070E20).withValues(alpha: 0.92),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEAC774),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        'جيب الكاهن • أوفلاين ١٠٠٪',
                                        style: GoogleFonts.cairo(
                                          fontSize: 9.8,
                                          fontWeight: FontWeight.w900,
                                          color: const Color(0xFF141008),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      'حقيبة صلوات قدس أبونا السريعة',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.amiri(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                        height: 1.15,
                                      ),
                                    ),
                                    Text(
                                      'مريض بالمستشفى • تبريك منزل • الحميم • الخطوبة • التجنيز • السرية',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.cairo(
                                        fontSize: 10.6,
                                        color: const Color(0xFFF3D591),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.chevron_left_rounded,
                                color: Color(0xFFEAC774),
                                size: 24,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // 2C. PRIEST QUICK REMINDERS CARD («مفكرة قدس أبونا السريعة»)
                _buildQuickRemindersCard(p),

                const SizedBox(height: 14),

                // 2D. INTER-CHURCH RESOURCES NETWORK («محتاجين / عندنا» مع شارة كنيسة موثّقة ✓)
                PressScale(
                  scale: 0.985,
                  onTap: () => Navigator.push(
                    context,
                    luxeRoute(const ChurchResourcesView()),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: p.border, width: 1.1),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: p.goldSoft,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(Icons.handshake_rounded, color: p.gold, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'محتاجين / عندنا • شبكة موارد الكنائس',
                                style: GoogleFonts.amiri(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: p.ink,
                                ),
                              ),
                              Text(
                                'انشر احتياجات أو موارد كنيستك بشارة كنيسة موثّقة وبدون أرقام شخصية',
                                style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_left_rounded, color: p.gold),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // 2. RESUME ALTAR READING BOOKMARK (IF SAVED)
                if (bookmark != null && (bookmark['title']?.isNotEmpty ?? false)) ...[
                  PressScale(
                    scale: 0.985,
                    onTap: () => _openLiturgy(
                      bookmark['bookKey'] ?? 'liturgy_basil',
                      bookmark['title'] ?? 'القداس الباسيلي',
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: p.goldSoft,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: p.goldBorder),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.bookmark_added_rounded, color: p.gold, size: 22),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'أكمل من حيث توقفت: ${bookmark['title']}',
                                  style: GoogleFonts.cairo(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: p.ink,
                                  ),
                                ),
                                Text(
                                  'فتح فوري لآخر قداس أو صلاة قرأها قدسك',
                                  style: GoogleFonts.cairo(fontSize: 11, color: p.inkSecondary),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_left_rounded, color: p.gold),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // 3. LIVE CONFESSION QUICK CARD + PRIVATE CODE SHARE
                StreamBuilder<PriestProfile?>(
                  stream: _confession.watchMyPriestProfile(),
                  builder: (context, snap) {
                    final prof = snap.data;
                    final displayCode = (prof?.privateCode.isNotEmpty ?? false)
                        ? prof!.privateCode
                        : _localCode;
                    final hasActiveProfile = prof != null;

                    return Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: p.goldBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: p.goldSoft,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(Icons.qr_code_2_rounded, color: p.gold, size: 21),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          'كود أولاد اعتراف قدسك',
                                          style: GoogleFonts.cairo(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: p.ink,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        if (hasActiveProfile)
                                          Icon(Icons.lock_outline_rounded, size: 15, color: p.sage),
                                      ],
                                    ),
                                    Text(
                                      'خاص بأولادك فقط — مخفي عن الغرباء ويعمل فوراً',
                                      style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                                decoration: BoxDecoration(
                                  color: p.goldSoft,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: p.goldBorder),
                                ),
                                child: Text(
                                  displayCode.isNotEmpty ? displayCode : '—',
                                  style: GoogleFonts.cairo(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: p.ink,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => widget.onNavigateTab(2),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: p.gold,
                                    foregroundColor: const Color(0xFF19130A),
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: const Icon(Icons.event_available_rounded, size: 18),
                                  label: Text(
                                    'إدارة مواعيد الاعتراف',
                                    style: GoogleFonts.cairo(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                onPressed: displayCode.isEmpty
                                    ? null
                                    : () {
                                        HapticFeedback.lightImpact();
                                        SharePlus.instance.share(
                                          ShareParams(
                                            text: ConfessionService.buildConfessionChildrenShareText(
                                              priestFullName: prof?.fullDisplayName ?? priestName,
                                              church: prof?.church ?? churchName,
                                              privateCode: displayCode,
                                            ),
                                          ),
                                        );
                                      },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: p.accent,
                                  side: BorderSide(color: p.goldBorder),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(Icons.share_rounded, size: 17),
                                label: Text(
                                  'مشاركة الكود',
                                  style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: displayCode.isEmpty
                                      ? null
                                      : () => PriestQrPosterSheet.show(
                                            context,
                                            priestFullName: prof?.fullDisplayName ?? priestName,
                                            church: prof?.church ?? churchName,
                                            diocese: prof?.diocese ?? _storage.getPriestDiocese(),
                                            privateCode: displayCode,
                                          ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: p.ink,
                                    side: BorderSide(color: p.goldBorder),
                                    padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: Icon(Icons.qr_code_2_rounded, size: 17, color: p.gold),
                                  label: Text(
                                    'كارت QR للطباعة',
                                    style: GoogleFonts.cairo(fontSize: 11.5, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    HapticFeedback.lightImpact();
                                    SharePlus.instance.share(
                                      ShareParams(
                                        text: ConfessionService.buildPriestAppRecommendationText(
                                          senderPriestName: prof?.fullDisplayName ?? priestName,
                                          church: prof?.church ?? churchName,
                                        ),
                                      ),
                                    );
                                  },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: p.ink,
                                    side: BorderSide(color: p.border),
                                    padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: Icon(Icons.groups_rounded, size: 17, color: p.gold),
                                  label: Text(
                                    'دعوة آباء كهنة',
                                    style: GoogleFonts.cairo(fontSize: 11.5, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),

                const SizedBox(height: 20),

                // 4. SANCTUARY ALTAR TOOLS GRID (1-TAP TO EVERY PRIESTLY BOOK!)
                _sectionHeading(p, 'الخولاجي وأدوات المذبح السريعة', 'اضغط للفتح الفوري بصلوات الكاهن السرية'),
                const SizedBox(height: 10),

                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.48,
                  children: [
                    _sanctuaryTile(
                      p: p,
                      imageAsset: 'assets/images/thumb_basil.jpg',
                      icon: Icons.church_rounded,
                      title: 'القداس الباسيلي',
                      sub: 'الخولاجي الكامل + الأواشي والسرية',
                      onTap: () => _openLiturgy('liturgy_basil', 'القداس الباسيلي'),
                    ),
                    _sanctuaryTile(
                      p: p,
                      imageAsset: 'assets/images/thumb_gregory.jpg',
                      icon: Icons.auto_awesome_rounded,
                      title: 'القداس الغريغوري',
                      sub: 'للأعياد السيدية الكبرى',
                      onTap: () => _openLiturgy('liturgy_gregory', 'القداس الغريغوري'),
                    ),
                    _sanctuaryTile(
                      p: p,
                      imageAsset: 'assets/images/thumb_cyril.jpg',
                      icon: Icons.menu_book_rounded,
                      title: 'القداس الكيرلسي',
                      sub: 'للأصوام وكيهك والصوم الكبير',
                      onTap: () => _openLiturgy('liturgy_cyril', 'القداس الكيرلسي'),
                    ),
                    _sanctuaryTile(
                      p: p,
                      imageAsset: 'assets/images/home_liturgies_sanctuary.jpg',
                      icon: Icons.local_fire_department_rounded,
                      title: 'رفع بخور عشية وباكر',
                      sub: 'الخدمة الكاملة قبطي وعربي',
                      onTap: () => Navigator.push(context, luxeRoute(const RaisingOfIncenseView())),
                    ),
                    _sanctuaryTile(
                      p: p,
                      imageAsset: 'assets/images/liturgy_offering_lamb.jpg',
                      icon: Icons.format_list_bulleted_rounded,
                      title: 'صلوات القِسَم (٣٩)',
                      sub: 'قسمة كل عيد وموسم وصوم',
                      onTap: () => Navigator.push(context, luxeRoute(const FractionsLibraryView())),
                    ),
                    _sanctuaryTile(
                      p: p,
                      imageAsset: 'assets/images/banner_sacraments.jpg',
                      icon: Icons.volunteer_activism_rounded,
                      title: 'الأسرار والخدمات',
                      sub: 'المعمودية • الإكليل • القنديل • اللقان',
                      onTap: () => Navigator.push(context, luxeRoute(const ChurchSacramentsRitesView())),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // 5. TODAY'S KATAMEROS & SYNAXARIUM CARD
                if (_katameros != null) ...[
                  PressScale(
                    scale: 0.985,
                    onTap: () => Navigator.push(
                      context,
                      luxeRoute(KatamerosView(katameros: _katameros!)),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: p.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: p.accentSoft,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(Icons.auto_stories_rounded, color: p.accent, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'قراءات اليوم • القطمارس والسنكسار',
                                  style: GoogleFonts.amiri(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: p.ink,
                                  ),
                                ),
                                Text(
                                  'إنجيل عشية وباكر، البولس والكاثوليكون والإبركسيس وإنجيل القداس',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_left_rounded, color: p.accent),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // 6. PASTORAL CARE SHORTCUTS (ALTAR NAMES • VISITATION • SERMON PREP)
                _sectionHeading(p, 'أدوات الرعاية الخاصة بقدسك', 'محفوظة ومشفرة على جهاز قدسك فقط بخصوصية كاملة'),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: _pastoralQuickCard(
                        p: p,
                        icon: Icons.favorite_outline_rounded,
                        title: 'على المذبح',
                        sub: 'المرضى والترحيم والأواشي',
                        onTap: () => widget.onNavigateTab(3, subTab: 0),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _pastoralQuickCard(
                        p: p,
                        icon: Icons.home_work_outlined,
                        title: 'دفتر الافتقاد',
                        sub: 'الأسر والمرضى والاتصال',
                        onTap: () => widget.onNavigateTab(3, subTab: 1),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _pastoralQuickCard(
                        p: p,
                        icon: Icons.edit_note_rounded,
                        title: 'تحضير العظات',
                        sub: 'قوالب وكشكول قدسك',
                        onTap: () => widget.onNavigateTab(3, subTab: 2),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // 7. GOOD SHEPHERD DAILY CONSOLATION CARD («خلوة الراعي الصالح»)
                _buildGoodShepherdConsolationCard(p),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _darkChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: const Color(0xFFF3D591)),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.cairo(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: const Color(0xFFF6ECDC),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeading(AppPalette p, String title, String sub) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.amiri(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: p.ink,
            height: 1.15,
          ),
        ),
        Text(
          sub,
          style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkMuted),
        ),
      ],
    );
  }

  Widget _buildLivePriestOfficeStrip(AppPalette p) {
    final pendingReminders = _reminders.where((r) => !r.done).length;
    return StreamBuilder<List<PriestConfessorRecord>>(
      stream: _confession.watchMyConfessorsTable(),
      builder: (context, snap) {
        final overdue = (snap.data ?? const <PriestConfessorRecord>[])
            .where((r) => r.isOverdue30Days)
            .length;
        return Row(
          children: [
            _officeMetricPill(
              p: p,
              value: '$_altarNamesCount',
              label: 'على المذبح',
              icon: Icons.local_fire_department_rounded,
              color: p.gold,
              onTap: () => widget.onNavigateTab(3, subTab: 0),
            ),
            const SizedBox(width: 7),
            _officeMetricPill(
              p: p,
              value: '$_pendingVisitationsCount',
              label: 'للافتقاد',
              icon: Icons.home_work_outlined,
              color: p.accent,
              onTap: () => widget.onNavigateTab(3, subTab: 1),
            ),
            const SizedBox(width: 7),
            _officeMetricPill(
              p: p,
              value: '$overdue',
              label: '+٣٠ يوم',
              icon: Icons.notifications_active_outlined,
              color: overdue > 0 ? p.danger : p.sage,
              onTap: () => widget.onNavigateTab(2),
            ),
            const SizedBox(width: 7),
            _officeMetricPill(
              p: p,
              value: '$pendingReminders',
              label: 'تذكيراتي',
              icon: Icons.event_note_rounded,
              color: p.sage,
              onTap: _openAddQuickReminderSheet,
            ),
          ],
        );
      },
    );
  }

  Widget _officeMetricPill({
    required AppPalette p,
    required String value,
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: PressScale(
        scale: 0.96,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(height: 3),
              Text(
                value,
                style: GoogleFonts.cairo(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w900,
                  color: p.ink,
                  height: 1.1,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  fontSize: 9.8,
                  fontWeight: FontWeight.w700,
                  color: p.inkSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDailyAltarRubricCard(AppPalette p) {
    final rubric = PriestMinistryService.getTodayAltarRubric();
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: p.isDark
              ? const [Color(0xFF142447), Color(0xFF0C152B)]
              : const [Color(0xFFFDF8EE), Color(0xFFF3E8D0)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.goldBorder, width: 1.25),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: p.goldSoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.goldBorder),
                ),
                child: Icon(Icons.wb_incandescent_rounded, size: 18, color: p.gold),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'مصباح المذبح — دليل طقس اليوم تلقائياً',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.amiri(
                        fontSize: 19.5,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                    Text(
                      '${rubric.copticDateFormatted} • ${rubric.fastBadgeAr}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _rubricChip(p, Icons.music_note_rounded, rubric.tuneTypeAr),
              _rubricChip(p, Icons.calendar_view_week_rounded, rubric.adamOrWatosAr),
              _rubricChip(p, Icons.water_drop_outlined, rubric.seasonalLitanyAr),
              _rubricChip(p, Icons.auto_stories_outlined, rubric.suggestedFractionTitle),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            rubric.altarNoteAr,
            style: GoogleFonts.cairo(
              fontSize: 11.8,
              color: p.inkSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: () =>
                _openLiturgy(rubric.suggestedLiturgyId, rubric.suggestedLiturgyName),
            style: ElevatedButton.styleFrom(
              backgroundColor: p.gold,
              foregroundColor: const Color(0xFF141008),
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.menu_book_rounded, size: 17),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    'فتح ${rubric.suggestedLiturgyName} الآن',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 12.2,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rubricChip(AppPalette p, IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: p.isDark ? 0.72 : 0.95),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.goldBorder.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: p.gold),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.cairo(
                fontSize: 10.8,
                fontWeight: FontWeight.bold,
                color: p.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickRemindersCard(AppPalette p) {
    final visible = _reminders.take(4).toList();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.event_note_rounded, size: 19, color: p.gold),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'مفكرة مواعيد قدس أبونا السريعة',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.amiri(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                  ),
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: _openAddQuickReminderSheet,
                style: FilledButton.styleFrom(
                  backgroundColor: p.goldSoft,
                  foregroundColor: p.gold,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: Text(
                  'إضافة',
                  style: GoogleFonts.cairo(
                    fontSize: 11.2,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (visible.isEmpty)
            Text(
              'سجّل هنا في ثانيتين أي ميعاد افتقاد أو إكليل أو معمودية — محفوظة بخصوصية على موبايل قدسك.',
              style: GoogleFonts.cairo(
                fontSize: 11.5,
                color: p.inkMuted,
                height: 1.45,
              ),
            )
          else
            ...visible.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () async {
                        HapticFeedback.selectionClick();
                        final updated = _reminders
                            .map((r) =>
                                r.id == item.id ? r.copyWith(done: !r.done) : r)
                            .toList();
                        setState(() => _reminders = updated);
                        await PriestMinistryService.saveReminders(updated);
                      },
                      child: Icon(
                        item.done
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 20,
                        color: item.done ? p.sage : p.gold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '(${item.category}) ${item.text}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 12.2,
                          decoration:
                              item.done ? TextDecoration.lineThrough : null,
                          color: item.done ? p.inkMuted : p.ink,
                        ),
                      ),
                    ),
                    IconButton(
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(4),
                      icon: Icon(Icons.close_rounded, size: 16, color: p.inkMuted),
                      onPressed: () async {
                        final updated =
                            _reminders.where((r) => r.id != item.id).toList();
                        setState(() => _reminders = updated);
                        await PriestMinistryService.saveReminders(updated);
                      },
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGoodShepherdConsolationCard(AppPalette p) {
    final daily = PriestMinistryService.getTodayShepherdQuote();
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFEAC774).withValues(alpha: 0.6),
          width: 1.2,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/banner_priest_pastoral.jpg',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(color: const Color(0xFF101F40)),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    const Color(0xFF101F42).withValues(alpha: 0.65),
                    const Color(0xFF070F22).withValues(alpha: 0.94),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CopticCross(size: 15, color: Color(0xFFEAC774)),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'خلوة الراعي الصالح — كلمة تعزية لقدسك اليوم',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFFF3D591),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '«${daily.quote}»',
                  style: GoogleFonts.amiri(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '— ${daily.author}',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFEAC774),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '«${daily.scripture}» (${daily.scriptureRef})',
                    style: GoogleFonts.cairo(
                      fontSize: 11.5,
                      color: const Color(0xFFDCE5F5),
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sanctuaryTile({
    required AppPalette p,
    required String imageAsset,
    required IconData icon,
    required String title,
    required String sub,
    required VoidCallback onTap,
  }) {
    return PressScale(
      scale: 0.97,
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFFEAC774).withValues(alpha: 0.5),
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              imageAsset,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(color: const Color(0xFF132245)),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFF0E1C3D).withValues(alpha: 0.48),
                    const Color(0xFF070F22).withValues(alpha: 0.93),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 17, color: const Color(0xFFEAC774)),
                  const Spacer(),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.amiri(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      height: 1.15,
                    ),
                  ),
                  Text(
                    sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 9.8,
                      color: const Color(0xFFD5DFEE),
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

  Widget _pastoralQuickCard({
    required AppPalette p,
    required IconData icon,
    required String title,
    required String sub,
    required VoidCallback onTap,
  }) {
    return PressScale(
      scale: 0.96,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.border),
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: p.goldSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 20, color: p.gold),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sub,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                fontSize: 9.8,
                color: p.inkMuted,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
