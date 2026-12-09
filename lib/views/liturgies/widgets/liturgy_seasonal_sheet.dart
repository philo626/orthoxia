import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/services/coptic_calendar_service.dart';
import '../../../core/services/liturgy_seasonal_service.dart';
import '../../../core/services/parish_patron_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/coptic_cross.dart';

/// Unified Seasonal Liturgy & Raising of Incense Sheet:
/// - 12 Canonical Occasions (السنوي • كيهك • الميلاد • الغطاس • الصوم الكبير • الشعانين • القيامة • الصعود • العنصرة • الرسل • العذراء • النيروز والصليب)
/// - Auto-selected Seasonal Litany (أوشية مياه النهر / الزروع والعشب / الأهوية والثمار)
/// - Optional Today's Word-of-God Readings & Synaxarium right inside the Liturgy!
class LiturgySeasonalSheet extends StatefulWidget {
  final bool focusCymbalsOnly;
  final Map<String, Map<String, String>>? dailyReadings;

  const LiturgySeasonalSheet({
    super.key,
    this.focusCymbalsOnly = false,
    this.dailyReadings,
  });

  static Future<void> show(
    BuildContext context, {
    bool focusCymbalsOnly = false,
    Map<String, Map<String, String>>? dailyReadings,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LiturgySeasonalSheet(
        focusCymbalsOnly: focusCymbalsOnly,
        dailyReadings: dailyReadings,
      ),
    );
  }

  @override
  State<LiturgySeasonalSheet> createState() => _LiturgySeasonalSheetState();
}

class _LiturgySeasonalSheetState extends State<LiturgySeasonalSheet> {
  List<Map<String, dynamic>> _occasions = [];
  Map<String, dynamic>? _activeLitany;
  ParishPatron? _parishPatron;
  String _selectedKey = 'annual';
  bool _loading = true;
  bool _showReadingsTab = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final coptic = CopticCalendarService.todayLiturgical();
    final occs = await LiturgySeasonalService.getAllOccasions();
    final litany = await LiturgySeasonalService.getActiveLitany(coptic);
    final patron = await ParishPatronService.getSelectedPatron();
    if (!mounted) return;
    setState(() {
      _occasions = occs;
      _activeLitany = litany;
      _parishPatron = patron;
      _selectedKey = LiturgySeasonalService.detectOccasionKey(coptic);
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final coptic = CopticCalendarService.todayLiturgical();
    final activeOcc = _occasions.firstWhere(
      (o) => o['key'] == _selectedKey,
      orElse: () => _occasions.isNotEmpty ? _occasions.first : const {},
    );
    final hasReadings = widget.dailyReadings != null && widget.dailyReadings!.isNotEmpty;

    return Container(
      height: MediaQuery.of(context).size.height * 0.84,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(top: BorderSide(color: p.goldBorder, width: 1.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: p.border,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              CopticCross(size: 18, color: p.gold),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.focusCymbalsOnly
                          ? 'أرباع الناقوس الموسمية والأوشية (١٢ مناسبة)'
                          : 'متغيرات المناسبات والأوشية الموسمية (١٢ مناسبة)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.amiri(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                    Text(
                      'اليوم قبطياً: ${coptic.formatted} • ${coptic.seasonName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(fontSize: 11, color: p.accent, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.close_rounded, color: p.inkMuted),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),

          if (hasReadings && !widget.focusCymbalsOnly) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _tabPill(p, 'متغيرات المناسبة والأوشية', !_showReadingsTab, () {
                    setState(() => _showReadingsTab = false);
                  }),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _tabPill(p, 'قراءات وسنكسار النهاردة', _showReadingsTab, () {
                    setState(() => _showReadingsTab = true);
                  }),
                ),
              ],
            ),
          ],

          const SizedBox(height: 10),
          if (_loading)
            Expanded(child: Center(child: CircularProgressIndicator(color: p.accent)))
          else if (_showReadingsTab && hasReadings)
            Expanded(child: _buildDailyReadingsList(p))
          else ...[
            // 12 Occasions Horizontal Selector
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _occasions.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (_, i) {
                  final occ = _occasions[i];
                  final key = '${occ['key'] ?? ''}';
                  final sel = key == _selectedKey;
                  return ChoiceChip(
                    showCheckmark: false,
                    selected: sel,
                    selectedColor: p.accent,
                    backgroundColor: p.surfaceElevated,
                    side: BorderSide(color: sel ? p.accent : p.border),
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      '${occ['label'] ?? ''}',
                      style: GoogleFonts.cairo(
                        fontSize: 11.2,
                        fontWeight: FontWeight.w700,
                        color: sel ? p.onAccent : p.ink,
                      ),
                    ),
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedKey = key);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  // Active Automatic Seasonal Litany Card
                  if (_activeLitany != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: p.goldSoft,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: p.goldBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.water_drop_rounded, size: 17, color: p.gold),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'الأوشية الموسمية اليوم: ${_activeLitany!['title']}',
                                  style: GoogleFonts.cairo(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: p.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            'الفترة الكنسية: ${_activeLitany!['period']}',
                            style: GoogleFonts.cairo(fontSize: 10.8, color: p.accent, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${_activeLitany!['arabic']}',
                            style: GoogleFonts.amiri(fontSize: 17.5, color: p.ink, height: 1.65, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_activeLitany!['arabized']}',
                            style: GoogleFonts.cairo(fontSize: 11.5, color: p.crimson, fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${_activeLitany!['coptic']}',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(fontFamily: 'Coptic', fontSize: 13, color: p.accent),
                          ),
                        ],
                      ),
                    ),

                  // Parish Patron Saint Customization Card («شفيع كنيستي»)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: p.surfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.goldBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.church_rounded, size: 17, color: p.gold),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _parishPatron != null
                                    ? 'شفيع كنيستي: ${_parishPatron!.nameAr}'
                                    : 'اختار شفيع كنيستك (للذكصولوجية والهيتينيات)',
                                style: GoogleFonts.cairo(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: p.ink,
                                ),
                              ),
                            ),
                            PopupMenuButton<ParishPatron>(
                              onSelected: (chosen) async {
                                HapticFeedback.selectionClick();
                                await ParishPatronService.setSelectedPatron(chosen.id);
                                if (mounted) setState(() => _parishPatron = chosen);
                              },
                              itemBuilder: (_) => ParishPatronService.catalog
                                  .map((pat) => PopupMenuItem(
                                        value: pat,
                                        child: Text(
                                          pat.nameAr,
                                          style: GoogleFonts.cairo(fontSize: 12),
                                        ),
                                      ))
                                  .toList(),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(
                                  color: p.goldSoft,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: p.goldBorder),
                                ),
                                child: Text(
                                  _parishPatron == null ? 'اختيار' : 'تغيير',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: p.accent,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_parishPatron != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            'ذكصولوجية شفيع كنيستك:',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: p.gold,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _parishPatron!.doxologyAr,
                            style: GoogleFonts.amiri(
                              fontSize: 17,
                              height: 1.7,
                              color: p.ink,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'ربع الهيتينيات في القداس: ${_parishPatron!.hitenAr}',
                            style: GoogleFonts.cairo(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: p.accent,
                            ),
                          ),
                          Text(
                            _parishPatron!.hitenArabized,
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              color: p.crimson,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Occasion Tune Header
                  if (activeOcc.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        'لحن المناسبة: ${activeOcc['tune'] ?? ''}',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: p.accent,
                        ),
                      ),
                    ),
                    _block(p, Icons.notifications_active_outlined, 'أرباع الناقوس الموسمية', '${activeOcc['cymbals'] ?? ''}'),
                    if (!widget.focusCymbalsOnly) ...[
                      _block(p, Icons.menu_book_rounded, 'مرد الإبركسيس الموسمي', '${activeOcc['praxis'] ?? ''}'),
                      _block(p, Icons.auto_stories_rounded, 'مرد الإنجيل الموسمي', '${activeOcc['gospel'] ?? ''}'),
                      _block(p, Icons.music_note_rounded, 'الأسبسمس الآدام الموسمي', '${activeOcc['aspasmos_adam'] ?? ''}'),
                      _block(p, Icons.music_note_outlined, 'الأسبسمس الواطس الموسمي', '${activeOcc['aspasmos_watos'] ?? ''}'),
                      _block(p, Icons.church_outlined, 'الهيتنيات الموسمية', '${activeOcc['hiten'] ?? ''}'),
                      _block(p, Icons.celebration_outlined, 'لحن ومديح التوزيع', '${activeOcc['distribution'] ?? ''}'),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDailyReadingsList(AppPalette p) {
    final entries = widget.dailyReadings!.entries.toList();
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final item = entries[i].value;
        final title = item['title'] ?? entries[i].key;
        final ref = item['ref'] ?? '';
        final text = item['text'] ?? '';
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.surfaceElevated,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: GoogleFonts.cairo(fontSize: 13.5, fontWeight: FontWeight.w800, color: p.accent),
              ),
              if (ref.isNotEmpty)
                Text(
                  ref,
                  style: GoogleFonts.cairo(fontSize: 11.2, color: p.inkMuted, fontWeight: FontWeight.w600),
                ),
              const SizedBox(height: 6),
              SelectableText(
                text,
                style: GoogleFonts.amiri(fontSize: 18, color: p.ink, height: 1.75),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _tabPill(AppPalette p, String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? p.gold : p.surfaceSubtle,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? p.gold : p.border),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: GoogleFonts.cairo(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: selected ? const Color(0xFF0A1224) : p.inkSecondary,
          ),
        ),
      ),
    );
  }

  Widget _block(AppPalette p, IconData icon, String title, String body) {
    if (body.trim().isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: p.accent),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.cairo(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: p.accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SelectableText(
            body,
            style: GoogleFonts.amiri(
              fontSize: 17.5,
              color: p.ink,
              height: 1.65,
            ),
          ),
        ],
      ),
    );
  }
}
