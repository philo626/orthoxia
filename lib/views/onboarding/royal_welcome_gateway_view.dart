import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sapphire_home_widgets.dart';
import 'auth_view.dart';

/// Concept #2 («بوابة الهوية والأدوار» — Illuminated Role Gateway):
/// Full-bleed Midnight Royal Sapphire & Burnished Gold Pre-Login Brand Identity Screen
/// with ZERO forced video — rich 60fps GPU motion, interactive app introduction ticker,
/// and dual illuminated Role Gateway cards (Congregation/Servants vs. Dedicated Priest Portal).
class RoyalWelcomeGatewayView extends StatefulWidget {
  const RoyalWelcomeGatewayView({super.key});

  @override
  State<RoyalWelcomeGatewayView> createState() => _RoyalWelcomeGatewayViewState();
}

class _RoyalWelcomeGatewayViewState extends State<RoyalWelcomeGatewayView>
    with TickerProviderStateMixin {
  late final AnimationController _ambientCtrl;
  late final AnimationController _entranceCtrl;
  late final AnimationController _shimmerCtrl;
  late final PageController _introPageCtrl;
  Timer? _autoSlideTimer;
  int _introIdx = 0;
  String _selectedGateway = 'member'; // 'member' | 'priest'

  static const List<({IconData icon, String title, String desc})> _introHighlights = [
    (
      icon: Icons.church_rounded,
      title: 'كل الكنيسة في مكان واحد',
      desc: 'القداسات الثلاثة مرتّبة، الأجبية، التسبحة، البصخة، والسنكسار — بدون إنترنت.',
    ),
    (
      icon: Icons.auto_stories_rounded,
      title: '٧٣ سفراً بالتفاسير وخطط ذكية',
      desc: 'صمّم خطة قراءة الكتاب المقدس على مقاس وقتك واقرأها مع صحابك وأسرة الخدمة.',
    ),
    (
      icon: Icons.verified_user_rounded,
      title: 'أول تطبيق كنسي بحساب شخصي مشفّر',
      desc: 'نوتتك الروحية، خلوتك في ٥ دقايق، ووردك محفوظين معاك على أي موبايل بأمان AES-256.',
    ),
    (
      icon: Icons.favorite_rounded,
      title: 'بوابة خاصة لقدس الأب الكاهن',
      desc: 'تنظيم مواعيد الاعتراف بكود سري للأب، متابعة التداريب الروحية، وخصوصية تامة.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    )..repeat();

    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    )..forward();

    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat();

    _introPageCtrl = PageController();
    _autoSlideTimer = Timer.periodic(const Duration(milliseconds: 3800), (_) {
      if (!mounted || !_introPageCtrl.hasClients) return;
      final next = (_introIdx + 1) % _introHighlights.length;
      _introPageCtrl.animateToPage(
        next,
        duration: const Duration(milliseconds: 620),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _ambientCtrl.dispose();
    _entranceCtrl.dispose();
    _shimmerCtrl.dispose();
    _introPageCtrl.dispose();
    super.dispose();
  }

  void _openAuth({required String role, required bool isLogin}) {
    HapticFeedback.mediumImpact();
    Navigator.of(context).push(
      luxeRoute(AuthView(initialRole: role, initialIsLogin: isLogin)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final domeHeight = (media.size.height * 0.36).clamp(210.0, 320.0);

    return Scaffold(
      backgroundColor: const Color(0xFF0A1020),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 0. Unified Signature Royal Sapphire Blue Base (exact match to SplashView & AuthView)
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.35),
                radius: 1.15,
                colors: [
                  Color(0xFF1F315D),
                  Color(0xFF142142),
                  Color(0xFF111C38),
                  Color(0xFF0A1020),
                ],
                stops: [0.0, 0.35, 0.68, 1.0],
              ),
            ),
          ),

          // 1. Top Luminous Breathing Neo-Coptic Cathedral Dome fading seamlessly into Royal Sapphire Blue
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: domeHeight,
            child: AnimatedBuilder(
              animation: _ambientCtrl,
              builder: (_, child) {
                final breath = 1.03 + 0.05 * math.sin(_ambientCtrl.value * 2 * math.pi);
                return Transform.scale(
                  scale: breath,
                  alignment: Alignment.topCenter,
                  child: child,
                );
              },
              child: Image.asset(
                'assets/images/home_cathedral_dome.jpg',
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
              ),
            ),
          ),

          // 2. Seamless Royal Sapphire Blue Gradient Fade over Dome (matching AuthView)
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.24, 0.42, 1.0],
                colors: [
                  const Color(0xFF16274D).withValues(alpha: 0.44),
                  const Color(0xFF142142).withValues(alpha: 0.72),
                  const Color(0xFF111C38).withValues(alpha: 0.96),
                  const Color(0xFF0A1020),
                ],
              ),
            ),
          ),

          // 3. Soft Golden Light Beams + Rising Incense Dust Motes (60fps GPU)
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _ambientCtrl,
              builder: (_, _) => CustomPaint(
                painter: _GatewayLightPainter(progress: _ambientCtrl.value),
                size: Size.infinite,
              ),
            ),
          ),

          // 4. Scroll-safe Content Column
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: media.size.height - media.padding.top - media.padding.bottom - 36,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // A. Royal Brand Medallion + Heavy Authoritative Wordmark «أرثوذكسيا»
                    StaggeredReveal(
                      controller: _entranceCtrl,
                      index: 0,
                      child: Column(
                        children: [
                          SizedBox(height: domeHeight * 0.22),
                          AnimatedBuilder(
                            animation: _ambientCtrl,
                            builder: (_, child) {
                              final angle = _ambientCtrl.value * 2 * math.pi;
                              final pulse = 0.5 + 0.5 * math.sin(angle * 2);
                              final floatY = math.sin(angle * 2) * 3.5;
                              return Transform.translate(
                                offset: Offset(0, floatY),
                                child: SizedBox(
                                  width: 88,
                                  height: 88,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Transform.rotate(
                                        angle: angle,
                                        child: CustomPaint(
                                          size: const Size(88, 88),
                                          painter: _HaloOrbitPainter(
                                            opacity: 0.42 + pulse * 0.35,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        width: 72,
                                        height: 72,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: const Color(0xFF0A142A)
                                              .withValues(alpha: 0.88),
                                          border: Border.all(
                                            color: const Color(0xFFEAC774)
                                                .withValues(alpha: 0.88),
                                            width: 1.6,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: const Color(0xFFEAC774)
                                                  .withValues(
                                                      alpha: 0.28 + pulse * 0.26),
                                              blurRadius: 28,
                                              spreadRadius: 4,
                                            ),
                                          ],
                                        ),
                                        child: child,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                            child: const Center(
                              child: CopticCross(size: 35, color: Color(0xFFF3D591)),
                            ),
                          ),
                          const SizedBox(height: 10),
                          ShaderMask(
                            shaderCallback: (bounds) => const LinearGradient(
                              colors: [
                                Color(0xFFFFF4D6),
                                Color(0xFFEAC774),
                                Color(0xFFFFF4D6),
                              ],
                            ).createShader(bounds),
                            child: Text(
                              'أرثوذكسيا',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.amiri(
                                fontSize: 44,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                height: 1.05,
                                shadows: [
                                  Shadow(
                                    color: const Color(0xFFEAC774).withValues(alpha: 0.45),
                                    blurRadius: 18,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 4.5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAC774).withValues(alpha: 0.13),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFFEAC774).withValues(alpha: 0.36),
                              ),
                            ),
                            child: Text(
                              'التطبيق الكنسي الأول بحساب شخصي متكامل',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.ibmPlexSansArabic(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFFF4D98E),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // B. Interactive Auto-Gliding App Introduction Carousel («إيه هو أرثوذكسيا؟»)
                    StaggeredReveal(
                      controller: _entranceCtrl,
                      index: 1,
                      child: Column(
                        children: [
                          SizedBox(
                            height: 102,
                            child: PageView.builder(
                              controller: _introPageCtrl,
                              itemCount: _introHighlights.length,
                              onPageChanged: (i) => setState(() => _introIdx = i),
                              itemBuilder: (_, idx) {
                                final item = _introHighlights[idx];
                                return Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 2),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(18),
                                    child: BackdropFilter(
                                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 12),
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topRight,
                                            end: Alignment.bottomLeft,
                                            colors: [
                                              const Color(0xFF1A2A4F).withValues(alpha: 0.78),
                                              const Color(0xFF111C38).withValues(alpha: 0.88),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(18),
                                          border: Border.all(
                                            color: const Color(0xFF334B7A).withValues(alpha: 0.85),
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 42,
                                              height: 42,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFEAC774)
                                                    .withValues(alpha: 0.16),
                                                borderRadius: BorderRadius.circular(13),
                                              ),
                                              child: Icon(item.icon,
                                                  color: const Color(0xFFF3D591), size: 22),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    item.title,
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: GoogleFonts.ibmPlexSansArabic(
                                                      fontSize: 13,
                                                      fontWeight: FontWeight.bold,
                                                      color: const Color(0xFFFFF8EC),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    item.desc,
                                                    maxLines: 2,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: GoogleFonts.ibmPlexSansArabic(
                                                      fontSize: 11,
                                                      height: 1.38,
                                                      color: const Color(0xFFB8C5DF),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(_introHighlights.length, (i) {
                              final active = i == _introIdx;
                              return GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  _introPageCtrl.animateToPage(
                                    i,
                                    duration: const Duration(milliseconds: 420),
                                    curve: Curves.easeOutCubic,
                                  );
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 260),
                                    width: active ? 22 : 7,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: active
                                          ? const Color(0xFFEAC774)
                                          : Colors.white.withValues(alpha: 0.24),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // C. Dual Illuminated Role Gateway Cards (Concept #2 Signature!)
                    StaggeredReveal(
                      controller: _entranceCtrl,
                      index: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'اختر بوابتك للدخول:',
                            style: GoogleFonts.ibmPlexSansArabic(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFC9D5EA),
                            ),
                          ),
                          const SizedBox(height: 9),
                          _buildRoleGatewayCard(
                            selected: _selectedGateway == 'member',
                            icon: Icons.groups_rounded,
                            title: 'حساب الشعب والخدام',
                            subtitle: 'القداسات، الأجبية، الكتاب المقدس، خطط الأصدقاء ومواعيد الاعتراف',
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedGateway = 'member');
                            },
                          ),
                          const SizedBox(height: 10),
                          _buildRoleGatewayCard(
                            selected: _selectedGateway == 'priest',
                            icon: Icons.verified_user_outlined,
                            title: 'بوابة قدس الأب الكاهن',
                            subtitle: 'إدارة الرعية ومواعيد الاعتراف بكود سري وخصوصية مشفّرة AES-256',
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedGateway = 'priest');
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    // D. Shimmering Royal Metallic Gold CTA + Sign In Link
                    StaggeredReveal(
                      controller: _entranceCtrl,
                      index: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AnimatedBuilder(
                            animation: _shimmerCtrl,
                            builder: (_, child) {
                              final sweep = (_shimmerCtrl.value * 2.4) - 0.7;
                              return PressScale(
                                onTap: () => _openAuth(
                                  role: _selectedGateway,
                                  isLogin: false,
                                ),
                                child: Container(
                                  height: 52,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    gradient: LinearGradient(
                                      begin: Alignment(sweep - 0.5, -1),
                                      end: Alignment(sweep + 0.5, 1),
                                      colors: const [
                                        Color(0xFFD6A84C),
                                        Color(0xFFF1D489),
                                        Color(0xFFE3BC63),
                                      ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFFEAC774).withValues(alpha: 0.36),
                                        blurRadius: 18,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: child,
                                ),
                              );
                            },
                            child: Text(
                              'إنشاء حساب جديد',
                              style: GoogleFonts.ibmPlexSansArabic(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF0A1020),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => _openAuth(
                              role: _selectedGateway,
                              isLogin: true,
                            ),
                            child: Text(
                              'لدي حساب بالفعل — تسجيل الدخول لحسابك',
                              style: GoogleFonts.ibmPlexSansArabic(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFFF3D591),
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
          ),
        ],
      ),
    );
  }

  Widget _buildRoleGatewayCard({
    required bool selected,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return PressScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: selected
                ? [
                    const Color(0xFF213462).withValues(alpha: 0.94),
                    const Color(0xFF162445).withValues(alpha: 0.96),
                  ]
                : [
                    const Color(0xFF172442).withValues(alpha: 0.86),
                    const Color(0xFF101930).withValues(alpha: 0.92),
                  ],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? const Color(0xFFEAC774)
                : const Color(0xFF2B3E69),
            width: selected ? 1.55 : 1.0,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: const Color(0xFFEAC774).withValues(alpha: 0.18),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFFEAC774).withValues(alpha: 0.22)
                    : Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                icon,
                color: selected ? const Color(0xFFF6DC97) : const Color(0xFFB8C5DF),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.ibmPlexSansArabic(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFFFF8EC),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.ibmPlexSansArabic(
                      fontSize: 11,
                      height: 1.38,
                      color: const Color(0xFFB8C5DF),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              selected ? Icons.check_circle_rounded : Icons.chevron_left_rounded,
              color: selected ? const Color(0xFFEAC774) : Colors.white38,
              size: 21,
            ),
          ],
        ),
      ),
    );
  }
}

class _HaloOrbitPainter extends CustomPainter {
  final double opacity;
  const _HaloOrbitPainter({required this.opacity});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFEAC774).withValues(alpha: opacity);

    const segments = 6;
    const sweep = (2 * math.pi / segments) * 0.56;
    for (int i = 0; i < segments; i++) {
      final start = i * (2 * math.pi / segments);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        sweep,
        false,
        arcPaint,
      );
    }

    final starPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = const Color(0xFFFFF4D6).withValues(alpha: opacity);
    canvas.drawCircle(Offset(center.dx + radius, center.dy), 2.2, starPaint);
    canvas.drawCircle(Offset(center.dx - radius, center.dy), 2.2, starPaint);
  }

  @override
  bool shouldRepaint(covariant _HaloOrbitPainter old) => old.opacity != opacity;
}

class _GatewayLightPainter extends CustomPainter {
  final double progress;
  _GatewayLightPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Soft cathedral volumetric golden light beams descending from the dome
    final sway = math.sin(progress * 2 * math.pi) * 26.0;
    final beamCenterX = size.width * 0.5;
    for (int b = -1; b <= 1; b++) {
      final topX = beamCenterX + b * 24.0;
      final bottomX = beamCenterX + b * 125.0 + sway;
      final path = Path()
        ..moveTo(topX - 18, 0)
        ..lineTo(topX + 18, 0)
        ..lineTo(bottomX + 75, size.height * 0.48)
        ..lineTo(bottomX - 75, size.height * 0.48)
        ..close();

      final beamAlpha = b == 0 ? 0.085 : 0.05;
      final beamPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFF6DC97).withValues(alpha: beamAlpha),
            const Color(0xFFEAC774).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.5));
      canvas.drawPath(path, beamPaint);
    }

    // 2. Rising golden incense motes
    final dotPaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 24; i++) {
      final sx = ((i * 71 + 17) % 100) / 100.0;
      final sy = ((i * 39 + 11) % 100) / 100.0;
      final y = (sy - progress * (0.25 + (i % 4) * 0.10)) % 1.0;
      final actualY = y < 0 ? y + 1.0 : y;
      final x = sx * size.width + math.sin(progress * 2 * math.pi + i) * 10.0;
      final twinkle = 0.25 + 0.55 * (0.5 + 0.5 * math.sin(progress * 6 * math.pi + i));
      dotPaint.color = const Color(0xFFF3D591).withValues(alpha: twinkle * 0.55);
      canvas.drawCircle(Offset(x, actualY * size.height * 0.54), 1.3 + (i % 3) * 0.45, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GatewayLightPainter old) => old.progress != progress;
}
