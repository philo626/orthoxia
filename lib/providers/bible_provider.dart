import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/bible_model.dart';

class BibleProvider extends ChangeNotifier {
  bool _disposed = false;
  List<BibleBook> _allBooks = [];

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }
  bool _isLoading = false;
  String _searchQuery = '';
  List<BibleSearchResult> _searchResults = [];
  String _selectedTestament = 'ALL'; // 'ALL', 'OLD', 'NEW'
  
  // Currently active book and chapter in reader
  BibleBook? _currentBook;
  int _currentChapter = 1; // 1-indexed

  List<BibleBook> get allBooks => _allBooks;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  List<BibleSearchResult> get searchResults => _searchResults;
  String get selectedTestament => _selectedTestament;
  BibleBook? get currentBook => _currentBook;
  int get currentChapter => _currentChapter;

  List<BibleBook> get oldTestamentBooks =>
      _allBooks.where((b) => b.testament == 'OLD').toList();

  List<BibleBook> get newTestamentBooks =>
      _allBooks.where((b) => b.testament == 'NEW').toList();

  List<BibleBook> get filteredBooks {
    List<BibleBook> list;
    if (_selectedTestament == 'OLD') {
      list = oldTestamentBooks;
    } else if (_selectedTestament == 'NEW') {
      list = newTestamentBooks;
    } else {
      list = _allBooks;
    }

    if (_searchQuery.trim().isEmpty) {
      return list;
    }
    final q = normalizeArabic(_searchQuery.trim());
    return list.where((b) => normalizeArabic(b.name).contains(q)).toList();
  }

  static final RegExp _tashkeelRegex = RegExp(r'[\u064B-\u065F\u0670\u0640]');

  /// Strips Arabic diacritics (تشكيل) and normalizes Alef/Ta-Marbuta/Ya for instant search.
  static String normalizeArabic(String input) {
    return input
        .replaceAll(_tashkeelRegex, '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .toLowerCase();
  }

  Future<void> loadBible() async {
    if (_allBooks.isNotEmpty) return;
    _isLoading = true;
    _safeNotify();

    try {
      final bd = await rootBundle.load('assets/data/bible.json');
      final jsonString = utf8.decode(
        bd.buffer.asUint8List(bd.offsetInBytes, bd.lengthInBytes),
        allowMalformed: true,
      );
      if (_disposed) return;
      final List<dynamic> data = json.decode(jsonString);
      
      _allBooks = [];
      for (int i = 0; i < data.length; i++) {
        _allBooks.add(BibleBook.fromJson(data[i], i));
      }

      if (_allBooks.isNotEmpty && _currentBook == null) {
        // Default to Gospel of Matthew (New Testament) or Genesis
        _currentBook = _allBooks.firstWhere(
          (b) => b.abbrev == 'mt' || b.name.contains('متى'),
          orElse: () => _allBooks.first,
        );
        _currentChapter = 1;
      }
    } catch (e) {
      debugPrint('Error loading Bible: $e');
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  void setTestament(String testament) {
    _selectedTestament = testament;
    if (_searchQuery.trim().length >= 2) {
      searchVerses(_searchQuery);
      return;
    }
    notifyListeners();
  }

  void setCurrentBookAndChapter(BibleBook book, int chapter) {
    _currentBook = book;
    _currentChapter = chapter.clamp(1, book.chaptersCount);
    notifyListeners();
  }

  void nextChapter() {
    if (_currentBook == null) return;
    if (_currentChapter < _currentBook!.chaptersCount) {
      _currentChapter++;
      notifyListeners();
    } else {
      // Go to next book
      final nextIndex = _currentBook!.index + 1;
      if (nextIndex < _allBooks.length) {
        _currentBook = _allBooks[nextIndex];
        _currentChapter = 1;
        notifyListeners();
      }
    }
  }

  void previousChapter() {
    if (_currentBook == null) return;
    if (_currentChapter > 1) {
      _currentChapter--;
      notifyListeners();
    } else {
      // Go to previous book last chapter
      final prevIndex = _currentBook!.index - 1;
      if (prevIndex >= 0) {
        _currentBook = _allBooks[prevIndex];
        _currentChapter = _currentBook!.chaptersCount;
        notifyListeners();
      }
    }
  }

  void searchVerses(String query) {
    _searchQuery = query;
    if (query.trim().length < 2) {
      _searchResults = [];
      notifyListeners();
      return;
    }

    final q = normalizeArabic(query.trim());
    final results = <BibleSearchResult>[];

    final booksToSearch = _selectedTestament == 'OLD'
        ? oldTestamentBooks
        : (_selectedTestament == 'NEW' ? newTestamentBooks : _allBooks);

    // Diacritic-free instant search across all 35,470 vocalized Arabic verses
    for (final book in booksToSearch) {
      for (int chIdx = 0; chIdx < book.chapters.length; chIdx++) {
        final chapter = book.chapters[chIdx];
        for (int vIdx = 0; vIdx < chapter.length; vIdx++) {
          final verse = chapter[vIdx];
          if (normalizeArabic(verse).contains(q)) {
            results.add(
              BibleSearchResult(
                book: book,
                chapterNumber: chIdx + 1,
                verseNumber: vIdx + 1,
                verseText: verse,
              ),
            );
            if (results.length >= 150) break;
          }
        }
        if (results.length >= 150) break;
      }
      if (results.length >= 150) break;
    }

    _searchResults = results;
    notifyListeners();
  }

  void clearSearch() {
    _searchQuery = '';
    _searchResults = [];
    notifyListeners();
  }
}
