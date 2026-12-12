import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/services/coptic_calendar_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sacred_section_banner.dart';
import '../../providers/liturgy_provider.dart';
import '../../providers/theme_provider.dart';
import '../liturgies/liturgy_reader_view.dart';
import '../liturgies/widgets/kholagy_style_preferences.dart';
import '../liturgies/widgets/liturgy_seasonal_sheet.dart';

/// Complete Raising of Incense (رفع بخور عشية وباكر) Reader — Modern Calm Sanctuary Style:
/// - Orsozoxi-clear canonical section jump selector + Prev/Next navigation
/// - Instant Vespers (عشية) / Matins (باكر) mode switcher (auto-selects Vespers after 5:00 PM)
/// - LIVE auto-injected Today's Authentic Psalm & Gospel inside Section 11 from Katameros
/// - Instant 5-toggle strip (ع | م | ق | E | ص.ك) + optional Side-by-Side Kholagy columns
/// - Seamless 1-tap transition to Offering of the Lamb (تقديم الحمل) at the end of Matins!
class RaisingOfIncenseView extends StatefulWidget {
  const RaisingOfIncenseView({super.key});

  @override
  State<RaisingOfIncenseView> createState() => _RaisingOfIncenseViewState();
}

class _RaisingOfIncenseViewState extends State<RaisingOfIncenseView> {
  List<Map<String, dynamic>> _sections = [];
  Map<String, Map<String, String>> _dailyReadings = {};
  bool _loading = true;
  int _selectedIdx = 0;

  bool _isVespers = CopticCalendarService.isAfterVespers();
  bool _kholagyColumns = false;
  bool _showArabic = true;
  bool _showArabized = true;
  bool _showCoptic = true;
  bool _showEnglish = false;
  bool _showSilent = true;
  bool _showRubrics = true;
  KholagyFontChoice _fontChoice = KholagyFontChoice.amiri;
  KholagyColorPreset _colorPreset = KholagyColorPreset.appDefault;

  List<Map<String, dynamic>> get _visibleSections {
    final target = _isVespers ? 'vespers' : 'matins';
    return _sections.where((s) {
      final svc = '${s['service'] ?? 'both'}';
      return svc == 'both' || svc == target;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final raw = await rootBundle.loadString('assets/data/raising_of_incense.json');
      final map = jsonDecode(raw) as Map<String, dynamic>;
      _sections = (map['sections'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      _dailyReadings = await CopticCalendarService.getResolvedLiturgyReadings();
      final savedStyle = await KholagyStyleStore.load();
      _fontChoice = savedStyle.font;
      _colorPreset = savedStyle.color;
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Color _roleColor(AppPalette p, String role) {
    switch (role) {
      case 'priest':
      case 'priest_silent':
        return p.crimson;
      case 'deacon':
        return p.accent;
      default:
        return p.gold;
    }
  }

  Future<void> _goToOfferingOfLamb() async {
    HapticFeedback.lightImpact();
    final prov = context.read<LiturgyProvider>();
    await prov.loadLiturgies();
    prov.selectLiturgyById('liturgy_basil');
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      luxeRoute(const LiturgyReaderView(initialSectionIndex: 0)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _colorPreset.resolvePalette(context.palette);
    final fontScale = context.watch<ThemeProvider>().fontScale;
    final copticToday = CopticCalendarService.todayLiturgical();

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        elevation: 0,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isVespers ? 'رفع بخور عشية' : 'رفع بخور باكر',
              style: GoogleFonts.amiri(
                fontWeight: FontWeight.bold,
                fontSize: 21,
                color: p.ink,
                height: 1.15,
              ),
            ),
            Text(
              '${copticToday.formatted} • ${copticToday.seasonName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'اختيار الخط ولون الخولاجي',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.palette_outlined, size: 19, color: p.gold),
            onPressed: () {
              KholagyStyleStore.showStylePickerSheet(
                context: context,
                currentFont: _fontChoice,
                currentColor: _colorPreset,
                onChanged: (font, color) {
                  if (!mounted) return;
                  setState(() {
                    _fontChoice = font;
                    _colorPreset = color;
                  });
                },
              );
            },
          ),
          IconButton(
            tooltip: 'أرباع الناقوس الموسمية والأوشية (١٢ مناسبة)',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.auto_awesome_rounded, size: 19, color: p.gold),
            onPressed: () {
              HapticFeedback.selectionClick();
              LiturgySeasonalSheet.show(context, focusCymbalsOnly: true);
            },
          ),
          // Vespers / Matins sleek toggle
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: p.surfaceSubtle,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _modeChip(p, 'باكر', !_isVespers, () {
                  setState(() {
                    _isVespers = false;
                    final maxIdx = (_visibleSections.length - 1).clamp(0, 999);
                    if (_selectedIdx > maxIdx) _selectedIdx = maxIdx;
                  });
                }),
                _modeChip(p, 'عشية', _isVespers, () {
                  setState(() {
                    _isVespers = true;
                    final maxIdx = (_visibleSections.length - 1).clamp(0, 999);
                    if (_selectedIdx > maxIdx) _selectedIdx = maxIdx;
                  });
                }),
              ],
            ),
          ),
          const SizedBox(width: 6),
          // Side-by-side Kholagy Columns toggle
          GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _kholagyColumns = !_kholagyColumns);
            },
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: _kholagyColumns ? p.accent : p.goldSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _kholagyColumns ? p.accent : p.goldBorder),
              ),
              alignment: Alignment.center,
              child: Text(
                _kholagyColumns ? 'أعمدة' : 'خولاجي',
                style: GoogleFonts.cairo(
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  color: _kholagyColumns ? p.onAccent : (p.isDark ? p.gold : p.accent),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: p.accent, strokeWidth: 2))
          : _sections.isEmpty
              ? Center(
                  child: Text('تعذر تحميل نص رفع البخور',
                      style: GoogleFonts.cairo(color: p.inkMuted)),
                )
              : Column(
                  children: [
                    // 1. Clean Section Jump Dropdown (Orsozoxi-fast 1-tap navigation!)
                    Builder(builder: (context) {
                      final vis = _visibleSections;
                      final safeIdx = _selectedIdx.clamp(0, (vis.length - 1).clamp(0, 999));
                      return Container(
                        margin: const EdgeInsets.fromLTRB(14, 4, 14, 6),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: p.goldBorder),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            isExpanded: true,
                            dropdownColor: p.surface,
                            value: safeIdx,
                            icon: Icon(Icons.keyboard_arrow_down_rounded, color: p.accent),
                            items: List.generate(vis.length, (i) {
                              return DropdownMenuItem<int>(
                                value: i,
                                child: Text(
                                  '${vis[i]['title']}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.cairo(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                    color: p.ink,
                                  ),
                                ),
                              );
                            }),
                            onChanged: (val) {
                              if (val != null) {
                                HapticFeedback.selectionClick();
                                setState(() => _selectedIdx = val);
                              }
                            },
                          ),
                        ),
                      );
                    }),

                    // 2. Crisp 6-checkbox language & rite strip (ع | م | ق | E | ص.ك | طقس)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: p.surfaceSubtle,
                        border: Border(
                          top: BorderSide(color: p.border, width: 0.7),
                          bottom: BorderSide(color: p.border, width: 0.7),
                        ),
                      ),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _toggle(p, 'ع', _showArabic, () {
                              if (_showArabic && !_showArabized && !_showCoptic && !_showEnglish) return;
                              setState(() => _showArabic = !_showArabic);
                            }),
                            const SizedBox(width: 6),
                            _toggle(p, 'م', _showArabized, () => setState(() => _showArabized = !_showArabized)),
                            const SizedBox(width: 6),
                            _toggle(p, 'ق', _showCoptic, () => setState(() => _showCoptic = !_showCoptic)),
                            const SizedBox(width: 6),
                            _toggle(p, 'E', _showEnglish, () => setState(() => _showEnglish = !_showEnglish)),
                            const SizedBox(width: 6),
                            _toggle(p, 'ص.ك', _showSilent, () => setState(() => _showSilent = !_showSilent)),
                            const SizedBox(width: 6),
                            _toggle(p, 'طقس', _showRubrics, () => setState(() => _showRubrics = !_showRubrics)),
                          ],
                        ),
                      ),
                    ),

                    // 3. Illuminated Eye-Comfortable Reader Body
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 740),
                          child: _buildSectionBody(p, fontScale),
                        ),
                      ),
                    ),

                    // 4. Prev / Next Section Bar (+ Seamless jump to Offering of the Lamb!)
                    Builder(builder: (context) {
                      final visLen = _visibleSections.length;
                      final safeIdx = _selectedIdx.clamp(0, (visLen - 1).clamp(0, 999));
                      return Container(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        decoration: BoxDecoration(
                          color: p.surface,
                          border: Border(top: BorderSide(color: p.border)),
                        ),
                        child: SafeArea(
                          top: false,
                          child: Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: safeIdx > 0
                                      ? () => setState(() => _selectedIdx = safeIdx - 1)
                                      : null,
                                  icon: const Icon(Icons.chevron_right_rounded, size: 18),
                                  label: Text('السابق', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '${safeIdx + 1} / $visLen',
                                style: GoogleFonts.cairo(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: p.accent,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: safeIdx < visLen - 1
                                    ? ElevatedButton.icon(
                                        onPressed: () => setState(() => _selectedIdx = safeIdx + 1),
                                        icon: const Icon(Icons.chevron_left_rounded, size: 18),
                                        label: Text('التالي', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                                      )
                                    : ElevatedButton.icon(
                                        onPressed: _goToOfferingOfLamb,
                                        icon: const Icon(Icons.church_rounded, size: 17),
                                        label: Text('تقديم الحمل', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                                      ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
    );
  }

  Widget _modeChip(AppPalette p, String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          color: active ? p.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: active ? p.onAccent : p.inkSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildSectionBody(AppPalette p, double fontScale) {
    final vis = _visibleSections;
    if (vis.isEmpty) return const SizedBox.shrink();
    final sec = vis[_selectedIdx.clamp(0, vis.length - 1)];
    final secTitle = '${sec['title'] ?? ''}';
    final isGospelSection = secTitle.contains('الإنجيل');
    final targetSvc = _isVespers ? 'vespers' : 'matins';
    final rawVerses = (sec['verses'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e))
        .where((v) {
          final svc = '${v['service'] ?? 'both'}';
          if (svc != 'both' && svc != targetSvc) return false;
          if (v['role'] == 'priest_silent' && !_showSilent) return false;
          if (v['role'] == 'rubric' && !_showRubrics) return false;
          return true;
        })
        .toList();

    final psalmSlot = _dailyReadings[_isVespers ? 'vespers_psalm' : 'matins_psalm'];
    final gospelSlot = _dailyReadings[_isVespers ? 'vespers_gospel' : 'matins_gospel'];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        SacredSectionBanner(
          imageAsset: 'assets/images/banner_raising_incense.jpg',
          title: _isVespers ? 'رفع بخور عشية' : 'رفع بخور باكر',
          subtitle: 'أواشي الكنيسة، أرباع الناقوس، والمزمور والإنجيل اليومي الكامل',
          badge: _isVespers ? 'عشية' : 'باكر',
          height: 92,
          margin: const EdgeInsets.only(bottom: 12),
        ),
        Row(
          children: [
            CopticCross(size: 16, color: p.accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                secTitle,
                style: GoogleFonts.amiri(
                  fontSize: 22 * fontScale.clamp(0.85, 1.3),
                  fontWeight: FontWeight.bold,
                  color: p.accent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (rawVerses.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Text(
              'فعّل خيار «ص.ك» في الأعلى لإظهار صلوات الكاهن السرية لهذا القسم.',
              style: GoogleFonts.cairo(color: p.inkMuted, fontSize: 13),
            ),
          )
        else
          ...rawVerses.map((v) => _buildPrayerCard(p, v, fontScale)),

        // LIVE Auto-Injected Today's Vespers or Matins Psalm & Gospel inside Section 11!
        if (isGospelSection && (psalmSlot != null || gospelSlot != null)) ...[
          const SizedBox(height: 6),
          if (psalmSlot != null && (psalmSlot['text'] ?? '').isNotEmpty)
            _buildLiveReadingCard(
              p: p,
              title: _isVespers ? 'مزمور عشية اليوم' : 'مزمور باكر اليوم',
              ref: psalmSlot['ref'] ?? '',
              text: psalmSlot['text'] ?? '',
              fontScale: fontScale,
            ),
          if (gospelSlot != null && (gospelSlot['text'] ?? '').isNotEmpty)
            _buildLiveReadingCard(
              p: p,
              title: _isVespers ? 'إنجيل عشية اليوم' : 'إنجيل باكر اليوم',
              ref: gospelSlot['ref'] ?? '',
              text: gospelSlot['text'] ?? '',
              fontScale: fontScale,
            ),
        ],
      ],
    );
  }

  Widget _buildLiveReadingCard({
    required AppPalette p,
    required String title,
    required String ref,
    required String text,
    required double fontScale,
  }) {
    final framing = CopticCalendarService.getReadingLiturgicalFraming(title, ref);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.goldBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: p.goldSoft,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  title,
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: p.gold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ref,
                  textAlign: TextAlign.left,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.cairo(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: p.crimson,
                  ),
                ),
              ),
            ],
          ),
          if (framing.intro.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              framing.intro,
              style: GoogleFonts.cairo(
                fontSize: 11.5 * fontScale,
                color: p.crimson,
                fontWeight: FontWeight.w600,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 10),
          SelectableText(
            text,
            textAlign: TextAlign.justify,
            style: GoogleFonts.amiri(
              fontSize: 20 * fontScale,
              height: 1.9,
              color: p.ink,
            ),
          ),
          if (framing.conclusion.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              '✦ ${framing.conclusion} ✦',
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                fontSize: 11.5 * fontScale,
                fontWeight: FontWeight.bold,
                color: p.gold,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPrayerCard(AppPalette p, Map<String, dynamic> v, double fontScale) {
    final role = '${v['role'] ?? 'people'}';
    final roleAr = '${v['roleArabic'] ?? 'الشعب'}';
    final ar = '${v['arabic'] ?? ''}'.trim();
    final ab = '${v['arabized'] ?? ''}'.trim();
    final cop = '${v['coptic'] ?? ''}'.trim();
    final en = '${v['english'] ?? ''}'.trim();

    // Subtle printed-Kholagy red rubric strip (never heavy prayer box)
    if (role == 'rubric') {
      return Container(
        margin: const EdgeInsets.only(bottom: 10, top: 2),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: p.crimson.withValues(alpha: p.isDark ? 0.10 : 0.06),
          borderRadius: BorderRadius.circular(11),
          border: Border(right: BorderSide(color: p.crimson.withValues(alpha: 0.65), width: 3)),
        ),
        child: Text(
          ar,
          style: GoogleFonts.cairo(
            fontSize: 12 * fontScale.clamp(0.85, 1.25),
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w600,
            color: p.crimson,
            height: 1.55,
          ),
        ),
      );
    }

    final rColor = _roleColor(p, role);
    final isPeople = role == 'people';

    final cols = <Widget>[];
    if (_kholagyColumns) {
      if (_showArabic && ar.isNotEmpty) {
        cols.add(Expanded(
          child: SelectableText(
            ar,
            style: _fontChoice.buildArabicStyle(
              fontSize: 17 * fontScale,
              height: 1.75,
              color: p.ink,
              fontWeight: isPeople ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ));
      }
      if (_showArabized && ab.isNotEmpty) {
        if (cols.isNotEmpty) cols.add(VerticalDivider(color: p.border, width: 12));
        cols.add(Expanded(
          child: SelectableText(
            ab,
            style: GoogleFonts.cairo(
              fontSize: 12.5 * fontScale,
              height: 1.6,
              color: p.gold,
              fontWeight: FontWeight.w600,
            ),
          ),
        ));
      }
      if (_showCoptic && cop.isNotEmpty) {
        if (cols.isNotEmpty) cols.add(VerticalDivider(color: p.border, width: 12));
        cols.add(Expanded(
          child: SelectableText(
            cop,
            textDirection: TextDirection.ltr,
            style: TextStyle(
              fontFamily: 'Coptic',
              fontSize: 13.5 * fontScale,
              height: 1.55,
              color: p.inkSecondary,
            ),
          ),
        ));
      }
      if (_showEnglish && en.isNotEmpty) {
        if (cols.isNotEmpty) cols.add(VerticalDivider(color: p.border, width: 12));
        cols.add(Expanded(
          child: SelectableText(
            en,
            textDirection: TextDirection.ltr,
            style: GoogleFonts.cairo(
              fontSize: 12 * fontScale,
              height: 1.5,
              color: p.inkMuted,
            ),
          ),
        ));
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isPeople ? p.goldSoft.withValues(alpha: p.isDark ? 0.45 : 0.6) : p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isPeople ? p.goldBorder : p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: rColor.withValues(alpha: p.isDark ? 0.18 : 0.11),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                roleAr,
                style: GoogleFonts.cairo(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: rColor,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (_kholagyColumns && cols.length > 1)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: cols,
              ),
            )
          else ...[
            if (_showArabic && ar.isNotEmpty)
              SelectableText(
                ar,
                style: _fontChoice.buildArabicStyle(
                  fontSize: 19.5 * fontScale,
                  height: 1.85,
                  color: p.ink,
                  fontWeight: isPeople ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            if (_showArabized && ab.isNotEmpty) ...[
              const SizedBox(height: 8),
              SelectableText(
                ab,
                style: GoogleFonts.cairo(
                  fontSize: 14 * fontScale,
                  height: 1.65,
                  color: p.gold,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (_showCoptic && cop.isNotEmpty) ...[
              const SizedBox(height: 8),
              SelectableText(
                cop,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.left,
                style: TextStyle(
                  fontFamily: 'Coptic',
                  fontSize: 15 * fontScale,
                  height: 1.6,
                  color: p.inkSecondary,
                ),
              ),
            ],
            if (_showEnglish && en.isNotEmpty) ...[
              const SizedBox(height: 8),
              SelectableText(
                en,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.left,
                style: GoogleFonts.cairo(
                  fontSize: 13 * fontScale,
                  height: 1.55,
                  color: p.inkMuted,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _toggle(AppPalette p, String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: active ? p.accent : p.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? p.accent : p.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              active ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
              size: 14,
              color: active ? p.onAccent : p.inkMuted,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: active ? p.onAccent : p.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
