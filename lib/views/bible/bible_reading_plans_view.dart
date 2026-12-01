import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../models/bible_model.dart';
import '../../providers/bible_provider.dart';
import 'bible_reader_view.dart';

class BiblePlanSpec {
  final String id;
  final String title;
  final String subtitle;
  final int totalDays;
  final String filterMode; // 'all' | 'nt' | 'gospels_psalms'

  const BiblePlanSpec({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.totalDays,
    required this.filterMode,
  });
}

/// Structured Orthodox Bible Reading Plans («خطط قراءة الكتاب المقدس»):
/// 1. Full 73-Book Bible in 1 Year (365 Days)
/// 2. New Testament in 90 Days
/// 3. Four Gospels & Psalms in 40 Days (Great Lent Companion)
class BibleReadingPlansView extends StatefulWidget {
  const BibleReadingPlansView({super.key});

  static const List<BiblePlanSpec> plans = [
    BiblePlanSpec(
      id: 'nt_90',
      title: 'العهد الجديد في ٩٠ يوماً',
      subtitle: '٣ إصحاحات يومياً • بداية مثالية وسريعة لكل يوم',
      totalDays: 90,
      filterMode: 'nt',
    ),
    BiblePlanSpec(
      id: 'gospels_psalms_40',
      title: 'الأناجيل والمزامير في ٤٠ يوماً',
      subtitle: 'خطة الصوم الكبير • البشائر الأربعة وسفر المزامير',
      totalDays: 40,
      filterMode: 'gospels_psalms',
    ),
    BiblePlanSpec(
      id: 'full_bible_365',
      title: 'الكتاب المقدس كاملاً في سنة (٣٦٥ يوماً)',
      subtitle: '٧٣ سفراً كاملاً بمعدل ٣ إلى ٤ إصحاحات يومياً',
      totalDays: 365,
      filterMode: 'all',
    ),
  ];

  @override
  State<BibleReadingPlansView> createState() => _BibleReadingPlansViewState();
}

class _BibleReadingPlansViewState extends State<BibleReadingPlansView> {
  String _selectedPlanId = 'nt_90';
  final Map<String, Set<int>> _completedDaysByPlan = {};
  bool _loading = true;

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
    for (final p in BibleReadingPlansView.plans) {
      final list = prefs.getStringList('bible_plan_done_${p.id}') ?? const [];
      _completedDaysByPlan[p.id] =
          list.map((e) => int.tryParse(e) ?? -1).where((e) => e > 0).toSet();
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _toggleDayDone(String planId, int dayNum) async {
    HapticFeedback.mediumImpact();
    final set = _completedDaysByPlan.putIfAbsent(planId, () => <int>{});
    if (set.contains(dayNum)) {
      set.remove(dayNum);
    } else {
      set.add(dayNum);
    }
    setState(() {});
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'bible_plan_done_$planId',
      set.map((e) => '$e').toList(),
    );
  }

  List<({BibleBook book, int chapter})> _collectPlanChapters(
    BiblePlanSpec plan,
    List<BibleBook> allBooks,
  ) {
    final selectedBooks = allBooks.where((b) {
      if (plan.filterMode == 'nt') return b.testament == 'NEW';
      if (plan.filterMode == 'gospels_psalms') {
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
      }
      return true;
    }).toList();

    final list = <({BibleBook book, int chapter})>[];
    for (final b in selectedBooks) {
      for (int c = 1; c <= b.chaptersCount; c++) {
        list.add((book: b, chapter: c));
      }
    }
    return list;
  }

  List<({BibleBook book, int chapter})> _chaptersForDay(
    List<({BibleBook book, int chapter})> all,
    int totalDays,
    int day1Based,
  ) {
    if (all.isEmpty) return const [];
    final start = ((day1Based - 1) * all.length) ~/ totalDays;
    final end = (day1Based * all.length) ~/ totalDays;
    final safeEnd = end <= start ? (start + 1).clamp(0, all.length) : end;
    return all.sublist(start.clamp(0, all.length), safeEnd.clamp(0, all.length));
  }

  String _summarizeChunk(List<({BibleBook book, int chapter})> chunk) {
    if (chunk.isEmpty) return '';
    final first = chunk.first;
    final last = chunk.last;
    if (first.book.abbrev == last.book.abbrev) {
      if (first.chapter == last.chapter) {
        return '${first.book.name} ${first.chapter}';
      }
      return '${first.book.name} (${first.chapter} - ${last.chapter})';
    }
    return '${first.book.name} ${first.chapter} ← ${last.book.name} ${last.chapter}';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bible = context.watch<BibleProvider>();
    final plan = BibleReadingPlansView.plans
        .firstWhere((e) => e.id == _selectedPlanId);
    final doneSet = _completedDaysByPlan[plan.id] ?? <int>{};
    final allPlanChapters = _collectPlanChapters(plan, bible.allBooks);
    final ratio = (doneSet.length / plan.totalDays).clamp(0.0, 1.0);

    // Find next uncompleted day
    int nextDay = 1;
    for (int d = 1; d <= plan.totalDays; d++) {
      if (!doneSet.contains(d)) {
        nextDay = d;
        break;
      }
    }

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        title: Text(
          'خطط قراءة الكتاب المقدس',
          style: GoogleFonts.amiri(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: p.ink,
          ),
        ),
      ),
      body: _loading || bible.isLoading
          ? Center(child: CircularProgressIndicator(color: p.accent))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
              children: [
                // Plan Selector Pills
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: BibleReadingPlansView.plans.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final pl = BibleReadingPlansView.plans[idx];
                      final sel = pl.id == _selectedPlanId;
                      return ChoiceChip(
                        showCheckmark: false,
                        selected: sel,
                        selectedColor: p.accent,
                        backgroundColor: p.surface,
                        side: BorderSide(color: sel ? p.accent : p.border),
                        label: Text(
                          pl.title.split('(').first.trim(),
                          style: GoogleFonts.cairo(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: sel ? p.onAccent : p.ink,
                          ),
                        ),
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedPlanId = pl.id);
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),

                // Plan Progress Hero Card
                Container(
                  padding: const EdgeInsets.all(18),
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
                          CopticCross(size: 20, color: p.gold),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  plan.title,
                                  style: GoogleFonts.amiri(
                                    fontSize: 21,
                                    fontWeight: FontWeight.bold,
                                    color: p.ink,
                                  ),
                                ),
                                Text(
                                  plan.subtitle,
                                  style: GoogleFonts.cairo(
                                    fontSize: 11.5,
                                    color: p.inkSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'أتممت ${doneSet.length} من ${plan.totalDays} يوماً',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: p.gold,
                            ),
                          ),
                          Text(
                            '${(ratio * 100).toStringAsFixed(0)}%',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 7,
                          backgroundColor: p.surfaceSubtle,
                          valueColor: AlwaysStoppedAnimation<Color>(p.accent),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (allPlanChapters.isNotEmpty)
                        ElevatedButton.icon(
                          onPressed: () {
                            final chunk = _chaptersForDay(
                              allPlanChapters,
                              plan.totalDays,
                              nextDay,
                            );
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
                          icon: const Icon(Icons.play_arrow_rounded, size: 19),
                          label: Text(
                            'ابدأ ورد اليوم $nextDay (${_summarizeChunk(_chaptersForDay(allPlanChapters, plan.totalDays, nextDay))})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Daily Schedule List (shows next 30 days around nextDay, or all for 40/90)
                ...List.generate(
                  plan.totalDays,
                  (i) {
                    final dayNum = i + 1;
                    final chunk = _chaptersForDay(
                      allPlanChapters,
                      plan.totalDays,
                      dayNum,
                    );
                    final isDone = doneSet.contains(dayNum);
                    final isTodayTarget = dayNum == nextDay;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: isTodayTarget ? p.goldSoft : p.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDone
                              ? p.sage
                              : (isTodayTarget ? p.gold : p.border),
                        ),
                      ),
                      child: Material(
                        type: MaterialType.transparency,
                        borderRadius: BorderRadius.circular(14),
                        child: ListTile(
                          dense: true,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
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
                            onTap: () => _toggleDayDone(plan.id, dayNum),
                            child: Container(
                              width: 32,
                              height: 32,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isDone ? p.sage : p.surfaceSubtle,
                                border: Border.all(
                                  color: isDone ? p.sage : p.border,
                                ),
                              ),
                              child: isDone
                                  ? const Icon(Icons.check_rounded,
                                      size: 18, color: Colors.white)
                                  : Text(
                                      '$dayNum',
                                      style: GoogleFonts.cairo(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: p.ink,
                                      ),
                                    ),
                            ),
                          ),
                          title: Text(
                            'اليوم $dayNum • ${_summarizeChunk(chunk)}',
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
                            '${chunk.length} إصحاح • اضغط للقراءة أو على الدائرة لإتمام اليوم',
                            style: GoogleFonts.cairo(
                              fontSize: 10.5,
                              color: p.inkMuted,
                            ),
                          ),
                          trailing: Icon(
                            Icons.chevron_left_rounded,
                            size: 18,
                            color: p.inkMuted,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
    );
  }
}
