import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../core/services/coptic_calendar_service.dart';
import '../../core/services/coptic_fast_service.dart';
import '../../core/services/speech_pronunciation_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/sacred_section_banner.dart';
import '../../providers/theme_provider.dart';
import '../liturgies/widgets/kholagy_style_preferences.dart';

Map<String, dynamic> _decodeTasbehaJson(String raw) =>
    jsonDecode(raw) as Map<String, dynamic>;

/// Complete Coptic Orthodox Annual & Weekday Psalmody (الإبصلمودية السنوية وأيام الأسبوع),
/// Full Kiahk 7 & 4 Psalmody (الإبصلمودية الكيهكية), 82 Complete Doxologies (الذكصولوجيات),
/// Full 7-Day Holy Week Pascha (دلال البصخة المقدسة كاملاً بساعاته الليلية والنهارية),
/// and All Major/Minor/Saints + Movable Feasts Calculator.
class TasbehaPaschaView extends StatefulWidget {
  final int initialTab;
  final bool embedded;

  const TasbehaPaschaView({
    super.key,
    this.initialTab = 0,
    this.embedded = false,
  });

  @override
  State<TasbehaPaschaView> createState() => _TasbehaPaschaViewState();
}

class _TasbehaPaschaViewState extends State<TasbehaPaschaView>
    with SingleTickerProviderStateMixin {
  static Map<String, dynamic>? _cachedDataset;

  late TabController _tabController;
  int _selectedYear = DateTime.now().year;

  bool _loading = true;
  List<Map<String, dynamic>> _tasbehaSections = [];
  List<Map<String, dynamic>> _annualByDay = [];
  Map<String, dynamic> _annualVespersCore = {};
  List<Map<String, dynamic>> _annualMorningCore = [];
  List<Map<String, dynamic>> _weekdaySections = [];
  List<Map<String, dynamic>> _kiahkSections = [];
  List<Map<String, dynamic>> _seasonalDoxologies = [];
  List<Map<String, dynamic>> _paschaDays = [];
  List<Map<String, dynamic>> _fixedFeasts = [];

  String _tasbehaMode = 'annual'; // 'annual' | 'weekdays' | 'kiahk' | 'doxologies'
  /// 'vespers' | 'midnight' | 'morning' (Giza 2013 3-service selector for Annual Psalmody)
  String _annualService = 'midnight';
  /// Kiahk stage/day group filter matching psalmody-of-kahkia-ar-cop.pdf
  String _kiahkGroupFilter = 'all';
  /// 0 = الأحد, 1 = الإثنين, 2 = الثلاثاء, 3 = الأربعاء, 4 = الخميس, 5 = الجمعة, 6 = السبت, -1 = كل الأيام
  int _selectedTasbehaDay = DateTime.now().weekday % 7;
  int _selectedTasbehaIdx = 0;
  int _selectedWeekdayIdx = 0;
  int _selectedKiahkIdx = 0;
  String _doxQuery = '';
  bool _showArabic = true;
  bool _showCoptic = true;
  bool _showArabized = true;
  KholagyFontChoice _readerFont = KholagyFontChoice.amiri;
  KholagyColorPreset _readerColor = KholagyColorPreset.appDefault;

  int _selectedPaschaDayIdx = 0;
  String _paschaPeriodFilter = 'all'; // 'all' | 'day' | 'night'
  int _selectedPaschaHourIdx = -1; // -1 = show all filtered hours, >= 0 = specific hour
  int _thokCount = 0; // Interactive 12x Thok Te Ti Gom counter
  bool _churchModeActive = false;
  AppThemeMode? _prevThemeBeforeChurchMode;
  String _feastFilter = 'movable'; // 'movable' | 'major' | 'minor' | 'saints'

  static const List<({int id, String label, String keyword, String tune})> _tasbehaDayDefs = [
    (id: 0, label: 'الأحد', keyword: 'الأحد', tune: 'آدام'),
    (id: 1, label: 'الإثنين', keyword: 'الإثنين', tune: 'آدام'),
    (id: 2, label: 'الثلاثاء', keyword: 'الثلاثاء', tune: 'آدام'),
    (id: 3, label: 'الأربعاء', keyword: 'الأربعاء', tune: 'واطس'),
    (id: 4, label: 'الخميس', keyword: 'الخميس', tune: 'واطس'),
    (id: 5, label: 'الجمعة', keyword: 'الجمعة', tune: 'واطس'),
    (id: 6, label: 'السبت', keyword: 'السبت', tune: 'واطس'),
  ];

  static const List<String> _paschaShortDayLabels = [
    'سبت لعازر',
    'أحد الشعانين',
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'خميس العهد',
    'الجمعة العظيمة',
    'سبت الفرح',
    'أحد القيامة',
  ];

  static const List<({String id, String label})> _kiahkGroupDefs = [
    (id: 'all', label: 'كل السهرة ٧ و ٤'),
    (id: 'intro_vespers', label: 'العشية والمقدمة'),
    (id: 'kiahk_hoos_1', label: 'الهوس الكيهكي والأول'),
    (id: 'mon_tue', label: 'الإثنين والثلاثاء'),
    (id: 'hoos_2_wed_thu', label: 'الثاني والأربعاء والخميس'),
    (id: 'hoos_3_commem', label: 'الثالث والمجمع'),
    (id: 'fri_sat', label: 'الجمعة والسبت بالتفاسير'),
    (id: 'hoos_4_sun', label: 'الرابع والأحد (٧ تفاسير)'),
  ];

  List<Map<String, dynamic>> _kiahkSectionsForGroup(String group) {
    if (group == 'all') return _kiahkSections;
    final filtered = _kiahkSections
        .where((s) => '${s['group'] ?? ''}' == group)
        .toList();
    return filtered.isNotEmpty ? filtered : _kiahkSections;
  }

  Map<String, dynamic>? _annualDayEntry(int dayId) {
    if (dayId < 0 || dayId > 6 || _annualByDay.isEmpty) return null;
    for (final d in _annualByDay) {
      if ((d['day_id'] as num?)?.toInt() == dayId) return d;
    }
    return dayId < _annualByDay.length ? _annualByDay[dayId] : null;
  }

  List<Map<String, dynamic>> _sectionsForTasbehaDay(int dayId) {
    final effectiveDay = (dayId >= 0 && dayId <= 6) ? dayId : 0;
    final dayEntry = _annualDayEntry(effectiveDay);
    final daySpecificFromGiza = dayEntry != null
        ? (dayEntry['day_specific'] as List? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList()
        : <Map<String, dynamic>>[];

    // Mode: Weekdays Theotokias & Psaliat only
    if (_tasbehaMode == 'weekdays') {
      if (dayId < 0) return _weekdaySections;
      if (daySpecificFromGiza.isNotEmpty) return daySpecificFromGiza;
      final kw = _tasbehaDayDefs[effectiveDay].keyword;
      final fallback = _weekdaySections
          .where((s) => '${s['title'] ?? ''}'.contains(kw))
          .toList();
      return fallback.isNotEmpty ? fallback : _weekdaySections;
    }

    // Mode: Annual Psalmody — 3 Complete Giza 2013 Services (Vespers / Midnight / Morning)
    if (_annualService == 'vespers' && _annualVespersCore.isNotEmpty) {
      final prefix = (_annualVespersCore['prefix'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final suffix = (_annualVespersCore['suffix'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      return [...prefix, ...daySpecificFromGiza, ...suffix];
    }

    if (_annualService == 'morning' && _annualMorningCore.isNotEmpty) {
      final isAdamDay = effectiveDay <= 2; // Sun, Mon, Tue = Adam; Wed..Sat = Watos
      final morningList = <Map<String, dynamic>>[];
      for (final sec in _annualMorningCore) {
        final sid = '${sec['id'] ?? ''}';
        if (sid == 'morn_cymbals_adam' && !isAdamDay) continue;
        if (sid == 'morn_cymbals_watos' && isAdamDay) continue;
        morningList.add(sec);
      }
      // Include the selected day's Psali right before Creed in Morning Tasbeha
      final dayPsalis = daySpecificFromGiza
          .where((s) => '${s['title'] ?? ''}'.contains('إبصالية'))
          .toList();
      if (dayPsalis.isNotEmpty && morningList.length >= 2) {
        morningList.insertAll(morningList.length - 2, dayPsalis);
      }
      return morningList;
    }

    // Default: Complete Midnight Psalmody (Giza 2013 order) with selected day's exact Psali + Theotokia + Lobsh + Conclusion!
    if (_tasbehaSections.isEmpty) return daySpecificFromGiza;
    final composed = <Map<String, dynamic>>[];
    for (final sec in _tasbehaSections) {
      final t = '${sec['title'] ?? ''}';
      if (t.contains('الإبصالية والثيؤطوكية')) {
        if (daySpecificFromGiza.isNotEmpty) {
          composed.addAll(daySpecificFromGiza);
        } else {
          composed.add(sec);
        }
      } else {
        composed.add(sec);
      }
    }
    return composed;
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
    _loadData();
    KholagyStyleStore.load().then((pref) {
      if (mounted) {
        setState(() {
          _readerFont = pref.font;
          _readerColor = pref.color;
        });
      }
    });
  }

  Future<void> _loadData() async {
    try {
      Map<String, dynamic> map;
      if (_cachedDataset != null) {
        map = _cachedDataset!;
      } else {
        final raw = await rootBundle
            .loadString('assets/data/tasbeha_pascha_complete.json');
        map = await compute(_decodeTasbehaJson, raw);
        _cachedDataset = map;
      }
      _tasbehaSections = (map['tasbeha'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      _annualByDay = (map['annual_by_day'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      _annualVespersCore = Map<String, dynamic>.from(
        map['annual_vespers_core'] as Map? ?? const {},
      );
      _annualMorningCore = (map['annual_morning_core'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      _weekdaySections = (map['weekday_tasbeha'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      _kiahkSections = (map['kiahk_tasbeha'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      _seasonalDoxologies = (map['seasonal_doxologies'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      _paschaDays = (map['pascha_days'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      _fixedFeasts = (map['fixed_feasts'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    if (_churchModeActive) {
      try {
        WakelockPlus.disable();
      } catch (_) {}
    }
    SpeechPronunciationService().stop();
    _tabController.dispose();
    super.dispose();
  }

  void _copyText(String text) {
    if (text.trim().isEmpty) return;
    HapticFeedback.lightImpact();
    Clipboard.setData(ClipboardData(text: text.trim()));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(milliseconds: 1400),
        content: Text('تم نسخ النص', style: GoogleFonts.cairo(fontSize: 12.5)),
      ),
    );
  }

  static const List<String> _arDays = [
    'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد',
  ];
  static const List<String> _arMonths = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  String _formatArabicDate(DateTime dt) {
    final dayName = _arDays[(dt.weekday - 1).clamp(0, 6)];
    final monthName = _arMonths[(dt.month - 1).clamp(0, 11)];
    return '$dayName، ${dt.day} $monthName ${dt.year}';
  }

  void _openSectionsIndexSheet({
    required String title,
    required List<String> labels,
    required int selectedIndex,
    required ValueChanged<int> onPick,
  }) {
    final p = context.palette;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.72,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: p.border)),
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: p.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '$title (${labels.length})',
              style: GoogleFonts.amiri(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.separated(
                itemCount: labels.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (_, i) {
                  final sel = i == selectedIndex;
                  return Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      dense: true,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: sel ? p.accent : p.border),
                      ),
                      tileColor: sel ? p.goldSoft : p.surfaceSubtle,
                      leading: CircleAvatar(
                        radius: 14,
                        backgroundColor: sel ? p.accent : p.surface,
                        child: Text(
                          '${i + 1}',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: sel ? p.onAccent : p.ink,
                          ),
                        ),
                      ),
                      title: Text(
                        labels[i],
                        style: GoogleFonts.cairo(
                          fontSize: 12.5,
                          fontWeight: sel ? FontWeight.bold : FontWeight.w500,
                          color: sel ? p.accent : p.ink,
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        onPick(i);
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _readerColor.resolvePalette(context.palette);
    final fontScale = context.watch<ThemeProvider>().fontScale;
    final movableFeasts =
        CopticCalendarService.getMovableFeastsForYear(_selectedYear);

    final tabBar = TabBar(
      controller: _tabController,
      indicatorColor: p.accent,
      labelColor: p.accent,
      unselectedLabelColor: p.inkMuted,
      labelStyle: GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 12),
      tabs: const [
        Tab(text: 'التسبحة (الإبصلمودية)'),
        Tab(text: 'البصخة المقدسة'),
        Tab(text: 'الأعياد والأصوام'),
      ],
    );

    final body = _loading
        ? Center(child: CircularProgressIndicator(color: p.accent))
        : TabBarView(
            controller: _tabController,
            children: [
              _buildTasbehaTab(p, fontScale),
              _buildPaschaTab(p, fontScale),
              _buildFeastsTab(p, movableFeasts),
            ],
          );

    if (widget.embedded) {
      return Column(
        children: [
          Material(color: p.background, child: tabBar),
          Divider(color: p.border, height: 1),
          Expanded(child: body),
        ],
      );
    }

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.background,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'التسبحة والبصخة والأعياد المتحركة',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.amiri(
            fontWeight: FontWeight.w700,
            fontSize: 20,
            color: p.ink,
          ),
        ),
        actions: [
          IconButton(
            tooltip: _churchModeActive
                ? 'إيقاف وضع الكنيسة (منع قفل الشاشة)'
                : 'وضع الكنيسة (إبقاء الشاشة مضاءة وخافتة)',
            icon: Icon(
              _churchModeActive ? Icons.church_rounded : Icons.church_outlined,
              color: _churchModeActive ? p.accent : p.inkMuted,
            ),
            onPressed: () {
              HapticFeedback.selectionClick();
              final themeProv = context.read<ThemeProvider>();
              setState(() => _churchModeActive = !_churchModeActive);
              try {
                if (_churchModeActive) {
                  _prevThemeBeforeChurchMode = themeProv.mode;
                  WakelockPlus.enable();
                  themeProv.setThemeMode(AppThemeMode.amoledChurch);
                } else {
                  WakelockPlus.disable();
                  themeProv.setThemeMode(
                    _prevThemeBeforeChurchMode ?? AppThemeMode.lightParchment,
                  );
                }
              } catch (_) {}
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  duration: const Duration(seconds: 2),
                  content: Text(
                    _churchModeActive
                        ? 'تم تفعيل وضع الكنيسة: الشاشة هتفضل مضاءة وخافتة للصلاة ☦️'
                        : 'تم إيقاف وضع الكنيسة',
                    style: GoogleFonts.cairo(fontSize: 12.5),
                  ),
                ),
              );
            },
          ),
        ],
        bottom: tabBar,
      ),
      body: body,
    );
  }

  // ==================== TAB 1: COMPLETE ANNUAL + WEEKDAYS + KIAHK + DOXOLOGIES ====================
  Widget _buildTasbehaTab(AppPalette p, double fontScale) {
    if (_tasbehaSections.isEmpty) {
      return Center(
        child: Text('جارٍ تحميل الإبصلمودية...',
            style: GoogleFonts.cairo(color: p.inkMuted)),
      );
    }

    // Clean Katameros-style Psalmody Type Dropdown + Language Toggles (ع | ق | م)
    final modeItems = <DropdownMenuItem<String>>[
      DropdownMenuItem(
        value: 'annual',
        child: Text('الإبصلمودية السنوية (${_tasbehaSections.length} قسماً)',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: p.ink)),
      ),
      if (_weekdaySections.isNotEmpty)
        DropdownMenuItem(
          value: 'weekdays',
          child: Text('ثيؤطوكيات أيام الأسبوع (${_weekdaySections.length})',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: p.ink)),
        ),
      DropdownMenuItem(
        value: 'kiahk',
        child: Text('الإبصلمودية الكيهكية ٧ و ٤ (${_kiahkSections.length})',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: p.ink)),
      ),
      DropdownMenuItem(
        value: 'doxologies',
        child: Text('ذكصولوجيات المناسبات والأعياد (${_seasonalDoxologies.length})',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: p.ink)),
      ),
    ];

    final bannerImg = (_tasbehaMode == 'kiahk' || _tasbehaMode == 'doxologies')
        ? 'assets/images/banner_madayeh.jpg'
        : 'assets/images/banner_tasbeha.jpg';
    final bannerTitle = _tasbehaMode == 'kiahk'
        ? 'الإبصلمودية الكيهكية المقدسة'
        : (_tasbehaMode == 'doxologies'
            ? 'ذكصولوجيات المناسبات والأعياد'
            : (_tasbehaMode == 'weekdays'
                ? 'ثيؤطوكيات وإبصاليات الأسبوع'
                : 'الإبصلمودية السنوية (تسبحة نصف الليل)'));

    final modeSwitcher = Column(
      children: [
        SacredSectionBanner(
          imageAsset: bannerImg,
          title: bannerTitle,
          subtitle: 'اختر نوع الإبصلمودية والقسم مباشرة من القوائم أدناه',
          badge: 'التسبحة المقدسة',
          height: 98,
          margin: const EdgeInsets.fromLTRB(14, 8, 14, 6),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
          child: Row(
            children: [
              Expanded(
                child: LiturgicalDropdownBox<String>(
                  label: 'نوع الإبصلمودية',
                  dense: true,
                  value: _tasbehaMode,
                  items: modeItems,
                  onChanged: (v) {
                    if (v == null) return;
                    HapticFeedback.selectionClick();
                    SpeechPronunciationService().stop();
                    setState(() => _tasbehaMode = v);
                  },
                ),
              ),
              const SizedBox(width: 6),
              // Katameros-style Language Toggles (ع | ق | م)
              _langTogglePill(p, 'ع', _showArabic, () {
                if (_showArabic && !_showCoptic && !_showArabized) return;
                setState(() => _showArabic = !_showArabic);
              }),
              const SizedBox(width: 4),
              _langTogglePill(p, 'ق', _showCoptic, () {
                if (_showCoptic && !_showArabic && !_showArabized) return;
                setState(() => _showCoptic = !_showCoptic);
              }),
              const SizedBox(width: 4),
              _langTogglePill(p, 'م', _showArabized, () {
                if (_showArabized && !_showArabic && !_showCoptic) return;
                setState(() => _showArabized = !_showArabized);
              }),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  KholagyStyleStore.showStylePickerSheet(
                    context: context,
                    currentFont: _readerFont,
                    currentColor: _readerColor,
                    onChanged: (font, color) {
                      setState(() {
                        _readerFont = font;
                        _readerColor = color;
                      });
                    },
                  );
                },
                child: Container(
                  width: 34,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _readerColor != KholagyColorPreset.appDefault ||
                            _readerFont != KholagyFontChoice.amiri
                        ? p.goldSoft
                        : p.surface,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: p.border),
                  ),
                  child: Icon(Icons.palette_outlined, size: 17, color: p.accent),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    if (_tasbehaMode == 'doxologies') {
      final q = _doxQuery.trim();
      final filteredDox = q.isEmpty
          ? _seasonalDoxologies
          : _seasonalDoxologies.where((d) {
              return '${d['season'] ?? ''}'.contains(q) ||
                  '${d['arabic'] ?? ''}'.contains(q);
            }).toList();

      final bodyStyle = GoogleFonts.amiri(
        fontSize: 18 * fontScale,
        height: 1.85,
        color: p.ink,
      );
      final copStyle = TextStyle(
        fontFamily: 'Coptic',
        fontSize: 14 * fontScale,
        color: p.inkSecondary,
        height: 1.55,
      );

      return Column(
        children: [
          modeSwitcher,
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            child: TextField(
              onChanged: (v) => setState(() => _doxQuery = v),
              style: GoogleFonts.cairo(fontSize: 13, color: p.ink),
              decoration: const InputDecoration(
                hintText: 'ابحث في ٨٢ ذكصولوجية (العذراء، ميخائيل، مارجرجس، أنطونيوس...)...',
                prefixIcon: Icon(Icons.search_rounded, size: 19),
                isDense: true,
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 116),
              itemCount: filteredDox.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, idx) {
                final dox = filteredDox[idx];
                final ar = '${dox['arabic'] ?? ''}';
                final cop = '${dox['coptic'] ?? ''}';
                final ab = '${dox['arabized'] ?? ''}';
                return GestureDetector(
                  onLongPress: () => _copyText(ar),
                  child: Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: p.surfaceElevated,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            CopticCross(size: 14, color: p.accent),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${dox['season'] ?? ''}',
                                style: GoogleFonts.amiri(
                                  fontSize: 18.5 * fontScale.clamp(0.85, 1.3),
                                  fontWeight: FontWeight.bold,
                                  color: p.accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (_showArabic || (!_showCoptic && !_showArabized))
                          Text(ar, style: bodyStyle),
                        if (_showArabized && ab.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            ab,
                            style: GoogleFonts.ibmPlexSansArabic(
                              fontSize: 13 * fontScale,
                              color: p.crimson,
                              fontWeight: FontWeight.w600,
                              height: 1.6,
                            ),
                          ),
                        ],
                        if (_showCoptic && cop.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            cop,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.left,
                            style: copStyle,
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    }

    final List<Map<String, dynamic>> activeList;
    final int activeIdx;
    if (_tasbehaMode == 'weekdays' && _weekdaySections.isNotEmpty) {
      activeList = _selectedTasbehaDay >= 0
          ? _sectionsForTasbehaDay(_selectedTasbehaDay)
          : _weekdaySections;
      activeIdx = _selectedWeekdayIdx;
    } else if (_tasbehaMode == 'kiahk' && _kiahkSections.isNotEmpty) {
      activeList = _kiahkSectionsForGroup(_kiahkGroupFilter);
      activeIdx = _selectedKiahkIdx;
    } else {
      activeList = _sectionsForTasbehaDay(_selectedTasbehaDay);
      activeIdx = _selectedTasbehaIdx;
    }

    final safeIdx = activeIdx.clamp(0, activeList.length - 1);
    final sec = activeList[safeIdx];
    final title = '${sec['title'] ?? ''}';
    final subtitle = '${sec['subtitle'] ?? sec['tune'] ?? ''}';
    final coptic = '${sec['coptic'] ?? ''}';
    final arabized = '${sec['arabized'] ?? ''}';
    final arabic = '${sec['arabic'] ?? ''}';

    void setActiveIdx(int newIdx) {
      SpeechPronunciationService().stop();
      setState(() {
        if (_tasbehaMode == 'weekdays') {
          _selectedWeekdayIdx = newIdx;
        } else if (_tasbehaMode == 'kiahk') {
          _selectedKiahkIdx = newIdx;
        } else {
          _selectedTasbehaIdx = newIdx;
        }
      });
    }

    final showDayBar = _tasbehaMode == 'annual' || _tasbehaMode == 'weekdays';
    final showAnnualServiceBar = _tasbehaMode == 'annual';
    final showKiahkGroupBar = _tasbehaMode == 'kiahk';

    Widget annualServicePill(String id, String label) {
      final sel = _annualService == id;
      return Expanded(
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            SpeechPronunciationService().stop();
            setState(() {
              _annualService = id;
              _selectedTasbehaIdx = 0;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: sel ? p.accent : p.surfaceElevated,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: sel ? p.accent : p.border),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.cairo(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: sel ? p.onAccent : p.ink,
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        modeSwitcher,
        if (showDayBar)
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
              children: [
                ..._tasbehaDayDefs.map((d) {
                  final sel = _selectedTasbehaDay == d.id;
                  final isToday = (DateTime.now().weekday % 7) == d.id;
                  return Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: ChoiceChip(
                      showCheckmark: false,
                      selected: sel,
                      selectedColor: p.accent,
                      backgroundColor: p.surfaceElevated,
                      side: BorderSide(
                        color: sel
                            ? p.accent
                            : (isToday ? p.accent.withValues(alpha: 0.55) : p.border),
                      ),
                      visualDensity: VisualDensity.compact,
                      label: Text(
                        isToday ? '${d.label} (اليوم • ${d.tune})' : '${d.label} (${d.tune})',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: sel ? p.onAccent : p.ink,
                        ),
                      ),
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        SpeechPronunciationService().stop();
                        setState(() {
                          _selectedTasbehaDay = d.id;
                          _selectedTasbehaIdx = 0;
                          _selectedWeekdayIdx = 0;
                        });
                      },
                    ),
                  );
                }),
                ChoiceChip(
                  showCheckmark: false,
                  selected: _selectedTasbehaDay == -1,
                  selectedColor: p.accent,
                  backgroundColor: p.surfaceElevated,
                  side: BorderSide(color: _selectedTasbehaDay == -1 ? p.accent : p.border),
                  visualDensity: VisualDensity.compact,
                  label: Text(
                    'كل الأيام',
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _selectedTasbehaDay == -1 ? p.onAccent : p.ink,
                    ),
                  ),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    SpeechPronunciationService().stop();
                    setState(() {
                      _selectedTasbehaDay = -1;
                      _selectedTasbehaIdx = 0;
                      _selectedWeekdayIdx = 0;
                    });
                  },
                ),
              ],
            ),
          ),
        if (showAnnualServiceBar)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
            child: Row(
              children: [
                annualServicePill('vespers', 'تسبحة عشية 🌙'),
                const SizedBox(width: 6),
                annualServicePill('midnight', 'نصف الليل (الجيزة) ✝️'),
                const SizedBox(width: 6),
                annualServicePill('morning', 'تسبحة باكر ☀️'),
              ],
            ),
          ),
        if (showKiahkGroupBar)
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
              itemCount: _kiahkGroupDefs.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, i) {
                final g = _kiahkGroupDefs[i];
                final sel = _kiahkGroupFilter == g.id;
                return ChoiceChip(
                  showCheckmark: false,
                  selected: sel,
                  selectedColor: p.accent,
                  backgroundColor: p.surfaceElevated,
                  side: BorderSide(color: sel ? p.accent : p.border),
                  visualDensity: VisualDensity.compact,
                  label: Text(
                    g.label,
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: sel ? p.onAccent : p.ink,
                    ),
                  ),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    SpeechPronunciationService().stop();
                    setState(() {
                      _kiahkGroupFilter = g.id;
                      _selectedKiahkIdx = 0;
                    });
                  },
                );
              },
            ),
          ),
        // Katameros-style Instant Section Jump Dropdown + Full Index Button
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          child: Row(
            children: [
              Expanded(
                child: LiturgicalDropdownBox<int>(
                  label: 'الانتقال السريع للقسم (${safeIdx + 1} من ${activeList.length})',
                  dense: true,
                  value: safeIdx,
                  items: List.generate(activeList.length, (i) {
                    return DropdownMenuItem<int>(
                      value: i,
                      child: Text(
                        '${i + 1}. ${activeList[i]['title'] ?? ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: p.accent,
                        ),
                      ),
                    );
                  }),
                  onChanged: (v) {
                    if (v != null) {
                      HapticFeedback.selectionClick();
                      setActiveIdx(v);
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'فهرس الإبصلمودية الكامل',
                style: IconButton.styleFrom(
                  backgroundColor: p.goldSoft,
                  foregroundColor: p.accent,
                ),
                icon: const Icon(Icons.format_list_bulleted_rounded, size: 20),
                onPressed: () => _openSectionsIndexSheet(
                  title: 'فهرس الإبصلمودية',
                  labels: activeList.map((e) => '${e['title'] ?? ''}').toList(),
                  selectedIndex: safeIdx,
                  onPick: setActiveIdx,
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: () {
            final alignedBlocks =
                _parseAlignedTasbehaBlocks(arabic, coptic, arabized);

            Widget buildHeaderCard() {
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: p.surfaceElevated,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: p.accent.withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        CopticCross(size: 18, color: p.accent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            title,
                            style: GoogleFonts.amiri(
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              color: p.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: GoogleFonts.ibmPlexSansArabic(
                          fontSize: 12,
                          color: p.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        SpeechPlayStopButton(
                          textToSpeak: '$title. $arabic',
                          label: title,
                          playText: 'استماع للقسم',
                          stopText: 'إيقاف الصوت',
                          compact: true,
                        ),
                        const Spacer(),
                        Text(
                          'القسم ${safeIdx + 1} من ${activeList.length}',
                          style: GoogleFonts.ibmPlexSansArabic(
                            fontSize: 11.5,
                            color: p.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }

            Widget buildPrevNextRow() {
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (safeIdx > 0)
                    OutlinedButton.icon(
                      onPressed: () => setActiveIdx(safeIdx - 1),
                      icon: Icon(Icons.arrow_back_rounded,
                          size: 16, color: p.accent),
                      label: Text('القسم السابق',
                          style: GoogleFonts.ibmPlexSansArabic(color: p.accent)),
                      style: OutlinedButton.styleFrom(
                          side: BorderSide(color: p.border)),
                    )
                  else
                    const SizedBox.shrink(),
                  if (safeIdx < activeList.length - 1)
                    ElevatedButton.icon(
                      onPressed: () => setActiveIdx(safeIdx + 1),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                      label: Text('القسم التالي',
                          style: GoogleFonts.ibmPlexSansArabic(
                              fontWeight: FontWeight.w700)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: p.accent,
                        foregroundColor: p.onAccent,
                        elevation: 0,
                      ),
                    )
                  else
                    const SizedBox.shrink(),
                ],
              );
            }

            if (alignedBlocks != null) {
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 116),
                itemCount: alignedBlocks.length + 2,
                itemBuilder: (context, idx) {
                  if (idx == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: buildHeaderCard(),
                    );
                  }
                  if (idx == alignedBlocks.length + 1) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: buildPrevNextRow(),
                    );
                  }
                  final block = alignedBlocks[idx - 1];
                  if (block.isHeader) {
                    return _buildTasbehaPieceBanner(p, block, fontScale);
                  }
                  return _buildTasbehaAlignedStanzaCard(p, block, fontScale);
                },
              );
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 116),
              children: [
                buildHeaderCard(),
                const SizedBox(height: 12),

                // Coptic & Arabized Stanza Box (respects ع | ق | م toggles)
                if ((_showCoptic && coptic.isNotEmpty) ||
                    (_showArabized && arabized.isNotEmpty)) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.accentSoft,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.accent.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_showCoptic && coptic.isNotEmpty) ...[
                          Text(
                            'النص القبطي:',
                            style: GoogleFonts.ibmPlexSansArabic(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: p.accent,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            coptic,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.left,
                            style: TextStyle(
                              fontFamily: 'Coptic',
                              fontSize: 15 * fontScale,
                              color: p.ink,
                              height: 1.6,
                            ),
                          ),
                        ],
                        if (_showArabized && arabized.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            'النطق القبطي المعرب:',
                            style: GoogleFonts.ibmPlexSansArabic(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: p.crimson,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            arabized,
                            style: GoogleFonts.ibmPlexSansArabic(
                              fontSize: 13.5 * fontScale,
                              fontWeight: FontWeight.w600,
                              color: p.crimson,
                              height: 1.65,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Full Verbatim Arabic Text
                if (_showArabic || (!_showCoptic && !_showArabized))
                  GestureDetector(
                    onLongPress: () => _copyText(arabic),
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: p.surfaceElevated,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: p.border),
                      ),
                      child: Text(
                        arabic,
                        style: _readerFont.buildArabicStyle(
                          fontSize: 20 * fontScale,
                          height: 1.9,
                          color: p.ink,
                        ),
                      ),
                    ),
                  ),

                const SizedBox(height: 16),
                buildPrevNextRow(),
              ],
            );
          }(),
        ),
      ],
    );
  }

  bool _isTasbehaPieceHeader(String ar, String co) {
    final cleanAr = ar.trim();
    final cleanCo = co.trim();
    return cleanAr.startsWith('القطعة') ||
        cleanAr.startsWith('الشيرات') ||
        cleanAr.startsWith('الربع') ||
        cleanCo == '-' ||
        cleanCo.startsWith('Ϯϩⲟⲩⲓϯ') ||
        cleanCo.startsWith('Ϯⲙⲁϩ');
  }

  List<_TasbehaBlock>? _parseAlignedTasbehaBlocks(
    String arabic,
    String coptic,
    String arabized,
  ) {
    final arLines = arabic
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final coLines = coptic
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final abLines = arabized
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (coLines.length < 4 ||
        arLines.length != coLines.length ||
        abLines.length != coLines.length) {
      return null;
    }

    final blocks = <_TasbehaBlock>[];
    final curAr = <String>[];
    final curCo = <String>[];
    final curAb = <String>[];

    void flushStanza() {
      if (curAr.isEmpty) return;
      blocks.add(_TasbehaBlock(
        isHeader: false,
        arabic: curAr.join('\n'),
        coptic: curCo.join('\n'),
        arabized: curAb.join('\n'),
      ));
      curAr.clear();
      curCo.clear();
      curAb.clear();
    }

    for (int i = 0; i < arLines.length; i++) {
      final ar = arLines[i];
      final co = coLines[i];
      final ab = abLines[i];

      if (_isTasbehaPieceHeader(ar, co)) {
        flushStanza();
        blocks.add(_TasbehaBlock(
          isHeader: true,
          arabic: ar,
          coptic: co == '-' ? '' : co,
          arabized: ab == '-' ? '' : ab,
        ));
        continue;
      }

      if ((ar.startsWith('+') || co.startsWith('+')) && curAr.isNotEmpty) {
        flushStanza();
      }

      curAr.add(ar);
      curCo.add(co);
      curAb.add(ab);

      if (curAr.length >= 4) {
        flushStanza();
      }
    }
    flushStanza();
    return blocks;
  }

  Widget _buildTasbehaPieceBanner(
    AppPalette p,
    _TasbehaBlock block,
    double fontScale,
  ) {
    return Container(
      margin: const EdgeInsets.only(top: 6, bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: p.accentSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.accent.withValues(alpha: 0.45)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CopticCross(size: 13, color: p.accent),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  block.arabic,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.amiri(
                    fontSize: 18 * fontScale,
                    fontWeight: FontWeight.w700,
                    color: p.accent,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              CopticCross(size: 13, color: p.accent),
            ],
          ),
          if ((_showCoptic && block.coptic.isNotEmpty) ||
              (_showArabized && block.arabized.isNotEmpty)) ...[
            const SizedBox(height: 4),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 2,
              children: [
                if (_showCoptic && block.coptic.isNotEmpty)
                  Text(
                    block.coptic,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontFamily: 'Coptic',
                      fontSize: 13.5 * fontScale,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                if (_showArabized && block.arabized.isNotEmpty)
                  Text(
                    block.arabized,
                    style: GoogleFonts.ibmPlexSansArabic(
                      fontSize: 12 * fontScale,
                      fontWeight: FontWeight.w600,
                      color: p.crimson,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTasbehaAlignedStanzaCard(
    AppPalette p,
    _TasbehaBlock block,
    double fontScale,
  ) {
    final showCo = _showCoptic && block.coptic.isNotEmpty;
    final showAb = _showArabized && block.arabized.isNotEmpty;
    final showAr = _showArabic || (!showCo && !showAb);

    return GestureDetector(
      onLongPress: () => _copyText(
        [
          if (showCo) block.coptic,
          if (showAb) block.arabized,
          if (showAr) block.arabic,
        ].join('\n\n'),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
        decoration: BoxDecoration(
          color: p.surfaceElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showCo) ...[
              Text(
                block.coptic,
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontFamily: 'Coptic',
                  fontSize: 15 * fontScale,
                  fontWeight: FontWeight.w600,
                  color: p.accent,
                  height: 1.65,
                ),
              ),
              if (showAb || showAr)
                Divider(
                  height: 16,
                  thickness: 0.6,
                  color: p.border.withValues(alpha: 0.7),
                ),
            ],
            if (showAb) ...[
              Text(
                block.arabized,
                textAlign: TextAlign.center,
                style: GoogleFonts.ibmPlexSansArabic(
                  fontSize: 13.5 * fontScale,
                  fontWeight: FontWeight.w600,
                  color: p.crimson,
                  height: 1.65,
                ),
              ),
              if (showAr)
                Divider(
                  height: 16,
                  thickness: 0.6,
                  color: p.border.withValues(alpha: 0.7),
                ),
            ],
            if (showAr)
              Text(
                block.arabic,
                textAlign: TextAlign.center,
                style: _readerFont.buildArabicStyle(
                  fontSize: 19.5 * fontScale,
                  fontWeight: FontWeight.w600,
                  color: p.ink,
                  height: 1.75,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _langTogglePill(
    AppPalette p,
    String label,
    bool active,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        width: 32,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? p.accent : p.surface,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: active ? p.accent : p.border),
        ),
        child: Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: active ? p.onAccent : p.inkMuted,
          ),
        ),
      ),
    );
  }

  Widget _paschaPeriodPill(AppPalette p, String id, String label) {
    final sel = _paschaPeriodFilter == id;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() {
          _paschaPeriodFilter = id;
          _selectedPaschaHourIdx = -1;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: sel ? p.crimson : p.surfaceElevated,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: sel ? p.crimson : p.border),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.cairo(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: sel ? Colors.white : p.ink,
          ),
        ),
      ),
    );
  }

  // ==================== TAB 2: COMPLETE 7-DAY HOLY WEEK PASCHA (EVERY HOUR VERBATIM!) ====================
  Widget _buildPaschaTab(AppPalette p, double fontScale) {
    if (_paschaDays.isEmpty) {
      return Center(
        child: Text('جارٍ تحميل دلال البصخة المقدسة...',
            style: GoogleFonts.cairo(color: p.inkMuted)),
      );
    }
    final safeDay = _selectedPaschaDayIdx.clamp(0, _paschaDays.length - 1);
    final day = _paschaDays[safeDay];
    final allSections = (day['sections'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    bool isNightSection(Map<String, dynamic> s) {
      final label = '${s['hour'] ?? s['title'] ?? ''}';
      return label.contains('ليل') ||
          label.contains('عشية') ||
          label.contains('مساء') ||
          label.contains('أبوغالمسيس') ||
          label.contains('أبو غالمسيس');
    }

    final hasNightSections = allSections.any(isNightSection);
    final hasDaySections = allSections.any((s) => !isNightSection(s));
    final sections = _paschaPeriodFilter == 'night'
        ? allSections.where(isNightSection).toList()
        : (_paschaPeriodFilter == 'day'
            ? allSections.where((s) => !isNightSection(s)).toList()
            : allSections);

    final visibleSections = (_selectedPaschaHourIdx >= 0 &&
            _selectedPaschaHourIdx < sections.length)
        ? [sections[_selectedPaschaHourIdx]]
        : sections;

    final bodyStyle = GoogleFonts.amiri(
      fontSize: 19 * fontScale,
      height: 1.85,
      color: p.ink,
    );

    return Column(
      children: [
        // Sacred Holy Week Banner
        SacredSectionBanner(
          imageAsset: 'assets/images/banner_pascha.jpg',
          title: 'دلال أسبوع الآلام المقدس',
          subtitle: '${day['day_name']} • ${day['tone'] ?? 'اللحن الإدريبي الحزايني'}',
          badge: 'البصخة المقدسة',
          height: 92,
          margin: const EdgeInsets.fromLTRB(14, 8, 14, 6),
        ),

        // 1-Tap Holy Week Day Selector Pills (سبت لعازر → أحد القيامة)
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: _paschaDays.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, i) {
              final sel = safeDay == i;
              final shortLabel = i < _paschaShortDayLabels.length
                  ? _paschaShortDayLabels[i]
                  : '${_paschaDays[i]['day_name']}';
              return ChoiceChip(
                showCheckmark: false,
                selected: sel,
                selectedColor: p.crimson,
                backgroundColor: p.surfaceElevated,
                side: BorderSide(color: sel ? p.crimson : p.border),
                visualDensity: VisualDensity.compact,
                label: Text(
                  shortLabel,
                  style: GoogleFonts.cairo(
                    fontSize: 11.2,
                    fontWeight: FontWeight.w700,
                    color: sel ? Colors.white : p.ink,
                  ),
                ),
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  SpeechPronunciationService().stop();
                  setState(() {
                    _selectedPaschaDayIdx = i;
                    _paschaPeriodFilter = 'all';
                    _selectedPaschaHourIdx = -1;
                    _thokCount = 0;
                  });
                },
              );
            },
          ),
        ),
        const SizedBox(height: 6),

        // Period Filter (كل السواعي / النهارية / الليلية) + Hour Jump Dropdown
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          child: Column(
            children: [
              if (hasDaySections && hasNightSections) ...[
                Row(
                  children: [
                    Expanded(
                      child: _paschaPeriodPill(p, 'all', 'كل السواعي (${allSections.length})'),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _paschaPeriodPill(p, 'day', 'النهارية ☀️'),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _paschaPeriodPill(p, 'night', 'الليلية 🌙'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
              ],
              if (sections.isNotEmpty)
                LiturgicalDropdownBox<int>(
                  label: 'اختر الساعة (${sections.length})',
                  dense: true,
                  value: _selectedPaschaHourIdx.clamp(-1, sections.length - 1),
                  items: [
                    DropdownMenuItem<int>(
                      value: -1,
                      child: Text(
                        'كل السواعي المعروضة (${sections.length})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                        ),
                      ),
                    ),
                    ...List.generate(sections.length, (sIdx) {
                      final hrLabel =
                          '${sections[sIdx]['hour'] ?? sections[sIdx]['title'] ?? 'ساعة ${sIdx + 1}'}';
                      return DropdownMenuItem<int>(
                        value: sIdx,
                        child: Text(
                          hrLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 11.8,
                            fontWeight: FontWeight.w700,
                            color: p.accent,
                          ),
                        ),
                      );
                    }),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    HapticFeedback.selectionClick();
                    setState(() => _selectedPaschaHourIdx = v);
                  },
                ),
            ],
          ),
        ),

        // Lazy ListView.builder for 60fps Smooth Reading of Full Holy Week Texts
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 95),
            itemCount: visibleSections.length + 2,
            itemBuilder: (ctx, idx) {
              if (idx == 0) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: p.surfaceElevated,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.crimson.withValues(alpha: 0.45)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          CopticCross(size: 18, color: p.crimson),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${day['day_name']}',
                              style: GoogleFonts.amiri(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: p.ink,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: p.crimsonSoft,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${sections.length} ساعة/قسم',
                              style: GoogleFonts.cairo(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: p.crimson,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${day['subtitle']} • ${day['tone']}',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: p.accent,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${day['overview']}',
                        style: GoogleFonts.cairo(
                          fontSize: 12.5,
                          color: p.inkMuted,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                );
              }
              if (idx == 1) {
                final dayId = '${day['id'] ?? ''}';
                final hasMyGoodSavior = dayId == 'maundy_thursday' ||
                    dayId == 'good_friday' ||
                    dayId == 'bright_saturday';
                final thokArabic = hasMyGoodSavior
                    ? 'لك القوة والمجد والبركة والعزة إلى الأبد آمين.\nيا ربي يسوع المسيح مخلصي الصالح، لك القوة والمجد والبركة والعزة إلى الأبد آمين.'
                    : 'لك القوة والمجد والبركة والعزة إلى الأبد آمين.\nعمانوئيل إلهنا وملكنا، لك القوة والمجد والبركة والعزة إلى الأبد آمين.\nيا ربي يسوع المسيح، لك القوة والمجد والبركة والعزة إلى الأبد آمين.';
                final thokArabized = hasMyGoodSavior
                    ? 'ثوك تي تي جوم نيم بي أو أو نيم بي إسمو نيم بي أماهي شا إينيه آمين.\nبا تشويس إيسوس بي خريستوس باصوتير إن أغاثوس، ثوك تي تي جوم...'
                    : 'ثوك تي تي جوم نيم بي أو أو نيم بي إسمو نيم بي أماهي شا إينيه آمين.\nإممانوئيل بين نوتي بين أورو، با تشويس إيسوس بي خريستوس.';
                final thokCoptic = hasMyGoodSavior
                    ? 'Ⲑⲱⲕ ⲧⲉ ϯϫⲟⲙ ⲛⲉⲙ ⲡⲓⲱ̀ⲟⲩ ⲛⲉⲙ ⲡⲓⲥ̀ⲙⲟⲩ ⲛⲉⲙ ⲡⲓⲁ̀ⲙⲁϩⲓ ϣⲁ ⲉ̀ⲛⲉϩ ⲁ̀ⲙⲏⲛ.\nⲠⲁϭⲟⲓⲥ Ⲓⲏⲥⲟⲩⲥ Ⲡⲓⲭ̀ⲣⲓⲥⲧⲟⲥ ⲡⲁⲥⲱⲧⲏⲣ ⲛ̀ⲁ̀ⲅⲁⲑⲟⲥ.'
                    : 'Ⲑⲱⲕ ⲧⲉ ϯϫⲟⲙ ⲛⲉⲙ ⲡⲓⲱ̀ⲟⲩ ⲛⲉⲙ ⲡⲓⲥ̀ⲙⲟⲩ ⲛⲉⲙ ⲡⲓⲁ̀ⲙⲁϩⲓ ϣⲁ ⲉ̀ⲛⲉϩ ⲁ̀ⲙⲏⲛ.\nⲈⲙⲙⲁⲛⲟⲩⲏⲗ Ⲡⲉⲛⲛⲟⲩϯ Ⲡⲉⲛⲟⲩⲣⲟ • Ⲡⲁϭⲟⲓⲥ Ⲓⲏⲥⲟⲩⲥ Ⲡⲓⲭ̀ⲣⲓⲥⲧⲟⲥ.';

                return Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.accentSoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.accent.withValues(alpha: 0.45)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'تسبحة البصخة «ثوك تي تي جوم» كاملة',
                                  style: GoogleFonts.cairo(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: p.ink,
                                  ),
                                ),
                                Text(
                                  _thokCount >= 12
                                      ? 'أتممت ١٢ مرة لهذه الساعة ✓'
                                      : 'تُقال ١٢ مرة في كل ساعة${hasMyGoodSavior ? " (بإضافة «مخلصي الصالح»)" : ""}',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    color: _thokCount >= 12 ? p.success : p.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_thokCount > 0)
                            IconButton(
                              tooltip: 'تصفير',
                              icon: Icon(Icons.refresh_rounded, size: 18, color: p.inkMuted),
                              onPressed: () => setState(() => _thokCount = 0),
                            ),
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              setState(() {
                                _thokCount = _thokCount >= 12 ? 0 : _thokCount + 1;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: _thokCount >= 12 ? p.success : p.accent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$_thokCount / 12',
                                style: GoogleFonts.cairo(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: p.onAccent,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: p.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: p.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              thokArabic,
                              style: GoogleFonts.amiri(
                                fontSize: 17.5 * fontScale.clamp(0.85, 1.3),
                                fontWeight: FontWeight.w700,
                                color: p.ink,
                                height: 1.65,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              thokArabized,
                              style: GoogleFonts.cairo(
                                fontSize: 12 * fontScale.clamp(0.85, 1.25),
                                fontWeight: FontWeight.w600,
                                color: p.crimson,
                                height: 1.55,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              thokCoptic,
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                fontFamily: 'Coptic',
                                fontSize: 13.5 * fontScale.clamp(0.85, 1.25),
                                color: p.accent,
                                height: 1.5,
                              ),
                            ),
                            const Divider(height: 16),
                            Text(
                              'ختام كل ساعة بصخة: الطلبة • كيرياليسون (١٢ مرة) • أبانا الذي في السموات... • الرب يباركنا ويحفظنا بسلام، آمين.',
                              style: GoogleFonts.cairo(
                                fontSize: 11.2,
                                color: p.inkMuted,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }

              final sec = visibleSections[idx - 2];
              final secTitle = '${sec['hour'] ?? sec['title'] ?? ''}';
              final secRef = '${sec['ref'] ?? ''}';
              final secBody = '${sec['text'] ?? sec['arabic'] ?? ''}';
              final secCop = '${sec['coptic'] ?? ''}';
              final secAb = '${sec['arabized'] ?? ''}';

              return GestureDetector(
                onLongPress: () => _copyText('$secTitle\n$secBody'),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: p.surfaceElevated,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  secTitle,
                                  style: GoogleFonts.cairo(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: p.crimson,
                                  ),
                                ),
                                if (secRef.isNotEmpty)
                                  Text(
                                    secRef,
                                    style: GoogleFonts.cairo(
                                      fontSize: 11,
                                      color: p.accent,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          SpeechPlayStopButton(
                            textToSpeak: '$secTitle. ${secBody.length > 1800 ? secBody.substring(0, 1800) : secBody}',
                            label: secTitle,
                            playText: 'استماع',
                            stopText: 'إيقاف',
                            compact: true,
                          ),
                        ],
                      ),
                      if (secCop.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          secCop,
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            fontFamily: 'Coptic',
                            fontSize: 14 * fontScale,
                            color: p.accent,
                            height: 1.5,
                          ),
                        ),
                      ],
                      if (secAb.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          secAb,
                          style: GoogleFonts.cairo(
                            fontSize: 12.5 * fontScale,
                            fontWeight: FontWeight.w600,
                            color: p.inkMuted,
                            height: 1.5,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Text(secBody, style: bodyStyle),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  DateTime? _resolveMovableFixedFeastDate(String feastName, int year) {
    final easter = CopticCalendarService.computeOrthodoxEaster(year);
    DateTime shift(int days) {
      final u = DateTime.utc(easter.year, easter.month, easter.day)
          .add(Duration(days: days));
      return DateTime(u.year, u.month, u.day);
    }

    if (feastName.contains('الشعانين')) return shift(-7);
    if (feastName.contains('القيامة')) return easter;
    if (feastName.contains('الصعود')) return shift(39);
    if (feastName.contains('العنصرة')) return shift(49);
    if (feastName.contains('خميس العهد')) return shift(-3);
    if (feastName.contains('أحد توما')) return shift(7);
    return null;
  }

  Widget _buildYearSwitcherCard(
    AppPalette p,
    bool isLeapSelected,
    int apostlesDays,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.accent.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: 'السنة السابقة',
                onPressed: () => setState(() => _selectedYear--),
                icon: Icon(Icons.chevron_right_rounded, color: p.accent),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      'التقويم الكنسي الحقيقي للأعياد والأصوام',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkMuted),
                    ),
                    Text(
                      'سنة $_selectedYear ميلادية${isLeapSelected ? " (كبيسة)" : ""}',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.amiri(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: p.ink,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'السنة التالية',
                onPressed: () => setState(() => _selectedYear++),
                icon: Icon(Icons.chevron_left_rounded, color: p.accent),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'مدة صوم الرسل سنة $_selectedYear: $apostlesDays يوماً',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: p.accent,
                  ),
                ),
              ),
              if (_selectedYear != DateTime.now().year)
                GestureDetector(
                  onTap: () =>
                      setState(() => _selectedYear = DateTime.now().year),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: p.surfaceMuted,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: p.border),
                    ),
                    child: Text(
                      'رجوع لسنة ${DateTime.now().year}',
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: p.ink,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFastStatusChip(AppPalette p, DateTime start, DateTime end) {
    final now = DateTime.now();
    final todayUtc = DateTime.utc(now.year, now.month, now.day);
    final startUtc = DateTime.utc(start.year, start.month, start.day);
    final endUtc = DateTime.utc(end.year, end.month, end.day);

    final String label;
    final Color bg;
    final Color fg;
    if (!todayUtc.isBefore(startUtc) && !todayUtc.isAfter(endUtc)) {
      final rem = endUtc.difference(todayUtc).inDays;
      label = rem == 0 ? 'اليوم الأخير' : 'جاري الآن • متبقي $rem يوم';
      bg = p.crimson.withValues(alpha: 0.16);
      fg = p.crimson;
    } else if (todayUtc.isBefore(startUtc)) {
      final daysUntil = startUtc.difference(todayUtc).inDays;
      label = daysUntil == 1 ? 'يبدأ غداً' : 'بعد $daysUntil يوماً';
      bg = p.accentSoft;
      fg = p.accent;
    } else {
      label = 'انتهى';
      bg = p.surfaceMuted;
      fg = p.inkMuted;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: GoogleFonts.cairo(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildFastDateRow(
    AppPalette p,
    IconData icon,
    String label,
    DateTime dt, {
    Color? iconColor,
  }) {
    final coptic = CopticCalendarService.fromGregorian(dt);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 14, color: iconColor ?? p.accent),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: GoogleFonts.cairo(fontSize: 11.8, color: p.ink, height: 1.45),
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  TextSpan(text: _formatArabicDate(dt)),
                  TextSpan(
                    text: ' (${coptic.formatted})',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: p.accent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== TAB 3: ALL COPTIC FEASTS, FASTS & MOVABLE CALCULATOR ====================
  Widget _buildFeastsTab(AppPalette p, List<Map<String, dynamic>> movable) {
    final filteredFixed =
        _fixedFeasts.where((f) => f['group'] == _feastFilter).toList();
    final todayFast = CopticFastService.getTodayFastStatus();
    final apostlesDays =
        CopticCalendarService.apostlesFastDurationForYear(_selectedYear);
    final isLeapSelected = CopticCalendarService.isGregorianLeapYear(_selectedYear);
    final yearFasts = CopticFastService.getCanonicalFastsForYear(_selectedYear);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 95),
      children: [
        // Live Today's Fasting Status Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: todayFast.isFastingToday
                ? p.crimson.withValues(alpha: 0.10)
                : p.accentSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: todayFast.isFastingToday
                  ? p.crimson.withValues(alpha: 0.45)
                  : p.accent.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                todayFast.isFastingToday
                    ? Icons.nights_stay_rounded
                    : Icons.auto_awesome_rounded,
                color: todayFast.isFastingToday ? p.crimson : p.accent,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'النهاردة: ${todayFast.title}',
                            style: GoogleFonts.cairo(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: p.ink,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: p.surfaceElevated,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: p.border),
                          ),
                          child: Text(
                            !todayFast.isFastingToday
                                ? 'فطار'
                                : (todayFast.fishAllowed ? 'صوم بسمك' : 'نباتي بدون سمك'),
                            style: GoogleFonts.cairo(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: todayFast.isFastingToday ? p.crimson : p.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      todayFast.abstinenceGuide,
                      style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        color: p.inkMuted,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _feastPill(p, 'movable', 'حاسبة السنة ($_selectedYear)'),
              const SizedBox(width: 8),
              _feastPill(p, 'fasts', 'الأصوام الكنسية (٧)'),
              const SizedBox(width: 8),
              _feastPill(p, 'major', 'السيدية الكبرى (٧)'),
              const SizedBox(width: 8),
              _feastPill(p, 'minor', 'السيدية الصغرى (٧)'),
              const SizedBox(width: 8),
              _feastPill(p, 'saints', 'العذراء والقديسين'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildYearSwitcherCard(p, isLeapSelected, apostlesDays),
        const SizedBox(height: 12),
        if (_feastFilter == 'movable') ...[
          ...movable.map((f) {
            final dt = f['date'] as DateTime;
            final coptic = CopticCalendarService.fromGregorian(dt);
            final isMajor = f['type'] == 'major_feast';
            final isFast = f['type'] == 'fast';
            final note = '${f['note'] ?? ''}'.trim();
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isMajor ? p.accentSoft : p.surfaceElevated,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isMajor
                      ? p.accent
                      : (isFast ? p.crimson.withValues(alpha: 0.45) : p.border),
                  width: isMajor ? 1.3 : 1,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      isMajor
                          ? Icons.auto_awesome_rounded
                          : (isFast
                              ? Icons.nights_stay_rounded
                              : Icons.church_rounded),
                      color: isFast ? p.crimson : p.accent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${f['name']}',
                          style: GoogleFonts.cairo(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: p.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatArabicDate(dt),
                          style: GoogleFonts.cairo(
                              fontSize: 12, color: p.inkMuted),
                        ),
                        Text(
                          'الموافق قبطياً: ${coptic.formatted}',
                          style: GoogleFonts.cairo(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: p.accent,
                          ),
                        ),
                        if (note.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            note,
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              color: p.inkMuted,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ] else if (_feastFilter == 'fasts') ...[
          for (final fast in yearFasts)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: p.surfaceElevated,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: ('${fast['degree'] ?? ''}').contains('أولى')
                      ? p.crimson.withValues(alpha: 0.45)
                      : p.border,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.nights_stay_rounded,
                        size: 18,
                        color: ('${fast['degree'] ?? ''}').contains('أولى')
                            ? p.crimson
                            : p.accent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${fast['name']}',
                          style: GoogleFonts.amiri(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: p.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: ('${fast['degree'] ?? ''}').contains('أولى')
                              ? p.crimson.withValues(alpha: 0.14)
                              : p.accentSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${fast['degree']}',
                          style: GoogleFonts.cairo(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: ('${fast['degree'] ?? ''}').contains('أولى')
                                ? p.crimson
                                : p.accent,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: p.surfaceMuted,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'المدة: ${fast['duration']}',
                          style: GoogleFonts.cairo(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: p.ink,
                          ),
                        ),
                      ),
                      if (fast['startDate'] is DateTime &&
                          fast['endDate'] is DateTime &&
                          fast['id'] != 'paramon')
                        _buildFastStatusChip(
                          p,
                          fast['startDate'] as DateTime,
                          fast['endDate'] as DateTime,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Exact Computus-calculated Dates Box for _selectedYear
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(10, 9, 10, 6),
                    decoration: BoxDecoration(
                      color: p.surfaceMuted.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: p.accent.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (fast['id'] == 'paramon') ...[
                          _buildFastDateRow(
                            p,
                            Icons.play_arrow_rounded,
                            'برامون الميلاد',
                            fast['startDate'] as DateTime,
                            iconColor: p.crimson,
                          ),
                          if ((fast['startDate'] as DateTime) !=
                              (fast['endDate'] as DateTime))
                            _buildFastDateRow(
                              p,
                              Icons.stop_rounded,
                              'حتى يوم',
                              fast['endDate'] as DateTime,
                              iconColor: p.crimson,
                            ),
                          _buildFastDateRow(
                            p,
                            Icons.play_arrow_rounded,
                            'برامون الغطاس',
                            fast['secondStartDate'] as DateTime,
                            iconColor: p.crimson,
                          ),
                          if ((fast['secondStartDate'] as DateTime) !=
                              (fast['secondEndDate'] as DateTime))
                            _buildFastDateRow(
                              p,
                              Icons.stop_rounded,
                              'حتى يوم',
                              fast['secondEndDate'] as DateTime,
                              iconColor: p.crimson,
                            ),
                        ] else if (fast['id'] == 'wed_fri') ...[
                          _buildFastDateRow(
                            p,
                            Icons.auto_awesome_rounded,
                            'يُفطر في الخماسين من',
                            fast['noFastStartDate'] as DateTime,
                          ),
                          _buildFastDateRow(
                            p,
                            Icons.flag_rounded,
                            'حتى عيد العنصرة',
                            fast['noFastEndDate'] as DateTime,
                          ),
                        ] else ...[
                          _buildFastDateRow(
                            p,
                            Icons.play_arrow_rounded,
                            'يبدأ الصوم',
                            fast['startDate'] as DateTime,
                            iconColor: p.crimson,
                          ),
                          _buildFastDateRow(
                            p,
                            Icons.stop_rounded,
                            'ينتهي الصوم',
                            fast['endDate'] as DateTime,
                            iconColor: p.crimson,
                          ),
                          if (fast['feastDate'] is DateTime)
                            _buildFastDateRow(
                              p,
                              Icons.auto_awesome_rounded,
                              '${fast['feastName']}',
                              fast['feastDate'] as DateTime,
                            ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'السمك: ${fast['fish']}',
                    style: GoogleFonts.cairo(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: p.accent,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${fast['meaning']}',
                    style: GoogleFonts.cairo(
                      fontSize: 12.5,
                      color: p.inkMuted,
                      height: 1.55,
                    ),
                  ),
                ],
              ),
            ),
        ] else ...[
          for (final f in filteredFixed)
            Builder(builder: (context) {
              final resolvedDt =
                  _resolveMovableFixedFeastDate('${f['name'] ?? ''}', _selectedYear);
              final resolvedCoptic = resolvedDt != null
                  ? CopticCalendarService.fromGregorian(resolvedDt)
                  : null;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: p.surfaceElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CopticCross(size: 16, color: p.accent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${f['name']}',
                            style: GoogleFonts.amiri(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: p.ink,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: p.accentSoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${f['tone']}',
                            style: GoogleFonts.cairo(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: p.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    if (resolvedDt != null && resolvedCoptic != null)
                      Text(
                        'موعد سنة $_selectedYear: ${_formatArabicDate(resolvedDt)} • ${resolvedCoptic.formatted}',
                        style: GoogleFonts.cairo(
                          fontSize: 11.8,
                          fontWeight: FontWeight.w800,
                          color: p.crimson,
                        ),
                      )
                    else
                      Text(
                        'القبطي: ${f['coptic']} • الميلادي: ${f['gregorian']}',
                        style: GoogleFonts.cairo(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: p.crimson,
                        ),
                      ),
                    const SizedBox(height: 5),
                    Text(
                      '${f['meaning']}',
                      style: GoogleFonts.cairo(
                        fontSize: 12.5,
                        color: p.inkMuted,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ],
    );
  }

  Widget _feastPill(AppPalette p, String id, String label) {
    final sel = _feastFilter == id;
    return ChoiceChip(
      showCheckmark: false,
      selected: sel,
      selectedColor: p.accent,
      backgroundColor: p.surfaceElevated,
      side: BorderSide(color: sel ? p.accent : p.border),
      label: Text(
        label,
        style: GoogleFonts.cairo(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: sel ? p.onAccent : p.ink,
        ),
      ),
      onSelected: (_) {
        HapticFeedback.selectionClick();
        setState(() => _feastFilter = id);
      },
    );
  }
}

class _TasbehaBlock {
  final bool isHeader;
  final String arabic;
  final String coptic;
  final String arabized;

  const _TasbehaBlock({
    required this.isHeader,
    required this.arabic,
    required this.coptic,
    required this.arabized,
  });
}
