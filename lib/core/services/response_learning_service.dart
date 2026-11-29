import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/hymn_model.dart';

/// Metadata linking an authorized liturgical response from `assets/data/hymns.json`
/// to its exact position inside the Divine Liturgy (`assets/data/liturgies.json`).
class ResponseLesson {
  final Hymn hymn;
  final String liturgyId;
  final int liturgySectionIndex;
  final String liturgySectionTitle;
  final bool hasReviewedPerLineTimestamps;

  const ResponseLesson({
    required this.hymn,
    required this.liturgyId,
    required this.liturgySectionIndex,
    required this.liturgySectionTitle,
    required this.hasReviewedPerLineTimestamps,
  });

  List<HymnVerse> get sentences => hymn.verses;
}

/// Manages «اتعلّم المرد معايا» using ONLY authorized verbatim texts & recordings
/// bundled in `assets/data/hymns.json` (NEVER generates Coptic pronunciation or liturgical text).
class ResponseLearningService {
  static final ResponseLearningService _instance = ResponseLearningService._internal();
  factory ResponseLearningService() => _instance;
  ResponseLearningService._internal();

  static const String primaryResponseId = 'departed-litany-response';
  static const String _progressPrefix = 'learn_response_progress_v1_';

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
    // Uniform identical 16000ms blocks across all lines are auto-generated placeholders, not reviewed timestamps!
    if (durations.length == 1 && durations.first == 16000) {
      return false;
    }
    return false; // Require explicit church review metadata (`timestamps_reviewed: true`) before slicing!
  }

  /// Loads the primary complete liturgical response verbatim from `assets/data/hymns.json`.
  Future<ResponseLesson?> loadPrimaryLesson({String? overrideAssetJson}) async {
    try {
      final raw = overrideAssetJson ?? await rootBundle.loadString('assets/data/hymns.json');
      final list = jsonDecode(raw) as List<dynamic>;
      Map<String, dynamic>? match;
      for (final item in list) {
        final m = item as Map<String, dynamic>;
        if (m['id'] == primaryResponseId) {
          match = m;
          break;
        }
      }
      if (match == null) return null;

      final hymn = Hymn.fromJson(match);
      final reviewed = detectReviewedLineTimestamps(
        hymn.verses,
        explicitReviewedFlag: match['timestamps_reviewed'] == true,
      );

      return ResponseLesson(
        hymn: hymn,
        liturgyId: 'liturgy_basil',
        liturgySectionIndex: 7,
        liturgySectionTitle: '٨. السبع أواشي الصغار ومجمع الآباء القديسين والترحيم',
        hasReviewedPerLineTimestamps: reviewed,
      );
    } catch (_) {
      return null;
    }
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
