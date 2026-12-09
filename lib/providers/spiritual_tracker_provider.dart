import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/services/home_widget_sync_service.dart';
import '../core/services/notification_service.dart';
import '../core/services/storage_service.dart';
import '../models/spiritual_tracker_model.dart';

class DailyEncouragementMessage {
  final String title;
  final String body;
  final String verse;
  final String reference;

  const DailyEncouragementMessage({
    required this.title,
    required this.body,
    required this.verse,
    required this.reference,
  });
}

/// Customizable, zero-guilt personal daily spiritual rule («قانوني اليومي»).
/// Defaults to just «باكر + النوم + قراءة الإنجيل» so any user can succeed peacefully,
/// or customize down to just 1–2 prayers («بداية هادية») or expand to all 7 hours!
class SpiritualRule {
  final List<String> agpeyaHourIds;
  final bool trackBible;
  final bool trackHeartPrayer;
  final bool trackFasting;
  final bool trackCommunion;
  final bool trackCharity;
  final bool trackMetanoias;

  const SpiritualRule({
    this.agpeyaHourIds = const ['prime', 'compline'],
    this.trackBible = true,
    this.trackHeartPrayer = false,
    this.trackFasting = false,
    this.trackCommunion = false,
    this.trackCharity = false,
    this.trackMetanoias = false,
  });

  static const SpiritualRule gentleStart = SpiritualRule(
    agpeyaHourIds: ['prime', 'compline'],
    trackBible: false,
  );

  static const SpiritualRule balancedDaily = SpiritualRule(
    agpeyaHourIds: ['prime', 'compline'],
    trackBible: true,
  );

  static const SpiritualRule deepAgpeya = SpiritualRule(
    agpeyaHourIds: ['prime', 'terce', 'sext', 'vespers', 'compline'],
    trackBible: true,
    trackHeartPrayer: true,
  );

  static const SpiritualRule fastingSeason = SpiritualRule(
    agpeyaHourIds: ['prime', 'compline'],
    trackBible: true,
    trackFasting: true,
    trackMetanoias: true,
  );

  SpiritualRule copyWith({
    List<String>? agpeyaHourIds,
    bool? trackBible,
    bool? trackHeartPrayer,
    bool? trackFasting,
    bool? trackCommunion,
    bool? trackCharity,
    bool? trackMetanoias,
  }) {
    return SpiritualRule(
      agpeyaHourIds: agpeyaHourIds ?? this.agpeyaHourIds,
      trackBible: trackBible ?? this.trackBible,
      trackHeartPrayer: trackHeartPrayer ?? this.trackHeartPrayer,
      trackFasting: trackFasting ?? this.trackFasting,
      trackCommunion: trackCommunion ?? this.trackCommunion,
      trackCharity: trackCharity ?? this.trackCharity,
      trackMetanoias: trackMetanoias ?? this.trackMetanoias,
    );
  }

  Map<String, dynamic> toJson() => {
        'agpeyaHourIds': agpeyaHourIds,
        'trackBible': trackBible,
        'trackHeartPrayer': trackHeartPrayer,
        'trackFasting': trackFasting,
        'trackCommunion': trackCommunion,
        'trackCharity': trackCharity,
        'trackMetanoias': trackMetanoias,
      };

  factory SpiritualRule.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const SpiritualRule();
    final rawHours = (json['agpeyaHourIds'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        const ['prime', 'compline'];
    return SpiritualRule(
      agpeyaHourIds: rawHours,
      trackBible: json['trackBible'] as bool? ?? true,
      trackHeartPrayer: json['trackHeartPrayer'] as bool? ?? false,
      trackFasting: json['trackFasting'] as bool? ?? false,
      trackCommunion: json['trackCommunion'] as bool? ?? false,
      trackCharity: json['trackCharity'] as bool? ?? false,
      trackMetanoias: json['trackMetanoias'] as bool? ?? false,
    );
  }
}

class SpiritualMonthlySummary {
  final int activeDays;
  final int totalAgpeyaPrayers;
  final int totalBibleChapters;
  final int totalPrayerMinutes;
  final int communionDays;
  final int fastingDays;
  final int charityDays;
  final int reflectionsCount;
  final int answeredPrayersCount;
  final String dominantMood;

  const SpiritualMonthlySummary({
    required this.activeDays,
    required this.totalAgpeyaPrayers,
    required this.totalBibleChapters,
    required this.totalPrayerMinutes,
    required this.communionDays,
    required this.fastingDays,
    required this.charityDays,
    required this.reflectionsCount,
    required this.answeredPrayersCount,
    required this.dominantMood,
  });
}

class SpiritualTrackerProvider with ChangeNotifier {
  final StorageService _storage = StorageService();

  List<SpiritualLog> _logs = [];
  List<PersonalPrayerRequest> _prayerRequests = [];
  List<ConscienceQuestion> _conscienceQuestions = [];
  SpiritualRule _rule = const SpiritualRule();
  bool _isConscienceLocked = false;

  List<SpiritualLog> get logs => _logs;
  List<PersonalPrayerRequest> get prayerRequests => _prayerRequests;
  List<PersonalPrayerRequest> get activePrayerRequests =>
      _prayerRequests.where((p) => !p.isAnswered).toList();
  List<PersonalPrayerRequest> get answeredPrayerRequests =>
      _prayerRequests.where((p) => p.isAnswered).toList();
  List<ConscienceQuestion> get conscienceQuestions => _conscienceQuestions;
  SpiritualRule get spiritualRule => _rule;
  bool get isConscienceLocked => _isConscienceLocked;

  SpiritualTrackerProvider() {
    _loadData();
  }

  void _loadData() {
    _logs = _storage.getSpiritualLogs();
    _prayerRequests = _storage.getPersonalPrayerRequests();
    _conscienceQuestions = _storage.getConscienceQuestions();
    _rule = SpiritualRule.fromJson(_storage.getSpiritualRuleJson());
    _syncWidget();
    notifyListeners();
  }

  String get todayIso => DateFormat('yyyy-MM-dd').format(DateTime.now());

  SpiritualLog logForDate(String isoDate) {
    final index = _logs.indexWhere((l) => l.date == isoDate);
    if (index != -1) {
      return _logs[index];
    }
    final newLog = SpiritualLog(date: isoDate);
    _logs.add(newLog);
    _storage.saveSpiritualLogs(_logs);
    return newLog;
  }

  /// Counts how many items in the user's OWN chosen daily rule are completed for a specific log.
  int ruleCompletedCountForLog(SpiritualLog t) {
    int done = 0;
    for (final id in _rule.agpeyaHourIds) {
      if (t.completedAgpeyaHourIds.contains(id)) done++;
    }
    if (_rule.trackBible && t.bibleChaptersRead > 0) done++;
    if (_rule.trackHeartPrayer && t.personalPrayerMinutes > 0) done++;
    if (_rule.trackFasting && t.keptFasting) done++;
    if (_rule.trackCommunion && t.tookCommunion) done++;
    if (_rule.trackCharity && t.actsOfCharity) done++;
    if (_rule.trackMetanoias && t.metanoiasCount > 0) done++;
    if (_rule.agpeyaHourIds.isEmpty &&
        !_rule.trackBible &&
        !_rule.trackHeartPrayer &&
        !_rule.trackFasting &&
        !_rule.trackCommunion &&
        !_rule.trackCharity &&
        !_rule.trackMetanoias) {
      return t.hasAnyActivity ? 1 : 0;
    }
    return done;
  }

  double progressScoreForLog(SpiritualLog t) {
    final total = todayRuleTotalCount;
    final done = ruleCompletedCountForLog(t);
    return (done / total).clamp(0.0, 1.0);
  }

  Future<void> updateSpiritualRule(SpiritualRule next) async {
    _rule = next;
    await _storage.saveSpiritualRuleJson(_rule.toJson());
    notifyListeners();
  }

  Future<void> toggleRuleAgpeyaHour(String hourId) async {
    final current = List<String>.from(_rule.agpeyaHourIds);
    if (current.contains(hourId)) {
      current.remove(hourId);
    } else {
      current.add(hourId);
    }
    await updateSpiritualRule(_rule.copyWith(agpeyaHourIds: current));
  }

  /// Counts how many items in the user's OWN chosen daily rule are active.
  int get todayRuleTotalCount {
    int total = _rule.agpeyaHourIds.length;
    if (_rule.trackBible) total++;
    if (_rule.trackHeartPrayer) total++;
    if (_rule.trackFasting) total++;
    if (_rule.trackCommunion) total++;
    if (_rule.trackCharity) total++;
    if (_rule.trackMetanoias) total++;
    return total == 0 ? 1 : total;
  }

  /// Counts how many items in the user's OWN chosen daily rule are completed today.
  int get todayRuleCompletedCount {
    final t = todayLog;
    int done = 0;
    for (final id in _rule.agpeyaHourIds) {
      if (t.completedAgpeyaHourIds.contains(id)) done++;
    }
    if (_rule.trackBible && t.bibleChaptersRead > 0) done++;
    if (_rule.trackHeartPrayer && t.personalPrayerMinutes > 0) done++;
    if (_rule.trackFasting && t.keptFasting) done++;
    if (_rule.trackCommunion && t.tookCommunion) done++;
    if (_rule.trackCharity && t.actsOfCharity) done++;
    if (_rule.trackMetanoias && t.metanoiasCount > 0) done++;
    // If user cleared every rule item, any spiritual step today counts as 1/1!
    if (_rule.agpeyaHourIds.isEmpty &&
        !_rule.trackBible &&
        !_rule.trackHeartPrayer &&
        !_rule.trackFasting &&
        !_rule.trackCommunion &&
        !_rule.trackCharity &&
        !_rule.trackMetanoias) {
      final anyDone = t.agpeyaHoursCompleted > 0 ||
          t.bibleChaptersRead > 0 ||
          t.personalPrayerMinutes > 0 ||
          t.tookCommunion ||
          t.actsOfCharity ||
          t.keptFasting ||
          t.metanoiasCount > 0 ||
          t.reflectionNote.trim().isNotEmpty;
      return anyDone ? 1 : 0;
    }
    return done;
  }

  void _syncWidget() {
    final t = _logs.where((l) => l.date == DateFormat('yyyy-MM-dd').format(DateTime.now()));
    final prayedToday = t.isNotEmpty &&
        (t.first.agpeyaHoursCompleted > 0 ||
            t.first.bibleChaptersRead > 0 ||
            t.first.personalPrayerMinutes > 0 ||
            t.first.tookCommunion ||
            t.first.metanoiasCount > 0 ||
            t.first.reflectionNote.trim().isNotEmpty);
    HomeWidgetSyncService().syncToHomeWidget(
      streakDays: activeStreakDays,
      prayedToday: prayedToday,
    );
  }

  SpiritualLog get todayLog {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final index = _logs.indexWhere((l) => l.date == todayStr);
    if (index != -1) {
      return _logs[index];
    } else {
      final newLog = SpiritualLog(date: todayStr);
      _logs.add(newLog);
      _storage.saveSpiritualLogs(_logs);
      return newLog;
    }
  }

  /// Returns REAL daily logs for the last 7 calendar days (oldest -> today).
  /// Days with no recorded activity honestly return 0 (ZERO fake/hardcoded data).
  List<SpiritualLog> get last7DaysLogs {
    final now = DateTime.now();
    final map = {for (final l in _logs) l.date: l};
    return List.generate(7, (idx) {
      final day = now.subtract(Duration(days: 6 - idx));
      final key = DateFormat('yyyy-MM-dd').format(day);
      return map[key] ?? SpiritualLog(date: key);
    });
  }

  /// Returns REAL daily logs for the last 28 calendar days (oldest -> today).
  List<SpiritualLog> get last28DaysLogs {
    final now = DateTime.now();
    final map = {for (final l in _logs) l.date: l};
    return List.generate(28, (idx) {
      final day = now.subtract(Duration(days: 27 - idx));
      final key = DateFormat('yyyy-MM-dd').format(day);
      return map[key] ?? SpiritualLog(date: key);
    });
  }

  /// Returns REAL daily logs for every single calendar day (1..28/29/30/31)
  /// of the given Gregorian [year] and [month].
  List<SpiritualLog> logsForMonth(int year, int month) {
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final map = {for (final l in _logs) l.date: l};
    return List.generate(daysInMonth, (idx) {
      final day = DateTime(year, month, idx + 1);
      final key = DateFormat('yyyy-MM-dd').format(day);
      return map[key] ?? SpiritualLog(date: key);
    });
  }

  /// Gentle, honest 30-day mirror summary for pre-confession reflection (100% local).
  SpiritualMonthlySummary getLast30DaysSummary() {
    final now = DateTime.now();
    final map = {for (final l in _logs) l.date: l};
    int activeDays = 0;
    int totalAgpeya = 0;
    int totalBible = 0;
    int totalMinutes = 0;
    int communion = 0;
    int fasting = 0;
    int charity = 0;
    int reflections = 0;
    final moodCounts = <String, int>{};

    for (int i = 0; i < 30; i++) {
      final key = DateFormat('yyyy-MM-dd').format(now.subtract(Duration(days: i)));
      final log = map[key];
      if (log == null) continue;
      if (log.hasAnyActivity) activeDays++;
      totalAgpeya += log.agpeyaHoursCompleted;
      totalBible += log.bibleChaptersRead;
      totalMinutes += log.personalPrayerMinutes;
      if (log.tookCommunion) communion++;
      if (log.keptFasting) fasting++;
      if (log.actsOfCharity) charity++;
      if (log.reflectionNote.trim().isNotEmpty) reflections++;
      if (log.heartMood.trim().isNotEmpty) {
        moodCounts[log.heartMood] = (moodCounts[log.heartMood] ?? 0) + 1;
      }
    }

    String dominantMood = '';
    int maxMood = 0;
    moodCounts.forEach((k, v) {
      if (v > maxMood) {
        maxMood = v;
        dominantMood = k;
      }
    });

    return SpiritualMonthlySummary(
      activeDays: activeDays,
      totalAgpeyaPrayers: totalAgpeya,
      totalBibleChapters: totalBible,
      totalPrayerMinutes: totalMinutes,
      communionDays: communion,
      fastingDays: fasting,
      charityDays: charity,
      reflectionsCount: reflections,
      answeredPrayersCount: answeredPrayerRequests.length,
      dominantMood: dominantMood,
    );
  }

  /// Date-aware toggles so users can peacefully update today OR yesterday/last 7 days!
  void toggleAgpeyaHourForDate(String isoDate, String hourId) {
    final log = logForDate(isoDate);
    final list = log.completedAgpeyaHourIds;
    if (list.contains(hourId)) {
      list.remove(hourId);
    } else {
      list.add(hourId);
    }
    log.agpeyaHoursCompleted = list.length.clamp(0, 7);
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  void toggleBibleForDate(String isoDate) {
    final log = logForDate(isoDate);
    log.bibleChaptersRead = log.bibleChaptersRead > 0 ? 0 : 1;
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  void incrementBibleChaptersForDate(String isoDate) {
    final log = logForDate(isoDate);
    log.bibleChaptersRead += 1;
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  void decrementBibleChaptersForDate(String isoDate) {
    final log = logForDate(isoDate);
    if (log.bibleChaptersRead > 0) {
      log.bibleChaptersRead -= 1;
      _storage.saveSpiritualLogs(_logs);
      _syncWidget();
      notifyListeners();
    }
  }

  void toggleHeartPrayerForDate(String isoDate) {
    final log = logForDate(isoDate);
    log.personalPrayerMinutes = log.personalPrayerMinutes > 0 ? 0 : 5;
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  void addPersonalPrayerMinutesForDate(String isoDate, int minutes) {
    final log = logForDate(isoDate);
    final next = log.personalPrayerMinutes + minutes;
    log.personalPrayerMinutes = next < 0 ? 0 : next;
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  void toggleMetanoiasForDate(String isoDate) {
    final log = logForDate(isoDate);
    log.metanoiasCount = log.metanoiasCount > 0 ? 0 : 10;
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  void toggleCommunionForDate(String isoDate) {
    final log = logForDate(isoDate);
    log.tookCommunion = !log.tookCommunion;
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  void toggleCharityForDate(String isoDate) {
    final log = logForDate(isoDate);
    log.actsOfCharity = !log.actsOfCharity;
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  void toggleFastingForDate(String isoDate) {
    final log = logForDate(isoDate);
    log.keptFasting = !log.keptFasting;
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  void setHeartMoodForDate(String isoDate, String moodId) {
    final log = logForDate(isoDate);
    log.heartMood = log.heartMood == moodId ? '' : moodId;
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  void updateReflectionNoteForDate(String isoDate, String note) {
    final log = logForDate(isoDate);
    log.reflectionNote = note.trim();
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  // Personal Prayer Requests & Answered Prayers Vault (encrypted locally!)
  Future<void> addPrayerRequest(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    _prayerRequests.insert(
      0,
      PersonalPrayerRequest(
        id: 'pr_${DateTime.now().microsecondsSinceEpoch}',
        text: clean,
        createdDate: todayIso,
      ),
    );
    await _storage.savePersonalPrayerRequests(_prayerRequests);
    notifyListeners();
  }

  Future<void> markPrayerAnswered(String id, {String thanksgivingNote = ''}) async {
    final idx = _prayerRequests.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    _prayerRequests[idx].isAnswered = true;
    _prayerRequests[idx].answeredDate = todayIso;
    if (thanksgivingNote.trim().isNotEmpty) {
      _prayerRequests[idx].thanksgivingNote = thanksgivingNote.trim();
    }
    await _storage.savePersonalPrayerRequests(_prayerRequests);
    notifyListeners();
  }

  Future<void> reopenPrayerRequest(String id) async {
    final idx = _prayerRequests.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    _prayerRequests[idx].isAnswered = false;
    _prayerRequests[idx].answeredDate = null;
    await _storage.savePersonalPrayerRequests(_prayerRequests);
    notifyListeners();
  }

  Future<void> deletePrayerRequest(String id) async {
    _prayerRequests.removeWhere((p) => p.id == id);
    await _storage.savePersonalPrayerRequests(_prayerRequests);
    notifyListeners();
  }

  /// Recent saved personal reflections (most recent first, excluding empty notes).
  List<SpiritualLog> get recentReflections {
    final withNotes = _logs
        .where((l) => l.reflectionNote.trim().isNotEmpty)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return withNotes.take(12).toList();
  }

  /// Real consecutive active spiritual days ending today (or yesterday).
  int get activeStreakDays {
    final map = {for (final l in _logs) l.date: l};
    int streak = 0;
    final now = DateTime.now();
    for (int offset = 0; offset < 365; offset++) {
      final day = now.subtract(Duration(days: offset));
      final key = DateFormat('yyyy-MM-dd').format(day);
      final log = map[key];
      final hasActivity = log != null &&
          (log.agpeyaHoursCompleted > 0 ||
              log.bibleChaptersRead > 0 ||
              log.personalPrayerMinutes > 0 ||
              log.tookCommunion ||
              log.actsOfCharity ||
              log.keptFasting ||
              log.metanoiasCount > 0 ||
              log.reflectionNote.trim().isNotEmpty);
      if (hasActivity) {
        streak++;
      } else if (offset > 0) {
        break;
      }
    }
    return streak;
  }

  /// Gentle 0.0..1.0 daily spiritual rhythm indicator based strictly on the user's OWN chosen rule!
  /// So if the user only chose «باكر + النوم», completing those 2 reaches 100% with zero guilt!
  double get todayProgressScore {
    final total = todayRuleTotalCount;
    final done = todayRuleCompletedCount;
    return (done / total).clamp(0.0, 1.0);
  }

  /// 1-tap toggle for daily Bible reading (0 <-> 1 chapter; user can still tap + for more).
  void toggleBibleToday() {
    todayLog.bibleChaptersRead = todayLog.bibleChaptersRead > 0 ? 0 : 1;
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  /// 1-tap toggle for quiet personal prayer (0 <-> 5 mins).
  void toggleHeartPrayerToday() {
    todayLog.personalPrayerMinutes = todayLog.personalPrayerMinutes > 0 ? 0 : 5;
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  /// 1-tap toggle for Jesus Prayer / Metanoias (0 <-> 10).
  void toggleMetanoiasToday() {
    todayLog.metanoiasCount = todayLog.metanoiasCount > 0 ? 0 : 10;
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  void incrementBibleChapters() {
    todayLog.bibleChaptersRead += 1;
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  void decrementBibleChapters() {
    if (todayLog.bibleChaptersRead > 0) {
      todayLog.bibleChaptersRead -= 1;
      _storage.saveSpiritualLogs(_logs);
      _syncWidget();
      notifyListeners();
    }
  }

  void incrementAgpeyaHours() {
    if (todayLog.agpeyaHoursCompleted < 7) {
      todayLog.agpeyaHoursCompleted += 1;
      _storage.saveSpiritualLogs(_logs);
      _syncWidget();
      notifyListeners();
    }
  }

  void toggleAgpeyaHour(String hourId) {
    final list = todayLog.completedAgpeyaHourIds;
    if (list.contains(hourId)) {
      list.remove(hourId);
    } else {
      list.add(hourId);
    }
    todayLog.agpeyaHoursCompleted = list.length.clamp(0, 7);
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  void addPersonalPrayerMinutes(int minutes) {
    final next = todayLog.personalPrayerMinutes + minutes;
    todayLog.personalPrayerMinutes = next < 0 ? 0 : next;
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  void addMetanoias(int delta) {
    final next = todayLog.metanoiasCount + delta;
    todayLog.metanoiasCount = next < 0 ? 0 : next;
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  void toggleCommunion() {
    todayLog.tookCommunion = !todayLog.tookCommunion;
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  void toggleCharity() {
    todayLog.actsOfCharity = !todayLog.actsOfCharity;
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  void toggleFasting() {
    todayLog.keptFasting = !todayLog.keptFasting;
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  void updateTodayReflectionNote(String note) {
    todayLog.reflectionNote = note.trim();
    _storage.saveSpiritualLogs(_logs);
    _syncWidget();
    notifyListeners();
  }

  // Conscience methods
  void toggleQuestion(String id) {
    final idx = _conscienceQuestions.indexWhere((q) => q.id == id);
    if (idx != -1) {
      _conscienceQuestions[idx].isChecked =
          !_conscienceQuestions[idx].isChecked;
      _storage.saveConscienceQuestions(_conscienceQuestions);
      notifyListeners();
    }
  }

  void updateQuestionNote(String id, String note) {
    final idx = _conscienceQuestions.indexWhere((q) => q.id == id);
    if (idx != -1) {
      _conscienceQuestions[idx].personalNote = note;
      _storage.saveConscienceQuestions(_conscienceQuestions);
      notifyListeners();
    }
  }

  void clearConscienceNotes() {
    for (var q in _conscienceQuestions) {
      q.isChecked = false;
      q.personalNote = '';
    }
    _storage.clearConscienceNotes();
    notifyListeners();
  }

  void toggleLockConscience(bool locked) {
    _isConscienceLocked = locked;
    notifyListeners();
  }

  static const List<({String title, String body})> _dailyEncouragements = [
    (
      title: 'ربنا فرحان بخطوتك البسيطة',
      body: 'مش مهم تصلي كتير أو تحس بمشاعر كبيرة.. المهم إن قلبك اختار يقف قدام ربنا النهاردة حتى لو ٥ دقايق بصدق.',
    ),
    (
      title: 'كل يوم بداية جديدة مع النعمة',
      body: 'لو قصّرت إمبارح أو اتشغلت، ارمِ اللوم وراك وابدأ دلوقتي بهدوء. مراحم ربنا جديدة في كل صباح.',
    ),
    (
      title: 'أنت مش ماشي لوحدك',
      body: 'في وسط ضغط الشغل والدراسة والتفاصيل، افتكر إن الراعي الصالح ماشي جنبك وشايل معاك كل تقِل.',
    ),
    (
      title: 'قوة الصلاة السهمية',
      body: 'كلمة قصيرة من قلبك وسط الزحمة: «يا ربي يسوع المسيح أعنّي» بتحوّل يومك كله لمذبح صلاة.',
    ),
    (
      title: 'الشكر بيفتح أبواب السما',
      body: 'جرّب تكتب النهاردة حاجة واحدة بس تشكر ربنا عليها في نوتتك.. الشكر بيملأ القلب سلام فوري.',
    ),
    (
      title: 'هدوء القلب وسط العاصفة',
      body: 'المسيح اللي انتهر الريح والبحر قاعد معاك في نفس المركب — مفيش موجة أعلى من كلمته.',
    ),
    (
      title: 'القديسون كانوا زينا تماماً',
      body: 'كل قديس وقع وقام وتعب وجاهد.. الفرق الوحيد إنه ما يئسش من رحمة ربنا. كمّل أنت كمان بسلام.',
    ),
    (
      title: 'كلمة واحدة من الإنجيل تكفي',
      body: 'أصحاح صغير بتأمل هادي أحسن من صفحات كتير بسرعة. اسمح لآية واحدة النهاردة تسندك طول اليوم.',
    ),
    (
      title: 'محبة ربنا مش مشروطة',
      body: 'ربنا مش مستني تبقى كامل عشان يحبك؛ هو بيحبك دلوقتي وبنعمته بيكمّل ضعفنا شوية بشوية.',
    ),
    (
      title: 'دقائقك مع الله لا تضيع أبداً',
      body: 'كل دقيقة بتديها لربنا في الصلاة أو القراءة بيردها لك بركة ووضوح وسلام في باقي يومك.',
    ),
    (
      title: 'سلامك أغلى من أي قلق',
      body: 'الحاجات اللي شاغلة بالك النهاردة حطها في إيد ربنا بالصلاة، ونام بقلب مطمئن إن له تدبير أحلى.',
    ),
    (
      title: 'ازرع محبة تحصد فرحاً',
      body: 'ابتسامة، كلمة تشجيع لحد تعبان، أو مسامحة في سرك — دي صلوات عملية بتفرّح قلب المسيح جداً.',
    ),
    (
      title: 'المواظبة الهادئة تغلب الحماس المؤقت',
      body: 'قانون صغير ثابت كل يوم أحسن بكتير من قانون كبير تقف بعده.. ربنا بيحب الأمانة في القليل.',
    ),
    (
      title: 'قلب متواضع يسكن فيه الله',
      body: 'لما تعترف بضعفك قدام ربنا وتقوله «من غيرك ما أقدرش»، ساعتها نعمته تشتغل فيك بقوة عجيبة.',
    ),
    (
      title: 'الرجاء لا يخزي أبداً',
      body: 'مهما طال انتظارك لاستجابة صلاة معينة، ثق إن ربنا سامعك وبيختارلك الوقت والأسلوب الأفضل لخيرك.',
    ),
    (
      title: 'استرح في حضن الفادي',
      body: 'الحياة الروحية مش امتحان بتخاف تسقط فيه، دي علاقة حب وأبوّة بتستريح فيها من تعب الدنيا.',
    ),
  ];

  /// Returns today's fresh personalized daily encouragement paired with today's unique Bible verse!
  DailyEncouragementMessage getDailyEncouragement({int offset = 0}) {
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    final salt = _storage.getUserVerseSalt();
    final verse = NotificationService.getTodayVerse(
      now.add(Duration(days: offset)),
      salt,
    );
    final msg = _dailyEncouragements[
        (dayOfYear + salt + offset).abs() % _dailyEncouragements.length];
    return DailyEncouragementMessage(
      title: msg.title,
      body: msg.body,
      verse: verse.text,
      reference: verse.reference,
    );
  }

  String get encouragingVerse {
    final daily = getDailyEncouragement();
    return '${daily.verse} (${daily.reference})';
  }

  // ===========================================================================
  // AES-256-GCM ENCRYPTED BACKUP & RESTORE («نسخة احتياطية مشفّرة لنوتتك»)
  // ===========================================================================

  static const String _backupPrefix = 'ORTHODOXIA_NOTEBOOK_V1:';

  enc.Key _derivePassphraseKey(String passphrase, List<int> salt) {
    // Pure-Dart deterministic 32-byte key stretching (zero external transitive import)
    final src = <int>[...utf8.encode(passphrase.trim()), ...salt];
    final out = Uint8List(32);
    int state = 0x9E3779B9;
    for (int round = 0; round < 64; round++) {
      for (int i = 0; i < src.length; i++) {
        state = ((state * 31) ^ src[i] ^ (round * 17)) & 0xFFFFFFFF;
        out[(i + round) & 31] ^= (state & 0xFF);
        out[(i + round + 13) & 31] =
            (out[(i + round + 13) & 31] + ((state >> 8) & 0xFF)) & 0xFF;
      }
    }
    return enc.Key(out);
  }

  /// Exports all spiritual logs & personal prayer requests encrypted with AES-256-GCM
  /// under the user's chosen [passphrase] so they can safely transfer to a new phone.
  String exportEncryptedBackup(String passphrase) {
    if (passphrase.trim().length < 4) {
      throw ArgumentError('كلمة السر لازم تكون ٤ حروف أو أرقام على الأقل');
    }
    final payload = jsonEncode({
      'v': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'logs': _logs.map((l) => l.toJson()).toList(),
      'prayers': _prayerRequests.map((r) => r.toJson()).toList(),
    });

    final rng = Random.secure();
    final salt = List<int>.generate(16, (_) => rng.nextInt(256));
    final ivBytes = List<int>.generate(12, (_) => rng.nextInt(256));
    final key = _derivePassphraseKey(passphrase, salt);
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
    final encrypted = encrypter.encrypt(payload, iv: enc.IV(Uint8List.fromList(ivBytes)));

    final envelope = jsonEncode({
      's': base64Encode(salt),
      'iv': base64Encode(ivBytes),
      'ct': encrypted.base64,
    });
    return '$_backupPrefix${base64Encode(utf8.encode(envelope))}';
  }

  /// Decrypts and merges an encrypted backup string produced by [exportEncryptedBackup].
  Future<(bool, String)> importEncryptedBackup(String rawBackup, String passphrase) async {
    final clean = rawBackup.trim();
    if (!clean.startsWith(_backupPrefix)) {
      return (false, 'النص ده مش نسخة احتياطية صالحة من أرثوذكسيا.');
    }
    if (passphrase.trim().length < 4) {
      return (false, 'من فضلك اكتب كلمة السر اللي حفظت بيها النسخة.');
    }
    try {
      final b64Env = clean.substring(_backupPrefix.length).trim();
      final env = jsonDecode(utf8.decode(base64Decode(b64Env))) as Map<String, dynamic>;
      final salt = base64Decode('${env['s']}');
      final ivBytes = base64Decode('${env['iv']}');
      final ct = '${env['ct']}';

      final key = _derivePassphraseKey(passphrase, salt);
      final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
      final plain = encrypter.decrypt64(ct, iv: enc.IV(Uint8List.fromList(ivBytes)));
      final data = jsonDecode(plain) as Map<String, dynamic>;

      final importedLogs = (data['logs'] as List? ?? [])
          .map((e) => SpiritualLog.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final importedPrayers = (data['prayers'] as List? ?? [])
          .map((e) => PersonalPrayerRequest.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();

      // Merge logs by date (keeping imported entries for any date not already logged or merging)
      final logMap = {for (final l in _logs) l.date: l};
      for (final l in importedLogs) {
        logMap[l.date] = l;
      }
      _logs = logMap.values.toList()..sort((a, b) => a.date.compareTo(b.date));
      await _storage.saveSpiritualLogs(_logs);

      final prayerMap = {for (final r in _prayerRequests) r.id: r};
      for (final r in importedPrayers) {
        prayerMap[r.id] = r;
      }
      _prayerRequests = prayerMap.values.toList();
      await _storage.savePersonalPrayerRequests(_prayerRequests);

      notifyListeners();
      return (
        true,
        'تم استرجاع النسخة المشفّرة بنجاح ✓ (${importedLogs.length} يوم • ${importedPrayers.length} طلبة صلاة)',
      );
    } catch (_) {
      return (false, 'كلمة السر غلط أو كود النسخة الاحتياطية ناقص.');
    }
  }
}
