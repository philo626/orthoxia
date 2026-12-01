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

class SpiritualTrackerProvider with ChangeNotifier {
  final StorageService _storage = StorageService();

  List<SpiritualLog> _logs = [];
  List<ConscienceQuestion> _conscienceQuestions = [];
  bool _isConscienceLocked = false;

  List<SpiritualLog> get logs => _logs;
  List<ConscienceQuestion> get conscienceQuestions => _conscienceQuestions;
  bool get isConscienceLocked => _isConscienceLocked;

  SpiritualTrackerProvider() {
    _loadData();
  }

  void _loadData() {
    _logs = _storage.getSpiritualLogs();
    _conscienceQuestions = _storage.getConscienceQuestions();
    _syncWidget();
    notifyListeners();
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

  /// Gentle 0.0..1.0 daily spiritual rhythm indicator (non-judgmental).
  double get todayProgressScore {
    final t = todayLog;
    double score = 0;
    if (t.bibleChaptersRead > 0) score += 0.25;
    if (t.agpeyaHoursCompleted > 0) {
      score += (t.agpeyaHoursCompleted.clamp(0, 3) / 3.0) * 0.30;
    }
    if (t.personalPrayerMinutes > 0) score += 0.20;
    if (t.reflectionNote.trim().isNotEmpty) score += 0.15;
    if (t.tookCommunion || t.actsOfCharity || t.keptFasting || t.metanoiasCount > 0) {
      score += 0.10;
    }
    return score.clamp(0.0, 1.0);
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
}
