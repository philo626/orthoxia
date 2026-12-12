import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/services/coptic_calendar_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/sacred_section_banner.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../models/katameros_model.dart';
import '../../providers/theme_provider.dart';

class KatamerosView extends StatefulWidget {
  final KatamerosDay katameros;
  final int? initialTabIndex;

  const KatamerosView({
    super.key,
    required this.katameros,
    this.initialTabIndex,
  });

  @override
  State<KatamerosView> createState() => _KatamerosViewState();
}

class _KatamerosViewState extends State<KatamerosView> {
  late int _activeEngine;
  List<dynamic> _sundaysMonths = [];
  List<dynamic> _greatLentWeeks = [];
  List<dynamic> _pentecostWeeks = [];
  bool _isLoading = true;

  int _selectedSundayMonthIdx = 0;
  int _selectedSundayIdx = 0;

  int _selectedLentWeekIdx = 0;
  int _selectedLentDayIdx = 0;

  int _selectedPentecostWeekIdx = 0;
  int _selectedPentecostDayIdx = 0;
  List<Map<String, String>> _annualResolvedReadings = [];
  final Map<String, List<String>> _expandedFullPsalms = {};
  final Set<String> _loadingFullPsalms = {};

  late int _selectedMonth;
  late int _selectedDay;
  bool _useVespersShift = true;
  DateTime? _pickedGregorianDate;

  @override
  void initState() {
    super.initState();
    final cycle = CopticCalendarService.detectActiveKatamerosCycle();
    _activeEngine = (widget.initialTabIndex ?? cycle.engineIndex).clamp(0, 3);
    _selectedMonth = cycle.copticDate.month.clamp(1, 13);
    _selectedDay = cycle.copticDate.day.clamp(1, 30);
    _loadKatamerosComplete(initialCycle: cycle);
  }

  Future<void> _loadKatamerosComplete({
    ({int engineIndex, int easterOffset, CopticDate copticDate, DateTime effectiveDate})?
        initialCycle,
  }) async {
    try {
      await CopticCalendarService.ensureLectionaryLoaded();
      final raw = await rootBundle.loadString(
        'assets/data/katameros_complete.json',
        cache: false,
      );
      final data = jsonDecode(raw) as Map<String, dynamic>;
      _sundaysMonths = data['sundays_katameros'] as List<dynamic>? ?? [];
      _greatLentWeeks = data['great_lent_katameros'] as List<dynamic>? ?? [];
      _pentecostWeeks = data['pentecost_katameros'] as List<dynamic>? ?? [];

      if (initialCycle != null) {
        _syncIndicesToCycle(initialCycle);
      }
      await _resolveAnnualReadings();
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _syncIndicesToCycle(
    ({int engineIndex, int easterOffset, CopticDate copticDate, DateTime effectiveDate}) cycle,
  ) {
    final mIdx = _sundaysMonths.indexWhere(
      (m) => (m is Map<String, dynamic>) && (m['month_num'] as num?)?.toInt() == cycle.copticDate.month,
    );
    if (mIdx >= 0) {
      _selectedSundayMonthIdx = mIdx;
      final suns = (_sundaysMonths[mIdx]['sundays'] as List<dynamic>? ?? []);
      final targetSunNum = ((cycle.copticDate.day - 1) ~/ 7) + 1;
      final sIdx = suns.indexWhere(
        (s) => (s is Map<String, dynamic>) && (s['sunday_num'] as num?)?.toInt() == targetSunNum,
      );
      _selectedSundayIdx = sIdx >= 0 ? sIdx : (targetSunNum - 1).clamp(0, suns.isEmpty ? 0 : suns.length - 1);
    }

    for (int wi = 0; wi < _greatLentWeeks.length; wi++) {
      final days = (_greatLentWeeks[wi]['days'] as List<dynamic>? ?? []);
      for (int di = 0; di < days.length; di++) {
        if ((days[di]['easter_offset'] as num?)?.toInt() == cycle.easterOffset) {
          _selectedLentWeekIdx = wi;
          _selectedLentDayIdx = di;
          break;
        }
      }
    }

    for (int wi = 0; wi < _pentecostWeeks.length; wi++) {
      final days = (_pentecostWeeks[wi]['days'] as List<dynamic>? ?? []);
      for (int di = 0; di < days.length; di++) {
        if ((days[di]['easter_offset'] as num?)?.toInt() == cycle.easterOffset) {
          _selectedPentecostWeekIdx = wi;
          _selectedPentecostDayIdx = di;
          break;
        }
      }
    }
  }

  Future<void> _pickGregorianDate() async {
    HapticFeedback.selectionClick();
    final now = DateTime.now();
    final initial = _pickedGregorianDate ?? CopticCalendarService.effectiveLiturgicalDate(now);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1950, 1, 1),
      lastDate: DateTime(2099, 12, 31),
      helpText: 'اختر التاريخ الميلادي لعرض قطمارس اليوم',
      cancelText: 'إلغاء',
      confirmText: 'عرض القراءات',
    );
    if (picked == null || !mounted) return;

    final cycle = CopticCalendarService.detectActiveKatamerosCycle(picked, false);
    setState(() {
      _pickedGregorianDate = picked;
      _activeEngine = cycle.engineIndex;
      _selectedMonth = cycle.copticDate.month.clamp(1, 13);
      _selectedDay = cycle.copticDate.day.clamp(1, 30);
      _syncIndicesToCycle(cycle);
    });
    await _resolveAnnualReadings();
  }

  Future<void> _toggleVespersDay() async {
    HapticFeedback.selectionClick();
    final nextShift = !_useVespersShift;
    final cycle = CopticCalendarService.detectActiveKatamerosCycle(DateTime.now(), nextShift);
    setState(() {
      _useVespersShift = nextShift;
      _pickedGregorianDate = null;
      _activeEngine = cycle.engineIndex;
      _selectedMonth = cycle.copticDate.month.clamp(1, 13);
      _selectedDay = cycle.copticDate.day.clamp(1, 30);
      _syncIndicesToCycle(cycle);
    });
    await _resolveAnnualReadings();
  }

  Future<void> _resolveAnnualReadings() async {
    final resolved = await CopticCalendarService.getResolvedReadingsForCopticDate(
      _selectedMonth,
      _selectedDay,
    );
    if (mounted) {
      setState(() => _annualResolvedReadings = resolved);
    } else {
      _annualResolvedReadings = resolved;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fontScale = context.watch<ThemeProvider>().fontScale;

    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: _isLoading
            ? Center(child: CircularProgressIndicator(color: p.accent))
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                    child: Row(
                      children: [
                        LuxeCircleButton(
                          icon: Icons.chevron_right_rounded,
                          onTap: () {
                            if (Navigator.canPop(context)) {
                              Navigator.pop(context);
                            }
                          },
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Hero(
                                tag: 'hero_katameros_icon',
                                child: Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: p.gold.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: p.gold.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.menu_book_rounded,
                                    color: p.gold,
                                    size: 16,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'القطمارس',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.sacred(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: p.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: _pickGregorianDate,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: p.goldSoft,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: p.goldBorder),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.calendar_month_rounded,
                                    size: 15, color: p.gold),
                                const SizedBox(width: 4),
                                Text(
                                  'ميلادي',
                                  style: AppTypography.ui(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: p.gold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Clear Vespers 5:00 PM notice banner (with 1-tap switch to today's civil date!)
                  if (CopticCalendarService.isAfterVespers() &&
                      _pickedGregorianDate == null)
                    Container(
                      margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: p.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.border),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.nights_stay_outlined,
                              size: 15, color: p.accent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _useVespersShift
                                  ? 'بعد ٥:٠٠ م (عشية) • تُعرض قراءات ${CopticCalendarService.todayLiturgical().formatted}'
                                  : 'عرض قراءات اليوم المدني (${CopticCalendarService.todayCivil().formatted})',
                              style: AppTypography.ui(
                                fontSize: 11,
                                color: p.inkSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: _toggleVespersDay,
                            child: Text(
                              _useVespersShift
                                  ? 'اليوم (${CopticCalendarService.todayCivil().day})'
                                  : 'عشية (${CopticCalendarService.todayLiturgical().day})',
                              style: AppTypography.ui(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: p.accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // 4-Engine Complete Katameros Selector (Ordered logically: اليومي/السنوي -> الآحاد -> الصوم الكبير -> الخماسين)
                  const SacredSectionBanner(
                    imageAsset: 'assets/images/bible_cover.jpg',
                    title: 'القطمارس الكنسي والقراءات اليومية',
                    subtitle: 'السنوي • الآحاد • الصوم الكبير • الخماسين المقدسة',
                    badge: 'قراءات الكنيسة',
                    height: 92,
                    margin: EdgeInsets.fromLTRB(14, 2, 14, 6),
                  ),
                  Container(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: p.surfaceMuted,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      children: [
                        _buildEngineTab(p, 3, 'السنوي'),
                        _buildEngineTab(p, 0, 'الآحاد'),
                        _buildEngineTab(p, 1, 'الصوم الكبير'),
                        _buildEngineTab(p, 2, 'الخماسين'),
                      ],
                    ),
                  ),

                  const SizedBox(height: 6),

                  Expanded(
                    child: _activeEngine == 0
                        ? _buildSundaysKatamerosView(p, fontScale)
                        : (_activeEngine == 1
                            ? _buildGreatLentKatamerosView(p, fontScale)
                            : (_activeEngine == 2
                                ? _buildPentecostKatamerosView(p, fontScale)
                                : _buildAnnualAndDailySynaxariumView(
                                    p, fontScale))),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildEngineTab(AppPalette p, int idx, String title) {
    final sel = _activeEngine == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _activeEngine = idx);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: sel ? p.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.ui(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: sel ? p.onAccent : p.ink,
            ),
          ),
        ),
      ),
    );
  }

  // ENGINE 1: قطمارس الآحاد
  Widget _buildSundaysKatamerosView(AppPalette p, double fontScale) {
    if (_sundaysMonths.isEmpty) {
      return Center(
        child: Text('جارٍ تحميل قراءات الآحاد...',
            style: AppTypography.ui(color: p.inkMuted)),
      );
    }
    final safeMIdx =
        _selectedSundayMonthIdx.clamp(0, _sundaysMonths.length - 1);
    final monthData = _sundaysMonths[safeMIdx] as Map<String, dynamic>;
    final sundays = monthData['sundays'] as List<dynamic>? ?? [];
    final safeSIdx = _selectedSundayIdx.clamp(0, sundays.length - 1);
    final sundayData = sundays[safeSIdx] as Map<String, dynamic>;
    final readings = sundayData['readings'] as List<dynamic>? ?? [];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
      children: [
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _sundaysMonths.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final m = _sundaysMonths[idx] as Map<String, dynamic>;
              final sel = idx == safeMIdx;
              return ChoiceChip(
                label: Text(
                  '${m['month_name']}',
                  style: AppTypography.ui(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: sel ? p.onAccent : p.ink,
                  ),
                ),
                selected: sel,
                selectedColor: p.accent,
                backgroundColor: p.surfaceElevated,
                showCheckmark: false,
                side: BorderSide(color: sel ? p.accent : p.border),
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _selectedSundayMonthIdx = idx;
                    _selectedSundayIdx = 0;
                  });
                },
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: List.generate(sundays.length, (sIdx) {
            final sel = sIdx == safeSIdx;
            const labels = [
              'الأحد الأول',
              'الأحد الثاني',
              'الأحد الثالث',
              'الأحد الرابع'
            ];
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedSundayIdx = sIdx);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: sel ? p.accent : p.surfaceElevated,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: sel ? p.accent : p.border),
                    ),
                    child: Text(
                      labels[sIdx % labels.length],
                      textAlign: TextAlign.center,
                      style: AppTypography.ui(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: sel ? p.onAccent : p.ink,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 12),
        Container(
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
                      '${sundayData['title']} • القس أنطونيوس فكري',
                      style: AppTypography.ui(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: p.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'محور الأحد: ${sundayData['theme']}',
                style: AppTypography.ui(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: p.accent,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${sundayData['father_commentary']}',
                style: AppTypography.ui(
                  fontSize: 12.5 * fontScale,
                  height: 1.6,
                  color: p.inkMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...readings.map((r) {
          final item = r as Map<String, dynamic>;
          return _buildReadingCard(
            p: p,
            section: '${item['section']}',
            reference: '${item['ref']}',
            text: '${item['text']}',
            fontScale: fontScale,
          );
        }),
      ],
    );
  }

  // ENGINE 2: قطمارس الصوم الكبير وصوم يونان
  Widget _buildGreatLentKatamerosView(AppPalette p, double fontScale) {
    if (_greatLentWeeks.isEmpty) {
      return Center(
        child: Text('جارٍ تحميل قطمارس الصوم الكبير...',
            style: AppTypography.ui(color: p.inkMuted)),
      );
    }
    final safeWIdx =
        _selectedLentWeekIdx.clamp(0, _greatLentWeeks.length - 1);
    final weekData = _greatLentWeeks[safeWIdx] as Map<String, dynamic>;
    final days = weekData['days'] as List<dynamic>? ?? [];
    final safeDIdx = _selectedLentDayIdx.clamp(0, days.length - 1);
    final dayData = days[safeDIdx] as Map<String, dynamic>;
    final readings = dayData['readings'] as List<dynamic>? ?? [];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
      children: [
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _greatLentWeeks.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final w = _greatLentWeeks[idx] as Map<String, dynamic>;
              final sel = idx == safeWIdx;
              return ChoiceChip(
                label: Text(
                  '${w['week_title']}',
                  style: AppTypography.ui(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: sel ? p.onAccent : p.ink,
                  ),
                ),
                selected: sel,
                selectedColor: p.accent,
                backgroundColor: p.surfaceElevated,
                showCheckmark: false,
                side: BorderSide(color: sel ? p.accent : p.border),
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _selectedLentWeekIdx = idx;
                    _selectedLentDayIdx = 0;
                  });
                },
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: days.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, dIdx) {
              final d = days[dIdx] as Map<String, dynamic>;
              final sel = dIdx == safeDIdx;
              return ChoiceChip(
                visualDensity: VisualDensity.compact,
                label: Text(
                  '${d['day_title']}',
                  style: AppTypography.ui(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: sel ? p.onAccent : p.ink,
                  ),
                ),
                selected: sel,
                selectedColor: p.accent,
                backgroundColor: p.surfaceElevated,
                showCheckmark: false,
                side: BorderSide(color: sel ? p.accent : p.border),
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedLentDayIdx = dIdx);
                },
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Container(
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
                      '${dayData['day_title']}',
                      style: AppTypography.ui(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: p.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'قطمارس الصوم الكبير • دير الشهيد العظيم مارمينا بمريوط',
                style: AppTypography.ui(
                  fontSize: 11.5,
                  color: p.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${dayData['contemplation']}',
                style: AppTypography.ui(
                  fontSize: 12.5 * fontScale,
                  height: 1.55,
                  color: p.inkMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...readings.map((r) {
          final item = r as Map<String, dynamic>;
          return _buildReadingCard(
            p: p,
            section: '${item['section']}',
            reference: '${item['ref']}',
            text: '${item['text']}',
            fontScale: fontScale,
          );
        }),
      ],
    );
  }

  // ENGINE 3: قطمارس الخماسين المقدسة الكامل (كل الـ ٥٠ يوماً من القيامة إلى العنصرة!)
  Widget _buildPentecostKatamerosView(AppPalette p, double fontScale) {
    if (_pentecostWeeks.isEmpty) {
      return Center(
        child: Text('جارٍ تحميل قطمارس الخماسين المقدسة...',
            style: AppTypography.ui(color: p.inkMuted)),
      );
    }
    final safeWIdx =
        _selectedPentecostWeekIdx.clamp(0, _pentecostWeeks.length - 1);
    final weekData = _pentecostWeeks[safeWIdx] as Map<String, dynamic>;
    final days = weekData['days'] as List<dynamic>? ?? [];
    final safeDIdx =
        _selectedPentecostDayIdx.clamp(0, days.isEmpty ? 0 : days.length - 1);
    final dayData = days.isNotEmpty
        ? days[safeDIdx] as Map<String, dynamic>
        : <String, dynamic>{};
    final readings = dayData['readings'] as List<dynamic>? ?? [];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
      children: [
        // 7 Weeks of Holy Fifty Selector
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _pentecostWeeks.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final w = _pentecostWeeks[idx] as Map<String, dynamic>;
              final sel = idx == safeWIdx;
              return ChoiceChip(
                label: Text(
                  '${w['week_title']}'.split('(').first.trim(),
                  style: AppTypography.ui(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: sel ? p.onAccent : p.ink,
                  ),
                ),
                selected: sel,
                selectedColor: p.accent,
                backgroundColor: p.surfaceElevated,
                showCheckmark: false,
                side: BorderSide(color: sel ? p.accent : p.border),
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _selectedPentecostWeekIdx = idx;
                    _selectedPentecostDayIdx = 0;
                  });
                },
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        // Days of the Selected Holy Fifty Week
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: days.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, dIdx) {
              final d = days[dIdx] as Map<String, dynamic>;
              final sel = dIdx == safeDIdx;
              return ChoiceChip(
                label: Text(
                  '${d['day_title']}'.split('(').first.trim(),
                  style: AppTypography.ui(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: sel ? p.onAccent : p.ink,
                  ),
                ),
                selected: sel,
                selectedColor: p.accent,
                backgroundColor: p.surfaceElevated,
                showCheckmark: false,
                side: BorderSide(color: sel ? p.accent : p.border),
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedPentecostDayIdx = dIdx);
                },
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.accentSoft,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.accent.withValues(alpha: 0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${dayData['day_title'] ?? ''}',
                style: AppTypography.sacred(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${weekData['week_title'] ?? ''}',
                style: AppTypography.ui(
                  fontSize: 11.5,
                  color: p.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${dayData['contemplation'] ?? weekData['week_theme'] ?? ''}',
                style: AppTypography.ui(
                  fontSize: 12.5 * fontScale,
                  height: 1.55,
                  color: p.inkMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (final rawR in readings)
          _buildReadingCard(
            p: p,
            section: '${(rawR as Map<String, dynamic>)['section'] ?? ''}',
            reference: '${rawR['ref'] ?? ''}',
            text: '${rawR['text'] ?? ''}',
            fontScale: fontScale,
          ),
      ],
    );
  }

  // ENGINE 4: السنوي والسنكسار اليومي (بنصوص قراءات القداس الكاملة!)
  Widget _buildAnnualAndDailySynaxariumView(
      AppPalette p, double fontScale) {
    final copticToday = CopticCalendarService.todayLiturgical();
    final monthName =
        CopticCalendarService.copticMonths[(_selectedMonth - 1).clamp(0, 12)];
    final seasonName = copticToday.seasonName;
    final maxDaysInSelected = _selectedMonth == 13 ? 6 : 30;
    final readingsList = _annualResolvedReadings.isNotEmpty
        ? _annualResolvedReadings
        : CopticCalendarService.getDailyReadingsBlueprint(
                _selectedMonth, _selectedDay)
            .map((r) => {
                  'type': r['type'] ?? '',
                  'ref': (r['full_ref'] != null && r['full_ref']!.isNotEmpty)
                      ? r['full_ref']!
                      : '${r['book']} (${r['chapter']} : ${r['verses']})',
                  'text': '',
                })
            .toList();
    final synItems = CopticCalendarService.getSynaxariumEventsForDate(
      _selectedMonth,
      _selectedDay,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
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
                  CopticCross(size: 22, color: p.accent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'اليوم المختار: $_selectedDay $monthName (اليوم: ${copticToday.formatted})',
                          style: AppTypography.sacred(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: p.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          CopticCalendarService.formatSeasonSubtitle(copticToday),
                          style: AppTypography.ui(
                            fontSize: 11.5,
                            color: p.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: p.surfaceMuted,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.border),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: _selectedMonth,
                          isExpanded: true,
                          dropdownColor: p.surfaceElevated,
                          style: AppTypography.ui(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: p.ink),
                          items: List.generate(
                            13,
                            (i) => DropdownMenuItem(
                              value: i + 1,
                              child: Text(
                                  'شهر ${CopticCalendarService.copticMonths[i]}'),
                            ),
                          ),
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() {
                              _selectedMonth = v;
                              if (_selectedMonth == 13 && _selectedDay > 6) {
                                _selectedDay = 6;
                              }
                            });
                            _resolveAnnualReadings();
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: p.surfaceMuted,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.border),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: _selectedDay.clamp(1, maxDaysInSelected),
                          isExpanded: true,
                          dropdownColor: p.surfaceElevated,
                          style: AppTypography.ui(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: p.ink),
                          items: List.generate(
                            maxDaysInSelected,
                            (i) => DropdownMenuItem(
                              value: i + 1,
                              child: Text('يوم ${i + 1}'),
                            ),
                          ),
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() => _selectedDay = v);
                            _resolveAnnualReadings();
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'قراءات القطمارس السنوي الكاملة ليوم $_selectedDay $monthName ($seasonName):',
          style: AppTypography.ui(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: p.ink,
          ),
        ),
        const SizedBox(height: 10),
        for (final r in readingsList)
          _buildReadingCard(
            p: p,
            section: r['type'] ?? '',
            reference: r['ref'] ?? '',
            text: (r['text'] ?? '').isNotEmpty
                ? r['text']!
                : 'الشاهد الكتابي: ${r['ref']}',
            fontScale: fontScale,
          ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'السنكسار اليومي:',
              style: AppTypography.ui(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: p.ink,
              ),
            ),
            Text(
              '$_selectedDay $monthName',
              style: AppTypography.ui(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: p.accent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...synItems.map((item) {
          final title = '${item['title'] ?? ''}'.trim();
          final body = '${item['text'] ?? item['summary'] ?? ''}'.trim();
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.surfaceElevated,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CopticCross(size: 16, color: p.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: AppTypography.sacred(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: p.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                if (body.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SelectableText(
                    body,
                    style: AppTypography.sacred(
                      fontSize: 18.5 * fontScale,
                      height: 1.85,
                      color: p.ink,
                    ),
                  ),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }

  ({int psalmNum, Set<int> highlightVerses})? _parsePsalmReference(
      String reference) {
    const arDigits = '٠١٢٣٤٥٦٧٨٩';
    var norm = reference;
    for (int i = 0; i < arDigits.length; i++) {
      norm = norm.replaceAll(arDigits[i], '$i');
    }
    final chMatch = RegExp(r'\((\d+)\s*:').firstMatch(norm) ??
        RegExp(r'مزمور\s*(\d+)').firstMatch(norm);
    if (chMatch == null) return null;
    final psalmNum = int.tryParse(chMatch.group(1) ?? '');
    if (psalmNum == null || psalmNum < 1 || psalmNum > 150) return null;

    final highlighted = <int>{};
    for (final m in RegExp(r'\(\d+\s*:\s*([^)]+)\)').allMatches(norm)) {
      final spec = m.group(1) ?? '';
      for (final seg in spec.split(RegExp(r'[,،;]'))) {
        final range = RegExp(r'(\d+)\s*-\s*(\d+)').firstMatch(seg);
        if (range != null) {
          final s = int.tryParse(range.group(1)!) ?? 0;
          final e = int.tryParse(range.group(2)!) ?? 0;
          for (int v = s; v <= e; v++) {
            highlighted.add(v);
          }
        } else {
          final single = RegExp(r'(\d+)').firstMatch(seg);
          if (single != null) {
            final v = int.tryParse(single.group(1)!) ?? 0;
            if (v > 0) highlighted.add(v);
          }
        }
      }
    }
    return (psalmNum: psalmNum, highlightVerses: highlighted);
  }

  Future<void> _toggleFullPsalm(String cardKey, int psalmNum) async {
    HapticFeedback.selectionClick();
    if (_expandedFullPsalms.containsKey(cardKey)) {
      setState(() => _expandedFullPsalms.remove(cardKey));
      return;
    }
    setState(() => _loadingFullPsalms.add(cardKey));
    final verses = await CopticCalendarService.getFullPsalmVerses(psalmNum);
    if (!mounted) return;
    setState(() {
      _loadingFullPsalms.remove(cardKey);
      if (verses.isNotEmpty) {
        _expandedFullPsalms[cardKey] = verses;
      }
    });
  }

  Widget _buildReadingCard({
    required AppPalette p,
    required String section,
    required String reference,
    required String text,
    required double fontScale,
  }) {
    final framing =
        CopticCalendarService.getReadingLiturgicalFraming(section, reference);
    final isPsalm = section.contains('مزمور');
    final parsedPsalm = isPsalm ? _parsePsalmReference(reference) : null;
    final cardKey = '$section::$reference';
    final fullVerses = _expandedFullPsalms[cardKey];
    final isLoadingFull = _loadingFullPsalms.contains(cardKey);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isPsalm ? p.gold.withValues(alpha: 0.35) : p.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  section,
                  style: AppTypography.ui(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: p.accent,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  reference,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.ui(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: p.crimson,
                  ),
                ),
              ),
            ],
          ),
          if (framing.intro.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: p.crimsonSoft.withValues(alpha: p.isDark ? 0.5 : 0.7),
                borderRadius: BorderRadius.circular(10),
                border: Border(
                  right: BorderSide(color: p.crimson, width: 2.5),
                ),
              ),
              child: Text(
                framing.intro,
                style: AppTypography.ui(
                  fontSize: 11.5 * fontScale,
                  height: 1.55,
                  color: p.crimson,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          SelectableText(
            text,
            textAlign: TextAlign.justify,
            style: AppTypography.sacred(
              fontSize: 20 * fontScale,
              height: 1.9,
              color: p.ink,
            ),
          ),
          if (isPsalm && parsedPsalm != null) ...[
            const SizedBox(height: 10),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _toggleFullPsalm(cardKey, parsedPsalm.psalmNum),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: p.goldSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.goldBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isLoadingFull)
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: p.gold,
                        ),
                      )
                    else
                      Icon(
                        fullVerses != null
                            ? Icons.expand_less_rounded
                            : Icons.auto_stories_rounded,
                        size: 17,
                        color: p.gold,
                      ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        fullVerses != null
                            ? 'إخفاء باقي المزمور (مزمور ${parsedPsalm.psalmNum} كامل — ${fullVerses.length} آية)'
                            : 'قراءة مزمور ${parsedPsalm.psalmNum} كاملاً (كل الآيات)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.ui(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: p.gold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (fullVerses != null && fullVerses.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.surfaceSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.gold.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        CopticCross(size: 14, color: p.gold),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'المزمور ${parsedPsalm.psalmNum} كاملاً (${fullVerses.length} آية — آيات القداس مميّزة بالذهبي)',
                            style: AppTypography.ui(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: p.gold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (int i = 0; i < fullVerses.length; i++)
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: parsedPsalm.highlightVerses.contains(i + 1)
                            ? const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6)
                            : EdgeInsets.zero,
                        decoration: parsedPsalm.highlightVerses.contains(i + 1)
                            ? BoxDecoration(
                                color: p.goldSoft,
                                borderRadius: BorderRadius.circular(10),
                                border: Border(
                                  right: BorderSide(color: p.gold, width: 2.5),
                                ),
                              )
                            : null,
                        child: SelectableText(
                          '${fullVerses[i]} (${i + 1})',
                          textAlign: TextAlign.justify,
                          style: AppTypography.sacred(
                            fontSize: 18.5 * fontScale,
                            height: 1.8,
                            fontWeight:
                                parsedPsalm.highlightVerses.contains(i + 1)
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                            color: p.ink,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
          if (framing.conclusion.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: p.goldSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '✦ ${framing.conclusion} ✦',
                textAlign: TextAlign.center,
                style: AppTypography.ui(
                  fontSize: 11.5 * fontScale,
                  fontWeight: FontWeight.bold,
                  color: p.gold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
