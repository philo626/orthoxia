import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/services/coptic_calendar_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/sacred_section_banner.dart';
import '../../providers/theme_provider.dart';

/// Organized 36-Topic Coptic Liturgical Rites Encyclopedia («الموسوعة الطقسية الشاملة»):
/// - Live "Today's Active Rite" Banner calculated from the Coptic liturgical calendar
/// - 6 Clear Categories (الكل • الأصوام • الأعياد والمواسم • أسبوع الآلام • القداسات والأسرار • المذبح والملابس)
/// - Instant Search + Browsable Cards + Clean Deep Reader Mode
class LiturgicalEncyclopediaView extends StatefulWidget {
  const LiturgicalEncyclopediaView({super.key});

  @override
  State<LiturgicalEncyclopediaView> createState() => _LiturgicalEncyclopediaViewState();
}

class _LiturgicalEncyclopediaViewState extends State<LiturgicalEncyclopediaView> {
  List<Map<String, dynamic>> _rites = [];
  bool _loading = true;
  String _selectedCategory = 'all';
  String _query = '';
  int? _openRiteGlobalIdx;

  static const List<({String id, String label, IconData icon})> _categories = [
    (id: 'all', label: 'الكل', icon: Icons.grid_view_rounded),
    (id: 'fasts', label: 'الأصوام', icon: Icons.nights_stay_rounded),
    (id: 'feasts', label: 'الأعياد والمواسم', icon: Icons.auto_awesome_rounded),
    (id: 'holy_week', label: 'أسبوع الآلام', icon: Icons.church_rounded),
    (id: 'sacraments', label: 'القداسات والأسرار', icon: Icons.menu_book_rounded),
    (id: 'altar', label: 'المذبح والملابس', icon: Icons.account_balance_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final raw = await rootBundle.loadString('assets/data/liturgical_rites_encyclopedia.json');
      _rites = (jsonDecode(raw) as List).map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _categoryForRite(Map<String, dynamic> rite) {
    final id = '${rite['id'] ?? ''}';
    if (id.contains('holy_week') || id.contains('lazarus') || id.contains('palm')) {
      return 'holy_week';
    }
    if (id.contains('fast') ||
        id.contains('jonah') ||
        id.contains('lent') ||
        id.contains('paramoun') ||
        id.contains('apostles') ||
        id.contains('virgin') ||
        id.contains('prostrations')) {
      return 'fasts';
    }
    if (id.contains('altar') ||
        id.contains('iconostasis') ||
        id.contains('qorban') ||
        id.contains('censer') ||
        id.contains('vestments') ||
        id.contains('cymbals')) {
      return 'altar';
    }
    if (id.contains('liturg') ||
        id.contains('baptism') ||
        id.contains('matrimony') ||
        id.contains('unction') ||
        id.contains('lakkan') ||
        id.contains('katameros') ||
        id.contains('agpeya') ||
        id.contains('litanies') ||
        id.contains('tasbeha') ||
        id.contains('vespers_clock')) {
      return 'sacraments';
    }
    return 'feasts';
  }

  String _categoryLabelForId(String catId) {
    for (final c in _categories) {
      if (c.id == catId) return c.label;
    }
    return 'طقس كنسي';
  }

  int _findTodayRiteIndex() {
    if (_rites.isEmpty) return 0;
    final season = CopticCalendarService.todayLiturgical().seasonName;
    String targetId = 'rite_annual';
    if (season.contains('كيهك') || season.contains('الميلاد')) {
      targetId = 'rite_nativity_fast_kiahk';
    } else if (season.contains('يونان') || season.contains('نينوى')) {
      targetId = 'rite_jonah';
    } else if (season.contains('البصخة') || season.contains('الآلام')) {
      targetId = 'rite_holy_week';
    } else if (season.contains('الشعانين')) {
      targetId = 'rite_palm_and_cross';
    } else if (season.contains('الصوم الكبير') || season.contains('الأربعيني')) {
      targetId = 'rite_great_lent';
    } else if (season.contains('الخماسين') || season.contains('القيامة')) {
      targetId = 'rite_pentecost_50';
    } else if (season.contains('الرسل')) {
      targetId = 'rite_apostles';
    } else if (season.contains('العذراء')) {
      targetId = 'rite_virgin_mary';
    } else if (season.contains('النيروز')) {
      targetId = 'rite_nayrouz';
    }
    final idx = _rites.indexWhere((r) => r['id'] == targetId);
    return idx >= 0 ? idx : 0;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fontScale = context.watch<ThemeProvider>().fontScale;
    final todayCoptic = CopticCalendarService.todayLiturgical();

    final q = _query.trim();
    final filteredIndices = <int>[];
    for (int i = 0; i < _rites.length; i++) {
      final r = _rites[i];
      if (_selectedCategory != 'all' && _categoryForRite(r) != _selectedCategory) {
        continue;
      }
      if (q.isNotEmpty) {
        final hay = '${r['title']} ${r['period']} ${r['tune']} ${r['liturgy_notes']}';
        if (!hay.contains(q)) continue;
      }
      filteredIndices.add(i);
    }

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        elevation: 0,
        leading: _openRiteGlobalIdx != null
            ? IconButton(
                tooltip: 'رجوع لقائمة الطقوس',
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => setState(() => _openRiteGlobalIdx = null),
              )
            : null,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _openRiteGlobalIdx != null
                  ? '${_rites[_openRiteGlobalIdx!]['title']}'
                  : 'الموسوعة الطقسية الشاملة',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.sacred(
                fontWeight: FontWeight.bold,
                fontSize: 21,
                color: p.ink,
                height: 1.15,
              ),
            ),
            Text(
              _openRiteGlobalIdx != null
                  ? _categoryLabelForId(_categoryForRite(_rites[_openRiteGlobalIdx!]))
                  : 'مُنظّمة حسب المواسم والأصوام والأعياد والأسرار (${_rites.length} موضوعاً)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.ui(fontSize: 11, color: p.inkMuted),
            ),
          ],
        ),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: p.accent, strokeWidth: 2))
          : _rites.isEmpty
              ? Center(
                  child: Text(
                    'تعذر تحميل الموسوعة الطقسية',
                    style: AppTypography.ui(color: p.inkMuted),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 740),
                    child: _openRiteGlobalIdx != null
                        ? _buildRiteDetails(p, _openRiteGlobalIdx!, fontScale)
                        : Column(
                            children: [
                              const SacredSectionBanner(
                                imageAsset: 'assets/images/home_treasures_manuscript.jpg',
                                title: 'شرح الطقس القبطي الأرثوذكسي',
                                subtitle: 'الأصوام • الأعياد • البصخة • القداسات والأسرار • المذبح والملابس',
                                badge: 'الموسوعة الطقسية',
                                height: 94,
                                margin: EdgeInsets.fromLTRB(16, 6, 16, 6),
                              ),

                              // Live Today's Active Rite Quick Card
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _openRiteGlobalIdx = _findTodayRiteIndex());
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: p.goldSoft,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: p.goldBorder),
                                    ),
                                    child: Row(
                                      children: [
                                        CopticCross(size: 16, color: p.accent),
                                        const SizedBox(width: 9),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'طقس اليوم: ${todayCoptic.seasonName}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.cairo(
                                                  fontSize: 12.2,
                                                  fontWeight: FontWeight.w800,
                                                  color: p.ink,
                                                ),
                                              ),
                                              Text(
                                                '${todayCoptic.formatted} — اضغط لقراءة ترتيب وطقس اليوم',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.cairo(
                                                  fontSize: 10.8,
                                                  color: p.accent,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Icon(Icons.arrow_forward_ios_rounded, size: 14, color: p.accent),
                                      ],
                                    ),
                                  ),
                                ),
                              ),

                              // Search Input
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                                child: TextField(
                                  onChanged: (v) => setState(() => _query = v),
                                  style: GoogleFonts.cairo(fontSize: 13, color: p.ink),
                                  decoration: const InputDecoration(
                                    hintText: 'ابحث في الطقوس (الصوم الكبير، البصخة، اللقان، الشورية، المذبح...)...',
                                    prefixIcon: Icon(Icons.search_rounded, size: 19),
                                    isDense: true,
                                  ),
                                ),
                              ),

                              // 6 Organized Category Pills
                              SizedBox(
                                height: 38,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  itemCount: _categories.length,
                                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                                  itemBuilder: (_, idx) {
                                    final cat = _categories[idx];
                                    final sel = _selectedCategory == cat.id;
                                    final count = cat.id == 'all'
                                        ? _rites.length
                                        : _rites.where((r) => _categoryForRite(r) == cat.id).length;
                                    return ChoiceChip(
                                      showCheckmark: false,
                                      selected: sel,
                                      selectedColor: p.accent,
                                      backgroundColor: p.surfaceElevated,
                                      side: BorderSide(color: sel ? p.accent : p.border),
                                      visualDensity: VisualDensity.compact,
                                      label: Text(
                                        '${cat.label} ($count)',
                                        style: GoogleFonts.cairo(
                                          fontSize: 11.2,
                                          fontWeight: FontWeight.w700,
                                          color: sel ? p.onAccent : p.ink,
                                        ),
                                      ),
                                      onSelected: (_) {
                                        HapticFeedback.selectionClick();
                                        setState(() => _selectedCategory = cat.id);
                                      },
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 8),

                              // Organized Browsable Rites List
                              Expanded(
                                child: filteredIndices.isEmpty
                                    ? Center(
                                        child: Text(
                                          'مفيش طقس مطابق للبحث ده — جرّب كلمة تانية.',
                                          style: GoogleFonts.cairo(color: p.inkMuted, fontSize: 13),
                                        ),
                                      )
                                    : ListView.separated(
                                        padding: const EdgeInsets.fromLTRB(16, 2, 16, 42),
                                        itemCount: filteredIndices.length,
                                        separatorBuilder: (_, _) => const SizedBox(height: 9),
                                        itemBuilder: (_, idx) {
                                          final globalIdx = filteredIndices[idx];
                                          final rite = _rites[globalIdx];
                                          final catId = _categoryForRite(rite);
                                          return InkWell(
                                            borderRadius: BorderRadius.circular(16),
                                            onTap: () {
                                              HapticFeedback.selectionClick();
                                              setState(() => _openRiteGlobalIdx = globalIdx);
                                            },
                                            child: Container(
                                              padding: const EdgeInsets.all(14),
                                              decoration: BoxDecoration(
                                                color: p.surfaceElevated,
                                                borderRadius: BorderRadius.circular(16),
                                                border: Border.all(color: p.border),
                                              ),
                                              child: Row(
                                                children: [
                                                  Container(
                                                    width: 38,
                                                    height: 38,
                                                    decoration: BoxDecoration(
                                                      color: p.goldSoft,
                                                      borderRadius: BorderRadius.circular(11),
                                                      border: Border.all(color: p.goldBorder),
                                                    ),
                                                    alignment: Alignment.center,
                                                    child: Text(
                                                      '${globalIdx + 1}',
                                                      style: GoogleFonts.cairo(
                                                        fontSize: 13,
                                                        fontWeight: FontWeight.w800,
                                                        color: p.accent,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 11),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Text(
                                                          '${rite['title']}',
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: GoogleFonts.amiri(
                                                            fontSize: 18.5,
                                                            fontWeight: FontWeight.bold,
                                                            color: p.ink,
                                                          ),
                                                        ),
                                                        const SizedBox(height: 2),
                                                        Text(
                                                          '${rite['period']}',
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: GoogleFonts.cairo(
                                                            fontSize: 11.2,
                                                            color: p.inkMuted,
                                                          ),
                                                        ),
                                                        const SizedBox(height: 4),
                                                        Container(
                                                          padding: const EdgeInsets.symmetric(
                                                            horizontal: 7,
                                                            vertical: 1.5,
                                                          ),
                                                          decoration: BoxDecoration(
                                                            color: p.surfaceMuted,
                                                            borderRadius: BorderRadius.circular(6),
                                                          ),
                                                          child: Text(
                                                            '${_categoryLabelForId(catId)} • ${rite['tune']}',
                                                            maxLines: 1,
                                                            overflow: TextOverflow.ellipsis,
                                                            style: GoogleFonts.cairo(
                                                              fontSize: 10,
                                                              fontWeight: FontWeight.w700,
                                                              color: p.accent,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Icon(
                                                    Icons.chevron_left_rounded,
                                                    color: p.inkMuted,
                                                    size: 20,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                              ),
                            ],
                          ),
                  ),
                ),
    );
  }

  Widget _buildRiteDetails(AppPalette p, int globalIdx, double fontScale) {
    final rite = _rites[globalIdx];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
      children: [
        // Season Header Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: p.goldSoft,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: p.goldBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CopticCross(size: 18, color: p.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${rite['title']}',
                      style: GoogleFonts.amiri(
                        fontSize: 23 * fontScale.clamp(0.85, 1.3),
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'الفترة: ${rite['period']}',
                style: GoogleFonts.cairo(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: p.accent,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        _infoBlock(
          p: p,
          icon: Icons.music_note_rounded,
          title: 'نغمة ولحن الموسم',
          body: '${rite['tune']}',
          fontScale: fontScale,
        ),
        _infoBlock(
          p: p,
          icon: Icons.schedule_rounded,
          title: 'ترتيب صلوات الأجبية',
          body: '${rite['agpeya']}',
          fontScale: fontScale,
        ),
        _infoBlock(
          p: p,
          icon: Icons.spa_outlined,
          title: 'درجة الصوم والانقطاع',
          body: '${rite['fasting']}',
          fontScale: fontScale,
        ),
        _infoBlock(
          p: p,
          icon: Icons.church_outlined,
          title: 'الملاحظات والترتيب الطقسي الكامل',
          body: '${rite['liturgy_notes']}',
          fontScale: fontScale,
        ),

        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: globalIdx > 0
                    ? () => setState(() => _openRiteGlobalIdx = globalIdx - 1)
                    : null,
                icon: const Icon(Icons.chevron_right_rounded, size: 18),
                label: Text('الموضوع السابق', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: globalIdx < _rites.length - 1
                    ? () => setState(() => _openRiteGlobalIdx = globalIdx + 1)
                    : null,
                icon: const Icon(Icons.chevron_left_rounded, size: 18),
                label: Text('الموضوع التالي', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _infoBlock({
    required AppPalette p,
    required IconData icon,
    required String title,
    required String body,
    required double fontScale,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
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
              Icon(icon, size: 18, color: p.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.cairo(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: p.accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SelectableText(
            body,
            style: GoogleFonts.cairo(
              fontSize: 13.8 * fontScale,
              height: 1.75,
              color: p.ink,
            ),
          ),
        ],
      ),
    );
  }
}
