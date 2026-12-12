import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/services/priest_ministry_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sacred_section_banner.dart';
import '../../models/katameros_model.dart';
import '../../providers/church_mode_provider.dart';
import '../../providers/liturgy_provider.dart';
import '../liturgical/agpeya_view.dart';
import '../liturgical/church_sacraments_rites_view.dart';
import '../liturgical/fractions_library_view.dart';
import '../liturgical/katameros_view.dart';
import '../liturgical/raising_of_incense_view.dart';
import '../liturgical/tasbeha_pascha_view.dart';
import '../liturgies/liturgy_reader_view.dart';
import '../liturgies/live_liturgy_sync_view.dart';
import '../synaxarium/synaxarium_daily_view.dart';
import 'priest_pocket_prayers_view.dart';

/// Decluttered Royal Bento Priest Altar & Liturgical Sanctuary («المذبح والكتب الطقسية»):
/// ZERO hanging top TabBar — organized cleanly with museum-grade Neo-Coptic imagery:
///   1. الخولاجي المقدس (طبعة دير المحرق الكاملة: الباسيلي • الغريغوري • الكيرلسي • رفع بخور • ٣٩ قسمة)
///   2. جيب الكاهن والأسرار الكنسية (صلوات سريعة للمريض والبيت والجنازات • الأسرار السبعة • الأجبية • القطمارس • التسبحة والبصخة)
///   3. خدمة الشماس ومزامنة القداس للشعب (تفويض شماس بكود مؤقت DM-XXXX)
class PriestAltarHubView extends StatefulWidget {
  final ValueNotifier<int>? externalTabNotifier;
  const PriestAltarHubView({super.key, this.externalTabNotifier});

  @override
  State<PriestAltarHubView> createState() => _PriestAltarHubViewState();
}

class _PriestAltarHubViewState extends State<PriestAltarHubView> {
  final ScrollController _scrollCtrl = ScrollController();
  KatamerosDay? _katameros;

  @override
  void initState() {
    super.initState();
    widget.externalTabNotifier?.addListener(_onExternalSectionRequest);
    _loadKatameros();
  }

  void _onExternalSectionRequest() {
    if (!mounted || !_scrollCtrl.hasClients) return;
    final idx = widget.externalTabNotifier?.value ?? 0;
    final targetOffset = idx == 0 ? 0.0 : (idx == 1 ? 360.0 : 620.0);
    _scrollCtrl.animateTo(
      targetOffset.clamp(0.0, _scrollCtrl.position.maxScrollExtent),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _loadKatameros() async {
    try {
      final raw = await rootBundle.loadString('assets/data/katameros.json');
      if (mounted) {
        setState(() => _katameros = KatamerosDay.fromJson(jsonDecode(raw)));
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    widget.externalTabNotifier?.removeListener(_onExternalSectionRequest);
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _openLiturgy(String id, String title) async {
    HapticFeedback.selectionClick();
    await StorageService().savePriestBookmark(
      bookKey: id,
      title: title,
      note: 'آخر موضع قراءة لقدسك في الكنيسة',
    );
    if (!mounted) return;
    final prov = context.read<LiturgyProvider>();
    await prov.loadLiturgies();
    prov.selectLiturgyById(id);
    if (!mounted) return;
    Navigator.push(context, luxeRoute(const LiturgyReaderView()));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final churchMode = context.watch<ChurchModeProvider>();
    final rubric = PriestMinistryService.getTodayAltarRubric();

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'المذبح والكتب الطقسية',
              style: GoogleFonts.amiri(
                fontWeight: FontWeight.bold,
                fontSize: 23,
                color: p.ink,
                height: 1.15,
              ),
            ),
            Text(
              '${rubric.tuneTypeAr} • ${rubric.seasonalLitanyAr}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.cairo(fontSize: 10.8, color: p.inkMuted),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(left: 10),
            child: ActionChip(
              avatar: Icon(
                Icons.nights_stay_rounded,
                size: 15,
                color: churchMode.isChurchMode ? p.onAccent : p.gold,
              ),
              label: Text(
                churchMode.isChurchMode ? 'وضع المذبح ✓' : 'وضع المذبح',
                style: GoogleFonts.cairo(
                  fontSize: 11.2,
                  fontWeight: FontWeight.bold,
                  color: churchMode.isChurchMode ? p.onAccent : p.ink,
                ),
              ),
              backgroundColor: churchMode.isChurchMode ? p.gold : p.goldSoft,
              side: BorderSide(color: p.goldBorder),
              onPressed: () => churchMode.toggleChurchMode(),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 740),
          child: ListView(
            controller: _scrollCtrl,
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 40),
            children: [
              // 0. Hero Holy Altar Sacred Banner
              SacredSectionBanner(
                imageAsset: 'assets/images/banner_priest_altar.jpg',
                title: 'الخولاجي المقدس ومكتبة المذبح',
                subtitle:
                    'طبعة دير المحرق الكاملة • اختيار الخط والألوان • صلوات الكاهن السرية',
                badge: rubric.adamOrWatosAr.split(' ').first,
                height: 142,
                margin: const EdgeInsets.only(bottom: 16),
              ),

              // 1. SECTION: THE HOLY KHOLAGY (3 LITURGIES + RAISING OF INCENSE + 39 FRACTIONS)
              _sectionHeader(p, 'الخولاجي المقدس (كامل بالخطوط والألوان)'),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.32,
                children: [
                  _illustratedAltarCard(
                    imageAsset: 'assets/images/thumb_basil.jpg',
                    badge: 'الأساسي',
                    title: 'القداس الباسيلي',
                    subtitle: 'كامل بالصلوات السرية والأواشي',
                    onTap: () => _openLiturgy('liturgy_basil', 'القداس الباسيلي'),
                  ),
                  _illustratedAltarCard(
                    imageAsset: 'assets/images/thumb_gregory.jpg',
                    badge: 'للأعياد',
                    title: 'القداس الغريغوري',
                    subtitle: 'للأعياد السيدية والمناسبات الكبرى',
                    onTap: () =>
                        _openLiturgy('liturgy_gregory', 'القداس الغريغوري'),
                  ),
                  _illustratedAltarCard(
                    imageAsset: 'assets/images/thumb_cyril.jpg',
                    badge: 'للأصوام وكيهك',
                    title: 'القداس الكيرلسي',
                    subtitle: 'للصوم الكبير وشهر كيهك',
                    onTap: () => _openLiturgy('liturgy_cyril', 'القداس الكيرلسي'),
                  ),
                  _illustratedAltarCard(
                    imageAsset: 'assets/images/home_liturgies_sanctuary.jpg',
                    badge: '١٥ قسماً',
                    title: 'رفع بخور عشية وباكر',
                    subtitle: 'كامل قبطي وعربي ومعرّب وإنجليزي',
                    onTap: () => Navigator.push(
                      context,
                      luxeRoute(const RaisingOfIncenseView()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _wideIllustratedCard(
                imageAsset: 'assets/images/liturgy_offering_lamb.jpg',
                badge: '٣٩ قسمة',
                title: 'مكتبة صلوات القِسَم المقدسة',
                subtitle:
                    'قسمة كل عيد وصوم وموسم (كيهك، الميلاد، الصوم الكبير، القيامة، السنوي)',
                onTap: () => Navigator.push(
                  context,
                  luxeRoute(const FractionsLibraryView()),
                ),
              ),

              const SizedBox(height: 18),

              // 2. SECTION: PRIEST POCKET PRAYERS, SACRAMENTS & DAILY BOOKS
              _sectionHeader(p, 'جيب الكاهن والأسرار والكتب اليومية'),
              const SizedBox(height: 10),
              _wideIllustratedCard(
                imageAsset: 'assets/images/banner_priest_pastoral.jpg',
                badge: 'جيب الكاهن • أوفلاين',
                title: 'حقيبة صلوات أبونا السريعة',
                subtitle:
                    'صلاة على مريض • تبريك منزل • الحميم والمولود • الخطوبة • التجنيز • الصلوات السرية',
                onTap: () => Navigator.push(
                  context,
                  luxeRoute(const PriestPocketPrayersView()),
                ),
              ),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.32,
                children: [
                  _illustratedAltarCard(
                    imageAsset: 'assets/images/banner_sacraments.jpg',
                    badge: 'الأسرار السبعة',
                    title: 'الأسرار والخدمات',
                    subtitle: 'المعمودية • الإكليل • القنديل • اللقان',
                    onTap: () => Navigator.push(
                      context,
                      luxeRoute(const ChurchSacramentsRitesView()),
                    ),
                  ),
                  _illustratedAltarCard(
                    imageAsset: 'assets/images/banner_agpeya_hours.jpg',
                    badge: '٨ صلوات كاملة',
                    title: 'الأجبية المقدسة',
                    subtitle: 'نصف الليل ٣ خدمات • الستار ٣٠ مزمور',
                    onTap: () => Navigator.push(
                      context,
                      luxeRoute(const AgpeyaView()),
                    ),
                  ),
                  _illustratedAltarCard(
                    imageAsset: 'assets/images/thumb_katameros.jpg',
                    badge: 'قراءات اليوم',
                    title: 'القطمارس الكنسي',
                    subtitle: 'السنوي • الآحاد • الصوم • الخماسين',
                    onTap: () {
                      if (_katameros != null) {
                        Navigator.push(
                          context,
                          luxeRoute(KatamerosView(katameros: _katameros!)),
                        );
                      }
                    },
                  ),
                  _illustratedAltarCard(
                    imageAsset: 'assets/images/banner_tasbeha.jpg',
                    badge: 'كيهك والبصخة',
                    title: 'التسبحة والبصخة',
                    subtitle: 'السنوية والكيهكية وبصخة أسبوع الآلام',
                    onTap: () => Navigator.push(
                      context,
                      luxeRoute(const TasbehaPaschaView()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _wideIllustratedCard(
                imageAsset: 'assets/images/thumb_synaxarium.jpg',
                badge: 'سير القديسين',
                title: 'السنكسار اليومي الكامل',
                subtitle: 'تذكارات الشهداء والقديسين اليومية جاهزة للقراءة في القداس',
                onTap: () => Navigator.push(
                  context,
                  luxeRoute(const SynaxariumDailyView()),
                ),
              ),

              const SizedBox(height: 18),

              // 3. SECTION: LIVE LITURGY DEACON SYNC (CLEARLY EXPLAINED & PLACED HERE!)
              _sectionHeader(p, 'مزامنة القداس للشعب (تفويض شماس)'),
              const SizedBox(height: 10),
              PressScale(
                scale: 0.985,
                onTap: () => Navigator.push(
                  context,
                  luxeRoute(
                    const LiveLiturgySyncView(
                      initialMode: LiveLiturgyViewMode.priestStart,
                    ),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [Color(0xFF142447), Color(0xFF0B142A)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFEAC774).withValues(alpha: 0.6),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAC774).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: const Color(0xFFEAC774).withValues(alpha: 0.5),
                          ),
                        ),
                        child: const Icon(
                          Icons.podcasts_rounded,
                          color: Color(0xFFEAC774),
                          size: 23,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'مزامنة صفحات القداس للشعب في الكنيسة',
                              style: GoogleFonts.amiri(
                                fontSize: 18.5,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'قدسك تعطي كود مؤقت لشماس واحد يحرّك صفحات الخولاجي لايف على موبايلات الشعب أثناء القداس (بدون الوصول لأي بيانات اعتراف).',
                              style: GoogleFonts.cairo(
                                fontSize: 11.2,
                                color: const Color(0xFFD0DBEE),
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_left_rounded,
                        color: Color(0xFFEAC774),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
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
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: p.ink,
            ),
          ),
        ),
      ],
    );
  }

  Widget _illustratedAltarCard({
    required String imageAsset,
    required String badge,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return PressScale(
      scale: 0.97,
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFFEAC774).withValues(alpha: 0.55),
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              imageAsset,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(color: const Color(0xFF132245)),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFF0D1B3B).withValues(alpha: 0.45),
                    const Color(0xFF070F22).withValues(alpha: 0.94),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAC774).withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      badge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                        fontSize: 9.8,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFFF6E3B0),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.amiri(
                      fontSize: 17.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 9.8,
                      color: const Color(0xFFD5DFEE),
                      height: 1.25,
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

  Widget _wideIllustratedCard({
    required String imageAsset,
    required String badge,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return PressScale(
      scale: 0.985,
      onTap: onTap,
      child: Container(
        height: 98,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFFEAC774).withValues(alpha: 0.55),
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              imageAsset,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(color: const Color(0xFF132245)),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    const Color(0xFF0A142C).withValues(alpha: 0.52),
                    const Color(0xFF070E20).withValues(alpha: 0.92),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAC774).withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            badge,
                            style: GoogleFonts.cairo(
                              fontSize: 9.8,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFFF6E3B0),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.amiri(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            height: 1.15,
                          ),
                        ),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 10.5,
                            color: const Color(0xFFD5DFEE),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_left_rounded,
                    color: Color(0xFFEAC774),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
