import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/prayer_reminders_configurator.dart';
import 'auth_view.dart';

class _WalkthroughChapter {
  final String badge;
  final String title;
  final String subtitle;
  final String description;
  final String christImage;
  final String christVerse;
  final List<({IconData icon, String text})> highlights;
  final bool isPrayerSetupSlide;

  const _WalkthroughChapter({
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.christImage,
    required this.christVerse,
    required this.highlights,
    this.isPrayerSetupSlide = false,
  });
}

/// World-Class Cinematic Animated Christ Walkthrough:
/// - Living Christ Medallion & volumetric sanctuary halo smoothly glide along a golden celestial arc
///   across every chapter, synchronized with user swipes + continuous breathing/floating motion + incense motes.
/// - 100% fresh elevated Arabic copy explaining the entire Orthodoxia ecosystem.
/// - Final chapter lets users configure their name & opt-in personalized prayer reminders
///   («يلا بينا نصلي يا [اسمك] — صلاة [الساعة]») right from the very first launch!
class WalkthroughView extends StatefulWidget {
  final bool replayMode;

  const WalkthroughView({
    super.key,
    this.replayMode = false,
  });

  @override
  State<WalkthroughView> createState() => _WalkthroughViewState();
}

class _WalkthroughViewState extends State<WalkthroughView>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  final StorageService _storage = StorageService();
  final TextEditingController _firstNameCtrl = TextEditingController();

  late final AnimationController _floatCtrl;
  late final AnimationController _haloCtrl;

  double _pageOffset = 0.0;
  int _currentPage = 0;

  static const List<_WalkthroughChapter> _chapters = [
    _WalkthroughChapter(
      badge: 'الفصل الأول • بيت صلاة في جيبك',
      title: 'أرثوذكسيا.. خلوة هادئة وسط زحمة العالم',
      subtitle: 'مصمّم بعناية ليرافق قلبك وبيتك كل يوم',
      description:
          'ليس مجرد تطبيق للقراءة، بل مساحة مقدسة هادئة تحوّل دقائق يومك المزدحم إلى لحظات سلام وصلاة حقيقية مع رب المجد — مجاني تماماً، بلا أي إعلانات، ويعمل أغلبه بالكامل بدون إنترنت.',
      christImage: 'assets/images/christ_pantocrator.jpg',
      christVerse: '«أَنَا هُوَ نُورُ الْعَالَمِ» • يوحنا ٨: ١٢',
      highlights: [
        (icon: Icons.wifi_off_rounded, text: 'يعمل بدون إنترنت في الكنيسة والبيت'),
        (icon: Icons.volunteer_activism_rounded, text: 'مجاني بالكامل وبدون أي إعلانات'),
        (icon: Icons.lock_outline_rounded, text: 'خصوصية وتشفير تام لاعترافك ونوتتك'),
      ],
    ),
    _WalkthroughChapter(
      badge: 'الفصل الثاني • القداس والصلوات الليتورجية',
      title: 'القداس الإلهي.. بالطريقة التي تريح قلبك',
      subtitle: 'الباسيلي والغريغوري والكيرلسي + الأجبية والبصخة',
      description:
          'جوا القداسات العادية أنت اللي بتختار شكل القراءة المناسب ليك ولأسرتك: عربي وقبطي ومعرّب، أو خط كبير واضح لكبار السن، أو ترجمة إنجليزية كاملة، أو إظهار وإخفاء الإرشادات الطقسية بضغطة. ومعاك الأجبية، ودلال البصخة ٩ أيام كاملة، والقطمارس والسنكسار اليومي.',
      christImage: 'assets/images/christ_good_shepherd.jpg',
      christVerse: '«أَنَا هُوَ الرَّاعِي الصَّالِحُ» • يوحنا ١٠: ١١',
      highlights: [
        (icon: Icons.menu_book_rounded, text: 'القداسات الثلاثة بالعربي والقبطي وEnglish'),
        (icon: Icons.tune_rounded, text: 'خط كبير لكبار السن وخيار «طقس» بضغطة واحدة'),
        (icon: Icons.auto_stories_rounded, text: 'الأجبية + دلال البصخة ٩ أيام + ٣٩ قسمة'),
      ],
    ),
    _WalkthroughChapter(
      badge: 'الفصل الثالث • الكلمة والتسبيح والنوتة الروحية',
      title: 'كلمة حية وتشجيع يومي يجدّد روحك',
      subtitle: 'الكتاب المقدس بالتفسير • ٣٨٥ مديحاً • نوتتك الروحية',
      description:
          'اقرأ الكتاب المقدس كاملاً (٧٣ سفراً) بالتفسير الفوري لكل آية، وسبّح بـ ٣٨٥ مديحاً وتمجيداً أصيلاً للقديسين بفلترة الحروف، وتعلّم ٣٠٥ مرد ولحن. وتابع جهادك الهادئ في «نوتتي الروحية» مع رسائل تشجيع يومية متجددة تريح نفسك وسط العاصفة.',
      christImage: 'assets/images/christ_calming_storm.jpg',
      christVerse: '«سَلاَماً أَتْرُكُ لَكُمْ.. لاَ تَضْطَرِبْ قُلُوبُكُمْ» • يوحنا ١٤: ٢٧',
      highlights: [
        (icon: Icons.library_books_rounded, text: '٧٣ سفراً بالتفسير والبحث بدون تشكيل'),
        (icon: Icons.music_note_rounded, text: '٣٨٥ مديحاً أصيلاً و٣٠٥ لحن ومرد'),
        (icon: Icons.favorite_outline_rounded, text: 'نوتة روحية مشفّرة وتشجيع يومي'),
      ],
    ),
    _WalkthroughChapter(
      badge: 'الفصل الرابع • الكنيسة الحيّة عبر الزمن',
      title: 'تاريخ كنيستك بين يديك.. وخدمة بقلب واحد',
      subtitle: 'الكنيسة عبر الزمن ٣٦٠° • شبكة «محتاجين / عندنا»',
      description:
          'اسحب الشريط الزمني بإيدك وشاهد الكنيسة المعلقة ومارجرجس والأنبا أنطونيوس بين صور أرشيف ١٩٠٥ واليوم في جولة ٣٦٠° وحكايات صوتية. وتشارك الكنائس احتياجات الخدمة في «محتاجين / عندنا» باسم الخدمة فقط وبأعلى خصوصية.',
      christImage: 'assets/images/christ_resurrection.jpg',
      christVerse: '«هَأَنَا مَعَكُمْ كُلَّ الأَيَّامِ» • متى ٢٨: ٢٠',
      highlights: [
        (icon: Icons.threesixty_rounded, text: 'جولة ٣٦٠° ومقارنة تاريخية ١٩٠٥ – اليوم'),
        (icon: Icons.handshake_outlined, text: 'شبكة موارد بين الكنائس بدون أرقام شخصية'),
        (icon: Icons.event_available_rounded, text: 'مواعيد أب اعترافك بكود خاص وسرية تامة'),
      ],
    ),
    _WalkthroughChapter(
      badge: 'الفصل الخامس • ابدأ بجدول صلاتك الشخصي',
      title: 'اسمع نداء الصلاة باسمك في المواعيد اللي تختارها',
      subtitle: 'اختياري بالكامل — وتقدر تعدّله في أي وقت',
      description:
          'لو تحب، اكتب اسمك الأول واختار مواعيد صلواتك اللي تناسب يومك، وأرثوذكسيا هيبعتلك تنبيه لطيف باللوجو يقولك: «يلا بينا نصلي يا اسمك — صلاة باكر» (وكمان آية يومية مختلفة كل يوم!).',
      christImage: 'assets/images/christ_ascension.jpg',
      christVerse: '«دَعَوْتُكَ بِاسْمِكَ. أَنْتَ لِي» • إشعياء ٤٣: ١',
      highlights: [],
      isPrayerSetupSlide: true,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat();

    _haloCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();

    _pageController.addListener(() {
      if (mounted && _pageController.hasClients) {
        setState(() {
          _pageOffset = _pageController.page ?? _currentPage.toDouble();
        });
      }
    });

    if (_storage.hasCustomUserName()) {
      _firstNameCtrl.text = _storage.getUserName();
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _floatCtrl.dispose();
    _haloCtrl.dispose();
    _firstNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _finishWalkthrough() async {
    HapticFeedback.mediumImpact();
    final typedName = _firstNameCtrl.text.trim();
    if (typedName.isNotEmpty) {
      await _storage.setUserName(typedName);
    }
    await _storage.setWalkthroughCompleted(true);
    // Refresh notifications in case the user configured custom prayer alarms & name!
    NotificationService().syncScheduledNotifications();

    if (!mounted) return;
    if (widget.replayMode) {
      Navigator.of(context).pop();
      return;
    }

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 520),
        pageBuilder: (_, _, _) => const AuthView(),
        transitionsBuilder: (_, anim, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final size = MediaQuery.of(context).size;
    final activeIdx = _pageOffset.round().clamp(0, _chapters.length - 1);
    final activeChapter = _chapters[activeIdx];
    final isLast = _currentPage == _chapters.length - 1;

    return Scaffold(
      backgroundColor: const Color(0xFF0A1020),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Living Atmospheric Sanctuary Backdrop with Moving Volumetric Light & Golden Motes
          AnimatedBuilder(
            animation: Listenable.merge([_floatCtrl, _haloCtrl]),
            builder: (_, _) {
              final arcX = math.sin(_pageOffset * math.pi * 0.65) * 0.34;
              return CustomPaint(
                painter: _SanctuaryJourneyBackdropPainter(
                  floatPhase: _floatCtrl.value,
                  pageProgress: _pageOffset / (_chapters.length - 1),
                  lightOriginNormalized: Offset(0.5 + arcX * 0.5, 0.22),
                ),
              );
            },
          ),

          // 2. Gliding Living Animated Christ Medallion (Moves gracefully across EVERY slide!)
          AnimatedBuilder(
            animation: Listenable.merge([_floatCtrl, _haloCtrl]),
            builder: (_, _) {
              final bobY = math.sin(_floatCtrl.value * 2 * math.pi) * 7.5;
              final driftX = math.sin(_pageOffset * math.pi * 0.72) * (size.width * 0.19);
              final arcLiftY = -math.cos(_pageOffset * math.pi) * 10.0;
              final pageFrac = _pageOffset - _pageOffset.floor();
              final tiltY = math.sin(pageFrac * math.pi) * 0.22;
              final isCompactHero = activeChapter.isPrayerSetupSlide;
              final medallionSize = isCompactHero ? 106.0 : 158.0;
              final topBase = isCompactHero
                  ? MediaQuery.of(context).padding.top + 52.0
                  : MediaQuery.of(context).padding.top + 64.0;

              return Positioned(
                top: topBase + bobY + arcLiftY,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0014)
                      ..translateByDouble(driftX, 0.0, 0.0, 1.0)
                      ..rotateY(tiltY),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: medallionSize + 46,
                          height: medallionSize + 46,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Breathing Golden Halo Glow
                              Container(
                                width: medallionSize +
                                    32 +
                                    (math.sin(_floatCtrl.value * 2 * math.pi) * 10),
                                height: medallionSize +
                                    32 +
                                    (math.sin(_floatCtrl.value * 2 * math.pi) * 10),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      const Color(0xFFF3D07E).withValues(alpha: 0.42),
                                      const Color(0xFFC99B3B).withValues(alpha: 0.12),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                              // Slowly Rotating Sacred Golden Rays
                              Transform.rotate(
                                angle: _haloCtrl.value * 2 * math.pi,
                                child: CustomPaint(
                                  size: Size(medallionSize + 40, medallionSize + 40),
                                  painter: _OrbitHaloRaysPainter(),
                                ),
                              ),
                              // Cross-Morphing Christ Icon Medallion
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 380),
                                curve: Curves.easeOutCubic,
                                width: medallionSize,
                                height: medallionSize,
                                padding: const EdgeInsets.all(4.5),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFFFBE2A2),
                                      Color(0xFFC99B3B),
                                      Color(0xFF6B4A17),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFE7C16B).withValues(alpha: 0.40),
                                      blurRadius: 28,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                                child: ClipOval(
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 650),
                                    switchInCurve: Curves.easeOutCubic,
                                    switchOutCurve: Curves.easeInCubic,
                                    child: Image.asset(
                                      activeChapter.christImage,
                                      key: ValueKey(activeChapter.christImage),
                                      width: medallionSize,
                                      height: medallionSize,
                                      fit: BoxFit.cover,
                                      alignment: Alignment.topCenter,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 420),
                          child: Container(
                            key: ValueKey(activeChapter.christVerse),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF121D36).withValues(alpha: 0.86),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFFEAC774).withValues(alpha: 0.42),
                              ),
                            ),
                            child: Text(
                              activeChapter.christVerse,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.amiri(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFFF6DFAB),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          // 3. Foreground Interactive Content (Top Bar + Swipeable Chapters + Bottom Navigation)
          SafeArea(
            child: Column(
              children: [
                // Top Brand Header & Skip Button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  child: Row(
                    children: [
                      const CopticCross(size: 16, color: Color(0xFFE8C471)),
                      const SizedBox(width: 8),
                      Text(
                        'أرثوذكسيا',
                        style: GoogleFonts.amiri(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFFFDF5E6),
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: _finishWalkthrough,
                        child: Text(
                          widget.replayMode ? 'إغلاق' : 'تخطي',
                          style: GoogleFonts.ibmPlexSansArabic(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFD5C4A6),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Swipeable Chapter Cards
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: (idx) {
                      HapticFeedback.selectionClick();
                      setState(() => _currentPage = idx);
                    },
                    itemCount: _chapters.length,
                    itemBuilder: (context, index) {
                      final chapter = _chapters[index];
                      return _buildChapterPage(p, chapter);
                    },
                  ),
                ),

                // Bottom Progress Dots & Next / Start Button
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF0A1020).withValues(alpha: 0.0),
                        const Color(0xFF0A1020).withValues(alpha: 0.96),
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      // Chapter dots
                      Row(
                        children: List.generate(_chapters.length, (i) {
                          final active = i == _currentPage;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 260),
                            margin: const EdgeInsets.only(left: 6),
                            width: active ? 26 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: active
                                  ? const Color(0xFFE9C46A)
                                  : const Color(0xFFE9C46A).withValues(alpha: 0.28),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          );
                        }),
                      ),
                      const Spacer(),
                      if (_currentPage > 0)
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: IconButton(
                            onPressed: () {
                              _pageController.previousPage(
                                duration: const Duration(milliseconds: 380),
                                curve: Curves.easeOutCubic,
                              );
                            },
                            style: IconButton.styleFrom(
                              backgroundColor:
                                  const Color(0xFFE9C46A).withValues(alpha: 0.14),
                              foregroundColor: const Color(0xFFF6DFAB),
                            ),
                            icon: const Icon(Icons.arrow_back_rounded, size: 19),
                          ),
                        ),
                      ElevatedButton(
                        onPressed: () {
                          if (!isLast) {
                            _pageController.nextPage(
                              duration: const Duration(milliseconds: 420),
                              curve: Curves.easeOutCubic,
                            );
                          } else {
                            _finishWalkthrough();
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE6C068),
                          foregroundColor: const Color(0xFF171109),
                          elevation: 4,
                          minimumSize: const Size(0, 46),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isLast
                                  ? (widget.replayMode ? 'حفظ والرجوع' : 'ابدأ رحلتك الآن')
                                  : 'التالي',
                              style: GoogleFonts.ibmPlexSansArabic(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              isLast
                                  ? Icons.check_rounded
                                  : Icons.arrow_forward_rounded,
                              size: 17,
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
    );
  }

  Widget _buildChapterPage(AppPalette p, _WalkthroughChapter chapter) {
    final topReserve = chapter.isPrayerSetupSlide ? 186.0 : 254.0;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, topReserve, 20, 18),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
        decoration: BoxDecoration(
          color: const Color(0xFF131E38).withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: const Color(0xFFEAC774).withValues(alpha: 0.34),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.48),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9C46A).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFFE9C46A).withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  chapter.badge,
                  style: GoogleFonts.ibmPlexSansArabic(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFF3D488),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              chapter.title,
              style: GoogleFonts.amiri(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: const Color(0xFFFDF5E6),
                height: 1.28,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              chapter.subtitle,
              style: GoogleFonts.ibmPlexSansArabic(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: const Color(0xFFE5BF6B),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              chapter.description,
              style: GoogleFonts.ibmPlexSansArabic(
                fontSize: 13,
                color: const Color(0xFFDCD0BC),
                height: 1.7,
              ),
            ),
            if (chapter.highlights.isNotEmpty) ...[
              const SizedBox(height: 14),
              ...chapter.highlights.map(
                (h) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A2746),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFEAC774).withValues(alpha: 0.22),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(h.icon, size: 18, color: const Color(0xFFE8C471)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            h.text,
                            style: GoogleFonts.ibmPlexSansArabic(
                              fontSize: 12.2,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFFF5ECDC),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            if (chapter.isPrayerSetupSlide) ...[
              const SizedBox(height: 14),
              TextField(
                controller: _firstNameCtrl,
                onChanged: (_) => setState(() {}),
                style: GoogleFonts.ibmPlexSansArabic(
                  color: const Color(0xFFFDF5E6),
                  fontSize: 14,
                ),
                decoration: InputDecoration(
                  hintText: 'اكتب اسمك الأول (مثال: كيرلس، مريم، مينا...)',
                  hintStyle: GoogleFonts.ibmPlexSansArabic(
                    color: const Color(0xFF9E8E76),
                    fontSize: 12.5,
                  ),
                  filled: true,
                  fillColor: const Color(0xFF1A2746),
                  prefixIcon: const Icon(
                    Icons.person_outline_rounded,
                    color: Color(0xFFE8C471),
                    size: 20,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: const Color(0xFFE6C275).withValues(alpha: 0.3),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: Color(0xFFE8C471),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Theme(
                data: Theme.of(context).copyWith(
                  extensions: [AppPalette.darkCharcoal],
                ),
                child: PrayerRemindersConfigurator(
                  previewUserName: _firstNameCtrl.text,
                  compact: true,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SanctuaryJourneyBackdropPainter extends CustomPainter {
  final double floatPhase;
  final double pageProgress;
  final Offset lightOriginNormalized;

  _SanctuaryJourneyBackdropPainter({
    required this.floatPhase,
    required this.pageProgress,
    required this.lightOriginNormalized,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(
      size.width * lightOriginNormalized.dx,
      size.height * lightOriginNormalized.dy,
    );

    // 1. Dynamic Sanctuary Radial Glow following Christ's movement
    final bgPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment(
          (lightOriginNormalized.dx - 0.5) * 2,
          (lightOriginNormalized.dy - 0.5) * 2,
        ),
        radius: 1.05,
        colors: const [
          Color(0xFF213768),
          Color(0xFF111C38),
          Color(0xFF090F1E),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // 2. Gentle Volumetric Golden Light Beams radiating from Christ's Halo
    final beamPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFFF3D283).withValues(alpha: 0.14),
          const Color(0xFFC99B3B).withValues(alpha: 0.02),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.75));

    for (int i = -1; i <= 1; i++) {
      final spread = (i * 95.0) + math.sin(floatPhase * 2 * math.pi + i) * 18;
      final path = Path()
        ..moveTo(origin.dx, origin.dy)
        ..lineTo(origin.dx + spread - 55, size.height * 0.72)
        ..lineTo(origin.dx + spread + 55, size.height * 0.72)
        ..close();
      canvas.drawPath(path, beamPaint);
    }

    // 3. Delicate Celestial Journey Arc behind Christ
    final arcPaint = Paint()
      ..color = const Color(0xFFE6C275).withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final arcPath = Path()
      ..moveTo(-20, size.height * 0.28)
      ..quadraticBezierTo(
        size.width * (0.5 + (pageProgress - 0.5) * 0.25),
        size.height * 0.08,
        size.width + 20,
        size.height * 0.28,
      );
    canvas.drawPath(arcPath, arcPaint);

    // 4. Drifting Golden Incense & Light Motes floating softly upward
    const moteCount = 26;
    for (int i = 0; i < moteCount; i++) {
      final seed = (i * 0.371) % 1.0;
      final xBase = ((i * 73.1) % 100) / 100.0;
      final yNorm = (1.0 - ((floatPhase + seed) % 1.0));
      final sway = math.sin((floatPhase * 2 * math.pi) + i) * 14.0;
      final cx = xBase * size.width + sway;
      final cy = yNorm * size.height * 0.85;
      final alpha = (math.sin(yNorm * math.pi) * 0.34).clamp(0.0, 0.38);
      final r = 1.2 + (i % 3) * 0.75;
      canvas.drawCircle(
        Offset(cx, cy),
        r,
        Paint()..color = const Color(0xFFF6DB92).withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SanctuaryJourneyBackdropPainter oldDelegate) =>
      oldDelegate.floatPhase != floatPhase ||
      oldDelegate.pageProgress != pageProgress ||
      oldDelegate.lightOriginNormalized != lightOriginNormalized;
}

class _OrbitHaloRaysPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final ringPaint = Paint()
      ..color = const Color(0xFFF1CE7E).withValues(alpha: 0.30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas.drawCircle(center, size.width * 0.44, ringPaint);

    final rayPaint = Paint()
      ..color = const Color(0xFFF1CE7E).withValues(alpha: 0.24)
      ..strokeWidth = 1.0;
    const count = 28;
    for (int i = 0; i < count; i++) {
      final a = (i * 2 * math.pi) / count;
      final r1 = size.width * 0.42;
      final r2 = i.isEven ? size.width * 0.50 : size.width * 0.465;
      canvas.drawLine(
        Offset(center.dx + r1 * math.cos(a), center.dy + r1 * math.sin(a)),
        Offset(center.dx + r2 * math.cos(a), center.dy + r2 * math.sin(a)),
        rayPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
