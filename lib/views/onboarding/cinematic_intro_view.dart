import 'dart:math' as math;
import 'dart:ui';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/widgets/coptic_cross.dart';

class _CinemaScene {
  final String imageAsset;
  final String badge;
  final String title;
  final String subtitle;
  final List<String> pills;
  final Alignment panStart;
  final Alignment panEnd;
  final int durationMs;

  const _CinemaScene({
    required this.imageAsset,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.pills,
    this.panStart = Alignment.topCenter,
    this.panEnd = Alignment.center,
    this.durationMs = 5800,
  });
}

/// Royal 60fps GPU-Accelerated Cinematic Intro Film («العرض السينمائي لفكرة أرثوذكسيا»):
/// - 6 choreographed scenes with smooth Ken Burns camera drift, floating golden incense
///   particles, rotating cathedral god-rays, and staggered spring-in glassmorphic cards
/// - Synchronized studio voiceover + cathedral ambient soundtrack (`assets/audio/intro_cinema.mp3`)
/// - Interactive segmented golden progress timeline: tap to skip/back, long-press to pause,
///   mute/unmute, replay anytime for live church & clergy presentations!
class CinematicIntroView extends StatefulWidget {
  /// Optional destination builder when launched on cold start (if null, pops back cleanly).
  final WidgetBuilder? nextBuilder;

  const CinematicIntroView({super.key, this.nextBuilder});

  static const String kSeenPrefKey = 'orthodoxia_cinema_intro_seen_v21';

  static Future<bool> hasBeenSeen() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(kSeenPrefKey) ?? false;
  }

  static Future<void> markSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kSeenPrefKey, true);
  }

  static const List<_CinemaScene> _scenes = [
    _CinemaScene(
      imageAsset: 'assets/images/christ_pantocrator.jpg',
      badge: 'أرثوذكسيا • رؤية كنسية رقمية متكاملة',
      title: 'الكنيسة القبطية الأرثوذكسية\nفي قلب يومك',
      subtitle:
          'تطبيق واحد يجمع الليتورجيا، الكتاب المقدس، كنوز الآباء، وخدمة الرعاية بروح كنسية أصيلة وتصميم عصري راقٍ.',
      pills: ['ليتورجيا حيّة ☦️', 'كتاب مقدس', 'رعاية وخدمة'],
      panStart: Alignment(0, -0.35),
      panEnd: Alignment(0, 0.05),
      durationMs: 6000,
    ),
    _CinemaScene(
      imageAsset: 'assets/images/home_liturgies_sanctuary.jpg',
      badge: 'الخولاجي والقداسات والطقوس',
      title: 'القداسات الثلاثة..\nمرتّبة بالمراحل والأدوار',
      subtitle:
          'الباسيلي والغريغوري والكيرلسي مع فصل واضح لأدوار الكاهن والشماس والشعب، والأجبية والتسبحة والبصخة والقطمارس والسنكسار.',
      pills: ['١٢ مناسبة موسمية', '٣٩ قسمة', 'شفيع كنيستك'],
      panStart: Alignment(-0.2, -0.2),
      panEnd: Alignment(0.2, 0.1),
      durationMs: 6200,
    ),
    _CinemaScene(
      imageAsset: 'assets/images/bible_cover.jpg',
      badge: 'كلمة الله وتراث الآباء',
      title: '٧٣ سفراً بالتفاسير\nوخطط قراءة ذكية',
      subtitle:
          'صمّم خطة ختم الكتاب على مقاس وقتك، اقرأ مع أسرة الخدمة، وتصفّح بستان الرهبان و٣١٧+ لحن موثّق ومكتبة الكتب وتاريخ الكنيسة.',
      pills: ['قراءة مع الأصدقاء', 'بحث شامل فوري', '٣١٧+ لحن موثّق'],
      panStart: Alignment(0.2, -0.15),
      panEnd: Alignment(-0.15, 0.15),
      durationMs: 6000,
    ),
    _CinemaScene(
      imageAsset: 'assets/images/banner_confession.jpg',
      badge: 'بوابة مستقلة لقدس الأب الكاهن',
      title: 'خدمة الاعتراف والمذبح\nبأمان وخصوصية كاملة',
      subtitle:
          'واجهة خاصة تماماً لقدس أبونا لإدارة مواعيد الاعتراف، كود سري لربط أبناء الاعتراف، متابعة التداريب الروحية، وخصوصية مشفّرة.',
      pills: ['🔒 تشفير AES-256', 'كود أب اعتراف خاص', 'مذبح وافتقاد'],
      panStart: Alignment(-0.15, 0.0),
      panEnd: Alignment(0.15, -0.15),
      durationMs: 6200,
    ),
    _CinemaScene(
      imageAsset: 'assets/images/home_spiritual_notebook.jpg',
      badge: 'رفيقك الروحي في كل لحظة',
      title: 'خلوتك اليومية..\nوتعزية فورية لكل قلب',
      subtitle:
          'خلوتي في ٥ دقايق، «حاسس بإيه دلوقتي؟» بالمزمور والآيات، صلاة يسوع السهمية، تحديات الأصوام، ومنبّه صلوات بصوت مصري دافئ.',
      pills: ['نوتتي الروحية', 'تحديات الأصوام', 'صلاة يسوع السهمية'],
      panStart: Alignment(0.15, -0.2),
      panEnd: Alignment(-0.15, 0.1),
      durationMs: 6000,
    ),
    _CinemaScene(
      imageAsset: 'assets/images/home_cathedral_dome.jpg',
      badge: 'أرثوذكسيا • Orthodoxia',
      title: 'صُمّم بحب وأمانة\nلخدمة الكنيسة',
      subtitle:
          'يعمل بدون إنترنت في الكنيسة، مجاني بالكامل، ومُعدّ بعناية ليخدم كل بيت وكنيسة أرثوذكسية.',
      pills: ['يعمل بدون نت', 'بلا إعلانات', 'لخدمة الكنيسة ☦️'],
      panStart: Alignment(0, -0.25),
      panEnd: Alignment(0, 0.15),
      durationMs: 6500,
    ),
  ];

  @override
  State<CinematicIntroView> createState() => _CinematicIntroViewState();
}

class _CinematicIntroViewState extends State<CinematicIntroView>
    with TickerProviderStateMixin {
  int _sceneIndex = 0;
  bool _muted = false;
  bool _paused = false;
  bool _exiting = false;

  late final AnimationController _sceneProgressCtrl;
  late final AnimationController _ambientCtrl;
  late final AnimationController _textRevealCtrl;
  late final AnimationController _shimmerCtrl;
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();

    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    _textRevealCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );

    _sceneProgressCtrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: CinematicIntroView._scenes[0].durationMs),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted && !_exiting) {
          if (_sceneIndex < CinematicIntroView._scenes.length - 1) {
            _goToScene(_sceneIndex + 1, haptic: true);
          }
        }
      });

    _textRevealCtrl.forward();
    _sceneProgressCtrl.forward();
    _startCinemaAudio();
  }

  Future<void> _startCinemaAudio() async {
    try {
      await _audioPlayer.setReleaseMode(ReleaseMode.stop);
      await _audioPlayer.setVolume(_muted ? 0.0 : 0.92);
      try {
        await _audioPlayer.play(AssetSource('audio/intro_cinema.mp3'));
      } catch (_) {
        await _audioPlayer.play(AssetSource('audio/intro_cathedral_pad.mp3'));
      }
    } catch (_) {
      // Safe fallback in headless tests / muted devices
    }
  }

  void _goToScene(int idx, {bool haptic = false}) {
    if (!mounted) return;
    final clamped = idx.clamp(0, CinematicIntroView._scenes.length - 1);
    if (haptic) HapticFeedback.lightImpact();
    setState(() => _sceneIndex = clamped);
    _sceneProgressCtrl.duration =
        Duration(milliseconds: CinematicIntroView._scenes[clamped].durationMs);
    _sceneProgressCtrl.forward(from: 0);
    _textRevealCtrl.forward(from: 0);
  }

  void _toggleMute() {
    HapticFeedback.selectionClick();
    setState(() => _muted = !_muted);
    try {
      _audioPlayer.setVolume(_muted ? 0.0 : 0.92);
    } catch (_) {}
  }

  void _setPaused(bool p) {
    if (_paused == p) return;
    setState(() => _paused = p);
    if (p) {
      _sceneProgressCtrl.stop();
      try {
        _audioPlayer.pause();
      } catch (_) {}
    } else {
      _sceneProgressCtrl.forward();
      try {
        _audioPlayer.resume();
      } catch (_) {}
    }
  }

  void _replayFromStart() {
    HapticFeedback.mediumImpact();
    _goToScene(0);
    _startCinemaAudio();
  }

  Future<void> _finishAndEnter() async {
    if (_exiting) return;
    _exiting = true;
    HapticFeedback.mediumImpact();
    try {
      await _audioPlayer.stop();
    } catch (_) {}
    await CinematicIntroView.markSeen();
    if (!mounted) return;
    if (widget.nextBuilder != null) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 550),
          pageBuilder: (ctx, _, _) => widget.nextBuilder!(ctx),
          transitionsBuilder: (_, anim, _, child) => FadeTransition(
            opacity: CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
            child: child,
          ),
        ),
      );
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _sceneProgressCtrl.dispose();
    _ambientCtrl.dispose();
    _textRevealCtrl.dispose();
    _shimmerCtrl.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scene = CinematicIntroView._scenes[_sceneIndex];
    final isLast = _sceneIndex == CinematicIntroView._scenes.length - 1;
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF060B17),
      body: GestureDetector(
        onLongPressStart: (_) => _setPaused(true),
        onLongPressEnd: (_) => _setPaused(false),
        onTapUp: (details) {
          // Ignore taps in the bottom CTA area
          if (details.globalPosition.dy > size.height - 130) return;
          // In RTL Arabic: tapping left advances to next scene, tapping right goes back
          if (details.globalPosition.dx < size.width * 0.55) {
            if (!isLast) {
              _goToScene(_sceneIndex + 1, haptic: true);
            }
          } else if (_sceneIndex > 0) {
            _goToScene(_sceneIndex - 1, haptic: true);
          }
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 1. Ken Burns GPU-Animated High-Res Neo-Coptic Artwork with Smooth Crossfade
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 850),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: AnimatedBuilder(
                key: ValueKey(_sceneIndex),
                animation: _sceneProgressCtrl,
                builder: (_, child) {
                  final t = Curves.easeInOutSine.transform(_sceneProgressCtrl.value);
                  final zoom = 1.04 + (t * 0.13);
                  final align = Alignment.lerp(scene.panStart, scene.panEnd, t)!;
                  return Transform.scale(
                    scale: zoom,
                    alignment: align,
                    child: child,
                  );
                },
                child: Image.asset(
                  scene.imageAsset,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                ),
              ),
            ),

            // 2. Royal Cathedral Deep Sapphire Cinematic Vignette
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.25, 0.55, 0.82, 1.0],
                  colors: [
                    const Color(0xFF050A16).withValues(alpha: 0.78),
                    const Color(0xFF060C1C).withValues(alpha: 0.22),
                    const Color(0xFF071024).withValues(alpha: 0.52),
                    const Color(0xFF060C1A).withValues(alpha: 0.92),
                    const Color(0xFF050914),
                  ],
                ),
              ),
            ),

            // 3. Rotating Subtle Sacred Cathedral God-Rays & Floating Golden Incense Particles
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _ambientCtrl,
                builder: (_, _) => CustomPaint(
                  painter: _CinemaAtmospherePainter(progress: _ambientCtrl.value),
                  size: Size.infinite,
                ),
              ),
            ),

            // 4. Top Cinema Controls + Segmented Liquid Gold Timeline
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 6-Segment Progress Bar
                    Row(
                      children: List.generate(CinematicIntroView._scenes.length, (i) {
                        return Expanded(
                          child: Container(
                            height: 3.4,
                            margin: EdgeInsets.only(
                              left: i < CinematicIntroView._scenes.length - 1 ? 5 : 0,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: i < _sceneIndex
                                  ? Container(color: const Color(0xFFEAC774))
                                  : i == _sceneIndex
                                      ? AnimatedBuilder(
                                          animation: _sceneProgressCtrl,
                                          builder: (_, _) => FractionallySizedBox(
                                            alignment: Alignment.centerRight,
                                            widthFactor:
                                                _sceneProgressCtrl.value.clamp(0.0, 1.0),
                                            child: Container(
                                              decoration: const BoxDecoration(
                                                gradient: LinearGradient(
                                                  colors: [
                                                    Color(0xFFFFE59D),
                                                    Color(0xFFD5A548),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        )
                                      : const SizedBox.shrink(),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 12),

                    // Brand Pill + Audio / Replay / Skip Controls
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0A1328).withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: const Color(0xFFEAC774).withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const CopticCross(size: 13, color: Color(0xFFEAC774)),
                              const SizedBox(width: 6),
                              Text(
                                'أرثوذكسيا',
                                style: GoogleFonts.amiri(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFFFFF6E5),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        _glassIconBtn(
                          icon: _muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                          tooltip: _muted ? 'تشغيل الصوت' : 'كتم الصوت',
                          onTap: _toggleMute,
                        ),
                        const SizedBox(width: 7),
                        _glassIconBtn(
                          icon: Icons.replay_rounded,
                          tooltip: 'إعادة العرض من البداية',
                          onTap: _replayFromStart,
                        ),
                        const SizedBox(width: 7),
                        GestureDetector(
                          onTap: _finishAndEnter,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22),
                              ),
                            ),
                            child: Text(
                              'تخطي',
                              style: GoogleFonts.ibmPlexSansArabic(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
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

            // 5. Lower-Third Royal Frosted Storytelling Card + Shimmering CTA
            Positioned(
              left: 16,
              right: 16,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AnimatedBuilder(
                        animation: _textRevealCtrl,
                        builder: (_, child) {
                          final fade = CurvedAnimation(
                            parent: _textRevealCtrl,
                            curve: const Interval(0.0, 0.72, curve: Curves.easeOutCubic),
                          ).value;
                          final slide = (1.0 - fade) * 26.0;
                          return Opacity(
                            opacity: fade,
                            child: Transform.translate(
                              offset: Offset(0, slide),
                              child: child,
                            ),
                          );
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0A1328).withValues(alpha: 0.78),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: const Color(0xFFEAC774).withValues(alpha: 0.38),
                                  width: 1.1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 3.5),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEAC774).withValues(alpha: 0.16),
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(
                                            color: const Color(0xFFEAC774)
                                                .withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: Text(
                                          scene.badge,
                                          style: GoogleFonts.ibmPlexSansArabic(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: const Color(0xFFF3D591),
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        '${_sceneIndex + 1} / ${CinematicIntroView._scenes.length}',
                                        style: GoogleFonts.ibmPlexSansArabic(
                                          fontSize: 11,
                                          color: Colors.white.withValues(alpha: 0.65),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 11),
                                  Text(
                                    scene.title,
                                    style: GoogleFonts.amiri(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      height: 1.28,
                                      color: const Color(0xFFFFF8EC),
                                      shadows: [
                                        Shadow(
                                          color: Colors.black.withValues(alpha: 0.65),
                                          blurRadius: 10,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    scene.subtitle,
                                    style: GoogleFonts.ibmPlexSansArabic(
                                      fontSize: 13,
                                      height: 1.6,
                                      color: const Color(0xFFD5DFEE),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Wrap(
                                    spacing: 7,
                                    runSpacing: 7,
                                    children: [
                                      for (final pill in scene.pills)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 5),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(alpha: 0.08),
                                            borderRadius: BorderRadius.circular(11),
                                            border: Border.all(
                                              color: const Color(0xFFEAC774)
                                                  .withValues(alpha: 0.28),
                                            ),
                                          ),
                                          child: Text(
                                            pill,
                                            style: GoogleFonts.ibmPlexSansArabic(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: const Color(0xFFF6E7C3),
                                            ),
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
                      const SizedBox(height: 12),

                      // Radiant Shimmering Royal Gold Action Button
                      AnimatedBuilder(
                        animation: _shimmerCtrl,
                        builder: (_, child) {
                          final sweep = (_shimmerCtrl.value * 2.4) - 0.7;
                          return GestureDetector(
                            onTap: isLast
                                ? _finishAndEnter
                                : () => _goToScene(_sceneIndex + 1, haptic: true),
                            child: Container(
                              height: 52,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                gradient: LinearGradient(
                                  begin: Alignment(sweep - 0.5, -1),
                                  end: Alignment(sweep + 0.5, 1),
                                  colors: const [
                                    Color(0xFFC5963B),
                                    Color(0xFFF4D98E),
                                    Color(0xFFC5963B),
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
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              isLast ? 'ادخل إلى أرثوذكسيا الآن ☦️' : 'المشهد التالي',
                              style: GoogleFonts.ibmPlexSansArabic(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF0A1020),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              isLast
                                  ? Icons.church_rounded
                                  : Icons.arrow_back_rounded,
                              size: 19,
                              color: const Color(0xFF0A1020),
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
      ),
    );
  }

  Widget _glassIconBtn({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          ),
          child: Icon(icon, size: 17, color: Colors.white),
        ),
      ),
    );
  }
}

/// Custom GPU Painter for Rising Golden Incense Dust Particles & Soft Cathedral Light Beams
class _CinemaAtmospherePainter extends CustomPainter {
  final double progress;

  _CinemaAtmospherePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Subtle Top-Center Cathedral Sunbeams
    final origin = Offset(size.width * 0.5, -size.height * 0.08);
    final rayPaint = Paint()..style = PaintingStyle.fill;
    for (int r = 0; r < 5; r++) {
      final baseAngle = (math.pi * 0.28) + (r * 0.22) + math.sin(progress * 2 * math.pi + r) * 0.03;
      final spread = 0.07;
      final len = size.height * 0.72;
      final path = Path()
        ..moveTo(origin.dx, origin.dy)
        ..lineTo(origin.dx + math.cos(baseAngle - spread) * len,
            origin.dy + math.sin(baseAngle - spread) * len)
        ..lineTo(origin.dx + math.cos(baseAngle + spread) * len,
            origin.dy + math.sin(baseAngle + spread) * len)
        ..close();
      rayPaint.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFFF3D591).withValues(alpha: 0.09),
          const Color(0xFFF3D591).withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.75));
      canvas.drawPath(path, rayPaint);
    }

    // 2. 38 Floating Golden Incense Motes Drifting Gently Upward
    final dotPaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 38; i++) {
      final seedX = ((i * 73 + 19) % 100) / 100.0;
      final seedY = ((i * 41 + 7) % 100) / 100.0;
      final speed = 0.35 + ((i % 5) * 0.14);
      final y = (seedY - progress * speed) % 1.0;
      final actualY = y < 0 ? y + 1.0 : y;
      final driftX = math.sin((progress * 2 * math.pi) + i) * 14.0;
      final x = (seedX * size.width) + driftX;
      final radius = 1.1 + ((i % 4) * 0.55);
      final twinkle = 0.25 + 0.55 * (0.5 + 0.5 * math.sin(progress * 6 * math.pi + i * 1.7));

      dotPaint.color = const Color(0xFFF7DC9B).withValues(alpha: twinkle * 0.65);
      canvas.drawCircle(Offset(x, actualY * size.height), radius, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CinemaAtmospherePainter old) => old.progress != progress;
}
