import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/shared_reading_plan_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sacred_celebration_overlay.dart';
import '../../core/widgets/sacred_section_banner.dart';
import '../../models/bible_model.dart';
import '../../providers/bible_provider.dart';
import 'bible_reader_view.dart';

class BiblePlanSpec {
  final String id;
  final String title;
  final String subtitle;
  final int totalDays;
  final String filterMode; // 'all' | 'nt' | 'ot' | 'gospels_psalms' | 'paul' | 'wisdom'
  final String readingStyle; // 'balanced' | 'sequential'
  final bool isCustom;
  final String? startDateIso;

  const BiblePlanSpec({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.totalDays,
    required this.filterMode,
    this.readingStyle = 'sequential',
    this.isCustom = false,
    this.startDateIso,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'totalDays': totalDays,
        'filterMode': filterMode,
        'readingStyle': readingStyle,
        'isCustom': isCustom,
        'startDateIso': startDateIso,
      };

  factory BiblePlanSpec.fromJson(Map<String, dynamic> m) => BiblePlanSpec(
        id: '${m['id'] ?? ''}',
        title: '${m['title'] ?? ''}',
        subtitle: '${m['subtitle'] ?? ''}',
        totalDays: (m['totalDays'] as num?)?.toInt() ?? 90,
        filterMode: '${m['filterMode'] ?? 'all'}',
        readingStyle: '${m['readingStyle'] ?? 'sequential'}',
        isCustom: m['isCustom'] == true,
        startDateIso: m['startDateIso'] as String?,
      );
}

/// Interactive Orthodox Bible Reading Plans Studio («خطط قراءة الكتاب المقدس الذكية»):
/// - Ready-made canonical plans (Full Bible 1yr Balanced, Full Bible 2yr Gentle, NT 90d, Gospels & Psalms 40d, Pauline 30d)
/// - Full Custom Smart Plan Designer: choose scope + target duration OR daily pace (chapters / minutes)
///   with live 2-way calculation, finish-date projection, and personalized Orthodox style recommendation!
class BibleReadingPlansView extends StatefulWidget {
  const BibleReadingPlansView({super.key});

  static const List<BiblePlanSpec> plans = [
    BiblePlanSpec(
      id: 'full_bible_365_balanced',
      title: 'الكتاب المقدس كاملاً في سنة (متوازن)',
      subtitle: 'عهد قديم + عهد جديد كل يوم • ~٣-٤ إصحاحات (١٢ دقيقة/يوم)',
      totalDays: 365,
      filterMode: 'all',
      readingStyle: 'balanced',
    ),
    BiblePlanSpec(
      id: 'full_bible_730',
      title: 'الكتاب المقدس كاملاً في سنتين (على مهلك)',
      subtitle: 'خطة مريحة جداً للمشغولين • ٢ إصحاح يومياً (~٧ دقائق)',
      totalDays: 730,
      filterMode: 'all',
      readingStyle: 'balanced',
    ),
    BiblePlanSpec(
      id: 'nt_90',
      title: 'العهد الجديد في ٩٠ يوماً',
      subtitle: '٣ إصحاحات يومياً • بداية مثالية وسريعة لكل يوم',
      totalDays: 90,
      filterMode: 'nt',
      readingStyle: 'sequential',
    ),
    BiblePlanSpec(
      id: 'gospels_psalms_40',
      title: 'الأناجيل والمزامير في ٤٠ يوماً',
      subtitle: 'خطة الصوم الكبير • البشائر الأربعة وسفر المزامير',
      totalDays: 40,
      filterMode: 'gospels_psalms',
      readingStyle: 'balanced',
    ),
    BiblePlanSpec(
      id: 'paul_30',
      title: 'رسائل معلمنا بولس في ٣٠ يوماً',
      subtitle: '١٤ رسالة كاملة بمعدل ٣ إصحاحات يومياً',
      totalDays: 30,
      filterMode: 'paul',
      readingStyle: 'sequential',
    ),
    BiblePlanSpec(
      id: 'full_bible_365',
      title: 'الكتاب المقدس متسلسل في سنة',
      subtitle: 'من سفر التكوين حتى الرؤيا بالترتيب القانوني الكامل',
      totalDays: 365,
      filterMode: 'all',
      readingStyle: 'sequential',
    ),
  ];

  @override
  State<BibleReadingPlansView> createState() => _BibleReadingPlansViewState();
}

class _BibleReadingPlansViewState extends State<BibleReadingPlansView> {
  static const String _kCustomPlansKey = 'bible_custom_plans_v2';
  static const String _kSelectedPlanKey = 'bible_selected_plan_v2';

  String _selectedPlanId = 'full_bible_365_balanced';
  List<BiblePlanSpec> _customPlans = [];
  final Map<String, Set<int>> _completedDaysByPlan = {};
  String _dayFilter = 'upcoming'; // 'upcoming' | 'all' | 'done'
  bool _loading = true;

  List<BiblePlanSpec> get _allPlans => [..._customPlans, ...BibleReadingPlansView.plans];

  @override
  void initState() {
    super.initState();
    _loadProgress();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BibleProvider>().loadBible();
    });
  }

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final rawCustom = prefs.getString(_kCustomPlansKey);
    if (rawCustom != null && rawCustom.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawCustom) as List;
        _customPlans = decoded
            .whereType<Map>()
            .map((m) => BiblePlanSpec.fromJson(Map<String, dynamic>.from(m)))
            .where((p) => p.id.isNotEmpty)
            .toList();
      } catch (_) {}
    }

    final savedSelected = prefs.getString(_kSelectedPlanKey);
    if (savedSelected != null && _allPlans.any((p) => p.id == savedSelected)) {
      _selectedPlanId = savedSelected;
    }

    for (final p in _allPlans) {
      final list = prefs.getStringList('bible_plan_done_${p.id}') ?? const [];
      _completedDaysByPlan[p.id] =
          list.map((e) => int.tryParse(e) ?? -1).where((e) => e > 0).toSet();
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _saveCustomPlans() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kCustomPlansKey,
      jsonEncode(_customPlans.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _selectPlan(String id) async {
    HapticFeedback.selectionClick();
    setState(() => _selectedPlanId = id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSelectedPlanKey, id);
  }

  Future<void> _deleteCustomPlan(BiblePlanSpec plan) async {
    HapticFeedback.mediumImpact();
    setState(() {
      _customPlans.removeWhere((e) => e.id == plan.id);
      _completedDaysByPlan.remove(plan.id);
      if (_selectedPlanId == plan.id) {
        _selectedPlanId = _allPlans.first.id;
      }
    });
    await _saveCustomPlans();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('bible_plan_done_${plan.id}');
    await prefs.setString(_kSelectedPlanKey, _selectedPlanId);
  }

  Future<void> _toggleDayDone(
    String planId,
    int dayNum, {
    String? planTitle,
    int? totalDays,
    bool celebrate = false,
  }) async {
    HapticFeedback.mediumImpact();
    final set = _completedDaysByPlan.putIfAbsent(planId, () => <int>{});
    final added = !set.contains(dayNum);
    if (added) {
      set.add(dayNum);
    } else {
      set.remove(dayNum);
    }
    setState(() {});
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'bible_plan_done_$planId',
      set.map((e) => '$e').toList(),
    );

    if (added && celebrate && mounted) {
      final finished = totalDays != null && set.length >= totalDays;
      SacredCelebrationOverlay.show(
        context,
        title: finished ? 'أتممت ختمة الكتاب بنعمة ربنا! 👑' : 'بارك الرب قراءتك اليوم ☦️',
        subtitle: planTitle != null
            ? 'اليوم $dayNum • ${set.length} من ${totalDays ?? dayNum} يوماً'
            : 'أتممت ورد اليوم $dayNum',
        verse: '«سِرَاجٌ لِرِجْلِي كَلاَمُكَ وَنُورٌ لِسَبِيلِي»',
        badgeIcon: finished ? Icons.emoji_events_rounded : Icons.menu_book_rounded,
        isGrandMilestone: finished || set.length % 7 == 0,
      );
    }
  }

  static List<BibleBook> _filterBooks(String filterMode, List<BibleBook> allBooks) {
    return allBooks.where((b) {
      switch (filterMode) {
        case 'nt':
          return b.testament == 'NEW';
        case 'ot':
          return b.testament == 'OLD';
        case 'gospels_psalms':
          return b.abbrev == 'mt' ||
              b.abbrev == 'mk' ||
              b.abbrev == 'lk' ||
              b.abbrev == 'jn' ||
              b.abbrev == 'sl' ||
              b.name.contains('المزامير') ||
              b.name.contains('متى') ||
              b.name.contains('مرقس') ||
              b.name.contains('لوقا') ||
              b.name.contains('يوحنا');
        case 'paul':
          const paulNames = [
            'رومية', 'كورنثوس', 'غلاطية', 'أفسس', 'فيلبي', 'كولوسي',
            'تسالونيكي', 'تيموثاوس', 'تيطس', 'فليمون', 'العبرانيين',
          ];
          return b.testament == 'NEW' &&
              paulNames.any((kw) => b.name.contains(kw));
        case 'wisdom':
          const wisdomNames = [
            'أيوب', 'المزامير', 'الأمثال', 'الجامعة', 'نشيد', 'الحكمة', 'سيراخ',
          ];
          return wisdomNames.any((kw) => b.name.contains(kw));
        default:
          return true;
      }
    }).toList();
  }

  static int _countChaptersForScope(String filterMode, List<BibleBook> allBooks) {
    final books = _filterBooks(filterMode, allBooks);
    if (books.isEmpty) {
      return switch (filterMode) {
        'nt' => 260,
        'ot' => 1068,
        'gospels_psalms' => 240,
        'paul' => 100,
        'wisdom' => 294,
        _ => 1328,
      };
    }
    return books.fold<int>(0, (sum, b) => sum + b.chaptersCount);
  }

  /// Collects chapters for a plan. For `balanced` mode on `all` or `gospels_psalms`,
  /// returns two separate tracks (Track A: OT/Psalms, Track B: NT/Gospels) so each day
  /// mixes Old & New Testament harmoniously!
  List<({BibleBook book, int chapter})> _chaptersForDay(
    BiblePlanSpec plan,
    List<BibleBook> allBooks,
    int day1Based,
  ) {
    if (allBooks.isEmpty) return const [];
    final books = _filterBooks(plan.filterMode, allBooks);
    if (books.isEmpty) return const [];

    if (plan.readingStyle == 'balanced' &&
        (plan.filterMode == 'all' || plan.filterMode == 'gospels_psalms')) {
      final otTrack = <({BibleBook book, int chapter})>[];
      final ntTrack = <({BibleBook book, int chapter})>[];
      for (final b in books) {
        final target = b.testament == 'NEW' ? ntTrack : otTrack;
        for (int c = 1; c <= b.chaptersCount; c++) {
          target.add((book: b, chapter: c));
        }
      }
      final dayOt = _sliceForDay(otTrack, plan.totalDays, day1Based);
      final dayNt = _sliceForDay(ntTrack, plan.totalDays, day1Based);
      return [...dayOt, ...dayNt];
    }

    final flat = <({BibleBook book, int chapter})>[];
    for (final b in books) {
      for (int c = 1; c <= b.chaptersCount; c++) {
        flat.add((book: b, chapter: c));
      }
    }
    return _sliceForDay(flat, plan.totalDays, day1Based);
  }

  List<({BibleBook book, int chapter})> _sliceForDay(
    List<({BibleBook book, int chapter})> track,
    int totalDays,
    int day1Based,
  ) {
    if (track.isEmpty) return const [];
    final start = ((day1Based - 1) * track.length) ~/ totalDays;
    final end = (day1Based * track.length) ~/ totalDays;
    if (end <= start) {
      // Sparse track (e.g. 260 NT chapters across 365 days): pick deterministic day chapter
      if (start < track.length && ((day1Based * track.length) % totalDays) < track.length) {
        return [track[start.clamp(0, track.length - 1)]];
      }
      return const [];
    }
    return track.sublist(start.clamp(0, track.length), end.clamp(0, track.length));
  }

  String _summarizeChunk(List<({BibleBook book, int chapter})> chunk) {
    if (chunk.isEmpty) return 'يوم راحة وتأمل ومراجعة';
    // Group contiguous chapters by book for super clean display (e.g. «تكوين 1-3 + متى 1»)
    final parts = <String>[];
    int i = 0;
    while (i < chunk.length) {
      final book = chunk[i].book;
      final startCh = chunk[i].chapter;
      int endCh = startCh;
      while (i + 1 < chunk.length &&
          chunk[i + 1].book.abbrev == book.abbrev &&
          chunk[i + 1].chapter == endCh + 1) {
        i++;
        endCh = chunk[i].chapter;
      }
      parts.add(startCh == endCh ? '${book.name} $startCh' : '${book.name} $startCh-$endCh');
      i++;
    }
    if (parts.length <= 2) return parts.join('  +  ');
    return '${parts.first}  +  ${parts.last} (+${parts.length - 2})';
  }

  static String _formatArabicDate(DateTime dt) {
    const months = [
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  static String _scopeTitle(String mode) => switch (mode) {
        'all' => 'الكتاب المقدس كاملاً',
        'nt' => 'العهد الجديد كاملاً',
        'ot' => 'العهد القديم كاملاً',
        'gospels_psalms' => 'الأناجيل والمزامير',
        'paul' => 'رسائل بولس الرسول',
        'wisdom' => 'أسفار الحكمة والمزامير',
        _ => 'الكتاب المقدس',
      };

  static String _smartAdvice({
    required String scope,
    required int totalDays,
    required double chaptersPerDay,
    required String style,
  }) {
    final mins = (chaptersPerDay * 3.5).round().clamp(3, 90);
    if (chaptersPerDay <= 2.2) {
      return 'خطة هادئة ومريحة جداً (~$mins دقايق في اليوم) — مثالية لو يومك زحمة وعايز تلتزم من غير ضغط!';
    }
    if (chaptersPerDay <= 4.5) {
      final styleNote = (scope == 'all' && style == 'balanced')
          ? ' والنظام المتوازن هيخليك تقرأ عهد قديم + عهد جديد سوا فمتزهقش أبداً!'
          : '';
      return 'المعدل الذهبي الأفضل (~$mins دقيقة يومياً)!$styleNote';
    }
    if (chaptersPerDay <= 7.5) {
      return 'خطة قوية وممتعة لعشاق الدراسة (~$mins دقيقة/يوم) — بنرشحلك تقسمها: نصها الصبح ونصها قبل النوم!';
    }
    return 'خطة مكثّفة جداً (~$mins دقيقة/يوم) — ممتازة لفترات الخلوة أو الإجازة، ولو حبيت تخففها زود عدد الأيام شوية.';
  }

  /// Opens the interactive «صمّم خطتك الذكية» Bottom Sheet Wizard!
  void _openSmartPlanDesigner(List<BibleBook> allBooks) {
    HapticFeedback.mediumImpact();
    final p = context.palette;

    String scope = 'all';
    String planningMode = 'by_duration'; // 'by_duration' | 'by_daily_pace'
    int targetDays = 365;
    double chaptersPerDay = 4.0;
    String style = 'balanced';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final totalChapters = _countChaptersForScope(scope, allBooks);

          int computedDays;
          double computedChPerDay;
          if (planningMode == 'by_duration') {
            computedDays = targetDays.clamp(14, 730);
            computedChPerDay = totalChapters / computedDays;
          } else {
            computedChPerDay = chaptersPerDay.clamp(1.0, 15.0);
            computedDays = (totalChapters / computedChPerDay).ceil().clamp(7, 1095);
          }

          final estMinutes = (computedChPerDay * 3.5).round().clamp(3, 90);
          final finishDate = DateTime.now().add(Duration(days: computedDays));
          final canBalance = scope == 'all' || scope == 'gospels_psalms';
          final effectiveStyle = canBalance ? style : 'sequential';

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.88,
            minChildSize: 0.55,
            maxChildSize: 0.94,
            builder: (_, scrollCtrl) => SingleChildScrollView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: p.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: p.goldSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: p.goldBorder),
                        ),
                        child: Icon(Icons.auto_awesome_rounded, color: p.gold, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'صمّم خطتك الذكية لقراءة الكتاب المقدس',
                              style: GoogleFonts.amiri(
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                                color: p.ink,
                              ),
                            ),
                            Text(
                              'اختار المدة أو وقتك اليومي وهنحسبلك الورد ونرشحلك الأفضل',
                              style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // STEP 1: Scope
                  Text(
                    '١. عايز تقرأ إيه؟',
                    style: GoogleFonts.cairo(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final item in const [
                        ('all', 'الكتاب كله (٧٣ سفراً)'),
                        ('nt', 'العهد الجديد'),
                        ('ot', 'العهد القديم'),
                        ('gospels_psalms', 'الأناجيل والمزامير'),
                        ('paul', 'رسائل بولس'),
                        ('wisdom', 'أسفار الحكمة'),
                      ])
                        ChoiceChip(
                          showCheckmark: false,
                          selected: scope == item.$1,
                          selectedColor: p.accent,
                          backgroundColor: p.surfaceSubtle,
                          side: BorderSide(color: scope == item.$1 ? p.accent : p.border),
                          label: Text(
                            item.$2,
                            style: GoogleFonts.cairo(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: scope == item.$1 ? p.onAccent : p.ink,
                            ),
                          ),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            setSheet(() {
                              scope = item.$1;
                              // Smart default duration per scope
                              if (planningMode == 'by_duration') {
                                targetDays = switch (scope) {
                                  'all' => 365,
                                  'ot' => 270,
                                  'nt' => 90,
                                  'gospels_psalms' => 40,
                                  'paul' => 30,
                                  'wisdom' => 90,
                                  _ => 180,
                                };
                              }
                            });
                          },
                        ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // STEP 2: 2-Way Planning Mode Toggle
                  Text(
                    '٢. تحب تحسب خطتك إزاي؟',
                    style: GoogleFonts.cairo(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _modeTab(
                          p,
                          icon: Icons.calendar_month_rounded,
                          label: 'عايز أختمه في قد إيه؟',
                          active: planningMode == 'by_duration',
                          onTap: () => setSheet(() => planningMode = 'by_duration'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _modeTab(
                          p,
                          icon: Icons.timer_outlined,
                          label: 'عايز أقرأ قد إيه في اليوم؟',
                          active: planningMode == 'by_daily_pace',
                          onTap: () => setSheet(() => planningMode = 'by_daily_pace'),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  if (planningMode == 'by_duration') ...[
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        for (final preset in const [
                          (30, 'شهر'),
                          (90, '٣ شهور'),
                          (180, '٦ شهور'),
                          (365, 'سنة كاملة'),
                          (540, 'سنة ونص'),
                          (730, 'سنتين'),
                        ])
                          ChoiceChip(
                            showCheckmark: false,
                            selected: targetDays == preset.$1,
                            selectedColor: p.gold,
                            backgroundColor: p.surfaceSubtle,
                            side: BorderSide(
                              color: targetDays == preset.$1 ? p.gold : p.border,
                            ),
                            label: Text(
                              preset.$2,
                              style: GoogleFonts.cairo(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: targetDays == preset.$1 ? Colors.black : p.ink,
                              ),
                            ),
                            onSelected: (_) => setSheet(() => targetDays = preset.$1),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text('المدة المخصصة:',
                            style: GoogleFonts.cairo(fontSize: 12, color: p.inkSecondary)),
                        Expanded(
                          child: Slider(
                            value: targetDays.toDouble().clamp(14, 730),
                            min: 14,
                            max: 730,
                            divisions: 71,
                            activeColor: p.accent,
                            onChanged: (v) => setSheet(() => targetDays = v.round()),
                          ),
                        ),
                        Text(
                          '$targetDays يوم',
                          style: GoogleFonts.cairo(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: p.accent,
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        for (final preset in const [
                          (1.0, '٥ دقايق (١ إصحاح)'),
                          (2.0, '٨ دقايق (٢ إصحاح)'),
                          (3.0, '١٢ دقيقة (٣ إصحاحات)'),
                          (5.0, '١٨ دقيقة (٥ إصحاحات)'),
                          (8.0, '٣٠ دقيقة (٨ إصحاحات)'),
                        ])
                          ChoiceChip(
                            showCheckmark: false,
                            selected: (chaptersPerDay - preset.$1).abs() < 0.1,
                            selectedColor: p.gold,
                            backgroundColor: p.surfaceSubtle,
                            side: BorderSide(
                              color: (chaptersPerDay - preset.$1).abs() < 0.1
                                  ? p.gold
                                  : p.border,
                            ),
                            label: Text(
                              preset.$2,
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: (chaptersPerDay - preset.$1).abs() < 0.1
                                    ? Colors.black
                                    : p.ink,
                              ),
                            ),
                            onSelected: (_) => setSheet(() => chaptersPerDay = preset.$1),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text('إصحاحات يومياً:',
                            style: GoogleFonts.cairo(fontSize: 12, color: p.inkSecondary)),
                        Expanded(
                          child: Slider(
                            value: chaptersPerDay.clamp(1, 15),
                            min: 1,
                            max: 15,
                            divisions: 14,
                            activeColor: p.accent,
                            onChanged: (v) => setSheet(() => chaptersPerDay = v.roundToDouble()),
                          ),
                        ),
                        Text(
                          '${chaptersPerDay.round()} إصحاح/يوم',
                          style: GoogleFonts.cairo(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: p.accent,
                          ),
                        ),
                      ],
                    ),
                  ],

                  if (canBalance) ...[
                    const SizedBox(height: 12),
                    Text(
                      '٣. طريقة الترتيب اليومي:',
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _modeTab(
                            p,
                            icon: Icons.balance_rounded,
                            label: 'متوازن (قديم + جديد يومياً) ⭐',
                            active: style == 'balanced',
                            onTap: () => setSheet(() => style = 'balanced'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _modeTab(
                            p,
                            icon: Icons.format_list_numbered_rtl_rounded,
                            label: 'متسلسل من التكوين للرؤيا',
                            active: style == 'sequential',
                            onTap: () => setSheet(() => style = 'sequential'),
                          ),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 16),

                  // LIVE SMART RECOMMENDATION CARD
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: p.goldSoft,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: p.goldBorder, width: 1.2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            CopticCross(size: 16, color: p.gold),
                            const SizedBox(width: 8),
                            Text(
                              'ترشيح أرثوذكسيا ليك',
                              style: GoogleFonts.cairo(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: p.ink,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _metricTile(
                              p,
                              value: computedChPerDay.toStringAsFixed(1),
                              label: 'إصحاح / يوم',
                            ),
                            const SizedBox(width: 8),
                            _metricTile(
                              p,
                              value: '~$estMinutes د',
                              label: 'وقتك اليومي',
                            ),
                            const SizedBox(width: 8),
                            _metricTile(
                              p,
                              value: '$computedDays',
                              label: 'إجمالي الأيام',
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(Icons.flag_rounded, size: 15, color: p.accent),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'هتختم ${_scopeTitle(scope)} بإذن ربنا يوم: ${_formatArabicDate(finishDate)}',
                                style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: p.accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _smartAdvice(
                            scope: scope,
                            totalDays: computedDays,
                            chaptersPerDay: computedChPerDay,
                            style: effectiveStyle,
                          ),
                          style: GoogleFonts.cairo(
                            fontSize: 11.5,
                            color: p.inkSecondary,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  ElevatedButton.icon(
                    onPressed: () async {
                      final newId = 'custom_${DateTime.now().millisecondsSinceEpoch}';
                      final styleLabel =
                          effectiveStyle == 'balanced' ? 'متوازن' : 'متسلسل';
                      final newPlan = BiblePlanSpec(
                        id: newId,
                        title: '${_scopeTitle(scope)} في $computedDays يوم ($styleLabel)',
                        subtitle:
                            'خطتك المخصصة • ~${computedChPerDay.toStringAsFixed(1)} إصحاح/يوم (~$estMinutes د) • الختم ${_formatArabicDate(finishDate)}',
                        totalDays: computedDays,
                        filterMode: scope,
                        readingStyle: effectiveStyle,
                        isCustom: true,
                        startDateIso: DateTime.now().toIso8601String(),
                      );
                      setState(() {
                        _customPlans.insert(0, newPlan);
                        _completedDaysByPlan[newId] = <int>{};
                        _selectedPlanId = newId;
                      });
                      await _saveCustomPlans();
                      await _selectPlan(newId);
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            behavior: SnackBarBehavior.floating,
                            content: Text(
                              'تم إنشاء خطتك الذكية بنجاح! ربنا يبارك قراءتك اليومية ☦️',
                              style: GoogleFonts.cairo(fontSize: 12),
                            ),
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: p.accent,
                      foregroundColor: p.onAccent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.check_circle_outline_rounded, size: 20),
                    label: Text(
                      'اعتماد وبدء خطتي دلوقتي',
                      style: GoogleFonts.cairo(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _modeTab(
    AppPalette p, {
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: active ? p.goldSoft : p.surfaceSubtle,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? p.gold : p.border,
            width: active ? 1.3 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: active ? p.gold : p.inkMuted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.cairo(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: active ? p.ink : p.inkSecondary,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricTile(AppPalette p, {required String value, required String label}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: GoogleFonts.cairo(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: p.accent,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.cairo(fontSize: 10, color: p.inkMuted),
            ),
          ],
        ),
      ),
    );
  }

  void _openSharedGroupsSheet(BiblePlanSpec activePlan, int currentDaysDone) {
    HapticFeedback.selectionClick();
    final p = context.palette;
    final svc = SharedReadingPlanService();
    final groupNameCtrl = TextEditingController(text: 'مجموعة ${activePlan.title.split('(').first.trim()}');
    final joinCodeCtrl = TextEditingController();
    SharedPlanGroup? loadedGroup;
    List<String> savedCodes = [];
    bool busy = false;
    String? statusMsg;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          if (savedCodes.isEmpty && loadedGroup == null && !busy && statusMsg == null) {
            svc.getJoinedGroupCodes().then((codes) async {
              if (!ctx.mounted) return;
              if (codes.isNotEmpty) {
                final g = await svc.fetchGroup(codes.first);
                if (ctx.mounted) {
                  setSheet(() {
                    savedCodes = codes;
                    loadedGroup = g;
                  });
                }
              }
            });
          }

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.82,
            minChildSize: 0.5,
            maxChildSize: 0.94,
            builder: (_, scrollCtrl) => ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Icon(Icons.groups_rounded, color: p.gold, size: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'اقرأ مع صحابك أو أسرة الخدمة',
                            style: GoogleFonts.amiri(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                            ),
                          ),
                          Text(
                            'اعمل كود لمجموعتك أو انضم بكود صحابك وشجّعوا بعض يومياً',
                            style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Create Group Box
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.goldSoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.goldBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'إنشاء مجموعة جديدة على الخطة الحالية:',
                        style: GoogleFonts.cairo(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: groupNameCtrl,
                        style: GoogleFonts.cairo(fontSize: 12.5, color: p.ink),
                        decoration: InputDecoration(
                          hintText: 'اسم المجموعة (مثلاً: شباب كنيسة العذراء)',
                          filled: true,
                          fillColor: p.surface,
                          isDense: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: p.border),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        onPressed: busy
                            ? null
                            : () async {
                                setSheet(() {
                                  busy = true;
                                  statusMsg = null;
                                });
                                final code = await svc.createGroup(
                                  groupName: groupNameCtrl.text,
                                  planTitle: activePlan.title,
                                  filterMode: activePlan.filterMode,
                                  readingStyle: activePlan.readingStyle,
                                  totalDays: activePlan.totalDays,
                                  initialDaysDone: currentDaysDone,
                                );
                                if (code != null) {
                                  await Clipboard.setData(ClipboardData(text: code));
                                  final g = await svc.fetchGroup(code);
                                  if (ctx.mounted) {
                                    setSheet(() {
                                      busy = false;
                                      loadedGroup = g;
                                      statusMsg = 'تم إنشاء المجموعة! الكود ($code) اتنسخ — ابعته لصحابك ☦️';
                                    });
                                  }
                                } else if (ctx.mounted) {
                                  setSheet(() {
                                    busy = false;
                                    statusMsg = 'تأكد إنك مسجّل دخول ومتصل بالإنترنت عشان تنشئ مجموعة.';
                                  });
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: p.accent,
                          foregroundColor: p.onAccent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                        label: Text(
                          'أنشئ كود المجموعة وانسخه',
                          style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Join Existing Group Box
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: joinCodeCtrl,
                        textCapitalization: TextCapitalization.characters,
                        style: GoogleFonts.cairo(fontSize: 12.5, color: p.ink),
                        decoration: InputDecoration(
                          hintText: 'اكتب كود مجموعة صحابك (ORTH-...)',
                          filled: true,
                          fillColor: p.surfaceSubtle,
                          isDense: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: p.border),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: busy
                          ? null
                          : () async {
                              setSheet(() {
                                busy = true;
                                statusMsg = null;
                              });
                              final g = await svc.joinGroup(
                                joinCodeCtrl.text,
                                initialDaysDone: currentDaysDone,
                              );
                              if (ctx.mounted) {
                                setSheet(() {
                                  busy = false;
                                  if (g != null) {
                                    loadedGroup = g;
                                    statusMsg = 'انضميت لمجموعة «${g.groupName}» بنجاح! 🎉';
                                  } else {
                                    statusMsg = 'الكود غير صحيح أو تأكد من الاتصال بالإنترنت.';
                                  }
                                });
                              }
                            },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: p.accent,
                        side: BorderSide(color: p.goldBorder),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text('انضمام',
                          style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),

                if (statusMsg != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    statusMsg!,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: p.gold,
                    ),
                  ),
                ],

                if (loadedGroup != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.surfaceSubtle,
                      borderRadius: BorderRadius.circular(16),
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
                                    loadedGroup!.groupName,
                                    style: GoogleFonts.cairo(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: p.ink,
                                    ),
                                  ),
                                  Text(
                                    'كود المشاركة: ${loadedGroup!.code} • ${loadedGroup!.members.length} أعضاء',
                                    style: GoogleFonts.cairo(fontSize: 11, color: p.gold),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'نسخ الكود',
                              icon: Icon(Icons.copy_rounded, size: 18, color: p.accent),
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: loadedGroup!.code));
                                setSheet(() => statusMsg = 'تم نسخ كود المجموعة ${loadedGroup!.code} ✅');
                              },
                            ),
                          ],
                        ),
                        const Divider(height: 18),
                        for (final m in loadedGroup!.members)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 15,
                                  backgroundColor: p.goldSoft,
                                  child: Text(
                                    m.name.isNotEmpty ? m.name[0] : '✝',
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: p.gold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        m.name,
                                        style: GoogleFonts.cairo(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.bold,
                                          color: p.ink,
                                        ),
                                      ),
                                      Text(
                                        'أتم ${m.daysDone} من ${loadedGroup!.totalDays} يوم • ${m.cheers} تشجيع',
                                        style: GoogleFonts.cairo(fontSize: 10.5, color: p.inkMuted),
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    HapticFeedback.lightImpact();
                                    await svc.sendCheer(loadedGroup!.code, m.uid);
                                    final refreshed = await svc.fetchGroup(loadedGroup!.code);
                                    if (ctx.mounted && refreshed != null) {
                                      setSheet(() {
                                        loadedGroup = refreshed;
                                        statusMsg = 'بعتّ تشجيع «ربنا يقوّيك! ☦️» لـ ${m.name}';
                                      });
                                    }
                                  },
                                  child: Text(
                                    'شجّعه ☦️',
                                    style: GoogleFonts.cairo(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: p.accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bible = context.watch<BibleProvider>();
    final plans = _allPlans;
    final plan = plans.firstWhere(
      (e) => e.id == _selectedPlanId,
      orElse: () => plans.first,
    );
    final doneSet = _completedDaysByPlan[plan.id] ?? <int>{};
    final ratio = (doneSet.length / math.max(1, plan.totalDays)).clamp(0.0, 1.0);

    int nextDay = 1;
    for (int d = 1; d <= plan.totalDays; d++) {
      if (!doneSet.contains(d)) {
        nextDay = d;
        break;
      }
    }

    final remainingDays = math.max(0, plan.totalDays - doneSet.length);
    final projectedFinish = DateTime.now().add(Duration(days: remainingDays));
    final todayChunk = _chaptersForDay(plan, bible.allBooks, nextDay);

    // Build filtered day indices (fast even for 730-day plans!)
    final visibleDays = <int>[];
    if (_dayFilter == 'done') {
      final sorted = doneSet.toList()..sort();
      visibleDays.addAll(sorted);
    } else if (_dayFilter == 'upcoming') {
      final start = math.max(1, nextDay - 2);
      final end = math.min(plan.totalDays, nextDay + 29);
      for (int d = start; d <= end; d++) {
        visibleDays.add(d);
      }
    } else {
      for (int d = 1; d <= plan.totalDays; d++) {
        visibleDays.add(d);
      }
    }

    return Scaffold(
      backgroundColor: p.canvas,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (p.isDark)
            Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -0.65),
                  radius: 1.15,
                  colors: [
                    Color(0xFF1F315D),
                    Color(0xFF111C38),
                    Color(0xFF0A1020),
                  ],
                ),
              ),
            ),
          SafeArea(
            child: _loading || bible.isLoading
                ? Center(child: CircularProgressIndicator(color: p.accent))
                : CustomScrollView(
                    slivers: [
                      SliverAppBar(
                        backgroundColor: Colors.transparent,
                        foregroundColor: p.ink,
                        pinned: true,
                        elevation: 0,
                        scrolledUnderElevation: 0,
                        title: Text(
                          'خطط قراءة الكتاب المقدس',
                          style: GoogleFonts.amiri(
                            fontSize: 23,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                          ),
                        ),
                      ),

                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SacredSectionBanner(
                                imageAsset: 'assets/images/banner_bible_explorer.jpg',
                                title: 'خطط القراءة الذكية',
                                subtitle: 'صمّم وردك اليومي على مقاس وقتك أو اقرأ مع أصحابك',
                                badge: '٧٣ سفراً',
                                height: 98,
                                margin: EdgeInsets.only(bottom: 12),
                              ),
                              // 1. Dual Royal Action Spotlight Row (Smart Designer + Read With Friends)
                              Row(
                                children: [
                                  Expanded(
                                    child: PressScale(
                                      onTap: () => _openSmartPlanDesigner(bible.allBooks),
                                      child: Container(
                                        padding: const EdgeInsets.all(13),
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topRight,
                                            end: Alignment.bottomLeft,
                                            colors: p.isDark
                                                ? [
                                                    const Color(0xFF283A6A),
                                                    const Color(0xFF172445),
                                                  ]
                                                : [
                                                    const Color(0xFFFFFCF3),
                                                    const Color(0xFFF6ECD7),
                                                  ],
                                          ),
                                          borderRadius: BorderRadius.circular(18),
                                          border: Border.all(
                                            color: const Color(0xFFEAC774).withValues(alpha: 0.72),
                                            width: 1.2,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: 34,
                                              height: 34,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFEAC774).withValues(alpha: 0.18),
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                              child: const Icon(
                                                Icons.auto_awesome_rounded,
                                                color: Color(0xFFEAC774),
                                                size: 19,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              'صمّم خطتك الذكية',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.cairo(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.bold,
                                                color: p.ink,
                                              ),
                                            ),
                                            Text(
                                              'حسب المدة أو الدقائق يومياً',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.cairo(
                                                fontSize: 10,
                                                color: p.inkSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: PressScale(
                                      onTap: () => _openSharedGroupsSheet(plan, doneSet.length),
                                      child: Container(
                                        padding: const EdgeInsets.all(13),
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topRight,
                                            end: Alignment.bottomLeft,
                                            colors: p.isDark
                                                ? [
                                                    const Color(0xFF1C2D56),
                                                    const Color(0xFF111C38),
                                                  ]
                                                : [
                                                    Colors.white,
                                                    const Color(0xFFEEF3FA),
                                                  ],
                                          ),
                                          borderRadius: BorderRadius.circular(18),
                                          border: Border.all(
                                            color: const Color(0xFF5B9BF0).withValues(alpha: 0.52),
                                            width: 1.15,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: 34,
                                              height: 34,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF5B9BF0).withValues(alpha: 0.18),
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                              child: const Icon(
                                                Icons.groups_rounded,
                                                color: Color(0xFF5B9BF0),
                                                size: 19,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              'اقرأ مع صحابك',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.cairo(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.bold,
                                                color: p.ink,
                                              ),
                                            ),
                                            Text(
                                              'مجموعات تشجيع أونلاين',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.cairo(
                                                fontSize: 10,
                                                color: p.inkSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 14),

                              // 2. Illuminated Horizontal Plan Showcase Deck (Replaces raw ChoiceChips!)
                              Row(
                                children: [
                                  CopticCross(size: 12, color: p.gold),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'اختر خطتك الجاهزة أو المخصصة:',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.cairo(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.bold,
                                        color: p.ink,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 9),
                              SizedBox(
                                height: 96,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: plans.length,
                                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                                  itemBuilder: (_, idx) {
                                    final pl = plans[idx];
                                    final sel = pl.id == plan.id;
                                    final plDone =
                                        (_completedDaysByPlan[pl.id] ?? const <int>{}).length;
                                    final plPct = (plDone / math.max(1, pl.totalDays) * 100).round();
                                    return PressScale(
                                      onTap: () => _selectPlan(pl.id),
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 220),
                                        width: 186,
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          gradient: sel
                                              ? LinearGradient(
                                                  begin: Alignment.topRight,
                                                  end: Alignment.bottomLeft,
                                                  colors: p.isDark
                                                      ? [
                                                          const Color(0xFF263B70),
                                                          const Color(0xFF162447),
                                                        ]
                                                      : [
                                                          const Color(0xFFFFFBF0),
                                                          const Color(0xFFF3E7CB),
                                                        ],
                                                )
                                              : null,
                                          color: sel ? null : p.surface,
                                          borderRadius: BorderRadius.circular(18),
                                          border: Border.all(
                                            color: sel ? const Color(0xFFEAC774) : p.border,
                                            width: sel ? 1.5 : 1.0,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets.symmetric(
                                                      horizontal: 7, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: sel
                                                        ? const Color(0xFFEAC774).withValues(alpha: 0.22)
                                                        : p.surfaceSubtle,
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                  child: Text(
                                                    pl.isCustom
                                                        ? '⭐ ${pl.totalDays} يوم'
                                                        : '${pl.totalDays} يوماً',
                                                    style: GoogleFonts.cairo(
                                                      fontSize: 9.8,
                                                      fontWeight: FontWeight.bold,
                                                      color: sel ? p.gold : p.inkMuted,
                                                    ),
                                                  ),
                                                ),
                                                const Spacer(),
                                                if (sel)
                                                  const Icon(
                                                    Icons.check_circle_rounded,
                                                    size: 16,
                                                    color: Color(0xFFEAC774),
                                                  )
                                                else
                                                  Text(
                                                    '$plPct%',
                                                    style: GoogleFonts.cairo(
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.bold,
                                                      color: p.inkMuted,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                            const Spacer(),
                                            Text(
                                              pl.title,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.cairo(
                                                fontSize: 11.8,
                                                fontWeight: FontWeight.bold,
                                                height: 1.28,
                                                color: p.ink,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),

                              const SizedBox(height: 14),

                              // 3. Active Plan Illuminated Hero Dashboard (Circular Golden Ring + Today's Ward)
                              Container(
                                padding: const EdgeInsets.all(17),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topRight,
                                    end: Alignment.bottomLeft,
                                    colors: p.isDark
                                        ? [
                                            const Color(0xFF1E2F5A),
                                            const Color(0xFF121C36),
                                          ]
                                        : [
                                            Colors.white,
                                            const Color(0xFFF8F2E6),
                                          ],
                                  ),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(color: p.goldBorder, width: 1.3),
                                  boxShadow: [
                                    BoxShadow(
                                      color: p.gold.withValues(alpha: p.isDark ? 0.14 : 0.08),
                                      blurRadius: 18,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        SizedBox(
                                          width: 72,
                                          height: 72,
                                          child: Stack(
                                            alignment: Alignment.center,
                                            children: [
                                              CustomPaint(
                                                size: const Size(72, 72),
                                                painter: _PlanArcRingPainter(
                                                  progress: ratio,
                                                  gold: const Color(0xFFEAC774),
                                                  track: p.border,
                                                ),
                                              ),
                                              Text(
                                                '${(ratio * 100).round()}%',
                                                style: GoogleFonts.cairo(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w800,
                                                  color: p.gold,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 13),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                plan.title,
                                                style: GoogleFonts.amiri(
                                                  fontSize: 20,
                                                  fontWeight: FontWeight.bold,
                                                  color: p.ink,
                                                  height: 1.2,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                'أتممت ${doneSet.length} من ${plan.totalDays} يوماً',
                                                style: GoogleFonts.cairo(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.bold,
                                                  color: p.gold,
                                                ),
                                              ),
                                              Text(
                                                'الختم المتوقع: ${_formatArabicDate(projectedFinish)}',
                                                style: GoogleFonts.cairo(
                                                  fontSize: 10.8,
                                                  color: p.inkSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (plan.isCustom)
                                          IconButton(
                                            tooltip: 'حذف هذه الخطة المخصصة',
                                            icon: Icon(Icons.delete_outline_rounded,
                                                size: 20, color: p.crimson),
                                            onPressed: () => _deleteCustomPlan(plan),
                                          ),
                                      ],
                                    ),

                                    const SizedBox(height: 14),

                                    // Today's Ward Spotlight Box
                                    Container(
                                      padding: const EdgeInsets.all(13),
                                      decoration: BoxDecoration(
                                        color: p.isDark
                                            ? const Color(0xFF0C1429).withValues(alpha: 0.72)
                                            : p.goldSoft,
                                        borderRadius: BorderRadius.circular(15),
                                        border: Border.all(
                                          color: p.goldBorder.withValues(alpha: 0.65),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          Row(
                                            children: [
                                              CopticCross(size: 13, color: p.gold),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  'ورد اليوم $nextDay (${todayChunk.length} إصحاح • ~${(todayChunk.length * 3.5).round()} د)',
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: GoogleFonts.cairo(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.bold,
                                                    color: p.gold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            _summarizeChunk(todayChunk),
                                            style: GoogleFonts.amiri(
                                              fontSize: 19,
                                              fontWeight: FontWeight.bold,
                                              color: p.ink,
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          Row(
                                            children: [
                                              if (todayChunk.isNotEmpty)
                                                Expanded(
                                                  flex: 3,
                                                  child: ElevatedButton.icon(
                                                    onPressed: () {
                                                      bible.setCurrentBookAndChapter(
                                                        todayChunk.first.book,
                                                        todayChunk.first.chapter,
                                                      );
                                                      Navigator.push(
                                                        context,
                                                        luxeRoute(const BibleReaderView()),
                                                      );
                                                    },
                                                    style: ElevatedButton.styleFrom(
                                                      backgroundColor: const Color(0xFFEAC774),
                                                      foregroundColor: const Color(0xFF0A1020),
                                                      padding:
                                                          const EdgeInsets.symmetric(vertical: 11),
                                                      shape: RoundedRectangleBorder(
                                                        borderRadius: BorderRadius.circular(12),
                                                      ),
                                                    ),
                                                    icon: const Icon(Icons.menu_book_rounded,
                                                        size: 17),
                                                    label: Text(
                                                      'اقرأ الآن',
                                                      style: GoogleFonts.cairo(
                                                        fontSize: 12.5,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              if (todayChunk.isNotEmpty)
                                                const SizedBox(width: 8),
                                              Expanded(
                                                flex: 2,
                                                child: OutlinedButton.icon(
                                                  onPressed: () => _toggleDayDone(
                                                    plan.id,
                                                    nextDay,
                                                    planTitle: plan.title,
                                                    totalDays: plan.totalDays,
                                                    celebrate: true,
                                                  ),
                                                  style: OutlinedButton.styleFrom(
                                                    foregroundColor: p.gold,
                                                    side: BorderSide(color: p.goldBorder),
                                                    padding:
                                                        const EdgeInsets.symmetric(vertical: 11),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius: BorderRadius.circular(12),
                                                    ),
                                                  ),
                                                  icon: const Icon(Icons.check_rounded, size: 17),
                                                  label: Text(
                                                    'أتممته',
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

                              const SizedBox(height: 14),

                              // 4. Sleek Segmented Day Filter Bar
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: p.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: p.border),
                                ),
                                child: Row(
                                  children: [
                                    for (final f in const [
                                      ('upcoming', 'الأيام القادمة'),
                                      ('all', 'كل الأيام'),
                                      ('done', 'المكتملة'),
                                    ])
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () {
                                            HapticFeedback.selectionClick();
                                            setState(() => _dayFilter = f.$1);
                                          },
                                          child: AnimatedContainer(
                                            duration: const Duration(milliseconds: 200),
                                            padding: const EdgeInsets.symmetric(vertical: 7),
                                            decoration: BoxDecoration(
                                              color: _dayFilter == f.$1
                                                  ? p.goldSoft
                                                  : Colors.transparent,
                                              borderRadius: BorderRadius.circular(10),
                                              border: _dayFilter == f.$1
                                                  ? Border.all(color: p.goldBorder)
                                                  : null,
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              f.$2,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.cairo(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.bold,
                                                color: _dayFilter == f.$1
                                                    ? p.gold
                                                    : p.inkMuted,
                                              ),
                                            ),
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

                      if (visibleDays.isEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Center(
                              child: Text(
                                'مفيش أيام مكتملة لسه — ابدأ أول ورد النهاردة! ☦️',
                                style: GoogleFonts.cairo(fontSize: 13, color: p.inkMuted),
                              ),
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 36),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final dayNum = visibleDays[index];
                                final chunk = _chaptersForDay(plan, bible.allBooks, dayNum);
                                final isDone = doneSet.contains(dayNum);
                                final isTodayTarget = dayNum == nextDay;
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 9),
                                  decoration: BoxDecoration(
                                    gradient: isTodayTarget
                                        ? LinearGradient(
                                            colors: p.isDark
                                                ? [
                                                    const Color(0xFF213462),
                                                    const Color(0xFF141F3D),
                                                  ]
                                                : [
                                                    const Color(0xFFFFFBF0),
                                                    const Color(0xFFF6EDD6),
                                                  ],
                                          )
                                        : null,
                                    color: isTodayTarget ? null : p.surface,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isDone
                                          ? p.sage
                                          : (isTodayTarget ? p.gold : p.border),
                                      width: isTodayTarget ? 1.3 : 1.0,
                                    ),
                                  ),
                                  child: Material(
                                    type: MaterialType.transparency,
                                    borderRadius: BorderRadius.circular(16),
                                    child: ListTile(
                                      contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 13, vertical: 3),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      onTap: () {
                                        if (chunk.isNotEmpty) {
                                          bible.setCurrentBookAndChapter(
                                            chunk.first.book,
                                            chunk.first.chapter,
                                          );
                                          Navigator.push(
                                            context,
                                            luxeRoute(const BibleReaderView()),
                                          );
                                        }
                                      },
                                      leading: GestureDetector(
                                        onTap: () => _toggleDayDone(
                                          plan.id,
                                          dayNum,
                                          planTitle: plan.title,
                                          totalDays: plan.totalDays,
                                          celebrate: true,
                                        ),
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 220),
                                          width: 38,
                                          height: 38,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: isDone
                                                ? LinearGradient(
                                                    colors: [p.sage, const Color(0xFF3E8E63)],
                                                  )
                                                : null,
                                            color: isDone
                                                ? null
                                                : (isTodayTarget
                                                    ? const Color(0xFFEAC774)
                                                        .withValues(alpha: 0.20)
                                                    : p.surfaceSubtle),
                                            border: Border.all(
                                              color: isDone
                                                  ? p.sage
                                                  : (isTodayTarget ? p.gold : p.border),
                                              width: 1.4,
                                            ),
                                          ),
                                          child: isDone
                                              ? const Icon(Icons.check_rounded,
                                                  size: 19, color: Colors.white)
                                              : Text(
                                                  '$dayNum',
                                                  style: GoogleFonts.cairo(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.bold,
                                                    color: isTodayTarget ? p.gold : p.ink,
                                                  ),
                                                ),
                                        ),
                                      ),
                                      title: Text(
                                        'اليوم $dayNum • ${_summarizeChunk(chunk)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.cairo(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: p.ink,
                                          decoration: isDone
                                              ? TextDecoration.lineThrough
                                              : TextDecoration.none,
                                        ),
                                      ),
                                      subtitle: Text(
                                        chunk.isEmpty
                                            ? 'يوم مراجعة وتأمل • اضغط على الدائرة لإتمام اليوم'
                                            : '${chunk.length} إصحاح (~${(chunk.length * 3.5).round()} د) • اضغط للقراءة أو على الدائرة للتأكيد',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.cairo(
                                          fontSize: 10.5,
                                          color: p.inkMuted,
                                        ),
                                      ),
                                      trailing: Icon(
                                        Icons.chevron_left_rounded,
                                        size: 18,
                                        color: isTodayTarget ? p.gold : p.inkMuted,
                                      ),
                                    ),
                                  ),
                                );
                              },
                              childCount: visibleDays.length,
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
}

class _PlanArcRingPainter extends CustomPainter {
  final double progress;
  final Color gold;
  final Color track;

  const _PlanArcRingPainter({
    required this.progress,
    required this.gold,
    required this.track,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 5;

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5
      ..color = track.withValues(alpha: 0.45);
    canvas.drawCircle(center, r, trackPaint);

    if (progress > 0) {
      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: 3 * math.pi / 2,
          colors: [const Color(0xFF5B9BF0), gold, const Color(0xFFFFF4D6)],
        ).createShader(Rect.fromCircle(center: center, radius: r));
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        -math.pi / 2,
        2 * math.pi * progress.clamp(0.0, 1.0),
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PlanArcRingPainter old) => old.progress != progress;
}
