import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sacred_celebration_overlay.dart';
import '../home/widgets/share_verse_dialog.dart';
import 'nativity_kiahk_hub_view.dart';

class SeasonalChallenge {
  final String id;
  final String title;
  final String shortTitle;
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
    required this.shortTitle,
    required this.subtitle,
    required this.totalDays,
    required this.icon,
    required this.tint,
    required this.dailyHabits,
    required this.rewardVerse,
    required this.rewardRef,
  });
}

/// «تحديات المواسم الكنسية» — رحلة الصوم والتسبحة الملكية
/// - Swipeable Illuminated Season Passport Carousel (zero cluttering top ChoiceChip strip!)
/// - Animated Circular Golden Sanctuary Ring + Spiritual Milestone Rank
/// - Tactile Daily Habit Tiles + Constellation Day Medallions Map + Sacred Celebration Overlay
class SeasonalChallengesView extends StatefulWidget {
  const SeasonalChallengesView({super.key});

  static const List<SeasonalChallenge> challenges = [
    SeasonalChallenge(
      id: 'virgin_mary_fast_15',
      title: 'تحدي صوم العذراء (١٥ يوماً)',
      shortTitle: 'صوم العذراء',
      subtitle: '١٥ يوم من التسبيح والنقاوة والمحبة بشفاعة أم النور',
      totalDays: 15,
      icon: Icons.auto_awesome_rounded,
      tint: Color(0xFF5B9BF0),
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
      shortTitle: 'الصوم الكبير',
      subtitle: 'رحلة توبة وصوم ومطانيات وعمق مع المسيح نحو القيامة',
      totalDays: 40,
      icon: Icons.church_rounded,
      tint: Color(0xFF9B7CE3),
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
      shortTitle: 'شهر كيهك',
      subtitle: 'الشهر المريمي — تسبحة وهوسات واستعداد لعيد الميلاد المجيد',
      totalDays: 29,
      icon: Icons.nights_stay_rounded,
      tint: Color(0xFFEAC774),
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
      shortTitle: 'صوم الميلاد',
      subtitle: '٤٣ يوماً من الاستعداد لاستقبال الطفل يسوع في مزود قلبك',
      totalDays: 43,
      icon: Icons.star_rounded,
      tint: Color(0xFF5EC295),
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
  late final PageController _passportCtrl;
  int _selectedIdx = 0;
  final Map<String, Set<int>> _completedDays = {};
  final Set<int> _todayHabitsChecked = {};

  @override
  void initState() {
    super.initState();
    _passportCtrl = PageController(viewportFraction: 0.92);
    _load();
  }

  @override
  void dispose() {
    _passportCtrl.dispose();
    super.dispose();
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

  Future<void> _toggleDay(SeasonalChallenge c, int day, {bool celebrate = false}) async {
    HapticFeedback.mediumImpact();
    final set = _completedDays.putIfAbsent(c.id, () => <int>{});
    final added = !set.contains(day);
    if (added) {
      set.add(day);
    } else {
      set.remove(day);
    }
    setState(() {});
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'seasonal_challenge_${c.id}',
      set.map((e) => '$e').toList(),
    );

    if (added && celebrate && mounted) {
      final completedAll = set.length >= c.totalDays;
      SacredCelebrationOverlay.show(
        context,
        title: completedAll
            ? 'نلت إكليل ${c.shortTitle}! 👑'
            : 'أتممت اليوم $day بنعمة ربنا ☦️',
        subtitle: '${c.shortTitle} • ${set.length} من ${c.totalDays} يوماً',
        verse: '«${c.rewardVerse}»',
        badgeIcon: completedAll ? Icons.emoji_events_rounded : c.icon,
        isGrandMilestone: completedAll || day % 7 == 0,
      );
    }
  }

  String _rankTitle(double ratio) {
    if (ratio >= 1.0) return 'إكليل الغلبة 👑';
    if (ratio >= 0.65) return 'ثابت في النعمة ✨';
    if (ratio >= 0.30) return 'مجاهد أمين 🔥';
    if (ratio > 0.0) return 'بداية مباركة 🌿';
    return 'ابدأ رحلتك اليوم ☦️';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ch = SeasonalChallengesView.challenges[_selectedIdx];
    final done = _completedDays[ch.id] ?? <int>{};
    int nextDay = 1;
    for (int d = 1; d <= ch.totalDays; d++) {
      if (!done.contains(d)) {
        nextDay = d;
        break;
      }
    }
    final allDone = done.length >= ch.totalDays;
    final allHabitsChecked = _todayHabitsChecked.length == ch.dailyHabits.length;

    return Scaffold(
      backgroundColor: p.canvas,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (p.isDark)
            Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.6),
                  radius: 1.15,
                  colors: [
                    Color.lerp(const Color(0xFF1F315D), ch.tint, 0.16)!,
                    const Color(0xFF111C38),
                    const Color(0xFF0A1020),
                  ],
                ),
              ),
            ),
          SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  backgroundColor: Colors.transparent,
                  foregroundColor: p.ink,
                  pinned: true,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  title: Text(
                    'تحديات المواسم الكنسية',
                    style: GoogleFonts.amiri(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                ),

                // 1. Swipeable Illuminated Season Passport Carousel (Zero hanging top ChoiceChips!)
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 196,
                        child: PageView.builder(
                          controller: _passportCtrl,
                          itemCount: SeasonalChallengesView.challenges.length,
                          onPageChanged: (i) {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _selectedIdx = i;
                              _todayHabitsChecked.clear();
                            });
                          },
                          itemBuilder: (_, idx) {
                            final item = SeasonalChallengesView.challenges[idx];
                            final itemDone = _completedDays[item.id] ?? <int>{};
                            final itemRatio =
                                (itemDone.length / item.totalDays).clamp(0.0, 1.0);
                            return _buildSeasonPassportCard(
                              p,
                              item,
                              itemDone.length,
                              itemRatio,
                              idx == _selectedIdx,
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          SeasonalChallengesView.challenges.length,
                          (i) {
                            final active = i == _selectedIdx;
                            final c = SeasonalChallengesView.challenges[i];
                            return GestureDetector(
                              onTap: () {
                                _passportCtrl.animateToPage(
                                  i,
                                  duration: const Duration(milliseconds: 360),
                                  curve: Curves.easeOutCubic,
                                );
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 240),
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                width: active ? 24 : 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: active ? c.tint : p.border,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: PressScale(
                          scale: 0.98,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            Navigator.push(
                              context,
                              luxeRoute(const NativityKiahkHubView()),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topRight,
                                end: Alignment.bottomLeft,
                                colors: [Color(0xFF142447), Color(0xFF0A1328)],
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFEAC774).withValues(alpha: 0.65),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 20,
                                  color: Color(0xFFEAC774),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'ركن صوم الميلاد وخيمة كيهك (٤٣ نجمة)',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.amiri(
                                          fontSize: 17.5,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                      Text(
                                        '٤٣ نجمة وتأمل • سهرة ٧ و ٤ ومدايح كيهك • صانع كروت المعايدة',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.cairo(
                                          fontSize: 10.5,
                                          color: const Color(0xFFF3D591),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_left_rounded,
                                  color: Color(0xFFEAC774),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 2. Today's Interactive Habits Mission Card
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: p.isDark
                              ? [
                                  const Color(0xFF192647),
                                  const Color(0xFF101930),
                                ]
                              : [Colors.white, const Color(0xFFF9F4EA)],
                        ),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: ch.tint.withValues(alpha: 0.45),
                          width: 1.2,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: ch.tint.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  allDone ? 'مكتمل بالكامل 👑' : 'مهام اليوم $nextDay',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: ch.tint,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '${_todayHabitsChecked.length} / ${ch.dailyHabits.length} مهام',
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: p.inkMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          for (int i = 0; i < ch.dailyHabits.length; i++)
                            _buildHabitTile(
                              p,
                              text: ch.dailyHabits[i],
                              checked: _todayHabitsChecked.contains(i),
                              tint: ch.tint,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  if (_todayHabitsChecked.contains(i)) {
                                    _todayHabitsChecked.remove(i);
                                  } else {
                                    _todayHabitsChecked.add(i);
                                  }
                                });
                              },
                            ),

                          const SizedBox(height: 10),

                          ElevatedButton.icon(
                            onPressed: allDone
                                ? null
                                : () {
                                    _toggleDay(ch, nextDay, celebrate: true);
                                    _todayHabitsChecked.clear();
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  allHabitsChecked ? const Color(0xFFEAC774) : ch.tint,
                              foregroundColor: allHabitsChecked
                                  ? const Color(0xFF0A1020)
                                  : Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: Icon(
                              allDone
                                  ? Icons.emoji_events_rounded
                                  : Icons.check_circle_rounded,
                              size: 20,
                            ),
                            label: Text(
                              allDone
                                  ? 'أتممت التحدي كاملاً بنعمة ربنا! 👑'
                                  : 'أتممت اليوم $nextDay بنعمة ربنا ☦️',
                              style: GoogleFonts.cairo(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),

                          if (done.isNotEmpty) ...[
                            const SizedBox(height: 9),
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
                                padding: const EdgeInsets.symmetric(vertical: 11),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                              icon: const Icon(Icons.share_rounded, size: 16),
                              label: Text(
                                'شارك إنجازك في التحدي كـ Story ✨',
                                style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

                // 3. Illuminated Constellation Day Medallions Map
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
                    child: Row(
                      children: [
                        CopticCross(size: 13, color: p.gold),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'خريطة أيام الرحلة (${done.length} / ${ch.totalDays}):',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 36),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 6,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (_, idx) {
                        final day = idx + 1;
                        final isDone = done.contains(day);
                        final isNext = !allDone && day == nextDay;
                        final isMilestone =
                            day == ch.totalDays || day % 7 == 0;
                        return PressScale(
                          onTap: () => _toggleDay(ch, day, celebrate: true),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: isDone
                                  ? LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        const Color(0xFFF3D591),
                                        ch.tint,
                                      ],
                                    )
                                  : null,
                              color: isDone
                                  ? null
                                  : (isNext ? p.goldSoft : p.surface),
                              border: Border.all(
                                color: isDone
                                    ? const Color(0xFFEAC774)
                                    : (isNext
                                        ? p.gold
                                        : (isMilestone
                                            ? p.goldBorder
                                            : p.border)),
                                width: isNext || isDone ? 1.6 : 1.0,
                              ),
                              boxShadow: isDone
                                  ? [
                                      BoxShadow(
                                        color: ch.tint.withValues(alpha: 0.35),
                                        blurRadius: 8,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: isDone
                                ? Icon(
                                    day == ch.totalDays
                                        ? Icons.emoji_events_rounded
                                        : Icons.check_rounded,
                                    size: 17,
                                    color: const Color(0xFF0A1020),
                                  )
                                : Text(
                                    '$day',
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: isNext ? p.gold : p.ink,
                                    ),
                                  ),
                          ),
                        );
                      },
                      childCount: ch.totalDays,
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

  String _seasonBannerAsset(String id) {
    switch (id) {
      case 'virgin_mary_fast_15':
      case 'kiahk_29':
        return 'assets/images/banner_kiahk_marian.jpg';
      case 'great_lent_40':
        return 'assets/images/banner_spiritual_retreat.jpg';
      default:
        return 'assets/images/banner_nativity_fast.jpg';
    }
  }

  Widget _buildSeasonPassportCard(
    AppPalette p,
    SeasonalChallenge item,
    int doneCount,
    double ratio,
    bool active,
  ) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      margin: EdgeInsets.symmetric(horizontal: 5, vertical: active ? 2 : 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: active ? const Color(0xFFEAC774) : item.tint.withValues(alpha: 0.35),
          width: active ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: item.tint.withValues(alpha: active ? 0.24 : 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              _seasonBannerAsset(item.id),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: p.isDark
                      ? [
                          Color.lerp(const Color(0xFF19284C), item.tint, 0.22)!
                              .withValues(alpha: 0.78),
                          const Color(0xFF0A1226).withValues(alpha: 0.92),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.80),
                          Color.lerp(Colors.white, item.tint, 0.14)!
                              .withValues(alpha: 0.92),
                        ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: item.tint.withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _rankTitle(ratio),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: p.isDark ? const Color(0xFFF6DC97) : item.tint,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.amiri(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: p.inkSecondary,
                    height: 1.38,
                  ),
                ),
                const Spacer(),
                Text(
                  'أنجزت $doneCount من ${item.totalDays} يوماً',
                  style: GoogleFonts.cairo(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: p.gold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Circular Golden Sanctuary Ring
          SizedBox(
            width: 82,
            height: 82,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(82, 82),
                  painter: _SeasonRingPainter(
                    progress: ratio,
                    activeColor: const Color(0xFFEAC774),
                    accentColor: item.tint,
                    trackColor: p.border,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(item.icon, size: 20, color: item.tint),
                    const SizedBox(height: 2),
                    Text(
                      '${(ratio * 100).round()}%',
                      style: GoogleFonts.cairo(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: p.ink,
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
          ],
        ),
      ),
    );
  }

  Widget _buildHabitTile(
    AppPalette p, {
    required String text,
    required bool checked,
    required Color tint,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          color: checked
              ? tint.withValues(alpha: p.isDark ? 0.20 : 0.11)
              : p.surfaceSubtle.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: checked ? tint : p.border,
            width: checked ? 1.3 : 1.0,
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: checked ? tint : Colors.transparent,
                border: Border.all(
                  color: checked ? tint : p.inkMuted,
                  width: 1.6,
                ),
              ),
              child: checked
                  ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                text,
                style: GoogleFonts.cairo(
                  fontSize: 12.2,
                  fontWeight: checked ? FontWeight.bold : FontWeight.w600,
                  color: checked ? p.ink : p.inkSecondary,
                  decoration:
                      checked ? TextDecoration.lineThrough : TextDecoration.none,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SeasonRingPainter extends CustomPainter {
  final double progress;
  final Color activeColor;
  final Color accentColor;
  final Color trackColor;

  const _SeasonRingPainter({
    required this.progress,
    required this.activeColor,
    required this.accentColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 5;

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = trackColor.withValues(alpha: 0.45);
    canvas.drawCircle(center, r, track);

    if (progress > 0) {
      final arc = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: 3 * math.pi / 2,
          colors: [accentColor, activeColor, accentColor],
        ).createShader(Rect.fromCircle(center: center, radius: r));
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        -math.pi / 2,
        2 * math.pi * progress.clamp(0.0, 1.0),
        false,
        arc,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SeasonRingPainter old) =>
      old.progress != progress || old.accentColor != accentColor;
}
