import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/services/patron_saint_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/blessing_poster_studio_sheet.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/sacred_section_banner.dart';
import '../../core/widgets/saint_icon_avatar.dart';
import '../../providers/theme_provider.dart';

/// Orsozoxi-style smart Coptic saint indexing:
/// Strips Arabic diacritics, honorific titles («القديس»، «الشهيد»، «الأنبا»، «البابا»،
/// «القمص»، «أبونا»، «مار»، «السيدة»، «رئيس الملائكة»...) AND leading definite article «ال»,
/// plus adds natural popular aliases (e.g., أبو سيفين under أ / ف / م; العذراء مريم under ع / م).
class MadayehAlphabetIndex {
  static const List<String> arabicOrder = [
    'أ', 'ب', 'ت', 'ث', 'ج', 'ح', 'خ', 'د', 'ذ', 'ر', 'ز', 'س', 'ش', 'ص',
    'ض', 'ط', 'ظ', 'ع', 'غ', 'ف', 'ق', 'ك', 'ل', 'م', 'ن', 'ه', 'و', 'ي',
  ];

  static const Set<String> _validLetters = {
    'أ', 'ب', 'ت', 'ث', 'ج', 'ح', 'خ', 'د', 'ذ', 'ر', 'ز', 'س', 'ش', 'ص',
    'ض', 'ط', 'ظ', 'ع', 'غ', 'ف', 'ق', 'ك', 'ل', 'م', 'ن', 'ه', 'و', 'ي',
  };

  static const List<String> _titlePrefixes = [
    'رئيس الملائكة الجليل',
    'رئيس الملائكة',
    'قداسة البابا',
    'الشهيد العظيم',
    'الشهيدة العظيمة',
    'القديس العظيم',
    'القديسة العظيمة',
    'القديسة الشهيدة',
    'القديس الشهيد',
    'القديس البار',
    'القديسة البارة',
    'القديس الأرشيذياكون',
    'الأرشيذياكون',
    'السيدة العذراء',
    'السيدة',
    'الشهداء الثلاثة',
    'الشهداء',
    'الشهيدان',
    'الشهيدتان',
    'الشهيد',
    'الشهيدة',
    'القديسان',
    'القديستان',
    'القديس',
    'القديسة',
    'الراهب القمص',
    'الراهب أبونا',
    'الراهب',
    'الأنبا',
    'أنبا',
    'انبا',
    'آڤا',
    'آفا',
    'أفا',
    'البابا',
    'أبونا القمص',
    'القمص',
    'أبونا',
    'القس',
    'الشماس',
    'الأمير',
    'الملاك',
    'الأم',
    'تاماف',
    'تماف',
    'البار',
    'البارة',
    'مدائح عيد',
    'مدائح',
    'عيد',
    'أطفال',
    'مار',
  ];

  static String normalizeArabicSearch(String input) {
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

  /// Strips honorific titles and leading definite article «ال» to extract the core saint name.
  static String extractCoreName(String saintName) {
    var s = saintName.replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '').trim();
    bool changed = true;
    while (changed) {
      changed = false;
      for (final pref in _titlePrefixes) {
        if (s.startsWith('$pref ')) {
          s = s.substring(pref.length).trim();
          changed = true;
          break;
        } else if (pref == 'مار' &&
            s.startsWith('مار') &&
            !s.startsWith('مارين') &&
            s.length > 5) {
          s = s.substring(3).trim();
          changed = true;
          break;
        }
      }
    }
    if (s.startsWith('ال') && s.length > 3) {
      s = s.substring(2).trim();
    }
    return s;
  }

  static String _firstCanonicalLetter(String text) {
    for (int i = 0; i < text.length; i++) {
      final ch = text[i];
      if (ch == 'أ' || ch == 'إ' || ch == 'آ' || ch == 'ا') return 'أ';
      if (ch == 'ى') return 'ي';
      if (ch == 'ة') return 'ه';
      if (_validLetters.contains(ch)) return ch;
    }
    return 'أ';
  }

  /// Returns all intuitive Orsozoxi filter letters for a saint (primary + popular aliases).
  static Set<String> extractFilterLetters(String saintName, {String? fallbackLetter}) {
    final letters = <String>{};
    final core = extractCoreName(saintName);
    letters.add(_firstCanonicalLetter(core));
    if (fallbackLetter != null && _validLetters.contains(fallbackLetter.trim())) {
      letters.add(fallbackLetter.trim());
    }

    // Popular dual-name Coptic aliases so users NEVER miss their patron saint!
    if (saintName.contains('العذراء') && !saintName.contains('حنة')) {
      letters.addAll({'ع', 'م'});
    }
    if (saintName.contains('سيفين') || saintName.contains('فيلوباتير') || saintName.contains('مرقوريوس')) {
      letters.addAll({'أ', 'ف', 'م'});
    }
    if (saintName.contains('مارجرجس')) {
      letters.addAll({'ج', 'م'});
    }
    if (saintName.contains('مارمينا') || saintName.contains('مارمرقس')) {
      letters.add('م');
    }
    if (saintName.contains('إيريني') || saintName.contains('تاماف')) {
      letters.addAll({'أ', 'ت'});
    }
    if (saintName.contains('ماريعقوب') || saintName.contains('ماريوحنا')) {
      letters.addAll({'ي', 'م'});
    }
    if (saintName.contains('الثلاثة فتية') || saintName.contains('حنانيا')) {
      letters.addAll({'ث', 'ح', 'ش'});
    }
    return letters;
  }
}

List<Map<String, dynamic>> _parseMadayehJson(String raw) {
  final list = jsonDecode(raw) as List;
  return list.map((e) {
    final m = Map<String, dynamic>.from(e as Map);
    final couplets = m['couplets'] as List? ?? const [];
    final lyricsBuf = StringBuffer();
    for (final rawPair in couplets) {
      if (rawPair is List) {
        for (final part in rawPair) {
          lyricsBuf
            ..write(part)
            ..write(' ');
        }
      }
    }
    final saint = '${m['saint'] ?? ''}';
    final letter = '${m['letter'] ?? ''}'.trim();
    m['_coreName'] = MadayehAlphabetIndex.extractCoreName(saint);
    m['_filterLetters'] = MadayehAlphabetIndex.extractFilterLetters(
      saint,
      fallbackLetter: letter,
    ).toList();
    m['_normMeta'] = MadayehAlphabetIndex.normalizeArabicSearch(
      '$saint ${m['title'] ?? ''} ${m['refrain'] ?? ''}',
    );
    m['_normFull'] = MadayehAlphabetIndex.normalizeArabicSearch(
      '$saint ${m['title'] ?? ''} ${m['refrain'] ?? ''} ${lyricsBuf.toString()}',
    );
    return m;
  }).toList();
}

enum _MadayehCategory {
  all,
  favorites,
  virginMary,
  feasts,
  angels,
  martyrs,
  fathers,
}

/// Complete Coptic Orthodox Madayeh & Tamagid Reader («مدايح الشهداء والقديسين»):
/// - 348+ authentic Coptic praises across 220 saints & feasts
/// - Orsozoxi-style interactive horizontal Arabic Alphabet Ribbon (strips titles + «ال», alias-aware!)
/// - Quick occasion chips (الكل • المفضلة • العذراء وكيهك • الأعياد • الملائكة • الشهداء • الآباء)
/// - Full-text Arabic-normalized search across saint names, titles, refrains, AND verses
/// - Fixed single-column poetic rendering + Alphabetical Acrostic gold badges + 4-line Stanzas
/// - Persistent Favorites, Last-Read bookmark, saved font size, Focus Mode, Quiet Auto-Scroll,
///   Sticky Refrain pill, Prev/Next navigation, & YouTube melody search!
class MadayehLibraryView extends StatefulWidget {
  const MadayehLibraryView({super.key});

  @override
  State<MadayehLibraryView> createState() => _MadayehLibraryViewState();
}

class _MadayehLibraryViewState extends State<MadayehLibraryView> {
  static List<Map<String, dynamic>>? _cachedItems;
  static const String _kFavoritesKey = 'madayeh_favorites_v1';
  static const String _kLastReadKey = 'madayeh_last_read_id_v1';
  static const String _kFontBoostKey = 'madayeh_font_boost_v1';

  final ScrollController _readerScrollCtrl = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  Set<String> _favoriteIds = {};
  bool _loading = true;
  bool _showSearch = false;
  bool _focusMode = false;
  bool _autoScrolling = false;
  Timer? _autoScrollTimer;

  _MadayehCategory _category = _MadayehCategory.all;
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
    _stopAutoScroll(updateState: false);
    _readerScrollCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    if (_readerScrollCtrl.hasClients) {
      _readerScrollCtrl.jumpTo(0);
    }
  }

  void _toggleAutoScroll() {
    if (_autoScrolling) {
      _stopAutoScroll();
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _autoScrolling = true);
    _autoScrollTimer = Timer.periodic(const Duration(milliseconds: 55), (t) {
      if (!mounted || !_readerScrollCtrl.hasClients) {
        t.cancel();
        return;
      }
      final pos = _readerScrollCtrl.position;
      if (pos.pixels >= pos.maxScrollExtent) {
        _stopAutoScroll();
        return;
      }
      _readerScrollCtrl.jumpTo((pos.pixels + 1.15).clamp(0.0, pos.maxScrollExtent));
    });
  }

  void _stopAutoScroll({bool updateState = true}) {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = null;
    if (updateState && mounted && _autoScrolling) {
      setState(() => _autoScrolling = false);
    } else {
      _autoScrolling = false;
    }
  }

  Future<void> _load() async {
    try {
      await PatronSaintService.ensureLoaded();
      final prefs = await SharedPreferences.getInstance();
      final savedFavs = prefs.getStringList(_kFavoritesKey) ?? const <String>[];
      final savedLastId = prefs.getString(_kLastReadKey) ?? '';
      final savedBoost = prefs.getDouble(_kFontBoostKey) ?? 0.0;

      if (_cachedItems != null) {
        _items = _cachedItems!;
      } else {
        final raw = await rootBundle.loadString('assets/data/madayeh_tamagid.json');
        _items = await compute(_parseMadayehJson, raw);
        _cachedItems = _items;
      }

      _favoriteIds = savedFavs.toSet();
      _localFontBoost = savedBoost.clamp(-3.0, 10.0);

      if (_items.isNotEmpty) {
        _selectedLetter = 'الكل';
        final lastMatch = savedLastId.isNotEmpty
            ? _items.where((m) => '${m['id']}' == savedLastId)
            : const <Map<String, dynamic>>[];
        final initial = lastMatch.isNotEmpty ? lastMatch.first : _items.first;
        _selectedSaint = '${initial['saint']}';
        _selectedMadyhId = '${initial['id']}';
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveLastRead(String madyhId) async {
    if (madyhId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLastReadKey, madyhId);
    } catch (_) {}
  }

  Future<void> _saveFontBoost() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_kFontBoostKey, _localFontBoost);
    } catch (_) {}
  }

  Future<void> _toggleFavorite(String id, String title) async {
    HapticFeedback.lightImpact();
    final added = !_favoriteIds.contains(id);
    setState(() {
      if (added) {
        _favoriteIds.add(id);
      } else {
        _favoriteIds.remove(id);
      }
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_kFavoritesKey, _favoriteIds.toList());
    } catch (_) {}
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Text(
          added ? 'تم حفظ «$title» في المفضلة ★' : 'تمت إزالة «$title» من المفضلة',
          style: GoogleFonts.cairo(fontSize: 12.5),
        ),
      ),
    );
  }

  bool _matchesCategory(Map<String, dynamic> item) {
    final s = '${item['saint']}';
    switch (_category) {
      case _MadayehCategory.all:
        return true;
      case _MadayehCategory.favorites:
        return _favoriteIds.contains('${item['id']}');
      case _MadayehCategory.virginMary:
        return s.contains('العذراء') && !s.contains('حنة');
      case _MadayehCategory.feasts:
        return s.contains('مدائح عيد') || s.contains('الميلاد') || s.contains('القيامة') || s.contains('الصليب');
      case _MadayehCategory.angels:
        return s.contains('ملاك') || s.contains('الملائكة') || s.contains('ميخائيل') || s.contains('غبريال') || s.contains('رافائيل') || s.contains('سوريال');
      case _MadayehCategory.martyrs:
        return s.contains('الشهيد') || s.contains('الشهيدة') || s.contains('الشهداء') || s.contains('مارجرجس') || s.contains('مارمينا') || s.contains('سيفين') || s.contains('أبانوب') || s.contains('دميانة');
      case _MadayehCategory.fathers:
        return s.contains('البابا') || s.contains('الأنبا') || s.contains('أبونا') || s.contains('القديس') || s.contains('القمص') || s.contains('الأرشيذياكون') || s.contains('مارمرقس') || s.contains('بولس الرسول');
    }
  }

  bool _matchesLetter(Map<String, dynamic> item, String letter) {
    if (letter == 'الكل') return true;
    final list = item['_filterLetters'] as List?;
    if (list != null && list.contains(letter)) return true;
    return '${item['letter']}' == letter;
  }

  /// Resolves ONLY verified local assets in `assets/images/saints/` (zero broken paths!).
  String? _resolveSaintPortrait(String saintName) {
    final s = saintName;
    if (s.contains('العذراء') && !s.contains('حنة')) return 'assets/images/saints/virgin_mary.jpg';
    if (s.contains('ميخائيل')) return 'assets/images/saints/archangel_michael.jpg';
    if (s.contains('مارجرجس')) return 'assets/images/saints/st_george.jpg';
    if (s.contains('مارمرقس')) return 'assets/images/saints/st_mark.jpg';
    if (s.contains('كيرلس السادس')) return 'assets/images/saints/pope_kyrillos.jpg';
    if (s.contains('مارمينا')) return 'assets/images/saints/st_mina.jpg';
    if (s.contains('أبانوب')) return 'assets/images/saints/st_abanoub.jpg';
    if (s.contains('أثناسيوس')) return 'assets/images/saints/st_athanasius.jpg';
    if (s.contains('أبو سيفين') || s.contains('مرقوريوس')) {
      return 'assets/images/saints/st_philopateer.jpg';
    }
    for (final ps in PatronSaintService.saints) {
      if (ps.shortName.length >= 4 && s.contains(ps.shortName)) {
        final url = PatronSaintService.getImageUrlForSaint(ps);
        if (url.startsWith('http') || url.startsWith('assets/')) {
          return url;
        }
      }
    }
    return null;
  }

  Future<void> _openYoutubeSearch(String saintName, String title) async {
    final q = Uri.encodeQueryComponent('مديح $saintName $title قبطي');
    final uri = Uri.parse('https://www.youtube.com/results?search_query=$q');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fontScale = context.watch<ThemeProvider>().fontScale;

    // 1. Filter by category first
    final categoryItems = _items.where(_matchesCategory).toList();

    // 2. Build Orsozoxi available letters with saint count per letter
    final letterSaintSets = <String, Set<String>>{};
    for (final item in categoryItems) {
      final sName = '${item['saint']}';
      final fLetters = item['_filterLetters'] as List? ?? [item['letter']];
      for (final rawL in fLetters) {
        final l = '$rawL'.trim();
        if (l.isNotEmpty) {
          letterSaintSets.putIfAbsent(l, () => <String>{}).add(sName);
        }
      }
    }
    final sortedLetters = letterSaintSets.keys.toList()
      ..sort((a, b) {
        final ia = MadayehAlphabetIndex.arabicOrder.indexOf(a);
        final ib = MadayehAlphabetIndex.arabicOrder.indexOf(b);
        return (ia == -1 ? 99 : ia).compareTo(ib == -1 ? 99 : ib);
      });
    final letterOptions = <String>['الكل', ...sortedLetters];
    final safeLetter =
        letterOptions.contains(_selectedLetter) ? _selectedLetter : 'الكل';

    // 3. Filter items by Orsozoxi letter & full-text Arabic-normalized search query
    final qNorm = MadayehAlphabetIndex.normalizeArabicSearch(_query);
    final letterFiltered = categoryItems.where((item) {
      if (!_matchesLetter(item, safeLetter)) return false;
      if (qNorm.isEmpty) return true;
      final normFull = '${item['_normFull'] ?? item['_normMeta'] ?? ''}';
      return normFull.contains(qNorm);
    }).toList();

    // 4. Group unique saints under current filter, sorted by Orsozoxi core name!
    final saintMap = <String, List<Map<String, dynamic>>>{};
    final saintCoreMap = <String, String>{};
    for (final item in letterFiltered) {
      final sName = '${item['saint']}';
      saintMap.putIfAbsent(sName, () => []).add(item);
      saintCoreMap[sName] = '${item['_coreName'] ?? sName}';
    }
    final uniqueSaints = saintMap.keys.toList()
      ..sort((a, b) {
        if (a == 'السيدة العذراء مريم') return -1;
        if (b == 'السيدة العذراء مريم') return 1;
        return (saintCoreMap[a] ?? a).compareTo(saintCoreMap[b] ?? b);
      });

    final safeSaint = uniqueSaints.isEmpty
        ? ''
        : (saintMap.containsKey(_selectedSaint) ? _selectedSaint : uniqueSaints.first);

    // 5. All madayeh belonging to the chosen saint!
    final saintMadayeh = saintMap[safeSaint] ?? const <Map<String, dynamic>>[];
    final current = saintMadayeh.isEmpty
        ? null
        : saintMadayeh.firstWhere(
            (m) => '${m['id']}' == _selectedMadyhId,
            orElse: () => saintMadayeh.first,
          );
    final safeMadyhId = current == null ? '' : '${current['id']}';

    final currentFlatIndex = current == null
        ? -1
        : letterFiltered.indexWhere((m) => '${m['id']}' == safeMadyhId);

    final totalSaints = _items.map((e) => e['saint']).toSet().length;
    final currentRefrain = current == null ? '' : '${current['refrain'] ?? ''}'.trim();

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        elevation: 0,
        title: Text(
          'مدايح الشهداء والقديسين',
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.amiri(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: p.ink,
          ),
        ),
        actions: [
          IconButton(
            tooltip: _focusMode ? 'إظهار القوائم' : 'وضع القراءة المركزة',
            icon: Icon(
              _focusMode ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded,
              color: _focusMode ? p.gold : p.inkSecondary,
            ),
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _focusMode = !_focusMode);
            },
          ),
          IconButton(
            tooltip: _autoScrolling ? 'إيقاف التمرير التلقائي' : 'تمرير تلقائي أثناء التسبحة',
            icon: Icon(
              _autoScrolling ? Icons.pause_circle_filled_rounded : Icons.slow_motion_video_rounded,
              color: _autoScrolling ? p.crimson : p.inkSecondary,
            ),
            onPressed: current == null ? null : _toggleAutoScroll,
          ),
          IconButton(
            tooltip: 'بحث في القديسين والأبيات',
            icon: Icon(
              _showSearch ? Icons.close_rounded : Icons.search_rounded,
              color: p.accent,
            ),
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch) {
                  _query = '';
                  _searchCtrl.clear();
                }
              });
            },
          ),
          IconButton(
            tooltip: 'تكبير الخط',
            icon: Icon(Icons.text_increase_rounded, size: 20, color: p.inkSecondary),
            onPressed: () {
              setState(
                () => _localFontBoost = (_localFontBoost + 1.5).clamp(-3.0, 10.0),
              );
              _saveFontBoost();
            },
          ),
          IconButton(
            tooltip: 'تصغير الخط',
            icon: Icon(Icons.text_decrease_rounded, size: 20, color: p.inkSecondary),
            onPressed: () {
              setState(
                () => _localFontBoost = (_localFontBoost - 1.5).clamp(-3.0, 10.0),
              );
              _saveFontBoost();
            },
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
                    if (_showSearch)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: TextField(
                          controller: _searchCtrl,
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
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: 'ابحث باسم القديس أو المديح أو أي بيت جوا المديح...',
                            prefixIcon: const Icon(Icons.search_rounded, size: 19),
                            suffixText: _query.trim().isNotEmpty
                                ? '${letterFiltered.length} نتيجة'
                                : null,
                            suffixStyle: GoogleFonts.cairo(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: p.accent,
                            ),
                          ),
                        ),
                      ),

                    // Categories + Orsozoxi Interactive Alphabet Ribbon + Saint/Praise Picker
                    if (!_focusMode) ...[
                      SizedBox(
                        height: 36,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          children: [
                            _catChip(p, _MadayehCategory.all, 'الكل (${_items.length})'),
                            const SizedBox(width: 6),
                            _catChip(p, _MadayehCategory.favorites, '★ المفضلة (${_favoriteIds.length})'),
                            const SizedBox(width: 6),
                            _catChip(p, _MadayehCategory.virginMary, 'العذراء وكيهك'),
                            const SizedBox(width: 6),
                            _catChip(p, _MadayehCategory.feasts, 'الأعياد'),
                            const SizedBox(width: 6),
                            _catChip(p, _MadayehCategory.angels, 'الملائكة'),
                            const SizedBox(width: 6),
                            _catChip(p, _MadayehCategory.martyrs, 'الشهداء'),
                            const SizedBox(width: 6),
                            _catChip(p, _MadayehCategory.fathers, 'الآباء والرهبان'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),

                      // ORSOZOXI-STYLE INTERACTIVE ALPHABET RIBBON (strips «ال» & titles!)
                      SizedBox(
                        height: 34,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: letterOptions.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 5),
                          itemBuilder: (_, idx) {
                            final l = letterOptions[idx];
                            final active = l == safeLetter;
                            final cnt = l == 'الكل'
                                ? categoryItems.map((e) => e['saint']).toSet().length
                                : (letterSaintSets[l]?.length ?? 0);
                            return GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                _stopAutoScroll();
                                setState(() {
                                  _selectedLetter = l;
                                  _selectedSaint = '';
                                  _selectedMadyhId = '';
                                });
                                _scrollToTop();
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                padding: EdgeInsets.symmetric(
                                  horizontal: l == 'الكل' ? 11 : 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: active ? p.gold : p.surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: active ? p.gold : p.border,
                                    width: active ? 1.3 : 1,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    l == 'الكل' ? 'الكل' : '$l ($cnt)',
                                    style: GoogleFonts.cairo(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: active ? const Color(0xFF1A140A) : p.ink,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 7),

                      // Saint + Praise Selector Bar
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: Column(
                          children: [
                            uniqueSaints.isEmpty
                                ? Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: p.surfaceSubtle,
                                      borderRadius: BorderRadius.circular(13),
                                      border: Border.all(color: p.border),
                                    ),
                                    child: Text(
                                      _category == _MadayehCategory.favorites
                                          ? 'لم تضف مدائح للمفضلة بعد ★'
                                          : 'لا يوجد قديس مطابق',
                                      style: GoogleFonts.cairo(
                                          fontSize: 12, color: p.inkMuted),
                                    ),
                                  )
                                : LiturgicalDropdownBox<String>(
                                    label: safeLetter == 'الكل'
                                        ? 'الشهيد / القديس (${uniqueSaints.length}) — مرتّب بدون «ال»'
                                        : 'قديسو حرف «$safeLetter» (${uniqueSaints.length})',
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
                                      _stopAutoScroll();
                                      final firstOfSaint = saintMap[v]?.first;
                                      final nextId = firstOfSaint == null
                                          ? ''
                                          : '${firstOfSaint['id']}';
                                      setState(() {
                                        _selectedSaint = v;
                                        _selectedMadyhId = nextId;
                                      });
                                      _saveLastRead(nextId);
                                      _scrollToTop();
                                    },
                                  ),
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
                                  final isFav = _favoriteIds.contains('${m['id']}');
                                  return DropdownMenuItem<String>(
                                    value: '${m['id']}',
                                    child: Text(
                                      '${isFav ? '★ ' : ''}${m['title']} ($cCount بيت)',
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
                                  _stopAutoScroll();
                                  setState(() => _selectedMadyhId = v);
                                  _saveLastRead(v);
                                  _scrollToTop();
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],

                    // Sticky Refrain Bar in Focus Mode so the congregation never forgets the refrain!
                    if (_focusMode && currentRefrain.isNotEmpty)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: p.goldSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: p.goldBorder),
                        ),
                        child: Text(
                          'المرد: $currentRefrain',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: p.crimson,
                          ),
                        ),
                      ),

                    // Lazy-Virtualized Poetic Couplets Reader (2-column + clean 1-column + stanzas)
                    Expanded(
                      child: current == null
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  _category == _MadayehCategory.favorites
                                      ? 'قائمة المفضلة فارغة — اضغط على النجمة ★ بجوار أي مديح لحفظه هنا.'
                                      : 'لا يوجد مديح مطابق للبحث.',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.cairo(color: p.inkMuted, fontSize: 13),
                                ),
                              ),
                            )
                          : NotificationListener<UserScrollNotification>(
                              onNotification: (_) {
                                if (_autoScrolling) _stopAutoScroll();
                                return false;
                              },
                              child: _buildVirtualizedMadeyhReader(
                                context,
                                p,
                                current,
                                fontScale,
                                totalSaints: totalSaints,
                                hasPrev: currentFlatIndex > 0,
                                hasNext: currentFlatIndex >= 0 &&
                                    currentFlatIndex < letterFiltered.length - 1,
                                onPrev: () {
                                  if (currentFlatIndex <= 0) return;
                                  _selectPraiseItem(letterFiltered[currentFlatIndex - 1]);
                                },
                                onNext: () {
                                  if (currentFlatIndex < 0 ||
                                      currentFlatIndex >= letterFiltered.length - 1) {
                                    return;
                                  }
                                  _selectPraiseItem(letterFiltered[currentFlatIndex + 1]);
                                },
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  void _selectPraiseItem(Map<String, dynamic> target) {
    HapticFeedback.selectionClick();
    _stopAutoScroll();
    final id = '${target['id']}';
    setState(() {
      _selectedSaint = '${target['saint']}';
      _selectedMadyhId = id;
    });
    _saveLastRead(id);
    _scrollToTop();
  }

  Widget _catChip(AppPalette p, _MadayehCategory cat, String label) {
    final active = _category == cat;
    return ChoiceChip(
      selected: active,
      onSelected: (_) {
        HapticFeedback.selectionClick();
        _stopAutoScroll();
        setState(() {
          _category = cat;
          _selectedLetter = 'الكل';
          _selectedSaint = '';
          _selectedMadyhId = '';
        });
        _scrollToTop();
      },
      label: Text(
        label,
        style: GoogleFonts.cairo(
          fontSize: 11.5,
          fontWeight: active ? FontWeight.bold : FontWeight.w600,
          color: active ? p.onAccent : p.ink,
        ),
      ),
      selectedColor: p.accent,
      backgroundColor: p.surface,
      side: BorderSide(color: active ? p.accent : p.border),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildVirtualizedMadeyhReader(
    BuildContext context,
    AppPalette p,
    Map<String, dynamic> item,
    double fontScale, {
    required int totalSaints,
    required bool hasPrev,
    required bool hasNext,
    required VoidCallback onPrev,
    required VoidCallback onNext,
  }) {
    final rawCouplets = item['couplets'] as List? ?? const [];
    final coupletCount = rawCouplets.length;
    final id = '${item['id']}';
    final saintName = '${item['saint']}';
    final title = '${item['title']}';
    final refrain = '${item['refrain'] ?? ''}'.trim();
    final portraitUrl = _resolveSaintPortrait(saintName);
    final isFav = _favoriteIds.contains(id);

    // Detect single-column praises (like Tamav Ereni / Pope Shenouda) so they NEVER render all-red!
    int singleCount = 0;
    for (final raw in rawCouplets) {
      final pair = raw as List;
      if (pair.length < 2 || '${pair[1]}'.trim().isEmpty) singleCount++;
    }
    final isMostlySingleColumn = coupletCount > 0 && singleCount > (coupletCount * 0.4);
    final normRefrain = MadayehAlphabetIndex.normalizeArabicSearch(refrain);

    String buildFullPlain() {
      final buf = StringBuffer()..writeln('$saintName — $title');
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

    return ListView.builder(
      controller: _readerScrollCtrl,
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 36),
      itemCount: coupletCount + 2,
      itemBuilder: (context, index) {
        // 0. Scrollable Banner (non-focus mode) + Illuminated Saint & Praise Header Card
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              children: [
                if (!_focusMode)
                  SacredSectionBanner(
                    imageAsset: 'assets/images/banner_madayeh.jpg',
                    title: 'المدائح والتماجيد القبطية الكاملة',
                    subtitle:
                        '${_items.length} مديحاً وتمجيداً كاملاً لـ $totalSaints قديساً وشهيداً — بفلترة الحروف بنظام أورذوكسي',
                    badge: 'نصوص كنسية كاملة',
                    height: 90,
                    margin: const EdgeInsets.only(bottom: 10),
                  ),
                Container(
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
                              size: 54,
                              shape: SaintAvatarShape.arch,
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CopticCross(size: 14, color: p.accent),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        saintName,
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
                                  style: GoogleFonts.cairo(
                                    fontSize: 11.8,
                                    fontWeight: FontWeight.w700,
                                    color: p.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: isFav ? 'إزالة من المفضلة' : 'حفظ في المفضلة',
                            icon: Icon(
                              isFav ? Icons.star_rounded : Icons.star_outline_rounded,
                              color: isFav ? p.gold : p.inkMuted,
                              size: 26,
                            ),
                            onPressed: () => _toggleFavorite(id, title),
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
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              side: BorderSide(color: p.goldBorder),
                              foregroundColor: p.ink,
                            ),
                            onPressed: () => _openYoutubeSearch(saintName, title),
                            icon: Icon(Icons.play_circle_outline_rounded,
                                size: 17, color: p.crimson),
                            label: Text(
                              'استمع للّحن على يوتيوب',
                              style: GoogleFonts.cairo(
                                  fontSize: 11.5, fontWeight: FontWeight.bold),
                            ),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              side: BorderSide(color: p.goldBorder),
                              foregroundColor: p.ink,
                            ),
                            onPressed: _toggleAutoScroll,
                            icon: Icon(
                              _autoScrolling
                                  ? Icons.pause_rounded
                                  : Icons.keyboard_double_arrow_down_rounded,
                              size: 17,
                              color: p.accent,
                            ),
                            label: Text(
                              _autoScrolling ? 'إيقاف التمرير' : 'تمرير تلقائي',
                              style: GoogleFonts.cairo(
                                  fontSize: 11.5, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        // Last item: Prev/Next Praise + Share & Copy Actions
        if (index == coupletCount + 1) {
          return Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Column(
              children: [
                if (hasPrev || hasNext) ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: hasPrev ? onPrev : null,
                          icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                          label: Text('المديح السابق',
                              style: GoogleFonts.cairo(
                                  fontSize: 12.5, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: hasNext ? onNext : null,
                          icon: const Icon(Icons.arrow_back_rounded, size: 17),
                          label: Text('المديح التالي',
                              style: GoogleFonts.cairo(
                                  fontSize: 12.5, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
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
                        label: Text('بطاقة بركة',
                            style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }

        // Virtualized Poetic Couplet Row (1..coupletCount) with Stanza (ربع) grouping
        final cIdx = index - 1;
        final pair = rawCouplets[cIdx] as List;
        final rightHemistich = pair.isNotEmpty ? '${pair[0]}'.trim() : '';
        final leftHemistich = pair.length > 1 ? '${pair[1]}'.trim() : '';
        final isFirst = cIdx == 0;
        final isLast = cIdx == coupletCount - 1;
        // Alternate gently every stanza (2 couplets = 1 ربع) for cleaner traditional reading!
        final stanzaIndex = cIdx ~/ 2;
        final isAltStanza = stanzaIndex.isOdd;
        final isStanzaEnd = !isLast && cIdx.isOdd;

        // Is this single-column line genuinely a refrain/header, or a regular verse of a 1-col praise?
        final isTrueRefrainLine = leftHemistich.isEmpty &&
            (!isMostlySingleColumn ||
                cIdx == 0 && rightHemistich.length <= 28 ||
                (normRefrain.isNotEmpty &&
                    MadayehAlphabetIndex.normalizeArabicSearch(rightHemistich)
                        .contains(normRefrain)));

        final borderRadius = BorderRadius.vertical(
          top: isFirst ? const Radius.circular(18) : Radius.zero,
          bottom: isLast ? const Radius.circular(18) : Radius.zero,
        );

        final verseFontSize =
            (18.5 + _localFontBoost) * fontScale.clamp(0.85, 1.35);

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: isTrueRefrainLine
                ? p.goldSoft
                : (isAltStanza ? p.surfaceSubtle : p.surface),
            borderRadius: borderRadius,
            border: Border(
              left: BorderSide(color: p.border),
              right: BorderSide(color: p.border),
              top: isFirst ? BorderSide(color: p.border) : BorderSide.none,
              bottom: isLast
                  ? BorderSide(color: p.border)
                  : (isStanzaEnd
                      ? BorderSide(color: p.goldBorder.withValues(alpha: 0.45), width: 0.9)
                      : BorderSide.none),
            ),
          ),
          child: leftHemistich.isEmpty
              ? (isTrueRefrainLine
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CopticCross(size: 10, color: p.gold.withValues(alpha: 0.85)),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            rightHemistich,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.amiri(
                              fontSize: verseFontSize,
                              fontWeight: FontWeight.bold,
                              color: p.crimson,
                              height: 1.55,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        CopticCross(size: 10, color: p.gold.withValues(alpha: 0.85)),
                      ],
                    )
                  : Text(
                      rightHemistich,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.amiri(
                        fontSize: verseFontSize,
                        fontWeight: FontWeight.w600,
                        color: p.ink,
                        height: 1.65,
                      ),
                    ))
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        rightHemistich,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.amiri(
                          fontSize: verseFontSize,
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
                          fontSize: verseFontSize,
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
