import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/sacred_celebration_overlay.dart';
import '../home/widgets/share_verse_dialog.dart';

/// «خلوتي اليومية في ٥ دقايق» — مخدع الخلوة الملكي (Illuminated Guided Orthodox Quiet Time)
/// 4 immersive steps over a breathing Midnight Royal Sapphire & Champagne Gold sanctuary:
/// 1) Today's Verse + Story Share
/// 2) Desert Father Patristic Reflection
/// 3) Live Animated Breathing Sanctuary Halo + 1/2/3-Min Quiet Jesus Prayer Timer
/// 4) Heartfelt Gratitude with Quick Inspiration Chips + Sacred Celebration Streak
class DailyQuietTimeView extends StatefulWidget {
  const DailyQuietTimeView({super.key});

  @override
  State<DailyQuietTimeView> createState() => _DailyQuietTimeViewState();
}

class _DailyQuietTimeViewState extends State<DailyQuietTimeView>
    with TickerProviderStateMixin {
  static const String _kStreakKey = 'orthodoxia_quiet_time_streak_v1';
  static const String _kLastDayKey = 'orthodoxia_quiet_time_last_day_v1';
  static const String _kLastGratitudeKey = 'orthodoxia_quiet_time_gratitude_v1';

  static const List<({String quote, String father, String action})> _dailyFathers = [
    (
      quote: 'احفظ سلام قلبك، فإن ألف نفس حولك تخلص بسلامك الداخلي.',
      father: 'القديس سيرافيم ساروفسكي',
      action: 'التدريب اليوم: اردد «يا رب اديني سلامك» قبل أي موقف يوترني.',
    ),
    (
      quote: 'إذا بدأت يومك بالصلاة، فقد أعطيت لله دفة السفينة ليقودك في بحر هذا اليوم.',
      father: 'القديس البابا كيرلس السادس',
      action: 'التدريب اليوم: ارفع قلبك لربنا قبل كل خطوة وقرار في شغلك أو دراستك.',
    ),
    (
      quote: 'الصلاة هي تنفّس النفس؛ بلا صلاة تختنق الروح، وبالصلاة تستعيد حياتها.',
      father: 'القديس يوحنا ذهبي الفم',
      action: 'التدريب اليوم: خد ٣٠ ثانية صلاة سهمية وسط زحمة نص النهار.',
    ),
    (
      quote: 'لا تطلب من الله أن يزيل كل الصعاب، بل اطلب قلباً قوياً يثق أن الله معه فيها.',
      father: 'القديس الأنبا أنطونيوس الكبير',
      action: 'التدريب اليوم: افتكر مرة سابقة ربنا أنقذك فيها واشكره عليها.',
    ),
    (
      quote: 'قليل من الصلاة بقلب حاضر خير من ساعات طويلة بفكر شارد.',
      father: 'القديس الأنبا مقار الكبير',
      action: 'التدريب اليوم: صلِّ مزمور واحد بس ببطء وتركيز كامل من قلبك.',
    ),
    (
      quote: 'عندما تتعب من الكلام مع الناس، اصعد إلى مخدعك وتكلم مع أبوك السماوي في الخفاء.',
      father: 'القديس إسحق السرياني',
      action: 'التدريب اليوم: احكي لربنا بكلامك البسيط عن أكتر حاجة شغلاك.',
    ),
    (
      quote: 'اذكر الله أكثر مما تتنفس، فيصير يومك كله تسبحة حية أمامه.',
      father: 'القديس غريغوريوس الناطق بالإلهيات',
      action: 'التدريب اليوم: افتح أو اختم مكالمة النهاردة بكلمة طيبة ومباركة.',
    ),
  ];

  static const List<String> _quickGratitudes = [
    'نعمة الستر والصحة',
    'أهلي وأحبابي',
    'سلام في قلبي',
    'بركة يوم جديد',
    'حضور ربنا معايا',
  ];

  static const List<({String label, IconData icon})> _stepMeta = [
    (label: 'الآية', icon: Icons.menu_book_rounded),
    (label: 'الآباء', icon: Icons.auto_stories_rounded),
    (label: 'الهدوء', icon: Icons.air_rounded),
    (label: 'الشكر', icon: Icons.volunteer_activism_rounded),
  ];

  int _step = 0; // 0..3
  int _selectedDurationSec = 60;
  int _timerSeconds = 60;
  bool _timerRunning = false;
  Timer? _timer;
  int _streak = 0;
  bool _doneToday = false;
  final TextEditingController _gratitudeCtrl = TextEditingController();

  late final AnimationController _ambientCtrl;
  late final AnimationController _breathCtrl;

  String get _todayIso {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
    _breathCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
    _loadState();
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getString(_kLastDayKey) ?? '';
    final streak = prefs.getInt(_kStreakKey) ?? 0;
    final lastNote = prefs.getString(_kLastGratitudeKey) ?? '';
    if (mounted) {
      setState(() {
        _streak = streak;
        _doneToday = last == _todayIso;
        if (_doneToday && lastNote.isNotEmpty) {
          _gratitudeCtrl.text = lastNote;
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ambientCtrl.dispose();
    _breathCtrl.dispose();
    _gratitudeCtrl.dispose();
    super.dispose();
  }

  void _selectDuration(int secs) {
    HapticFeedback.selectionClick();
    _timer?.cancel();
    setState(() {
      _selectedDurationSec = secs;
      _timerSeconds = secs;
      _timerRunning = false;
    });
  }

  void _toggleTimer() {
    HapticFeedback.selectionClick();
    if (_timerRunning) {
      _timer?.cancel();
      setState(() => _timerRunning = false);
      return;
    }
    if (_timerSeconds <= 0) _timerSeconds = _selectedDurationSec;
    setState(() => _timerRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_timerSeconds <= 1) {
        t.cancel();
        HapticFeedback.heavyImpact();
        setState(() {
          _timerSeconds = 0;
          _timerRunning = false;
        });
      } else {
        setState(() => _timerSeconds--);
      }
    });
  }

  Future<void> _completeQuietTime() async {
    HapticFeedback.heavyImpact();
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getString(_kLastDayKey) ?? '';
    int newStreak = _streak;
    if (last != _todayIso) {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final yIso =
          '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';
      newStreak = (last == yIso) ? _streak + 1 : 1;
      await prefs.setInt(_kStreakKey, newStreak);
      await prefs.setString(_kLastDayKey, _todayIso);
    }
    final note = _gratitudeCtrl.text.trim();
    if (note.isNotEmpty) {
      await prefs.setString(_kLastGratitudeKey, note);
    }
    if (!mounted) return;
    setState(() {
      _streak = newStreak;
      _doneToday = true;
    });

    Navigator.pop(context);
    SacredCelebrationOverlay.show(
      context,
      title: 'أتممت خلوتك اليومية بنعمة ربنا ☦️',
      subtitle: 'سلسلة خلوتك: $newStreak يوم متواصل 🔥',
      verse: '«أَمَّا أَنْتَ فَمَتَى صَلَّيْتَ فَادْخُلْ إِلَى مِخْدَعِكَ وَأَغْلِقْ بَابَكَ»',
      badgeIcon: Icons.local_fire_department_rounded,
      isGrandMilestone: true,
    );
  }

  String _formatClock(int secs) {
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final verse = NotificationService.getTodayVerse();
    final father = _dailyFathers[DateTime.now().day % _dailyFathers.length];

    return Scaffold(
      backgroundColor: p.canvas,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Atmospheric Royal Sapphire Sanctuary Backdrop
          Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.55),
                radius: 1.18,
                colors: p.isDark
                    ? const [
                        Color(0xFF1F315D),
                        Color(0xFF131E3A),
                        Color(0xFF0A1020),
                      ]
                    : const [
                        Color(0xFFFFFDF8),
                        Color(0xFFF3EBDC),
                      ],
              ),
            ),
          ),

          // 1B. Delicate Neo-Coptic Desert Sanctuary Art Overlay
          IgnorePointer(
            child: Opacity(
              opacity: p.isDark ? 0.16 : 0.10,
              child: Image.asset(
                'assets/images/banner_spiritual_retreat.jpg',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),

          // 2. Soft Rising Golden Incense Motes (60fps GPU)
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _ambientCtrl,
              builder: (_, _) => CustomPaint(
                painter: _QuietSanctuaryLightsPainter(
                  progress: _ambientCtrl.value,
                  gold: p.gold,
                  isDark: p.isDark,
                ),
                size: Size.infinite,
              ),
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Bar with Streak Badge
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(Icons.arrow_back_rounded, color: p.ink),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: Text(
                          'خلوتي اليومية في ٥ دقايق',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.amiri(
                            fontSize: 23,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                          ),
                        ),
                      ),
                      if (_streak > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFFEAC774).withValues(alpha: 0.24),
                                const Color(0xFFEAC774).withValues(alpha: 0.10),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: p.goldBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.local_fire_department_rounded,
                                  size: 15, color: Color(0xFFEAC774)),
                              const SizedBox(width: 4),
                              Text(
                                '$_streak يوم',
                                style: GoogleFonts.cairo(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: p.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // 4-Station Interactive Illuminated Stepper
                  Row(
                    children: List.generate(4, (i) {
                      final active = i == _step;
                      final passed = i < _step;
                      final meta = _stepMeta[i];
                      return Expanded(
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _step = i);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            margin: EdgeInsets.only(left: i < 3 ? 7 : 0),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              gradient: active
                                  ? const LinearGradient(
                                      colors: [
                                        Color(0xFFF1D489),
                                        Color(0xFFD6A84C),
                                      ],
                                    )
                                  : null,
                              color: active
                                  ? null
                                  : (passed
                                      ? p.gold.withValues(alpha: 0.16)
                                      : p.surface.withValues(alpha: 0.72)),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: active || passed
                                    ? const Color(0xFFEAC774)
                                    : p.border,
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  passed ? Icons.check_circle_rounded : meta.icon,
                                  size: 16,
                                  color: active
                                      ? const Color(0xFF0A1020)
                                      : (passed ? p.gold : p.inkMuted),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  meta.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.cairo(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    color: active
                                        ? const Color(0xFF0A1020)
                                        : (passed ? p.gold : p.inkSecondary),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),

                  const SizedBox(height: 14),

                  // Animated Step Canvas
                  Expanded(
                    child: SingleChildScrollView(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 340),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.04),
                              end: Offset.zero,
                            ).animate(anim),
                            child: child,
                          ),
                        ),
                        child: KeyedSubtree(
                          key: ValueKey(_step),
                          child: switch (_step) {
                            0 => _buildVerseStep(p, verse),
                            1 => _buildFatherStep(p, father),
                            2 => _buildTimerStep(p),
                            _ => _buildGratitudeStep(p),
                          },
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Clean Bottom Action Bar
                  Row(
                    children: [
                      if (_step > 0) ...[
                        OutlinedButton(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setState(() => _step--);
                          },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 14),
                            side: BorderSide(color: p.goldBorder),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          child: Text(
                            'السابق',
                            style: GoogleFonts.cairo(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _step < 3
                              ? () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _step++);
                                }
                              : _completeQuietTime,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEAC774),
                            foregroundColor: const Color(0xFF0A1020),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          icon: Icon(
                            _step < 3
                                ? Icons.arrow_back_rounded
                                : Icons.check_circle_rounded,
                            size: 19,
                          ),
                          label: Text(
                            _step < 3 ? 'الخطوة التالية' : 'أتممت خلوتي اليومية ☦️',
                            style: GoogleFonts.cairo(
                              fontSize: 13.5,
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
          ),
        ],
      ),
    );
  }

  Widget _buildSanctuaryCard(AppPalette p, {required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: p.isDark
              ? [
                  const Color(0xFF1D2E57).withValues(alpha: 0.92),
                  const Color(0xFF111C38).withValues(alpha: 0.96),
                ]
              : [
                  const Color(0xFFFFFDF9),
                  const Color(0xFFF6EFE0),
                ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: p.goldBorder, width: 1.25),
        boxShadow: [
          BoxShadow(
            color: p.gold.withValues(alpha: p.isDark ? 0.14 : 0.08),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildVerseStep(AppPalette p, DailyBibleVerse verse) {
    return _buildSanctuaryCard(
      p,
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: p.gold.withValues(alpha: 0.16),
              border: Border.all(color: p.gold.withValues(alpha: 0.55)),
            ),
            child: Center(child: CopticCross(size: 26, color: p.gold)),
          ),
          const SizedBox(height: 12),
          Text(
            '١. اسمع صوت ربنا ليك النهاردة',
            style: GoogleFonts.cairo(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: p.gold,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '«${verse.text}»',
            textAlign: TextAlign.center,
            style: GoogleFonts.amiri(
              fontSize: 25,
              height: 1.85,
              fontWeight: FontWeight.bold,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: p.goldSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.goldBorder),
            ),
            child: Text(
              verse.reference,
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: p.gold,
              ),
            ),
          ),
          if (verse.encouragement.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              verse.encouragement,
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                fontSize: 12.5,
                color: p.inkSecondary,
                height: 1.6,
              ),
            ),
          ],
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => ShareVerseDialog.show(
              context,
              verseText: verse.text,
              reference: verse.reference,
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: p.gold,
              side: BorderSide(color: p.goldBorder),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.share_rounded, size: 15),
            label: Text(
              'شارك آية خلوتك كـ Story ✨',
              style: GoogleFonts.cairo(fontSize: 11.5, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFatherStep(
    AppPalette p,
    ({String quote, String father, String action}) item,
  ) {
    return _buildSanctuaryCard(
      p,
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF5B9BF0).withValues(alpha: 0.18),
              border: Border.all(color: const Color(0xFF5B9BF0).withValues(alpha: 0.5)),
            ),
            child: const Icon(Icons.auto_stories_rounded,
                size: 26, color: Color(0xFF5B9BF0)),
          ),
          const SizedBox(height: 12),
          Text(
            '٢. كلمة أب قديس ليومك',
            style: GoogleFonts.cairo(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: p.gold,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '«${item.quote}»',
            textAlign: TextAlign.center,
            style: GoogleFonts.amiri(
              fontSize: 23.5,
              height: 1.85,
              fontWeight: FontWeight.w600,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '— ${item.father}',
            style: GoogleFonts.cairo(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: p.gold,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: p.isDark
                  ? const Color(0xFF0C1429).withValues(alpha: 0.72)
                  : Colors.white.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.goldBorder.withValues(alpha: 0.55)),
            ),
            child: Text(
              item.action,
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: p.inkSecondary,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimerStep(AppPalette p) {
    final progress =
        ((_selectedDurationSec - _timerSeconds) / _selectedDurationSec)
            .clamp(0.0, 1.0);
    return _buildSanctuaryCard(
      p,
      child: Column(
        children: [
          Text(
            '٣. وقت هدوء وتنفس مع صلاة يسوع',
            style: GoogleFonts.cairo(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: p.gold,
            ),
          ),
          const SizedBox(height: 8),

          // Duration Pills (1m | 2m | 3m)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final d in const [(60, '١ دقيقة'), (120, '٢ دقيقة'), (180, '٣ دقائق')])
                GestureDetector(
                  onTap: () => _selectDuration(d.$1),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: _selectedDurationSec == d.$1
                          ? const Color(0xFFEAC774).withValues(alpha: 0.22)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _selectedDurationSec == d.$1
                            ? const Color(0xFFEAC774)
                            : p.border,
                      ),
                    ),
                    child: Text(
                      d.$2,
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: _selectedDurationSec == d.$1
                            ? p.gold
                            : p.inkMuted,
                      ),
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 14),

          // Live Breathing Sanctuary Halo + Countdown Ring
          AnimatedBuilder(
            animation: _breathCtrl,
            builder: (_, _) {
              final inhaling = _breathCtrl.value < 0.5;
              final breath = _timerRunning
                  ? (0.5 - 0.5 * math.cos(_breathCtrl.value * 2 * math.pi))
                  : 0.25;
              return Column(
                children: [
                  SizedBox(
                    width: 192,
                    height: 192,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CustomPaint(
                          size: const Size(192, 192),
                          painter: _BreathingHaloTimerPainter(
                            progress: progress,
                            breath: breath,
                            gold: const Color(0xFFEAC774),
                            track: p.border,
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CopticCross(size: 18, color: p.gold),
                            const SizedBox(height: 4),
                            Text(
                              _formatClock(_timerSeconds),
                              style: GoogleFonts.cairo(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                color: p.ink,
                                height: 1.1,
                              ),
                            ),
                            Text(
                              _timerSeconds == 0
                                  ? 'آمين ☦️'
                                  : (_timerRunning
                                      ? (inhaling ? 'شهيق هادئ...' : 'زفير بسلام...')
                                      : 'اضغط للبدء'),
                              style: GoogleFonts.cairo(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: p.gold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    inhaling
                        ? '«يا ربي يسوع المسيح ابن الله الحي...»'
                        : '«...ارحمني أنا الخاطئ»',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.amiri(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _toggleTimer,
            style: OutlinedButton.styleFrom(
              foregroundColor: p.gold,
              side: BorderSide(color: p.goldBorder, width: 1.3),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: Icon(
              _timerRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: 20,
            ),
            label: Text(
              _timerRunning
                  ? 'إيقاف مؤقت'
                  : (_timerSeconds == 0 ? 'إعادة الهدوء' : 'ابدأ وقت الهدوء'),
              style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGratitudeStep(AppPalette p) {
    return _buildSanctuaryCard(
      p,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: p.gold.withValues(alpha: 0.16),
                border: Border.all(color: p.gold.withValues(alpha: 0.55)),
              ),
              child: Icon(Icons.volunteer_activism_rounded, size: 26, color: p.gold),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '٤. شكر وطلبة سريعة من قلبك',
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: p.gold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'اختار نعمة سريعة أو اكتب اللي في قلبك لربنا النهاردة:',
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(fontSize: 11.8, color: p.inkSecondary),
          ),
          const SizedBox(height: 12),

          // Quick Tap Gratitude Chips
          Wrap(
            spacing: 7,
            runSpacing: 7,
            alignment: WrapAlignment.center,
            children: [
              for (final chip in _quickGratitudes)
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    final current = _gratitudeCtrl.text.trim();
                    _gratitudeCtrl.text = current.isEmpty
                        ? 'أشكرك يا رب على $chip'
                        : '$current، و$chip';
                    _gratitudeCtrl.selection = TextSelection.fromPosition(
                      TextPosition(offset: _gratitudeCtrl.text.length),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: p.goldSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: p.goldBorder),
                    ),
                    child: Text(
                      '+ $chip',
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: p.gold,
                      ),
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 14),
          TextField(
            controller: _gratitudeCtrl,
            maxLines: 4,
            style: GoogleFonts.cairo(fontSize: 13.5, color: p.ink),
            decoration: InputDecoration(
              hintText: 'أشكرك يا رب النهاردة على...',
              hintStyle: GoogleFonts.cairo(fontSize: 12.5, color: p.inkMuted),
              filled: true,
              fillColor: p.isDark
                  ? const Color(0xFF0C1429).withValues(alpha: 0.72)
                  : Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: p.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: p.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: p.gold, width: 1.4),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BreathingHaloTimerPainter extends CustomPainter {
  final double progress;
  final double breath;
  final Color gold;
  final Color track;

  const _BreathingHaloTimerPainter({
    required this.progress,
    required this.breath,
    required this.gold,
    required this.track,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = size.width / 2 - 12;

    // Breathing inner luminous halo
    final haloR = outerR * (0.58 + breath * 0.30);
    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          gold.withValues(alpha: 0.28 + breath * 0.18),
          gold.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: haloR));
    canvas.drawCircle(center, haloR, haloPaint);

    // Outer track ring
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = track.withValues(alpha: 0.45);
    canvas.drawCircle(center, outerR, trackPaint);

    // Active golden countdown arc
    if (progress > 0) {
      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: 3 * math.pi / 2,
          colors: const [Color(0xFF5B9BF0), Color(0xFFEAC774), Color(0xFFFFF4D6)],
        ).createShader(Rect.fromCircle(center: center, radius: outerR));
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: outerR),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BreathingHaloTimerPainter old) =>
      old.progress != progress || old.breath != breath;
}

class _QuietSanctuaryLightsPainter extends CustomPainter {
  final double progress;
  final Color gold;
  final bool isDark;

  const _QuietSanctuaryLightsPainter({
    required this.progress,
    required this.gold,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 16; i++) {
      final sx = ((i * 67 + 11) % 100) / 100.0;
      final sy = ((i * 43 + 17) % 100) / 100.0;
      final y = (sy - progress * (0.22 + (i % 3) * 0.07)) % 1.0;
      final actualY = y < 0 ? y + 1.0 : y;
      final x = sx * size.width + math.sin(progress * 2 * math.pi + i) * 8;
      final twinkle = 0.3 + 0.7 * (0.5 + 0.5 * math.sin(progress * 4 * math.pi + i));
      p.color = gold.withValues(alpha: twinkle * (isDark ? 0.45 : 0.25));
      canvas.drawCircle(Offset(x, actualY * size.height), 1.3 + (i % 3) * 0.4, p);
    }
  }

  @override
  bool shouldRepaint(covariant _QuietSanctuaryLightsPainter old) =>
      old.progress != progress;
}
