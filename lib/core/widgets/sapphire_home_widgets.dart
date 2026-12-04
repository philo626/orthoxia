import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_palette.dart';
import '../theme/app_typography.dart';

/// Time-of-day dynamic atmosphere for the Home & Auth sanctuaries.
class SkyAtmosphere {
  final String greeting;
  final String agpeyaHourId;
  final String agpeyaHourName;
  final String ctaLabel;
  final String heroImageAsset;
  final IconData periodIcon;
  final List<Color> skyGlowColorsDark;
  final List<Color> skyGlowColorsLight;
  final bool isNightSky;

  const SkyAtmosphere({
    required this.greeting,
    required this.agpeyaHourId,
    required this.agpeyaHourName,
    required this.ctaLabel,
    required this.heroImageAsset,
    required this.periodIcon,
    required this.skyGlowColorsDark,
    required this.skyGlowColorsLight,
    required this.isNightSky,
  });

  static SkyAtmosphere forTime(DateTime now, {String firstName = ''}) {
    final h = now.hour;
    final cleanName = firstName.trim();
    String withName(String base) =>
        cleanName.isNotEmpty ? '$base يا $cleanName' : base;

    if (h >= 5 && h < 12) {
      final isPrime = h < 9;
      return SkyAtmosphere(
        greeting: withName('صباح السلام والبركة'),
        agpeyaHourId: isPrime ? 'prime' : 'terce',
        agpeyaHourName: isPrime ? 'صلاة باكر' : 'صلاة الثالثة',
        ctaLabel: isPrime ? 'ابدأ صلاة باكر' : 'ابدأ صلاة الثالثة',
        heroImageAsset: 'assets/images/christ_good_shepherd.jpg',
        periodIcon: Icons.wb_twilight_rounded,
        skyGlowColorsDark: const [
          Color(0xFF1A2B52),
          Color(0xFF101B36),
          Color(0xFF0A1020),
        ],
        skyGlowColorsLight: const [
          Color(0xFFFFF7E6),
          Color(0xFFF7F5F0),
          Color(0xFFF3F0E9),
        ],
        isNightSky: false,
      );
    } else if (h >= 12 && h < 17) {
      final isSext = h < 15;
      return SkyAtmosphere(
        greeting: withName('سلام ونعمة في يومك'),
        agpeyaHourId: isSext ? 'sext' : 'none',
        agpeyaHourName: isSext ? 'صلاة السادسة' : 'صلاة التاسعة',
        ctaLabel: isSext ? 'ابدأ صلاة السادسة' : 'ابدأ صلاة التاسعة',
        heroImageAsset: 'assets/images/christ_pantocrator.jpg',
        periodIcon: Icons.wb_sunny_outlined,
        skyGlowColorsDark: const [
          Color(0xFF16274B),
          Color(0xFF0E1830),
          Color(0xFF0A1020),
        ],
        skyGlowColorsLight: const [
          Color(0xFFF4F6FA),
          Color(0xFFF7F5F0),
          Color(0xFFF3F0E9),
        ],
        isNightSky: false,
      );
    } else if (h >= 17 && h < 19) {
      return SkyAtmosphere(
        greeting: withName('مساء السلام والبركة'),
        agpeyaHourId: 'vespers',
        agpeyaHourName: 'صلاة الغروب',
        ctaLabel: 'ابدأ صلاة الغروب',
        heroImageAsset: 'assets/images/christ_calming_storm.jpg',
        periodIcon: Icons.nights_stay_outlined,
        skyGlowColorsDark: const [
          Color(0xFF18254A),
          Color(0xFF0E162E),
          Color(0xFF090F1E),
        ],
        skyGlowColorsLight: const [
          Color(0xFFF4EFE7),
          Color(0xFFF7F5F0),
          Color(0xFFEEF1F7),
        ],
        isNightSky: true,
      );
    } else {
      final isCompline = h >= 19 && h < 23;
      return SkyAtmosphere(
        greeting: withName(isCompline ? 'مساء السلام والبركة' : 'سلام الليل وهدوؤه'),
        agpeyaHourId: isCompline ? 'compline' : 'midnight',
        agpeyaHourName: isCompline ? 'صلاة النوم' : 'صلاة نصف الليل',
        ctaLabel: isCompline ? 'ابدأ صلاة النوم' : 'ابدأ صلاة نصف الليل',
        heroImageAsset: 'assets/images/christ_resurrection.jpg',
        periodIcon: Icons.bedtime_outlined,
        skyGlowColorsDark: const [
          Color(0xFF142144),
          Color(0xFF0C142B),
          Color(0xFF080D1B),
        ],
        skyGlowColorsLight: const [
          Color(0xFFECEFF6),
          Color(0xFFF7F5F0),
          Color(0xFFF4F2EC),
        ],
        isNightSky: true,
      );
    }
  }
}

/// Converts ASCII digits to Eastern Arabic numerals for cohesive Arabic typography.
String toArabicDigits(String input) {
  const map = {
    '0': '٠',
    '1': '١',
    '2': '٢',
    '3': '٣',
    '4': '٤',
    '5': '٥',
    '6': '٦',
    '7': '٧',
    '8': '٨',
    '9': '٩',
  };
  final buf = StringBuffer();
  for (final ch in input.split('')) {
    buf.write(map[ch] ?? ch);
  }
  return buf.toString();
}

/// Luminous custom-painted animated circular progress ring («٢/٢ قانوني»).
class AnimatedProgressRing extends StatelessWidget {
  final int completed;
  final int total;
  final double size;
  final VoidCallback? onTap;
  final String label;

  const AnimatedProgressRing({
    super.key,
    required this.completed,
    required this.total,
    this.size = 84,
    this.onTap,
    this.label = 'قانوني',
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final safeTotal = total <= 0 ? 1 : total;
    final targetProgress = (completed / safeTotal).clamp(0.0, 1.0);
    final isComplete = targetProgress >= 1.0;

    return GestureDetector(
      onTap: onTap == null
          ? null
          : () {
              HapticFeedback.lightImpact();
              onTap!();
            },
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: targetProgress),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, animatedValue, _) {
          return Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: p.gold.withValues(alpha: isComplete ? 0.28 : 0.14),
                  blurRadius: isComplete ? 22 : 14,
                  spreadRadius: isComplete ? 1 : 0,
                ),
              ],
            ),
            child: CustomPaint(
              painter: _ProgressRingPainter(
                progress: animatedValue,
                trackColor: Colors.white.withValues(alpha: p.isDark ? 0.14 : 0.22),
                goldStart: const Color(0xFFF6DF9E),
                goldEnd: const Color(0xFFD6A84D),
                strokeWidth: 4.8,
              ),
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(size * 0.13),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          toArabicDigits('$completed/$safeTotal'),
                          style: AppTypography.ui(
                            fontSize: size * 0.235,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFF9F4E8),
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          label,
                          style: AppTypography.ui(
                            fontSize: size * 0.145,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFFC8D3EA),
                            height: 1.15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color goldStart;
  final Color goldEnd;
  final double strokeWidth;

  const _ProgressRingPainter({
    required this.progress,
    required this.trackColor,
    required this.goldStart,
    required this.goldEnd,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - strokeWidth) / 2;

    // Subtle interior sapphire glass fill
    final fillPaint = Paint()
      ..color = const Color(0xFF0E1832).withValues(alpha: 0.72)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius - strokeWidth * 0.4, fillPaint);

    // Track ring
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0.001) return;

    final sweepAngle = 2 * math.pi * progress;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final activePaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: -math.pi / 2 + 2 * math.pi,
        colors: [goldEnd, goldStart, goldEnd],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, -math.pi / 2, sweepAngle, false, activePaint);

    // Soft glowing bead at progress tip
    final tipAngle = -math.pi / 2 + sweepAngle;
    final tipOffset = Offset(
      center.dx + radius * math.cos(tipAngle),
      center.dy + radius * math.sin(tipAngle),
    );
    canvas.drawCircle(
      tipOffset,
      strokeWidth * 0.62,
      Paint()..color = const Color(0xFFFFF2C8).withValues(alpha: 0.9),
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.trackColor != trackColor;
}

/// Smooth staggered fade + upward slide animation driven by a shared parent controller.
class StaggeredReveal extends StatelessWidget {
  final AnimationController controller;
  final int index;
  final int totalItems;
  final Widget child;
  final double slideOffsetY;

  const StaggeredReveal({
    super.key,
    required this.controller,
    required this.index,
    this.totalItems = 8,
    required this.child,
    this.slideOffsetY = 0.06,
  });

  @override
  Widget build(BuildContext context) {
    final step = 0.52 / math.max(1, totalItems);
    final start = (index * step).clamp(0.0, 0.58);
    final end = (start + 0.42).clamp(start + 0.1, 1.0);
    final curve = CurvedAnimation(
      parent: controller,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );

    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset(0, slideOffsetY),
          end: Offset.zero,
        ).animate(curve),
        child: child,
      ),
    );
  }
}

/// Subtle starlight / golden dust painter for the Midnight Royal Sapphire sky backdrop.
class SapphireStarlightPainter extends CustomPainter {
  final double scrollOffset;
  final bool isDark;

  const SapphireStarlightPainter({
    required this.scrollOffset,
    required this.isDark,
  });

  static const _stars = [
    (0.10, 0.08, 1.4, 0.30),
    (0.24, 0.16, 1.0, 0.22),
    (0.41, 0.06, 1.6, 0.34),
    (0.68, 0.11, 1.2, 0.25),
    (0.84, 0.07, 1.8, 0.36),
    (0.92, 0.22, 1.1, 0.20),
    (0.16, 0.31, 1.2, 0.22),
    (0.76, 0.28, 1.4, 0.26),
    (0.54, 0.19, 1.0, 0.20),
    (0.32, 0.25, 1.3, 0.24),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (!isDark) return;
    final parallaxShift = (scrollOffset * 0.18).clamp(-40.0, 90.0);
    final paint = Paint()..style = PaintingStyle.fill;
    for (final (sx, sy, radius, alpha) in _stars) {
      final y = (sy * size.height) - parallaxShift;
      if (y < -10 || y > size.height) continue;
      paint.color = const Color(0xFFF6E3AE).withValues(alpha: alpha);
      canvas.drawCircle(Offset(sx * size.width, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant SapphireStarlightPainter oldDelegate) =>
      (oldDelegate.scrollOffset - scrollOffset).abs() > 0.5 ||
      oldDelegate.isDark != isDark;
}
