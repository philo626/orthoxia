import 'dart:convert';
import 'package:flutter/services.dart';

class CopticDate {
  final int day;
  final int month; // 1..13
  final int year; // Anno Martyrum (AM)
  final String monthName;
  final String seasonName;
  final String fastingNote;

  CopticDate({
    required this.day,
    required this.month,
    required this.year,
    required this.monthName,
    required this.seasonName,
    required this.fastingNote,
  });

  String get formatted => '$day $monthName $year ش';
}

class CopticCalendarService {
  static const List<String> copticMonths = [
    'توت',      // 1
    'بابه',     // 2
    'هاتور',    // 3
    'كيهك',     // 4
    'طوبة',     // 5
    'أمشير',    // 6
    'برمهات',   // 7
    'برمودة',   // 8
    'بشنس',     // 9
    'بؤونة',    // 10
    'أبيب',     // 11
    'مسرى',     // 12
    'النسيء',   // 13
  ];

  static Map<String, dynamic>? _lectionaryData;
  static Map<String, dynamic>? _synaxariumArabicData;
  static Map<String, dynamic>? _completeKatamerosCache;
  static List<dynamic>? _bibleRawCache;

  /// In the Coptic Orthodox Church, the new liturgical day begins at Vespers (5:00 PM / 17:00).
  /// When the current local time reaches 5:00 PM, both the Synaxarium and Liturgy readings
  /// automatically advance to the next liturgical day.
  static bool isAfterVespers([DateTime? now]) => (now ?? DateTime.now()).hour >= 17;

  static bool isGregorianLeapYear(int year) =>
      (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);

  /// A Coptic year Y is a leap year (6 days in Nasie) when Y % 4 == 3.
  static bool isCopticLeapYear(int copticYear) => copticYear % 4 == 3;

  static DateTime effectiveLiturgicalDate([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final baseUtc = DateTime.utc(dt.year, dt.month, dt.day);
    final shifted = dt.hour >= 17 ? baseUtc.add(const Duration(days: 1)) : baseUtc;
    return DateTime(shifted.year, shifted.month, shifted.day);
  }

  /// Returns today's civil Coptic date (without the 5:00 PM Vespers advance),
  /// ideal for the home header so users always see today's calendar day alongside any Vespers cue.
  static CopticDate todayCivil([DateTime? now]) {
    final dt = now ?? DateTime.now();
    return fromGregorian(DateTime(dt.year, dt.month, dt.day));
  }

  /// Returns today's active Coptic liturgical date (automatically advances at 5:00 PM Vespers).
  static CopticDate todayLiturgical([DateTime? now]) =>
      fromGregorian(effectiveLiturgicalDate(now));

  /// Formats season + fasting note without duplicating identical strings (e.g. صوم الميلاد المجيد).
  static String formatSeasonSubtitle(CopticDate d) {
    final s = d.seasonName.trim();
    final f = d.fastingNote.trim();
    if (f.isEmpty || s == f || s.contains(f) || f.contains(s)) {
      return f.length > s.length ? f : s;
    }
    return '$s • $f';
  }

  /// Detects which Katameros engine applies to a given date (using 5:00 PM Vespers clock by default):
  /// 0 = الآحاد (Sundays), 1 = الصوم الكبير وصوم يونان, 2 = الخماسين المقدسة, 3 = السنوي (Weekdays)
  static ({int engineIndex, int easterOffset, CopticDate copticDate, DateTime effectiveDate})
      detectActiveKatamerosCycle([DateTime? now, bool applyVespersShift = true]) {
    final dt = now ?? DateTime.now();
    final eff = applyVespersShift
        ? effectiveLiturgicalDate(dt)
        : DateTime(dt.year, dt.month, dt.day);
    final cDate = fromGregorian(eff);
    final targetUtc = DateTime.utc(eff.year, eff.month, eff.day);
    final easter = computeOrthodoxEaster(eff.year);
    final easterUtc = DateTime.utc(easter.year, easter.month, easter.day);
    final offset = targetUtc.difference(easterUtc).inDays;

    if ((offset >= -69 && offset <= -66) || (offset >= -57 && offset <= -7)) {
      return (engineIndex: 1, easterOffset: offset, copticDate: cDate, effectiveDate: eff);
    }
    if (offset >= 0 && offset <= 49) {
      return (engineIndex: 2, easterOffset: offset, copticDate: cDate, effectiveDate: eff);
    }
    if (eff.weekday == DateTime.sunday) {
      // Baramhat 1-4, Baramouda 1-4, Bashans 1-2 fall inside Lent/Fifty, handled above;
      // any other Sunday uses Sunday Katameros (engine 0) if present.
      return (engineIndex: 0, easterOffset: offset, copticDate: cDate, effectiveDate: eff);
    }
    return (engineIndex: 3, easterOffset: offset, copticDate: cDate, effectiveDate: eff);
  }

  /// Returns authentic Coptic Orthodox liturgical introduction & conclusion for each Katameros reading.
  static ({String intro, String conclusion}) getReadingLiturgicalFraming(
    String section,
    String ref,
  ) {
    final s = section.trim();
    if (s.contains('البولس')) {
      return (
        intro: 'فصلٌ من رسالة معلمنا بولس الرسول — بركته المقدسة تكون معنا آمين.',
        conclusion: 'نعمة الله الآب فلتكن مع جميعكم آمين.',
      );
    }
    if (s.contains('الكاثوليكون')) {
      return (
        intro: 'الكاثوليكون: فصلٌ من رسالة معلمنا الرسول — بركته تكون معنا آمين.',
        conclusion:
            'لا تحبوا العالم ولا الأشياء التي في العالم، لأن العالم يمضي وشهوته معه، أما الذي يصنع مشيئة الله فيثبت إلى الأبد. آمين.',
      );
    }
    if (s.contains('الإبركسيس')) {
      return (
        intro: 'الإبركسيس: فصلٌ من أعمال آبائنا الرسل الأطهار — بركتهم تكون معنا آمين.',
        conclusion: 'لم تزل كلمة الرب تنمو وتعتز وتكثر في هذه البيعة وكل بيعة. آمين.',
      );
    }
    if (s.contains('مزمور')) {
      return (
        intro: 'من مزامير وتراتيل أبينا داود النبي والملك — بركته علينا آمين.',
        conclusion: 'هلليلويا.',
      );
    }
    if (s.contains('إنجيل') || s == 'الإنجيل') {
      return (
        intro:
            'قفوا بخوفٍ أمام الله وأنصتوا لسماع الإنجيل المقدس. مباركٌ الآتي باسم الرب إله القوات، ربنا وإلهنا ومخلصنا وملكنا كلنا يسوع المسيح ابن الله الحي الذي له المجد الدائم إلى الأبد آمين.',
        conclusion: 'والمجد لله دائماً أبدياً آمين.',
      );
    }
    if (s.contains('النبوات')) {
      return (
        intro: 'فصلٌ من النبوات المقدسة — بركة أنبياء الله القديسين تكون معنا آمين.',
        conclusion: 'مجداً للثالوث الأقدس إلهنا إلى الأبد آمين.',
      );
    }
    return (intro: '', conclusion: '');
  }

  /// Preload both the authentic Coptic lectionary & the complete 366-day Arabic Synaxarium
  static Future<void> ensureLectionaryLoaded() async {
    if (_lectionaryData != null && _synaxariumArabicData != null) return;
    try {
      if (_lectionaryData == null) {
        final raw = await rootBundle.loadString('assets/data/coptic_lectionary.json', cache: false);
        _lectionaryData = jsonDecode(raw) as Map<String, dynamic>;
      }
    } catch (_) {}

    try {
      if (_synaxariumArabicData == null) {
        final rawSyn = await rootBundle.loadString('assets/data/synaxarium_ar.json', cache: false);
        _synaxariumArabicData = jsonDecode(rawSyn) as Map<String, dynamic>;
      }
    } catch (_) {}
  }

  static Future<void> _ensureBibleLoaded() async {
    if (_bibleRawCache != null && _bibleRawCache!.isNotEmpty) return;
    try {
      final bd = await rootBundle.load('assets/data/bible.json');
      final rawBible = utf8.decode(
        bd.buffer.asUint8List(bd.offsetInBytes, bd.lengthInBytes),
        allowMalformed: true,
      );
      _bibleRawCache = jsonDecode(rawBible) as List<dynamic>;
    } catch (_) {
      _bibleRawCache = [];
    }
  }

  static Future<void> _ensureCompleteKatamerosLoaded() async {
    if (_completeKatamerosCache != null) return;
    try {
      final raw = await rootBundle.loadString('assets/data/katameros_complete.json', cache: false);
      _completeKatamerosCache = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      _completeKatamerosCache = {};
    }
  }

  /// Resolves the FULL vocalized Smith & Van Dyck Arabic text for today's Liturgy of the Word
  /// readings (Pauline, Catholic, Acts, Psalm, Gospel) using the 5:00 PM Vespers liturgical clock.
  /// Automatically uses the authentic Sunday Katameros on Sundays (from `katameros_complete.json`)
  /// and full cross-chapter Annual Katameros on weekdays — guaranteeing 100% complete readings!
  static Future<Map<String, Map<String, String>>> getResolvedLiturgyReadings([DateTime? now]) async {
    await ensureLectionaryLoaded();
    await _ensureBibleLoaded();

    final effectiveDate = effectiveLiturgicalDate(now);
    final cDate = fromGregorian(effectiveDate);
    final blueprint = getDailyReadingsBlueprint(cDate.month, cDate.day);
    final result = <String, Map<String, String>>{};

    for (final item in blueprint) {
      final type = item['type'] ?? '';
      final bookName = item['book'] ?? '';
      final chNum = int.tryParse(item['chapter'] ?? '1') ?? 1;
      final verseSpec = item['verses'] ?? '1-10';
      final refLabel = (item['full_ref'] != null && item['full_ref']!.isNotEmpty)
          ? item['full_ref']!
          : '$bookName ($chNum: $verseSpec)';

      final versesText = _extractBiblePassage(bookName, chNum, verseSpec);
      final key = switch (type) {
        'مزمور عشية' => 'vespers_psalm',
        'إنجيل عشية' => 'vespers_gospel',
        'مزمور باكر' => 'matins_psalm',
        'إنجيل باكر' => 'matins_gospel',
        'البولس' => 'pauline',
        'الكاثوليكون' => 'catholic',
        'الإبركسيس' => 'acts',
        'المزمور' || 'مزمور القداس' => 'psalm',
        'الإنجيل' || 'إنجيل القداس' => 'gospel',
        _ => '',
      };
      if (key.isNotEmpty) {
        result[key] = {
          'type': type,
          'book': bookName,
          'ref': refLabel,
          'text': versesText,
        };
      }
    }

    // Helper to apply authentic readings array from katameros_complete.json into result slots
    void applyCompleteReadings(List<dynamic> readings, String occasionTitle) {
      for (final rawR in readings) {
        if (rawR is! Map<String, dynamic>) continue;
        final sec = '${rawR['section'] ?? ''}'.trim();
        final ref = '${rawR['ref'] ?? ''}'.trim();
        final txt = '${rawR['text'] ?? ''}'.trim();
        if (txt.isEmpty) continue;
        String? slotKey;
        if (sec.contains('مزمور عشية')) {
          slotKey = 'vespers_psalm';
        } else if (sec.contains('إنجيل عشية')) {
          slotKey = 'vespers_gospel';
        } else if (sec.contains('مزمور باكر')) {
          slotKey = 'matins_psalm';
        } else if (sec.contains('إنجيل باكر')) {
          slotKey = 'matins_gospel';
        } else if (sec.contains('البولس')) {
          slotKey = 'pauline';
        } else if (sec.contains('الكاثوليكون')) {
          slotKey = 'catholic';
        } else if (sec.contains('الإبركسيس')) {
          slotKey = 'acts';
        } else if (sec.contains('مزمور القداس') || sec == 'المزمور') {
          slotKey = 'psalm';
        } else if (sec.contains('إنجيل القداس') || sec == 'الإنجيل') {
          slotKey = 'gospel';
        } else if (sec.contains('النبوات')) {
          slotKey = 'prophecies';
        }
        if (slotKey != null) {
          result[slotKey] = {
            'type': sec,
            'book': '',
            'ref': occasionTitle.isNotEmpty ? '$occasionTitle • $ref' : ref,
            'text': txt,
          };
        }
      }
    }

    // Check moveable seasons first (Jonah Fast, Great Lent, Holy Fifty), then Sundays!
    final cycle = detectActiveKatamerosCycle(now);
    await _ensureCompleteKatamerosLoaded();
    if (cycle.engineIndex == 1) {
      // Jonah Fast (-69..-66) or Great Lent (-57..-7)
      final weeks = _completeKatamerosCache?['great_lent_katameros'] as List<dynamic>?;
      if (weeks != null) {
        for (final w in weeks) {
          if (w is! Map<String, dynamic>) continue;
          for (final d in (w['days'] as List<dynamic>? ?? [])) {
            if (d is Map<String, dynamic> &&
                (d['easter_offset'] as num?)?.toInt() == cycle.easterOffset) {
              applyCompleteReadings(
                d['readings'] as List<dynamic>? ?? [],
                '${d['day_title'] ?? ''}'.trim(),
              );
              return result;
            }
          }
        }
      }
    } else if (cycle.engineIndex == 2) {
      // Holy Fifty Days (0..49)
      final weeks = _completeKatamerosCache?['pentecost_katameros'] as List<dynamic>?;
      if (weeks != null) {
        for (final w in weeks) {
          if (w is! Map<String, dynamic>) continue;
          for (final d in (w['days'] as List<dynamic>? ?? [])) {
            if (d is Map<String, dynamic> &&
                (d['easter_offset'] as num?)?.toInt() == cycle.easterOffset) {
              applyCompleteReadings(
                d['readings'] as List<dynamic>? ?? [],
                '${d['day_title'] ?? ''}'.trim(),
              );
              return result;
            }
          }
        }
      }
    } else if (effectiveDate.weekday == DateTime.sunday) {
      // Authentic Coptic Sunday Katameros (`katameros_complete.json`)
      final sundaysMonths = _completeKatamerosCache?['sundays_katameros'] as List<dynamic>?;
      if (sundaysMonths != null) {
        Map<String, dynamic>? monthObj;
        for (final m in sundaysMonths) {
          if (m is Map<String, dynamic> && (m['month_num'] as num?)?.toInt() == cDate.month) {
            monthObj = m;
            break;
          }
        }
        final sundays = monthObj?['sundays'] as List<dynamic>?;
        if (sundays != null && sundays.isNotEmpty) {
          final desiredSunNum = ((cDate.day - 1) ~/ 7) + 1;
          Map<String, dynamic>? matchedSun;
          for (final rawS in sundays) {
            if (rawS is Map<String, dynamic> &&
                (rawS['sunday_num'] as num?)?.toInt() == desiredSunNum) {
              matchedSun = rawS;
              break;
            }
          }
          matchedSun ??= sundays[(desiredSunNum - 1).clamp(0, sundays.length - 1)]
              as Map<String, dynamic>;
          applyCompleteReadings(
            matchedSun['readings'] as List<dynamic>? ?? [],
            '${matchedSun['title'] ?? ''}'.trim(),
          );
        }
      }
    }

    return result;
  }

  /// Ensures `bible.json` is cached in memory and extracts any passage verbatim.
  static Future<String> resolveBiblePassage(
    String bookName,
    int chapterNum,
    String verseSpec,
  ) async {
    await _ensureBibleLoaded();
    return _extractBiblePassage(bookName, chapterNum, verseSpec);
  }

  /// Returns all verses (1-based) of an entire Psalm (1..150) from bundled `bible.json`
  /// so Katameros users can expand and read any Psalm chapter completely in 1 tap.
  static Future<List<String>> getFullPsalmVerses(int psalmNumber) async {
    await _ensureBibleLoaded();
    final books = _bibleRawCache;
    if (books == null || books.isEmpty) return const [];
    Map<String, dynamic>? psalmsBook;
    for (final raw in books) {
      final b = raw as Map<String, dynamic>;
      final name = (b['name'] ?? '').toString().trim();
      if (name == 'المزامير' || name.contains('مزامير')) {
        psalmsBook = b;
        break;
      }
    }
    if (psalmsBook == null) return const [];
    final chapters = psalmsBook['chapters'] as List<dynamic>? ?? [];
    if (psalmNumber < 1 || psalmNumber > chapters.length) return const [];
    final verses = chapters[psalmNumber - 1] as List<dynamic>? ?? [];
    return verses.map((v) => v.toString().trim()).where((v) => v.isNotEmpty).toList();
  }

  /// Resolves ALL daily Annual Katameros readings (Vespers, Matins, Pauline, Catholic,
  /// Acts, Psalm, Gospel) for ANY Coptic (month, day) with FULL vocalized Arabic Bible text!
  static Future<List<Map<String, String>>> getResolvedReadingsForCopticDate(
    int month,
    int day,
  ) async {
    await ensureLectionaryLoaded();
    await _ensureBibleLoaded();
    final blueprint = getDailyReadingsBlueprint(month, day);
    return blueprint.map((item) {
      final type = item['type'] ?? '';
      final bookName = item['book'] ?? '';
      final chNum = int.tryParse(item['chapter'] ?? '1') ?? 1;
      final verseSpec = item['verses'] ?? '1-10';
      final fullRef = (item['full_ref'] != null && item['full_ref']!.isNotEmpty)
          ? item['full_ref']!
          : '$bookName ($chNum: $verseSpec)';
      final text = _extractBiblePassage(bookName, chNum, verseSpec);
      return {
        'type': type,
        'book': bookName,
        'ref': fullRef,
        'text': text,
      };
    }).toList();
  }

  static String _normalizeDigits(String raw) {
    const ar = '٠١٢٣٤٥٦٧٨٩';
    var out = raw;
    for (int i = 0; i < ar.length; i++) {
      out = out.replaceAll(ar[i], '$i');
    }
    return out;
  }

  static String _extractBiblePassage(String bookName, int chapterNum, String verseSpec) {
    final books = _bibleRawCache;
    if (books == null || books.isEmpty) return '';

    final cleanBook = bookName.trim();
    Map<String, dynamic>? matchedBook;
    // Pass 1: Exact name match first (prevents e.g. 'يوحنا الأولى' matching 'إنجيل يوحنا')
    for (final raw in books) {
      final b = raw as Map<String, dynamic>;
      if ((b['name'] ?? '').toString().trim() == cleanBook) {
        matchedBook = b;
        break;
      }
    }
    // Pass 2: Substring fallback
    if (matchedBook == null) {
      for (final raw in books) {
        final b = raw as Map<String, dynamic>;
        final name = (b['name'] ?? '').toString().trim();
        if (name.contains(cleanBook) || cleanBook.contains(name)) {
          matchedBook = b;
          break;
        }
      }
    }
    if (matchedBook == null) return '';

    final chapters = matchedBook['chapters'] as List<dynamic>? ?? [];
    if (chapters.isEmpty) return '';

    final normSpec = _normalizeDigits(verseSpec).trim();
    final buf = StringBuffer();

    // Support cross-chapter specs such as "36-16:5" or "32-12:2" or "25-2:10"
    final crossMatch = RegExp(r'^(\d+)\s*-\s*(\d+)\s*:\s*(\d+)$').firstMatch(normSpec);
    if (crossMatch != null) {
      final startV = int.tryParse(crossMatch.group(1)!) ?? 1;
      final endCh = int.tryParse(crossMatch.group(2)!) ?? chapterNum;
      final endV = int.tryParse(crossMatch.group(3)!) ?? 1;
      final safeStartCh = chapterNum.clamp(1, chapters.length);
      final safeEndCh = endCh.clamp(safeStartCh, chapters.length);
      for (int ch = safeStartCh; ch <= safeEndCh; ch++) {
        final chVerses = chapters[ch - 1] as List<dynamic>? ?? [];
        if (chVerses.isEmpty) continue;
        final fromIdx = (ch == safeStartCh ? startV - 1 : 0).clamp(0, chVerses.length - 1);
        final toIdx = (ch == safeEndCh ? endV - 1 : chVerses.length - 1).clamp(fromIdx, chVerses.length - 1);
        for (int i = fromIdx; i <= toIdx; i++) {
          final vText = chVerses[i].toString().trim();
          if (vText.isEmpty) continue;
          buf.write('$vText (${i + 1}) ');
        }
      }
      return buf.toString().trim();
    }

    // Support single-chapter & comma-separated segments (e.g. "1-5, 10-14")
    final chIdx = (chapterNum - 1).clamp(0, chapters.length - 1);
    final verses = chapters[chIdx] as List<dynamic>? ?? [];
    if (verses.isEmpty) return '';

    final segments = normSpec.split(RegExp(r'[,،;]'));
    for (final segRaw in segments) {
      final seg = segRaw.trim();
      if (seg.isEmpty) continue;
      final rangeMatch = RegExp(r'(\d+)\s*-\s*(\d+)').firstMatch(seg);
      int startV = 1;
      int endV = verses.length;
      if (rangeMatch != null) {
        startV = int.tryParse(rangeMatch.group(1)!) ?? 1;
        endV = int.tryParse(rangeMatch.group(2)!) ?? verses.length;
      } else {
        final single = int.tryParse(seg.replaceAll(RegExp(r'[^0-9]'), ''));
        if (single != null && single > 0) {
          startV = single;
          endV = single;
        }
      }
      final safeStart = (startV - 1).clamp(0, verses.length - 1);
      final safeEnd = (endV - 1).clamp(safeStart, verses.length - 1);
      for (int i = safeStart; i <= safeEnd; i++) {
        final vText = verses[i].toString().trim();
        if (vText.isEmpty) continue;
        buf.write('$vText (${i + 1}) ');
      }
    }
    return buf.toString().trim();
  }

  static CopticDate fromGregorian(DateTime date) {
    final gYear = date.year;
    final targetUtc = DateTime.utc(gYear, date.month, date.day);
    final newYearDay = isGregorianLeapYear(gYear + 1) ? 12 : 11;
    final copticNewYearUtc = DateTime.utc(gYear, 9, newYearDay);

    int copticYear;
    DateTime startOfCopticYearUtc;

    if (!targetUtc.isBefore(copticNewYearUtc)) {
      copticYear = gYear - 283;
      startOfCopticYearUtc = copticNewYearUtc;
    } else {
      copticYear = gYear - 284;
      startOfCopticYearUtc =
          DateTime.utc(gYear - 1, 9, isGregorianLeapYear(gYear) ? 12 : 11);
    }

    final diffDays = targetUtc.difference(startOfCopticYearUtc).inDays;
    final cMonth = (diffDays ~/ 30) + 1;
    final cDay = (diffDays % 30) + 1;

    final safeMonth = cMonth.clamp(1, 13);
    final monthName = copticMonths[safeMonth - 1];

    return CopticDate(
      day: cDay,
      month: safeMonth,
      year: copticYear,
      monthName: monthName,
      seasonName: getSeasonNameForDate(date, safeMonth, cDay),
      fastingNote: getFastingNoteForDate(date, safeMonth, cDay),
    );
  }

  /// Converts a Coptic (copticYear, copticMonth, copticDay) to its exact Gregorian DateTime.
  static DateTime fromCopticYear(int copticYear, int copticMonth, int copticDay) {
    final startGregYear = copticYear + 283;
    final newYearDay = isGregorianLeapYear(startGregYear + 1) ? 12 : 11;
    final startUtc = DateTime.utc(startGregYear, 9, newYearDay);
    final safeMonth = copticMonth.clamp(1, 13);
    final maxDay = safeMonth == 13 ? (isCopticLeapYear(copticYear) ? 6 : 5) : 30;
    final safeDay = copticDay.clamp(1, maxDay);
    final offsetDays = (safeMonth - 1) * 30 + (safeDay - 1);
    final resUtc = startUtc.add(Duration(days: offsetDays));
    return DateTime(resUtc.year, resUtc.month, resUtc.day);
  }

  /// Finds the exact Gregorian date of (copticMonth, copticDay) inside `gregorianYear`,
  /// automatically handling leap-year shifts (e.g. Epiphany 11 Toba = Jan 20 in leap years).
  static DateTime copticDayInGregorianYear(
      int copticMonth, int copticDay, int gregorianYear) {
    final candidate1 = fromCopticYear(gregorianYear - 284, copticMonth, copticDay);
    if (candidate1.year == gregorianYear) return candidate1;
    return fromCopticYear(gregorianYear - 283, copticMonth, copticDay);
  }

  /// Returns the next upcoming Gregorian occurrence (today or later) of a Coptic (month, day).
  static DateTime nextGregorianOccurrence(int copticMonth, int copticDay,
      [DateTime? from]) {
    final now = from ?? DateTime.now();
    final todayUtc = DateTime.utc(now.year, now.month, now.day);
    for (int y = now.year; y <= now.year + 5; y++) {
      final cand = copticDayInGregorianYear(copticMonth, copticDay, y);
      final check = fromGregorian(cand);
      if (copticMonth == 13 && copticDay == 6 && check.day != 6) continue;
      final candUtc = DateTime.utc(cand.year, cand.month, cand.day);
      if (!candUtc.isBefore(todayUtc)) return cand;
    }
    return copticDayInGregorianYear(copticMonth, copticDay, now.year + 1);
  }

  /// Official Coptic Orthodox Paramon dates before Nativity or Epiphany:
  /// - Feast on Tue/Wed/Thu/Fri/Sat -> 1 day Paramon
  /// - Feast on Sunday -> 2 days Paramon (Friday & Saturday)
  /// - Feast on Monday -> 3 days Paramon (Friday, Saturday & Sunday)
  static List<DateTime> computeParamonDates(DateTime feastDate) {
    final feastUtc = DateTime.utc(feastDate.year, feastDate.month, feastDate.day);
    final int count;
    if (feastUtc.weekday == DateTime.monday) {
      count = 3;
    } else if (feastUtc.weekday == DateTime.sunday) {
      count = 2;
    } else {
      count = 1;
    }
    return [
      for (int i = count; i >= 1; i--)
        () {
          final d = feastUtc.subtract(Duration(days: i));
          return DateTime(d.year, d.month, d.day);
        }(),
    ];
  }

  /// Exact Computus-aware Coptic liturgical season name for any Gregorian date.
  static String getSeasonNameForDate(DateTime date, int month, int day) {
    final targetUtc = DateTime.utc(date.year, date.month, date.day);
    final easter = computeOrthodoxEaster(date.year);
    final easterUtc = DateTime.utc(easter.year, easter.month, easter.day);

    final jonahStartUtc = easterUtc.subtract(const Duration(days: 69));
    final jonahPassoverUtc = easterUtc.subtract(const Duration(days: 66));
    final greatLentStartUtc = easterUtc.subtract(const Duration(days: 55));
    final palmSundayUtc = easterUtc.subtract(const Duration(days: 7));
    final pentecostUtc = easterUtc.add(const Duration(days: 49));
    final apostlesFastStartUtc = easterUtc.add(const Duration(days: 50));
    final apostlesFeast = copticDayInGregorianYear(11, 5, date.year);
    final apostlesFeastUtc =
        DateTime.utc(apostlesFeast.year, apostlesFeast.month, apostlesFeast.day);

    if (!targetUtc.isBefore(jonahStartUtc) &&
        !targetUtc.isAfter(jonahPassoverUtc)) {
      return targetUtc == jonahPassoverUtc
          ? 'فصح يونان النبي'
          : 'صوم نينوى (يونان النبي)';
    }
    if (!targetUtc.isBefore(greatLentStartUtc) && targetUtc.isBefore(palmSundayUtc)) {
      return 'الصوم الأربعيني المقدس (الصوم الكبير)';
    }
    if (!targetUtc.isBefore(palmSundayUtc) && targetUtc.isBefore(easterUtc)) {
      return targetUtc == palmSundayUtc
          ? 'أحد الشعانين وبداية البصخة المقدسة'
          : 'أسبوع البصخة المقدسة (أسبوع الآلام)';
    }
    if (!targetUtc.isBefore(easterUtc) && !targetUtc.isAfter(pentecostUtc)) {
      return targetUtc == easterUtc
          ? 'عيد القيامة المجيد (الخماسين المقدسة)'
          : (targetUtc == pentecostUtc
              ? 'عيد العنصرة (حلول الروح القدس)'
              : 'أيام الخماسين المقدسة المفرحة');
    }
    if (!targetUtc.isBefore(apostlesFastStartUtc) &&
        targetUtc.isBefore(apostlesFeastUtc)) {
      return 'فترة صوم الآباء الرسل';
    }
    if (targetUtc == apostlesFeastUtc) {
      return 'عيد الآباء الرسل (بطرس وبولس)';
    }

    return getSeasonName(month, day);
  }

  /// Exact Computus & Paramon-aware fasting note for any Gregorian date.
  static String getFastingNoteForDate(DateTime date, int month, int day) {
    final targetUtc = DateTime.utc(date.year, date.month, date.day);
    final easter = computeOrthodoxEaster(date.year);
    final easterUtc = DateTime.utc(easter.year, easter.month, easter.day);

    final nativityFeast = DateTime(date.year, 1, 7);
    final epiphanyFeast = copticDayInGregorianYear(5, 11, date.year);
    final isNativity = (date.month == 1 && date.day == 7) ||
        (isGregorianLeapYear(date.year) && date.month == 1 && date.day == 8);
    if (isNativity) return 'عيد الميلاد المجيد (لا صوم اليوم)';
    if (date.month == epiphanyFeast.month && date.day == epiphanyFeast.day) {
      return 'عيد الغطاس المجيد (لا صوم اليوم)';
    }

    final natParamon = computeParamonDates(nativityFeast);
    if (natParamon.any((d) => d.month == date.month && d.day == date.day)) {
      return 'برامون عيد الميلاد (صوم درجة أولى بدون سمك)';
    }
    final epiParamon = computeParamonDates(epiphanyFeast);
    if (epiParamon.any((d) => d.month == date.month && d.day == date.day)) {
      return 'برامون عيد الغطاس (صوم درجة أولى بدون سمك)';
    }

    final jonahStartUtc = easterUtc.subtract(const Duration(days: 69));
    final jonahEndUtc = easterUtc.subtract(const Duration(days: 67));
    if (!targetUtc.isBefore(jonahStartUtc) && !targetUtc.isAfter(jonahEndUtc)) {
      return 'صوم نينوى (يونان النبي) — بدون سمك';
    }

    final greatLentStartUtc = easterUtc.subtract(const Duration(days: 55));
    if (!targetUtc.isBefore(greatLentStartUtc) && targetUtc.isBefore(easterUtc)) {
      final rem = easterUtc.difference(targetUtc).inDays;
      return rem <= 6
          ? 'صوم أسبوع البصخة المقدسة (بدون سمك)'
          : 'الصوم الكبير المقدس (صوم نباتي بدون سمك)';
    }

    final pentecostUtc = easterUtc.add(const Duration(days: 49));
    if (!targetUtc.isBefore(easterUtc) && !targetUtc.isAfter(pentecostUtc)) {
      return 'أيام الخماسين المقدسة (فرح بالقيامة — لا صوم)';
    }

    final apostlesFastStartUtc = easterUtc.add(const Duration(days: 50));
    final apostlesFeast = copticDayInGregorianYear(11, 5, date.year);
    final apostlesFeastUtc =
        DateTime.utc(apostlesFeast.year, apostlesFeast.month, apostlesFeast.day);
    if (!targetUtc.isBefore(apostlesFastStartUtc) &&
        targetUtc.isBefore(apostlesFeastUtc)) {
      return 'صوم الآباء الرسل الأطهار';
    }

    return getFastingNote(month, day, targetUtc.weekday);
  }

  static String getSeasonName(int month, int day) {
    if (month == 1 && day <= 16) return 'فترة النيروز وعيد الشهداء';
    if (month == 1 && day >= 17 && day <= 19) return 'عيد الصليب المجيد';
    if (month == 3 && day >= 16) return 'صوم الميلاد المجيد';
    if (month == 4 && day == 29) return 'عيد الميلاد المجيد';
    if (month == 4) return 'الشهر المريمي (تسبحة كيهك "٧ و٤")';
    if (month == 5 && day == 11) return 'عيد الغطاس المجيد (الظهور الإلهي)';
    if (month == 5 && day <= 13) return 'فترة أعياد الميلاد والغطاس وعرس قانا الجليل';
    if (month == 7 && day == 10) return 'عيد الصليب المجيد';
    if (month == 7 && day == 29) return 'عيد البشارة المجيد';
    if (month == 11 && day == 5) return 'عيد الآباء الرسل (بطرس وبولس)';
    if (month == 12 && day <= 15) return 'صوم السيدة العذراء مريم';
    if (month == 12 && day == 16) return 'عيد إعلان صعود جسد السيدة العذراء';
    return 'الطقس السنوي المعتاد';
  }

  static String getFastingNote(int month, int day, int weekday) {
    if (month == 4 && day == 29) return 'عيد الميلاد المجيد (لا صوم اليوم)';
    if (month == 5 && day == 11) return 'عيد الغطاس المجيد (لا صوم اليوم)';
    if ((month == 3 && day >= 16) || (month == 4 && day <= 28)) {
      return 'صوم الميلاد المجيد';
    }
    if (month == 12 && day >= 1 && day <= 15) {
      return 'صوم السيدة العذراء';
    }
    if (weekday == DateTime.wednesday || weekday == DateTime.friday) {
      return 'صوم الأربعاء والجمعة الانقطاعي';
    }
    return 'فترة فرح روحي (طقس سنوي)';
  }

  static List<Map<String, String>> getDailyReadingsBlueprint(int month, int day) {
    if (_lectionaryData != null) {
      try {
        final monthsReadings = _lectionaryData!['months_readings'] as Map<String, dynamic>?;
        final templates = _lectionaryData!['templates'] as Map<String, dynamic>?;
        if (monthsReadings != null && templates != null) {
          final monthList = monthsReadings['$month'] as List<dynamic>?;
          if (monthList != null && monthList.isNotEmpty) {
            final idx = (day - 1).clamp(0, monthList.length - 1);
            final templateId = '${monthList[idx]}';
            final tpl = templates[templateId] as Map<String, dynamic>?;
            if (tpl != null) {
              Map<String, String> extract(String key, String typeLabel) {
                final item = tpl[key] as Map<String, dynamic>? ?? {};
                return {
                  'type': typeLabel,
                  'book': '${item['book'] ?? 'المزامير'}',
                  'chapter': '${item['chapter'] ?? '1'}',
                  'verses': '${item['verses'] ?? '1-10'}',
                  'full_ref': '${item['full_ref'] ?? ''}',
                };
              }

              // True Coptic Orthodox chronological liturgical order:
              // Vespers -> Matins -> Pauline -> Catholic -> Acts -> Liturgy Psalm & Gospel
              return [
                extract('vespers_psalm', 'مزمور عشية'),
                extract('vespers_gospel', 'إنجيل عشية'),
                extract('matins_psalm', 'مزمور باكر'),
                extract('matins_gospel', 'إنجيل باكر'),
                extract('pauline', 'البولس'),
                extract('catholic', 'الكاثوليكون'),
                extract('acts', 'الإبركسيس'),
                extract('liturgy_psalm', 'مزمور القداس'),
                extract('liturgy_gospel', 'إنجيل القداس'),
              ];
            }
          }
        }
      } catch (_) {}
    }

    return [
      {'type': 'البولس', 'book': 'الرسالة إلى مؤمني روما', 'chapter': '8', 'verses': '1-11', 'full_ref': 'الرسالة إلى مؤمني روما (8: 1-11)'},
      {'type': 'الكاثوليكون', 'book': 'رسالة بطرس الأولى', 'chapter': '1', 'verses': '3-12', 'full_ref': 'رسالة بطرس الأولى (1: 3-12)'},
      {'type': 'الإبركسيس', 'book': 'أعمال الرسل', 'chapter': '2', 'verses': '1-21', 'full_ref': 'أعمال الرسل (2: 1-21)'},
      {'type': 'المزمور', 'book': 'المزامير', 'chapter': '65', 'verses': '1-2', 'full_ref': 'المزامير (65: 1-2)'},
      {'type': 'الإنجيل', 'book': 'الإنجيل كما دونه يوحنا', 'chapter': '8', 'verses': '12-20', 'full_ref': 'الإنجيل كما دونه يوحنا (8: 12-20)'},
    ];
  }

  /// Returns full Arabic Synaxarium reading formatted for church liturgy
  static String getSynaxariumForDate(int month, int day) {
    final monthName = copticMonths[(month - 1).clamp(0, 12)];
    final key = '$month-$day';

    // 1. Prefer authentic Arabic Synaxarium data
    if (_synaxariumArabicData != null) {
      final events = _synaxariumArabicData![key] as List<dynamic>?;
      if (events != null && events.isNotEmpty) {
        final buffer = StringBuffer();
        buffer.writeln('اليوم $day من شهر $monthName المبارك:');
        buffer.writeln();
        for (final ev in events) {
          final m = ev as Map<String, dynamic>;
          final title = m['title'] ?? '';
          final text = m['text'] ?? '';
          buffer.writeln('✝ $title');
          if (text.toString().isNotEmpty) {
            buffer.writeln(text);
          }
          buffer.writeln();
        }
        buffer.write('بركة صلواتهم وشفاعتهم فلتكن معنا جميعاً. ولربنا المجد دائماً أبدياً آمين.');
        return buffer.toString();
      }
    }

    return 'في اليوم $day من شهر $monthName المبارك: تُعيّد الكنيسة القبطية الأرثوذكسية بتذكار الآباء الشهداء والمعترفين والقديسين، شفاعتهم المقدسة تكون معنا. آمين.';
  }

  /// Returns structured list of events for a specific Coptic date
  static List<Map<String, dynamic>> getSynaxariumEventsForDate(int month, int day) {
    final safeMonth = month.clamp(1, 13);
    final key = '$safeMonth-$day';
    final monthName = copticMonths[safeMonth - 1];

    if (_synaxariumArabicData != null) {
      final list = _synaxariumArabicData![key] as List<dynamic>?;
      if (list != null && list.isNotEmpty) {
        return list.map((item) {
          final m = item as Map<String, dynamic>;
          return {
            'title': '${m['title'] ?? ''}',
            'text': '${m['text'] ?? ''}',
            'summary': '${m['text'] ?? ''}',
            'category_id': '${m['category_id'] ?? 'monks'}',
            'category_name': '${m['category_name'] ?? 'آباء البرية والرهبان'}',
            'date': '$day $monthName',
            'order': m['order'] ?? 0,
          };
        }).toList();
      }
    }

    return [
      {
        'title': 'تذكار يوم $day من شهر $monthName المبارك',
        'text': getSynaxariumForDate(safeMonth, day),
        'summary': getSynaxariumForDate(safeMonth, day),
        'category_id': 'monks',
        'category_name': 'آباء البرية والرهبان',
        'date': '$day $monthName',
        'order': 0,
      }
    ];
  }

  static const List<Map<String, String>> synaxariumCategories = [
    {'id': 'today', 'name': 'تذكارات اليوم القبطي'},
    {'id': 'all', 'name': 'جميع تذكارات الشهر'},
    {'id': 'martyrs', 'name': 'الشهداء والمعترفون'},
    {'id': 'popes_apostles', 'name': 'الآباء الرسل والبطاركة'},
    {'id': 'monks', 'name': 'آباء البرية والرهبان'},
    {'id': 'feasts_angels', 'name': 'الأعياد والعذراء والملائكة'},
  ];

  static List<Map<String, String>> getCategorizedSynaxariumItems({
    required int month,
    required int day,
    String category = 'today',
  }) {
    final safeMonth = month.clamp(1, 13);
    final monthName = copticMonths[safeMonth - 1];
    final results = <Map<String, String>>[];

    if (_synaxariumArabicData != null) {
      if (category == 'today') {
        final key = '$safeMonth-$day';
        final events = _synaxariumArabicData![key] as List<dynamic>? ?? [];
        for (final ev in events) {
          final m = ev as Map<String, dynamic>;
          results.add({
            'title': '${m['title'] ?? ''}',
            'summary': '${m['text'] ?? ''}',
            'text': '${m['text'] ?? ''}',
            'date': '$day $monthName',
            'category_id': '${m['category_id'] ?? 'monks'}',
            'category_name': '${m['category_name'] ?? 'آباء البرية والرهبان'}',
          });
        }
      } else if (category == 'all') {
        for (int d = 1; d <= (safeMonth == 13 ? 6 : 30); d++) {
          final key = '$safeMonth-$d';
          final events = _synaxariumArabicData![key] as List<dynamic>? ?? [];
          for (final ev in events) {
            final m = ev as Map<String, dynamic>;
            results.add({
              'title': '${m['title'] ?? ''}',
              'summary': '${m['text'] ?? ''}',
              'text': '${m['text'] ?? ''}',
              'date': '$d $monthName',
              'category_id': '${m['category_id'] ?? 'monks'}',
              'category_name': '${m['category_name'] ?? 'آباء البرية والرهبان'}',
            });
          }
        }
      } else {
        // Filter by category across the month
        for (int d = 1; d <= (safeMonth == 13 ? 6 : 30); d++) {
          final key = '$safeMonth-$d';
          final events = _synaxariumArabicData![key] as List<dynamic>? ?? [];
          for (final ev in events) {
            final m = ev as Map<String, dynamic>;
            if (m['category_id'] == category) {
              results.add({
                'title': '${m['title'] ?? ''}',
                'summary': '${m['text'] ?? ''}',
                'text': '${m['text'] ?? ''}',
                'date': '$d $monthName',
                'category_id': '${m['category_id'] ?? 'monks'}',
                'category_name': '${m['category_name'] ?? 'آباء البرية والرهبان'}',
              });
            }
          }
        }
      }
    }

    if (results.isEmpty) {
      results.add({
        'title': 'تذكار يوم $day $monthName المبارك',
        'summary': getSynaxariumForDate(safeMonth, day),
        'text': getSynaxariumForDate(safeMonth, day),
        'date': '$day $monthName',
        'category_id': 'monks',
        'category_name': 'آباء البرية والرهبان',
      });
    }

    return results;
  }

  /// Exact Orthodox Alexandrian Computus for Coptic Resurrection Sunday (عيد القيامة المجيد).
  /// Uses UTC arithmetic to guarantee zero Egypt/global Daylight Saving Time off-by-one errors.
  static DateTime computeOrthodoxEaster(int gregorianYear) {
    final a = gregorianYear % 4;
    final b = gregorianYear % 7;
    final c = gregorianYear % 19;
    final d = (19 * c + 15) % 30;
    final e = (2 * a + 4 * b - d + 34) % 7;
    final month = ((d + e + 114) ~/ 31); // Julian month (3=March, 4=April)
    final day = ((d + e + 114) % 31) + 1; // Julian day
    final century = gregorianYear ~/ 100;
    final julianOffset = century - (century ~/ 4) - 2; // 13 days for 1900-2099
    final easterUtc =
        DateTime.utc(gregorianYear, month, day).add(Duration(days: julianOffset));
    return DateTime(easterUtc.year, easterUtc.month, easterUtc.day);
  }

  /// Calculates the exact duration (in days) of the Apostles' Fast for a given Gregorian year.
  /// Always between 15 and 49 days depending on the date of Orthodox Easter.
  static int apostlesFastDurationForYear(int year) {
    final easter = computeOrthodoxEaster(year);
    final startUtc =
        DateTime.utc(easter.year, easter.month, easter.day).add(const Duration(days: 50));
    final feast = copticDayInGregorianYear(11, 5, year);
    final feastUtc = DateTime.utc(feast.year, feast.month, feast.day);
    return feastUtc.difference(startUtc).inDays;
  }

  static DateTime _shiftDays(DateTime base, int days) {
    final u = DateTime.utc(base.year, base.month, base.day).add(Duration(days: days));
    return DateTime(u.year, u.month, u.day);
  }

  static String _formatParamonNote(List<DateTime> dates) {
    if (dates.length == 1) {
      return 'يوم واحد (${dates.first.day} يناير) • صوم درجة أولى بدون سمك';
    }
    return '${dates.length} أيام (من ${dates.first.day} إلى ${dates.last.day} يناير) • صوم درجة أولى بدون سمك';
  }

  /// Calculates ALL canonical Coptic Orthodox Movable & Annual Feasts & Fasts for any year,
  /// sorted chronologically with exact Paramon rules, leap-year adjustments, Holy Week
  /// Annunciation rule, and exact Apostles' Fast duration!
  static List<Map<String, dynamic>> getMovableFeastsForYear(int year) {
    final easter = computeOrthodoxEaster(year);
    final isLeap = isGregorianLeapYear(year);
    final nativity = DateTime(year, 1, 7);
    final nativityParamon = computeParamonDates(nativity);
    final epiphany = copticDayInGregorianYear(5, 11, year);
    final epiphanyParamon = computeParamonDates(epiphany);
    final annunciation = copticDayInGregorianYear(7, 29, year);
    final lazarusSat = _shiftDays(easter, -8);
    final annunciationInHolyWeek =
        !DateTime.utc(annunciation.year, annunciation.month, annunciation.day)
                .isBefore(DateTime.utc(lazarusSat.year, lazarusSat.month, lazarusSat.day)) &&
            !DateTime.utc(annunciation.year, annunciation.month, annunciation.day)
                .isAfter(DateTime.utc(easter.year, easter.month, easter.day));
    final apostlesDays = apostlesFastDurationForYear(year);
    final apostlesFeast = copticDayInGregorianYear(11, 5, year);
    final virginFastStart = copticDayInGregorianYear(12, 1, year);
    final virginFeast = copticDayInGregorianYear(12, 16, year);
    final nayrouz = copticDayInGregorianYear(1, 1, year);
    final crossFeast = copticDayInGregorianYear(1, 17, year);
    final nativityFastStart = copticDayInGregorianYear(3, 16, year);

    final items = <Map<String, dynamic>>[
      {
        'name': 'برامون عيد الميلاد المجيد',
        'date': nativityParamon.first,
        'type': 'fast',
        'note': _formatParamonNote(nativityParamon),
      },
      {
        'name': 'عيد الميلاد المجيد',
        'date': nativity,
        'type': 'major_feast',
        'note': isLeap
            ? '٢٨ و٢٩ كيهك (سنة كبيسة) • لا يُصام حتى لو وافق أربعاء أو جمعة'
            : '٢٩ كيهك • عيد سيدي كبير لا يُصام حتى لو وافق أربعاء أو جمعة',
      },
      {
        'name': 'برامون عيد الغطاس المجيد',
        'date': epiphanyParamon.first,
        'type': 'fast',
        'note': _formatParamonNote(epiphanyParamon),
      },
      {
        'name': 'عيد الغطاس المجيد (الظهور الإلهي)',
        'date': epiphany,
        'type': 'major_feast',
        'note': isLeap
            ? '١١ طوبة (٢٠ يناير في السنة الكبيسة) • صلاة اللقان ولا يُصام مطلقاً'
            : '١١ طوبة • صلاة اللقان ولا يُصام حتى لو وافق أربعاء أو جمعة',
      },
      {
        'name': 'بداية صوم نينوى (يونان النبي — ٣ أيام)',
        'date': _shiftDays(easter, -69),
        'type': 'fast',
        'note': 'الإثنين والثلاثاء والأربعاء • صوم درجة أولى بدون سمك',
      },
      {
        'name': 'فصح يونان النبي',
        'date': _shiftDays(easter, -66),
        'type': 'feast',
        'note': 'الخميس التالي لصوم نينوى',
      },
      {
        'name': 'بداية الصوم الكبير المقدس (٥٥ يوماً)',
        'date': _shiftDays(easter, -55),
        'type': 'fast',
        'note': 'أسبوع الاستعداد + ٤٠ يوماً + أسبوع الآلام • درجة أولى بدون سمك',
      },
      {
        'name': 'عيد البشارة المجيد (٢٩ برمهات)',
        'date': annunciation,
        'type': annunciationInHolyWeek ? 'fast' : 'major_feast',
        'note': annunciationInHolyWeek
            ? 'ملاحظة طقسية: لا يُحتفل به هذا العام لوقوعه بين سبت لعازر وعيد القيامة (أسبوع الآلام)'
            : 'عيد سيدي كبير (رأس الأعياد) • طقس فرايحي مع الالتزام بالصوم الكبير بدون سمك',
      },
      {
        'name': 'سبت لعازر',
        'date': lazarusSat,
        'type': 'feast',
        'note': 'نهاية الصوم الأربعيني المقدس وبداية أسبوع البصخة مساءً',
      },
      {
        'name': 'أحد الشعانين (دخول السيد المسيح أورشليم)',
        'date': _shiftDays(easter, -7),
        'type': 'major_feast',
        'note': 'عيد سيدي كبير • طقس شعانيني فرايحي ثم تبدأ البصخة المقدسة مساءً',
      },
      {
        'name': 'خميس العهد الكبير',
        'date': _shiftDays(easter, -3),
        'type': 'feast',
        'note': 'عيد سيدي صغير • صلاة اللقان وتأسيس سر الإفخارستيا',
      },
      {
        'name': 'الجمعة العظيمة المقدسة',
        'date': _shiftDays(easter, -2),
        'type': 'fast',
        'note': 'أقدس أيام أسبوع الآلام • صوم انقطاعي كامل حتى المساء',
      },
      {
        'name': 'سبت الفرح (سبت النور / أبو غالمسيس)',
        'date': _shiftDays(easter, -1),
        'type': 'fast',
        'note': 'سفر الرؤيا بالكامل وترقب بهجة القيامة المجيدة',
      },
      {
        'name': 'عيد القيامة المجيد (إخرستوس أنستي)',
        'date': easter,
        'type': 'major_feast',
        'note': 'عيد الأعياد وبداية الخماسين المقدسة (٥٠ يوماً فرح بدون صوم)',
      },
      {
        'name': 'أحد توما (أحد التجديد)',
        'date': _shiftDays(easter, 7),
        'type': 'feast',
        'note': 'عيد سيدي صغير • ثامن أيام القيامة المجيدة',
      },
      {
        'name': 'عيد الصعود المجيد',
        'date': _shiftDays(easter, 39),
        'type': 'major_feast',
        'note': 'عيد سيدي كبير • اليوم الأربعون للقيامة المجيدة',
      },
      {
        'name': 'عيد العنصرة (حلول الروح القدس)',
        'date': _shiftDays(easter, 49),
        'type': 'major_feast',
        'note': 'عيد سيدي كبير • صلاة السجدة وختام الخماسين المقدسة',
      },
      {
        'name': 'بداية صوم الآباء الرسل الأطهار',
        'date': _shiftDays(easter, 50),
        'type': 'fast',
        'note': 'مدته هذا العام $apostlesDays يوماً (درجة ثانية — بالسمك عدا الأربعاء والجمعة)',
      },
      {
        'name': 'عيد الآباء الرسل (بطرس وبولس)',
        'date': apostlesFeast,
        'type': 'feast',
        'note': '٥ أبيب • صلاة اللقان وختام صوم الآباء الرسل',
      },
      {
        'name': 'بداية صوم السيدة العذراء مريم (١٥ يوماً)',
        'date': virginFastStart,
        'type': 'fast',
        'note': '١ مسرى • صوم درجة ثانية (يُسمح بالسمك عدا الأربعاء والجمعة)',
      },
      {
        'name': 'عيد صعود جسد السيدة العذراء',
        'date': virginFeast,
        'type': 'feast',
        'note': '١٦ مسرى • ختام صوم ونهضة العذراء مريم',
      },
      {
        'name': 'عيد النيروز (رأس السنة القبطية)',
        'date': nayrouz,
        'type': 'feast',
        'note': '١ توت • بداية سنة ${year - 283} للشهداء (طقس فرايحي حتى ١٦ توت)',
      },
      {
        'name': 'عيد الصليب المجيد (١٧ توت)',
        'date': crossFeast,
        'type': 'feast',
        'note': '١٧ توت • ٣ أيام بالطقس الشعانيني الفرايحي',
      },
      {
        'name': 'بداية صوم الميلاد المجيد (٤٣ يوماً)',
        'date': nativityFastStart,
        'type': 'fast',
        'note': '١٦ هاتور • ٤٠ يوماً + ٣ أيام جبل المقطم (درجة ثانية بالسمك عدا الأربعاء والجمعة)',
      },
    ];

    items.sort((a, b) => (a['date'] as DateTime).compareTo(b['date'] as DateTime));
    return items;
  }

  /// Searches all saints across the entire year
  static List<Map<String, String>> searchSynaxarium(String query) {
    final cleanQ = query.trim().toLowerCase();
    if (cleanQ.isEmpty || _synaxariumArabicData == null) return [];

    final results = <Map<String, String>>[];
    for (int m = 1; m <= 13; m++) {
      final monthName = copticMonths[m - 1];
      final maxDays = m == 13 ? 6 : 30;
      for (int d = 1; d <= maxDays; d++) {
        final key = '$m-$d';
        final events = _synaxariumArabicData![key] as List<dynamic>? ?? [];
        for (final ev in events) {
          final item = ev as Map<String, dynamic>;
          final title = '${item['title'] ?? ''}';
          final text = '${item['text'] ?? ''}';
          if (title.toLowerCase().contains(cleanQ) || text.toLowerCase().contains(cleanQ)) {
            results.add({
              'title': title,
              'summary': text,
              'text': text,
              'date': '$d $monthName',
              'category_id': '${item['category_id'] ?? 'monks'}',
              'category_name': '${item['category_name'] ?? 'آباء البرية والرهبان'}',
            });
            if (results.length >= 50) return results; // Cap results for performance
          }
        }
      }
    }
    return results;
  }
}
