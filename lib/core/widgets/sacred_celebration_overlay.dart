import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/storage_service.dart';
import '../theme/app_palette.dart';
import 'coptic_cross.dart';

/// Breathtaking Neo-Coptic Sacred Blessing Overlay shown when the user completes
/// a prayer, Bible reading, quiet time, prayer rope cycle, or daily spiritual rule item.
/// Features:
/// - 60fps CustomPaint golden incense radiance burst, concentric halo waves & rising sparkles
/// - Unified Midnight Royal Sapphire & Champagne Gold illuminated glass blessing card
/// - Rotating warm Egyptian & Scriptural encouragements + user's first name when available
/// - Tap-anywhere to dismiss early OR smooth self-dismiss via AnimationController (zero leaked timers)
class SacredCelebrationOverlay {
  static OverlayEntry? _activeEntry;
  static int _blessingCursor = 0;

  static const List<({String verse, String encouragement})> _blessings = [
    (
      verse: '«لِتَسْتَقِمْ صَلاَتِي كَالْبَخُورِ قُدَّامَكَ»',
      encouragement: 'السما بتفرح بكل دقيقة بتقفها قدام ربنا ✨',
    ),
    (
      verse: '«طَلْبَةُ الْبَارِّ تَقْتَدِرُ كَثِيراً فِي فِعْلِهَا»',
      encouragement: 'ربنا سمع صوتك وكتب صلاتك في سفر الحياة 🤍',
    ),
    (
      verse: '«أَمَّا مُنْتَظِرُو الرَّبِّ فَيُجَدِّدُونَ قُوَّةً»',
      encouragement: 'خطوة جديدة قريبة من قلب المسيح.. ربنا يقوّيك! 🌟',
    ),
    (
      verse: '«سَلاَماً أَتْرُكُ لَكُمْ، سَلاَمِي أُعْطِيكُمْ»',
      encouragement: 'سلام الله اللي يفوق كل عقل يملا قلبك ويومك 🕊️',
    ),
    (
      verse: '«اِقْتَرِبُوا إِلَى اللهِ فَيَقْتَرِبَ إِلَيْكُمْ»',
      encouragement: 'لحظاتك مع ربنا هي أجمل وأبرك لحظات يومك ☦️',
    ),
    (
      verse: '«قَرِيبٌ هُوَ الرَّبُّ لِكُلِّ الَّذِينَ يَدْعُونَهُ»',
      encouragement: 'أمانتك في القليل بتفتحلك أبواب نعمة وبركة كبيرة ✨',
    ),
    (
      verse: '«سِرَاجٌ لِرِجْلِي كَلاَمُكَ وَنُورٌ لِسَبِيلِي»',
      encouragement: 'كلمة ربنا بتنور طريقك وتحفظك طول اليوم 💛',
    ),
    (
      verse: '«بَارِكِي يَا نَفْسِي الرَّبَّ وَلاَ تَنْسَيْ كُلَّ حَسَنَاتِهِ»',
      encouragement: 'قلبك النهاردة مليان نعمة وشكر.. استمر يا بطل! 👑',
    ),
  ];

  static void dismiss() {
    final existing = _activeEntry;
    _activeEntry = null;
    if (existing != null && existing.mounted) {
      existing.remove();
    }
  }

  static void show(
    BuildContext context, {
    String title = 'الرب يتقبل صلاتك ☦',
    String? subtitle,
    String? verse,
    IconData? badgeIcon,
    bool isGrandMilestone = false,
  }) {
    if (isGrandMilestone) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.mediumImpact();
    }
    dismiss();

    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    final blessing = _blessings[_blessingCursor % _blessings.length];
    _blessingCursor++;

    String? firstName;
    try {
      final storage = StorageService();
      if (storage.hasCustomUserName()) {
        final raw = storage.getUserName().trim();
        if (raw.isNotEmpty) {
          firstName = raw.split(RegExp(r'\s+')).first;
        }
      }
    } catch (_) {}

    final resolvedVerse = verse ?? blessing.verse;
    final resolvedEncouragement = firstName != null
        ? 'يا $firstName، ${blessing.encouragement}'
        : blessing.encouragement;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _CelebrationOverlayWidget(
        title: title,
        subtitle: subtitle,
        verse: resolvedVerse,
        encouragement: resolvedEncouragement,
        badgeIcon: badgeIcon,
        isGrandMilestone: isGrandMilestone,
        onComplete: () {
          if (_activeEntry == entry) {
            _activeEntry = null;
          }
          if (entry.mounted) {
            entry.remove();
          }
        },
      ),
    );

    _activeEntry = entry;
    overlay.insert(entry);
  }
}

class _CelebrationOverlayWidget extends StatefulWidget {
  final String title;
  final String? subtitle;
  final String verse;
  final String encouragement;
  final IconData? badgeIcon;
  final bool isGrandMilestone;
  final VoidCallback onComplete;

  const _CelebrationOverlayWidget({
    required this.title,
    this.subtitle,
    required this.verse,
    required this.encouragement,
    this.badgeIcon,
    required this.isGrandMilestone,
    required this.onComplete,
  });

  @override
  State<_CelebrationOverlayWidget> createState() =>
      _CelebrationOverlayWidgetState();
}

class _CelebrationOverlayWidgetState extends State<_CelebrationOverlayWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.isGrandMilestone ? 2750 : 2350),
    );
    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete();
      }
    });
    _ctrl.forward();

    _fade = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 16,
      ),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 66),
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.0)
            .chain(CurveTween(curve: Curves.easeInCubic)),
        weight: 18,
      ),
    ]).animate(_ctrl);

    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.80, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 22,
      ),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 78),
    ]).animate(_ctrl);

    _slide = TweenSequence<Offset>([
      TweenSequenceItem(
        tween: Tween(begin: const Offset(0, 0.08), end: Offset.zero)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 22,
      ),
      TweenSequenceItem(tween: ConstantTween(Offset.zero), weight: 78),
    ]).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Material(
      type: MaterialType.transparency,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: widget.onComplete,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Soft atmospheric dim + golden radiance burst behind card
            FadeTransition(
              opacity: _fade,
              child: Container(
                color: const Color(0xFF060B18).withValues(alpha: p.isDark ? 0.42 : 0.22),
              ),
            ),

            // Center Illuminated Neo-Coptic Blessing Card
            Center(
              child: FadeTransition(
                opacity: _fade,
                child: SlideTransition(
                  position: _slide,
                  child: ScaleTransition(
                    scale: _scale,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 325),
                        child: Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            // 60fps Radiance Burst & Rising Incense Sparks
                            Positioned.fill(
                              top: -44,
                              bottom: -44,
                              left: -44,
                              right: -44,
                              child: IgnorePointer(
                                child: AnimatedBuilder(
                                  animation: _ctrl,
                                  builder: (_, _) => CustomPaint(
                                    painter: _SacredRadiancePainter(
                                      progress: _ctrl.value,
                                      gold: const Color(0xFFEAC774),
                                      isGrand: widget.isGrandMilestone,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            ClipRRect(
                              borderRadius: BorderRadius.circular(28),
                              child: BackdropFilter(
                                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                                child: AnimatedBuilder(
                                  animation: _ctrl,
                                  builder: (_, child) {
                                    final shimmer = (_ctrl.value * 2.2) - 0.6;
                                    return Container(
                                      padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topRight,
                                          end: Alignment.bottomLeft,
                                          colors: p.isDark
                                              ? [
                                                  const Color(0xFF1F315D).withValues(alpha: 0.96),
                                                  const Color(0xFF131D34).withValues(alpha: 0.97),
                                                  const Color(0xFF0A1020).withValues(alpha: 0.98),
                                                ]
                                              : [
                                                  const Color(0xFFFFFDF8).withValues(alpha: 0.97),
                                                  const Color(0xFFF6EFE0).withValues(alpha: 0.98),
                                                ],
                                        ),
                                        borderRadius: BorderRadius.circular(28),
                                        border: Border.all(
                                          color: const Color(0xFFEAC774)
                                              .withValues(alpha: widget.isGrandMilestone ? 0.85 : 0.62),
                                          width: widget.isGrandMilestone ? 1.8 : 1.35,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFFEAC774)
                                                .withValues(alpha: 0.24 + 0.10 * math.sin(shimmer * math.pi).abs()),
                                            blurRadius: 34,
                                            spreadRadius: 2,
                                          ),
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.35),
                                            blurRadius: 24,
                                            offset: const Offset(0, 10),
                                          ),
                                        ],
                                      ),
                                      child: child,
                                    );
                                  },
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // Illuminated Rotating Coptic Halo Medallion
                                      SizedBox(
                                        width: 84,
                                        height: 84,
                                        child: AnimatedBuilder(
                                          animation: _ctrl,
                                          builder: (_, child) {
                                            final angle = _ctrl.value * math.pi * 1.4;
                                            final pulse = 0.5 + 0.5 * math.sin(_ctrl.value * math.pi * 3);
                                            return Stack(
                                              alignment: Alignment.center,
                                              children: [
                                                Transform.rotate(
                                                  angle: angle,
                                                  child: CustomPaint(
                                                    size: const Size(84, 84),
                                                    painter: _BlessingOrbitPainter(
                                                      gold: const Color(0xFFEAC774),
                                                      alpha: 0.45 + 0.45 * pulse,
                                                    ),
                                                  ),
                                                ),
                                                Container(
                                                  width: 60,
                                                  height: 60,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    gradient: const LinearGradient(
                                                      begin: Alignment.topLeft,
                                                      end: Alignment.bottomRight,
                                                      colors: [
                                                        Color(0xFFF6DC97),
                                                        Color(0xFFD6A84C),
                                                      ],
                                                    ),
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: const Color(0xFFEAC774)
                                                            .withValues(alpha: 0.48),
                                                        blurRadius: 18,
                                                      ),
                                                    ],
                                                  ),
                                                  child: child,
                                                ),
                                              ],
                                            );
                                          },
                                          child: Center(
                                            child: widget.badgeIcon != null
                                                ? Icon(
                                                    widget.badgeIcon,
                                                    size: 28,
                                                    color: const Color(0xFF0A1020),
                                                  )
                                                : const CopticCross(
                                                    size: 28,
                                                    color: Color(0xFF0A1020),
                                                  ),
                                          ),
                                        ),
                                      ),

                                      const SizedBox(height: 12),

                                      // Context Badge Pill (which prayer/habit was just completed)
                                      if (widget.subtitle != null &&
                                          widget.subtitle!.trim().isNotEmpty) ...[
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFEAC774)
                                                .withValues(alpha: p.isDark ? 0.16 : 0.22),
                                            borderRadius: BorderRadius.circular(20),
                                            border: Border.all(
                                              color: const Color(0xFFEAC774)
                                                  .withValues(alpha: 0.45),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.check_circle_rounded,
                                                size: 13.5,
                                                color: Color(0xFFEAC774),
                                              ),
                                              const SizedBox(width: 5),
                                              Flexible(
                                                child: Text(
                                                  widget.subtitle!,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: GoogleFonts.cairo(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.bold,
                                                    color: p.isDark
                                                        ? const Color(0xFFF6DC97)
                                                        : const Color(0xFF8C6418),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 9),
                                      ],

                                      // Sacred Title
                                      Text(
                                        widget.title,
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.amiri(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                          height: 1.25,
                                          color: p.ink,
                                        ),
                                      ),

                                      const SizedBox(height: 8),

                                      // Short Illuminated Scripture Verse
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: p.isDark
                                              ? const Color(0xFF0B1326).withValues(alpha: 0.65)
                                              : Colors.white.withValues(alpha: 0.72),
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(
                                            color: const Color(0xFFEAC774)
                                                .withValues(alpha: 0.25),
                                          ),
                                        ),
                                        child: Text(
                                          widget.verse,
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.amiri(
                                            fontSize: 16.5,
                                            fontWeight: FontWeight.bold,
                                            height: 1.55,
                                            color: p.isDark
                                                ? const Color(0xFFF4D98E)
                                                : const Color(0xFF8F651A),
                                          ),
                                        ),
                                      ),

                                      const SizedBox(height: 8),

                                      // Warm Personalized Egyptian Encouragement
                                      Text(
                                        widget.encouragement,
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.cairo(
                                          fontSize: 12,
                                          height: 1.45,
                                          fontWeight: FontWeight.w600,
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
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BlessingOrbitPainter extends CustomPainter {
  final Color gold;
  final double alpha;
  const _BlessingOrbitPainter({required this.gold, required this.alpha});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = gold.withValues(alpha: alpha);

    const count = 8;
    const sweep = (2 * math.pi / count) * 0.48;
    for (int i = 0; i < count; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        i * (2 * math.pi / count),
        sweep,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BlessingOrbitPainter old) => old.alpha != alpha;
}

class _SacredRadiancePainter extends CustomPainter {
  final double progress;
  final Color gold;
  final bool isGrand;

  const _SacredRadiancePainter({
    required this.progress,
    required this.gold,
    required this.isGrand,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) * 0.52;

    // 1. Two expanding golden blessing ripples
    for (int r = 0; r < 2; r++) {
      final t = ((progress * 1.45) - r * 0.18).clamp(0.0, 1.0);
      if (t <= 0 || t >= 1) continue;
      final ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (1 - t) * (isGrand ? 3.0 : 2.0)
        ..color = gold.withValues(alpha: (1 - t) * 0.55);
      canvas.drawCircle(center, maxR * (0.35 + t * 0.65), ringPaint);
    }

    // 2. 18 radiating luminous stardust sparkles rising gracefully
    final sparkPaint = Paint()..style = PaintingStyle.fill;
    final count = isGrand ? 24 : 16;
    for (int i = 0; i < count; i++) {
      final angle = (2 * math.pi * i / count) + (progress * 0.45);
      final burst = Curves.easeOutCubic.transform(progress.clamp(0.0, 0.72) / 0.72);
      final dist = maxR * (0.42 + burst * (0.42 + (i % 3) * 0.08));
      final riseY = -progress * (18 + (i % 4) * 7);
      final pos = Offset(
        center.dx + math.cos(angle) * dist,
        center.dy + math.sin(angle) * dist + riseY,
      );
      final fade = (1.0 - progress).clamp(0.0, 1.0);
      final twinkle = 0.55 + 0.45 * math.sin(progress * 10 + i);
      sparkPaint.color = (i.isEven ? const Color(0xFFFFF4D6) : gold)
          .withValues(alpha: fade * twinkle * 0.85);
      canvas.drawCircle(pos, 1.8 + (i % 3) * 0.85, sparkPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SacredRadiancePainter old) =>
      old.progress != progress;
}
