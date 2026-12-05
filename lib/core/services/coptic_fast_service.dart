import 'coptic_calendar_service.dart';

class CopticFastStatus {
  final bool isFastingToday;
  final String title;
  final String degree; // 'صوم من الدرجة الأولى', 'صوم من الدرجة الثانية', 'يوم فطر / فرح روحي'
  final bool fishAllowed;
  final String abstinenceGuide;
  final String nextFeastName;
  final int daysToNextFeast;
  final String spiritualMessage;

  const CopticFastStatus({
    required this.isFastingToday,
    required this.title,
    required this.degree,
    required this.fishAllowed,
    required this.abstinenceGuide,
    required this.nextFeastName,
    required this.daysToNextFeast,
    required this.spiritualMessage,
  });
}

class CopticFastService {
  /// All 7 canonical fasts of the Coptic Orthodox Church (الأصوام الكنسية السبعة)
  /// for accurate reference inside «الأعياد والأصوام».
  static const List<Map<String, String>> canonicalCopticFasts = [
    {
      'name': 'الصوم الكبير المقدس (الأربعيني + أسبوع الاستعداد + البصخة)',
      'duration': '٥٥ يوماً',
      'degree': 'درجة أولى (أقدس أصوام الكنيسة)',
      'fish': 'بدون سمك نهائياً',
      'timing': 'ينتهي بعيد القيامة المجيد (متحرك سنوياً)',
      'meaning':
          'أسبوع الاستعداد + ٤٠ يوماً تشبهاً بصوم السيد المسيح على الجبل + أسبوع الآلام (البصخة المقدسة).',
    },
    {
      'name': 'صوم الأربعاء والجمعة الأسبوعي',
      'duration': 'يومان أسبوعياً طوال السنة (ما عدا الخماسين وعيدي الميلاد والغطاس)',
      'degree': 'درجة أولى',
      'fish': 'بدون سمك',
      'timing': 'كل أربعاء وجمعة على مدار العام',
      'meaning':
          'الأربعاء تذكار التآمر على السيد المسيح، والجمعة تذكار صلبه وفدائه، ولا يُصامان في الخماسين أو عيدي الميلاد والغطاس.',
    },
    {
      'name': 'برامون عيدَي الميلاد والغطاس',
      'duration': 'يوم واحد (أو يومان إذا وافق العيد أحداً، أو ٣ أيام إذا وافق اثنين)',
      'degree': 'درجة أولى',
      'fish': 'بدون سمك',
      'timing': 'قبل عيد الميلاد (٧ يناير) وقبل عيد الغطاس (١١ طوبة)',
      'meaning':
          'استعداد نسكي روحي عميق لاستقبال التجسد الإلهي والظهور الإلهي في نهر الأردن.',
    },
    {
      'name': 'صوم نينوى (يونان النبي)',
      'duration': '٣ أيام (الإثنين والثلاثاء والأربعاء)',
      'degree': 'درجة أولى',
      'fish': 'بدون سمك',
      'timing': 'قبل بداية الصوم الكبير بأسبوعين (متحرك)',
      'meaning':
          'تذكار توبة أهل نينوى وخلاص يونان النبي من جوف الحوت رمزاً لقيامة المسيح في اليوم الثالث.',
    },
    {
      'name': 'صوم الميلاد المجيد',
      'duration': '٤٣ يوماً (٤٠ يوماً + ٣ أيام تذكار نقل جبل المقطم)',
      'degree': 'درجة ثانية',
      'fish': 'يُسمح بالسمك (ما عدا الأربعاء والجمعة وأيام البرامون)',
      'timing': 'من ١٦ هاتور (٢٥/٢٦ نوفمبر) حتى ليلة عيد الميلاد (٧ يناير)',
      'meaning':
          'استعداد لاستقبال ميلاد ربنا يسوع المسيح على مثال صوم موسى النبي ٤٠ يوماً قبل استلام لوحي الشريعة.',
    },
    {
      'name': 'صوم الآباء الرسل الأطهار',
      'duration': 'متغير سنوياً (بين ١٥ و ٤٩ يوماً حسب موعد القيامة)',
      'degree': 'درجة ثانية',
      'fish': 'يُسمح بالسمك (ما عدا الأربعاء والجمعة)',
      'timing': 'يبدأ الإثنين التالي لعيد العنصرة وينتهي بعيد الرسل (٥ أبيب / ١٢ يوليو)',
      'meaning':
          'أول صوم صامته الكنيسة بعد حلول الروح القدس من أجل الكرازة والخدمة وانتشار الإنجيل.',
    },
    {
      'name': 'صوم السيدة العذراء مريم',
      'duration': '١٥ يوماً',
      'degree': 'درجة ثانية',
      'fish': 'يُسمح بالسمك (ما عدا الأربعاء والجمعة) وكثيرون يصومونه بنسك خاص',
      'timing': 'من ١ مسرى (٧ أغسطس) حتى ١٥ مسرى، والعيد ١٦ مسرى (٢٢ أغسطس)',
      'meaning':
          'صوم شعبي محبب جداً يختم بتذكار إعلان صعود جسد السيدة العذراء الطاهر إلى السماء.',
    },
  ];

  static DateTime _shiftDays(DateTime base, int days) {
    final u = DateTime.utc(base.year, base.month, base.day).add(Duration(days: days));
    return DateTime(u.year, u.month, u.day);
  }

  /// Returns ALL 7 canonical Coptic Orthodox fasts for [year] with exact,
  /// Computus-calculated Gregorian start & end dates (plus leap-year & Paramon rules).
  static List<Map<String, dynamic>> getCanonicalFastsForYear(int year) {
    final easter = CopticCalendarService.computeOrthodoxEaster(year);
    final nativity = DateTime(year, 1, 7);
    final nativityParamon = CopticCalendarService.computeParamonDates(nativity);
    final epiphany = CopticCalendarService.copticDayInGregorianYear(5, 11, year);
    final epiphanyParamon = CopticCalendarService.computeParamonDates(epiphany);

    final jonahStart = _shiftDays(easter, -69);
    final jonahEnd = _shiftDays(easter, -67);
    final jonahPassover = _shiftDays(easter, -66);

    final greatLentStart = _shiftDays(easter, -55);
    final greatLentEnd = _shiftDays(easter, -1);

    final pentecost = _shiftDays(easter, 49);
    final apostlesStart = _shiftDays(easter, 50);
    final apostlesFeast = CopticCalendarService.copticDayInGregorianYear(11, 5, year);
    final apostlesEnd = _shiftDays(apostlesFeast, -1);
    final apostlesDays = CopticCalendarService.apostlesFastDurationForYear(year);

    final virginStart = CopticCalendarService.copticDayInGregorianYear(12, 1, year);
    final virginEnd = CopticCalendarService.copticDayInGregorianYear(12, 15, year);
    final virginFeast = CopticCalendarService.copticDayInGregorianYear(12, 16, year);

    final nativityFastStart = CopticCalendarService.copticDayInGregorianYear(3, 16, year);
    final nextNativity = DateTime(year + 1, 1, 7);
    final nativityFastEnd = DateTime(year + 1, 1, 6);

    return [
      {
        'id': 'great_lent',
        'name': 'الصوم الكبير المقدس (الأربعيني + أسبوع الاستعداد + البصخة)',
        'duration': '٥٥ يوماً',
        'degree': 'درجة أولى (أقدس أصوام الكنيسة)',
        'fish': 'بدون سمك نهائياً',
        'startDate': greatLentStart,
        'endDate': greatLentEnd,
        'feastDate': easter,
        'feastName': 'عيد القيامة المجيد',
        'meaning':
            'أسبوع الاستعداد + ٤٠ يوماً تشبهاً بصوم السيد المسيح على الجبل + أسبوع الآلام (البصخة المقدسة).',
      },
      {
        'id': 'jonah',
        'name': 'صوم نينوى (يونان النبي)',
        'duration': '٣ أيام (الإثنين والثلاثاء والأربعاء)',
        'degree': 'درجة أولى',
        'fish': 'بدون سمك',
        'startDate': jonahStart,
        'endDate': jonahEnd,
        'feastDate': jonahPassover,
        'feastName': 'فصح يونان النبي',
        'meaning':
            'تذكار توبة أهل نينوى وخلاص يونان النبي من جوف الحوت رمزاً لقيامة المسيح في اليوم الثالث.',
      },
      {
        'id': 'apostles',
        'name': 'صوم الآباء الرسل الأطهار',
        'duration': '$apostlesDays يوماً (سنة $year)',
        'degree': 'درجة ثانية',
        'fish': 'يُسمح بالسمك (ما عدا الأربعاء والجمعة)',
        'startDate': apostlesStart,
        'endDate': apostlesEnd,
        'feastDate': apostlesFeast,
        'feastName': 'عيد الآباء الرسل (٥ أبيب)',
        'meaning':
            'أول صوم صامته الكنيسة بعد حلول الروح القدس من أجل الكرازة والخدمة وانتشار الإنجيل.',
      },
      {
        'id': 'virgin_mary',
        'name': 'صوم السيدة العذراء مريم',
        'duration': '١٥ يوماً',
        'degree': 'درجة ثانية',
        'fish': 'يُسمح بالسمك (ما عدا الأربعاء والجمعة) وكثيرون يصومونه بنسك خاص',
        'startDate': virginStart,
        'endDate': virginEnd,
        'feastDate': virginFeast,
        'feastName': 'عيد صعود جسد السيدة العذراء (١٦ مسرى)',
        'meaning':
            'صوم شعبي محبب جداً يختم بتذكار إعلان صعود جسد السيدة العذراء الطاهر إلى السماء.',
      },
      {
        'id': 'nativity',
        'name': 'صوم الميلاد المجيد',
        'duration': '٤٣ يوماً (٤٠ يوماً + ٣ أيام تذكار نقل جبل المقطم)',
        'degree': 'درجة ثانية',
        'fish': 'يُسمح بالسمك (ما عدا الأربعاء والجمعة وأيام البرامون)',
        'startDate': nativityFastStart,
        'endDate': nativityFastEnd,
        'feastDate': nextNativity,
        'feastName': 'عيد الميلاد المجيد (${year + 1})',
        'meaning':
            'استعداد لاستقبال ميلاد ربنا يسوع المسيح على مثال صوم موسى النبي ٤٠ يوماً قبل استلام لوحي الشريعة.',
      },
      {
        'id': 'paramon',
        'name': 'برامون عيدَي الميلاد والغطاس',
        'duration':
            'الميلاد: ${nativityParamon.length == 1 ? "يوم واحد" : "${nativityParamon.length} أيام"} • الغطاس: ${epiphanyParamon.length == 1 ? "يوم واحد" : "${epiphanyParamon.length} أيام"}',
        'degree': 'درجة أولى',
        'fish': 'بدون سمك',
        'startDate': nativityParamon.first,
        'endDate': nativityParamon.last,
        'secondStartDate': epiphanyParamon.first,
        'secondEndDate': epiphanyParamon.last,
        'meaning':
            'استعداد نسكي روحي عميق لاستقبال التجسد الإلهي والظهور الإلهي في نهر الأردن.',
      },
      {
        'id': 'wed_fri',
        'name': 'صوم الأربعاء والجمعة الأسبوعي',
        'duration': 'يومان أسبوعياً طوال السنة',
        'degree': 'درجة أولى',
        'fish': 'بدون سمك',
        'noFastStartDate': easter,
        'noFastEndDate': pentecost,
        'meaning':
            'الأربعاء تذكار التآمر على السيد المسيح، والجمعة تذكار صلبه وفدائه، ولا يُصامان في الخماسين أو عيدي الميلاد والغطاس.',
      },
    ];
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static int _daysBetween(DateTime from, DateTime to) {
    final fromUtc = DateTime.utc(from.year, from.month, from.day);
    final toUtc = DateTime.utc(to.year, to.month, to.day);
    return toUtc.difference(fromUtc).inDays;
  }

  static CopticFastStatus getTodayFastStatus([DateTime? date]) {
    final now = date ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayUtc = DateTime.utc(today.year, today.month, today.day);
    final coptic = CopticCalendarService.fromGregorian(today);
    final easter = CopticCalendarService.computeOrthodoxEaster(today.year);
    final easterUtc = DateTime.utc(easter.year, easter.month, easter.day);

    final nativityFeast = DateTime(today.year, 1, 7);
    final epiphanyFeast =
        CopticCalendarService.copticDayInGregorianYear(5, 11, today.year);
    final nativityParamon =
        CopticCalendarService.computeParamonDates(nativityFeast);
    final epiphanyParamon =
        CopticCalendarService.computeParamonDates(epiphanyFeast);

    final jonahStartUtc = easterUtc.subtract(const Duration(days: 69));
    final jonahEndUtc = easterUtc.subtract(const Duration(days: 67));
    final jonahPassoverUtc = easterUtc.subtract(const Duration(days: 66));
    final greatLentStartUtc = easterUtc.subtract(const Duration(days: 55));
    final ascensionUtc = easterUtc.add(const Duration(days: 39));
    final pentecostSundayUtc = easterUtc.add(const Duration(days: 49));
    final apostlesFastStartUtc = easterUtc.add(const Duration(days: 50));
    final apostlesFeast =
        CopticCalendarService.copticDayInGregorianYear(11, 5, today.year);
    final apostlesFeastUtc =
        DateTime.utc(apostlesFeast.year, apostlesFeast.month, apostlesFeast.day);

    final isWedOrFri = todayUtc.weekday == DateTime.wednesday ||
        todayUtc.weekday == DateTime.friday;

    // 1. Major Non-Fasting Fixed Feasts (NEVER fasted even on Wednesday or Friday!)
    // Nativity is Jan 7 (29 Kiahk normal / 28-29 Kiahk leap year — Jan 8 is also 29 Kiahk in leap years)
    final isNativityFeast = (today.month == 1 && today.day == 7) ||
        (CopticCalendarService.isGregorianLeapYear(today.year) &&
            today.month == 1 &&
            today.day == 8);
    if (isNativityFeast) {
      final remToEpiphany = _daysBetween(today, epiphanyFeast).clamp(1, 20);
      return CopticFastStatus(
        isFastingToday: false,
        title: 'عيد الميلاد المجيد (لا صوم اليوم)',
        degree: 'عيد سيدي كبير — يُفطر فيه حتى لو وافق أربعاء أو جمعة',
        fishAllowed: true,
        abstinenceGuide:
            'لا يُصام عيد الميلاد المجيد مطلقاً حتى لو جاء يوم أربعاء أو جمعة • طقس فرايحي عظيم',
        nextFeastName: 'عيد الغطاس المجيد (١١ طوبة)',
        daysToNextFeast: remToEpiphany,
        spiritualMessage:
            'المجد لله في الأعالي وعلى الأرض السلام وبالناس المسرة! وُلد لنا المخلص.',
      );
    }

    // Epiphany (11 Toba — Jan 19 normal / Jan 20 leap year — NEVER fasted even on Wed/Fri!)
    if (_isSameDay(today, epiphanyFeast)) {
      final daysToJonah = jonahStartUtc.difference(todayUtc).inDays.clamp(1, 60);
      return CopticFastStatus(
        isFastingToday: false,
        title: 'عيد الغطاس المجيد — الظهور الإلهي (لا صوم اليوم)',
        degree: 'عيد سيدي كبير — يُفطر فيه حتى لو وافق أربعاء أو جمعة',
        fishAllowed: true,
        abstinenceGuide:
            'لا يُصام عيد الغطاس المجيد مطلقاً حتى لو جاء يوم أربعاء أو جمعة • تُصلى فيه صلاة اللقان',
        nextFeastName: 'بداية صوم نينوى (يونان النبي)',
        daysToNextFeast: daysToJonah,
        spiritualMessage:
            'هذا هو ابني الحبيب الذي به سررت — بركة الظهور الإلهي تملأ بيتك سلاماً.',
      );
    }

    // 2. Paramon of Nativity (1, 2, or 3 days depending on Nativity weekday)
    if (nativityParamon.any((d) => _isSameDay(d, today))) {
      final rem = _daysBetween(today, nativityFeast).clamp(1, 3);
      return CopticFastStatus(
        isFastingToday: true,
        title: 'برامون عيد الميلاد المجيد',
        degree: 'صوم من الدرجة الأولى (البرامون)',
        fishAllowed: false,
        abstinenceGuide:
            'صوم انقطاعي ونباتي بدون سمك (${nativityParamon.length == 1 ? "يوم واحد" : "${nativityParamon.length} أيام"}) استعداداً لاستقبال ميلاد المخلص',
        nextFeastName: 'عيد الميلاد المجيد (٧ يناير)',
        daysToNextFeast: rem,
        spiritualMessage:
            'استعد بقلب متضع كالمذود ليولد فيه ملك السلام ربنا يسوع المسيح.',
      );
    }

    // 3. Paramon of Epiphany (1, 2, or 3 days depending on Epiphany weekday)
    if (epiphanyParamon.any((d) => _isSameDay(d, today))) {
      final rem = _daysBetween(today, epiphanyFeast).clamp(1, 3);
      return CopticFastStatus(
        isFastingToday: true,
        title: 'برامون عيد الغطاس المجيد',
        degree: 'صوم من الدرجة الأولى (البرامون)',
        fishAllowed: false,
        abstinenceGuide:
            'صوم انقطاعي ونباتي بدون سمك (${epiphanyParamon.length == 1 ? "يوم واحد" : "${epiphanyParamon.length} أيام"}) استعداداً لعيد الظهور الإلهي',
        nextFeastName: 'عيد الغطاس المجيد (١١ طوبة)',
        daysToNextFeast: rem,
        spiritualMessage:
            'هيّئ قلبك بالتوبة والنقاوة لتنال نعمة الاستنارة الروحية في عيد الغطاس.',
      );
    }

    // 4. Jonah's Fast (3 days: Mon, Tue, Wed)
    if (!todayUtc.isBefore(jonahStartUtc) && !todayUtc.isAfter(jonahEndUtc)) {
      final rem = jonahPassoverUtc.difference(todayUtc).inDays.clamp(1, 3);
      return CopticFastStatus(
        isFastingToday: true,
        title: 'صوم نينوى (يونان النبي)',
        degree: 'صوم من الدرجة الأولى',
        fishAllowed: false,
        abstinenceGuide:
            'انقطاع حتى الغروب أو الساعة الثالثة ظهراً • لا يُؤكل فيه السمك',
        nextFeastName: 'فصح يونان',
        daysToNextFeast: rem,
        spiritualMessage:
            'أهل نينوى صاموا بتوبة صادقة فرفع الله عنهم الغضب وأحاطهم بمراحمه.',
      );
    }

    // 5. Great Lent & Holy Week (55 days before Easter)
    if (!todayUtc.isBefore(greatLentStartUtc) && todayUtc.isBefore(easterUtc)) {
      final rem = easterUtc.difference(todayUtc).inDays;
      final isPalmSunday = rem == 7;
      final isHolyWeek = rem <= 6;
      return CopticFastStatus(
        isFastingToday: true,
        title: isPalmSunday
            ? 'أحد الشعانين المبارك (ضمن الصوم الكبير)'
            : (isHolyWeek
                ? 'أسبوع البصخة المقدسة (أسبوع الآلام)'
                : 'الصوم الأربعيني المقدس (الصوم الكبير)'),
        degree: 'صوم من الدرجة الأولى (أقدس أصوام الكنيسة)',
        fishAllowed: false,
        abstinenceGuide: isPalmSunday
            ? 'عيد سيدي كبير بطقس شعانيني فرايحي • يُصام نباتياً بدون سمك ثم تبدأ صلوات البصخة مساءً'
            : 'صوم انقطاعي ونباتي كامل بدون سمك • تتلى فيه النبوات ومطانيات التوبة',
        nextFeastName: 'عيد القيامة المجيد',
        daysToNextFeast: rem,
        spiritualMessage: isHolyWeek
            ? 'اسهر مع المخلص في أسبوع آلامه المقدسة لتفرح بمجد قيامته.'
            : 'الصوم الكبير هو ربيع النفس ورحلة شركة حب نحو الصليب والقيامة.',
      );
    }

    // 6. Holy 50 Days (Pentecost Period - No fasting at all, even Wed/Fri!)
    if (!todayUtc.isBefore(easterUtc) && !todayUtc.isAfter(pentecostSundayUtc)) {
      final isBeforeAscension = todayUtc.isBefore(ascensionUtc);
      final nextName = isBeforeAscension
          ? 'عيد الصعود المجيد'
          : 'عيد العنصرة (حلول الروح القدس)';
      final rem = isBeforeAscension
          ? ascensionUtc.difference(todayUtc).inDays
          : pentecostSundayUtc.difference(todayUtc).inDays;
      return CopticFastStatus(
        isFastingToday: false,
        title: 'أيام الخماسين المقدسة المفرحة',
        degree: 'فترة فرح بالقيامة (لا صوم ولا مطانيات)',
        fishAllowed: true,
        abstinenceGuide:
            'تُعامل الخماسين كأحد واحد متصل من الفرح بالقيامة، فلا يُصام فيها الأربعاء والجمعة.',
        nextFeastName: nextName,
        daysToNextFeast: rem,
        spiritualMessage:
            'إخرستوس آنستي! افرحوا في الرب كل حين ببهجة القيامة.',
      );
    }

    // 7. Apostles' Fast (Starts Monday after Pentecost until 4 Abib / July 11)
    if (!todayUtc.isBefore(apostlesFastStartUtc) &&
        todayUtc.isBefore(apostlesFeastUtc)) {
      final fishToday = !isWedOrFri;
      final rem = apostlesFeastUtc.difference(todayUtc).inDays.clamp(1, 55);
      return CopticFastStatus(
        isFastingToday: true,
        title: 'صوم الآباء الرسل الأطهار',
        degree: 'صوم من الدرجة الثانية (صوم الخدمة والكرازة)',
        fishAllowed: fishToday,
        abstinenceGuide: fishToday
            ? 'يُسمح اليوم بأكل السمك تخفيفاً على المؤمنين (ما عدا الأربعاء والجمعة)'
            : 'اليوم (${todayUtc.weekday == DateTime.wednesday ? "الأربعاء" : "الجمعة"}) يُصام بدون سمك',
        nextFeastName: 'عيد الآباء الرسل (٥ أبيب / ١٢ يوليو)',
        daysToNextFeast: rem,
        spiritualMessage:
            'صوم الآباء الرسل هو أول صوم صامته الكنيسة بعد حلول الروح القدس من أجل الخدمة.',
      );
    }

    // 8. Fast of the Virgin Mary (1 Mesra to 15 Mesra = Aug 7..21)
    if (coptic.month == 12 && coptic.day >= 1 && coptic.day < 16) {
      final rem = 16 - coptic.day;
      final fishToday = !isWedOrFri;
      return CopticFastStatus(
        isFastingToday: true,
        title: 'صوم السيدة العذراء مريم',
        degree: 'صوم من الدرجة الثانية (محبوب جداً لدى الشعب القبطي)',
        fishAllowed: fishToday,
        abstinenceGuide: fishToday
            ? 'يُسمح فيه بالسمك (ما عدا الأربعاء والجمعة)، وكثيرون يصومونه بنسك خاص محبةً في العذراء'
            : 'اليوم (${todayUtc.weekday == DateTime.wednesday ? "الأربعاء" : "الجمعة"}) يُصام بدون سمك',
        nextFeastName: 'عيد إظهار صعود جسد السيدة العذراء (١٦ مسرى)',
        daysToNextFeast: rem,
        spiritualMessage:
            'طوباكِ يا مريم يا أم النور؛ صومك يملأ البيوت نهضات وتماجيد وبركة.',
      );
    }

    // 9. Nativity Fast (16 Hatour to day before Nativity Paramon)
    final isInNativityFast = (coptic.month == 3 && coptic.day >= 16) ||
        (coptic.month == 4 && today.month == 12) ||
        (today.month == 1 && today.day < 7);
    if (isInNativityFast) {
      final nextNativity = today.month == 1
          ? DateTime(today.year, 1, 7)
          : DateTime(today.year + 1, 1, 7);
      final rem = _daysBetween(today, nextNativity).clamp(1, 45);
      final fishToday = !isWedOrFri;
      return CopticFastStatus(
        isFastingToday: true,
        title: 'صوم الميلاد المجيد (٤٣ يوماً)',
        degree: 'صوم من الدرجة الثانية',
        fishAllowed: fishToday,
        abstinenceGuide: fishToday
            ? 'يُسمح اليوم بأكل السمك (ما عدا الأربعاء والجمعة وأيام البرامون)'
            : 'اليوم (${todayUtc.weekday == DateTime.wednesday ? "الأربعاء" : "الجمعة"}) يُصام بدون سمك استعداداً لعيد الميلاد',
        nextFeastName: 'عيد الميلاد المجيد (٧ يناير)',
        daysToNextFeast: rem,
        spiritualMessage:
            'استعد بقلب متضع كالمذود ليولد فيه ملك السلام.',
      );
    }

    // 10. Weekly Wednesday & Friday Fast
    if (isWedOrFri) {
      final dayName =
          todayUtc.weekday == DateTime.wednesday ? 'الأربعاء' : 'الجمعة';
      final daysToSunday = (DateTime.sunday - todayUtc.weekday + 7) % 7;
      return CopticFastStatus(
        isFastingToday: true,
        title: 'صوم يوم $dayName الأسبوعي',
        degree: 'صوم من الدرجة الأولى',
        fishAllowed: false,
        abstinenceGuide:
            'انقطاع حتى الساعة التاسعة قبطية (٣ عصراً) أو حسب إرشاد أب الاعتراف • بدون سمك',
        nextFeastName: 'قداس الأحد القادم',
        daysToNextFeast: daysToSunday == 0 ? 7 : daysToSunday,
        spiritualMessage: todayUtc.weekday == DateTime.wednesday
            ? 'نصوم الأربعاء تذكاراً للتآمر على السيد المسيح، طالبين الأمانة له.'
            : 'نصوم الجمعة تذكاراً لصلب وفداء ربنا يسوع المسيح على عود الصليب.',
      );
    }

    // 11. Regular Non-Fasting Day — dynamically compute days to next Wed/Fri!
    final wd = todayUtc.weekday; // 1=Mon, 2=Tue, 4=Thu, 6=Sat, 7=Sun
    final daysToNextWed = (DateTime.wednesday - wd + 7) % 7;
    final daysToNextFri = (DateTime.friday - wd + 7) % 7;
    final nextFastDays =
        daysToNextWed < daysToNextFri ? daysToNextWed : daysToNextFri;
    final nextFastLabel = daysToNextWed < daysToNextFri
        ? 'صوم الأربعاء الأسبوعي'
        : 'صوم الجمعة الأسبوعي';

    return CopticFastStatus(
      isFastingToday: false,
      title: 'يوم سنوي مبارك (غير صيامي)',
      degree: 'يوم فطر وشكر لله',
      fishAllowed: true,
      abstinenceGuide:
          'لا يوجد صوم انقطاعي اليوم (إلا للمتقدمين للتناول في القداس الإلهي)',
      nextFeastName: nextFastLabel,
      daysToNextFeast: nextFastDays,
      spiritualMessage:
          'كلوا واشربوا بشكر لمجد الله، واجعلوا يومكم مملوءاً بالصلاة والمحبة.',
    );
  }
}
