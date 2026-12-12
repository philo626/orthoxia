import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sacred_section_banner.dart';
import '../bible/bible_explorer_view.dart';
import '../bible/bible_reading_plans_view.dart';
import '../search/global_smart_search_view.dart';
import 'books_library_view.dart';

/// Clean Bento Scripture & Library Hub («الكتاب والمكتبة») — ZERO hanging top TabBar!
/// Highlights the Full 73-Book Bible + Smart Reading Plans right at the top, followed by
/// 3 calm, spacious library gateways (Patristic Tafsirs, Illustrated Books, 420+ Archive).
class ScriptureLibraryHubView extends StatefulWidget {
  final ValueNotifier<int>? externalTabNotifier;

  const ScriptureLibraryHubView({super.key, this.externalTabNotifier});

  @override
  State<ScriptureLibraryHubView> createState() => _ScriptureLibraryHubViewState();
}

class _ScriptureLibraryHubViewState extends State<ScriptureLibraryHubView> {
  @override
  void initState() {
    super.initState();
    widget.externalTabNotifier?.addListener(_onExternalTabRequest);
  }

  void _onExternalTabRequest() {
    final target = widget.externalTabNotifier?.value ?? 0;
    if (!mounted || target == 0) return;
    if (target == 1) {
      Navigator.push(context, luxeRoute(const BooksLibraryView(singleTabIndex: 1)));
    } else if (target == 2) {
      Navigator.push(context, luxeRoute(const BooksLibraryView(singleTabIndex: 0)));
    } else if (target == 3) {
      Navigator.push(context, luxeRoute(const BooksLibraryView(singleTabIndex: 2)));
    }
    widget.externalTabNotifier?.value = 0;
  }

  @override
  void dispose() {
    widget.externalTabNotifier?.removeListener(_onExternalTabRequest);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
          children: [
            // Clean Masthead (Zero top TabBar!)
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'الكتاب والمكتبة',
                        style: AppTypography.sacred(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                          height: 1.15,
                        ),
                      ),
                      Text(
                        '٧٣ سفراً • تفاسير الآباء • خطط ذكية • مكتبة الكتب',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.ui(fontSize: 12, color: p.inkSecondary),
                      ),
                    ],
                  ),
                ),
                LuxeCircleButton(
                  icon: Icons.search_rounded,
                  size: 38,
                  tooltip: 'بحث شامل',
                  onTap: () => Navigator.push(
                    context,
                    luxeRoute(const GlobalSmartSearchView()),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // 1. Hero Illuminated Holy Bible Card (73 Books + Smart Reading Plans)
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: p.goldBorder, width: 1.3),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: p.isDark ? 0.35 : 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(21),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Image.asset(
                        'assets/images/bible_cover.jpg',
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
                              const Color(0xFF16274D).withValues(alpha: 0.54),
                              const Color(0xFF0A1020).withValues(alpha: 0.94),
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
                              const CopticCross(size: 16, color: Color(0xFFEAC774)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'الكتاب المقدس كاملاً (٧٣ سفراً)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFFF3D591),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'العهد القديم والجديد والأسفار القانونية الثانية',
                            style: GoogleFonts.amiri(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'بالتفاسير الأرثوذكسية، التمييز بالألوان، المفضلة، ومصمّم خطط القراءة مع الأصدقاء.',
                            style: GoogleFonts.cairo(
                              fontSize: 11.5,
                              color: const Color(0xFFD5DFEE),
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    Navigator.push(
                                      context,
                                      luxeRoute(const BibleExplorerView(embedded: false)),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFEAC774),
                                    foregroundColor: const Color(0xFF0A1020),
                                    padding: const EdgeInsets.symmetric(vertical: 11),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                  ),
                                  icon: const Icon(Icons.menu_book_rounded, size: 17),
                                  label: Text(
                                    'اقرأ الكتاب الآن',
                                    style: GoogleFonts.cairo(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    Navigator.push(
                                      context,
                                      luxeRoute(const BibleReadingPlansView()),
                                    );
                                  },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFFF3D591),
                                    side: const BorderSide(color: Color(0xFFEAC774)),
                                    padding: const EdgeInsets.symmetric(vertical: 11),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                  ),
                                  icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                                  label: Text(
                                    'خطط القراءة',
                                    style: GoogleFonts.cairo(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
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

            const SizedBox(height: 18),

            // 2. Three Spacious Library Gateways
            Row(
              children: [
                CopticCross(size: 13, color: p.gold),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'المكتبة القبطية والتفاسير',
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
            const SizedBox(height: 10),
            // Flagship Illustrated Gateway: 24 Authors & 6 Orthodox Church Centers!
            PressScale(
              scale: 0.985,
              onTap: () {
                HapticFeedback.selectionClick();
                Navigator.push(
                  context,
                  luxeRoute(const BooksLibraryView(initialTabIndex: 3)),
                );
              },
              child: const SacredSectionBanner(
                imageAsset: 'assets/images/banner_orthodox_library.jpg',
                title: 'المؤلفون والمراكز الكنسية',
                subtitle: '٢٤ مؤلفاً وأباً • باناريون • المركز الآبائي • مدرسة الإسكندرية • إسبورتنج',
                badge: '٧٥٠+ كتاب',
                height: 126,
                margin: EdgeInsets.only(bottom: 12),
              ),
            ),
            _libraryCard(
              p,
              icon: Icons.school_rounded,
              title: 'تفاسير الآباء (٧٣ سفراً)',
              subtitle: 'تفسير القمص تادرس يعقوب ملطي والقمص أنطونيوس فكري لكل سفر وإصحاح',
              badge: '٧٣ سفراً',
              accent: p.gold,
              imageAsset: 'assets/images/home_treasures_manuscript.jpg',
              onTap: () => Navigator.push(
                context,
                luxeRoute(const BooksLibraryView(singleTabIndex: 1)),
              ),
            ),
            _libraryCard(
              p,
              icon: Icons.auto_stories_rounded,
              title: 'الكتب القبطية المصوّرة',
              subtitle: 'مكتبة كتب روحية وعقائدية وآبائية بتصفّح مصوّر بصفحاتها وأغلفتها',
              badge: '٢٤٠+ كتاب',
              accent: const Color(0xFF4C8ED0),
              imageAsset: 'assets/images/home_bustan_rohban.jpg',
              onTap: () => Navigator.push(
                context,
                luxeRoute(const BooksLibraryView(singleTabIndex: 0)),
              ),
            ),
            _libraryCard(
              p,
              icon: Icons.public_rounded,
              title: 'المكتبة الأرثوذكسية الشاملة',
              subtitle: 'بحث مباشر في أكثر من ٧٥٠ كتاباً ومرجعاً كنسياً موثّقاً',
              badge: '٧٥٠+ مرجع',
              accent: const Color(0xFF3E8E63),
              imageAsset: 'assets/images/home_church_history.jpg',
              onTap: () => Navigator.push(
                context,
                luxeRoute(const BooksLibraryView(singleTabIndex: 2)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _libraryCard(
    AppPalette p, {
    required IconData icon,
    required String title,
    required String subtitle,
    required String badge,
    required Color accent,
    required String imageAsset,
    required VoidCallback onTap,
  }) {
    return PressScale(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 11),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.border),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: SizedBox(
                width: 54,
                height: 54,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      imageAsset,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: accent.withValues(alpha: p.isDark ? 0.18 : 0.12),
                      ),
                    ),
                    Container(
                      color: const Color(0xFF0A1226).withValues(alpha: 0.42),
                    ),
                    Center(child: Icon(icon, size: 22, color: const Color(0xFFEAC774))),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: GoogleFonts.cairo(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          badge,
                          style: GoogleFonts.cairo(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 11.2,
                      color: p.inkMuted,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_left_rounded, size: 20, color: p.inkMuted),
          ],
        ),
      ),
    );
  }
}
