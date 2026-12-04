import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import '../theme/app_palette.dart';
import '../theme/app_typography.dart';

/// Calm, reverent Lottie celebration overlay shown briefly when the user
/// completes a prayer, Bible reading chapter, or daily spiritual rule item.
/// Self-dismisses via its AnimationController lifecycle (zero leaked timers).
class SacredCelebrationOverlay {
  static OverlayEntry? _activeEntry;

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
  }) {
    HapticFeedback.mediumImpact();
    dismiss();

    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _CelebrationOverlayWidget(
        title: title,
        subtitle: subtitle,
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
  final VoidCallback onComplete;

  const _CelebrationOverlayWidget({
    required this.title,
    this.subtitle,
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

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1750),
    );
    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete();
      }
    });
    _ctrl.forward();

    _fade = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.0).chain(CurveTween(curve: Curves.easeOut)),
        weight: 18,
      ),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 62),
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.0).chain(CurveTween(curve: Curves.easeIn)),
        weight: 20,
      ),
    ]).animate(_ctrl);

    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.86, end: 1.0).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 24,
      ),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 76),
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
    return IgnorePointer(
      child: Center(
        child: FadeTransition(
          opacity: _fade,
          child: ScaleTransition(
            scale: _scale,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 260),
                  padding: const EdgeInsets.fromLTRB(22, 16, 22, 18),
                  decoration: BoxDecoration(
                    color: (p.isDark ? const Color(0xFF101A32) : p.surface)
                        .withValues(alpha: 0.90),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: p.gold.withValues(alpha: 0.52),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: p.gold.withValues(alpha: 0.22),
                        blurRadius: 28,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 92,
                        height: 92,
                        child: Lottie.asset(
                          'assets/animations/prayer_complete_glow.json',
                          repeat: false,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => Icon(
                            Icons.check_circle_rounded,
                            color: p.gold,
                            size: 56,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.title,
                        textAlign: TextAlign.center,
                        style: AppTypography.sacred(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                        ),
                      ),
                      if (widget.subtitle != null && widget.subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          widget.subtitle!,
                          textAlign: TextAlign.center,
                          style: AppTypography.ui(
                            fontSize: 12,
                            color: p.inkSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
