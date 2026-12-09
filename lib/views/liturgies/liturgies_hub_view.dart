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

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final liturgyProvider = context.watch<LiturgyProvider>();
    final liturgies = liturgyProvider.liturgies;
    final copticToday = CopticCalendarService.getTodayCopticDate();

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'الخولاجي والقداسات الإلهية',
          style: GoogleFonts.amiri(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: p.ink,
          ),
        ),
      ),
      body: liturgyProvider.isLoading
          ? Center(child: CircularProgressIndicator(color: p.accent))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
              children: [
                // Today's Liturgical Season Banner
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: p.isDark
                          ? [
                              const Color(0xFF1A2540),
                              const Color(0xFF0E1628),
                            ]
                          : [
                              p.goldSoft,
                              p.surface,
                            ],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: p.goldBorder, width: 1.2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: p.goldSoft,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: p.goldBorder),
                            ),
                            child: CopticCross(size: 22, color: p.gold),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  copticToday.formatted,
                                  style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: p.gold,
                                  ),
                                ),
                                Text(
                                  copticToday.seasonName,
                                  style: GoogleFonts.amiri(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: p.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'القداسات الإلهية الثلاثة مرتّبة بالمراحل الأربع (تقدمة الحمل • قداس الكلمة • قداس المؤمنين • التناول) مع فصل واضح لأدوار الكاهن والشماس والشعب.',
                        style: GoogleFonts.cairo(
                          fontSize: 11.5,
                          color: p.inkSecondary,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 320.ms).slideY(begin: 0.06, end: 0),

                const SizedBox(height: 14),

                // Quick Liturgical Companions Row (Raising of Incense, Seasonal Rites, Fractions)
                Row(
                  children: [
                    Expanded(
                      child: _quickActionTile(
                        p,
                        icon: Icons.local_fire_department_rounded,
                        title: 'رفع البخور',
                        subtitle: 'عشية وباكر',
                        onTap: () => Navigator.push(
                          context,
                          luxeRoute(const RaisingOfIncenseView()),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _quickActionTile(
                        p,
                        icon: Icons.auto_awesome_rounded,
                        title: 'طقس اليوم',
                        subtitle: 'المردات والأواشي',
                        onTap: () => LiturgySeasonalSheet.show(context),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _quickActionTile(
                        p,
                        icon: Icons.menu_book_rounded,
                        title: 'القِسَم',
                        subtitle: '٣٩ قسمة موسمية',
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
                    Text(
                      'اختر القداس الإلهي:',
                      style: GoogleFonts.cairo(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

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
                  ...liturgies.map((liturgy) => _buildLiturgyCard(context, p, liturgy)),
              ],
            ),
    );
  }

  Widget _quickActionTile(
    AppPalette p, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.border),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: p.gold),
            const SizedBox(height: 6),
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

  Widget _buildLiturgyCard(BuildContext context, AppPalette p, Liturgy liturgy) {
    final (Color accentColor, String whenPrayed, String badge) = switch (liturgy.type) {
      'basil' => (
          p.gold,
          'يُصلّى طوال أيام السنة والأصوام — القداس الأكثر استخداماً في الكنيسة',
          'الأساسي طوال السنة',
        ),
      'gregory' => (
          p.crimson,
          'يُصلّى في الأعياد السيدية الكبرى (الميلاد • الغطاس • القيامة) — موجه للابن',
          'الأعياد السيدية',
        ),
      _ => (
          const Color(0xFF3B7DD8),
          'يُصلّى في الصوم الكبير وشهر كيهك — قداس مارمرقس الرسول والبابا كيرلس',
          'الصوم الكبير وكيهك',
        ),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            HapticFeedback.selectionClick();
            context.read<LiturgyProvider>().selectLiturgy(liturgy);
            Navigator.push(
              context,
              luxeRoute(const LiturgyReaderView()),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border(
                right: BorderSide(color: accentColor, width: 4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: p.isDark ? 0.18 : 0.12),
                        borderRadius: BorderRadius.circular(10),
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
                    Text(
                      '${liturgy.sections.length} محطات رئيسية',
                      style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  liturgy.title,
                  style: GoogleFonts.amiri(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  whenPrayed,
                  style: GoogleFonts.cairo(
                    fontSize: 11.5,
                    color: p.inkSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.menu_book_rounded, size: 15, color: accentColor),
                    const SizedBox(width: 6),
                    Text(
                      'افتح القداس الآن (مرتّب بالمراحل والأدوار)',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.chevron_left_rounded, size: 20, color: accentColor),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
