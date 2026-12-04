import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/services/coptic_calendar_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sacred_section_banner.dart';
import '../../models/katameros_model.dart';
import '../../providers/liturgy_provider.dart';
import '../home/spiritual_prescription_view.dart';
import '../liturgies/learn_response_view.dart';
import '../liturgies/liturgy_reader_view.dart';
import '../prayer_rope/coptic_prayer_rope_view.dart';
import '../search/global_search_view.dart';
import '../synaxarium/synaxarium_daily_view.dart';
import '../treasures/madayeh_library_view.dart';
import 'agpeya_view.dart';
import 'church_sacraments_rites_view.dart';
import 'fractions_library_view.dart';
import 'katameros_view.dart';
import 'raising_of_incense_view.dart';
import 'remember_them_view.dart';
import 'tasbeha_pascha_view.dart';

/// Unified 4-Tab Worship Sanctuary («الصلوات والقداسات»):
/// Tab 0: القداسات (3 Liturgies + Daily Readings + Personal Prayer Companions)
/// Tab 1: الأجبية (All 8 canonical hours + Real Alarms directly embedded)
/// Tab 2: التسبحة والبصخة (Full Midnight Praise + 7-Day Pascha + All Feasts)
/// Tab 3: الطقوس والأسرار (8 Complete Church Rites & Sacraments)
class LiturgicalHubView extends StatefulWidget {
  final ValueNotifier<int>? externalTabNotifier;

  const LiturgicalHubView({super.key, this.externalTabNotifier});

  @override
  State<LiturgicalHubView> createState() => _LiturgicalHubViewState();
}

class _LiturgicalHubViewState extends State<LiturgicalHubView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  KatamerosDay? _katameros;

  @override
  void initState() {
    super.initState();
    final initial = (widget.externalTabNotifier?.value ?? 0).clamp(0, 3);
    _tabController = TabController(length: 4, vsync: this, initialIndex: initial);
    widget.externalTabNotifier?.addListener(_onExternalTabRequest);
    _loadKatameros();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LiturgyProvider>().loadLiturgies();
    });
  }

  void _onExternalTabRequest() {
    final target = (widget.externalTabNotifier?.value ?? 0).clamp(0, 3);
    if (_tabController.index != target) {
      _tabController.animateTo(target);
    }
  }

  @override
  void dispose() {
    widget.externalTabNotifier?.removeListener(_onExternalTabRequest);
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadKatameros() async {
    try {
      final raw = await rootBundle.loadString('assets/data/katameros.json');
      if (mounted) {
        setState(() {
          _katameros = KatamerosDay.fromJson(jsonDecode(raw));
        });
      }
    } catch (_) {}
  }

  void _openLiturgyById(BuildContext context, String id, {int initialSectionIndex = 0}) async {
    final prov = context.read<LiturgyProvider>();
    await prov.loadLiturgies();
    prov.selectLiturgyById(id);
    if (!context.mounted) return;
    Navigator.push(
      context,
      luxeRoute(LiturgyReaderView(initialSectionIndex: initialSectionIndex)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final copticToday = CopticCalendarService.todayLiturgical();

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: Column(
          children: [
            // Clean Masthead
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'الصلوات والقداسات',
                          style: AppTypography.sacred(
                            fontSize: 27,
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
                    onTap: () => Navigator.push(context, luxeRoute(const GlobalSearchView())),
                  ),
                ],
              ),
            ),

            // 4-Tab Direct Worship Switcher (Everything 1 tap away!)
            Container(
              decoration: BoxDecoration(
                color: p.canvas,
                border: Border(bottom: BorderSide(color: p.border, width: 0.9)),
              ),
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                indicatorColor: p.accent,
                indicatorWeight: 2.5,
                labelColor: p.accent,
                unselectedLabelColor: p.inkMuted,
                labelStyle: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold),
                unselectedLabelStyle: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.w600),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                tabs: const [
                  Tab(text: 'القداسات والقراءات'),
                  Tab(text: 'الأجبية'),
                  Tab(text: 'التسبحة والبصخة'),
                  Tab(text: 'الطقوس والأسرار'),
                ],
              ),
            ),

            Expanded(
              child: TabBarView(
                controller: _tabController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildLiturgiesAndDailyTab(p),
                  const AgpeyaView(),
                  const TasbehaPaschaView(embedded: true),
                  const ChurchSacramentsRitesView(embedded: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiturgiesAndDailyTab(AppPalette p) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 112),
          children: [
            const SacredSectionBanner(
              imageAsset: 'assets/images/home_liturgies_sanctuary.jpg',
              title: 'الخولاجي المقدس والقداسات الإلهية',
              subtitle: 'رفع البخور • الباسيلي • الغريغوري • الكيرلسي بالنص القبطي والمعرّب والعربي',
              badge: 'الهيكل المقدس',
              height: 108,
              margin: EdgeInsets.only(bottom: 14),
            ),

            // SECTION 1: ORSOZOXI-ORGANIZED HOLY KHOLAGY IN MODERN LUXURY STYLE
            _sectionHeading(p, 'الخولاجي المقدس (خطوة بخطوة)'),
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 10),
              child: Text(
                'ترتيب الكنيسة الكامل بواجهة مريحة للعين: رفع البخور • الحمل • القداسات الثلاثة',
                style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
              ),
            ),

            // Step 1 & 2: Raising of Incense + Offering of the Lamb (1-tap!)
            Row(
              children: [
                Expanded(
                  child: _kholagyStepTile(
                    p: p,
                    step: '١',
                    icon: Icons.local_fire_department_rounded,
                    title: 'رفع بخور عشية وباكر',
                    subtitle: 'بمزمور وإنجيل اليوم تلقائياً',
                    onTap: () => Navigator.push(context, luxeRoute(const RaisingOfIncenseView())),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _kholagyStepTile(
                    p: p,
                    step: '٢',
                    icon: Icons.bakery_dining_outlined,
                    title: 'تقديم الحمل والأجبية',
                    subtitle: 'بداية القداس مع زر الأجبية',
                    onTap: () => _openLiturgyById(context, 'liturgy_basil', initialSectionIndex: 0),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Step 3: The Three Divine Liturgies (Basil, Gregory, Cyril)
            Row(
              children: [
                Expanded(
                  child: _liturgyMiniCard(
                    p: p,
                    image: 'assets/images/thumb_basil.jpg',
                    title: 'الباسيلي',
                    subtitle: 'الأكثر استخداماً',
                    onTap: () => _openLiturgyById(context, 'liturgy_basil', initialSectionIndex: 0),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _liturgyMiniCard(
                    p: p,
                    image: 'assets/images/thumb_gregory.jpg',
                    title: 'الغريغوري',
                    subtitle: 'للأعياد السيدية',
                    onTap: () => _openLiturgyById(context, 'liturgy_gregory', initialSectionIndex: 5),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _liturgyMiniCard(
                    p: p,
                    image: 'assets/images/thumb_cyril.jpg',
                    title: 'الكيرلسي',
                    subtitle: 'قداس مارمرقس',
                    onTap: () => _openLiturgyById(context, 'liturgy_cyril', initialSectionIndex: 5),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Companion Kholagy Services (39 Seasonal Fractions + Madayeh + Learn Responses)
            _groupedCard(p, [
              _hubRow(
                p: p,
                image: 'assets/images/thumb_cyril.jpg',
                title: 'صلوات القِسَم (٣٩ قسمة سنوية وموسمية)',
                subtitle: 'الميلاد • الغطاس • الصوم الكبير • الشعانين • القيامة • النيروز • العذراء',
                onTap: () => Navigator.push(context, luxeRoute(const FractionsLibraryView())),
              ),
              _hubRow(
                p: p,
                image: 'assets/images/banner_madayeh.jpg',
                title: 'المدائح والتماجيد الكاملة (٣٨٥ مديحاً)',
                subtitle: 'العذراء وكيهك • أبو سيفين • الشهداء والقديسين — بفلترة الحروف والمفضلة والتمرير التلقائي',
                onTap: () => Navigator.push(context, luxeRoute(const MadayehLibraryView())),
              ),
              _hubRow(
                p: p,
                image: 'assets/images/hymn_album_art.jpg',
                title: 'اتعلّم المرد معايا (٣٠٥ مرد ولحن)',
                subtitle: 'كل مردات القداس والأعياد بالقبطي والنطق والمعنى + «جرّب لوحدك»',
                onTap: () => Navigator.push(context, luxeRoute(const LearnResponseView())),
                isLast: true,
              ),
            ]),

            const SizedBox(height: 22),

            // SECTION 2: DAILY READINGS
            _sectionHeading(p, 'قراءات الكنيسة اليوم'),
            const SizedBox(height: 10),
            _groupedCard(p, [
              _hubRow(
                p: p,
                image: 'assets/images/thumb_katameros.jpg',
                title: 'القطمارس اليومي والآحاد والصوم الكبير',
                subtitle: 'قراءات البولس والكاثوليكون والإبركسيس والمزمور والإنجيل',
                onTap: () {
                  if (_katameros != null) {
                    Navigator.push(context, luxeRoute(KatamerosView(katameros: _katameros!)));
                  }
                },
              ),
              _hubRow(
                p: p,
                image: 'assets/images/thumb_synaxarium.jpg',
                title: 'السنكسار اليومي',
                subtitle: 'سير القديسين والشهداء (يتجدد تلقائياً بعد صلاة عشية)',
                onTap: () => Navigator.push(context, luxeRoute(const SynaxariumDailyView())),
                isLast: true,
              ),
            ]),

            const SizedBox(height: 22),

            // SECTION 3: PERSONAL PRAYER COMPANIONS
            _sectionHeading(p, 'خلوة الصلاة الخاصة'),
            const SizedBox(height: 10),
            _groupedCard(p, [
              _hubRow(
                p: p,
                image: 'assets/images/christ_good_shepherd.jpg',
                title: 'خلوة ٥ دقائق',
                subtitle: 'آية وعد ومزمور وإرشاد آبائي حسب شعورك الآن',
                onTap: () => Navigator.push(context, luxeRoute(const SpiritualPrescriptionView())),
              ),
              _hubRow(
                p: p,
                image: 'assets/images/banner_confession.jpg',
                title: 'دفتر «اذكرهم يا رب» في صلاتي',
                subtitle: 'أضف أسماء أسرتك والمرضى والراقدين ليُذكروا في صلاتك',
                onTap: () => Navigator.push(context, luxeRoute(const RememberThemView())),
              ),
              _hubRow(
                p: p,
                image: 'assets/images/home_prayer_rope.jpg',
                title: 'صلاة يسوع وعداد المطانيات',
                subtitle: 'صلاة يسوع السهمية بعداد هادئ',
                onTap: () => Navigator.push(context, luxeRoute(const CopticPrayerRopeView())),
                isLast: true,
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeading(AppPalette p, String title) {
    return Text(
      title,
      style: GoogleFonts.amiri(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: p.ink,
      ),
    );
  }

  Widget _kholagyStepTile({
    required AppPalette p,
    required String step,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.goldBorder),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                p.goldSoft.withValues(alpha: p.isDark ? 0.55 : 0.7),
                p.surface,
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: p.accent,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: Icon(icon, size: 16, color: p.onAccent),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: p.surfaceSubtle,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: p.border),
                    ),
                    child: Text(
                      'خطوة $step',
                      style: GoogleFonts.cairo(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: p.gold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.cairo(
                  fontSize: 10.5,
                  color: p.inkSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _liturgyMiniCard({
    required AppPalette p,
    required String image,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return PressScale(
      scale: 0.97,
      onTap: onTap,
      child: Container(
        height: 136,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.border),
          boxShadow: [
            BoxShadow(
              color: p.shadow,
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(17),
          child: Stack(
            fit: StackFit.expand,
            children: [
              SafeAssetImage(image, fit: BoxFit.cover),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.22, 1.0],
                    colors: [
                      Colors.black.withValues(alpha: 0.1),
                      Colors.black.withValues(alpha: 0.84),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 10,
                left: 10,
                bottom: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.amiri(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                        fontSize: 10,
                        color: const Color(0xFFEBD7AA),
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

  Widget _groupedCard(AppPalette p, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.border),
        boxShadow: p.isDark
            ? null
            : [
                BoxShadow(
                  color: p.shadow,
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(children: children),
      ),
    );
  }

  Widget _hubRow({
    required AppPalette p,
    required String image,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isLast = false,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 46,
                    height: 46,
                    child: SafeAssetImage(image, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_left_rounded, size: 19, color: p.inkMuted),
              ],
            ),
          ),
          if (!isLast)
            Padding(
              padding: const EdgeInsets.only(right: 66),
              child: Divider(color: p.border, height: 1),
            ),
        ],
      ),
    );
  }
}
