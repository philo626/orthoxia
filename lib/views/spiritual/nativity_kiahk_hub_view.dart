import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/services/nativity_kiahk_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sacred_section_banner.dart';

/// Complete Seasonal Sanctuary for the Coptic Nativity Fast (43 Days) & Month of Kiahk:
/// - Tab 0: ٤٣ نجمة نحو المزود (43 Daily Bethlehem Stars + Prophecies + Practices)
/// - Tab 1: خيمة كيهك (7 & 4 Vigil Guide + 8 Virgin Mary Symbols + 6 Madayeh + Marian Praise Counter)
/// - Tab 2: آحاد كيهك الأربعة (The 4 Annunciation Sundays Journey)
/// - Tab 3: صانع كروت المعايدة وستوري كيهك والميلاد (5 High-Res Exportable Coptic Templates)
class NativityKiahkHubView extends StatefulWidget {
  final int initialTabIndex;

  const NativityKiahkHubView({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  State<NativityKiahkHubView> createState() => _NativityKiahkHubViewState();
}

class _NativityKiahkHubViewState extends State<NativityKiahkHubView>
    with TickerProviderStateMixin {
  late final TabController _tabController;
  late final AnimationController _starTwinkleCtrl;
  final StorageService _storage = StorageService();
  final GlobalKey _cardBoundaryKey = GlobalKey();
  final TextEditingController _senderNameCtrl = TextEditingController();

  late NativitySeasonStatus _status;
  Set<int> _litStars = <int>{};
  int _praiseCount = 0;
  int _praiseModeIdx = 0; // 0: السلام لكِ يا مريم | 1: سبّحوا الرب
  int _selectedCardTemplateIdx = 0;
  bool _isStoryAspect = false; // false = 4:5 greeting card, true = 9:16 story
  bool _exportingCard = false;

  static const List<({String title, String phrase, String coptic})> _praiseModes = [
    (
      title: 'السلام لكِ يا مريم',
      phrase: 'السلام لكِ يا مريم، يا أم الله القدوس، اشفعي فينا.',
      coptic: 'Ⲭⲉⲣⲉ ⲛⲉ Ⲙⲁⲣⲓⲁ Ϯⲑⲉⲟⲧⲟⲕⲟⲥ',
    ),
    (
      title: 'تسبحة كيهك (سبّحوا الرب)',
      phrase: 'سبّحوا الرب يا جميع الأمم وباركوه يا جميع الشعوب.',
      coptic: 'Ⲥ̀ⲙⲟⲩ ⲉ̀Ⲡ̀ϭⲟⲓⲥ ⲛⲓⲉⲑⲛⲟⲥ ⲧⲏⲣⲟⲩ',
    ),
  ];

  static const List<
      ({
        String label,
        String badge,
        String headline,
        String verse,
        String ref,
        String imageAsset,
        Color tintTop,
        Color tintBottom,
      })> _cardTemplates = [
    (
      label: 'نجمة بيت لحم',
      badge: 'صوم الميلاد المجيد',
      headline: 'صوم ميلاد مبارك ومليان سلام',
      verse: '«أَمَّا أَنْتِ يَا بَيْتَ لَحْمَ أَفْرَاتَةَ... فَمِنْكِ يَخْرُجُ لِي الَّذِي يَكُونُ مُتَسَلِّطاً»',
      ref: 'ميخا ٥: ٢',
      imageAsset: 'assets/images/banner_nativity_fast.jpg',
      tintTop: Color(0xFF0E1D3F),
      tintBottom: Color(0xFF070E1F),
    ),
    (
      label: 'خيمة كيهك',
      badge: 'شهر كيهك المبارك',
      headline: 'بركة السيدة العذراء وشهر التسبحة',
      verse: '«تُعَظِّمُ نَفْسِي الرَّبَّ، وَتَبْتَهِجُ رُوحِي بِاللهِ مُخَلِّصِي»',
      ref: 'لوقا ١: ٤٦–٤٧',
      imageAsset: 'assets/images/banner_kiahk_tent.jpg',
      tintTop: Color(0xFF122147),
      tintBottom: Color(0xFF081024),
    ),
    (
      label: 'عمانوئيل الله معنا',
      badge: 'أيقونة الميلاد',
      headline: 'ليولد المسيح في قلوبنا وبيوتنا',
      verse: '«هَا الْعَذْرَاءُ تَحْبَلُ وَتَلِدُ ابْناً وَتَدْعُو اسْمَهُ عِمَّانُوئِيلَ»',
      ref: 'إشعياء ٧: ١٤',
      imageAsset: 'assets/images/christ_nativity.jpg',
      tintTop: Color(0xFF1A162B),
      tintBottom: Color(0xFF090C19),
    ),
    (
      label: 'عيد الميلاد المجيد',
      badge: 'إخريستوس آفماسي',
      headline: 'المسيح وُلد — كل عام وأنتم بخير!',
      verse: '«إِنَّهُ وُلِدَ لَكُمُ الْيَوْمَ فِي مَدِينَةِ دَاوُدَ مُخَلِّصٌ هُوَ الْمَسِيحُ الرَّبُّ»',
      ref: 'لوقا ٢: ١١',
      imageAsset: 'assets/images/banner_nativity_fast.jpg',
      tintTop: Color(0xFF23131A),
      tintBottom: Color(0xFF0C0A14),
    ),
    (
      label: 'تسبحة الملائكة',
      badge: 'سلام على الأرض',
      headline: 'المجد لله في الأعالي وعلى الأرض السلام',
      verse: '«الْمَجْدُ للهِ فِي الأَعَالِي، وَعَلَى الأَرْضِ السَّلاَمُ، وَبِالنَّاسِ الْمَسَرَّةُ»',
      ref: 'لوقا ٢: ١٤',
      imageAsset: 'assets/images/home_cathedral_dome.jpg',
      tintTop: Color(0xFF0E1D3F),
      tintBottom: Color(0xFF091229),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _status = NativityKiahkService.getStatus();
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 3),
    );
    _starTwinkleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    if (_storage.hasCustomUserName()) {
      _senderNameCtrl.text = _storage.getUserName().trim();
    }
    _loadSavedProgress();
  }

  Future<void> _loadSavedProgress() async {
    final stars = await NativityKiahkService.loadLitStars();
    final count = await NativityKiahkService.loadKiahkPraiseCount();
    if (!mounted) return;
    setState(() {
      _litStars = stars;
      _praiseCount = count;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _starTwinkleCtrl.dispose();
    _senderNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleStar(int day) async {
    HapticFeedback.mediumImpact();
    final updated = await NativityKiahkService.toggleStarLit(day);
    if (!mounted) return;
    final nowLit = updated.contains(day);
    setState(() => _litStars = updated);
    if (nowLit) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'أضأت نجمة اليوم $day في سماء بيت لحم ✨ (${updated.length} / ٤٣)',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _incrementPraise() async {
    HapticFeedback.selectionClick();
    final next = _praiseCount + 1;
    setState(() => _praiseCount = next);
    await NativityKiahkService.saveKiahkPraiseCount(next);
  }

  Future<void> _resetPraise() async {
    HapticFeedback.lightImpact();
    setState(() => _praiseCount = 0);
    await NativityKiahkService.saveKiahkPraiseCount(0);
  }

  Future<void> _exportAndShareGreetingCard() async {
    if (_exportingCard) return;
    HapticFeedback.mediumImpact();
    setState(() => _exportingCard = true);
    try {
      await Future.delayed(const Duration(milliseconds: 60));
      final boundary = _cardBoundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Card preview not ready');
      }
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw StateError('Failed to encode card PNG');
      }
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/orthodoxia_nativity_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(byteData.buffer.asUint8List());

      final tpl = _cardTemplates[_selectedCardTemplateIdx];
      final sender = _senderNameCtrl.text.trim();
      final shareCaption = sender.isNotEmpty
          ? '${tpl.headline}\n${tpl.verse}\n— $sender\n\nمن تطبيق أرثوذكسيا ✝️✨'
          : '${tpl.headline}\n${tpl.verse}\n\nمن تطبيق أرثوذكسيا ✝️✨';

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: shareCaption,
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تعذّر تصدير الصورة الآن — جرّب مرة أخرى.',
              style: GoogleFonts.cairo(),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _exportingCard = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _status.isNativityFeast
                  ? 'عيد الميلاد المجيد'
                  : 'صوم الميلاد وخيمة كيهك',
              style: GoogleFonts.amiri(
                fontWeight: FontWeight.bold,
                fontSize: 22,
                color: p.ink,
                height: 1.15,
              ),
            ),
            Text(
              '${_status.copticDateLabel} • ${_litStars.length} من ٤٣ نجمة مضيئة',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.cairo(fontSize: 10.8, color: p.inkMuted),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorColor: p.gold,
          indicatorWeight: 2.5,
          labelColor: p.gold,
          unselectedLabelColor: p.inkMuted,
          labelStyle: GoogleFonts.cairo(fontSize: 12.2, fontWeight: FontWeight.bold),
          unselectedLabelStyle: GoogleFonts.cairo(fontSize: 11.8),
          tabs: const [
            Tab(text: '٤٣ نجمة'),
            Tab(text: 'خيمة كيهك'),
            Tab(text: 'آحاد كيهك'),
            Tab(text: 'كروت المعايدة'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildBethlehemStarsTab(p),
          _buildKiahkTentTab(p),
          _buildKiahkSundaysTab(p),
          _buildGreetingCardStudioTab(p),
        ],
      ),
    );
  }

  // ===========================================================================
  // TAB 0: 43 BETHLEHEM STARS TOWARD THE MANGER
  // ===========================================================================
  Widget _buildBethlehemStarsTab(AppPalette p) {
    final todayStar = NativityKiahkService.starForDay(_status.fastDayNumber);
    final isTodayLit = _litStars.contains(todayStar.day);
    final progress = (_litStars.length / 43.0).clamp(0.0, 1.0);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 740),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
          children: [
            // Animated Starry Bethlehem Hero Banner
            _buildAnimatedNativityBanner(),
            const SizedBox(height: 14),

            // Bethlehem Sky Progress Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.goldBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.auto_awesome_rounded, size: 19, color: p.gold),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          'سماء بيت لحم — أضأت ${_litStars.length} من ٤٣ نجمة',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: p.goldSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${(progress * 100).round()}%',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: p.gold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 7,
                      backgroundColor: p.surfaceSubtle,
                      valueColor: AlwaysStoppedAnimation<Color>(p.gold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Featured Today's Star Card
            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: p.isDark
                      ? const [Color(0xFF15254A), Color(0xFF0C162E)]
                      : const [Color(0xFFFDF8ED), Color(0xFFF3E8D0)],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: p.goldBorder, width: 1.3),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: p.gold,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'نجمة اليوم (${todayStar.day} / ٤٣)',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF141008),
                          ),
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        isTodayLit ? Icons.star_rounded : Icons.star_border_rounded,
                        color: p.gold,
                        size: 24,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    todayStar.title,
                    style: GoogleFonts.amiri(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.surface.withValues(alpha: p.isDark ? 0.55 : 0.9),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.goldBorder.withValues(alpha: 0.7)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '«${todayStar.prophecyVerse}»',
                          style: GoogleFonts.amiri(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                            height: 1.55,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '— ${todayStar.prophecyRef}',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: p.gold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    todayStar.reflection,
                    style: GoogleFonts.cairo(
                      fontSize: 13,
                      color: p.inkSecondary,
                      height: 1.65,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: p.sage.withValues(alpha: p.isDark ? 0.16 : 0.1),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: p.sage.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.spa_rounded, size: 17, color: p.sage),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'تدريب النهارده: ${todayStar.practice}',
                            style: GoogleFonts.cairo(
                              fontSize: 12.2,
                              fontWeight: FontWeight.w700,
                              color: p.ink,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => _toggleStar(todayStar.day),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isTodayLit ? p.sage : p.gold,
                      foregroundColor:
                          isTodayLit ? Colors.white : const Color(0xFF141008),
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isTodayLit
                              ? Icons.check_circle_rounded
                              : Icons.auto_awesome_rounded,
                          size: 19,
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            isTodayLit
                                ? 'أضأت نجمة اليوم ✓ (اضغط للإلغاء)'
                                : 'أضأت نجمة اليوم ✨',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // 43-Star Interactive Constellation Grid
            Row(
              children: [
                CopticCross(size: 14, color: p.gold),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'خريطة الـ ٤٣ نجمة (اضغط أي يوم للتأمل وإضاءة النجمة)',
                    style: GoogleFonts.cairo(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 0.92,
              ),
              itemCount: NativityKiahkService.allStars.length,
              itemBuilder: (_, idx) {
                final star = NativityKiahkService.allStars[idx];
                final lit = _litStars.contains(star.day);
                final isToday = star.day == _status.fastDayNumber;

                return PressScale(
                  scale: 0.94,
                  onTap: () => _openStarDetailSheet(p, star),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    decoration: BoxDecoration(
                      gradient: lit
                          ? const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFFEAC774), Color(0xFFC49236)],
                            )
                          : null,
                      color: lit ? null : p.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isToday
                            ? p.gold
                            : (lit ? const Color(0xFFFFE5A3) : p.border),
                        width: isToday ? 2.0 : 1.0,
                      ),
                      boxShadow: lit
                          ? [
                              BoxShadow(
                                color: p.gold.withValues(alpha: 0.32),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          lit ? Icons.star_rounded : Icons.star_outline_rounded,
                          size: 19,
                          color: lit
                              ? const Color(0xFF171107)
                              : (isToday ? p.gold : p.inkMuted),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${star.day}',
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: lit ? const Color(0xFF171107) : p.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedNativityBanner() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 162,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/banner_nativity_fast.jpg',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(color: const Color(0xFF0E1B3B)),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFF0A142E).withValues(alpha: 0.25),
                    const Color(0xFF070E20).withValues(alpha: 0.88),
                  ],
                ),
              ),
            ),
            // Gentle Twinkling Bethlehem Stars Overlay
            AnimatedBuilder(
              animation: _starTwinkleCtrl,
              builder: (_, _) => CustomPaint(
                painter: _BethlehemStarsPainter(_starTwinkleCtrl.value),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAC774),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Text(
                            _status.isNativityFeast
                                ? 'إخريستوس آفماسي ✨'
                                : 'فاضل ${_status.daysUntilNativity} يوم على العيد',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF141008),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFEAC774).withValues(alpha: 0.5),
                            ),
                          ),
                          child: Text(
                            _status.copticDateLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFFF6E3B0),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    _status.headlineAr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.amiri(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _status.subtitleAr,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 11.8,
                      color: const Color(0xFFD9E3F5),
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

  void _openStarDetailSheet(AppPalette p, NativityStarDay star) {
    final isLit = _litStars.contains(star.day);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: p.goldBorder)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: p.goldSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: p.goldBorder),
                    ),
                    child: Text(
                      'اليوم ${star.day} من ٤٣',
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: p.gold,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    isLit ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: p.gold,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                star.title,
                style: GoogleFonts.amiri(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: p.surfaceSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.goldBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '«${star.prophecyVerse}»',
                      style: GoogleFonts.amiri(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                        height: 1.55,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '— ${star.prophecyRef}',
                      style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: p.gold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                star.reflection,
                style: GoogleFonts.cairo(
                  fontSize: 13.5,
                  color: p.inkSecondary,
                  height: 1.65,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.sage.withValues(alpha: p.isDark ? 0.16 : 0.1),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Text(
                  '✨ التدريب العملي: ${star.practice}',
                  style: GoogleFonts.cairo(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                    height: 1.55,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await _toggleStar(star.day);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: isLit ? p.sage : p.gold,
                  foregroundColor:
                      isLit ? Colors.white : const Color(0xFF141008),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: Icon(
                  isLit ? Icons.check_circle_rounded : Icons.auto_awesome_rounded,
                  size: 19,
                ),
                label: Text(
                  isLit ? 'مضيئة بالفعل ✓ (إلغاء الإضاءة)' : 'أضأت نجمة اليوم ✨',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // TAB 1: KIAHK TENT (7 & 4 VIGIL • 8 MARY SYMBOLS • 6 MADAYEH • PRAISE COUNTER)
  // ===========================================================================
  Widget _buildKiahkTentTab(AppPalette p) {
    final mode = _praiseModes[_praiseModeIdx];

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 740),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
          children: [
            const SacredSectionBanner(
              imageAsset: 'assets/images/banner_kiahk_tent.jpg',
              title: 'خيمة كيهك — الشهر المريمي',
              subtitle: 'سهرة السبعة والأربعة • رموز العذراء • مدايح كيهك • مسبحة التسبيح',
              badge: '٧ و ٤ المبارك',
              height: 146,
              margin: EdgeInsets.only(bottom: 14),
            ),

            // Interactive Kiahk Marian Praise Counter
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [Color(0xFF142447), Color(0xFF0B1429)],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: const Color(0xFFEAC774).withValues(alpha: 0.65),
                  width: 1.2,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const CopticCross(size: 16, color: Color(0xFFEAC774)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'مسبحة كيهك الهادئة',
                          style: GoogleFonts.amiri(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _resetPraise,
                        child: Text(
                          'تصفير',
                          style: GoogleFonts.cairo(
                            fontSize: 11.5,
                            color: const Color(0xFFEAC774),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: List.generate(_praiseModes.length, (i) {
                      final sel = _praiseModeIdx == i;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(left: i == 0 ? 6 : 0),
                          child: ChoiceChip(
                            showCheckmark: false,
                            selected: sel,
                            selectedColor: const Color(0xFFEAC774),
                            backgroundColor: Colors.white.withValues(alpha: 0.08),
                            label: Center(
                              child: Text(
                                _praiseModes[i].title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: sel
                                      ? const Color(0xFF141008)
                                      : const Color(0xFFE0E8F6),
                                ),
                              ),
                            ),
                            onSelected: (_) => setState(() => _praiseModeIdx = i),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    mode.coptic,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Coptic',
                      fontSize: 16,
                      color: Color(0xFFEAC774),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '«${mode.phrase}»',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.amiri(
                      fontSize: 18,
                      color: Colors.white,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  PressScale(
                    scale: 0.94,
                    onTap: _incrementPraise,
                    child: Container(
                      width: 116,
                      height: 116,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFF3D591), Color(0xFFC59337)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFEAC774).withValues(alpha: 0.4),
                            blurRadius: 20,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$_praiseCount',
                            style: GoogleFonts.cairo(
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF141008),
                              height: 1.1,
                            ),
                          ),
                          Text(
                            'اضغط للتسبيح',
                            style: GoogleFonts.cairo(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF2B200D),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Section 1: Kiahk Madayeh (Night Vigil Reader)
            _sectionHeader(p, 'مدايح كيهك لسهرة الكنيسة والبيت (٦)'),
            const SizedBox(height: 8),
            ...NativityKiahkService.kiahkMadayeh.map(
              (m) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: PressScale(
                  scale: 0.985,
                  onTap: () => _openMadeehaReaderSheet(m),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.goldBorder.withValues(alpha: 0.7)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: p.goldSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(Icons.music_note_rounded, color: p.gold, size: 21),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.title,
                                style: GoogleFonts.amiri(
                                  fontSize: 18.5,
                                  fontWeight: FontWeight.bold,
                                  color: p.ink,
                                ),
                              ),
                              Text(
                                m.occasion,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  color: p.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_left_rounded, color: p.gold),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Section 2: Eight Old Testament Symbols of the Virgin Mary
            _sectionHeader(p, 'رموز وألقاب السيدة العذراء في كيهك (٨)'),
            const SizedBox(height: 8),
            ...NativityKiahkService.virginMarySymbols.map(
              (sym) => Container(
                margin: const EdgeInsets.only(bottom: 9),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.local_fire_department_rounded, size: 18, color: p.gold),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            sym.title,
                            style: GoogleFonts.amiri(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: p.goldSoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            sym.bibleRef,
                            style: GoogleFonts.cairo(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: p.gold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      sym.copticTitle,
                      style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        color: p.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      sym.meaning,
                      style: GoogleFonts.cairo(
                        fontSize: 12.5,
                        color: p.inkSecondary,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Section 3: 7 & 4 Vigil Order Guide
            _sectionHeader(p, 'دليل سهرة السبعة والأربعة (ترتيب تسبحة كيهك)'),
            const SizedBox(height: 8),
            ...NativityKiahkService.sevenAndFourSteps.map(
              (step) => Container(
                margin: const EdgeInsets.only(bottom: 9),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: p.gold,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          step.orderLabel,
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF141008),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            step.title,
                            style: GoogleFonts.cairo(
                              fontSize: 13.2,
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                            ),
                          ),
                          Text(
                            step.copticName,
                            style: const TextStyle(
                              fontFamily: 'Coptic',
                              fontSize: 12.5,
                              color: Color(0xFFC89B3C),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            step.explanation,
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              color: p.inkSecondary,
                              height: 1.55,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openMadeehaReaderSheet(KiahkMadeeha madeeha) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.78,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF122144), Color(0xFF070E20)],
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: Color(0xFFEAC774), width: 1.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAC774).withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const CopticCross(size: 18, color: Color(0xFFEAC774)),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        madeeha.title,
                        style: GoogleFonts.amiri(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFFFFFAF0),
                        ),
                      ),
                      Text(
                        madeeha.occasion,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: const Color(0xFFF3D591),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'مشاركة المديح',
                  icon: const Icon(Icons.share_rounded, color: Color(0xFFEAC774)),
                  onPressed: () {
                    SharePlus.instance.share(
                      ShareParams(
                        text:
                            '${madeeha.title}\n\n${madeeha.stanzas.join('\n\n')}\n\nمن خيمة كيهك — تطبيق أرثوذكسيا ✝️',
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),
            Expanded(
              child: ListView.separated(
                itemCount: madeeha.stanzas.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, idx) => Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFEAC774).withValues(alpha: 0.25),
                    ),
                  ),
                  child: SelectableText(
                    madeeha.stanzas[idx],
                    textAlign: TextAlign.center,
                    style: GoogleFonts.amiri(
                      fontSize: 22,
                      height: 1.75,
                      color: const Color(0xFFFFFAF0),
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

  // ===========================================================================
  // TAB 2: THE 4 KIAHK ANNUNCIATION SUNDAYS (آحاد كيهك الأربعة)
  // ===========================================================================
  Widget _buildKiahkSundaysTab(AppPalette p) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 740),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
          children: [
            const SacredSectionBanner(
              imageAsset: 'assets/images/christ_nativity.jpg',
              title: 'رحلة آحاد كيهك الأربعة',
              subtitle: 'البشارات الأربع من إنجيل لوقا الإصحاح الأول استعداداً للميلاد المجيد',
              badge: 'إنجيل البشارة',
              height: 132,
              margin: EdgeInsets.only(bottom: 14),
            ),
            ...NativityKiahkService.kiahkSundays.map((sun) {
              final isCurrent = _status.isKiahkMonth &&
                  sun.index == _status.currentKiahkSundayIndex;
              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isCurrent ? p.gold : p.border,
                    width: isCurrent ? 1.6 : 1.0,
                  ),
                  boxShadow: p.isDark
                      ? null
                      : [
                          BoxShadow(
                            color: p.shadow,
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: isCurrent ? p.gold : p.goldSoft,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${sun.index + 1}',
                              style: GoogleFonts.cairo(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: isCurrent
                                    ? const Color(0xFF141008)
                                    : p.gold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                sun.title,
                                style: GoogleFonts.amiri(
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                  color: p.ink,
                                ),
                              ),
                              Text(
                                sun.subtitle,
                                style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: p.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isCurrent)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: p.gold,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'الأحد الحالي ✨',
                              style: GoogleFonts.cairo(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFF141008),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: p.surfaceSubtle,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: p.goldBorder.withValues(alpha: 0.6)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sun.keyVerse,
                            style: GoogleFonts.amiri(
                              fontSize: 17.5,
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            sun.gospelRef,
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: p.gold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      sun.theme,
                      style: GoogleFonts.cairo(
                        fontSize: 12.8,
                        color: p.inkSecondary,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: p.sage.withValues(alpha: p.isDark ? 0.16 : 0.09),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.lightbulb_outline_rounded, size: 16, color: p.sage),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              'رسالة الأحد ليك: ${sun.spiritualTakeaway}',
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: p.ink,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // TAB 3: LUXURY COPTIC GREETING CARD & STORY STUDIO
  // ===========================================================================
  Widget _buildGreetingCardStudioTab(AppPalette p) {
    final tpl = _cardTemplates[_selectedCardTemplateIdx];
    final sender = _senderNameCtrl.text.trim();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 740),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 44),
          children: [
            Text(
              'صمّم كارت معايدة أو ستوري كيهك وعيد الميلاد باسمك',
              style: GoogleFonts.amiri(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: p.ink,
              ),
            ),
            Text(
              'اختر القالب واكتب اسمك أو اسم أسرتك وشارك الصورة عالية الجودة فوراً على واتساب وإنستجرام.',
              style: GoogleFonts.cairo(fontSize: 12, color: p.inkSecondary),
            ),
            const SizedBox(height: 12),

            // Format Toggle (4:5 Greeting Card vs 9:16 Story)
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    showCheckmark: false,
                    selected: !_isStoryAspect,
                    selectedColor: p.gold,
                    backgroundColor: p.surface,
                    label: Center(
                      child: Text(
                        'كارت معايدة (واتساب)',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: !_isStoryAspect ? const Color(0xFF141008) : p.ink,
                        ),
                      ),
                    ),
                    onSelected: (_) => setState(() => _isStoryAspect = false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    showCheckmark: false,
                    selected: _isStoryAspect,
                    selectedColor: p.gold,
                    backgroundColor: p.surface,
                    label: Center(
                      child: Text(
                        'ستوري كامل (9:16)',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _isStoryAspect ? const Color(0xFF141008) : p.ink,
                        ),
                      ),
                    ),
                    onSelected: (_) => setState(() => _isStoryAspect = true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Template Selector Chips
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _cardTemplates.length,
                separatorBuilder: (_, _) => const SizedBox(width: 7),
                itemBuilder: (_, idx) {
                  final sel = _selectedCardTemplateIdx == idx;
                  return ChoiceChip(
                    showCheckmark: false,
                    selected: sel,
                    selectedColor: p.accent,
                    backgroundColor: p.surface,
                    label: Text(
                      _cardTemplates[idx].label,
                      style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: sel ? p.onAccent : p.ink,
                      ),
                    ),
                    onSelected: (_) =>
                        setState(() => _selectedCardTemplateIdx = idx),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),

            // Sender Name Input
            TextField(
              controller: _senderNameCtrl,
              onChanged: (_) => setState(() {}),
              style: GoogleFonts.cairo(color: p.ink, fontSize: 14),
              decoration: const InputDecoration(
                hintText: 'اكتب اسمك أو اسم أسرتك (مثال: أسرة مينا ومارينا)',
                prefixIcon: Icon(Icons.edit_rounded, size: 19),
              ),
            ),
            const SizedBox(height: 16),

            // LIVE HIGH-RES EXPORTABLE CARD PREVIEW
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: _isStoryAspect ? 280 : 340,
                ),
                child: RepaintBoundary(
                  key: _cardBoundaryKey,
                  child: AspectRatio(
                    aspectRatio: _isStoryAspect ? 9 / 16 : 4 / 5,
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: const Color(0xFFEAC774),
                          width: 2.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.35),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            tpl.imageAsset,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                Container(color: tpl.tintTop),
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  tpl.tintTop.withValues(alpha: 0.42),
                                  tpl.tintBottom.withValues(alpha: 0.92),
                                ],
                              ),
                            ),
                          ),
                          // Inner Ornamental Gold Manuscript Border
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 18,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFFEAC774)
                                      .withValues(alpha: 0.55),
                                  width: 1.0,
                                ),
                              ),
                              child: Column(
                                children: [
                                  const CopticCross(
                                    size: 24,
                                    color: Color(0xFFEAC774),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEAC774)
                                          .withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: const Color(0xFFEAC774)
                                            .withValues(alpha: 0.6),
                                      ),
                                    ),
                                    child: Text(
                                      tpl.badge,
                                      style: GoogleFonts.cairo(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFFF6E3B0),
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    tpl.headline,
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.amiri(
                                      fontSize: _isStoryAspect ? 24 : 22,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      height: 1.3,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    tpl.verse,
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.amiri(
                                      fontSize: 15.5,
                                      color: const Color(0xFFF3D591),
                                      height: 1.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    tpl.ref,
                                    style: GoogleFonts.cairo(
                                      fontSize: 10,
                                      color: const Color(0xFFCBD5E8),
                                    ),
                                  ),
                                  const Spacer(),
                                  if (sender.isNotEmpty) ...[
                                    Text(
                                      sender,
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.cairo(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFFEAC774),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                  ],
                                  Text(
                                    'أرثوذكسيا • Orthodoxia ✝',
                                    style: GoogleFonts.cairo(
                                      fontSize: 9.5,
                                      color: Colors.white.withValues(alpha: 0.65),
                                    ),
                                  ),
                                ],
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
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _exportingCard ? null : _exportAndShareGreetingCard,
              style: ElevatedButton.styleFrom(
                backgroundColor: p.gold,
                foregroundColor: const Color(0xFF141008),
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_exportingCard)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF141008),
                      ),
                    )
                  else
                    const Icon(Icons.share_rounded, size: 19),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      _exportingCard
                          ? 'جاري تجهيز الصورة عالية الجودة...'
                          : 'حفظ ومشاركة الكارت كصورة الآن',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                      ),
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

  Widget _sectionHeader(AppPalette p, String title) {
    return Row(
      children: [
        CopticCross(size: 14, color: p.gold),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.amiri(
              fontSize: 20.5,
              fontWeight: FontWeight.bold,
              color: p.ink,
            ),
          ),
        ),
      ],
    );
  }
}

/// Delicate twinkling golden starlight painter over the Bethlehem Nativity banner.
class _BethlehemStarsPainter extends CustomPainter {
  final double phase;
  const _BethlehemStarsPainter(this.phase);

  @override
  void paint(Canvas canvas, Size size) {
    const coords = [
      (0.12, 0.22, 2.2),
      (0.24, 0.14, 1.7),
      (0.38, 0.30, 2.5),
      (0.62, 0.18, 2.0),
      (0.76, 0.26, 1.8),
      (0.88, 0.16, 2.3),
      (0.18, 0.44, 1.5),
      (0.48, 0.12, 2.6),
    ];
    for (int i = 0; i < coords.length; i++) {
      final (rx, ry, radius) = coords[i];
      final alpha = 0.28 + 0.55 * (0.5 + 0.5 * math.sin((phase * math.pi * 2) + i));
      final paint = Paint()
        ..color = const Color(0xFFFFEAB0).withValues(alpha: alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8);
      canvas.drawCircle(
        Offset(size.width * rx, size.height * ry),
        radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BethlehemStarsPainter oldDelegate) =>
      oldDelegate.phase != phase;
}
