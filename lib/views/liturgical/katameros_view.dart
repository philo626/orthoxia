import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/services/coptic_calendar_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../models/katameros_model.dart';
import '../../providers/theme_provider.dart';
import '../synaxarium/synaxarium_daily_view.dart';

class KatamerosView extends StatefulWidget {
  final KatamerosDay katameros;
  final int initialTabIndex;

  const KatamerosView({
    super.key,
    required this.katameros,
    this.initialTabIndex = 0,
  });

  @override
  State<KatamerosView> createState() => _KatamerosViewState();
}

class _KatamerosViewState extends State<KatamerosView> {
  late int _activeEngine;
  List<dynamic> _sundaysMonths = [];
  List<dynamic> _greatLentWeeks = [];
  bool _isLoading = true;

  int _selectedSundayMonthIdx = 0;
  int _selectedSundayIdx = 0;

  int _selectedLentWeekIdx = 0;
  int _selectedLentDayIdx = 0;

  int _selectedPentecostIdx = 0;
  List<Map<String, String>> _pentecostResolvedReadings = [];
  List<Map<String, String>> _annualResolvedReadings = [];

  late int _selectedMonth;
  late int _selectedDay;
  String _selectedSynCategory = 'today';

  static const List<Map<String, dynamic>> _pentecostOccasions = [
    {
      'title': 'أحد القيامة المجيد (عيد الفصح)',
      'subtitle': 'الأسبوع الأول من الخماسين • «إخرستوس آنستي — المسيح قام»',
      'contemplation':
          'انتصار الحياة على الموت وإعلان القيامة للمريمات والتلاميذ: «لماذا تطلبن الحي بين الأموات؟ ليس هو ههنا، لكنه قام!»',
      'refs': [
        {'section': 'البولس', 'book': 'كورنثوس الأولى', 'ch': 15, 'v': '1-23', 'ref': '١ كورنثوس (١٥: ١-٢٣)'},
        {'section': 'الكاثوليكون', 'book': 'بطرس الأولى', 'ch': 3, 'v': '15-22', 'ref': '١ بطرس (٣: ١٥-٢٢)'},
        {'section': 'الإبركسيس', 'book': 'أعمال الرسل', 'ch': 2, 'v': '22-28', 'ref': 'أعمال الرسل (٢: ٢٢-٢٨)'},
        {'section': 'المزمور', 'book': 'المزامير', 'ch': 118, 'v': '24-26', 'ref': 'مزمور (١١٨: ٢٤-٢٦)'},
        {'section': 'الإنجيل', 'book': 'إنجيل مرقس', 'ch': 16, 'v': '1-11', 'ref': 'إنجيل مرقس (١٦: ١-١١)'},
      ],
    },
    {
      'title': 'أحد توما (أحد التجديد)',
      'subtitle': 'الأحد الثاني من الخماسين • «ربي وإلهي»',
      'contemplation':
          'ظهور الرب يسوع لتوما الرسول والأبواب مغلقة وتطويب الإيمان الواثق: «طوبى للذين آمنوا ولم يروا».',
      'refs': [
        {'section': 'البولس', 'book': 'كولوسي', 'ch': 1, 'v': '12-23', 'ref': 'كولوسي (١: ١٢-٢٣)'},
        {'section': 'الكاثوليكون', 'book': 'يوحنا الأولى', 'ch': 1, 'v': '1-10', 'ref': '١ يوحنا (١: ١-١٠)'},
        {'section': 'الإبركسيس', 'book': 'أعمال الرسل', 'ch': 4, 'v': '19-31', 'ref': 'أعمال الرسل (٤: ١٩-٣١)'},
        {'section': 'المزمور', 'book': 'المزامير', 'ch': 147, 'v': '12-13', 'ref': 'مزمور (١٤٧: ١٢-١٣)'},
        {'section': 'الإنجيل', 'book': 'إنجيل يوحنا', 'ch': 20, 'v': '19-31', 'ref': 'إنجيل يوحنا (٢٠: ١٩-٣١)'},
      ],
    },
    {
      'title': 'الأحد الثالث (أحد خبز الحياة)',
      'subtitle': 'الأسبوع الثالث من الخماسين • «أنا هو خبز الحياة»',
      'contemplation':
          'المسيح القائم يشبع نفوسنا بجسده ودمه الأقدسين لنحيا به إلى الأبد في شركة الإفخارستيا.',
      'refs': [
        {'section': 'البولس', 'book': 'كورنثوس الأولى', 'ch': 15, 'v': '35-49', 'ref': '١ كورنثوس (١٥: ٣٥-٤٩)'},
        {'section': 'الكاثوليكون', 'book': 'بطرس الأولى', 'ch': 1, 'v': '3-12', 'ref': '١ بطرس (١: ٣-١٢)'},
        {'section': 'الإبركسيس', 'book': 'أعمال الرسل', 'ch': 10, 'v': '34-43', 'ref': 'أعمال الرسل (١٠: ٣٤-٤٣)'},
        {'section': 'المزمور', 'book': 'المزامير', 'ch': 65, 'v': '1-4', 'ref': 'مزمور (٦٥: ١-٤)'},
        {'section': 'الإنجيل', 'book': 'إنجيل يوحنا', 'ch': 6, 'v': '35-45', 'ref': 'إنجيل يوحنا (٦: ٣٥-٤٥)'},
      ],
    },
    {
      'title': 'الأحد الرابع (أحد الماء الحي)',
      'subtitle': 'الأسبوع الرابع من الخماسين • «إن عطش أحد فليقبل إليّ ويشرب»',
      'contemplation':
          'المسيح يروي عطش النفس بفيض الروح القدس: أنهار ماء حي تجري من قلب كل من يؤمن به.',
      'refs': [
        {'section': 'البولس', 'book': 'كولوسي', 'ch': 3, 'v': '1-17', 'ref': 'كولوسي (٣: ١-١٧)'},
        {'section': 'الكاثوليكون', 'book': 'يعقوب', 'ch': 1, 'v': '17-27', 'ref': 'يعقوب (١: ١٧-٢٧)'},
        {'section': 'الإبركسيس', 'book': 'أعمال الرسل', 'ch': 13, 'v': '26-39', 'ref': 'أعمال الرسل (١٣: ٢٦-٣٩)'},
        {'section': 'المزمور', 'book': 'المزامير', 'ch': 118, 'v': '14-16', 'ref': 'مزمور (١١٨: ١٤-١٦)'},
        {'section': 'الإنجيل', 'book': 'إنجيل يوحنا', 'ch': 4, 'v': '5-26', 'ref': 'إنجيل يوحنا (٤: ٥-٢٦)'},
      ],
    },
    {
      'title': 'الأحد الخامس (أحد النور الحقيقي)',
      'subtitle': 'الأسبوع الخامس من الخماسين • «أنا هو نور العالم»',
      'contemplation':
          'القائم من بين الأموات هو شمس البر الذي يبدد ظلمة القلوب ويمنحنا استنارة الإيمان والرجاء.',
      'refs': [
        {'section': 'البولس', 'book': 'أفسس', 'ch': 5, 'v': '8-21', 'ref': 'أفسس (٥: ٨-٢١)'},
        {'section': 'الكاثوليكون', 'book': 'يوحنا الأولى', 'ch': 2, 'v': '7-17', 'ref': '١ يوحنا (٢: ٧-١٧)'},
        {'section': 'الإبركسيس', 'book': 'أعمال الرسل', 'ch': 26, 'v': '12-23', 'ref': 'أعمال الرسل (٢٦: ١٢-٢٣)'},
        {'section': 'المزمور', 'book': 'المزامير', 'ch': 27, 'v': '1-4', 'ref': 'مزمور (٢٧: ١-٤)'},
        {'section': 'الإنجيل', 'book': 'إنجيل يوحنا', 'ch': 12, 'v': '35-50', 'ref': 'إنجيل يوحنا (١٢: ٣٥-٥٠)'},
      ],
    },
    {
      'title': 'الأحد السادس (أحد الطريق والحق والحياة)',
      'subtitle': 'الأسبوع السادس من الخماسين • «أنا هو الطريق والحق والحياة»',
      'contemplation':
          'وعد الرب المريح بتهيئة المكان السماوي لكل مؤمن يسلك في طريقه بقلب مطمئن غير مضطرب.',
      'refs': [
        {'section': 'البولس', 'book': 'العبرانيين', 'ch': 10, 'v': '19-31', 'ref': 'العبرانيين (١٠: ١٩-٣١)'},
        {'section': 'الكاثوليكون', 'book': 'بطرس الأولى', 'ch': 2, 'v': '1-10', 'ref': '١ بطرس (٢: ١-١٠)'},
        {'section': 'الإبركسيس', 'book': 'أعمال الرسل', 'ch': 16, 'v': '25-34', 'ref': 'أعمال الرسل (١٦: ٢٥-٣٤)'},
        {'section': 'المزمور', 'book': 'المزامير', 'ch': 68, 'v': '18-19', 'ref': 'مزمور (٦٨: ١٨-١٩)'},
        {'section': 'الإنجيل', 'book': 'إنجيل يوحنا', 'ch': 14, 'v': '1-14', 'ref': 'إنجيل يوحنا (١٤: ١-١٤)'},
      ],
    },
    {
      'title': 'عيد الصعود المجيد (اليوم الأربعون للقيامة)',
      'subtitle': 'عيد سيدي كبير • صعود الرب بالجسد إلى السماوات',
      'contemplation':
          'صعد رب المجد إلى أعلى السماوات وجلس عن يمين الآب وبارك تلاميذه واعداً إياهم بموعد الروح القدس.',
      'refs': [
        {'section': 'البولس', 'book': 'أفسس', 'ch': 4, 'v': '1-16', 'ref': 'أفسس (٤: ١-١٦)'},
        {'section': 'الكاثوليكون', 'book': 'بطرس الأولى', 'ch': 3, 'v': '18-22', 'ref': '١ بطرس (٣: ١٨-٢٢)'},
        {'section': 'الإبركسيس', 'book': 'أعمال الرسل', 'ch': 1, 'v': '1-14', 'ref': 'أعمال الرسل (١: ١-١٤)'},
        {'section': 'المزمور', 'book': 'المزامير', 'ch': 47, 'v': '5-8', 'ref': 'مزمور (٤٧: ٥-٨)'},
        {'section': 'الإنجيل', 'book': 'إنجيل لوقا', 'ch': 24, 'v': '44-53', 'ref': 'إنجيل لوقا (٢٤: ٤٤-٥٣)'},
      ],
    },
    {
      'title': 'الأحد السابع (أحد انتظار الروح القدس)',
      'subtitle': 'الأسبوع السابع بعد الصعود • السهر والصلاة في العلية',
      'contemplation':
          'التلاميذ مع السيدة العذراء مريم يواظبون بنفس واحدة على الصلاة والطلبة انتظاراً للقوة من الأعالي.',
      'refs': [
        {'section': 'البولس', 'book': 'أفسس', 'ch': 1, 'v': '15-23', 'ref': 'أفسس (١: ١٥-٢٣)'},
        {'section': 'الكاثوليكون', 'book': 'بطرس الأولى', 'ch': 4, 'v': '7-14', 'ref': '١ بطرس (٤: ٧-١٤)'},
        {'section': 'الإبركسيس', 'book': 'أعمال الرسل', 'ch': 1, 'v': '12-26', 'ref': 'أعمال الرسل (١: ١٢-٢٦)'},
        {'section': 'المزمور', 'book': 'المزامير', 'ch': 68, 'v': '32-35', 'ref': 'مزمور (٦٨: ٣٢-٣٥)'},
        {'section': 'الإنجيل', 'book': 'إنجيل يوحنا', 'ch': 15, 'v': '26-27', 'ref': 'إنجيل يوحنا (١٥: ٢٦-٢٧)'},
      ],
    },
    {
      'title': 'عيد العنصرة المجيد (حلول الروح القدس — اليوم ٥٠)',
      'subtitle': 'عيد سيدي كبير • ختام الخماسين المقدسة وصلاة السجدة',
      'contemplation':
          'حلول الروح القدس المعزي بألسنة منقسمة كأنها من نار على التلاميذ وميلاد الكنيسة الجامعة الكارزة في العالم كله.',
      'refs': [
        {'section': 'البولس', 'book': 'كورنثوس الأولى', 'ch': 12, 'v': '1-13', 'ref': '١ كورنثوس (١٢: ١-١٣)'},
        {'section': 'الكاثوليكون', 'book': 'يوحنا الأولى', 'ch': 4, 'v': '1-16', 'ref': '١ يوحنا (٤: ١-١٦)'},
        {'section': 'الإبركسيس', 'book': 'أعمال الرسل', 'ch': 2, 'v': '1-21', 'ref': 'أعمال الرسل (٢: ١-٢١)'},
        {'section': 'المزمور', 'book': 'المزامير', 'ch': 51, 'v': '10-12', 'ref': 'مزمور (٥١: ١٠-١٢)'},
        {'section': 'الإنجيل', 'book': 'إنجيل يوحنا', 'ch': 14, 'v': '15-27', 'ref': 'إنجيل يوحنا (١٤: ١٥-٢٧)'},
      ],
    },
  ];

  @override
  void initState() {
    super.initState();
    _activeEngine = widget.initialTabIndex.clamp(0, 3);
    final today = CopticCalendarService.todayLiturgical();
    _selectedMonth = today.month.clamp(1, 13);
    _selectedDay = today.day.clamp(1, 30);
    _selectedSundayMonthIdx = (_selectedMonth - 1).clamp(0, 12);
    _loadKatamerosComplete();
  }

  Future<void> _loadKatamerosComplete() async {
    try {
      await CopticCalendarService.ensureLectionaryLoaded();
      final raw =
          await rootBundle.loadString('assets/data/katameros_complete.json');
      final data = jsonDecode(raw) as Map<String, dynamic>;
      _sundaysMonths = data['sundays_katameros'] as List<dynamic>? ?? [];
      _greatLentWeeks = data['great_lent_katameros'] as List<dynamic>? ?? [];
      await _resolveAnnualReadings();
      await _resolvePentecostReadings();
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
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

  Future<void> _resolvePentecostReadings() async {
    final occ = _pentecostOccasions[_selectedPentecostIdx];
    final refs = occ['refs'] as List<dynamic>;
    final list = <Map<String, String>>[];
    for (final r in refs) {
      final m = r as Map<String, dynamic>;
      final txt = await CopticCalendarService.resolveBiblePassage(
        '${m['book']}',
        m['ch'] as int,
        '${m['v']}',
      );
      list.add({
        'section': '${m['section']}',
        'ref': '${m['ref']}',
        'text': txt,
      });
    }
    if (mounted) {
      setState(() => _pentecostResolvedReadings = list);
    } else {
      _pentecostResolvedReadings = list;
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
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'القطمارس والسنكسار القبطي',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.amiri(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: p.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        CopticCross(size: 22, color: p.accent),
                      ],
                    ),
                  ),

                  // 4-Engine Complete Katameros Selector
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
                        _buildEngineTab(p, 0, 'الآحاد'),
                        _buildEngineTab(p, 1, 'الصوم الكبير'),
                        _buildEngineTab(p, 2, 'الخماسين'),
                        _buildEngineTab(p, 3, 'السنوي'),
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
                                : _buildAnnualAndCategorizedSynaxariumView(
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
            style: GoogleFonts.cairo(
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
            style: GoogleFonts.cairo(color: p.inkMuted)),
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
                  style: GoogleFonts.cairo(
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
                      style: GoogleFonts.cairo(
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
                      style: GoogleFonts.cairo(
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
                style: GoogleFonts.cairo(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: p.accent,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${sundayData['father_commentary']}',
                style: GoogleFonts.cairo(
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
            style: GoogleFonts.cairo(color: p.inkMuted)),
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
                  style: GoogleFonts.cairo(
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
                  style: GoogleFonts.cairo(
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
                      style: GoogleFonts.cairo(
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
                style: GoogleFonts.cairo(
                  fontSize: 11.5,
                  color: p.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${dayData['contemplation']}',
                style: GoogleFonts.cairo(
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

  // ENGINE 3: قطمارس الخماسين المقدسة (من القيامة إلى العنصرة بنصوص الكتاب المقدس الكاملة)
  Widget _buildPentecostKatamerosView(AppPalette p, double fontScale) {
    final occ = _pentecostOccasions[_selectedPentecostIdx];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
      children: [
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _pentecostOccasions.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final item = _pentecostOccasions[idx];
              final sel = idx == _selectedPentecostIdx;
              return ChoiceChip(
                label: Text(
                  '${item['title']}'.split('(').first.trim(),
                  style: GoogleFonts.cairo(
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
                  setState(() => _selectedPentecostIdx = idx);
                  _resolvePentecostReadings();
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
                '${occ['title']}',
                style: GoogleFonts.amiri(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${occ['subtitle']}',
                style: GoogleFonts.cairo(
                  fontSize: 11.5,
                  color: p.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${occ['contemplation']}',
                style: GoogleFonts.cairo(
                  fontSize: 12.5 * fontScale,
                  height: 1.55,
                  color: p.inkMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (final r in _pentecostResolvedReadings)
          _buildReadingCard(
            p: p,
            section: r['section'] ?? '',
            reference: r['ref'] ?? '',
            text: (r['text'] ?? '').isNotEmpty
                ? r['text']!
                : 'الشاهد الكتابي: ${r['ref']}',
            fontScale: fontScale,
          ),
      ],
    );
  }

  // ENGINE 4: السنوي والسنكسار اليومي (بنصوص قراءات القداس الكاملة!)
  Widget _buildAnnualAndCategorizedSynaxariumView(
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
    final synItems = CopticCalendarService.getCategorizedSynaxariumItems(
      month: _selectedMonth,
      day: _selectedDay,
      category: _selectedSynCategory,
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
                          style: GoogleFonts.amiri(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: p.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${copticToday.seasonName} • ${copticToday.fastingNote}',
                          style: GoogleFonts.cairo(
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
                          style: GoogleFonts.cairo(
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
                          style: GoogleFonts.cairo(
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
          style: GoogleFonts.cairo(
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
              style: GoogleFonts.cairo(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: p.ink,
              ),
            ),
            TextButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  luxeRoute(SynaxariumDailyView(
                    initialMonth: _selectedMonth,
                    initialDay: _selectedDay,
                  )),
                );
              },
              icon: Icon(Icons.open_in_new_rounded, size: 15, color: p.accent),
              label: Text(
                'السنكسار الكامل',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: p.accent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: CopticCalendarService.synaxariumCategories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, cIdx) {
              final cat = CopticCalendarService.synaxariumCategories[cIdx];
              final sel = _selectedSynCategory == cat['id'];
              return ChoiceChip(
                label: Text(
                  cat['name']!,
                  style: GoogleFonts.cairo(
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
                  setState(() => _selectedSynCategory = cat['id']!);
                },
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        ...synItems.take(12).map((item) {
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: p.accentSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        item['category_name'] ?? 'السنكسار',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: p.accent,
                        ),
                      ),
                    ),
                    Text(
                      item['date'] ?? '$_selectedDay $monthName',
                      style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: p.inkMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    CopticCross(size: 16, color: p.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item['title'] ?? '',
                        style: GoogleFonts.amiri(
                          fontSize: 18.5,
                          fontWeight: FontWeight.w700,
                          color: p.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                if ((item['summary'] ?? '').isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    item['summary']!,
                    style: GoogleFonts.amiri(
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

  Widget _buildReadingCard({
    required AppPalette p,
    required String section,
    required String reference,
    required String text,
    required double fontScale,
  }) {
    return Container(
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  section,
                  style: GoogleFonts.cairo(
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
                  style: GoogleFonts.cairo(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: p.crimson,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SelectableText(
            text,
            textAlign: TextAlign.justify,
            style: GoogleFonts.amiri(
              fontSize: 19.5 * fontScale,
              height: 1.85,
              color: p.ink,
            ),
          ),
        ],
      ),
    );
  }
}
