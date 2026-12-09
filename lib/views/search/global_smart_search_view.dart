import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../models/bible_model.dart';
import '../../models/hymn_model.dart';
import '../../providers/bible_provider.dart';
import '../bible/bible_reader_view.dart';
import '../hymns/hymn_detail_view.dart';

class _SearchHit {
  final String category; // 'bible' | 'hymns' | 'sayings' | 'madayeh' | 'synaxarium' | 'books'
  final String categoryAr;
  final String title;
  final String snippet;
  final String fullText;
  final BibleBook? bibleBook;
  final int? bibleChapter;
  final Hymn? hymn;

  const _SearchHit({
    required this.category,
    required this.categoryAr,
    required this.title,
    required this.snippet,
    this.fullText = '',
    this.bibleBook,
    this.bibleChapter,
    this.hymn,
  });
}

/// «البحث الشامل الموحّد في كل أرثوذكسيا» (Coptic Reader-grade Global Smart Search)
/// Searches instantaneously across:
/// - Holy Bible (Books & Verses)
/// - Hymns Library (317+ hymns)
/// - Patristic Sayings & Bustan Al-Rohban
/// - Madayeh Library
/// - Synaxarium (366 days)
/// - Books Library
class GlobalSmartSearchView extends StatefulWidget {
  const GlobalSmartSearchView({super.key});

  @override
  State<GlobalSmartSearchView> createState() => _GlobalSmartSearchViewState();
}

class _GlobalSmartSearchViewState extends State<GlobalSmartSearchView> {
  static List<Hymn>? _cachedHymns;
  static List<Map<String, dynamic>>? _cachedSayings;
  static List<Map<String, dynamic>>? _cachedMadayeh;
  static List<Map<String, dynamic>>? _cachedBooks;
  static Map<String, dynamic>? _cachedSynaxarium;

  final TextEditingController _ctrl = TextEditingController();
  String _categoryFilter = 'all';
  bool _loadingIndex = true;
  List<_SearchHit> _hits = [];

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

  @override
  void initState() {
    super.initState();
    _warmIndex();
  }

  Future<void> _warmIndex() async {
    try {
      final bible = context.read<BibleProvider>();
      if (bible.allBooks.isEmpty) {
        await bible.loadBible();
      }
      if (_cachedHymns == null) {
        final raw = await rootBundle.loadString('assets/data/hymns.json');
        final list = jsonDecode(raw) as List;
        _cachedHymns = list
            .whereType<Map>()
            .map((e) => Hymn.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      if (_cachedSayings == null) {
        final raw = await rootBundle.loadString('assets/data/patristic_sayings.json');
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          _cachedSayings = decoded.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        } else if (decoded is Map && decoded['sayings'] is List) {
          _cachedSayings = (decoded['sayings'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        } else {
          _cachedSayings = [];
        }
      }
      if (_cachedMadayeh == null) {
        final raw = await rootBundle.loadString('assets/data/madayeh.json');
        final list = jsonDecode(raw) as List;
        _cachedMadayeh = list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
      if (_cachedBooks == null) {
        final raw = await rootBundle.loadString('assets/data/books.json');
        final list = jsonDecode(raw) as List;
        _cachedBooks = list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
      if (_cachedSynaxarium == null) {
        final raw = await rootBundle.loadString('assets/data/synaxarium_ar.json');
        final decoded = jsonDecode(raw);
        _cachedSynaxarium = decoded is Map ? Map<String, dynamic>.from(decoded) : {};
      }
    } catch (_) {}
    if (mounted) {
      setState(() => _loadingIndex = false);
      if (_ctrl.text.trim().length >= 2) {
        _runSearch(_ctrl.text);
      }
    }
  }

  void _runSearch(String rawQuery) {
    final q = _norm(rawQuery);
    if (q.length < 2) {
      setState(() => _hits = []);
      return;
    }

    final results = <_SearchHit>[];
    final bible = context.read<BibleProvider>();

    // 1. Bible Books & Verses (capped to 18 hits for instant speed)
    int bibleHits = 0;
    for (final book in bible.allBooks) {
      if (bibleHits >= 18) break;
      if (_norm(book.name).contains(q)) {
        results.add(_SearchHit(
          category: 'bible',
          categoryAr: 'الكتاب المقدس',
          title: 'سفر ${book.name}',
          snippet: '${book.chaptersCount} إصحاح • اضغط لفتح السفر مباشرة',
          bibleBook: book,
          bibleChapter: 1,
        ));
        bibleHits++;
      }
      for (int cIdx = 0; cIdx < book.chapters.length && bibleHits < 18; cIdx++) {
        final verses = book.chapters[cIdx];
        for (int vIdx = 0; vIdx < verses.length && bibleHits < 18; vIdx++) {
          final vText = verses[vIdx];
          if (_norm(vText).contains(q)) {
            results.add(_SearchHit(
              category: 'bible',
              categoryAr: 'الكتاب المقدس',
              title: '${book.name} ${cIdx + 1}:${vIdx + 1}',
              snippet: vText,
              fullText: vText,
              bibleBook: book,
              bibleChapter: cIdx + 1,
            ));
            bibleHits++;
            break; // max 1 hit per chapter to keep diverse results
          }
        }
      }
    }

    // 2. Hymns
    int hymnHits = 0;
    for (final h in _cachedHymns ?? const <Hymn>[]) {
      if (hymnHits >= 15) break;
      final lyrics = h.verses.map((v) => v.arabic).where((s) => s.isNotEmpty).join('\n');
      if (_norm(h.title).contains(q) ||
          _norm(h.categoryName).contains(q) ||
          _norm(lyrics).contains(q)) {
        results.add(_SearchHit(
          category: 'hymns',
          categoryAr: 'الألحان',
          title: h.title,
          snippet: h.categoryName.isNotEmpty ? h.categoryName : lyrics,
          fullText: lyrics,
          hymn: h,
        ));
        hymnHits++;
      }
    }

    // 3. Patristic Sayings
    int sayingHits = 0;
    for (final s in _cachedSayings ?? const <Map<String, dynamic>>[]) {
      if (sayingHits >= 15) break;
      final text = '${s['text'] ?? s['quote'] ?? ''}';
      final author = '${s['author'] ?? s['father'] ?? 'بستان الرهبان'}';
      if (_norm(text).contains(q) || _norm(author).contains(q)) {
        results.add(_SearchHit(
          category: 'sayings',
          categoryAr: 'أقوال الآباء',
          title: author,
          snippet: text,
          fullText: '«$text»\n\n— $author',
        ));
        sayingHits++;
      }
    }

    // 4. Madayeh
    int madayehHits = 0;
    for (final m in _cachedMadayeh ?? const <Map<String, dynamic>>[]) {
      if (madayehHits >= 12) break;
      final title = '${m['title'] ?? ''}';
      final body = '${m['text'] ?? m['lyrics'] ?? ''}';
      if (_norm(title).contains(q) || _norm(body).contains(q)) {
        results.add(_SearchHit(
          category: 'madayeh',
          categoryAr: 'المدايح',
          title: title,
          snippet: body.isNotEmpty ? body : title,
          fullText: '$title\n\n$body',
        ));
        madayehHits++;
      }
    }

    // 5. Synaxarium
    int synHits = 0;
    (_cachedSynaxarium ?? const {}).forEach((dateKey, val) {
      if (synHits >= 12) return;
      final content = val is String ? val : jsonEncode(val);
      if (_norm(content).contains(q)) {
        String cleanSnippet = content;
        if (val is List && val.isNotEmpty) {
          final first = val.first;
          if (first is Map) {
            cleanSnippet = '${first['title'] ?? ''} — ${first['body'] ?? first['text'] ?? ''}';
          }
        }
        results.add(_SearchHit(
          category: 'synaxarium',
          categoryAr: 'السنكسار',
          title: 'سنكسار $dateKey',
          snippet: cleanSnippet,
          fullText: cleanSnippet,
        ));
        synHits++;
      }
    });

    // 6. Books
    int bookHits = 0;
    for (final b in _cachedBooks ?? const <Map<String, dynamic>>[]) {
      if (bookHits >= 10) break;
      final title = '${b['title'] ?? ''}';
      final author = '${b['author'] ?? ''}';
      final desc = '${b['description'] ?? ''}';
      if (_norm(title).contains(q) || _norm(author).contains(q) || _norm(desc).contains(q)) {
        results.add(_SearchHit(
          category: 'books',
          categoryAr: 'مكتبة الكتب',
          title: title,
          snippet: author.isNotEmpty ? '$author • $desc' : desc,
          fullText: '$title\n$author\n\n$desc',
        ));
        bookHits++;
      }
    }

    setState(() => _hits = results);
  }

  void _openHit(_SearchHit hit) {
    HapticFeedback.selectionClick();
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
    final p = context.palette;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        builder: (_, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              hit.categoryAr,
              style: GoogleFonts.cairo(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: p.gold,
              ),
            ),
            Text(
              hit.title,
              style: GoogleFonts.amiri(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              hit.fullText.isNotEmpty ? hit.fullText : hit.snippet,
              style: GoogleFonts.amiri(
                fontSize: 19,
                height: 1.85,
                color: p.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final filtered = _categoryFilter == 'all'
        ? _hits
        : _hits.where((h) => h.category == _categoryFilter).toList();

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        title: Text(
          'البحث الشامل في أرثوذكسيا',
          style: GoogleFonts.amiri(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: p.ink,
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            child: TextField(
              controller: _ctrl,
              autofocus: true,
              onChanged: _runSearch,
              style: GoogleFonts.cairo(fontSize: 14, color: p.ink),
              decoration: InputDecoration(
                hintText: 'ابحث في الكتاب المقدس، السنكسار، الألحان، أقوال الآباء...',
                hintStyle: GoogleFonts.cairo(fontSize: 12, color: p.inkMuted),
                prefixIcon: Icon(Icons.search_rounded, color: p.gold),
                suffixIcon: _ctrl.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.close_rounded, color: p.inkMuted, size: 19),
                        onPressed: () {
                          _ctrl.clear();
                          _runSearch('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: p.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: p.goldBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: p.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: p.gold, width: 1.4),
                ),
              ),
            ),
          ),

          // Category Filter Chips
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final c in const [
                  ('all', 'الكل'),
                  ('bible', 'الكتاب المقدس'),
                  ('hymns', 'الألحان'),
                  ('sayings', 'أقوال الآباء'),
                  ('madayeh', 'المدايح'),
                  ('synaxarium', 'السنكسار'),
                  ('books', 'الكتب'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(left: 7),
                    child: ChoiceChip(
                      showCheckmark: false,
                      selected: _categoryFilter == c.$1,
                      selectedColor: p.accent,
                      backgroundColor: p.surface,
                      side: BorderSide(color: _categoryFilter == c.$1 ? p.accent : p.border),
                      label: Text(
                        c.$2,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: _categoryFilter == c.$1 ? p.onAccent : p.ink,
                        ),
                      ),
                      onSelected: (_) => setState(() => _categoryFilter = c.$1),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          Expanded(
            child: _loadingIndex
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: p.gold),
                        const SizedBox(height: 12),
                        Text(
                          'جاري تجهيز فهرس البحث الشامل...',
                          style: GoogleFonts.cairo(fontSize: 12, color: p.inkMuted),
                        ),
                      ],
                    ),
                  )
                : _ctrl.text.trim().length < 2
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            CopticCross(size: 28, color: p.gold),
                            const SizedBox(height: 10),
                            Text(
                              'جرّب البحث السريع عن:',
                              style: GoogleFonts.cairo(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: p.ink,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: [
                                for (final sug in const [
                                  'القيامة',
                                  'المحبة',
                                  'مارجرجس',
                                  'العذراء',
                                  'السلام',
                                  'التوبة',
                                  'البابا كيرلس',
                                ])
                                  ActionChip(
                                    backgroundColor: p.goldSoft,
                                    side: BorderSide(color: p.goldBorder),
                                    label: Text(
                                      sug,
                                      style: GoogleFonts.cairo(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: p.ink,
                                      ),
                                    ),
                                    onPressed: () {
                                      _ctrl.text = sug;
                                      _runSearch(sug);
                                    },
                                  ),
                              ],
                            ),
                          ],
                        ),
                      )
                    : filtered.isEmpty
                        ? Center(
                            child: Text(
                              'مفيش نتايج مطابقة لـ «${_ctrl.text.trim()}» — جرّب كلمة تانية',
                              style: GoogleFonts.cairo(fontSize: 13, color: p.inkMuted),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (_, idx) {
                              final hit = filtered[idx];
                              return InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => _openHit(hit),
                                child: Container(
                                  padding: const EdgeInsets.all(13),
                                  decoration: BoxDecoration(
                                    color: p.surface,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: p.border),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: p.goldSoft,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              hit.categoryAr,
                                              style: GoogleFonts.cairo(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: p.gold,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              hit.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.cairo(
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                                color: p.ink,
                                              ),
                                            ),
                                          ),
                                          Icon(Icons.chevron_left_rounded,
                                              size: 18, color: p.inkMuted),
                                        ],
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        hit.snippet,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.amiri(
                                          fontSize: 15.5,
                                          height: 1.5,
                                          color: p.inkSecondary,
                                        ),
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
    );
  }
}
