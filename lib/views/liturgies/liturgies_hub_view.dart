import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/services/coptic_calendar_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../models/liturgy_model.dart';
import '../../providers/liturgy_provider.dart';
import '../liturgical/fractions_library_view.dart';
import '../liturgical/raising_of_incense_view.dart';
import 'liturgy_reader_view.dart';
import 'widgets/liturgy_seasonal_sheet.dart';

/// «الخولاجي والقداسات الإلهية» — Illuminated Royal Kholagy Sanctuary Hub
/// Showcases the 3 complete canonical Coptic Liturgies (St. Basil, St. Gregory, St. Cyril)
/// with custom Neo-Coptic artworks, live daily Katameros readings & Synaxarium integration,
/// and instant access to Raising of Incense, 12 Seasonal Rites, and 39 Fractions.
class LiturgiesHubView extends StatefulWidget {
  const LiturgiesHubView({super.key});

  @override
  State<LiturgiesHubView> createState() => _LiturgiesHubViewState();
}

class _LiturgiesHubViewState extends State<LiturgiesHubView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LiturgyProvider>().loadLiturgies();
    });
  }

  void _openLiturgy(Liturgy liturgy, {int initialSection = 0}) {
    HapticFeedback.selectionClick();
    context.read<LiturgyProvider>().selectLiturgy(liturgy);
    Navigator.push(
      context,
      luxeRoute(LiturgyReaderView(initialSectionIndex: initialSection)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final liturgyProvider = context.watch<LiturgyProvider>();
    final liturgies = liturgyProvider.liturgies;
    final copticToday = CopticCalendarService.todayLiturgical();
    final isVespers = CopticCalendarService.isAfterVespers();

    return Scaffold(
      backgroundColor: p.canvas,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (p.isDark)
            Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -0.65),
                  radius: 1.15,
                  colors: [
                    Color(0xFF1F315D),
                    Color(0xFF111C38),
                    Color(0xFF0A1020),
                  ],
                ),
              ),
            ),
          SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  backgroundColor: Colors.transparent,
                  foregroundColor: p.ink,
                  pinned: true,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  title: Text(
                    'الخولاجي والقداسات الإلهية',
                    style: GoogleFonts.amiri(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                ),

                if (liturgyProvider.isLoading)
                  SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator(color: p.accent)),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 36),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // 1. Illuminated Sanctuary Hero Card with Neo-Coptic Cherubic Altar Painting
                        _buildSanctuaryHeroBanner(p, copticToday, isVespers),

                        const SizedBox(height: 14),

                        // 2. Quick Liturgical Companions Row (Raising of Incense, Seasonal Rites, Fractions)
                        Row(
                          children: [
                            Expanded(
                              child: _quickActionTile(
                                p,
                                icon: Icons.local_fire_department_rounded,
                                title: 'رفع البخور',
                                subtitle: 'عشية وباكر',
                                accent: const Color(0xFFEAC774),
                                onTap: () => Navigator.push(
                                  context,
                                  luxeRoute(const RaisingOfIncenseView()),
                                ),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: _quickActionTile(
                                p,
                                icon: Icons.auto_awesome_rounded,
                                title: 'طقس اليوم',
                                subtitle: '١٢ مناسبة',
                                accent: const Color(0xFF5B9BF0),
                                onTap: () => LiturgySeasonalSheet.show(context),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: _quickActionTile(
                                p,
                                icon: Icons.menu_book_rounded,
                                title: 'مكتبة القِسَم',
                                subtitle: '٣٩ قسمة',
                                accent: const Color(0xFF5EC295),
                                onTap: () => Navigator.push(
                                  context,
                                  luxeRoute(const FractionsLibraryView()),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        Row(
                          children: [
                            CopticCross(size: 14, color: p.gold),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'القداسات الإلهية الكاملة (شاملة قراءات اليوم):',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: p.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        if (liturgies.isEmpty)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'جاري تحميل بيانات القداسات...',
                                style: GoogleFonts.cairo(color: p.inkMuted),
                              ),
                            ),
                          )
                        else
                          for (int i = 0; i < liturgies.length; i++)
                            _buildIllustratedLiturgyCard(context, p, liturgies[i], i),
                      ]),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSanctuaryHeroBanner(
    AppPalette p,
    CopticDate copticToday,
    bool isVespers,
  ) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: p.goldBorder, width: 1.3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: p.isDark ? 0.38 : 0.10),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/liturgy_anaphora_cherubim.jpg',
                fit: BoxFit.cover,
              ),
            ),
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFF16274D).withValues(alpha: 0.45),
                      const Color(0xFF0E1830).withValues(alpha: 0.88),
                      const Color(0xFF0A1020).withValues(alpha: 0.96),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAC774).withValues(alpha: 0.20),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: const Color(0xFFEAC774).withValues(alpha: 0.65),
                          ),
                        ),
                        child: const CopticCross(size: 20, color: Color(0xFFF6DC97)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${copticToday.formatted}${isVespers ? ' • توقيت عشية' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.cairo(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFFF3D591),
                              ),
                            ),
                            Text(
                              copticToday.seasonName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.amiri(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                height: 1.15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'القداسات الثلاثة كاملة بالعربي والمعرب والقبطي والإنجليزي — مدمج بداخلها قراءات البولس والكاثوليكون والإبركسيس والسنكسار ومزمور وإنجيل اليوم تلقائياً بدون إنترنت.',
                    style: GoogleFonts.cairo(
                      fontSize: 11.3,
                      color: const Color(0xFFD5DFEE),
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 320.ms).slideY(begin: 0.05, end: 0);
  }

  Widget _quickActionTile(
    AppPalette p, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return PressScale(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: p.isDark
                ? [const Color(0xFF192647), const Color(0xFF101930)]
                : [Colors.white, const Color(0xFFF8F4EB)],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accent.withValues(alpha: 0.42)),
        ),
        child: Column(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: p.isDark ? 0.18 : 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 19, color: accent),
            ),
            const SizedBox(height: 7),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: p.ink,
              ),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.cairo(fontSize: 10, color: p.inkMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIllustratedLiturgyCard(
    BuildContext context,
    AppPalette p,
    Liturgy liturgy,
    int idx,
  ) {
    final (
      Color accentColor,
      String whenPrayed,
      String badge,
      String artAsset,
    ) = switch (liturgy.type) {
      'basil' => (
          const Color(0xFFEAC774),
          'يُصلّى طوال أيام السنة والأصوام — القداس الأساسي في الكنيسة القبطية',
          'الأشهر طوال السنة',
          'assets/images/thumb_basil.jpg',
        ),
      'gregory' => (
          const Color(0xFFE07A84),
          'يُصلّى في الأعياد السيدية الكبرى (الميلاد • الغطاس • القيامة) — موجه للابن',
          'الأعياد السيدية',
          'assets/images/thumb_gregory.jpg',
        ),
      _ => (
          const Color(0xFF5B9BF0),
          'يُصلّى في الصوم الكبير وشهر كيهك — قداس مارمرقس والبابا كيرلس',
          'الصوم وكيهك',
          'assets/images/thumb_cyril.jpg',
        ),
    };

    final totalVerses =
        liturgy.sections.fold<int>(0, (sum, s) => sum + s.verses.length);

    return PressScale(
      onTap: () => _openLiturgy(liturgy),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.58),
            width: 1.25,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: p.isDark ? 0.38 : 0.10),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Lush Neo-Coptic Artwork Header Banner
              SizedBox(
                height: 150,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      artAsset,
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                    ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            const Color(0xFF0A1020).withValues(alpha: 0.18),
                            const Color(0xFF101930).withValues(alpha: 0.72),
                            const Color(0xFF0E172E).withValues(alpha: 0.96),
                          ],
                          stops: const [0.0, 0.58, 1.0],
                        ),
                      ),
                    ),
                    // Top Badges
                    Positioned(
                      top: 12,
                      right: 12,
                      left: 12,
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0A1020).withValues(alpha: 0.78),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: accentColor.withValues(alpha: 0.75),
                              ),
                            ),
                            child: Text(
                              badge,
                              style: GoogleFonts.cairo(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: accentColor,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0A1020).withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${liturgy.sections.length} محطات • $totalVerses فقرة',
                              style: GoogleFonts.cairo(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFFE7EEF9),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Bottom Title over Artwork
                    Positioned(
                      bottom: 12,
                      right: 14,
                      left: 14,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            liturgy.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.amiri(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Sapphire Glass Info & Quick Stage Jump Footer
              Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                decoration: BoxDecoration(
                  color: p.isDark ? const Color(0xFF131D34) : p.surface,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      whenPrayed,
                      style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        color: p.inkSecondary,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 11),
                    // Instant Quick-Jump Stage Chips (Offering | Readings | Anaphora | Communion)
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _stageJumpPill(
                          p,
                          label: '١. تقديم الحمل',
                          accent: accentColor,
                          onTap: () => _openLiturgy(liturgy, initialSection: 0),
                        ),
                        _stageJumpPill(
                          p,
                          label: '٢. قراءات اليوم',
                          accent: accentColor,
                          onTap: () => _openLiturgy(
                            liturgy,
                            initialSection:
                                2.clamp(0, liturgy.sections.length - 1),
                          ),
                        ),
                        _stageJumpPill(
                          p,
                          label: '٣. الأنافورا',
                          accent: accentColor,
                          onTap: () => _openLiturgy(
                            liturgy,
                            initialSection:
                                6.clamp(0, liturgy.sections.length - 1),
                          ),
                        ),
                        _stageJumpPill(
                          p,
                          label: '٤. القسمة والتناول',
                          accent: accentColor,
                          onTap: () => _openLiturgy(
                            liturgy,
                            initialSection:
                                (liturgy.sections.length - 2).clamp(0, liturgy.sections.length - 1),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(delay: (idx * 70).ms, duration: 320.ms).slideY(begin: 0.05, end: 0);
  }

  Widget _stageJumpPill(
    AppPalette p, {
    required String label,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9.5, vertical: 5),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: p.isDark ? 0.14 : 0.10),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: accent.withValues(alpha: 0.38)),
        ),
        child: Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 10.5,
            fontWeight: FontWeight.bold,
            color: p.isDark ? const Color(0xFFF6DC97) : p.ink,
          ),
        ),
      ),
    );
  }
}
