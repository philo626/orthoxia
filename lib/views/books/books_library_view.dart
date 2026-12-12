import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/services/online_coptic_library_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sacred_section_banner.dart';
import '../../models/book_model.dart';
import '../../providers/books_provider.dart';
import 'book_reader_view.dart';
import 'online_book_reader_view.dart';
import 'online_tafsir_reader_view.dart';
import 'visual_book_pages_reader_view.dart';

/// Unified Fine-Press Orthodox Digital Library & 73-Book Tafsir Encyclopedia:
/// - Opens directly on rich clothbound readable Orthodox Books (13 rich offline classics + 98 full-chapter books)
/// - Full 73-Book Patristic Bible Commentaries (Fr. Tadros Yacoub Malaty & Fr. Antonios Fekry)
/// - Comprehensive Multi-Source Internet Library Search
class BooksLibraryView extends StatefulWidget {
  final int initialTabIndex;
  final bool embedded;
  final int? singleTabIndex;

  const BooksLibraryView({
    super.key,
    this.initialTabIndex = 0,
    this.embedded = false,
    this.singleTabIndex,
  });

  @override
  State<BooksLibraryView> createState() => _BooksLibraryViewState();
}

class _BooksLibraryViewState extends State<BooksLibraryView>
    with SingleTickerProviderStateMixin {
  final OnlineCopticLibraryService _lib = OnlineCopticLibraryService();
  late TabController _tabController;

  List<TafsirBookEntry> _tafsirBooks = [];
  List<OnlineBookEntry> _onlineBooks = [];
  bool _loadingCatalogs = true;

  String _readableQuery = '';
  String _readableCategory = 'الكل';

  String _tafsirQuery = '';
  String _tafsirTestament = 'all';

  final TextEditingController _webSearchCtrl = TextEditingController();
  String _webCategory = 'الكل';
  List<OnlineBookEntry>? _liveSearchResults;
  bool _isSearchingWeb = false;

  // Tab 4: Authors & Church Centers Directory state
  String _directoryQuery = '';
  String? _selectedAuthorFilter;
  String? _selectedPublisherFilter;

  static const List<({String name, String subtitle, String imageAsset})> _churchCenters = [
    (
      name: 'إصدارات باناريون',
      subtitle: 'دير البراموس • الفلسفة واللاهوت والآبائيات',
      imageAsset: 'assets/images/home_treasures_manuscript.jpg',
    ),
    (
      name: 'المركز الآبائي الأرثوذكسي',
      subtitle: 'ترجمات ودراسات آباء الكنيسة الأولى',
      imageAsset: 'assets/images/banner_orthodox_library.jpg',
    ),
    (
      name: 'مدرسة الإسكندرية',
      subtitle: 'فكر أرثوذكسي معاصر وتاريخ وكتاب مقدس',
      imageAsset: 'assets/images/home_church_history.jpg',
    ),
    (
      name: 'كنيسة إسبورتنج بالإسكندرية',
      subtitle: 'تراث أبونا بيشوي كامل وأبونا تادرس ملطي',
      imageAsset: 'assets/images/home_liturgies_sanctuary.jpg',
    ),
    (
      name: 'دير القديس أنبا مقار',
      subtitle: 'الأب متى المسكين والأب أثناسيوس المقاري',
      imageAsset: 'assets/images/home_bustan_rohban.jpg',
    ),
    (
      name: 'الكلية الإكليريكية وأسقفية الشباب',
      subtitle: 'البابا شنودة والأنبا غريغوريوس وحبيب جرجس',
      imageAsset: 'assets/images/home_spiritual_notebook.jpg',
    ),
  ];

  static const List<({String name, String role})> _featuredAuthors = [
    (name: 'البابا شنودة الثالث', role: 'البابا ١١٧ • التعليم الروحي والعقيدي'),
    (name: 'الأب متى المسكين', role: 'دير أنبا مقار • الصلاة والآبائيات'),
    (name: 'الأنبا غريغوريوس', role: 'أسقف البحث العلمي • موسوعات لاهوتية'),
    (name: 'الأنبا يؤانس المتنيح (أسقف الغربية)', role: 'بستان الروح وتاريخ الكنيسة'),
    (name: 'الأب أثناسيوس المقاري', role: 'موسوعة الطقوس والليتورجيا القبطية'),
    (name: 'الأب سيرافيم البراموسي', role: 'إصدارات باناريون • لاهوت وفكر'),
    (name: 'د. جوزيف موريس فلتس', role: 'المركز الآبائي • علم الآباء (الباترولوجي)'),
    (name: 'البابا أثناسيوس الرسولي', role: 'حامي الإيمان • تجسد الكلمة'),
    (name: 'البابا كيرلس عمود الدين', role: 'عمود الدين • شرح يوحنا والمسيح واحد'),
    (name: 'القديس يوحنا ذهبي الفم', role: 'الكهنوت وعظات الأناجيل والأسرة'),
    (name: 'د. عماد موريس إسكندر', role: 'مدرسة الإسكندرية • فكر آبائي معاصر'),
    (name: 'د. عادل حكيم', role: 'دراسات كتابية وفكر مسيحي'),
    (name: 'د. جورج فرج', role: 'دراسات آبائية وليتورجية'),
    (name: 'الباحث شريف رمزي', role: 'التاريخ القبطي والمخطوطات والأديرة'),
    (name: 'القمص تادرس يعقوب ملطي', role: 'موسوعة تفاسير العهدين والآباء'),
    (name: 'القمص بيشوي كامل', role: 'كنيسة إسبورتنج • الصليب والخدمة'),
    (name: 'الأنبا موسى (أسقف الشباب)', role: 'أسقفية الشباب • النمو الروحي والأسرة'),
    (name: 'القمص داود لمعي', role: 'كتب روحية وإنجيلية وأسرية عملية'),
    (name: 'البابا تواضروس الثاني', role: 'البابا ١١٨ • تأملات كتابية ورعوية'),
    (name: 'القديس أنطونيوس الكبير', role: 'أبو الرهبان • الرسائل وأقوال البرية'),
    (name: 'القديس مقاريوس الكبير', role: 'برية الإسقيط • العظات الخمسون'),
    (name: 'القديس مار إسحق السرياني', role: 'نسكيات الصلاة النقية والرحمة'),
    (name: 'القديس الأرشيدياكون حبيب جرجس', role: 'رائد مدارس الأحد والإكليريكية'),
    (name: 'الأنبا رافائيل', role: 'تأملات القداس والعقيدة والأجبية'),
  ];

  static const List<Color> _clothSpineColors = [
    Color(0xFF72242D), // Monastic crimson
    Color(0xFF213A52), // Cathedral slate indigo
    Color(0xFF2B4C3C), // Monastery olive
    Color(0xFF6B4C23), // Antique bronze
    Color(0xFF472C4E), // Lenten plum
    Color(0xFF39444B), // Basalt slate
  ];

  static const List<String> _webCategories = [
    'الكل',
    'كتب الأب متى المسكين',
    'آبائيات ودراسات آبائية',
    'كتب روحية وتأملات',
    'لاهوت وعقيدة أرثوذكسية',
    'تاريخ الكنيسة وسير القديسين',
    'طقوس وألحان كنسية',
    'الكتاب المقدس وتفاسير',
    'كتب الأنبا غريغوريوس',
    'كتب القمص تادرس يعقوب ملطي',
    'أرشيف التراث القبطي ومكتبة الإسكندرية',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 3),
    );
    _loadCatalogs();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _webSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCatalogs() async {
    final results = await Future.wait([
      _lib.loadTafsirCatalog(),
      _lib.loadOnlineBooksCatalog(),
    ]);
    if (!mounted) return;
    setState(() {
      _tafsirBooks = results[0] as List<TafsirBookEntry>;
      _onlineBooks = results[1] as List<OnlineBookEntry>;
      _loadingCatalogs = false;
    });
  }

  Future<void> _runLiveInternetSearch(String query) async {
    final q = query.trim();
    if (q.length < 2) {
      setState(() => _liveSearchResults = null);
      return;
    }
    setState(() => _isSearchingWeb = true);
    final res = await _lib.searchInternetLibraries(q);
    if (!mounted) return;
    setState(() {
      _liveSearchResults = res;
      _isSearchingWeb = false;
    });
  }

  void _jumpToWebSearch(String query) {
    if (widget.singleTabIndex != null) {
      Navigator.push(
        context,
        luxeRoute(const BooksLibraryView(initialTabIndex: 2)),
      );
      return;
    }
    _tabController.animateTo(2);
    _webSearchCtrl.text = query;
    _runLiveInternetSearch(query);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final booksProv = context.watch<BooksProvider>();

    if (widget.embedded && widget.singleTabIndex != null) {
      if (_loadingCatalogs) {
        return Center(child: CircularProgressIndicator(color: p.accent, strokeWidth: 2));
      }
      final idx = widget.singleTabIndex!.clamp(0, 3);
      return Material(
        color: p.canvas,
        child: idx == 0
            ? _buildReadableBooksTab(p, booksProv)
            : idx == 1
                ? _buildTafsirTab(p)
                : idx == 2
                    ? _buildComprehensiveWebTab(p)
                    : _buildAuthorsAndCentersTab(p),
      );
    }

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        title: Text(
          'المكتبة الأرثوذكسية والتفاسير',
          style: GoogleFonts.amiri(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: p.ink,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorColor: p.accent,
          indicatorWeight: 2.2,
          labelColor: p.accent,
          unselectedLabelColor: p.inkMuted,
          labelStyle: GoogleFonts.cairo(fontSize: 12.2, fontWeight: FontWeight.bold),
          unselectedLabelStyle: GoogleFonts.cairo(fontSize: 11.8),
          tabs: const [
            Tab(text: 'الكتب المصوّرة'),
            Tab(text: 'التفاسير (٧٣)'),
            Tab(text: 'المكتبة الشاملة'),
            Tab(text: 'المؤلفون والمراكز'),
          ],
        ),
      ),
      body: _loadingCatalogs
          ? Center(child: CircularProgressIndicator(color: p.accent, strokeWidth: 2))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildReadableBooksTab(p, booksProv),
                _buildTafsirTab(p),
                _buildComprehensiveWebTab(p),
                _buildAuthorsAndCentersTab(p),
              ],
            ),
    );
  }

  // ===========================================================================
  // TAB 1: REAL VISUAL PAGE-BY-PAGE ORTHODOX BOOKS (240+ SCANNED BOOKS WITH REAL COVERS!)
  // ===========================================================================
  Widget _buildReadableBooksTab(AppPalette p, BooksProvider booksProv) {
    final visualBooks = _onlineBooks.where((b) => b.isVisualBook).toList();
    final categories = <String>{'الكل'};
    for (final b in visualBooks) {
      if (b.category.isNotEmpty) categories.add(b.category);
    }
    categories.add('مختارات أوفلاين');

    final q = _readableQuery.trim();
    final filteredVisual = _readableCategory == 'مختارات أوفلاين'
        ? <OnlineBookEntry>[]
        : visualBooks.where((b) {
            final matchCat = _readableCategory == 'الكل' || b.category == _readableCategory;
            final matchQ = q.isEmpty || b.title.contains(q) || b.author.contains(q);
            return matchCat && matchQ;
          }).toList();

    final offlineBooks = _readableCategory == 'مختارات أوفلاين'
        ? booksProv.books.where((b) {
            return q.isEmpty || b.title.contains(q) || b.author.contains(q) || b.description.contains(q);
          }).toList()
        : <Book>[];

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 740),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: SacredSectionBanner(
                imageAsset: 'assets/images/banner_orthodox_library.jpg',
                title: 'المكتبة القبطية المصوّرة',
                subtitle: 'تصفح أمهات الكتب الأرثوذكسية بأغلفتها وصفحاتها الكاملة (${visualBooks.length} كتاباً)',
                badge: 'أغلفة مصوّرة',
                height: 112,
                margin: EdgeInsets.zero,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => _readableQuery = v),
                style: GoogleFonts.cairo(color: p.ink, fontSize: 13.5),
                decoration: const InputDecoration(
                  hintText: 'ابحث في الكتب المصوّرة (البابا شنودة، متى المسكين، بستان الرهبان...)...',
                  prefixIcon: Icon(Icons.search_rounded, size: 20),
                ),
              ),
            ),
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: categories.map((cat) {
                  return Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: _buildFilterPill(
                      p,
                      cat,
                      _readableCategory == cat,
                      () => setState(() => _readableCategory = cat),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Icon(Icons.auto_stories_rounded, size: 15, color: p.accent),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _readableCategory == 'مختارات أوفلاين'
                          ? 'مختارات سريعة متاحة بدون إنترنت (${offlineBooks.length})'
                          : 'كتب مصوّرة بصفحاتها الأصلية للتقليب داخل التطبيق (${filteredVisual.length} كتاباً)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkMuted),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _readableCategory == 'مختارات أوفلاين'
                  ? GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 116),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.78,
                      ),
                      itemCount: offlineBooks.length,
                      itemBuilder: (ctx, idx) {
                        final book = offlineBooks[idx];
                        final coverColor = _clothSpineColors[idx % _clothSpineColors.length];
                        return _buildHardcoverBookCard(p, book, coverColor);
                      },
                    )
                  : filteredVisual.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
                            child: Text(
                              'لا توجد نتائج مطابقة؛ جرّب البحث الحي في تبويب «المكتبة الشاملة».',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.cairo(color: p.inkMuted, fontSize: 13.5),
                            ),
                          ),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 116),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.64,
                          ),
                          itemCount: filteredVisual.length,
                          itemBuilder: (ctx, idx) {
                            final book = filteredVisual[idx];
                            final clothColor = _clothSpineColors[idx % _clothSpineColors.length];
                            return _buildVisualPageBookCard(p, book, clothColor);
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  String _coverArtworkForBook(String title, String category) {
    final hay = '$title $category';
    if (hay.contains('تاريخ') || hay.contains('بطاركة') || hay.contains('سنكسار')) {
      return 'assets/images/home_church_history.jpg';
    }
    if (hay.contains('بستان') || hay.contains('رهبان') || hay.contains('آباء') || hay.contains('آبائيات')) {
      return 'assets/images/home_bustan_rohban.jpg';
    }
    if (hay.contains('طقس') || hay.contains('قداس') || hay.contains('بصخة') || hay.contains('ألحان') || hay.contains('أسرار')) {
      return 'assets/images/home_liturgies_sanctuary.jpg';
    }
    if (hay.contains('إنجيل') || hay.contains('كتاب مقدس') || hay.contains('تفسير') || hay.contains('أسفار')) {
      return 'assets/images/bible_cover.jpg';
    }
    if (hay.contains('صلاة') || hay.contains('توبة') || hay.contains('روحي')) {
      return 'assets/images/home_spiritual_notebook.jpg';
    }
    return 'assets/images/home_treasures_manuscript.jpg';
  }

  /// Renders a realistic Coptic book cover: real scanned cover photo when available,
  /// backed by a rich illuminated Neo-Coptic hardcover with 3D book-spine lighting.
  Widget _buildIlluminatedBookCover({
    required String title,
    required String category,
    required Color clothColor,
    String coverUrl = '',
    bool showTitleOverlay = true,
    double titleFontSize = 14.5,
  }) {
    final artAsset = _coverArtworkForBook(title, category);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: clothColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFD8B872).withValues(alpha: 0.55),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 8,
            offset: const Offset(2, 4),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Illuminated Neo-Coptic artwork texture underneath
          Image.asset(
            artAsset,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
          // 2. Rich clothbound tint gradient
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  clothColor.withValues(alpha: 0.72),
                  clothColor.withValues(alpha: 0.88),
                ],
              ),
            ),
          ),
          // 3. Subtle 3D book-spine groove on the right edge (RTL book spine!)
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            width: 8,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withValues(alpha: 0.35),
                    Colors.white.withValues(alpha: 0.14),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          // 4. Inner gold-foil manuscript frame + title
          if (showTitleOverlay)
            Padding(
              padding: const EdgeInsets.fromLTRB(7, 8, 11, 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: const Color(0xFFEBD6A4).withValues(alpha: 0.45),
                    width: 0.9,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CopticCross(size: 15, color: Color(0xFFEBD6A4)),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.amiri(
                        fontSize: titleFontSize,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFFFFFAF0),
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          // 5. Real scanned book cover photo on top when available
          if (coverUrl.isNotEmpty)
            Image.network(
              coverUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
        ],
      ),
    );
  }

  Widget _buildVisualPageBookCard(AppPalette p, OnlineBookEntry book, Color clothColor) {
    final badgeText = book.pagesCount > 0
        ? '${book.pagesCount} صفحة'
        : (book.fileSizeMb > 0 ? '${book.fileSizeMb.toStringAsFixed(1)} MB' : 'كتاب مصوّر');

    return PressScale(
      scale: 0.97,
      onTap: () {
        Navigator.push(
          context,
          luxeRoute(VisualBookPagesReaderView(book: book)),
        );
      },
      child: Container(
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
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Real Scanned Book Cover Thumbnail with Illuminated Hardcover Fallback
            Expanded(
              flex: 12,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _buildIlluminatedBookCover(
                      title: book.title,
                      category: book.category,
                      clothColor: clothColor,
                      coverUrl: book.coverUrl,
                    ),
                    // Top-left visual pages badge
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.68),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badgeText,
                          style: GoogleFonts.cairo(
                            fontSize: 9.5,
                            color: const Color(0xFFF6E7C1),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Book Title & Author Footer
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.amiri(
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    book.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 10.5,
                      color: p.accent,
                      fontWeight: FontWeight.w600,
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

  Widget _buildHardcoverBookCard(AppPalette p, Book book, Color clothColor) {
    return PressScale(
      scale: 0.97,
      onTap: () {
        Navigator.push(
          context,
          luxeRoute(BookReaderView(book: book)),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.border),
          boxShadow: [
            BoxShadow(
              color: p.shadow,
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Illuminated Hardcover Book Cover Top
            Expanded(
              flex: 11,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _buildIlluminatedBookCover(
                      title: book.title,
                      category: book.categoryName,
                      clothColor: clothColor,
                      titleFontSize: 15.5,
                    ),
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${book.chaptersCount} فصول',
                          style: GoogleFonts.cairo(
                            fontSize: 9.5,
                            color: const Color(0xFFEBD6A4),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Author & Offline tag Footer
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                  Text(
                    'متاح للقراءة بدون إنترنت',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 10,
                      color: p.sage,
                      fontWeight: FontWeight.w600,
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

  // ===========================================================================
  // TAB 2: ALL 73 BIBLE BOOKS FULL PATRISTIC COMMENTARIES
  // ===========================================================================
  Widget _buildTafsirTab(AppPalette p) {
    final filtered = _tafsirBooks.where((b) {
      final matchTest = _tafsirTestament == 'all' || b.testament == _tafsirTestament;
      final q = _tafsirQuery.trim();
      final matchQ = q.isEmpty || b.name.contains(q);
      return matchTest && matchQ;
    }).toList();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: SacredSectionBanner(
                imageAsset: 'assets/images/bible_cover.jpg',
                title: 'موسوعة تفاسير الآباء',
                subtitle: 'تفسير القمص تادرس يعقوب ملطي والقمص أنطونيوس فكري (${_tafsirBooks.length} سفراً)',
                badge: '٧٣ سفراً',
                height: 108,
                margin: EdgeInsets.zero,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => _tafsirQuery = v),
                style: GoogleFonts.cairo(color: p.ink, fontSize: 13.5),
                decoration: const InputDecoration(
                  hintText: 'ابحث باسم السفر (مثال: تكوين، مزامير، متى، رومية، رؤيا)...',
                  prefixIcon: Icon(Icons.search_rounded, size: 20),
                ),
              ),
            ),
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _buildFilterPill(p, 'الكل (${_tafsirBooks.length})', _tafsirTestament == 'all',
                      () => setState(() => _tafsirTestament = 'all')),
                  const SizedBox(width: 6),
                  _buildFilterPill(p, 'العهد القديم', _tafsirTestament == 'old',
                      () => setState(() => _tafsirTestament = 'old')),
                  const SizedBox(width: 6),
                  _buildFilterPill(p, 'القانونية الثانية', _tafsirTestament == 'deuterocanon',
                      () => setState(() => _tafsirTestament = 'deuterocanon')),
                  const SizedBox(width: 6),
                  _buildFilterPill(p, 'العهد الجديد', _tafsirTestament == 'new',
                      () => setState(() => _tafsirTestament = 'new')),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Icon(Icons.auto_stories_outlined, size: 15, color: p.gold),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'تفسير القمص تادرس يعقوب ملطي • القمص أنطونيوس فكري • شروح الأب متى المسكين',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkMuted),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 116),
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, idx) {
                  final b = filtered[idx];
                  final testLabel = b.testament == 'new'
                      ? 'العهد الجديد'
                      : (b.testament == 'deuterocanon' ? 'قانونية ثانية' : 'العهد القديم');
                  return PressScale(
                    scale: 0.985,
                    onTap: () {
                      Navigator.push(
                        context,
                        luxeRoute(
                          OnlineTafsirReaderView(
                            book: b,
                            onSearchMatta: _jumpToWebSearch,
                          ),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: p.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: p.goldSoft,
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(color: p.goldBorder),
                            ),
                            child: Center(
                              child: Text(
                                '${b.chaptersCount}',
                                style: GoogleFonts.cairo(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: p.isDark ? p.gold : p.accent,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'تفسير ${b.name}',
                                  style: GoogleFonts.amiri(
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                    color: p.ink,
                                  ),
                                ),
                                Text(
                                  '$testLabel • ${b.chaptersCount} أصحاحاً',
                                  style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkMuted),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_left_rounded, color: p.inkMuted, size: 20),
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
    );
  }

  // ===========================================================================
  // TAB 3: MULTI-SOURCE COMPREHENSIVE INTERNET ORTHODOX LIBRARY
  // ===========================================================================
  Widget _buildComprehensiveWebTab(AppPalette p) {
    final curatedWebBooks = _onlineBooks
        .where((b) => b.readerType != 'in_app_chapters')
        .where((b) => _webCategory == 'الكل' || b.category == _webCategory)
        .toList();

    final displayList = _liveSearchResults ?? curatedWebBooks;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _webSearchCtrl,
                      textInputAction: TextInputAction.search,
                      onSubmitted: _runLiveInternetSearch,
                      style: GoogleFonts.cairo(color: p.ink, fontSize: 13.5),
                      decoration: InputDecoration(
                        hintText: 'ابحث في آلاف الكتب (متى المسكين، أثناسيوس، حبيب جرجس...)',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        suffixIcon: _webSearchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: Icon(Icons.close_rounded, color: p.inkMuted, size: 18),
                                onPressed: () {
                                  _webSearchCtrl.clear();
                                  setState(() => _liveSearchResults = null);
                                },
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => _runLiveInternetSearch(_webSearchCtrl.text),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                    child: const Text('بحث'),
                  ),
                ],
              ),
            ),
            if (_liveSearchResults == null)
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _webCategories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, idx) {
                    final cat = _webCategories[idx];
                    return _buildFilterPill(
                      p,
                      cat,
                      _webCategory == cat,
                      () => setState(() => _webCategory = cat),
                    );
                  },
                ),
              ),
            const SizedBox(height: 8),
            Expanded(
              child: _isSearchingWeb
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(color: p.accent, strokeWidth: 2),
                          const SizedBox(height: 12),
                          Text(
                            'جاري البحث في المكتبات الأرثوذكسية...',
                            style: GoogleFonts.cairo(fontSize: 13, color: p.inkSecondary),
                          ),
                        ],
                      ),
                    )
                  : displayList.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'لا توجد نتائج مطابقة لهذا البحث.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.cairo(color: p.inkMuted, fontSize: 13.5),
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 116),
                          itemCount: displayList.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (_, idx) => _buildOnlineBookCard(
                            p,
                            displayList[idx],
                            _clothSpineColors[idx % _clothSpineColors.length],
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOnlineBookCard(AppPalette p, OnlineBookEntry book, Color spineColor) {
    final isVisual = book.isVisualBook;

    return PressScale(
      scale: 0.985,
      onTap: () {
        Navigator.push(
          context,
          luxeRoute(
            isVisual
                ? VisualBookPagesReaderView(book: book)
                : OnlineBookReaderView(book: book),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(16),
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
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Real Scanned Cover or Illuminated Hardcover Portrait Thumbnail
            SizedBox(
              width: 58,
              height: 82,
              child: _buildIlluminatedBookCover(
                title: book.title,
                category: book.category,
                clothColor: spineColor,
                coverUrl: book.coverUrl,
                titleFontSize: 10,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.amiri(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    book.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: p.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (book.description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      book.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary, height: 1.4),
                    ),
                  ],
                  if (book.isCatalogGuide) ...[
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: p.goldSoft,
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(color: p.goldBorder),
                          ),
                          child: Text(
                            book.publisher.isNotEmpty
                                ? '${book.publisher} • حقوق محفوظة'
                                : 'بطاقة كتاب موثّقة • حقوق محفوظة',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontSize: 9.8,
                              fontWeight: FontWeight.bold,
                              color: p.gold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Icon(Icons.chevron_left_rounded, color: p.inkMuted, size: 20),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // TAB 4: AUTHORS & ORTHODOX CHURCH CENTERS DIRECTORY (24 AUTHORS • 6 CENTERS)
  // ===========================================================================
  Widget _buildAuthorsAndCentersTab(AppPalette p) {
    // If an author or church center is selected, display their complete collection!
    if (_selectedAuthorFilter != null || _selectedPublisherFilter != null) {
      final isCenter = _selectedPublisherFilter != null;
      final headerTitle = isCenter ? _selectedPublisherFilter! : _selectedAuthorFilter!;
      final matches = _onlineBooks.where((b) {
        if (isCenter) {
          return b.publisher == _selectedPublisherFilter;
        }
        return b.author == _selectedAuthorFilter;
      }).toList();

      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 740),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [Color(0xFF142346), Color(0xFF0C152B)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFFEAC774).withValues(alpha: 0.6),
                    ),
                  ),
                  child: Row(
                    children: [
                      IconButton.filledTonal(
                        tooltip: 'العودة للدليل',
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.12),
                          foregroundColor: const Color(0xFFEAC774),
                        ),
                        onPressed: () => setState(() {
                          _selectedAuthorFilter = null;
                          _selectedPublisherFilter = null;
                        }),
                        icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              headerTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.amiri(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFFFFFAF0),
                              ),
                            ),
                            Text(
                              '${matches.length} كتاباً ومرجعاً مع احترام كامل لحقوق النشر',
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                color: const Color(0xFFF3D591),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: matches.isEmpty
                    ? Center(
                        child: Text(
                          'لا توجد كتب مسجلة لهذا التصنيف حالياً.',
                          style: GoogleFonts.cairo(color: p.inkMuted, fontSize: 13),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 116),
                        itemCount: matches.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, idx) => _buildOnlineBookCard(
                          p,
                          matches[idx],
                          _clothSpineColors[idx % _clothSpineColors.length],
                        ),
                      ),
              ),
            ],
          ),
        ),
      );
    }

    final q = _directoryQuery.trim();
    final filteredCenters = _churchCenters
        .where((c) => q.isEmpty || c.name.contains(q) || c.subtitle.contains(q))
        .toList();
    final filteredAuthors = _featuredAuthors
        .where((a) => q.isEmpty || a.name.contains(q) || a.role.contains(q))
        .toList();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 740),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 116),
          children: [
            SacredSectionBanner(
              imageAsset: 'assets/images/banner_orthodox_library.jpg',
              title: 'أعلام الكنيسة والمراكز الأرثوذكسية',
              subtitle:
                  '٢٤ مؤلفاً وأباً كنسياً • ٦ مراكز وإصدارات كنسية معتمدة • ${_onlineBooks.length} كتاباً مع حفظ حقوق النشر',
              badge: 'المكتبة الشاملة',
              height: 134,
              margin: const EdgeInsets.only(bottom: 12),
            ),

            // Copyright Notice Pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: p.sage.withValues(alpha: p.isDark ? 0.16 : 0.08),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: p.sage.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  Icon(Icons.verified_user_outlined, size: 17, color: p.sage),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'تُحفظ حقوق النشر للمؤلفين والمراكز الكنسية؛ نتيح القراءة الحرة للمصادر المفتوحة ودليل دراسة وروابط رسمية للإصدارات المحفوظة.',
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        color: p.inkSecondary,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Search Authors or Church Centers
            TextField(
              onChanged: (v) => setState(() => _directoryQuery = v),
              style: GoogleFonts.cairo(color: p.ink, fontSize: 13.5),
              decoration: const InputDecoration(
                hintText: 'ابحث باسم المؤلف أو المركز (باناريون، المركز الآبائي، متى المسكين...)',
                prefixIcon: Icon(Icons.search_rounded, size: 20),
              ),
            ),
            const SizedBox(height: 16),

            // Section 1: Church Centers & Publishers
            if (filteredCenters.isNotEmpty) ...[
              Row(
                children: [
                  CopticCross(size: 14, color: p.gold),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'المراكز والمؤسسات الكنسية (${filteredCenters.length})',
                      style: GoogleFonts.amiri(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.38,
                ),
                itemCount: filteredCenters.length,
                itemBuilder: (_, idx) {
                  final center = filteredCenters[idx];
                  final count = _onlineBooks
                      .where((b) => b.publisher == center.name)
                      .length;
                  return PressScale(
                    scale: 0.97,
                    onTap: () =>
                        setState(() => _selectedPublisherFilter = center.name),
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
                            center.imageAsset,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                Container(color: const Color(0xFF142346)),
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  const Color(0xFF0E1B3A).withValues(alpha: 0.58),
                                  const Color(0xFF081022).withValues(alpha: 0.94),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(11),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const CopticCross(
                                      size: 14,
                                      color: Color(0xFFEAC774),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEAC774)
                                            .withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '$count كتاب',
                                        style: GoogleFonts.cairo(
                                          fontSize: 9.8,
                                          fontWeight: FontWeight.bold,
                                          color: const Color(0xFFF3D591),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                Text(
                                  center.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.amiri(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  center.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.cairo(
                                    fontSize: 9.6,
                                    color: const Color(0xFFD5DFEE),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
            ],

            // Section 2: Featured Authors & Church Fathers (24!)
            if (filteredAuthors.isNotEmpty) ...[
              Row(
                children: [
                  CopticCross(size: 14, color: p.gold),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'الشخصيات والمؤلفون وآباء الكنيسة (${filteredAuthors.length})',
                      style: GoogleFonts.amiri(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.26,
                ),
                itemCount: filteredAuthors.length,
                itemBuilder: (_, idx) {
                  final author = filteredAuthors[idx];
                  final count = _onlineBooks
                      .where((b) => b.author == author.name)
                      .length;
                  final accentCloth =
                      _clothSpineColors[idx % _clothSpineColors.length];

                  return PressScale(
                    scale: 0.97,
                    onTap: () =>
                        setState(() => _selectedAuthorFilter = author.name),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: p.goldBorder.withValues(alpha: 0.8)),
                        boxShadow: p.isDark
                            ? null
                            : [
                                BoxShadow(
                                  color: p.shadow,
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: accentCloth,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0xFFEAC774)
                                        .withValues(alpha: 0.65),
                                  ),
                                ),
                                child: const Center(
                                  child: CopticCross(
                                    size: 16,
                                    color: Color(0xFFEAC774),
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: p.goldSoft,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '$count كتاب',
                                  style: GoogleFonts.cairo(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: p.gold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            author.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.amiri(
                              fontSize: 16.5,
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            author.role,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontSize: 9.8,
                              color: p.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFilterPill(AppPalette p, String label, bool active, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(
        label,
        style: GoogleFonts.cairo(
          fontSize: 11.5,
          fontWeight: active ? FontWeight.bold : FontWeight.w500,
          color: active ? p.onAccent : p.ink,
        ),
      ),
      selected: active,
      selectedColor: p.accent,
      backgroundColor: p.surface,
      showCheckmark: false,
      side: BorderSide(color: active ? p.accent : p.border),
      onSelected: (_) => onTap(),
    );
  }
}
