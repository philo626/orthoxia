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
  final String mockupType; // 'hook' | 'liturgy' | 'bible' | 'priest' | 'spiritual' | 'finale'
  final Alignment panStart;
  final Alignment panEnd;
  final int durationMs;

  const _CinemaScene({
    required this.imageAsset,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.pills,
    required this.mockupType,
    this.panStart = Alignment.topCenter,
    this.panEnd = Alignment.center,
    this.durationMs = 6000,
  });
}

/// Royal 60fps GPU-Accelerated Cinematic Intro Film («العرض السينمائي التفاعلي لفكرة أرثوذكسيا»):
/// - Scene 1: Dramatic Problem -> Solution Storytelling Hook (scattered apps converging into Orthodoxia)
/// - Scenes 2-5: Live 3D Perspective Floating Phone Mockups showcasing Organized Liturgies,
///   Smart Bible Plans + Friends, Dedicated Encrypted Priest Portal, and Daily Sanctuary
/// - Scene 6: Royal Cathedral Finale + Shimmering Golden CTA
/// - Synchronized with studio ElevenLabs narration + cathedral soundtrack (`assets/audio/intro_cinema.mp3`)
class CinematicIntroView extends StatefulWidget {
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
      imageAsset: 'assets/images/home_cathedral_dome.jpg',
      badge: 'قصة وفكرة أرثوذكسيا',
      title: 'وسط زحمة اليوم..\nجمعنا الكنيسة في مكان واحد',
      subtitle:
          'بدلاً من تطبيق للأجبية، وتطبيق للقداس، وتطبيق للكتاب المقدس، ومواعيد متفرّقة.. صمّمنا بيتاً رقمياً أرثوذكسياً واحداً يليق بكنيستنا.',
      pills: ['تطبيق واحد شامل ☦️', 'بدون تشتيت', 'بروح كنسية أصيلة'],
      mockupType: 'hook',
      panStart: Alignment(0, -0.30),
      panEnd: Alignment(0, 0.05),
      durationMs: 6500,
    ),
    _CinemaScene(
      imageAsset: 'assets/images/home_liturgies_sanctuary.jpg',
      badge: 'الخولاجي والقداسات والطقوس',
      title: 'القداسات الثلاثة..\nمرتّبة بالمراحل والأدوار',
      subtitle:
          'الباسيلي والغريغوري والكيرلسي بفصل واضح بين الكاهن والشماس والشعب، مع الأجبية والتسبحة والبصخة وذكصولوجية شفيع كنيستك.',
      pills: ['١٢ مناسبة موسمية', '٣٩ قسمة', 'قطمارس وسنكسار اليوم'],
      mockupType: 'liturgy',
      panStart: Alignment(-0.2, -0.2),
      panEnd: Alignment(0.2, 0.1),
      durationMs: 6200,
    ),
    _CinemaScene(
      imageAsset: 'assets/images/bible_cover.jpg',
      badge: 'كلمة الله وتراث الآباء',
      title: '٧٣ سفراً بالتفاسير\nوخطط قراءة ذكية مع صحابك',
      subtitle:
          'صمّم خطة ختم الكتاب على مقاس وقتك، اقرأ مع أسرة الخدمة، وتصفّح بستان الرهبان و٣١٧+ لحن موثّق والبحث الشامل.',
      pills: ['٧٣ سفراً كاملاً', 'خطط مشتركة', 'بحث شامل فوري'],
      mockupType: 'bible',
      panStart: Alignment(0.2, -0.15),
      panEnd: Alignment(-0.15, 0.15),
      durationMs: 6200,
    ),
    _CinemaScene(
      imageAsset: 'assets/images/banner_confession.jpg',
      badge: 'بوابة مستقلة لقدس الأب الكاهن',
      title: 'خدمة الاعتراف والمذبح\nبأمان وتشفير كامل',
      subtitle:
          'واجهة خاصة تماماً لقدس أبونا لإدارة مواعيد الاعتراف، كود سري لربط أبناء الاعتراف، متابعة التداريب الروحية، وخصوصية مشفّرة.',
      pills: ['🔒 تشفير AES-256', 'كود أب اعتراف خاص', 'مذبح وافتقاد'],
      mockupType: 'priest',
      panStart: Alignment(-0.15, 0.0),
      panEnd: Alignment(0.15, -0.15),
      durationMs: 6200,
    ),
    _CinemaScene(
      imageAsset: 'assets/images/home_spiritual_notebook.jpg',
      badge: 'رفيقك الروحي كل يوم',
      title: 'خلوتك اليومية..\nوتعزية فورية لكل قلب',
      subtitle:
          'خلوتي في ٥ دقايق، «حاسس بإيه دلوقتي؟» بالمزمور والآيات، صلاة يسوع السهمية، تحديات الأصوام، ومنبّه صلوات بصوت مصري دافئ.',
      pills: ['نوتتي الروحية', 'تحديات الأصوام', 'صلاة يسوع السهمية'],
      mockupType: 'spiritual',
      panStart: Alignment(0.15, -0.2),
      panEnd: Alignment(-0.15, 0.1),
      durationMs: 6000,
    ),
    _CinemaScene(
      imageAsset: 'assets/images/christ_pantocrator.jpg',
      badge: 'أرثوذكسيا • Orthodoxia',
      title: 'صُمّم بحب وأمانة\nلخدمة الكنيسة الأرثوذكسية',
      subtitle:
          'يعمل بدون إنترنت داخل الكنيسة، مجاني بالكامل، وبلا أي إعلانات — ليخدم كل بيت وأسرة وكنيسة.',
      pills: ['يعمل بدون نت', 'بلا إعلانات', 'لخدمة الكنيسة ☦️'],
      mockupType: 'finale',
      panStart: Alignment(0, -0.35),
      panEnd: Alignment(0, -0.15),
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
      await _audioPlayer.play(AssetSource('audio/intro_cinema.mp3'));
    } catch (_) {}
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
          if (details.globalPosition.dy > size.height - 125) return;
          if (details.globalPosition.dx < size.width * 0.55) {
            if (!isLast) _goToScene(_sceneIndex + 1, haptic: true);
          } else if (_sceneIndex > 0) {
            _goToScene(_sceneIndex - 1, haptic: true);
          }
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 1. Ken Burns GPU-Animated Neo-Coptic Artwork Background
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 850),
              child: AnimatedBuilder(
                key: ValueKey(_sceneIndex),
                animation: _sceneProgressCtrl,
                builder: (_, child) {
                  final t = Curves.easeInOutSine.transform(_sceneProgressCtrl.value);
                  final zoom = 1.04 + (t * 0.13);
                  final align = Alignment.lerp(scene.panStart, scene.panEnd, t)!;
                  return Transform.scale(scale: zoom, alignment: align, child: child);
                },
                child: Image.asset(
                  scene.imageAsset,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                ),
              ),
            ),

            // 2. Deep Royal Sapphire Vignette Scrim
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.25, 0.56, 0.82, 1.0],
                  colors: [
                    const Color(0xFF050A16).withValues(alpha: 0.82),
                    const Color(0xFF060C1C).withValues(alpha: 0.36),
                    const Color(0xFF071024).withValues(alpha: 0.62),
                    const Color(0xFF060C1A).withValues(alpha: 0.94),
                    const Color(0xFF050914),
                  ],
                ),
              ),
            ),

            // 3. Cathedral God-Rays & Floating Golden Incense Particles
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _ambientCtrl,
                builder: (_, _) => CustomPaint(
                  painter: _CinemaAtmospherePainter(progress: _ambientCtrl.value),
                  size: Size.infinite,
                ),
              ),
            ),

            // 4. Center Stage: 3D Perspective Floating Phone Mockup OR Converging Hook Animation
            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Timeline + Controls
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: Column(
                      children: [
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
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0A1328).withValues(alpha: 0.78),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFFEAC774).withValues(alpha: 0.48),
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
                                      fontSize: 16.5,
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

                  // Middle Stage: Animated 3D Phone Mockup / Converging Storytelling Visual
                  Expanded(
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 650),
                        child: _buildCenterVisual(scene.mockupType),
                      ),
                    ),
                  ),

                  // Lower-Third Frosted Storytelling Card + Shimmering Royal Gold CTA
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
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
                            return Opacity(
                              opacity: fade,
                              child: Transform.translate(
                                offset: Offset(0, (1.0 - fade) * 22.0),
                                child: child,
                              ),
                            );
                          },
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(22),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(18, 15, 18, 15),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0A1328).withValues(alpha: 0.82),
                                  borderRadius: BorderRadius.circular(22),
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
                                              horizontal: 9, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFEAC774).withValues(alpha: 0.16),
                                            borderRadius: BorderRadius.circular(10),
                                            border: Border.all(
                                              color: const Color(0xFFEAC774)
                                                  .withValues(alpha: 0.45),
                                            ),
                                          ),
                                          child: Text(
                                            scene.badge,
                                            style: GoogleFonts.ibmPlexSansArabic(
                                              fontSize: 10.5,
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
                                    const SizedBox(height: 8),
                                    Text(
                                      scene.title,
                                      style: GoogleFonts.amiri(
                                        fontSize: 25,
                                        fontWeight: FontWeight.bold,
                                        height: 1.25,
                                        color: const Color(0xFFFFF8EC),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      scene.subtitle,
                                      style: GoogleFonts.ibmPlexSansArabic(
                                        fontSize: 12.2,
                                        height: 1.55,
                                        color: const Color(0xFFD5DFEE),
                                      ),
                                    ),
                                    const SizedBox(height: 11),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        for (final pill in scene.pills)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 9, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(alpha: 0.08),
                                              borderRadius: BorderRadius.circular(10),
                                              border: Border.all(
                                                color: const Color(0xFFEAC774)
                                                    .withValues(alpha: 0.28),
                                              ),
                                            ),
                                            child: Text(
                                              pill,
                                              style: GoogleFonts.ibmPlexSansArabic(
                                                fontSize: 10.5,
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
                        const SizedBox(height: 10),
                        AnimatedBuilder(
                          animation: _shimmerCtrl,
                          builder: (_, child) {
                            final sweep = (_shimmerCtrl.value * 2.4) - 0.7;
                            return GestureDetector(
                              onTap: isLast
                                  ? _finishAndEnter
                                  : () => _goToScene(_sceneIndex + 1, haptic: true),
                              child: Container(
                                height: 50,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(15),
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
                                      color: const Color(0xFFEAC774).withValues(alpha: 0.35),
                                      blurRadius: 16,
                                      offset: const Offset(0, 5),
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
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF0A1020),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                isLast ? Icons.church_rounded : Icons.arrow_back_rounded,
                                size: 18,
                                color: const Color(0xFF0A1020),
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
          ],
        ),
      ),
    );
  }

  /// Renders either the Converging Apps Hook (Scene 1), the Live 3D Perspective Phone Mockup
  /// (Scenes 2–5), or the Radiant Golden Cross Medallion (Scene 6).
  Widget _buildCenterVisual(String type) {
    if (type == 'hook') {
      return AnimatedBuilder(
        key: const ValueKey('visual_hook'),
        animation: _sceneProgressCtrl,
        builder: (_, _) {
          final converge = Curves.easeInOutCubic.transform(
            (_sceneProgressCtrl.value * 1.45).clamp(0.0, 1.0),
          );
          final spread = (1.0 - converge) * 86.0;
          final chips = [
            (const Offset(-1.0, -0.75), 'الأجبية'),
            (const Offset(1.0, -0.70), 'القداس'),
            (const Offset(-1.05, 0.55), 'الكتاب المقدس'),
            (const Offset(1.05, 0.60), 'السنكسار والاعتراف'),
          ];
          return SizedBox(
            width: 280,
            height: 210,
            child: Stack(
              alignment: Alignment.center,
              children: [
                for (final c in chips)
                  Transform.translate(
                    offset: Offset(c.$1.dx * (34 + spread), c.$1.dy * (28 + spread * 0.7)),
                    child: Opacity(
                      opacity: (1.0 - converge * 0.85).clamp(0.12, 1.0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0D1832).withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                        ),
                        child: Text(
                          c.$2,
                          style: GoogleFonts.ibmPlexSansArabic(
                            fontSize: 11,
                            color: const Color(0xFFD5DFEE),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                Transform.scale(
                  scale: 0.72 + (converge * 0.34),
                  child: Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFF6DC97), Color(0xFFB58632)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFEAC774).withValues(alpha: 0.45 * converge + 0.15),
                          blurRadius: 32,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    child: const Center(
                      child: CopticCross(size: 46, color: Color(0xFF091124)),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    }

    if (type == 'finale') {
      // Keep the icon of Christ Pantocrator completely unobstructed & reverent!
      return const SizedBox.shrink(key: ValueKey('visual_finale'));
    }

    // Live 3D Perspective Floating Phone Mockup (Scenes 2, 3, 4, 5)
    return AnimatedBuilder(
      key: ValueKey('visual_3d_$type'),
      animation: _sceneProgressCtrl,
      builder: (_, child) {
        final t = _sceneProgressCtrl.value;
        final rotY = math.sin(t * math.pi * 1.4 - 0.5) * 0.24;
        final rotX = -0.06 + math.cos(t * math.pi) * 0.05;
        final floatY = math.sin(t * math.pi * 2) * 5.0;
        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.0016)
          ..rotateY(rotY)
          ..rotateX(rotX);
        return Transform.translate(
          offset: Offset(0, floatY),
          child: Transform(
            alignment: Alignment.center,
            transform: matrix,
            child: child,
          ),
        );
      },
      child: _buildPhoneFrame(type),
    );
  }

  Widget _buildPhoneFrame(String type) {
    return Container(
      width: 196,
      height: 238,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1326),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFEAC774).withValues(alpha: 0.72), width: 1.6),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFEAC774).withValues(alpha: 0.22),
            blurRadius: 28,
            spreadRadius: 2,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.65),
            blurRadius: 20,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Container(
          color: const Color(0xFF0D172E),
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Mini Phone Dynamic Notch
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(child: _buildMockupScreenContent(type)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMockupScreenContent(String type) {
    switch (type) {
      case 'liturgy':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'القداس الباسيلي المقدس',
              textAlign: TextAlign.center,
              style: GoogleFonts.amiri(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: const Color(0xFFF3D591),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final s in const ['١.الحمل', '٢.الكلمة', '٣.المؤمنين', '٤.التناول'])
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: s == '٣.المؤمنين'
                          ? const Color(0xFFEAC774)
                          : Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      s,
                      style: GoogleFonts.cairo(
                        fontSize: 7.5,
                        fontWeight: FontWeight.bold,
                        color: s == '٣.المؤمنين' ? Colors.black : Colors.white70,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _miniRoleCard('الكاهن', 'ارفعوا قلوبكم', const Color(0xFFC9414B)),
            const SizedBox(height: 6),
            _miniRoleCard('الشعب', 'هي عند الرب', const Color(0xFFEAC774), highlight: true),
            const SizedBox(height: 6),
            _miniRoleCard('الشماس', 'اسجدوا لله بخوف ورعدة', const Color(0xFF4C8ED0)),
          ],
        );

      case 'bible':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'خطتك الذكية للكتاب المقدس',
              textAlign: TextAlign.center,
              style: GoogleFonts.amiri(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: const Color(0xFFF3D591),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFEAC774).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFEAC774).withValues(alpha: 0.45)),
              ),
              child: Column(
                children: [
                  Text(
                    '٧٣ سفراً • نظام متوازن',
                    style: GoogleFonts.cairo(
                      fontSize: 9.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: const LinearProgressIndicator(
                      value: 0.68,
                      minHeight: 5,
                      backgroundColor: Colors.white12,
                      valueColor: AlwaysStoppedAnimation(Color(0xFFEAC774)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            _miniRoleCard('ورد النهاردة', 'تكوين ١-٣ + متى ١', const Color(0xFF48A872)),
            const SizedBox(height: 6),
            _miniRoleCard('مجموعة الخدمة', 'كود ORTH-2026 • ١٢ عضو', const Color(0xFFEAC774)),
          ],
        );

      case 'priest':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.verified_user_rounded, size: 12, color: Color(0xFFEAC774)),
                const SizedBox(width: 4),
                Text(
                  'بوابة قدس الأب الكاهن',
                  style: GoogleFonts.amiri(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFF3D591),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF19294B),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFEAC774).withValues(alpha: 0.45)),
              ),
              child: Text(
                'كود قدسك الخاص: AB-7492',
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  fontSize: 9.5,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFFF3D591),
                ),
              ),
            ),
            const SizedBox(height: 7),
            _miniRoleCard('جلسة الاعتراف', 'الجمعة ٥:٠٠ م • تنظيم الدور', const Color(0xFF4C8ED0)),
            const SizedBox(height: 6),
            _miniRoleCard('حماية كاملة', 'تشفير AES-256 وخصوصية تامة', const Color(0xFF48A872)),
          ],
        );

      default: // spiritual
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'رفيقك الروحي اليومي',
              textAlign: TextAlign.center,
              style: GoogleFonts.amiri(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: const Color(0xFFF3D591),
              ),
            ),
            const SizedBox(height: 8),
            _miniRoleCard('حاسس بإيه دلوقتي؟', 'مزمور ٩١ + ٣ آيات معزية', const Color(0xFF4C8ED0)),
            const SizedBox(height: 6),
            _miniRoleCard('خلوتي في ٥ دقايق', 'سلسلة ١٤ يوم متواصل 🔥', const Color(0xFFEAC774), highlight: true),
            const SizedBox(height: 6),
            _miniRoleCard('صلاة يسوع السهمية', '٣٣ عُقدة تفاعلية بالاهتزاز', const Color(0xFF9B7CE3)),
          ],
        );
    }
  }

  Widget _miniRoleCard(String role, String text, Color accent, {bool highlight = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: highlight
            ? const Color(0xFFEAC774).withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(9),
        border: Border(right: BorderSide(color: accent, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            role,
            style: GoogleFonts.cairo(
              fontSize: 8.5,
              fontWeight: FontWeight.bold,
              color: accent,
            ),
          ),
          Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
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

/// GPU Painter for Rising Golden Incense Dust Particles & Soft Cathedral Light Beams
class _CinemaAtmospherePainter extends CustomPainter {
  final double progress;

  _CinemaAtmospherePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width * 0.5, -size.height * 0.08);
    final rayPaint = Paint()..style = PaintingStyle.fill;
    for (int r = 0; r < 5; r++) {
      final baseAngle =
          (math.pi * 0.28) + (r * 0.22) + math.sin(progress * 2 * math.pi + r) * 0.03;
      const spread = 0.07;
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
