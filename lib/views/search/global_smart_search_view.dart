import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/online_coptic_library_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sacred_animations.dart';
import '../../core/widgets/sacred_section_banner.dart';
import '../../models/bible_model.dart';
import '../../models/hymn_model.dart';
import '../../models/liturgy_model.dart';
import '../../providers/bible_provider.dart';
import '../../providers/liturgy_provider.dart';
import '../bible/bible_explorer_view.dart';
import '../bible/bible_reader_view.dart';
import '../books/books_library_view.dart';
import '../books/online_book_reader_view.dart';
import '../hymns/hymn_detail_view.dart';
import '../liturgical/agpeya_view.dart';
import '../liturgical/church_sacraments_rites_view.dart';
import '../liturgical/raising_of_incense_view.dart';
import '../liturgical/tasbeha_pascha_view.dart';
import '../liturgies/liturgies_hub_view.dart';
import '../liturgies/liturgy_reader_view.dart';
import '../synaxarium/synaxarium_daily_view.dart';

class _SearchHit {
  final String category;
  final String categoryAr;
  final String thumbAsset;
  final String title;
  final String subtitle;
  final String snippet;
  final String fullText;
  final String copticText;
  final int relevance;
  final BibleBook? bibleBook;
  final int? bibleChapter;
  final Hymn? hymn;
  final Liturgy? liturgy;
  final OnlineBookEntry? onlineBook;
  final WidgetBuilder? deepLinkBuilder;
  final String? deepLinkLabel;

  const _SearchHit({
    required this.category,
    required this.categoryAr,
    required this.thumbAsset,
    required this.title,
    this.subtitle = '',
    required this.snippet,
    this.fullText = '',
    this.copticText = '',
    this.relevance = 1,
    this.bibleBook,
    this.bibleChapter,
    this.hymn,
    this.liturgy,
    this.onlineBook,
    this.deepLinkBuilder,
    this.deepLinkLabel,
  });
}

/// «البحث الشامل الملكي في كل أرثوذكسيا» — 11-Engine Instant Coptic Orthodox Search:
/// 1. الكتاب المقدس (73 سفراً + كل الآيات)
/// 2. القداسات والخولاجي ورفع البخور
/// 3. الإبصلمودية (السنوية ٧ أيام + الكيهكية ٧ و ٤ + الذكصولوجيات + البصخة)
/// 4. الأجبية والصلوات التكميلية
/// 5. الطقوس والأسرار الكنسية (١٣ طقساً كاملاً)
/// 6. المكتبة الكنسية الشاملة (٧٥٦+ كتاباً لـ ٢٤ مؤلفاً و ٦ مراكز)
/// 7. الألحان القبطية
/// 8. المدائح والتماجيد (٣٨٥ مديحة وتمجيداً)
/// 9. السنكسار اليومي (٣٦٦ يوماً)
/// 10. أقوال الآباء وبستان الرهبان
/// 11. تاريخ الكنيسة وموسوعة الطقوس
class GlobalSmartSearchView extends StatefulWidget {
  final String? initialQuery;

  const GlobalSmartSearchView({super.key, this.initialQuery});

  @override
  State<GlobalSmartSearchView> createState() => _GlobalSmartSearchViewState();
}

class _GlobalSmartSearchViewState extends State<GlobalSmartSearchView> {
  static const String _kRecentKey = 'orthodoxia_recent_searches_v2';

  static List<Hymn>? _cachedHymns;
  static List<Map<String, dynamic>>? _cachedSayings;
  static List<Map<String, dynamic>>? _cachedMadayeh;
  static List<OnlineBookEntry>? _cachedOnlineBooks;
  static List<Map<String, dynamic>>? _cachedLocalBooks;
  static Map<String, dynamic>? _cachedSynaxarium;
  static Map<String, dynamic>? _cachedTasbehaBundle;
  static List<Map<String, dynamic>>? _cachedAgpeya;
  static List<Map<String, dynamic>>? _cachedOtherPrayers;
  static List<Map<String, dynamic>>? _cachedSacraments;
  static List<Map<String, dynamic>>? _cachedRaisingIncense;
  static List<Map<String, dynamic>>? _cachedRitesEncyc;
  static Map<String, dynamic>? _cachedChurchHistory;

  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String _categoryFilter = 'all';
  bool _loadingIndex = true;
  List<_SearchHit> _hits = [];
  List<String> _recentSearches = [];

  static final RegExp _diacritics = RegExp(r'[\u064B-\u065F\u0670\u0640]');

  static String _norm(String s) => s
      .replaceAll(_diacritics, '')
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .toLowerCase()
      .trim();

  static const List<({String id, String label})> _categories = [
    (id: 'all', label: 'الكل'),
    (id: 'bible', label: 'الكتاب المقدس'),
    (id: 'liturgy', label: 'القداسات'),
    (id: 'psalmody', label: 'الإبصلمودية'),
    (id: 'agpeya', label: 'الأجبية والصلوات'),
    (id: 'sacraments', label: 'الطقوس والأسرار'),
    (id: 'books', label: 'المكتبة (٧٥٦)'),
    (id: 'hymns', label: 'الألحان'),
    (id: 'madayeh', label: 'المدائح'),
    (id: 'synaxarium', label: 'السنكسار'),
    (id: 'sayings', label: 'أقوال الآباء'),
    (id: 'heritage', label: 'التاريخ والطقس'),
  ];

  static const List<String> _trendingTopics = [
    'صوم الميلاد',
    'كيهك',
    'القيامة',
    'العذراء',
    'البابا شنودة',
    'مارجرجس',
    'القداس الباسيلي',
    'المزمور ٥٠',
    'اللقان',
    'المحبة',
    'التوبة',
    'السلام',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery != null && widget.initialQuery!.trim().isNotEmpty) {
      _ctrl.text = widget.initialQuery!.trim();
    }
    _loadRecent();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _warmIndex();
    });
  }

  Future<void> _loadRecent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_kRecentKey) ?? const <String>[];
      if (mounted) setState(() => _recentSearches = list);
    } catch (_) {}
  }

  Future<void> _saveRecentQuery(String query) async {
    final clean = query.trim();
    if (clean.length < 2) return;
    final next = [
      clean,
      ..._recentSearches.where((e) => e != clean),
    ].take(8).toList();
    if (mounted) setState(() => _recentSearches = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_kRecentKey, next);
    } catch (_) {}
  }

  Future<void> _clearRecent() async {
    HapticFeedback.lightImpact();
    setState(() => _recentSearches = []);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kRecentKey);
    } catch (_) {}
  }

  Future<void> _warmIndex() async {
    try {
      final bible = context.read<BibleProvider>();
      final liturgyProv = context.read<LiturgyProvider>();

      final tasks = <Future<void>>[
        if (bible.allBooks.isEmpty) bible.loadBible(),
        if (liturgyProv.liturgies.isEmpty) liturgyProv.loadLiturgies(),
      ];

      if (_cachedOnlineBooks == null) {
        tasks.add(OnlineCopticLibraryService().loadOnlineBooksCatalog().then((list) {
          _cachedOnlineBooks = list;
        }).catchError((_) {
          _cachedOnlineBooks = [];
        }));
      }
      if (_cachedHymns == null) {
        tasks.add(rootBundle.loadString('assets/data/hymns.json').then((raw) {
          final list = jsonDecode(raw) as List;
          _cachedHymns = list
              .whereType<Map>()
              .map((e) => Hymn.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }).catchError((_) {
          _cachedHymns = [];
        }));
      }
      if (_cachedSayings == null) {
        tasks.add(rootBundle.loadString('assets/data/patristic_sayings.json').then((raw) {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            _cachedSayings = decoded
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          } else if (decoded is Map && decoded['sayings'] is List) {
            _cachedSayings = (decoded['sayings'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          } else {
            _cachedSayings = [];
          }
        }).catchError((_) {
          _cachedSayings = [];
        }));
      }
      if (_cachedMadayeh == null) {
        tasks.add(rootBundle.loadString('assets/data/madayeh_tamagid.json').then((raw) {
          final list = jsonDecode(raw) as List;
          _cachedMadayeh = list
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }).catchError((_) {
          _cachedMadayeh = [];
        }));
      }
      if (_cachedLocalBooks == null) {
        tasks.add(rootBundle.loadString('assets/data/books.json').then((raw) {
          final list = jsonDecode(raw) as List;
          _cachedLocalBooks = list
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }).catchError((_) {
          _cachedLocalBooks = [];
        }));
      }
      if (_cachedSynaxarium == null) {
        tasks.add(rootBundle.loadString('assets/data/synaxarium_ar.json').then((raw) {
          final decoded = jsonDecode(raw);
          _cachedSynaxarium =
              decoded is Map ? Map<String, dynamic>.from(decoded) : {};
        }).catchError((_) {
          _cachedSynaxarium = {};
        }));
      }
      if (_cachedTasbehaBundle == null) {
        tasks.add(rootBundle
            .loadString('assets/data/tasbeha_pascha_complete.json')
            .then((raw) {
          final decoded = jsonDecode(raw);
          _cachedTasbehaBundle =
              decoded is Map ? Map<String, dynamic>.from(decoded) : {};
        }).catchError((_) {
          _cachedTasbehaBundle = {};
        }));
      }
      if (_cachedAgpeya == null) {
        tasks.add(rootBundle.loadString('assets/data/agpeya.json').then((raw) {
          final list = jsonDecode(raw) as List;
          _cachedAgpeya = list
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }).catchError((_) {
          _cachedAgpeya = [];
        }));
      }
      if (_cachedOtherPrayers == null) {
        tasks.add(rootBundle.loadString('assets/data/other_prayers.json').then((raw) {
          final list = jsonDecode(raw) as List;
          _cachedOtherPrayers = list
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }).catchError((_) {
          _cachedOtherPrayers = [];
        }));
      }
      if (_cachedSacraments == null) {
        tasks.add(rootBundle
            .loadString('assets/data/sacraments_rites_complete.json')
            .then((raw) {
          final list = jsonDecode(raw) as List;
          _cachedSacraments = list
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }).catchError((_) {
          _cachedSacraments = [];
        }));
      }
      if (_cachedRaisingIncense == null) {
        tasks.add(rootBundle
            .loadString('assets/data/raising_of_incense.json')
            .then((raw) {
          final decoded = jsonDecode(raw);
          if (decoded is Map && decoded['sections'] is List) {
            _cachedRaisingIncense = (decoded['sections'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          } else {
            _cachedRaisingIncense = [];
          }
        }).catchError((_) {
          _cachedRaisingIncense = [];
        }));
      }
      if (_cachedRitesEncyc == null) {
        tasks.add(rootBundle
            .loadString('assets/data/liturgical_rites_encyclopedia.json')
            .then((raw) {
          final list = jsonDecode(raw) as List;
          _cachedRitesEncyc = list
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }).catchError((_) {
          _cachedRitesEncyc = [];
        }));
      }
      if (_cachedChurchHistory == null) {
        tasks.add(rootBundle
            .loadString('assets/data/church_history_encyclopedia.json')
            .then((raw) {
          final decoded = jsonDecode(raw);
          _cachedChurchHistory =
              decoded is Map ? Map<String, dynamic>.from(decoded) : {};
        }).catchError((_) {
          _cachedChurchHistory = {};
        }));
      }

      if (tasks.isNotEmpty) {
        await Future.wait(tasks);
      }
    } catch (_) {}
    if (mounted) {
      setState(() => _loadingIndex = false);
      if (_ctrl.text.trim().length >= 2) {
        _runSearch(_ctrl.text);
      }
    }
  }

  String _extractExcerpt(String text, String normQ) {
    final clean = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.length <= 165) return clean;
    final normText = _norm(clean);
    final idx = normText.indexOf(normQ);
    if (idx < 0) return '${clean.substring(0, 165)}...';
    final start = (idx - 45).clamp(0, clean.length);
    final end = (idx + normQ.length + 115).clamp(0, clean.length);
    final prefix = start > 0 ? '...' : '';
    final suffix = end < clean.length ? '...' : '';
    return '$prefix${clean.substring(start, end).trim()}$suffix';
  }

  void _runSearch(String rawQuery) {
    final q = _norm(rawQuery);
    if (q.length < 2) {
      setState(() => _hits = []);
      return;
    }

    final results = <_SearchHit>[];
    final bible = context.read<BibleProvider>();
    final liturgyProv = context.read<LiturgyProvider>();

    // 1. Holy Bible (Books + Verses)
    int bibleHits = 0;
    for (final book in bible.allBooks) {
      if (bibleHits >= 16) break;
      if (_norm(book.name).contains(q)) {
        results.add(_SearchHit(
          category: 'bible',
          categoryAr: 'الكتاب المقدس',
          thumbAsset: 'assets/images/bible_cover.jpg',
          title: 'سفر ${book.name}',
          subtitle: '${book.chaptersCount} إصحاحاً',
          snippet: 'افتح سفر ${book.name} مباشرة لقراءة الإصحاحات والتفاسير',
          relevance: 3,
          bibleBook: book,
          bibleChapter: 1,
        ));
        bibleHits++;
      }
      for (int cIdx = 0; cIdx < book.chapters.length && bibleHits < 16; cIdx++) {
        final verses = book.chapters[cIdx];
        for (int vIdx = 0; vIdx < verses.length && bibleHits < 16; vIdx++) {
          final vText = verses[vIdx];
          if (_norm(vText).contains(q)) {
            results.add(_SearchHit(
              category: 'bible',
              categoryAr: 'الكتاب المقدس',
              thumbAsset: 'assets/images/bible_cover.jpg',
              title: '${book.name} ${cIdx + 1}:${vIdx + 1}',
              subtitle: 'الكتاب المقدس',
              snippet: _extractExcerpt(vText, q),
              fullText: vText,
              relevance: 2,
              bibleBook: book,
              bibleChapter: cIdx + 1,
            ));
            bibleHits++;
            break;
          }
        }
      }
    }

    // 2. Liturgies (Basil, Gregory, Cyril) & Raising of Incense
    int litHits = 0;
    for (final lit in liturgyProv.liturgies) {
      if (litHits >= 12) break;
      final litThumb = lit.id.contains('gregory')
          ? 'assets/images/thumb_gregory.jpg'
          : (lit.id.contains('cyril')
              ? 'assets/images/thumb_cyril.jpg'
              : 'assets/images/thumb_basil.jpg');
      if (_norm(lit.title).contains(q)) {
        results.add(_SearchHit(
          category: 'liturgy',
          categoryAr: 'القداسات والخولاجي',
          thumbAsset: litThumb,
          title: lit.title,
          subtitle: '${lit.sections.length} قسماً كاملاً (طبعة دير المحرق)',
          snippet: lit.description.isNotEmpty
              ? lit.description
              : 'افتح ${lit.title} كاملاً بالقبطي والمعرّب والعربي',
          relevance: 3,
          liturgy: lit,
        ));
        litHits++;
      }
      for (final sec in lit.sections) {
        if (litHits >= 12) break;
        final titleMatch = _norm(sec.title).contains(q);
        for (final v in sec.verses) {
          if (titleMatch ||
              _norm(v.arabic).contains(q) ||
              _norm(v.arabized).contains(q)) {
            results.add(_SearchHit(
              category: 'liturgy',
              categoryAr: 'القداسات والخولاجي',
              thumbAsset: litThumb,
              title: '${lit.title} • ${sec.title}',
              subtitle: 'الخولاجي المقدس',
              snippet: _extractExcerpt(v.arabic.isNotEmpty ? v.arabic : sec.title, q),
              fullText: sec.verses.map((e) => e.arabic).where((s) => s.isNotEmpty).join('\n'),
              copticText: sec.verses.map((e) => e.coptic).where((s) => s.isNotEmpty).join('\n'),
              relevance: titleMatch ? 3 : 2,
              liturgy: lit,
            ));
            litHits++;
            break;
          }
        }
      }
    }
    for (final sec in _cachedRaisingIncense ?? const <Map<String, dynamic>>[]) {
      if (litHits >= 15) break;
      final t = '${sec['title'] ?? ''}';
      final verses = (sec['verses'] as List? ?? []);
      final joined = verses
          .whereType<Map>()
          .map((v) => '${v['arabic'] ?? ''}')
          .where((s) => s.isNotEmpty)
          .join('\n');
      if (_norm(t).contains(q) || _norm(joined).contains(q)) {
        results.add(_SearchHit(
          category: 'liturgy',
          categoryAr: 'رفع بخور عشية وباكر',
          thumbAsset: 'assets/images/banner_raising_incense.jpg',
          title: t,
          subtitle: 'رفع بخور عشية وباكر',
          snippet: _extractExcerpt(joined.isNotEmpty ? joined : t, q),
          fullText: joined,
          relevance: _norm(t).contains(q) ? 3 : 2,
          deepLinkBuilder: (_) => const RaisingOfIncenseView(),
          deepLinkLabel: 'فتح في رفع البخور',
        ));
        litHits++;
      }
    }

    // 3. Psalmody (Annual Giza 2013 + Kiahk 7&4 + Doxologies + Pascha)
    int psalHits = 0;
    final bundle = _cachedTasbehaBundle ?? const {};
    void scanPsalmodyList(List? list, String subLabel, String thumb, int tabIndex) {
      if (list == null) return;
      for (final raw in list) {
        if (psalHits >= 16) return;
        if (raw is! Map) continue;
        final title = '${raw['title'] ?? raw['season'] ?? raw['hour'] ?? raw['day_name'] ?? ''}';
        final ar = '${raw['arabic'] ?? raw['text'] ?? ''}';
        final cop = '${raw['coptic'] ?? ''}';
        final ab = '${raw['arabized'] ?? ''}';
        if (_norm(title).contains(q) || _norm(ar).contains(q) || _norm(ab).contains(q)) {
          results.add(_SearchHit(
            category: 'psalmody',
            categoryAr: 'الإبصلمودية والبصخة',
            thumbAsset: thumb,
            title: title,
            subtitle: subLabel,
            snippet: _extractExcerpt(ar.isNotEmpty ? ar : title, q),
            fullText: ar,
            copticText: cop,
            relevance: _norm(title).contains(q) ? 3 : 2,
            deepLinkBuilder: (_) => TasbehaPaschaView(initialTab: tabIndex),
            deepLinkLabel: tabIndex == 1 ? 'فتح في البصخة المقدسة' : 'فتح في التسبحة والإبصلمودية',
          ));
          psalHits++;
        }
      }
    }

    scanPsalmodyList(bundle['tasbeha'] as List?, 'الإبصلمودية السنوية (مطرانية الجيزة)', 'assets/images/banner_tasbeha.jpg', 0);
    scanPsalmodyList(bundle['kiahk_tasbeha'] as List?, 'الإبصلمودية الكيهكية (٧ و ٤)', 'assets/images/banner_kiahk_tent.jpg', 0);
    scanPsalmodyList(bundle['weekday_tasbeha'] as List?, 'ثيؤطوكيات أيام الأسبوع', 'assets/images/banner_tasbeha.jpg', 0);
    scanPsalmodyList(bundle['seasonal_doxologies'] as List?, 'الذكصولوجيات السنوية والموسمية', 'assets/images/banner_madayeh.jpg', 0);
    for (final day in (bundle['pascha_days'] as List? ?? const [])) {
      if (psalHits >= 16) break;
      if (day is! Map) continue;
      final dayName = '${day['day_name'] ?? ''}';
      scanPsalmodyList(day['sections'] as List?, 'البصخة المقدسة • $dayName', 'assets/images/banner_pascha.jpg', 1);
    }

    // 4. Agpeya (8 Hours) & Other Prayers (29)
    int agpHits = 0;
    for (final hr in _cachedAgpeya ?? const <Map<String, dynamic>>[]) {
      if (agpHits >= 12) break;
      final hrTitle = '${hr['title'] ?? hr['name'] ?? ''}';
      final prayers = (hr['prayers'] ?? hr['sections'] ?? hr['items']) as List? ?? [];
      for (final pr in prayers) {
        if (agpHits >= 12) break;
        if (pr is! Map) continue;
        final pTitle = '${pr['title'] ?? ''}';
        final pText = '${pr['text'] ?? pr['arabic'] ?? pr['content'] ?? ''}';
        if (_norm(hrTitle).contains(q) || _norm(pTitle).contains(q) || _norm(pText).contains(q)) {
          results.add(_SearchHit(
            category: 'agpeya',
            categoryAr: 'الأجبية والصلوات',
            thumbAsset: 'assets/images/banner_agpeya_hours.jpg',
            title: '$hrTitle • $pTitle',
            subtitle: 'الأجبية المقدسة',
            snippet: _extractExcerpt(pText.isNotEmpty ? pText : pTitle, q),
            fullText: pText,
            relevance: _norm(pTitle).contains(q) ? 3 : 2,
            deepLinkBuilder: (_) => const AgpeyaView(),
            deepLinkLabel: 'فتح في الأجبية',
          ));
          agpHits++;
        }
      }
    }
    for (final op in _cachedOtherPrayers ?? const <Map<String, dynamic>>[]) {
      if (agpHits >= 16) break;
      final t = '${op['title'] ?? ''}';
      final body = '${op['text'] ?? op['arabic'] ?? ''}';
      final cat = '${op['category'] ?? 'صلوات مختارة'}';
      if (_norm(t).contains(q) || _norm(body).contains(q) || _norm(cat).contains(q)) {
        results.add(_SearchHit(
          category: 'agpeya',
          categoryAr: 'الأجبية والصلوات',
          thumbAsset: 'assets/images/banner_spiritual_retreat.jpg',
          title: t,
          subtitle: cat,
          snippet: _extractExcerpt(body, q),
          fullText: body,
          relevance: _norm(t).contains(q) ? 3 : 2,
        ));
        agpHits++;
      }
    }

    // 5. Church Sacraments & Rites (All 13 Complete Rites!)
    int sacHits = 0;
    for (final rite in _cachedSacraments ?? const <Map<String, dynamic>>[]) {
      if (sacHits >= 12) break;
      final rTitle = '${rite['title'] ?? ''}';
      final rOverview = '${rite['overview'] ?? ''}';
      final rSecs = (rite['sections'] as List? ?? []);
      if (_norm(rTitle).contains(q) || _norm(rOverview).contains(q)) {
        results.add(_SearchHit(
          category: 'sacraments',
          categoryAr: 'الطقوس والأسرار',
          thumbAsset: 'assets/images/banner_sacraments.jpg',
          title: rTitle,
          subtitle: '${rite['occasion'] ?? ''} • ${rSecs.length} قسماً',
          snippet: _extractExcerpt(rOverview.isNotEmpty ? rOverview : rTitle, q),
          fullText: rOverview,
          relevance: 3,
          deepLinkBuilder: (_) => const ChurchSacramentsRitesView(),
          deepLinkLabel: 'فتح في الطقوس والأسرار',
        ));
        sacHits++;
      }
      for (final s in rSecs) {
        if (sacHits >= 12) break;
        if (s is! Map) continue;
        final st = '${s['title'] ?? ''}';
        final sa = '${s['arabic'] ?? ''}';
        final sc = '${s['coptic'] ?? ''}';
        if (_norm(st).contains(q) || _norm(sa).contains(q)) {
          results.add(_SearchHit(
            category: 'sacraments',
            categoryAr: 'الطقوس والأسرار',
            thumbAsset: 'assets/images/banner_sacraments.jpg',
            title: '$rTitle — $st',
            subtitle: 'الطقوس والأسرار الكنسية',
            snippet: _extractExcerpt(sa.isNotEmpty ? sa : st, q),
            fullText: sa,
            copticText: sc,
            relevance: _norm(st).contains(q) ? 3 : 2,
            deepLinkBuilder: (_) => const ChurchSacramentsRitesView(),
            deepLinkLabel: 'فتح في الطقوس والأسرار',
          ));
          sacHits++;
          break;
        }
      }
    }

    // 6. Complete Orthodox Library (ALL 756 Online Catalog Books + Local Books!)
    int bookHits = 0;
    for (final b in _cachedOnlineBooks ?? const <OnlineBookEntry>[]) {
      if (bookHits >= 18) break;
      final matchTitle = _norm(b.title).contains(q);
      final matchAuthor = _norm(b.author).contains(q);
      final matchCat = _norm(b.category).contains(q) || _norm(b.publisher).contains(q);
      final matchDesc = _norm(b.description).contains(q);
      if (matchTitle || matchAuthor || matchCat || matchDesc) {
        results.add(_SearchHit(
          category: 'books',
          categoryAr: 'المكتبة الكنسية',
          thumbAsset: 'assets/images/banner_orthodox_library.jpg',
          title: b.title,
          subtitle: b.author.isNotEmpty ? '${b.author} • ${b.category}' : b.category,
          snippet: b.description.isNotEmpty
              ? _extractExcerpt(b.description, q)
              : 'كتاب أرثوذكسي للكاتب ${b.author} — اضغط للقراءة مباشرة',
          fullText: '${b.title}\n${b.author}\n\n${b.description}',
          relevance: (matchTitle || matchAuthor) ? 3 : 2,
          onlineBook: b,
        ));
        bookHits++;
      }
    }
    for (final b in _cachedLocalBooks ?? const <Map<String, dynamic>>[]) {
      if (bookHits >= 22) break;
      final title = '${b['title'] ?? ''}';
      final author = '${b['author'] ?? ''}';
      final desc = '${b['description'] ?? ''}';
      if (_norm(title).contains(q) || _norm(author).contains(q) || _norm(desc).contains(q)) {
        results.add(_SearchHit(
          category: 'books',
          categoryAr: 'المكتبة الكنسية',
          thumbAsset: 'assets/images/banner_orthodox_library.jpg',
          title: title,
          subtitle: author,
          snippet: _extractExcerpt(desc.isNotEmpty ? desc : title, q),
          fullText: '$title\n$author\n\n$desc',
          relevance: _norm(title).contains(q) ? 3 : 2,
          deepLinkBuilder: (_) => const BooksLibraryView(),
          deepLinkLabel: 'فتح في المكتبة الكنسية',
        ));
        bookHits++;
      }
    }

    // 7. Hymns Library
    int hymnHits = 0;
    for (final h in _cachedHymns ?? const <Hymn>[]) {
      if (hymnHits >= 14) break;
      final lyrics =
          h.verses.map((v) => v.arabic).where((s) => s.isNotEmpty).join('\n');
      final titleMatch = _norm(h.title).contains(q);
      if (titleMatch ||
          _norm(h.categoryName).contains(q) ||
          _norm(lyrics).contains(q)) {
        results.add(_SearchHit(
          category: 'hymns',
          categoryAr: 'الألحان القبطية',
          thumbAsset: 'assets/images/thumb_hymns.jpg',
          title: h.title,
          subtitle: h.categoryName,
          snippet: _extractExcerpt(lyrics.isNotEmpty ? lyrics : h.categoryName, q),
          fullText: lyrics,
          relevance: titleMatch ? 3 : 2,
          hymn: h,
        ));
        hymnHits++;
      }
    }

    // 8. Madayeh & Tamagid (385 authentic praises — FIXED asset filename!)
    int madayehHits = 0;
    for (final m in _cachedMadayeh ?? const <Map<String, dynamic>>[]) {
      if (madayehHits >= 14) break;
      final title = '${m['title'] ?? ''}';
      final saint = '${m['saint'] ?? ''}';
      final refrain = '${m['refrain'] ?? ''}';
      final couplets = (m['couplets'] as List? ?? [])
          .map((e) => e is Map ? '${e['arabic'] ?? e['text'] ?? ''}' : '$e')
          .where((s) => s.isNotEmpty)
          .join('\n');
      final body = [if (refrain.isNotEmpty) 'القرار: $refrain', couplets]
          .where((s) => s.isNotEmpty)
          .join('\n\n');
      if (_norm(title).contains(q) ||
          _norm(saint).contains(q) ||
          _norm(body).contains(q)) {
        results.add(_SearchHit(
          category: 'madayeh',
          categoryAr: 'المدائح والتماجيد',
          thumbAsset: 'assets/images/banner_madayeh.jpg',
          title: title,
          subtitle: saint.isNotEmpty ? 'مديح • $saint' : 'المدائح والتماجيد',
          snippet: _extractExcerpt(body.isNotEmpty ? body : title, q),
          fullText: '$title\n\n$body',
          relevance: (_norm(title).contains(q) || _norm(saint).contains(q)) ? 3 : 2,
        ));
        madayehHits++;
      }
    }

    // 9. Synaxarium (366 Days)
    int synHits = 0;
    (_cachedSynaxarium ?? const {}).forEach((dateKey, val) {
      if (synHits >= 12) return;
      final content = val is String ? val : jsonEncode(val);
      if (_norm(content).contains(q) || _norm(dateKey).contains(q)) {
        String cleanTitle = 'سنكسار $dateKey';
        String cleanBody = content;
        if (val is List && val.isNotEmpty) {
          final parts = <String>[];
          for (final entry in val) {
            if (entry is Map) {
              final et = '${entry['title'] ?? ''}'.trim();
              final eb = '${entry['body'] ?? entry['text'] ?? ''}'.trim();
              if (et.isNotEmpty && _norm('$et $eb').contains(q)) {
                cleanTitle = '$et ($dateKey)';
              }
              parts.add('$et\n$eb');
            }
          }
          if (parts.isNotEmpty) cleanBody = parts.join('\n\n──────────\n\n');
        }
        results.add(_SearchHit(
          category: 'synaxarium',
          categoryAr: 'السنكسار اليومي',
          thumbAsset: 'assets/images/thumb_synaxarium.jpg',
          title: cleanTitle,
          subtitle: 'السنكسار القبطي • $dateKey',
          snippet: _extractExcerpt(cleanBody, q),
          fullText: cleanBody,
          relevance: 2,
          deepLinkBuilder: (_) => const SynaxariumDailyView(),
          deepLinkLabel: 'فتح في السنكسار',
        ));
        synHits++;
      }
    });

    // 10. Patristic Sayings & Bustan Al-Rohban
    int sayingHits = 0;
    for (final s in _cachedSayings ?? const <Map<String, dynamic>>[]) {
      if (sayingHits >= 14) break;
      final text = '${s['text'] ?? s['quote'] ?? ''}';
      final author = '${s['author'] ?? s['father'] ?? 'بستان الرهبان'}';
      if (_norm(text).contains(q) || _norm(author).contains(q)) {
        results.add(_SearchHit(
          category: 'sayings',
          categoryAr: 'أقوال الآباء',
          thumbAsset: 'assets/images/home_bustan_rohban.jpg',
          title: author,
          subtitle: 'بستان الرهبان وأقوال الآباء',
          snippet: _extractExcerpt(text, q),
          fullText: '«$text»\n\n— $author',
          relevance: _norm(author).contains(q) ? 3 : 2,
        ));
        sayingHits++;
      }
    }

    // 11. Liturgical Rites Encyclopedia & Church History
    int herHits = 0;
    for (final r in _cachedRitesEncyc ?? const <Map<String, dynamic>>[]) {
      if (herHits >= 8) break;
      final t = '${r['title'] ?? ''}';
      final body = [
        if ('${r['period'] ?? ''}'.isNotEmpty) 'الفترة: ${r['period']}',
        if ('${r['tune'] ?? ''}'.isNotEmpty) 'اللحن: ${r['tune']}',
        if ('${r['liturgy_notes'] ?? ''}'.isNotEmpty) '${r['liturgy_notes']}',
        if ('${r['fasting'] ?? ''}'.isNotEmpty) 'الصوم: ${r['fasting']}',
      ].join('\n\n');
      if (_norm(t).contains(q) || _norm(body).contains(q)) {
        results.add(_SearchHit(
          category: 'heritage',
          categoryAr: 'موسوعة الطقوس',
          thumbAsset: 'assets/images/home_treasures_manuscript.jpg',
          title: t,
          subtitle: 'موسوعة طقوس الكنيسة القبطية',
          snippet: _extractExcerpt(body, q),
          fullText: '$t\n\n$body',
          relevance: _norm(t).contains(q) ? 3 : 2,
        ));
        herHits++;
      }
    }
    final hist = _cachedChurchHistory ?? const {};
    for (final st in (hist['stations'] as List? ?? const [])) {
      if (herHits >= 14) break;
      if (st is! Map) continue;
      final t = '${st['title'] ?? ''}';
      final sum = '${st['summary'] ?? ''}';
      final yr = '${st['yearLabel'] ?? ''}';
      if (_norm(t).contains(q) || _norm(sum).contains(q)) {
        results.add(_SearchHit(
          category: 'heritage',
          categoryAr: 'تاريخ الكنيسة',
          thumbAsset: 'assets/images/home_church_history.jpg',
          title: t,
          subtitle: 'تاريخ الكنيسة القبطية • $yr',
          snippet: _extractExcerpt(sum, q),
          fullText: '$t ($yr)\n\n$sum',
          relevance: _norm(t).contains(q) ? 3 : 2,
        ));
        herHits++;
      }
    }

    results.sort((a, b) => b.relevance.compareTo(a.relevance));
    setState(() => _hits = results);
  }

  void _triggerQuickQuery(String query) {
    HapticFeedback.selectionClick();
    _ctrl.text = query;
    _ctrl.selection = TextSelection.fromPosition(TextPosition(offset: query.length));
    _saveRecentQuery(query);
    _runSearch(query);
  }

  void _openHit(_SearchHit hit) {
    HapticFeedback.selectionClick();
    _saveRecentQuery(_ctrl.text);
    if (hit.category == 'bible' && hit.bibleBook != null) {
      context
          .read<BibleProvider>()
          .setCurrentBookAndChapter(hit.bibleBook!, hit.bibleChapter ?? 1);
      Navigator.push(context, luxeRoute(const BibleReaderView()));
      return;
    }
    if (hit.category == 'hymns' && hit.hymn != null) {
      Navigator.push(context, luxeRoute(HymnDetailView(hymn: hit.hymn!)));
      return;
    }
    if (hit.category == 'liturgy' && hit.liturgy != null) {
      context.read<LiturgyProvider>().selectLiturgy(hit.liturgy!);
      Navigator.push(context, luxeRoute(const LiturgyReaderView()));
      return;
    }
    if (hit.category == 'books' && hit.onlineBook != null) {
      Navigator.push(
        context,
        luxeRoute(OnlineBookReaderView(book: hit.onlineBook!)),
      );
      return;
    }

    final p = context.palette;
    final bodyText = hit.fullText.isNotEmpty ? hit.fullText : hit.snippet;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetCtx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.94,
        builder: (_, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: 112,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    SafeAssetImage(hit.thumbAsset, fit: BoxFit.cover),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.2),
                            Colors.black.withValues(alpha: 0.85),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      right: 14,
                      left: 14,
                      bottom: 12,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hit.categoryAr,
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFFEAC774),
                            ),
                          ),
                          Text(
                            hit.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.amiri(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      Clipboard.setData(ClipboardData(text: '${hit.title}\n\n$bodyText'));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          duration: const Duration(milliseconds: 1400),
                          content: Text('تم نسخ النص',
                              style: GoogleFonts.cairo(fontSize: 12.5)),
                        ),
                      );
                    },
                    icon: Icon(Icons.copy_rounded, size: 16, color: p.accent),
                    label: Text('نسخ', style: GoogleFonts.cairo(fontSize: 12, color: p.ink)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      SharePlus.instance.share(
                        ShareParams(text: '${hit.title}\n\n$bodyText\n\n— أرثوذكسيا'),
                      );
                    },
                    icon: Icon(Icons.share_rounded, size: 16, color: p.accent),
                    label: Text('مشاركة', style: GoogleFonts.cairo(fontSize: 12, color: p.ink)),
                  ),
                ),
              ],
            ),
            if (hit.deepLinkBuilder != null) ...[
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetCtx);
                  Navigator.push(context, luxeRoute(hit.deepLinkBuilder!(context)));
                },
                icon: const Icon(Icons.open_in_new_rounded, size: 17),
                label: Text(
                  hit.deepLinkLabel ?? 'فتح القسم الكامل',
                  style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.bold),
                ),
              ),
            ],
            if (hit.copticText.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.surfaceSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.goldBorder.withValues(alpha: 0.5)),
                ),
                child: Text(
                  hit.copticText,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.left,
                  style: TextStyle(
                    fontFamily: 'Coptic',
                    fontSize: 14.5,
                    height: 1.6,
                    color: p.accent,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            SelectableText(
              bodyText,
              style: GoogleFonts.amiri(
                fontSize: 19.5,
                height: 1.9,
                color: p.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Renders snippet with golden visual highlighting for matched words (diacritic-insensitive).
  Widget _buildHighlightedSnippet(String snippet, AppPalette p) {
    final rawQ = _ctrl.text.trim();
    if (rawQ.length < 2) {
      return Text(
        snippet,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.amiri(fontSize: 15.5, height: 1.5, color: p.inkSecondary),
      );
    }

    final normQ = _norm(rawQ);
    final baseStyle = GoogleFonts.amiri(
      fontSize: 15.5,
      height: 1.5,
      color: p.inkSecondary,
    );
    final highlightStyle = GoogleFonts.amiri(
      fontSize: 15.8,
      height: 1.5,
      fontWeight: FontWeight.w700,
      color: p.accent,
      backgroundColor: p.goldSoft,
    );

    final words = snippet.split(' ');
    final spans = <InlineSpan>[];
    for (int i = 0; i < words.length; i++) {
      final w = words[i];
      final suffix = i < words.length - 1 ? ' ' : '';
      final matched = _norm(w).contains(normQ) ||
          (normQ.contains(' ') && normQ.split(' ').any((t) => t.length >= 2 && _norm(w).contains(t)));
      spans.add(TextSpan(
        text: '$w$suffix',
        style: matched ? highlightStyle : baseStyle,
      ));
    }

    return Text.rich(
      TextSpan(children: spans),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final filtered = _categoryFilter == 'all'
        ? _hits
        : _hits.where((h) => h.category == _categoryFilter).toList();

    final counts = <String, int>{'all': _hits.length};
    for (final h in _hits) {
      counts[h.category] = (counts[h.category] ?? 0) + 1;
    }

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CopticCross(size: 16, color: p.gold),
            const SizedBox(width: 8),
            Text(
              'البحث الشامل في أرثوذكسيا',
              style: GoogleFonts.amiri(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: p.ink,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Royal Illuminated Search Hero Banner
          SacredSectionBanner(
            imageAsset: 'assets/images/banner_universal_search.jpg',
            title: 'موسوعة البحث الأرثوذكسي الشامل',
            subtitle: 'ابحث لحظياً في الكتاب، القداسات، الإبصلمودية، ٧٥٦ كتاباً، ١٣ طقساً، والسنكسار',
            badge: '١١ محرك بحث فوري',
            height: 102,
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          ),

          // Elevated Luminous Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: p.gold.withValues(alpha: p.isDark ? 0.14 : 0.1),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: TextField(
                controller: _ctrl,
                focusNode: _focusNode,
                textInputAction: TextInputAction.search,
                onChanged: _runSearch,
                onSubmitted: (v) {
                  _saveRecentQuery(v);
                  _runSearch(v);
                },
                style: GoogleFonts.cairo(fontSize: 14, color: p.ink),
                decoration: InputDecoration(
                  hintText: 'ابحث عن آية، قداس، ثيؤطوكية، كيهك، قديس، أو كتاب...',
                  hintStyle: GoogleFonts.cairo(fontSize: 12, color: p.inkMuted),
                  prefixIcon: Icon(Icons.auto_awesome_rounded, color: p.gold, size: 20),
                  suffixIcon: _ctrl.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.close_rounded, color: p.inkMuted, size: 19),
                          onPressed: () {
                            _ctrl.clear();
                            setState(() {
                              _categoryFilter = 'all';
                              _hits = [];
                            });
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: p.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: p.goldBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: p.goldBorder.withValues(alpha: 0.7)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: p.gold, width: 1.6),
                  ),
                ),
              ),
            ),
          ),

          // Dynamic Category Filter Chips with Live Hit Counts
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final c in _categories)
                  if (_ctrl.text.trim().length < 2 ||
                      c.id == 'all' ||
                      (counts[c.id] ?? 0) > 0)
                    Padding(
                      padding: const EdgeInsets.only(left: 7),
                      child: ChoiceChip(
                        showCheckmark: false,
                        selected: _categoryFilter == c.id,
                        selectedColor: p.accent,
                        backgroundColor: p.surface,
                        side: BorderSide(
                          color: _categoryFilter == c.id ? p.accent : p.border,
                        ),
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          _ctrl.text.trim().length >= 2 && (counts[c.id] ?? 0) > 0
                              ? '${c.label} (${counts[c.id]})'
                              : c.label,
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: _categoryFilter == c.id ? p.onAccent : p.ink,
                          ),
                        ),
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _categoryFilter = c.id);
                        },
                      ),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          Expanded(
            child: _loadingIndex
                ? const SacredCopticLoader(
                    message: 'جاري تجهيز فهرس الـ ١١ محركاً للبحث الشامل...',
                  )
                : _ctrl.text.trim().length < 2
                    ? _buildDiscoveryBody(p)
                    : filtered.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(28),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CopticCross(size: 32, color: p.gold.withValues(alpha: 0.6)),
                                  const SizedBox(height: 12),
                                  Text(
                                    'مفيش نتايج مطابقة لـ «${_ctrl.text.trim()}»',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.cairo(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: p.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'جرّب كلمة أقصر أو ابحث باسم السفر أو القديس أو المؤلف',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      color: p.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 9),
                            itemBuilder: (_, idx) {
                              final hit = filtered[idx];
                              return SacredStaggerReveal(
                                index: idx,
                                child: PressScale(
                                  scale: 0.985,
                                  onTap: () => _openHit(hit),
                                  child: Container(
                                    padding: const EdgeInsets.all(11),
                                    decoration: BoxDecoration(
                                      color: p.surface,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: hit.relevance >= 3
                                            ? p.goldBorder.withValues(alpha: 0.8)
                                            : p.border,
                                      ),
                                      boxShadow: p.isDark
                                          ? null
                                          : [
                                              BoxShadow(
                                                color: p.shadow,
                                                blurRadius: 8,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                    ),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(12),
                                          child: SizedBox(
                                            width: 54,
                                            height: 54,
                                            child: SafeAssetImage(
                                              hit.thumbAsset,
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 11),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(
                                                      horizontal: 7,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: p.goldSoft,
                                                      borderRadius: BorderRadius.circular(7),
                                                    ),
                                                    child: Text(
                                                      hit.categoryAr,
                                                      style: GoogleFonts.cairo(
                                                        fontSize: 9.8,
                                                        fontWeight: FontWeight.bold,
                                                        color: p.accent,
                                                      ),
                                                    ),
                                                  ),
                                                  if (hit.subtitle.isNotEmpty) ...[
                                                    const SizedBox(width: 6),
                                                    Expanded(
                                                      child: Text(
                                                        hit.subtitle,
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: GoogleFonts.cairo(
                                                          fontSize: 10,
                                                          color: p.inkMuted,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                hit.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.cairo(
                                                  fontSize: 13.2,
                                                  fontWeight: FontWeight.bold,
                                                  color: p.ink,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              _buildHighlightedSnippet(hit.snippet, p),
                                            ],
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.only(top: 16),
                                          child: Icon(
                                            Icons.chevron_left_rounded,
                                            size: 19,
                                            color: p.gold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiscoveryBody(AppPalette p) {
    final quickPortals = [
      (
        title: 'الكتاب المقدس',
        sub: '٧٣ سفراً بالتفاسير',
        img: 'assets/images/banner_bible_explorer.jpg',
        page: const BibleExplorerView(),
      ),
      (
        title: 'القداسات والخولاجي',
        sub: 'دير المحرق كاملاً',
        img: 'assets/images/home_liturgies_sanctuary.jpg',
        page: const LiturgiesHubView(),
      ),
      (
        title: 'الإبصلمودية وكيهك',
        sub: 'السنوية ٧ أيام + ٧ و ٤',
        img: 'assets/images/banner_kiahk_tent.jpg',
        page: const TasbehaPaschaView(),
      ),
      (
        title: 'المكتبة (٧٥٦ كتاباً)',
        sub: '٢٤ مؤلفاً و٦ مراكز',
        img: 'assets/images/banner_orthodox_library.jpg',
        page: const BooksLibraryView(),
      ),
      (
        title: 'الطقوس والأسرار',
        sub: '١٣ طقساً كنسياً كاملاً',
        img: 'assets/images/banner_sacraments.jpg',
        page: const ChurchSacramentsRitesView(),
      ),
      (
        title: 'السنكسار اليومي',
        sub: 'سير القديسين والشهداء',
        img: 'assets/images/thumb_synaxarium.jpg',
        page: const SynaxariumDailyView(),
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
      children: [
        if (_recentSearches.isNotEmpty) ...[
          Row(
            children: [
              Icon(Icons.history_rounded, size: 16, color: p.gold),
              const SizedBox(width: 6),
              Text(
                'آخر عمليات البحث',
                style: GoogleFonts.cairo(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: p.ink,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: _clearRecent,
                style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                child: Text(
                  'مسح الكل',
                  style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 7,
            runSpacing: 6,
            children: _recentSearches.map((q) {
              return ActionChip(
                backgroundColor: p.surface,
                side: BorderSide(color: p.border),
                avatar: Icon(Icons.north_west_rounded, size: 14, color: p.inkMuted),
                label: Text(
                  q,
                  style: GoogleFonts.cairo(fontSize: 11.5, color: p.ink),
                ),
                onPressed: () => _triggerQuickQuery(q),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
        ],

        Row(
          children: [
            Icon(Icons.local_fire_department_rounded, size: 16, color: p.gold),
            const SizedBox(width: 6),
            Text(
              'جرّب البحث السريع عن:',
              style: GoogleFonts.cairo(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: p.ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (final sug in _trendingTopics)
              ActionChip(
                backgroundColor: p.goldSoft,
                side: BorderSide(color: p.goldBorder),
                label: Text(
                  sug,
                  style: GoogleFonts.cairo(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                  ),
                ),
                onPressed: () => _triggerQuickQuery(sug),
              ),
          ],
        ),
        const SizedBox(height: 18),

        Row(
          children: [
            CopticCross(size: 14, color: p.gold),
            const SizedBox(width: 6),
            Text(
              'استكشف كنوز أرثوذكسيا بالصور',
              style: GoogleFonts.amiri(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: p.ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: quickPortals.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.55,
          ),
          itemBuilder: (_, idx) {
            final item = quickPortals[idx];
            return SacredStaggerReveal(
              index: idx,
              child: SacredImageTileCard(
                imageAsset: item.img,
                title: item.title,
                subtitle: item.sub,
                height: 108,
                onTap: () => Navigator.push(context, luxeRoute(item.page)),
              ),
            );
          },
        ),
      ],
    );
  }
}
