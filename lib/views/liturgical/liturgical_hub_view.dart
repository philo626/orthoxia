import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/services/coptic_calendar_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../models/katameros_model.dart';
import '../../providers/liturgy_provider.dart';
import '../liturgies/learn_response_view.dart';
import '../liturgies/liturgies_hub_view.dart';
import '../liturgies/liturgy_reader_view.dart';
import '../search/global_smart_search_view.dart';
import '../synaxarium/synaxarium_daily_view.dart';
import '../treasures/madayeh_library_view.dart';
import 'agpeya_view.dart';
import 'church_sacraments_rites_view.dart';
import 'fractions_library_view.dart';
import 'katameros_view.dart';
import 'raising_of_incense_view.dart';
import 'remember_them_view.dart';
import 'tasbeha_pascha_view.dart';

/// Clean Bento Worship Hub («صلواتي والقداسات») — ZERO hanging top TabBar!
/// Organized as a calm, breathable 2x2 Royal Sanctuary Grid + Quick Daily Worship Companions,
/// where every card opens a clean dedicated full-screen reader with predictable native Back.
class LiturgicalHubView extends StatefulWidget {
  final ValueNotifier<int>? externalTabNotifier;

  const LiturgicalHubView({super.key, this.externalTabNotifier});

  @override
  State<LiturgicalHubView> createState() => _LiturgicalHubViewState();
}

class _LiturgicalHubViewState extends State<LiturgicalHubView> {
  KatamerosDay? _katameros;

  @override
  void initState() {
    super.initState();
    widget.externalTabNotifier?.addListener(_onExternalTabRequest);
    _loadKatameros();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LiturgyProvider>().loadLiturgies();
    });
  }

  Future<void> _loadKatameros() async {
    try {
      final raw = await rootBundle.loadString('assets/data/katameros.json');
      if (mounted) {
        setState(() => _katameros = KatamerosDay.fromJson(jsonDecode(raw)));
      }
    } catch (_) {}
  }

  void _onExternalTabRequest() {
    final target = widget.externalTabNotifier?.value ?? 0;
    if (!mounted || target == 0) return;
    if (target == 1) {
      Navigator.push(context, luxeRoute(const AgpeyaView()));
    } else if (target == 2) {
      Navigator.push(context, luxeRoute(const TasbehaPaschaView()));
    } else if (target == 3) {
      Navigator.push(context, luxeRoute(const ChurchSacramentsRitesView()));
    }
    widget.externalTabNotifier?.value = 0;
  }

  @override
  void dispose() {
    widget.externalTabNotifier?.removeListener(_onExternalTabRequest);
    super.dispose();
  }

  Future<void> _openLiturgyById(String id) async {
    HapticFeedback.selectionClick();
    final prov = context.read<LiturgyProvider>();
    await prov.loadLiturgies();
    prov.selectLiturgyById(id);
    if (!mounted) return;
    Navigator.push(context, luxeRoute(const LiturgyReaderView()));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final copticToday = CopticCalendarService.todayLiturgical();

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
          children: [
            // Clean Masthead (Zero hanging TabBar below it!)
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'صلواتي والقداسات',
                        style: AppTypography.sacred(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                          height: 1.15,
                        ),
                      ),
                      Text(
                        '${copticToday.formatted} • ${copticToday.seasonName}',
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

            // 1. Primary 2x2 Royal Bento Grid (Replaces cluttered top TabBar!)
            Row(
              children: [
                Expanded(
                  child: _bentoCard(
                    p,
                    icon: Icons.church_rounded,
                    title: 'القداسات الإلهية',
                    subtitle: 'الباسيلي • الغريغوري • الكيرلسي',
                    accent: p.gold,
                    imageAsset: 'assets/images/home_liturgies_sanctuary.jpg',
                    onTap: () => Navigator.push(context, luxeRoute(const LiturgiesHubView())),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: _bentoCard(
                    p,
                    icon: Icons.access_time_filled_rounded,
                    title: 'الأجبية المقدسة',
                    subtitle: 'الساعات السبع ومنبّه الصلاة',
                    accent: const Color(0xFF4C8ED0),
                    imageAsset: 'assets/images/thumb_agpeya.jpg',
                    onTap: () => Navigator.push(context, luxeRoute(const AgpeyaView())),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 11),
            Row(
              children: [
                Expanded(
                  child: _bentoCard(
                    p,
                    icon: Icons.nights_stay_rounded,
                    title: 'التسبحة والبصخة',
                    subtitle: 'الأبصلمودية • البصخة • الأعياد',
                    accent: const Color(0xFF9B7CE3),
                    imageAsset: 'assets/images/banner_tasbeha.jpg',
                    onTap: () => Navigator.push(context, luxeRoute(const TasbehaPaschaView())),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: _bentoCard(
                    p,
                    icon: Icons.auto_awesome_rounded,
                    title: 'الطقوس والأسرار',
                    subtitle: 'الأسرار السبعة والقِسَم',
                    accent: p.crimson,
                    imageAsset: 'assets/images/banner_sacraments.jpg',
                    onTap: () => Navigator.push(
                      context,
                      luxeRoute(const ChurchSacramentsRitesView()),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // 2. Direct One-Tap Liturgy Shortcuts (Start Today's Liturgy immediately)
            Row(
              children: [
                CopticCross(size: 13, color: p.gold),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'دخول سريع للقداسات ورفع البخور',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _quickPill(p, 'الباسيلي', p.gold, () => _openLiturgyById('liturgy_basil')),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: _quickPill(p, 'الغريغوري', p.crimson, () => _openLiturgyById('liturgy_gregory')),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: _quickPill(p, 'الكيرلسي', const Color(0xFF3A7BB8), () => _openLiturgyById('liturgy_cyril')),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // 3. Clean List of Daily Liturgical Companions
            Row(
              children: [
                CopticCross(size: 13, color: p.gold),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'القراءات والخدمات اليومية',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _companionTile(
              p,
              icon: Icons.local_fire_department_rounded,
              title: 'رفع بخور عشية وباكر',
              subtitle: 'منظّم بالمراحل مع المزمور والإنجيل وأرباع الناقوس',
              color: p.gold,
              onTap: () => Navigator.push(context, luxeRoute(const RaisingOfIncenseView())),
            ),
            _companionTile(
              p,
              icon: Icons.menu_book_rounded,
              title: 'قطمارس اليوم',
              subtitle: 'قراءات عشية وباكر والقداس كاملة بمزاميرها',
              color: const Color(0xFF4C8ED0),
              onTap: () async {
                if (_katameros == null) await _loadKatameros();
                if (!context.mounted || _katameros == null) return;
                Navigator.push(
                  context,
                  luxeRoute(KatamerosView(katameros: _katameros!)),
                );
              },
            ),
            _companionTile(
              p,
              icon: Icons.history_edu_rounded,
              title: 'السنكسار اليومي',
              subtitle: 'سير القديسين والشهداء وتذكارات اليوم',
              color: const Color(0xFF3E8E63),
              onTap: () => Navigator.push(context, luxeRoute(const SynaxariumDailyView())),
            ),
            _companionTile(
              p,
              icon: Icons.auto_stories_rounded,
              title: 'مكتبة القِسَم (٣٩ قسمة)',
              subtitle: 'القِسَم السنوية والموسمية كاملة للقداس الإلهي',
              color: p.crimson,
              onTap: () => Navigator.push(context, luxeRoute(const FractionsLibraryView())),
            ),
            _companionTile(
              p,
              icon: Icons.record_voice_over_rounded,
              title: 'اتعلّم المرد معايا',
              subtitle: 'تدرّب على مردات القداس خطوة بخطوة مع النطق',
              color: const Color(0xFF8B5CF6),
              onTap: () => Navigator.push(context, luxeRoute(const LearnResponseView())),
            ),
            _companionTile(
              p,
              icon: Icons.music_note_rounded,
              title: 'مكتبة المدايح القبطية',
              subtitle: 'أصيلة ومنقّحة للقديسين والمناسبات الكنسية',
              color: const Color(0xFFD97736),
              onTap: () => Navigator.push(context, luxeRoute(const MadayehLibraryView())),
            ),
            _companionTile(
              p,
              icon: Icons.volunteer_activism_rounded,
              title: 'أذكرهم يا رب (قائمة المذبح)',
              subtitle: 'احفظ أسماء أحبائك للأحياء والراقدين في صلاتك',
              color: p.gold,
              onTap: () => Navigator.push(context, luxeRoute(const RememberThemView())),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bentoCard(
    AppPalette p, {
    required IconData icon,
    required String title,
    required String subtitle,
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
        height: 152,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: accent.withValues(alpha: 0.45)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: p.isDark ? 0.35 : 0.08),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(19),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(imageAsset, fit: BoxFit.cover),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFF071024).withValues(alpha: 0.38),
                      const Color(0xFF071024).withValues(alpha: 0.90),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: accent.withValues(alpha: 0.55)),
                      ),
                      child: Icon(icon, size: 19, color: const Color(0xFFFFF4DC)),
                    ),
                    const Spacer(),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.amiri(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                        fontSize: 10.2,
                        color: const Color(0xFFD5DFEE),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quickPill(AppPalette p, String label, Color color, VoidCallback onTap) {
    return PressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: p.ink,
          ),
        ),
      ),
    );
  }

  Widget _companionTile(
    AppPalette p, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(16),
        child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: p.isDark ? 0.18 : 0.11),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          title: Text(
            title,
            style: GoogleFonts.cairo(
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              color: p.ink,
            ),
          ),
          subtitle: Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted),
          ),
          trailing: Icon(Icons.chevron_left_rounded, size: 20, color: p.inkMuted),
        ),
      ),
    );
  }
}
