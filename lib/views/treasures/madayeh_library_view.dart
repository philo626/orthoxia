import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/services/patron_saint_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/blessing_poster_studio_sheet.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/sacred_section_banner.dart';
import '../../core/widgets/saint_icon_avatar.dart';
import '../../providers/theme_provider.dart';

List<Map<String, dynamic>> _parseMadayehJson(String raw) {
  final list = jsonDecode(raw) as List;
  return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
}

String _normalizeArabicSearch(String input) {
  return input
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .trim()
      .toLowerCase();
}

/// Katameros-Organized Coptic Orthodox Madayeh & Tamagid Reader («مدايح الشهداء والقديسين»):
/// Complete 338+ authentic Coptic Orthodox Church praises across 205+ saints & 24 Arabic letters!
/// Exact 3-level cascading selector bar right under the Neo-Coptic Banner:
///   1) الحرف الأبجدي (أ ← ي)
///   2) اسم الشهيد أو القديس (يُظهر عدد المدائح لو للقديس أكتر من مديح)
///   3) اسم المديح (للتنقل بين مدائح نفس القديس بسهولة)
/// Plus lazy-virtualized 2-column poetic couplets reader (60fps even on 600+ couplet epics!).
class MadayehLibraryView extends StatefulWidget {
  const MadayehLibraryView({super.key});

  @override
  State<MadayehLibraryView> createState() => _MadayehLibraryViewState();
}

class _MadayehLibraryViewState extends State<MadayehLibraryView> {
  static List<Map<String, dynamic>>? _cachedItems;
  static const List<String> _arabicAlphaOrder = [
    'أ', 'ب', 'ت', 'ث', 'ج', 'ح', 'خ', 'د', 'ذ', 'ر', 'ز', 'س', 'ش', 'ص',
    'ض', 'ط', 'ظ', 'ع', 'غ', 'ف', 'ق', 'ك', 'ل', 'م', 'ن', 'ه', 'و', 'ي',
  ];

  final ScrollController _readerScrollCtrl = ScrollController();
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  bool _showSearch = false;
  String _selectedLetter = 'الكل';
  String _selectedSaint = '';
  String _selectedMadyhId = '';
  String _query = '';
  double _localFontBoost = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _readerScrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    if (_readerScrollCtrl.hasClients) {
      _readerScrollCtrl.jumpTo(0);
    }
  }

  Future<void> _load() async {
    try {
      await PatronSaintService.ensureLoaded();
      if (_cachedItems != null) {
        _items = _cachedItems!;
      } else {
        final raw = await rootBundle.loadString('assets/data/madayeh_tamagid.json');
        _items = await compute(_parseMadayehJson, raw);
        _cachedItems = _items;
      }
      if (_items.isNotEmpty) {
        _selectedLetter = 'الكل';
        _selectedSaint = '${_items.first['saint']}';
        _selectedMadyhId = '${_items.first['id']}';
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _resolveSaintPortrait(String saintName) {
    final s = saintName;
    if (s.contains('العذراء')) return 'assets/images/saints/virgin_mary.jpg';
    if (s.contains('ميخائيل')) return 'assets/images/saints/archangel_michael.jpg';
    if (s.contains('مارجرجس')) return 'assets/images/saints/st_george.jpg';
    if (s.contains('مارمرقس')) return 'assets/images/saints/st_mark.jpg';
    if (s.contains('كيرلس السادس')) return 'assets/images/saints/pope_kyrillos.jpg';
    if (s.contains('دميانة')) return 'assets/images/saints/st_demiana.jpg';
    if (s.contains('أنطونيوس')) return 'assets/images/saints/st_anthony.jpg';
    if (s.contains('مارمينا')) return 'assets/images/saints/st_mina.jpg';
    if (s.contains('موسى الأسود')) return 'assets/images/saints/st_moses.jpg';
    if (s.contains('أبانوب')) return 'assets/images/saints/st_abanoub.jpg';
    if (s.contains('أثناسيوس')) return 'assets/images/saints/st_athanasius.jpg';
    if (s.contains('أبو سيفين') || s.contains('مرقوريوس')) {
      return 'assets/images/saints/st_philopateer.jpg';
    }
    for (final ps in PatronSaintService.saints) {
      if (ps.shortName.length >= 4 && s.contains(ps.shortName)) {
        return PatronSaintService.getImageUrlForSaint(ps);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fontScale = context.watch<ThemeProvider>().fontScale;

    // 1. Build sorted available letters list
    final letterSet = <String>{};
    for (final item in _items) {
      final l = '${item['letter'] ?? ''}'.trim();
      if (l.isNotEmpty) letterSet.add(l);
    }
    final sortedLetters = letterSet.toList()
      ..sort((a, b) {
        final ia = _arabicAlphaOrder.indexOf(a);
        final ib = _arabicAlphaOrder.indexOf(b);
        return (ia == -1 ? 99 : ia).compareTo(ib == -1 ? 99 : ib);
      });
    final letterOptions = <String>['الكل', ...sortedLetters];
    final safeLetter =
        letterOptions.contains(_selectedLetter) ? _selectedLetter : 'الكل';

    // 2. Filter items by letter & smart Arabic-normalized search query
    final qNorm = _normalizeArabicSearch(_query);
    final letterFiltered = _items.where((item) {
      if (safeLetter != 'الكل' && '${item['letter']}' != safeLetter) {
        return false;
      }
      if (qNorm.isEmpty) return true;
      final saintNorm = _normalizeArabicSearch('${item['saint']}');
      final titleNorm = _normalizeArabicSearch('${item['title']}');
      final refrainNorm = _normalizeArabicSearch('${item['refrain'] ?? ''}');
      return saintNorm.contains(qNorm) ||
          titleNorm.contains(qNorm) ||
          refrainNorm.contains(qNorm);
    }).toList();

    // 3. Group unique saints under current letter/query (preserving order)
    final saintMap = <String, List<Map<String, dynamic>>>{};
    for (final item in letterFiltered) {
      final sName = '${item['saint']}';
      saintMap.putIfAbsent(sName, () => []).add(item);
    }
    final uniqueSaints = saintMap.keys.toList();
    final safeSaint = uniqueSaints.isEmpty
        ? ''
        : (saintMap.containsKey(_selectedSaint) ? _selectedSaint : uniqueSaints.first);

    // 4. All madayeh belonging to the chosen saint!
    final saintMadayeh = saintMap[safeSaint] ?? const <Map<String, dynamic>>[];
    final current = saintMadayeh.isEmpty
        ? null
        : saintMadayeh.firstWhere(
            (m) => '${m['id']}' == _selectedMadyhId,
            orElse: () => saintMadayeh.first,
          );
    final safeMadyhId = current == null ? '' : '${current['id']}';

    final totalSaints = _items.map((e) => e['saint']).toSet().length;

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        elevation: 0,
        title: Text(
          'مدايح الشهداء والقديسين',
          style: GoogleFonts.amiri(
            fontWeight: FontWeight.bold,
            fontSize: 23,
            color: p.ink,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'بحث باسم القديس أو المديح',
            icon: Icon(
              _showSearch ? Icons.close_rounded : Icons.search_rounded,
              color: p.accent,
            ),
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch) _query = '';
              });
            },
          ),
          IconButton(
            tooltip: 'تكبير الخط',
            icon: Icon(Icons.text_increase_rounded, size: 20, color: p.inkSecondary),
            onPressed: () => setState(
              () => _localFontBoost = (_localFontBoost + 1.5).clamp(-3.0, 8.0),
            ),
          ),
          IconButton(
            tooltip: 'تصغير الخط',
            icon: Icon(Icons.text_decrease_rounded, size: 20, color: p.inkSecondary),
            onPressed: () => setState(
              () => _localFontBoost = (_localFontBoost - 1.5).clamp(-3.0, 8.0),
            ),
          ),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: p.accent, strokeWidth: 2))
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 740),
                child: Column(
                  children: [
                    // Handcrafted Neo-Coptic Angels & Praises Banner
                    SacredSectionBanner(
                      imageAsset: 'assets/images/banner_madayeh.jpg',
                      title: 'المدائح والتماجيد القبطية الكاملة',
                      subtitle:
                          '${_items.length} مديحاً وتمجيداً كاملاً لـ $totalSaints قديساً وشهيداً — مرتبة بالحرف والقديس واسم المديح',
                      badge: 'نصوص كنسية كاملة',
                      height: 102,
                      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    ),

                    if (_showSearch)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: TextField(
                          autofocus: true,
                          onChanged: (v) {
                            setState(() {
                              _query = v;
                              _selectedSaint = '';
                              _selectedMadyhId = '';
                            });
                            _scrollToTop();
                          },
                          style: GoogleFonts.cairo(color: p.ink, fontSize: 13),
                          decoration: const InputDecoration(
                            isDense: true,
                            hintText: 'ابحث باسم القديس أو الشهيد أو المديح...',
                            prefixIcon: Icon(Icons.search_rounded, size: 19),
                          ),
                        ),
                      ),

                    // ==============================================================
                    // EXACT KATAMEROS-STYLE 3-DROPDOWN SELECTOR BAR:
                    // [ الحرف ]  +  [ اسم الشهيد / القديس ]  +  [ اسم المديح ]
                    // ==============================================================
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              // Dropdown 1: الحرف
                              SizedBox(
                                width: 84,
                                child: LiturgicalDropdownBox<String>(
                                  label: 'الحرف',
                                  dense: true,
                                  value: safeLetter,
                                  items: letterOptions
                                      .map(
                                        (l) => DropdownMenuItem<String>(
                                          value: l,
                                          child: Text(
                                            l,
                                            style: GoogleFonts.cairo(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.bold,
                                              color: p.ink,
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) {
                                    if (v == null) return;
                                    HapticFeedback.selectionClick();
                                    setState(() {
                                      _selectedLetter = v;
                                      _selectedSaint = '';
                                      _selectedMadyhId = '';
                                    });
                                    _scrollToTop();
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Dropdown 2: اسم الشهيد أو القديس
                              Expanded(
                                child: uniqueSaints.isEmpty
                                    ? Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: p.surfaceSubtle,
                                          borderRadius: BorderRadius.circular(13),
                                          border: Border.all(color: p.border),
                                        ),
                                        child: Text(
                                          'لا يوجد قديس مطابق',
                                          style: GoogleFonts.cairo(
                                              fontSize: 12, color: p.inkMuted),
                                        ),
                                      )
                                    : LiturgicalDropdownBox<String>(
                                        label: 'الشهيد / القديس (${uniqueSaints.length})',
                                        dense: true,
                                        value: safeSaint,
                                        items: uniqueSaints.map((sName) {
                                          final cnt = saintMap[sName]?.length ?? 1;
                                          return DropdownMenuItem<String>(
                                            value: sName,
                                            child: Text(
                                              cnt > 1 ? '$sName ($cnt مدائح)' : sName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.cairo(
                                                fontSize: 12.2,
                                                fontWeight: FontWeight.bold,
                                                color: p.ink,
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                        onChanged: (v) {
                                          if (v == null) return;
                                          HapticFeedback.selectionClick();
                                          setState(() {
                                            _selectedSaint = v;
                                            _selectedMadyhId = '';
                                          });
                                          _scrollToTop();
                                        },
                                      ),
                              ),
                            ],
                          ),
                          // Dropdown 3: اسم المديح
                          if (saintMadayeh.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            LiturgicalDropdownBox<String>(
                              label: saintMadayeh.length > 1
                                  ? 'اختر المديح (${saintMadayeh.length} مدائح لهذا القديس)'
                                  : 'اسم المديح',
                              dense: true,
                              value: safeMadyhId,
                              items: saintMadayeh.map((m) {
                                final cCount = (m['couplets'] as List?)?.length ?? 0;
                                return DropdownMenuItem<String>(
                                  value: '${m['id']}',
                                  child: Text(
                                    '${m['title']} ($cCount بيت)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.cairo(
                                      fontSize: 12.2,
                                      fontWeight: FontWeight.bold,
                                      color: p.accent,
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: (v) {
                                if (v == null) return;
                                HapticFeedback.selectionClick();
                                setState(() => _selectedMadyhId = v);
                                _scrollToTop();
                              },
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Lazy-Virtualized 2-Column Traditional Poetic Couplets Reader
                    Expanded(
                      child: current == null
                          ? Center(
                              child: Text('لا يوجد مديح مطابق للبحث.',
                                  style: GoogleFonts.cairo(color: p.inkMuted)),
                            )
                          : _buildVirtualizedMadeyhReader(
                              context,
                              p,
                              current,
                              fontScale,
                            ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildVirtualizedMadeyhReader(
    BuildContext context,
    AppPalette p,
    Map<String, dynamic> item,
    double fontScale,
  ) {
    final rawCouplets = item['couplets'] as List? ?? const [];
    final coupletCount = rawCouplets.length;
    final saintName = '${item['saint']}';
    final title = '${item['title']}';
    final refrain = '${item['refrain'] ?? ''}';
    final portraitUrl = _resolveSaintPortrait(saintName);

    String buildFullPlain() {
      final buf = StringBuffer()
        ..writeln('$saintName — $title');
      if (refrain.isNotEmpty) buf.writeln('المرد: $refrain');
      buf.writeln();
      for (final raw in rawCouplets) {
        final pair = raw as List;
        final a = pair.isNotEmpty ? '${pair[0]}' : '';
        final b = pair.length > 1 ? '${pair[1]}' : '';
        buf.writeln(b.isNotEmpty ? '$a   •   $b' : a);
      }
      return buf.toString();
    }

    // itemCount: 1 (header) + coupletCount (virtualized rows) + 1 (footer actions)
    return ListView.builder(
      controller: _readerScrollCtrl,
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 36),
      itemCount: coupletCount + 2,
      itemBuilder: (context, index) {
        // 0. Illuminated Saint & Praise Header Card
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.goldSoft,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.goldBorder),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      if (portraitUrl != null) ...[
                        SaintIconAvatar(
                          imageUrl: portraitUrl,
                          size: 56,
                          shape: SaintAvatarShape.arch,
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: portraitUrl != null
                              ? CrossAxisAlignment.start
                              : CrossAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisAlignment: portraitUrl != null
                                  ? MainAxisAlignment.start
                                  : MainAxisAlignment.center,
                              children: [
                                CopticCross(size: 14, color: p.accent),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    saintName,
                                    textAlign: portraitUrl != null
                                        ? TextAlign.start
                                        : TextAlign.center,
                                    style: GoogleFonts.amiri(
                                      fontSize: (20 + _localFontBoost * 0.4) *
                                          fontScale.clamp(0.85, 1.3),
                                      fontWeight: FontWeight.bold,
                                      color: p.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '$title  •  $coupletCount بيت كامل',
                              textAlign: portraitUrl != null
                                  ? TextAlign.start
                                  : TextAlign.center,
                              style: GoogleFonts.cairo(
                                fontSize: 11.8,
                                fontWeight: FontWeight.w700,
                                color: p.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (refrain.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.border),
                      ),
                      child: Text(
                        'المرد: $refrain',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: p.crimson,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }

        // Last item: Share & Copy Actions
        if (index == coupletCount + 1) {
          return Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      Clipboard.setData(ClipboardData(text: buildFullPlain()));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('تم نسخ المديح كاملاً ($coupletCount بيت)',
                              style: GoogleFonts.cairo()),
                        ),
                      );
                    },
                    icon: Icon(Icons.copy_rounded, size: 17, color: p.accent),
                    label: Text('نسخ المديح',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final preview = rawCouplets.take(4).map((raw) {
                        final pair = raw as List;
                        final a = pair.isNotEmpty ? '${pair[0]}' : '';
                        final b = pair.length > 1 ? '${pair[1]}' : '';
                        return b.isNotEmpty ? '$a — $b' : a;
                      }).join('\n');
                      BlessingPosterStudioSheet.show(
                        context,
                        title: saintName,
                        bodyText: preview,
                        reference: title,
                      );
                    },
                    icon: const Icon(Icons.ios_share_rounded, size: 17),
                    label: Text('مشاركة كبطاقة بركة',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          );
        }

        // Virtualized Poetic Couplet Row (1..coupletCount)
        final cIdx = index - 1;
        final pair = rawCouplets[cIdx] as List;
        final rightHemistich = pair.isNotEmpty ? '${pair[0]}' : '';
        final leftHemistich = pair.length > 1 ? '${pair[1]}' : '';
        final isFirst = cIdx == 0;
        final isLast = cIdx == coupletCount - 1;
        final isAlt = cIdx.isOdd;

        final borderRadius = BorderRadius.vertical(
          top: isFirst ? const Radius.circular(18) : Radius.zero,
          bottom: isLast ? const Radius.circular(18) : Radius.zero,
        );

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: isAlt ? p.surfaceSubtle : p.surface,
            borderRadius: borderRadius,
            border: Border(
              left: BorderSide(color: p.border),
              right: BorderSide(color: p.border),
              top: isFirst ? BorderSide(color: p.border) : BorderSide.none,
              bottom: isLast ? BorderSide(color: p.border) : BorderSide.none,
            ),
          ),
          child: leftHemistich.isEmpty
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CopticCross(size: 10, color: p.gold.withValues(alpha: 0.75)),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        rightHemistich,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.amiri(
                          fontSize: (18.5 + _localFontBoost) *
                              fontScale.clamp(0.85, 1.35),
                          fontWeight: FontWeight.bold,
                          color: p.crimson,
                          height: 1.55,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CopticCross(size: 10, color: p.gold.withValues(alpha: 0.75)),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        rightHemistich,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.amiri(
                          fontSize: (18.5 + _localFontBoost) *
                              fontScale.clamp(0.85, 1.35),
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                          height: 1.55,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                      child: CopticCross(
                        size: 11,
                        color: p.gold.withValues(alpha: 0.75),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        leftHemistich,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.amiri(
                          fontSize: (18.5 + _localFontBoost) *
                              fontScale.clamp(0.85, 1.35),
                          fontWeight: FontWeight.w600,
                          color: p.inkSecondary,
                          height: 1.55,
                        ),
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}
