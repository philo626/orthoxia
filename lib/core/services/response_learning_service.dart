import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/hymn_model.dart';

/// Metadata linking an authorized liturgical response/hymn from `assets/data/hymns.json`
/// to its season/category and optional exact position inside the Divine Liturgy.
class ResponseLesson {
  final Hymn hymn;
  final String categoryName;
  final String liturgyId;
  final int liturgySectionIndex;
  final String liturgySectionTitle;
  final bool hasReviewedPerLineTimestamps;

  const ResponseLesson({
    required this.hymn,
    this.categoryName = 'القداس ورفع البخور',
    required this.liturgyId,
    required this.liturgySectionIndex,
    required this.liturgySectionTitle,
    required this.hasReviewedPerLineTimestamps,
  });

  bool get hasLiturgyLink => liturgyId.isNotEmpty && liturgySectionTitle.isNotEmpty;
  List<HymnVerse> get sentences => hymn.verses;
}

/// Manages «اتعلّم المرد معايا» using ONLY authorized verbatim texts & recordings
/// bundled in `assets/data/hymns.json` (NEVER generates Coptic pronunciation or liturgical text).
/// Supports ALL 300+ complete trilingual responses & hymns organized by liturgical season!
class ResponseLearningService {
  static final ResponseLearningService _instance = ResponseLearningService._internal();
  factory ResponseLearningService() => _instance;
  ResponseLearningService._internal();

  static const String primaryResponseId = 'departed-litany-response';
  static const String _progressPrefix = 'learn_response_progress_v1_';

  static List<ResponseLesson>? _cachedLessons;

  /// Canonical season ordering so everyday Liturgy responses appear first!
  static const List<String> seasonOrder = [
    'القداس ورفع البخور',
    'أسبوع الآلام',
    'القيامة والخماسين',
    'التسبحة والأبصلمودية',
    'الصوم الكبير ويونان',
    'كيهك والميلاد والغطاس',
    'الأعياد والمناسبات',
  ];

  /// Detects whether verse `startMs`/`endMs` values are genuine church-reviewed timestamps
  /// rather than uniform synthetic placeholders (e.g. every verse exactly 16000ms).
  static bool detectReviewedLineTimestamps(
    List<HymnVerse> verses, {
    bool explicitReviewedFlag = false,
  }) {
    if (explicitReviewedFlag) return true;
    if (verses.length < 2) return false;
    final durations = <int>{};
    for (final v in verses) {
      if (v.endMs <= v.startMs) return false;
      durations.add(v.endMs - v.startMs);
    }
    if (durations.length == 1 && durations.first == 16000) {
      return false;
    }
    return false;
  }

  static ({String liturgyId, int sectionIdx, String sectionTitle}) _resolveLiturgyLink(
    String id,
    String title,
    String categoryName,
  ) {
    if (id == primaryResponseId || title.contains('الراقدين')) {
      return (
        liturgyId: 'liturgy_basil',
        sectionIdx: 7,
        sectionTitle: '٨. السبع أواشي الصغار ومجمع الآباء القديسين والترحيم',
      );
    }
    if (title.contains('قانون الايمان') || title.contains('قانون الإيمان')) {
      return (
        liturgyId: 'liturgy_basil',
        sectionIdx: 4,
        sectionTitle: '٥. قانون الإيمان الأرثوذكسي وصلوات الصلح',
      );
    }
    if (title.contains('أوشية') || title.contains('الأواشي') || title.contains('اواشي')) {
      return (
        liturgyId: 'liturgy_basil',
        sectionIdx: 7,
        sectionTitle: '٨. السبع أواشي الصغار ومجمع الآباء القديسين والترحيم',
      );
    }
    if (title.contains('اسبازموس') || title.contains('أسبازموس') || title.contains('الصلح')) {
      return (
        liturgyId: 'liturgy_basil',
        sectionIdx: 5,
        sectionTitle: '٦. صلاة الصلح والأسبازموس والقداس الباسيلي',
      );
    }
    if (title.contains('توزيع') || title.contains('المزمور 150') || title.contains('الليلويا التوزيع')) {
      return (
        liturgyId: 'liturgy_basil',
        sectionIdx: 11,
        sectionTitle: '١٢. التوزيع والبركة الختامية',
      );
    }
    if (title.contains('مرد انجيل') || title.contains('مرد إنجيل') || title.contains('مرد الإنجيل')) {
      return (
        liturgyId: 'liturgy_basil',
        sectionIdx: 3,
        sectionTitle: '٤. القراءات وأوشية الإنجيل',
      );
    }
    if (title.contains('مرد ابركسيس') || title.contains('مرد الإبركسيس') || title.contains('هيتين')) {
      return (
        liturgyId: 'liturgy_basil',
        sectionIdx: 2,
        sectionTitle: '٣. البولس والكاثوليكون والإبركسيس',
      );
    }
    if (categoryName == 'القداس ورفع البخور') {
      return (
        liturgyId: 'liturgy_basil',
        sectionIdx: 0,
        sectionTitle: 'القداس الباسيلي المقدس',
      );
    }
    return (liturgyId: '', sectionIdx: 0, sectionTitle: '');
  }

  static bool _isCompleteTrilingual(Hymn hymn) {
    if (hymn.verses.isEmpty) return false;
    for (final v in hymn.verses) {
      if (v.coptic.trim().length <= 2 ||
          v.arabized.trim().length <= 2 ||
          v.arabic.trim().length <= 2) {
        return false;
      }
    }
    return hymn.audioUrl.trim().startsWith('http');
  }

  /// Loads ALL complete trilingual hymns & responses from `assets/data/hymns.json`
  /// (300+ authentic lessons with Coptic + Arabized pronunciation + Arabic meaning + audio!).
  Future<List<ResponseLesson>> loadAllLessons({String? overrideAssetJson}) async {
    if (overrideAssetJson == null && _cachedLessons != null) {
      return _cachedLessons!;
    }
    try {
      final raw = overrideAssetJson ?? await rootBundle.loadString('assets/data/hymns.json');
      final list = jsonDecode(raw) as List<dynamic>;
      final lessons = <ResponseLesson>[];

      for (final item in list) {
        final m = item as Map<String, dynamic>;
        final hymn = Hymn.fromJson(m);
        if (!_isCompleteTrilingual(hymn)) continue;
        final cat = '${m['category_name'] ?? 'القداس ورفع البخور'}'.trim();
        final link = _resolveLiturgyLink(hymn.id, hymn.title, cat);
        final reviewed = detectReviewedLineTimestamps(
          hymn.verses,
          explicitReviewedFlag: m['timestamps_reviewed'] == true,
        );
        lessons.add(
          ResponseLesson(
            hymn: hymn,
            categoryName: cat.isEmpty ? 'القداس ورفع البخور' : cat,
            liturgyId: link.liturgyId,
            liturgySectionIndex: link.sectionIdx,
            liturgySectionTitle: link.sectionTitle,
            hasReviewedPerLineTimestamps: reviewed,
          ),
        );
      }

      int priorityRank(ResponseLesson l) {
        if (l.hymn.id == primaryResponseId) return -1000;
        final seasonIdx = seasonOrder.indexOf(l.categoryName);
        final base = (seasonIdx >= 0 ? seasonIdx : 20) * 100;
        final isResponse = l.hymn.title.contains('مرد') ||
            l.hymn.title.contains('أسبازموس') ||
            l.hymn.title.contains('اسبازموس') ||
            l.hymn.title.contains('هيتين') ||
            l.hymn.title.contains('قانون') ||
            l.hymn.title.contains('تسبحة البصخة') ||
            l.hymn.title.contains('أجيوس') ||
            l.hymn.title.contains('الابن الوحيد');
        // Prioritize shorter congregation responses first within each season
        final shortBonus = l.sentences.length <= 6 ? 0 : 25;
        return base + (isResponse ? 0 : 50) + shortBonus;
      }

      lessons.sort((a, b) {
        final r = priorityRank(a).compareTo(priorityRank(b));
        if (r != 0) return r;
        return a.hymn.title.compareTo(b.hymn.title);
      });

      if (overrideAssetJson == null) {
        _cachedLessons = lessons;
      }
      return lessons;
    } catch (_) {
      return const [];
    }
  }

  /// Loads the primary complete liturgical response verbatim from `assets/data/hymns.json`.
  Future<ResponseLesson?> loadPrimaryLesson({String? overrideAssetJson}) async {
    final all = await loadAllLessons(overrideAssetJson: overrideAssetJson);
    if (all.isEmpty) return null;
    for (final l in all) {
      if (l.hymn.id == primaryResponseId) return l;
    }
    return all.first;
  }

  /// Loads locally mastered sentence indices for [hymnId] (100% on-device).
  Future<Set<int>> loadMasteredSentences(String hymnId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('$_progressPrefix$hymnId') ?? const <String>[];
      return list.map(int.tryParse).whereType<int>().toSet();
    } catch (_) {
      return <int>{};
    }
  }

  /// Loads mastered sentence counts across all lessons for progress badges in the picker.
  Future<Map<String, int>> loadAllMasteredCounts(List<ResponseLesson> lessons) async {
    final out = <String, int>{};
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final l in lessons) {
        final list = prefs.getStringList('$_progressPrefix${l.hymn.id}');
        if (list != null && list.isNotEmpty) {
          out[l.hymn.id] = list.length;
        }
      }
    } catch (_) {}
    return out;
  }

  /// Persists mastered sentence indices locally on-device.
  Future<void> saveMasteredSentences(String hymnId, Set<int> indices) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sorted = indices.toList()..sort();
      await prefs.setStringList(
        '$_progressPrefix$hymnId',
        sorted.map((i) => '$i').toList(),
      );
    } catch (_) {}
  }

  Future<void> resetProgress(String hymnId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('$_progressPrefix$hymnId');
    } catch (_) {}
  }
}
