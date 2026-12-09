import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../home/widgets/share_verse_dialog.dart';

class SeasonalChallenge {
  final String id;
  final String title;
  final String subtitle;
  final int totalDays;
  final IconData icon;
  final Color tint;
  final List<String> dailyHabits;
  final String rewardVerse;
  final String rewardRef;

  const SeasonalChallenge({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.totalDays,
    required this.icon,
    required this.tint,
    required this.dailyHabits,
    required this.rewardVerse,
    required this.rewardRef,
  });
}

/// «تحديات المواسم الكنسية» (Hallow-style Coptic Seasonal Spiritual Challenges)
class SeasonalChallengesView extends StatefulWidget {
  const SeasonalChallengesView({super.key});

  static const List<SeasonalChallenge> challenges = [
    SeasonalChallenge(
      id: 'virgin_mary_fast_15',
      title: 'تحدي صوم العذراء (١٥ يوماً)',
      subtitle: '١٥ يوم من التسبيح والنقاوة والمحبة بشفاعة أم النور',
      totalDays: 15,
      icon: Icons.auto_awesome_rounded,
      tint: Color(0xFF3A7BB8),
      dailyHabits: [
        'صلاة باكر + مديح أو ذكصولوجية للعذراء',
        'قراءة إصحاح من الإنجيل المقدس',
        'عمل محبة أو كلمة طيبة لحد في يومك',
      ],
      rewardVerse: 'تُعَظِّمُ نَفْسِي الرَّبَّ، وَتَبْتَهِجُ رُوحِي بِاللهِ مُخَلِّصِي.',
      rewardRef: 'لوقا ١: ٤٦-٤٧',
    ),
    SeasonalChallenge(
      id: 'great_lent_40',
      title: 'تحدي الصوم الكبير (٤٠ يوماً)',
      subtitle: 'رحلة توبة وصوم ومطانيات وعمق مع المسيح نحو القيامة',
      totalDays: 40,
      icon: Icons.church_rounded,
      tint: Color(0xFF8B5CF6),
      dailyHabits: [
        'صلاتان من الأجبية + ١٠ مطانيات بانسحاق',
        'قراءة ورد الكتاب المقدس أو قطمارس الصوم',
        'صدقة سرية أو مسامحة شخص في قلبك',
      ],
      rewardVerse: 'أَمَّا أَنَا فَمِثْلُ زَيْتُونَةٍ خَضْرَاءَ فِي بَيْتِ اللهِ. تَوَكَّلْتُ عَلَى رَحْمَةِ اللهِ.',
      rewardRef: 'مزمور ٥٢: ٨',
    ),
    SeasonalChallenge(
      id: 'kiahk_29',
      title: 'تحدي شهر كيهك المريمي (٢٩ يوماً)',
      subtitle: 'الشهر المريمي — تسبحة وهوسات واستعداد لعيد الميلاد المجيد',
      totalDays: 29,
      icon: Icons.nights_stay_rounded,
      tint: Color(0xFFC89B3C),
      dailyHabits: [
        'سماع أو قراءة جزء من تسبحة كيهك (ثيؤطوكية اليوم)',
        'قراءة إصحاح من إنجيل لوقا أو متى',
        'إفراح قلب محتاج أو زيارة قريب قبل العيد',
      ],
      rewardVerse: 'الْمَجْدُ للهِ فِي الأَعَالِي، وَعَلَى الأَرْضِ السَّلاَمُ، وَبِالنَّاسِ الْمَسَرَّةُ.',
      rewardRef: 'لوقا ٢: ١٤',
    ),
    SeasonalChallenge(
      id: 'nativity_fast_43',
      title: 'تحدي صوم الميلاد المجيد (٤٣ يوماً)',
      subtitle: '٤٣ يوماً من الاستعداد لاستقبال الطفل يسوع في مزود قلبك',
      totalDays: 43,
      icon: Icons.star_rounded,
      tint: Color(0xFF3E8E63),
      dailyHabits: [
        'خلوتي اليومية (٥ دقايق هدوء وصلاة يسوع)',
        'قراءة إصحاح يومي من العهد الجديد',
        'تقديم شكر لربنا على ٣ نعم قبل النوم',
      ],
      rewardVerse: 'هُوَذَا الْعَذْرَاءُ تَحْبَلُ وَتَلِدُ ابْناً، وَيَدْعُونَ اسْمَهُ عِمَّانُوئِيلَ.',
      rewardRef: 'متى ١: ٢٣',
    ),
  ];

  @override
  State<SeasonalChallengesView> createState() => _SeasonalChallengesViewState();
}

class _SeasonalChallengesViewState extends State<SeasonalChallengesView> {
  String _selectedId = SeasonalChallengesView.challenges.first.id;
  final Map<String, Set<int>> _completedDays = {};
  final Set<int> _todayHabitsChecked = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    for (final c in SeasonalChallengesView.challenges) {
      final list = prefs.getStringList('seasonal_challenge_${c.id}') ?? const [];
      _completedDays[c.id] =
          list.map((e) => int.tryParse(e) ?? -1).where((e) => e > 0).toSet();
    }
    if (mounted) setState(() {});
  }

  Future<void> _toggleDay(SeasonalChallenge c, int day) async {
    HapticFeedback.mediumImpact();
    final set = _completedDays.putIfAbsent(c.id, () => <int>{});
    if (set.contains(day)) {
      set.remove(day);
    } else {
      set.add(day);
    }
    setState(() {});
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'seasonal_challenge_${c.id}',
      set.map((e) => '$e').toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ch = SeasonalChallengesView.challenges.firstWhere((e) => e.id == _selectedId);
    final done = _completedDays[ch.id] ?? <int>{};
    final ratio = (done.length / ch.totalDays).clamp(0.0, 1.0);
    int nextDay = 1;
    for (int d = 1; d <= ch.totalDays; d++) {
      if (!done.contains(d)) {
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
          'تحديات المواسم الكنسية',
          style: GoogleFonts.amiri(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: p.ink,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          // Challenge Selector Pills
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: SeasonalChallengesView.challenges.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final item = SeasonalChallengesView.challenges[idx];
                final sel = item.id == _selectedId;
                return ChoiceChip(
                  showCheckmark: false,
                  selected: sel,
                  selectedColor: item.tint,
                  backgroundColor: p.surface,
                  side: BorderSide(color: sel ? item.tint : p.border),
                  label: Text(
                    item.title.split('(').first.trim(),
                    style: GoogleFonts.cairo(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: sel ? Colors.white : p.ink,
                    ),
                  ),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _selectedId = item.id;
                      _todayHabitsChecked.clear();
                    });
                  },
                );
              },
            ),
          ),

          const SizedBox(height: 14),

          // Hero Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: ch.tint.withValues(alpha: 0.45)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: ch.tint.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(ch.icon, color: ch.tint, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ch.title,
                            style: GoogleFonts.amiri(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                            ),
                          ),
                          Text(
                            ch.subtitle,
                            style: GoogleFonts.cairo(fontSize: 11, color: p.inkSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'أنجزت ${done.length} من ${ch.totalDays} يوماً',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: ch.tint,
                      ),
                    ),
                    Text(
                      '${(ratio * 100).round()}%',
                      style: GoogleFonts.cairo(
                        fontSize: 12.5,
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
                    minHeight: 8,
                    backgroundColor: p.surfaceSubtle,
                    valueColor: AlwaysStoppedAnimation<Color>(ch.tint),
                  ),
                ),
                const SizedBox(height: 14),

                // Today's 3-Habit Checklist
                Text(
                  'مهام اليوم $nextDay في التحدي:',
                  style: GoogleFonts.cairo(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                  ),
                ),
                const SizedBox(height: 6),
                for (int i = 0; i < ch.dailyHabits.length; i++)
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeColor: ch.tint,
                    value: _todayHabitsChecked.contains(i),
                    title: Text(
                      ch.dailyHabits[i],
                      style: GoogleFonts.cairo(fontSize: 12, color: p.ink),
                    ),
                    onChanged: (v) {
                      HapticFeedback.selectionClick();
                      setState(() {
                        if (v == true) {
                          _todayHabitsChecked.add(i);
                        } else {
                          _todayHabitsChecked.remove(i);
                        }
                      });
                    },
                  ),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  onPressed: () {
                    if (!done.contains(nextDay)) {
                      _toggleDay(ch, nextDay);
                      _todayHabitsChecked.clear();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ch.tint,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 19),
                  label: Text(
                    'أتممت اليوم $nextDay بنعمة ربنا ☦️',
                    style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ),
                if (done.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => ShareVerseDialog.show(
                      context,
                      verseText:
                          'أتممت ${done.length} من ${ch.totalDays} يوماً في ${ch.title} ☦️\n\n«${ch.rewardVerse}»',
                      reference: ch.rewardRef,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.gold,
                      side: BorderSide(color: p.goldBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.share_rounded, size: 16),
                    label: Text(
                      'شارك إنجازك في التحدي كـ Story ✨',
                      style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Visual Days Grid
          Row(
            children: [
              CopticCross(size: 13, color: p.gold),
              const SizedBox(width: 7),
              Text(
                'خريطة أيام التحدي (اضغط على أي يوم للتأكيد):',
                style: GoogleFonts.cairo(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: p.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: ch.totalDays,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 6,
              crossAxisSpacing: 7,
              mainAxisSpacing: 7,
            ),
            itemBuilder: (_, idx) {
              final day = idx + 1;
              final isDone = done.contains(day);
              final isNext = day == nextDay;
              return InkWell(
                borderRadius: BorderRadius.circular(11),
                onTap: () => _toggleDay(ch, day),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isDone
                        ? ch.tint
                        : (isNext ? p.goldSoft : p.surface),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: isDone
                          ? ch.tint
                          : (isNext ? p.gold : p.border),
                    ),
                  ),
                  child: isDone
                      ? const Icon(Icons.check_rounded, size: 17, color: Colors.white)
                      : Text(
                          '$day',
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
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
