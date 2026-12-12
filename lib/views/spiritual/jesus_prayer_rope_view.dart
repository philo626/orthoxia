import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/sacred_celebration_overlay.dart';

/// «صلاة يسوع السهمية» — مخدع الصلاة التفاعلي (3D Illuminated Coptic Prayer Rope)
/// - Full-bleed Midnight Royal Sapphire sanctuary with rising golden incense motes
/// - 3D specular braided prayer knots + expanding golden ripple wave on every tap
/// - Optional 8-second Breathing Guide («شهيق / زفير») synced to the Jesus Prayer
/// - Targets: 33 | 50 | 100 | 300 knots + lifetime & today counter + sleep timer
class JesusPrayerRopeView extends StatefulWidget {
  const JesusPrayerRopeView({super.key});

  @override
  State<JesusPrayerRopeView> createState() => _JesusPrayerRopeViewState();
}

class _JesusPrayerRopeViewState extends State<JesusPrayerRopeView>
    with TickerProviderStateMixin {
  static const String _kTotalKey = 'jesus_prayer_lifetime_v1';
  static const String _kTodayCountKey = 'jesus_prayer_today_count_v1';
  static const String _kTodayDateKey = 'jesus_prayer_today_date_v1';

  int _target = 33;
  int _sessionCount = 0;
  int _todayCount = 0;
  int _lifetimeCount = 0;
  int _selectedPhraseIdx = 0;
  bool _breathGuideOn = true;
  int? _sleepMinutesLeft;
  Timer? _sleepTimer;

  late final AnimationController _ambientCtrl;
  late final AnimationController _rippleCtrl;
  late final AnimationController _tapScaleCtrl;

  static const List<({String text, String inhale, String exhale})> _phrases = [
    (
      text: 'يا ربي يسوع المسيح ابن الله الحي، ارحمني أنا الخاطئ',
      inhale: 'شهيق: يا ربي يسوع المسيح ابن الله الحي...',
      exhale: 'زفير: ارحمني أنا الخاطئ',
    ),
    (
      text: 'يا ربي يسوع المسيح، أعنّي وخلّصني',
      inhale: 'شهيق: يا ربي يسوع المسيح...',
      exhale: 'زفير: أعنّي وخلّصني',
    ),
    (
      text: 'كيرياليسون — يا رب ارحم',
      inhale: 'شهيق: كيرياليسون...',
      exhale: 'زفير: يا رب ارحم',
    ),
    (
      text: 'أشكرك يا ربي يسوع على كل حال ومن أجل كل حال',
      inhale: 'شهيق: أشكرك يا ربي يسوع...',
      exhale: 'زفير: على كل حال ومن أجل كل حال',
    ),
    (
      text: 'بشفاعة والدة الإله القديسة مريم أنعم لنا بمغفرة خطايانا',
      inhale: 'شهيق: بشفاعة والدة الإله القديسة مريم...',
      exhale: 'زفير: أنعم لنا بمغفرة خطايانا',
    ),
  ];

  String get _todayIso {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  @override
  void initState() {
    super.initState();
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();

    _rippleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    );

    _tapScaleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );

    _loadCounts();
  }

  Future<void> _loadCounts() async {
    final prefs = await SharedPreferences.getInstance();
    final savedDate = prefs.getString(_kTodayDateKey) ?? '';
    final today = savedDate == _todayIso ? (prefs.getInt(_kTodayCountKey) ?? 0) : 0;
    final total = prefs.getInt(_kTotalKey) ?? 0;
    if (mounted) {
      setState(() {
        _todayCount = today;
        _lifetimeCount = total;
      });
    }
  }

  Future<void> _onBeadTap() async {
    final nextSession = _sessionCount + 1;
    final isMilestone = nextSession % _target == 0;
    if (isMilestone) {
      HapticFeedback.heavyImpact();
    } else if (nextSession % 10 == 0) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.lightImpact();
    }

    _rippleCtrl.forward(from: 0);
    _tapScaleCtrl.forward(from: 0).then((_) {
      if (mounted) _tapScaleCtrl.reverse();
    });

    setState(() {
      _sessionCount = nextSession;
      _todayCount++;
      _lifetimeCount++;
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTodayDateKey, _todayIso);
    await prefs.setInt(_kTodayCountKey, _todayCount);
    await prefs.setInt(_kTotalKey, _lifetimeCount);

    if (isMilestone && mounted) {
      SacredCelebrationOverlay.show(
        context,
        title: 'أتممت دورة $_target عُقدة ☦️',
        subtitle: 'صلاة يسوع السهمية • إجمالي اليوم $_todayCount',
        verse: '«صَلُّوا بِلاَ انْقِطَاعٍ، اِشْكُرُوا فِي كُلِّ شَيْءٍ»',
        isGrandMilestone: true,
      );
    }
  }

  void _setSleepTimer(int? mins) {
    _sleepTimer?.cancel();
    if (mins == null) {
      setState(() => _sleepMinutesLeft = null);
      return;
    }
    setState(() => _sleepMinutesLeft = mins);
    _sleepTimer = Timer.periodic(const Duration(minutes: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if ((_sleepMinutesLeft ?? 1) <= 1) {
        t.cancel();
        HapticFeedback.mediumImpact();
        setState(() => _sleepMinutesLeft = null);
        if (Navigator.canPop(context)) Navigator.pop(context);
      } else {
        setState(() => _sleepMinutesLeft = (_sleepMinutesLeft ?? 1) - 1);
      }
    });
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _ambientCtrl.dispose();
    _rippleCtrl.dispose();
    _tapScaleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final inCycle = _sessionCount % _target;
    final completedCycles = _sessionCount ~/ _target;
    final phrase = _phrases[_selectedPhraseIdx];
    final cycleRatio = inCycle / _target;

    return Scaffold(
      backgroundColor: p.canvas,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Unified Midnight Royal Sapphire Sanctuary Backdrop (Dark) / Warm Parchment (Light)
          Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.1),
                radius: 1.05,
                colors: p.isDark
                    ? [
                        Color.lerp(const Color(0xFF1F315D), const Color(0xFF2D4378), cycleRatio)!,
                        const Color(0xFF111C38),
                        const Color(0xFF0A1020),
                      ]
                    : [
                        const Color(0xFFFFFDF8),
                        const Color(0xFFF3EBDC),
                      ],
              ),
            ),
          ),

          // 1B. Soft Neo-Coptic Prayer Rope Sanctuary Art Backdrop
          IgnorePointer(
            child: Opacity(
              opacity: p.isDark ? 0.15 : 0.09,
              child: Image.asset(
                'assets/images/banner_jesus_prayer_rope.jpg',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),

          // 2. Gently Rising Golden Incense Motes (60fps GPU)
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _ambientCtrl,
              builder: (_, _) => CustomPaint(
                painter: _SanctuaryIncensePainter(
                  progress: _ambientCtrl.value,
                  color: p.gold,
                  opacityScale: p.isDark ? 0.55 : 0.30,
                ),
                size: Size.infinite,
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // Clean Royal Top Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 2),
                  child: Row(
                    children: [
                      IconButton(
                        icon: Icon(Icons.arrow_back_rounded, color: p.ink),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: Text(
                          'صلاة يسوع السهمية',
                          style: GoogleFonts.amiri(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: _breathGuideOn ? 'إخفاء دليل التنفس' : 'إظهار دليل التنفس',
                        icon: Icon(
                          _breathGuideOn ? Icons.air_rounded : Icons.air_outlined,
                          color: _breathGuideOn ? p.gold : p.inkMuted,
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setState(() => _breathGuideOn = !_breathGuideOn);
                        },
                      ),
                      PopupMenuButton<int?>(
                        tooltip: 'مؤقت النوم الهادئ',
                        icon: Icon(
                          _sleepMinutesLeft != null
                              ? Icons.bedtime_rounded
                              : Icons.bedtime_outlined,
                          color: _sleepMinutesLeft != null ? p.gold : p.inkMuted,
                        ),
                        onSelected: _setSleepTimer,
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 10,
                            child: Text('مؤقت نوم: ١٠ دقائق',
                                style: GoogleFonts.cairo(fontSize: 12)),
                          ),
                          PopupMenuItem(
                            value: 20,
                            child: Text('مؤقت نوم: ٢٠ دقيقة',
                                style: GoogleFonts.cairo(fontSize: 12)),
                          ),
                          PopupMenuItem(
                            value: 30,
                            child: Text('مؤقت نوم: ٣٠ دقيقة',
                                style: GoogleFonts.cairo(fontSize: 12)),
                          ),
                          if (_sleepMinutesLeft != null)
                            PopupMenuItem(
                              value: null,
                              child: Text('إيقاف مؤقت النوم',
                                  style: GoogleFonts.cairo(fontSize: 12)),
                            ),
                        ],
                      ),
                      IconButton(
                        tooltip: 'تصفير الدورة الحالية',
                        icon: Icon(Icons.refresh_rounded, color: p.inkMuted),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setState(() => _sessionCount = 0);
                        },
                      ),
                    ],
                  ),
                ),

                // Compact Sleek Segmented Target Selector (33 | 50 | 100 | 300)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: p.isDark
                          ? const Color(0xFF131E3A).withValues(alpha: 0.9)
                          : p.surfaceSubtle,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      children: [
                        for (final t in const [33, 50, 100, 300])
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _target = t);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                padding: const EdgeInsets.symmetric(vertical: 7),
                                decoration: BoxDecoration(
                                  gradient: _target == t
                                      ? const LinearGradient(
                                          colors: [
                                            Color(0xFFF1D489),
                                            Color(0xFFD6A84C),
                                          ],
                                        )
                                      : null,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '$t عُقدة',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.cairo(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: _target == t
                                        ? const Color(0xFF0A1020)
                                        : p.inkSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // Interactive Illuminated Prayer Text Ribbon
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() =>
                          _selectedPhraseIdx = (_selectedPhraseIdx + 1) % _phrases.length);
                    },
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Container(
                        key: ValueKey(_selectedPhraseIdx),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                            colors: p.isDark
                                ? [
                                    const Color(0xFF1D2E57).withValues(alpha: 0.9),
                                    const Color(0xFF131E3A).withValues(alpha: 0.92),
                                  ]
                                : [
                                    Colors.white,
                                    const Color(0xFFF6EFE0),
                                  ],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: p.goldBorder),
                        ),
                        child: Column(
                          children: [
                            Text(
                              '«${phrase.text}»',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.amiri(
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                                height: 1.55,
                                color: p.ink,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.swap_horiz_rounded, size: 13, color: p.gold),
                                const SizedBox(width: 5),
                                Text(
                                  'اضغط لتبديل الصلاة (${_selectedPhraseIdx + 1}/${_phrases.length})',
                                  style: GoogleFonts.cairo(
                                    fontSize: 10.5,
                                    color: p.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Optional Breathing Guide Pill («شهيق / زفير»)
                if (_breathGuideOn)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, left: 20, right: 20),
                    child: AnimatedBuilder(
                      animation: _ambientCtrl,
                      builder: (_, _) {
                        final inhaling = _ambientCtrl.value < 0.5;
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              inhaling ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                              size: 13,
                              color: p.gold,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                inhaling ? phrase.inhale : phrase.exhale,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: p.gold,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),

                if (_sleepMinutesLeft != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'مؤقت النوم الهادئ: متبقي $_sleepMinutesLeft دقيقة 🌙',
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: p.gold,
                      ),
                    ),
                  ),

                // 3D Tactile Illuminated Prayer Rope Centerpiece
                Expanded(
                  child: Center(
                    child: GestureDetector(
                      onTap: _onBeadTap,
                      behavior: HitTestBehavior.opaque,
                      child: SizedBox(
                        width: 296,
                        height: 296,
                        child: AnimatedBuilder(
                          animation: Listenable.merge([
                            _ambientCtrl,
                            _rippleCtrl,
                            _tapScaleCtrl,
                          ]),
                          builder: (_, _) {
                            final breathFactor = _breathGuideOn
                                ? (0.5 - 0.5 * math.cos(_ambientCtrl.value * 2 * math.pi))
                                : 0.35;
                            final pressBounce = 1.0 - (_tapScaleCtrl.value * 0.045);

                            return Stack(
                              alignment: Alignment.center,
                              children: [
                                // 3D Knotted Rope + Expanding Golden Tap Ripple
                                CustomPaint(
                                  size: const Size(296, 296),
                                  painter: _IlluminatedPrayerRopePainter(
                                    beadCount: math.min(_target, 33),
                                    filledCount:
                                        ((inCycle / _target) * math.min(_target, 33)).round(),
                                    goldColor: const Color(0xFFEAC774),
                                    mutedColor: p.isDark
                                        ? const Color(0xFF2B3E69)
                                        : const Color(0xFFD6CBB5),
                                    rippleProgress: _rippleCtrl.value,
                                    breathFactor: breathFactor,
                                    isDark: p.isDark,
                                  ),
                                ),

                                // Center Illuminated Touch Medallion
                                Transform.scale(
                                  scale: pressBounce,
                                  child: Container(
                                    width: 174,
                                    height: 174,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        center: const Alignment(0, -0.25),
                                        colors: p.isDark
                                            ? [
                                                const Color(0xFF23386B),
                                                const Color(0xFF131F3D),
                                                const Color(0xFF0C1429),
                                              ]
                                            : [
                                                const Color(0xFFFFFDF9),
                                                const Color(0xFFF3E9D4),
                                              ],
                                      ),
                                      border: Border.all(
                                        color: const Color(0xFFEAC774)
                                            .withValues(alpha: 0.65 + breathFactor * 0.30),
                                        width: 1.8,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFFEAC774)
                                              .withValues(alpha: 0.16 + breathFactor * 0.18),
                                          blurRadius: 28,
                                          spreadRadius: 2,
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        CopticCross(size: 26, color: p.gold),
                                        const SizedBox(height: 6),
                                        Text(
                                          '$inCycle / $_target',
                                          style: GoogleFonts.cairo(
                                            fontSize: 28,
                                            fontWeight: FontWeight.w800,
                                            color: p.ink,
                                            height: 1.15,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'اضغط مع كل صلاة',
                                          style: GoogleFonts.cairo(
                                            fontSize: 11,
                                            color: p.inkSecondary,
                                          ),
                                        ),
                                        if (completedCycles > 0) ...[
                                          const SizedBox(height: 3),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 9, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: p.gold.withValues(alpha: 0.18),
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              '$completedCycles دورة مكتملة 👑',
                                              style: GoogleFonts.cairo(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: p.gold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),

                // Royal Glass Stats Footer
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: p.isDark
                            ? [
                                const Color(0xFF182546).withValues(alpha: 0.92),
                                const Color(0xFF111B36).withValues(alpha: 0.95),
                              ]
                            : [Colors.white, const Color(0xFFF7F2E8)],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: p.goldBorder),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _statItem(p, '$_todayCount', 'صلوات اليوم', p.gold),
                        ),
                        Container(width: 1, height: 32, color: p.border),
                        Expanded(
                          child: _statItem(p, '$completedCycles', 'دورات الجلسة',
                              const Color(0xFF5B9BF0)),
                        ),
                        Container(width: 1, height: 32, color: p.border),
                        Expanded(
                          child: _statItem(p, '$_lifetimeCount', 'الإجمالي', p.sage),
                        ),
                      ],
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

  Widget _statItem(AppPalette p, String val, String label, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          val,
          style: GoogleFonts.cairo(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.cairo(fontSize: 10.5, color: p.inkMuted),
        ),
      ],
    );
  }
}

class _IlluminatedPrayerRopePainter extends CustomPainter {
  final int beadCount;
  final int filledCount;
  final Color goldColor;
  final Color mutedColor;
  final double rippleProgress;
  final double breathFactor;
  final bool isDark;

  const _IlluminatedPrayerRopePainter({
    required this.beadCount,
    required this.filledCount,
    required this.goldColor,
    required this.mutedColor,
    required this.rippleProgress,
    required this.breathFactor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 22;

    // 1. Expanding golden ripple wave on every tap
    if (rippleProgress > 0 && rippleProgress < 1) {
      final rippleR = radius * (0.62 + rippleProgress * 0.45);
      final ripplePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (1 - rippleProgress) * 3.5
        ..color = goldColor.withValues(alpha: (1 - rippleProgress) * 0.62);
      canvas.drawCircle(center, rippleR, ripplePaint);
    }

    // 2. Soft breathing aura behind rope
    final auraPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10 + breathFactor * 8
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12)
      ..color = goldColor.withValues(alpha: 0.08 + breathFactor * 0.10);
    canvas.drawCircle(center, radius, auraPaint);

    // 3. Braided cord ring + golden completed arc
    final cordPaint = Paint()
      ..color = mutedColor.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    canvas.drawCircle(center, radius, cordPaint);

    if (filledCount > 0) {
      final sweep = 2 * math.pi * (filledCount / beadCount);
      final activeCordPaint = Paint()
        ..color = goldColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        activeCordPaint,
      );
    }

    // 4. Sculpted 3D Illuminated Prayer Knots
    for (int i = 0; i < beadCount; i++) {
      final angle = -math.pi / 2 + (2 * math.pi * i / beadCount);
      final pos = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      final isFilled = i < filledCount;
      final isCurrent = i == filledCount - 1;
      final isMajor = i % 11 == 0;
      final r = isCurrent ? 8.6 : (isMajor ? 7.6 : 5.4);

      if (isFilled) {
        // Golden glow halo under completed knot
        final glowPaint = Paint()
          ..color = goldColor.withValues(alpha: isCurrent ? 0.55 : 0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
        canvas.drawCircle(pos, r + 3, glowPaint);

        // 3D specular golden sphere gradient
        final spherePaint = Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.35),
            colors: const [
              Color(0xFFFFF6DC),
              Color(0xFFEAC774),
              Color(0xFF9C7223),
            ],
          ).createShader(Rect.fromCircle(center: pos, radius: r));
        canvas.drawCircle(pos, r, spherePaint);
      } else {
        // Unlit deep sapphire/ebony knot with specular highlight
        final beadPaint = Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.35),
            colors: isDark
                ? [
                    isMajor ? const Color(0xFF4F69A4) : const Color(0xFF344875),
                    const Color(0xFF141E38),
                  ]
                : [
                    isMajor ? const Color(0xFFD6B97E) : const Color(0xFFCBBFA8),
                    const Color(0xFF9D9078),
                  ],
          ).createShader(Rect.fromCircle(center: pos, radius: r));
        canvas.drawCircle(pos, r, beadPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _IlluminatedPrayerRopePainter old) =>
      old.filledCount != filledCount ||
      old.beadCount != beadCount ||
      old.rippleProgress != rippleProgress ||
      old.breathFactor != breathFactor;
}

class _SanctuaryIncensePainter extends CustomPainter {
  final double progress;
  final Color color;
  final double opacityScale;

  const _SanctuaryIncensePainter({
    required this.progress,
    required this.color,
    required this.opacityScale,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 18; i++) {
      final sx = ((i * 59 + 13) % 100) / 100.0;
      final sy = ((i * 37 + 19) % 100) / 100.0;
      final y = (sy - progress * (0.28 + (i % 3) * 0.08)) % 1.0;
      final actualY = y < 0 ? y + 1.0 : y;
      final x = sx * size.width + math.sin(progress * 2 * math.pi + i) * 9;
      final twinkle = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(progress * 4 * math.pi + i));
      p.color = color.withValues(alpha: twinkle * opacityScale);
      canvas.drawCircle(Offset(x, actualY * size.height), 1.3 + (i % 3) * 0.45, p);
    }
  }

  @override
  bool shouldRepaint(covariant _SanctuaryIncensePainter old) =>
      old.progress != progress;
}
