import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_colors.dart';

/// Custom Glowing Coptic Lamp / Cross Vector Loader replacing static spinners
class SacredCopticLoader extends StatelessWidget {
  final String message;

  const SacredCopticLoader({
    super.key,
    this.message = 'جاري التحميل بنعمة الله...',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              // Pulsing golden halo
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.primaryGold.withValues(alpha: 0.35),
                      Colors.transparent,
                    ],
                  ),
                ),
              )
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .scale(
                    begin: const Offset(0.85, 0.85),
                    end: const Offset(1.3, 1.3),
                    duration: 1200.ms,
                  ),

              // Glowing Coptic Sanctuary Icon
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.sacredBurgundy.withValues(alpha: 0.45),
                  border: Border.all(color: AppColors.primaryGold, width: 1.5),
                ),
                child: const Icon(
                  Icons.church_rounded,
                  color: AppColors.primaryGold,
                  size: 28,
                ),
              )
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .shimmer(duration: 1600.ms, color: AppColors.primaryGoldLight),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: GoogleFonts.cairo(
              fontSize: 13,
              color: AppColors.primaryGoldLight,
              fontWeight: FontWeight.w600,
            ),
          )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .fade(begin: 0.5, end: 1.0, duration: 900.ms),
        ],
      ),
    );
  }
}

/// Tactile Spring Scale Button with Haptic Feedback
class SacredScaleButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const SacredScaleButton({
    super.key,
    required this.child,
    required this.onTap,
  });

  @override
  State<SacredScaleButton> createState() => _SacredScaleButtonState();
}

class _SacredScaleButtonState extends State<SacredScaleButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        HapticFeedback.lightImpact();
        setState(() => _pressed = true);
      },
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Global App-Wide RTL-Aware Cinematic Page Transitions Builder:
/// Applied via `ThemeData.pageTransitionsTheme` so EVERY route across Orthodoxia
/// glides with refined parallax depth, gentle scale settle, and zero abrupt jumps.
class SacredCopticPageTransitionsBuilder extends PageTransitionsBuilder {
  const SacredCopticPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.maybeOf(context)?.disableAnimations == true) {
      return child;
    }
    final isRtl = Directionality.maybeOf(context) == TextDirection.rtl;
    final enterCurve = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final exitCurve = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    final beginOffset = isRtl ? const Offset(-0.075, 0.0) : const Offset(0.075, 0.0);
    final exitOffset = isRtl ? const Offset(0.035, 0.0) : const Offset(-0.035, 0.0);

    return SlideTransition(
      position: Tween<Offset>(begin: Offset.zero, end: exitOffset).animate(exitCurve),
      child: ScaleTransition(
        scale: Tween<double>(begin: 1.0, end: 0.978).animate(exitCurve),
        child: FadeTransition(
          opacity: Tween<double>(begin: 0.0, end: 1.0).animate(enterCurve),
          child: SlideTransition(
            position: Tween<Offset>(begin: beginOffset, end: Offset.zero).animate(enterCurve),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.982, end: 1.0).animate(enterCurve),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Silky Animated Tab Stage that preserves every tab's state (like IndexedStack)
/// while gracefully cross-fading & subtly gliding the newly activated tab into focus.
class SacredAnimatedTabStage extends StatelessWidget {
  final int currentIndex;
  final List<Widget> children;

  const SacredAnimatedTabStage({
    super.key,
    required this.currentIndex,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations == true;
    final dur = reduceMotion ? Duration.zero : const Duration(milliseconds: 240);

    return Stack(
      fit: StackFit.expand,
      children: List.generate(children.length, (i) {
        final active = i == currentIndex;
        return IgnorePointer(
          ignoring: !active,
          child: TickerMode(
            enabled: active,
            child: AnimatedOpacity(
              opacity: active ? 1.0 : 0.0,
              duration: dur,
              curve: Curves.easeOutCubic,
              child: AnimatedScale(
                scale: active ? 1.0 : 0.985,
                duration: dur,
                curve: Curves.easeOutCubic,
                child: Offstage(
                  offstage: !active,
                  child: children[i],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// Crisp, test-safe one-shot staggered entrance animation for cards & search results.
/// Uses a bounded single-pass TweenAnimationBuilder (no infinite tickers) so scroll
/// performance stays locked at 60fps and widget tests settle cleanly.
class SacredStaggerReveal extends StatelessWidget {
  final int index;
  final Widget child;
  final double slideY;

  const SacredStaggerReveal({
    super.key,
    required this.index,
    required this.child,
    this.slideY = 14,
  });

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeOf(context)?.disableAnimations == true) {
      return child;
    }
    final clampedIdx = index.clamp(0, 8);
    final totalMs = 260 + (clampedIdx * 42);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: totalMs),
      curve: Curves.easeOutCubic,
      builder: (context, t, inner) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, slideY * (1.0 - t)),
            child: inner,
          ),
        );
      },
      child: child,
    );
  }
}

/// Smooth Fade + Slide Page Route for Liturgical Screens
Route<T> sacredRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 340),
    reverseTransitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return const SacredCopticPageTransitionsBuilder()
          .buildTransitions(
            ModalRoute.of(context) as PageRoute<T>? ??
                MaterialPageRoute<T>(builder: (_) => page),
            context,
            animation,
            secondaryAnimation,
            child,
          );
    },
  );
}
