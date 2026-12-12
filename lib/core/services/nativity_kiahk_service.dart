import 'package:shared_preferences/shared_preferences.dart';
import 'coptic_calendar_service.dart';

class NativitySeasonStatus {
  final bool isNativityFast;
  final bool isNativityFeast;
  final bool isKiahkMonth;
  final int fastDayNumber; // 1..43 during fast, 43 on feast
  final int totalFastDays;
  final int daysUntilNativity; // 0 on Jan 7
  final int currentKiahkSundayIndex; // 0..3
  final String copticDateLabel;
  final String headlineAr;
  final String subtitleAr;

  const NativitySeasonStatus({
    required this.isNativityFast,
    required this.isNativityFeast,
    required this.isKiahkMonth,
    required this.fastDayNumber,
    this.totalFastDays = 43,
    required this.daysUntilNativity,
    required this.currentKiahkSundayIndex,
    required this.copticDateLabel,
    required this.headlineAr,
    required this.subtitleAr,
  });

  bool get isActiveSeason => isNativityFast || isNativityFeast || isKiahkMonth;
}

class NativityStarDay {
  final int day;
  final String title;
  final String prophecyVerse;
  final String prophecyRef;
  final String reflection;
  final String practice;

  const NativityStarDay({
    required this.day,
    required this.title,
    required this.prophecyVerse,
    required this.prophecyRef,
    required this.reflection,
    required this.practice,
  });
}

class KiahkSundayInfo {
  final int index;
  final String title;
  final String subtitle;
  final String gospelRef;
  final String keyVerse;
  final String theme;
  final String spiritualTakeaway;

  const KiahkSundayInfo({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.gospelRef,
    required this.keyVerse,
    required this.theme,
    required this.spiritualTakeaway,
  });
}

class KiahkVigilStep {
  final String orderLabel;
  final String title;
  final String copticName;
  final String explanation;

  const KiahkVigilStep({
    required this.orderLabel,
    required this.title,
    required this.copticName,
    required this.explanation,
  });
}

class VirginMarySymbol {
  final String title;
  final String copticTitle;
  final String bibleRef;
  final String meaning;

  const VirginMarySymbol({
    required this.title,
    required this.copticTitle,
    required this.bibleRef,
    required this.meaning,
  });
}

class KiahkMadeeha {
  final String id;
  final String title;
  final String subtitle;
  final String occasion;
  final List<String> stanzas;

  const KiahkMadeeha({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.occasion,
    required this.stanzas,
  });
}

class PriestKiahkChant {
  final String title;
  final String timing;
  final String copticText;
  final String arabicText;
  final String note;

  const PriestKiahkChant({
    required this.title,
    required this.timing,
    required this.copticText,
    required this.arabicText,
    required this.note,
  });
}

class PriestNativityGreeting {
  final String title;
  final String audience;
  final String body;

  const PriestNativityGreeting({
    required this.title,
    required this.audience,
    required this.body,
  });
}

/// Complete Coptic Nativity Fast (43 Days), Month of Kiahk ("7 & 4" Marian Praise),
/// Four Kiahk Sundays, Daily Bethlehem Stars, Greeting Card Data & Priest Altar Pack.
class NativityKiahkService {
  static const String _kStarsKeyPrefix = 'nativity_lit_stars_v1_';
  static const String _kPraiseCountKey = 'kiahk_marian_praise_count_v1';

  /// Evaluates the exact Coptic liturgical Nativity Fast / Kiahk / Nativity Feast state.
  static NativitySeasonStatus getStatus([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final dateOnly = DateTime(dt.year, dt.month, dt.day);
    final coptic = CopticCalendarService.todayCivil(dateOnly);

    // Determine target Nativity Feast (Jan 7) for this liturgical cycle
    final feastYear = dateOnly.month >= 11 ? dateOnly.year + 1 : dateOnly.year;
    final nativityFeast = DateTime(feastYear, 1, 7);
    final fastStart = nativityFeast.subtract(const Duration(days: 43)); // Nov 25
    final feastEnd = DateTime(feastYear, 1, 10); // Through 2 Toba

    final isKiahk = coptic.month == 4;
    final isFeast =
        !dateOnly.isBefore(nativityFeast) && !dateOnly.isAfter(feastEnd);
    final isFast =
        !dateOnly.isBefore(fastStart) && dateOnly.isBefore(nativityFeast);

    final daysUntil = isFeast
        ? 0
        : nativityFeast.difference(dateOnly).inDays.clamp(0, 365);

    int fastDay = 1;
    if (isFast) {
      fastDay = (dateOnly.difference(fastStart).inDays + 1).clamp(1, 43);
    } else if (isFeast) {
      fastDay = 43;
    } else {
      // Outside the fast, preview day 1 gracefully if user opens manually
      fastDay = 1;
    }

    final sundayIdx = isKiahk ? ((coptic.day - 1) ~/ 7).clamp(0, 3) : 0;

    final String headline;
    final String subtitle;
    if (isFeast) {
      headline = 'إخريستوس آفماسي — المسيح وُلد!';
      subtitle = 'عيد ميلاد مجيد • المجد لله في الأعالي وعلى الأرض السلام';
    } else if (isFast && isKiahk) {
      headline = 'صوم الميلاد وشهر كيهك المبارك';
      subtitle =
          'اليوم $fastDay من ٤٣ • متبقي $daysUntil يوم على عيد الميلاد المجيد';
    } else if (isFast) {
      headline = 'الطريق إلى المزود — صوم الميلاد';
      subtitle =
          'اليوم $fastDay من ٤٣ • متبقي $daysUntil يوم على ليلة عيد الميلاد';
    } else {
      headline = 'رحلة صوم الميلاد وخيمة كيهك';
      subtitle = '٤٣ نجمة وتأمل يومي • سهرة ٧ و ٤ • مدايح العذراء • كروت معايدة';
    }

    return NativitySeasonStatus(
      isNativityFast: isFast,
      isNativityFeast: isFeast,
      isKiahkMonth: isKiahk,
      fastDayNumber: fastDay,
      daysUntilNativity: daysUntil,
      currentKiahkSundayIndex: sundayIdx,
      copticDateLabel: coptic.formatted,
      headlineAr: headline,
      subtitleAr: subtitle,
    );
  }

  static String _seasonYearKey([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final cycleYear = dt.month >= 11 ? dt.year + 1 : dt.year;
    return '$_kStarsKeyPrefix$cycleYear';
  }

  static Future<Set<int>> loadLitStars([DateTime? now]) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_seasonYearKey(now)) ?? const [];
      return list.map(int.tryParse).whereType<int>().toSet();
    } catch (_) {
      return <int>{};
    }
  }

  static Future<Set<int>> toggleStarLit(int day, [DateTime? now]) async {
    final current = await loadLitStars(now);
    if (current.contains(day)) {
      current.remove(day);
    } else {
      current.add(day);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _seasonYearKey(now),
        current.map((e) => e.toString()).toList()..sort(),
      );
    } catch (_) {}
    return current;
  }

  static Future<int> loadKiahkPraiseCount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_kPraiseCountKey) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<int> saveKiahkPraiseCount(int value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kPraiseCountKey, value);
    } catch (_) {}
    return value;
  }

  static NativityStarDay starForDay(int day) {
    final idx = (day - 1).clamp(0, allStars.length - 1);
    return allStars[idx];
  }

  // ===========================================================================
  // 1. ALL 43 DAILY BETHLEHEM STARS (43 DAYS OF NATIVITY FAST)
  // ===========================================================================
  static const List<NativityStarDay> allStars = [
    NativityStarDay(
      day: 1,
      title: 'بداية الطريق نحو المزود',
      prophecyVerse: 'وَأَضَعُ عَدَاوَةً بَيْنَكِ وَبَيْنَ الْمَرْأَةِ، وَبَيْنَ نَسْلِكِ وَنَسْلِهَا. هُوَ يَسْحَقُ رَأْسَكِ.',
      prophecyRef: 'تكوين ٣: ١٥',
      reflection: 'أول وعد إلهي بالخلاص قيل منذ فجر التاريخ؛ الله لم يترك الإنسان وحده، بل بدأ رحلة حبه نحو التجسد منذ اليوم الأول.',
      practice: 'ابدأ صوم الميلاد اليوم بصلاة قصيرة من قلبك ونية نقية: «يا رب هيّئ قلبي ليكون مزوداً ليك».',
    ),
    NativityStarDay(
      day: 2,
      title: 'الأربعون يوماً وثلاثة أيام المقطم',
      prophecyVerse: 'لأَنَّهُ يَقُولُ لَكَ: إِنْ كَانَ لَكُمْ إِيمَانٌ مِثْلُ حَبَّةِ خَرْدَلٍ تَقُولُونَ لِهذَا الْجَبَلِ: انْتَقِلْ مِنْ هُنَا إِلَى هُنَاكَ فَيَنْتَقِلُ.',
      prophecyRef: 'متى ١٧: ٢٠',
      reflection: 'نصوم ٤٠ يوماً مثل موسى النبي قبل استلام لوحي الشريعة لنستقبل الكلمة المتجسد، و٣ أيام تذكاراً لنقل جبل المقطم بالإيمان والصوم.',
      practice: 'سلّم لله اليوم «جبلاً» واحداً يقلقك في صلاتك وثق إن الله قادر يحرّكه في وقته.',
    ),
    NativityStarDay(
      day: 3,
      title: 'نجمة البركة لكل الأمم',
      prophecyVerse: 'وَيَتَبَارَكُ فِي نَسْلِكَ جَمِيعُ أُمَمِ الأَرْضِ.',
      prophecyRef: 'تكوين ٢٢: ١٨',
      reflection: 'المسيح وُلد ليس لفئة صغيرة بل ليكون بركة وفرحاً وسلاماً لكل إنسان يفتح له قلبه.',
      practice: 'ابعث اليوم رسالة تشجيع أو سلام لشخص بقالك فترة متكلمتوش، وكن سبب بركة ليومه.',
    ),
    NativityStarDay(
      day: 4,
      title: 'كوكب يبرز من يعقوب',
      prophecyVerse: 'يَبْرُزُ كَوْكَبٌ مِنْ يَعْقُوبَ، وَيَقُومُ قَضِيبٌ مِنْ إِسْرَائِيلَ.',
      prophecyRef: 'العدد ٢٤: ١٧',
      reflection: 'وسط ليل العالم الحالك يشرق المسيح ككوكب الصبح المنير، يهدي المجوس ويهبنا اتجاهاً واضحاً وسط تشتت الحياة.',
      practice: 'اختر آية واحدة اليوم واحفظها ورددها في سرك كل ما تحس إن يومك مزدحم.',
    ),
    NativityStarDay(
      day: 5,
      title: 'عمانوئيل: الله معنا',
      prophecyVerse: 'هَا الْعَذْرَاءُ تَحْبَلُ وَتَلِدُ ابْناً وَتَدْعُو اسْمَهُ عِمَّانُوئِيلَ.',
      prophecyRef: 'إشعياء ٧: ١٤',
      reflection: 'أعظم تعزية في الدنيا كلها هي الكلمة الواحدة دي: «الله معنا» — مش بعيد فوق السحاب، ده قريب في قلب تعبك وبيتك وشغلك.',
      practice: 'كل ساعة النهارده همسة بسيطة في قلبك: «أنت معايا يا عمانوئيل، مش هخاف».',
    ),
    NativityStarDay(
      day: 6,
      title: 'بيت لحم أفراتة الصغيرة',
      prophecyVerse: 'أَمَّا أَنْتِ يَا بَيْتَ لَحْمَ أَفْرَاتَةَ، وَأَنْتِ صَغِيرَةٌ... فَمِنْكِ يَخْرُجُ لِي الَّذِي يَكُونُ مُتَسَلِّطاً.',
      prophecyRef: 'ميخا ٥: ٢',
      reflection: 'الله لا يبحث عن القصور الضخمة بل عن الأماكن الصغيرة المتضعة مثل بيت لحم؛ اتضاعك هو بالظبط المكان اللي يحب المسيح يسكن فيه.',
      practice: 'اعمل خدمة بسيطة في البيت أو الكنيسة النهارده في هدوء من غير ما حد ياخد باله.',
    ),
    NativityStarDay(
      day: 7,
      title: 'رئيس السلام',
      prophecyVerse: 'لأَنَّهُ يُولَدُ لَنَا وَلَدٌ وَنُعْطَى ابْناً... وَيُدْعَى اسْمُهُ عَجِيباً، مُشِيراً، إِلهاً قَدِيراً، أَباً أَبَدِيّاً، رَئِيسَ السَّلاَمِ.',
      prophecyRef: 'إشعياء ٩: ٦',
      reflection: 'السلام ليس غياب المشاكل، بل حضور «رئيس السلام» داخل قلبك وسط العاصفة.',
      practice: 'تنازل عن جدال أو عصبية واحدة اليوم من أجل حفظ سلام بيتك وقلبك.',
    ),
    NativityStarDay(
      day: 8,
      title: 'النور العظيم في الظلمة',
      prophecyVerse: 'الشَّعْبُ السَّالِكُ فِي الظُّلْمَةِ أَبْصَرَ نُوراً عَظِيماً.',
      prophecyRef: 'إشعياء ٩: ٢',
      reflection: 'مهما كانت الفترة اللي فاتت تقيلة أو مظلمة، ميلاد المسيح بيعلن إن الظلمة عمرها ما هتقدر تغلب النور.',
      practice: 'اشكر ربنا في صلاة النوم على ٣ نعم صغيرة حصلتلك النهارده حتى لو يومك كان صعب.',
    ),
    NativityStarDay(
      day: 9,
      title: 'أصل يسى والغصن المثمر',
      prophecyVerse: 'وَيَخْرُجُ قَضِيبٌ مِنْ جِذْعِ يَسَّى، وَيَنْبُتُ غُصْنٌ مِنْ أُصُولِهِ.',
      prophecyRef: 'إشعياء ١١: ١',
      reflection: 'حتى الجذع اليابس اللي يبان مفيهوش أمل، ربنا يقدر ينبت منه حياة جديدة ومثمرة.',
      practice: 'صلّي النهارده من أجل شخص يمر بيأس أو ضيقة، واطلب له رجاء متجدد.',
    ),
    NativityStarDay(
      day: 10,
      title: 'روح الحكمة والفهم',
      prophecyVerse: 'وَيَحُلُّ عَلَيْهِ رُوحُ الرَّبِّ، رُوحُ الْحِكْمَةِ وَالْفَهْمِ، رُوحُ الْمَشُورَةِ وَالْقُوَّةِ.',
      prophecyRef: 'إشعياء ١١: ٢',
      reflection: 'في كل قرار محيّرك، اطلب مشورة المسيح في صلاة هادية قبل ما تتسرع بالكلام أو الفعل.',
      practice: 'خُد ٥ دقايق صمت تام النهارده قبل أهم قرار أو مكالمة واطلب حكمة الله.',
    ),
    NativityStarDay(
      day: 11,
      title: 'دخول العذراء الهيكل (٣ كيهك)',
      prophecyVerse: 'اسْمَعِي يَا بِنْتُ وَانْظُرِي وَأَمِيلِي أُذُنَكِ... فَيَشْتَهِيَ الْمَلِكُ حُسْنَكِ.',
      prophecyRef: 'مزمور ٤٥: ١٠–١١',
      reflection: 'من طفولتها عاشت السيدة العذراء في هيكل الله تتغذى بكلمته وصلاة التسبيح، فتأهّلت لتصير هيكل الله الحي.',
      practice: 'اقرأ مزمور ٤٥ ببطء وتأمل كيف تُقدّس بيتك ليكون هيكلاً هادئاً لله.',
    ),
    NativityStarDay(
      day: 12,
      title: 'العليقة المشتعلة بالنار',
      prophecyVerse: 'فَنَظَرَ وَإِذَا الْعُلَّيْقَةُ تَتَوَقَّدُ بِالنَّارِ، وَالْعُلَّيْقَةُ لَمْ تَكُنْ تَحْتَرِقُ.',
      prophecyRef: 'خروج ٣: ٢',
      reflection: 'رأت الكنيسة في العليقة رمزاً للعذراء التي حملت نار اللاهوت في بطنها ولم تحترق؛ وبالمثل نعمة الله تسكن فينا لتنيرنا لا لتحرقنا.',
      practice: 'رتّل جزءاً من ثيؤطوكية الخميس أو اقرأ تأمل العليقة في «خيمة كيهك».',
    ),
    NativityStarDay(
      day: 13,
      title: 'المجمرة الذهبية النقية',
      prophecyVerse: 'تَقُومُ صَلاَتِي كَالْبَخُورِ قُدَّامَكَ.',
      prophecyRef: 'مزمور ١٤١: ٢',
      reflection: 'السيدة العذراء هي «تي شوري» المجمرة الذهبية الحاملة الجمر الإلهي؛ وكل قلب نقي يرتفع منه بخور الصلاة والشكر لله.',
      practice: 'صلّي صلاة باكر أو الغروب النهارده بتركيز، وتخيّل صلاتك بترتفع كبخور نقي للسماء.',
    ),
    NativityStarDay(
      day: 14,
      title: 'سلم يعقوب الواصل للسماء',
      prophecyVerse: 'وَإِذَا سُلَّمٌ مَنْصُوبَةٌ عَلَى الأَرْضِ وَرَأْسُهَا يَمَسُّ السَّمَاءَ.',
      prophecyRef: 'تكوين ٢٨: ١٢',
      reflection: 'بالتجسد انفتح الجسر بين الأرض والسماء؛ لم يعد الله بعيداً عنا بل نزل ليصعدنا معه إلى السماويات.',
      practice: 'ارفع قلبك للسماء في وسط انشغال يومك ٣ مرات بصلاة يسوع القصيرة.',
    ),
    NativityStarDay(
      day: 15,
      title: 'أعدّوا طريق الرب',
      prophecyVerse: 'صَوْتُ صَارِخٍ فِي الْبَرِّيَّةِ: أَعِدُّوا طَرِيقَ الرَّبِّ، قَوِّمُوا فِي الْقَفْرِ سَبِيلاً لإِلَهِنَا.',
      prophecyRef: 'إشعياء ٤٠: ٣',
      reflection: 'صوم الميلاد هو وقت تسوية «الجبال والوديان» اللي في قلوبنا — جبال الكبرياء ووديان اليأس — عشان الملك يدخل.',
      practice: 'اسأل نفسك بصراحة: إيه أكتر عادة معطّلة طريق ربنا لقلبي؟ وابدأ خطوة عملية لإصلاحها.',
    ),
    NativityStarDay(
      day: 16,
      title: 'صوم القلب واللسان',
      prophecyVerse: 'ضَعْ يَا رَبُّ حَافِظاً لِفَمِي. احْفَظْ بَابَ شَفَتَيَّ.',
      prophecyRef: 'مزمور ١٤١: ٣',
      reflection: 'جمال الصوم مش في الأكل النباتي بس، بل في صوم اللسان عن الإدانة والتذمر والكلام الجارح.',
      practice: 'تحدّي النهارده: يوم كامل من غير أي كلمة إدانة أو تريقة أو شتيمة على أي حد.',
    ),
    NativityStarDay(
      day: 17,
      title: 'شمس البر والشفاء في أجنحتها',
      prophecyVerse: 'وَلَكُمْ أَيُّهَا الْمُتَّقُونَ اسْمِي تُشْرِقُ شَمْسُ الْبِرِّ وَالشِّفَاءُ فِي أَجْنِحَتِهَا.',
      prophecyRef: 'ملاخي ٤: ٢',
      reflection: 'المسيح المولود هو شمس البر اللي بتشفي جروح النفس القديمة والكسور الخفية اللي محدش يعرف عنها غيره.',
      practice: 'قدّم لربنا في صلاتك جرحاً نفسياً أو ذكرى مؤلمة واطلب منه يلمسها بشفائه.',
    ),
    NativityStarDay(
      day: 18,
      title: 'الراعي الذي يحمل الخراف في حضنه',
      prophecyVerse: 'كَرَاعٍ يَرْعَى قَطِيعَهُ. بِذِرَاعِهِ يَجْمَعُ الْحُمْلاَنَ وَفِي حِضْنِهِ يَحْمِلُهَا.',
      prophecyRef: 'إشعياء ٤٠: ١١',
      reflection: 'الراعي الصالح مولود في مذود الرعاة عشان يفكّرنا إننا مش ماشيين لوحدنا، بل محمولون على ذراعه القوية.',
      practice: 'افتقد النهارده شخص مريض أو مسن بمكالمة دافية أو زيارة بسيطة تفرح قلبه.',
    ),
    NativityStarDay(
      day: 19,
      title: 'الصوم المقبول: مشاركة المحتاج',
      prophecyVerse: 'أَلَيْسَ أَنْ تَكْسِرَ لِلْجَائِعِ خُبْزَكَ... وَإِذَا رَأَيْتَ عُرْيَاناً أَنْ تَكْسُوهُ.',
      prophecyRef: 'إشعياء ٥٨: ٧',
      reflection: 'كل ما توفره في صومك وتقدّمه لمحتاج في الخفاء يتحوّل لذهب ولبان ومُر قدّام مذود الطفل يسوع.',
      practice: 'جهّز صدقة صغيرة أو مساعدة خفية لإخوة الرب في صوم الميلاد (ولو مبلغ بسيط بحب).',
    ),
    NativityStarDay(
      day: 20,
      title: 'مبارك شعبي مصر',
      prophecyVerse: 'هُوَذَا الرَّبُّ رَاكِبٌ عَلَى سَحَابَةٍ سَرِيعَةٍ وَقَادِمٌ إِلَى مِصْرَ.',
      prophecyRef: 'إشعياء ١٩: ١',
      reflection: 'أرضنا مصر مباركة بمجيء الطفل يسوع والعذراء ويوسف النجار إليها؛ السحابة السريعة هي العذراء الحاملة شمس البر.',
      practice: 'صلّي النهارده من أجل سلام وخير بلادنا مصر والكنيسة وكل أسرة فيها.',
    ),
    NativityStarDay(
      day: 21,
      title: 'الأحد الأول من كيهك: الله يسمع الصلاة',
      prophecyVerse: 'لاَ تَخَفْ يَا زَكَرِيَّا، لأَنَّ طِلْبَتَكَ قَدْ سُمِعَتْ.',
      prophecyRef: 'لوقا ١: ١٣',
      reflection: 'حتى الصلوات اللي صليتها زمان وافتكرت إن ربنا نسيها، الله فاكرها ومخبّيلك استجابة أعظم من توقعك.',
      practice: 'جدّد النهارده صلاتك بإيمان على طلبة بقالك كتير بتصلّيها ومن غير يأس.',
    ),
    NativityStarDay(
      day: 22,
      title: 'تسليم العذراء المتضع',
      prophecyVerse: 'هُوَذَا أَنَا أَمَةُ الرَّبِّ. لِيَكُنْ لِي كَقَوْلِكَ.',
      prophecyRef: 'لوقا ١: ٣٨',
      reflection: 'بجملة واحدة مملوءة ثقة وتسليم («ليكن لي كقولك») تغيّر تاريخ البشرية كله وبدأ سر الخلاص.',
      practice: 'سلّم موضوعاً معقّداً في حياتك لمشيئة الله وقل بثقة: «لتكن مشيئتك يا رب».',
    ),
    NativityStarDay(
      day: 23,
      title: 'قسط المن الذهبي',
      prophecyVerse: 'أَنَا هُوَ خُبْزُ الْحَيَاةِ النَّازِلُ مِنَ السَّمَاءِ.',
      prophecyRef: 'يوحنا ٦: ٥١',
      reflection: 'بيت لحم معناها «بيت الخبز»؛ وفيها وُلد خبز الحياة الحقيقي اللي بنناله في كل قداس وتناول مقدس.',
      practice: 'رتّب نفسك لحضور قداس قريب في صوم الميلاد والتناول باستعداد وخشوع.',
    ),
    NativityStarDay(
      day: 24,
      title: 'عصا هارون التي أفرخت',
      prophecyVerse: 'وَإِذَا عَصَا هَارُونَ... قَدْ أَفْرَخَتْ وَأَخْرَجَتْ فُرُوخاً وَأَزْهَرَتْ زَهْراً.',
      prophecyRef: 'العدد ١٧: ٨',
      reflection: 'مثلما أزهرت العصا اليابسة بقدرة الله، يقدر الله يحيي قلبك الروحي من أي فتور ويرجّعلك فرح الصلاة الأول.',
      practice: 'خصّص ١٠ دقايق خلوة هادية النهارده مع الإنجيل بعيداً عن الموبايل والإشعارات.',
    ),
    NativityStarDay(
      day: 25,
      title: 'القديسة مريم تخدم أليصابات',
      prophecyVerse: 'فَقَامَتْ مَرْيَمُ فِي تِلْكَ الأَيَّامِ وَذَهَبَتْ بِسُرْعَةٍ إِلَى الْجِبَالِ.',
      prophecyRef: 'لوقا ١: ٣٩',
      reflection: 'أول ما امتلأت العذراء بالمسيح، لم تجلس منتظرة المديح بل قامت بسرعة لخدمة نسيبتها المسنة؛ علامة وجود المسيح فينا هي محبة الخدمة!',
      practice: 'اسأل حد في بيتك أو شغلك النهارده: «أقدر أساعدك في إيه؟» واعملها بفرح.',
    ),
    NativityStarDay(
      day: 26,
      title: 'تعظم نفسي الرب',
      prophecyVerse: 'تُعَظِّمُ نَفْسِي الرَّبَّ، وَتَبْتَهِجُ رُوحِي بِاللهِ مُخَلِّصِي.',
      prophecyRef: 'لوقا ١: ٤٦–٤٧',
      reflection: 'تسبحة السيدة العذراء هي مدرسة الشكر والتسبيح؛ النفس المتضعة هي أسعد نفس لأنها ترى عظائم الله كل يوم.',
      practice: 'اقرأ تسبحة العذراء (لوقا ١: ٤٦–٥٥) بصوت هادئ واحفظ منها آية تفرّح قلبك.',
    ),
    NativityStarDay(
      day: 27,
      title: 'الملوك يقدّمون هدايا',
      prophecyVerse: 'مُلُوكُ تَرْشِيشَ وَالْجَزَائِرِ يُرْسِلُونَ تَقْدِمَةً. مُلُوكُ شَبَا وَسَبَأٍ يُقَدِّمُونَ هَدِيَّةً.',
      prophecyRef: 'مزمور ٧٢: ١٠',
      reflection: 'المجوس قطعوا مسافات طويلة ليقدّموا ذهباً ولباناً ومُراً؛ وأثمن هدية ينتظرها الطفل يسوع منك هي قلبك التائب.',
      practice: 'اكتب في نوتتك الروحية الهدية اللي تحب تقدّمها للمسيح في عيد ميلاده السنة دي.',
    ),
    NativityStarDay(
      day: 28,
      title: 'الاعتراف وتنقية المزود',
      prophecyVerse: 'قَلْباً نَقِيّاً اخْلُقْ فِيَّ يَا اَللهُ، وَرُوحاً مُسْتَقِيماً جَدِّدْ فِي أَحْشَائِي.',
      prophecyRef: 'مزمور ٥١: ١٠',
      reflection: 'قبل ما نستقبل العيد بالملابس الجديدة، الأجمل ننظّف قلبنا بالتوبة والاعتراف عشان نبدأ السنة والعيد بصفحة بيضا.',
      practice: 'راجع ضميرك بهدوء في قسم الاعتراف واحجز ميعاد اعتراف مع قدس أبونا قبل العيد.',
    ),
    NativityStarDay(
      day: 29,
      title: 'قوس قزح العهد والرحمة',
      prophecyVerse: 'الرَّحْمَةُ وَالْحَقُّ الْتَقَيَا. الْبِرُّ وَالسَّلاَمُ تَلاَثَمَا.',
      prophecyRef: 'مزمور ٨٥: ١٠',
      reflection: 'في ميلاد المسيح التقى العدل الإلهي بالرحمة اللانهائية؛ لا يوجد خاطئ بعيد عن حضن المخلص المولود لأجلنا.',
      practice: 'سامح شخصاً أخطأ في حقك بصدق في صلاتك النهارده واطلب له البركة.',
    ),
    NativityStarDay(
      day: 30,
      title: 'القلب الساهر في تسبحة كيهك',
      prophecyVerse: 'أَنَا نَائِمَةٌ وَقَلْبِي مُسْتَيْقِظٌ. صَوْتُ حَبِيبِي قَارِعاً.',
      prophecyRef: 'نشيد الأنشاد ٥: ٢',
      reflection: 'سهرات كيهك تعلّمنا إن السهر مع الله وتسبيح العذراء يغسل تعب الأسبوع ويملأ القلب بسلام سماوي.',
      practice: 'احضر سهرة كيهك في الكنيسة (أو خصّص ١٥ دقيقة تسبحة ومدايح كيهكية في البيت الليلة).',
    ),
    NativityStarDay(
      day: 31,
      title: 'أمانة القديس يوسف النجار',
      prophecyVerse: 'فَلَمَّا اسْتَيْقَظَ يُوسُفُ مِنَ النَّوْمِ فَعَلَ كَمَا أَمَرَهُ مَلاَكُ الرَّبِّ.',
      prophecyRef: 'متى ١: ٢٤',
      reflection: 'القديس يوسف النجار هو مثال الرجل البار الصامت، الذي يحمي ويخدم ويطيع الله في هدوء بلا ضجيج.',
      practice: 'تحمّل مسؤولية بيتك أو عملك اليوم بأمانة وهدوء ومن غير شكوى.',
    ),
    NativityStarDay(
      day: 32,
      title: 'تسبحة زكريا: إشراق من العلاء',
      prophecyVerse: 'بِأَحْشَاءِ رَحْمَةِ إِلهِنَا الَّتِي بِهَا افْتَقَدَنَا الْمُشْرِقُ مِنَ الْعَلاَءِ.',
      prophecyRef: 'لوقا ١: ٧٨',
      reflection: 'الله يفتقدنا دائماً برحمته ليضيء للجالسين في الظلمة ويهدي أقدامنا إلى طريق السلام.',
      practice: 'اقرأ تسبحة زكريا (لوقا ١: ٦٨–٧٩) واشكر الله على افتقاده ليك طوال السنة.',
    ),
    NativityStarDay(
      day: 33,
      title: 'الفرح السماوي في الضيق',
      prophecyVerse: 'افْرَحُوا فِي الرَّبِّ كُلَّ حِينٍ، وَأَقُولُ أَيْضاً: افْرَحُوا.',
      prophecyRef: 'فيلبي ٤: ٤',
      reflection: 'الميلاد هو خبر فرح عظيم لجميع الشعب؛ المسيحي الحقيقي يحمل فرحاً داخلياً لا تستطيع الظروف سرقته.',
      practice: 'قابل كل الناس اللي هتشوفهم النهارده بابتسامة صافية وكلمة طيبة.',
    ),
    NativityStarDay(
      day: 34,
      title: 'لم يكن لهما موضع في المنزل',
      prophecyVerse: 'وَضَجَّعَتْهُ فِي الْمِذْوَدِ، إِذْ لَمْ يَكُنْ لَهُمَا مَوْضِعٌ فِي الْمَنْزِلِ.',
      prophecyRef: 'لوقا ٢: ٧',
      reflection: 'كثيراً ما يزدحم يومنا بالأخبار والموبايل والهموم فلا نترك موضعاً للمسيح؛ صوم الميلاد يدعونا نُخلي له أحسن مكان في قلبنا.',
      practice: 'قلّل وقت السوشيال ميديا النهارده ساعة كاملة واهدِها لربنا أو لعيلتك.',
    ),
    NativityStarDay(
      day: 35,
      title: 'اتضاع الخالق في المذود',
      prophecyVerse: 'أَخْلَى نَفْسَهُ، آخِذاً صُورَةَ عَبْدٍ، صَائِراً فِي شِبْهِ النَّاسِ.',
      prophecyRef: 'فيلبي ٢: ٧',
      reflection: 'خالق المجرات رضي بمذود بسيط وقمط متواضع لكي يرفعنا نحن من المذود إلى السماء ويعلمنا جمال الاتضاع.',
      practice: 'تدرّب النهارده على التنازل عن حقك في موقف بسيط بروح وداعة ومحبة.',
    ),
    NativityStarDay(
      day: 36,
      title: 'بشارة الملاك للرعاة الساهرين',
      prophecyVerse: 'هَا أَنَا أُبَشِّرُكُمْ بِفَرَحٍ عَظِيمٍ يَكُونُ لِجَمِيعِ الشَّعْبِ.',
      prophecyRef: 'لوقا ٢: ١٠',
      reflection: 'أول من سمع خبر الميلاد لم يكونوا ملوكاً بل رعاة بسطاء ساهرون بأمانة في عملهم؛ الأمانة في القليل تفتح عينيك للسماء.',
      practice: 'أتقن شغلك أو مذاكرتك النهارده كأنك بتعملها قدام المسيح شخصياً.',
    ),
    NativityStarDay(
      day: 37,
      title: 'تسبحة الملائكة العظمى',
      prophecyVerse: 'الْمَجْدُ للهِ فِي الأَعَالِي، وَعَلَى الأَرْضِ السَّلاَمُ، وَبِالنَّاسِ الْمَسَرَّةُ.',
      prophecyRef: 'لوقا ٢: ١٤',
      reflection: 'السماء والأرض اجتمعتا في جوقة تسبيح واحدة؛ حين نمجد الله أولاً يفيض السلام في حياتنا وبيوتنا.',
      practice: 'صلّي تسبحة الملائكة اليوم في بيتك مع أسرتك واطلب سلام المسيح لكل البيت.',
    ),
    NativityStarDay(
      day: 38,
      title: 'نجم المجوس وبحث القلب الصادق',
      prophecyVerse: 'فَإِنَّنَا رَأَيْنَا نَجْمَهُ فِي الْمَشْرِقِ وَأَتَيْنَا لِنَسْجُدَ لَهُ.',
      prophecyRef: 'متى ٢: ٢',
      reflection: 'كل إنسان يبحث عن الحق بصدق وإخلاص، الله يرسل له «نجمه» ليقوده خطوة بخطوة إلى معرفة المسيح.',
      practice: 'اقرأ فصلاً من كتاب روحي من المكتبة الأرثوذكسية ليزداد عمقك ومعرفتك بالله.',
    ),
    NativityStarDay(
      day: 39,
      title: 'المذود وبيت الفقراء',
      prophecyVerse: 'مَنْ يَرْحَمُ الْفَقِيرَ يُقْرِضُ الرَّبَّ.',
      prophecyRef: 'أمثال ١٩: ١٧',
      reflection: 'العيد الحقيقي يكمل لما نفرح إخوة الرب المحتاجين وندخل البسمة على بيت مستور قبل ليلة العيد.',
      practice: 'شارك النهارده في فرحة أسرة محتاجة أو طفل يتيم بهدية عيد بسيطة.',
    ),
    NativityStarDay(
      day: 40,
      title: 'الأم البتول تحفظ الكلام في قلبها',
      prophecyVerse: 'وَأَمَّا مَرْيَمُ فَكَانَتْ تَحْفَظُ جَمِيعَ هذَا الْكَلاَمِ مُتَفَكِّرَةً بِهِ فِي قَلْبِهَا.',
      prophecyRef: 'لوقا ٢: ١٩',
      reflection: 'العمق الروحي يولد من الصمت المتأمل وحفظ معاملات الله معنا في القلب، لا من كثرة الكلام.',
      practice: 'تأمّل بهدوء في أعظم ٣ مواقف ربنا سندك فيها السنة اللي فاتت واشكره عليها.',
    ),
    NativityStarDay(
      day: 41,
      title: 'الكلمة صار جسداً وحلّ بيننا',
      prophecyVerse: 'وَالْكَلِمَةُ صَارَ جَسَداً وَحَلَّ بَيْنَنَا، وَرَأَيْنَا مَجْدَهُ.',
      prophecyRef: 'يوحنا ١: ١٤',
      reflection: 'بالتجسد قدّس المسيح إنسانيتنا وحياتنا اليومية؛ لم تعد حياتك عادية بل صارت موضعاً لإعلان مجد الله.',
      practice: 'اقرأ الأصحاح الأول من إنجيل يوحنا (١–١٨) بتأمل وخشوع.',
    ),
    NativityStarDay(
      day: 42,
      title: 'برمون عيد الميلاد: السهر والاستعداد',
      prophecyVerse: 'اسْتَيْقِظُوا وَاسْهَرُوا وَصَلُّوا.',
      prophecyRef: 'مرقس ١٣: ٣٣',
      reflection: 'اليوم هو «البرمون» (الاستعداد الأخير)، نصوم بانقطاع وبقلب مشتاق لنستقبل الملك السماوي الليلة في قداس العيد.',
      practice: 'صُـم البرمون بخشوع، وتصالح مع كل من بينك وبينه خصام قبل قداس ليلة العيد.',
    ),
    NativityStarDay(
      day: 43,
      title: 'ليلة الميلاد المجيد: إخريستوس آفماسي!',
      prophecyVerse: 'إِنَّهُ وُلِدَ لَكُمُ الْيَوْمَ فِي مَدِينَةِ دَاوُدَ مُخَلِّصٌ هُوَ الْمَسِيحُ الرَّبُّ.',
      prophecyRef: 'لوقا ٢: ١١',
      reflection: 'أشرقت شمس البر! وُلد لنا المخلص! افرح وسبّح مع الملائكة والرعاة، وافتح قلبك ليولد المسيح فيه كل يوم جديد.',
      practice: 'احضر قداس عيد الميلاد بفرح، وتناول من الأسرار المقدسة، وعايِد أحباءك بكارت تهنئة من التطبيق!',
    ),
  ];

  // ===========================================================================
  // 2. THE FOUR KIAHK ANNUNCIATION SUNDAYS (آحاد كيهك الأربعة)
  // ===========================================================================
  static const List<KiahkSundayInfo> kiahkSundays = [
    KiahkSundayInfo(
      index: 0,
      title: 'الأحد الأول من كيهك',
      subtitle: 'البشارة بميلاد القديس يوحنا المعمدان',
      gospelRef: 'إنجيل لوقا ١: ١–٢٥',
      keyVerse: '«لاَ تَخَفْ يَا زَكَرِيَّا، لأَنَّ طِلْبَتَكَ قَدْ سُمِعَتْ، وَامْرَأَتُكَ أَلِيصَابَاتُ سَتَلِدُ لَكَ ابْناً»',
      theme: 'يبدأ الشهر المريمي بإعلان أن الله أمين ويستجيب الصلوات في ملء الزمان حتى حين يظن الإنسان أن الأوان قد فات. وُلد يوحنا ليُهيئ الطريق أمام المخلص.',
      spiritualTakeaway: 'لا تيأس من صلاة طال انتظارك لها؛ الله يعمل في الخفاء ليهب لك فرحاً أعظم من توقعك.',
    ),
    KiahkSundayInfo(
      index: 1,
      title: 'الأحد الثاني من كيهك',
      subtitle: 'بشارة الملاك جبرائيل للسيدة العذراء مريم',
      gospelRef: 'إنجيل لوقا ١: ٢٦–٣٨',
      keyVerse: '«سَلاَمٌ لَكِ أَيَّتُهَا الْمُنْعَمُ عَلَيْهَا! اَلرَّبُّ مَعَكِ... هُوَذَا أَنَا أَمَةُ الرَّبِّ، لِيَكُنْ لِي كَقَوْلِكَ»',
      theme: 'أعظم لحظة في تاريخ الخليقة: إعلان التجسد الإلهي بحلول الروح القدس على العذراء مريم واتضاعها وطاعتها الكاملة لمشيئة الله.',
      spiritualTakeaway: 'اتّحد بمشيئة الله في حياتك باتضاع وقل في كل أمر: «ليكن لي كقولك يا رب».',
    ),
    KiahkSundayInfo(
      index: 2,
      title: 'الأحد الثالث من كيهك',
      subtitle: 'زيارة العذراء لأليصابات وتسبحة «تعظم نفسي الرب»',
      gospelRef: 'إنجيل لوقا ١: ٣٩–٥٦',
      keyVerse: '«تُعَظِّمُ نَفْسِي الرَّبَّ، وَتَبْتَهِجُ رُوحِي بِاللهِ مُخَلِّصِي»',
      theme: 'أسرعت العذراء للخدمة بمحبة متواضعة، فارتكض الجنين بابتهاج في بطن أليصابات، وصدحت العذراء بتسبحة الشكر الخالدة.',
      spiritualTakeaway: 'من يحمل المسيح في قلبه يحمل الفرح والخدمة لكل بيت يدخله — كن سبب بهجة للآخرين اليوم.',
    ),
    KiahkSundayInfo(
      index: 3,
      title: 'الأحد الرابع من كيهك',
      subtitle: 'ميلاد يوحنا المعمدان وتسبحة زكريا الكاهن',
      gospelRef: 'إنجيل لوقا ١: ٥٧–٨٠',
      keyVerse: '«بِأَحْشَاءِ رَحْمَةِ إِلهِنَا الَّتِي بِهَا افْتَقَدَنَا الْمُشْرِقُ مِنَ الْعَلاَءِ»',
      theme: 'انفتح فم زكريا بالتسبيح عندما أطاع كلمة الله، وتنبأ عن شمس البر المشرق من العلاء ليهدي أقدامنا إلى طريق السلام قبيل عيد الميلاد مباشرة.',
      spiritualTakeaway: 'حوّل صمتك وتعبك إلى تسبيح وشكر لأن «المشرق من العلاء» قد اقترب جداً!',
    ),
  ];

  // ===========================================================================
  // 3. KIAHK TENT: 7 & 4 VIGIL GUIDE (سهرة السبعة والأربعة)
  // ===========================================================================
  static const List<KiahkVigilStep> sevenAndFourSteps = [
    KiahkVigilStep(
      orderLabel: '١',
      title: 'الهوس الأول (تسبحة موسى النبي)',
      copticName: 'Ⲡⲓϩⲱⲥ ⲛ̀ϩⲟⲩⲓⲧ',
      explanation: '«فلنسبح الرب لأنه بالمجد قد تمجد» (خروج ١٥) — تسبيح الخلاص والعبور من العبودية للحرية، ومعه لبش كيهكي يربطه بوالدة الإله.',
    ),
    KiahkVigilStep(
      orderLabel: '٢',
      title: 'الهوس الثاني (مزمور ١٣٥ — اشكروا الرب)',
      copticName: 'Ⲡⲓϩⲱⲥ ⲙ̀ⲙⲁϩⲥ̀ⲛⲁⲩ',
      explanation: '«اشكروا الرب لأنه صالح لأن إلى الأبد رحمته» — نشكر الله على مراحمه وأعظمها تجسده من السيدة العذراء.',
    ),
    KiahkVigilStep(
      orderLabel: '٣',
      title: 'الهوس الثالث (تسبحة الثلاثة فتية في الأتون)',
      copticName: 'Ⲡⲓϩⲱⲥ ⲙ̀ⲙⲁϩϣⲟⲙⲧ',
      explanation: 'تسبيح الخليقة كلها لله، والفتية في الأتون رمز للعذراء التي حملت نار اللاهوت ولم تحترق! ويتبعه «أريبسالين» ومدايح كيهكية محبوبة.',
    ),
    KiahkVigilStep(
      orderLabel: '٤',
      title: 'المجمع المقدس (شفاعات القديسين)',
      copticName: 'Ⲡⲓⲕⲟⲙⲙⲉⲙⲟⲣⲁⲥⲓⲟⲛ',
      explanation: 'نطلب شفاعة السيدة العذراء والملائكة والأنبياء والرسل والشهداء والقديسين ككنيسة واحدة منتصرة ومجاهدة.',
    ),
    KiahkVigilStep(
      orderLabel: '٥',
      title: 'الهوس الرابع (مزامير التسبيح ١٤٨–١٥٠)',
      copticName: 'Ⲡⲓϩⲱⲥ ⲙ̀ⲙⲁϩϥ̀ⲧⲟⲟⲩ',
      explanation: '«سبحوا الرب من السماوات... سبحوه بصوت البوق» — ذروة الفرح السماوي قبل الدخول في السبع ثيؤطوكيات.',
    ),
    KiahkVigilStep(
      orderLabel: '٦',
      title: 'السبع ثيؤطوكيات (تمجيد والدة الإله)',
      copticName: 'Ⲛⲓⲍ̅ ⲛ̀ⲑⲉⲟⲧⲟⲕⲓⲁ',
      explanation: 'في سهرة كيهك («٧ و ٤») تُصلّى الثيؤطوكيات السبع الخاصة بأيام الأسبوع كلها (الأحد إلى السبت)، تتأمل في رموز العذراء في العهد القديم وتجسد الكلمة.',
    ),
    KiahkVigilStep(
      orderLabel: '٧',
      title: 'الابصاليات والطروح والمدايح الكيهكية',
      copticName: 'Ⲛⲓⲯⲁⲗⲓ ⲛⲉⲙ ⲛⲓⲧⲩⲣϩ',
      explanation: 'أشعار وتفاسير روحية عذبة تُقال باللحن الكيهكي المفرح (مثل «أمدح في البتول» و«يا مريم البكر فقتِ») تملأ السهرة خشوعاً وبهجة.',
    ),
    KiahkVigilStep(
      orderLabel: '٨',
      title: 'ختام الثيؤطوكيات ورفع بخور باكر والقداس',
      copticName: 'Ⲡⲓϫⲱⲕ ⲛ̀ⲧⲉ ϯⲧⲁⲥⲃⲉϩⲁ',
      explanation: 'تُختتم السهرة بالدفنار و«إبؤورو» ورفع بخور باكر، ثم تتوّج بالقداس الإلهي والتناول من جسد الرب ودمه الأقدسين.',
    ),
  ];

  // ===========================================================================
  // 4. EIGHT BIBLICAL SYMBOLS OF THE THEOTOKOS IN KIAHK
  // ===========================================================================
  static const List<VirginMarySymbol> virginMarySymbols = [
    VirginMarySymbol(
      title: 'المجمرة الذهبية',
      copticTitle: 'Ϯϣⲟⲩⲣⲏ ⲛ̀ⲛⲟⲩⲃ (تي شوري)',
      bibleRef: 'عبرانيين ٩: ٤',
      meaning: 'المجمرة الذهب النقي هي السيدة العذراء، والفحم المشتعل بداخلها هو لاهوت المسيح المتحد بناسوته، والبخور هو شفاعتها وصلوات القديسين.',
    ),
    VirginMarySymbol(
      title: 'العليقة المشتعلة بالنار',
      copticTitle: 'Ⲡⲓⲃⲁⲧⲟⲥ (بي فاتوس)',
      bibleRef: 'خروج ٣: ٢',
      meaning: 'النار تشير إلى لاهوت المسيح والعليقة إلى السيدة العذراء؛ حملت نار اللاهوت تسعة أشهر في أحشائها دون أن تحترق.',
    ),
    VirginMarySymbol(
      title: 'سلم يعقوب',
      copticTitle: 'Ϯⲙⲟⲩⲕⲓ ⲛ̀Ⲓⲁⲕⲱⲃ',
      bibleRef: 'تكوين ٢٨: ١٢',
      meaning: 'السلم المنصوبة بين الأرض والسماء؛ لأن بالعذراء نزل الله إلينا وصالح السمائيين مع الأرضيين.',
    ),
    VirginMarySymbol(
      title: 'عصا هارون التي أفرخت',
      copticTitle: 'Ⲡⲓϣ̀ⲃⲱⲧ ⲛ̀Ⲁⲁⲣⲱⲛ',
      bibleRef: 'العدد ١٧: ٨',
      meaning: 'أفرخت وأزهرت بغير غرس أو سقي؛ رمز لولادة المسيح من العذراء مريم بغير زرع بشر وبعمل الروح القدس.',
    ),
    VirginMarySymbol(
      title: 'قسط المن الذهبي',
      copticTitle: 'Ⲡⲓⲥ̀ⲧⲁⲙⲛⲟⲥ ⲛ̀ⲛⲟⲩⲃ',
      bibleRef: 'خروج ١٦: ٣٣',
      meaning: 'إناء الذهب الذي حوى المن السماوي؛ رمز لوالدة الإله التي حملت في بطنها «خبز الحياة الحقيقي» النازل من السماء.',
    ),
    VirginMarySymbol(
      title: 'السحابة السريعة',
      copticTitle: 'Ϯϭⲏⲡⲓ ⲉⲧⲁⲥⲓⲱⲟⲩ',
      bibleRef: 'إشعياء ١٩: ١',
      meaning: '«هوذا الرب راكب على سحابة سريعة وقادم إلى مصر» — السحابة النقية هي العذراء الحاملة الطفل يسوع عند هروب العائلة المقدسة لمصر.',
    ),
    VirginMarySymbol(
      title: 'باب المشرق المختوم',
      copticTitle: 'Ⲡⲓⲣⲟ ⲉⲧϣⲟⲧⲉⲙ',
      bibleRef: 'حزقيال ٤٤: ٢',
      meaning: 'الباب المتجه نحو المشرق الذي دخل منه الرب الإله وحده وظل مغلقاً؛ شهادة نبوية واضحة لدوام بتولية السيدة العذراء.',
    ),
    VirginMarySymbol(
      title: 'المنارة الذهبية',
      copticTitle: 'Ϯⲗⲩⲭⲛⲓⲁ ⲛ̀ⲛⲟⲩⲃ',
      bibleRef: 'خروج ٢٥: ٣١',
      meaning: 'حملت العذراء النور الحقيقي الذي يضيء لكل إنسان آتٍ إلى العالم، فصارت منارة الفرح لكل الأجيال.',
    ),
  ];

  // ===========================================================================
  // 5. BELOVED KIAHK MADAYEH (مدايح كيهك لسهرة الكنيسة والبيت)
  // ===========================================================================
  static const List<KiahkMadeeha> kiahkMadayeh = [
    KiahkMadeeha(
      id: 'amdah_fil_batoul',
      title: 'أمدح في البتول وأشرح عنها وأقول',
      subtitle: 'من أشهر مدايح سهرة كيهك المحبوبة',
      occasion: 'تُقال بعد الهوس الثالث وفي سهرات كيهك',
      stanzas: [
        'أمدح في البتول وأشرح عنها وأقول، يا بخت اللي يقول: السلام لكِ يا مريم.',
        'أنتِ هي العليقة اللي شافها موسى في البرية، النار جواها بتقيد وأغصانها خضرا طرية.',
        'أنتِ هي المجمرة الذهب اللي في إيد هارون، حملتِ الجمر الإلهي مخلص كل الكون.',
        'أنتِ هي سلم يعقوب العالي للسماوات، وبكِ نال العالم الفرح والبركات.',
        'يا أم النور الحقيقي يا شفيعة في المؤمنين، اطلبي من ابنك يرحمنا ويعطينا سلاماً كل حين.',
      ],
    ),
    KiahkMadeeha(
      id: 'ya_maryam_elbekr',
      title: 'يا مريم البكر فقتِ الشمس والقمر',
      subtitle: 'مديح كيهكي أصيل لوالدة الإله',
      occasion: 'تُقال في تسبحة شهر كيهك المبارك',
      stanzas: [
        'يا مريم البكر فقتِ الشمس والقمر، وكل نجم بأفلاك السما يسير.',
        'قد صرتِ أماً لرب المجد خالقنا، ومن بطنكِ أشرق النور العظيم المنير.',
        'طوباكِ يا قديسة يا ممتلئة نعمة، بشّركِ جبرائيل بالسر العجيب الكبير.',
        'اشفعي فينا أمام الملك يسوع، ليغفر خطايانا ويملأنا سلاماً وفرحاً وفير.',
      ],
    ),
    KiahkMadeeha(
      id: 'shere_ne_maria',
      title: 'السلام لكِ يا مريم (شيري ني ماريا)',
      subtitle: 'مديح التسليم الملائكي لوالدة الإله',
      occasion: 'تُقال في الثيؤطوكيات الكيهكية',
      stanzas: [
        'السلام لكِ يا مريم، الحمامة الحسنة، التي ولدت لنا الله الكلمة.',
        'السلام لكِ يا مريم، أم النور الحقيقي، فخر جنسنا وشفيعتنا عند الله.',
        'السلام لكِ يا مريم، قسط المن الذهبي، وقبة موسى المزينة بالطهر والقداسة.',
        'السلام لكِ يا مريم، يا من وجدتِ نعمة، الرب معكِ ومباركة أنتِ في النساء.',
      ],
    ),
    KiahkMadeeha(
      id: 'toubaki_ya_maryam',
      title: 'طوباكِ يا مريم يا ابنة يواقيم',
      subtitle: 'مديح التطويب والرجاء',
      occasion: 'سهرات كيهك والآحاد الأربعة',
      stanzas: [
        'طوباكِ يا مريم يا ابنة يواقيم، قد صرتِ عرشاً للملك العظيم.',
        'حملتِ في بطنكِ من لا يسعه مكان، وولدته في مذود ببيت لحم بإيمان.',
        'رنّمت الملائكة في الأعالي بالسرور، والمجوس سجدوا له بهدايا وبخور.',
        'اذكرينا يا أمنا في كل صلاة وحين، لننال رحمة وغفراناً من محب البشر الأمين.',
      ],
    ),
    KiahkMadeeha(
      id: 'seven_tunes',
      title: 'يا ابنة داود العذراء (مديح السبع طرائق)',
      subtitle: 'تأملات في ألقاب العذراء السبعة',
      occasion: 'خاتمة السبع ثيؤطوكيات في سهرة كيهك',
      stanzas: [
        'يا ابنة داود العذراء يا زهرة البساتين، يا سماء ثانية حملت رب العالمين.',
        'عصا هارون أفرخت بقدرة القدير، وأنتِ يا بتول ولدتِ الراعي والمشير.',
        'قبة الشهادة أنتِ ومذبح البخور، ومنكِ أشرق شمس البر بدّد كل الديجور.',
        'افرحي وتهلّلي يا مدينة الله، لأن المخلص أتى ليرحم من رجاه.',
      ],
    ),
    KiahkMadeeha(
      id: 'ekhristos_avmasi',
      title: 'إخريستوس آفماسي — المسيح وُلد!',
      subtitle: 'فرح ليلة وعيد الميلاد المجيد',
      occasion: 'ليلة ٢٩ كيهك وعيد الميلاد المجيد',
      stanzas: [
        'المسيح وُلد في بيت لحم اليهودية، كما تنبأ الأنبياء بالروح النبوية.',
        'المجد لله في الأعالي وعلى الأرض السلام، وبالناس المسرة في كل الأيام.',
        'الملائكة تسبّح والرعاة يهلّلون، والمجوس من المشرق بهدايا يسجدون.',
        'فلنفرح اليوم ونسبّح عمانوئيل إلهنا، لأنه تواضع وتجسد لأجل خلاصنا. هلليلويا!',
      ],
    ),
  ];

  // ===========================================================================
  // 6. PRIEST KIAHK & NATIVITY ALTAR PACK + PARISH GREETINGS
  // ===========================================================================
  static const List<PriestKiahkChant> priestKiahkChants = [
    PriestKiahkChant(
      title: 'أرباع الناقوس الكيهكي (آدام وواطس)',
      timing: 'رفع بخور عشية وباكر طوال شهر كيهك',
      copticText: 'Ⲭⲉⲣⲉ ⲛⲉ Ⲙⲁⲣⲓⲁ ϯϭ̀ⲣⲟⲙⲡⲓ ⲉⲑⲛⲉⲥⲱⲥ ⲑⲏⲉ̀ⲧⲁⲥⲙⲓⲥⲓ ⲛⲁⲛ ⲙ̀Ⲫ̀ⲛⲟⲩϯ Ⲡⲓⲗⲟⲅⲟⲥ.',
      arabicText: 'السلام لكِ يا مريم الحمامة الحسنة التي ولدت لنا الله الكلمة.\nالسلام لكِ يا مريم بسلام مقدس، السلام لكِ يا مريم أم القدوس.',
      note: 'تُقال أرباع العذراء الكيهكية بعد «كيرياليسون» وقبل «آجيوس» في عشية وباكر كيهك.',
    ),
    PriestKiahkChant(
      title: 'مرد الإنجيل لآحاد شهر كيهك',
      timing: 'بعد قراءة إنجيل القداس في آحاد كيهك',
      copticText: 'Ⲭⲉⲣⲉ ⲛⲉ Ⲙⲁⲣⲓⲁ ⲑⲏⲉ̀ⲑⲙⲉϩ ⲛ̀ϩ̀ⲙⲟⲧ Ⲡ̀ϭⲟⲓⲥ ϣⲟⲡ ⲛⲉⲙⲉ ⲭⲉⲣⲉ Ⲙⲁⲣⲓⲁ.',
      arabicText: 'السلام لكِ يا مريم الممتلئة نعمة، الرب معكِ، مباركة أنتِ في النساء ومباركة هي ثمرة بطنكِ، لأنكِ ولدتِ مخلص نفوسنا.',
      note: 'يُقرأ مرد كل أحد بحسب بشارته (زكريا / جبرائيل / أليصابات / ميلاد يوحنا).',
    ),
    PriestKiahkChant(
      title: 'الأسباسموس الآدام لشهر كيهك',
      timing: 'صلاة الصلح في القداس الإلهي بكيهك',
      copticText: 'Ⲁϥⲓ̀ ⲁϥⲥⲱϯ ⲙ̀ⲙⲟⲛ ⲛ̀ϫⲉ Ⲫⲏⲉ̀ⲧⲁϥϣⲱⲡⲓ ϧⲉⲛ ⲧ̀ⲛⲉϫⲓ ⲛ̀ϯⲡⲁⲣⲑⲉⲛⲟⲥ.',
      arabicText: 'أتى وخلّصنا الذي صار في بطن العذراء، وأعطانا جسده ودمه الأقدسين لمغفرة الخطايا.',
      note: 'يُقال في الأيام الآدام (الأحد والاثنين والثلاثاء) من شهر كيهك.',
    ),
    PriestKiahkChant(
      title: 'الهيتنيات الكيهكية الخاصة',
      timing: 'قبل قراءة الإبركسيس في القداس',
      copticText: 'Ϩⲓⲧⲉⲛ ⲛⲓⲡ̀ⲣⲉⲥⲃⲓⲁ ⲛ̀ⲧⲉ ϯⲑⲉⲟⲧⲟⲕⲟⲥ ⲉⲑⲟⲩⲁⲃ Ⲙⲁⲣⲓⲁ Ⲡ̀ϭⲟⲓⲥ ⲁ̀ⲣⲓϩ̀ⲙⲟⲧ ⲛⲁⲛ...',
      arabicText: 'بشفاعات والدة الإله القديسة مريم، يا رب أنعم لنا بمغفرة خطايانا.\nوبشفاعات رئيس الملائكة الجليل جبرائيل المبشّر، وبصلوات القديس يوحنا المعمدان...',
      note: 'يُزاد في كيهك ربع الملاك جبرائيل المبشّر وربع زكريا وأليصابات ويوحنا المعمدان.',
    ),
    PriestKiahkChant(
      title: 'لحن «إخريستوس آفماسي» ومرد عيد الميلاد',
      timing: 'ليلة وعيد الميلاد المجيد (٢٩ كيهك / ٧ يناير)',
      copticText: 'Ⲡⲓⲭ̀ⲣⲓⲥⲧⲟⲥ ⲁϥⲙⲁⲥϥ ϧⲉⲛ Ⲃⲏⲑⲗⲉⲉⲙ ⲛ̀ⲧⲉ ϯⲒⲟⲩⲇⲉⲁ ⲕⲁⲧⲁ ⲛⲓⲥ̀ⲙⲏ ⲙ̀ⲡ̀ⲣⲟⲫⲏⲧⲓⲕⲟⲛ.',
      arabicText: 'المسيح وُلد في بيت لحم اليهودية كالأقوال النبوية؛ من أجل هذا نمجده قائلين: المجد لله في الأعالي وعلى الأرض السلام وبالناس المسرة.',
      note: 'يُقال باللحن الفرايحي المبهج ليلة وعيد الميلاد وطوال أيام الفرح حتى الختان.',
    ),
  ];

  static List<PriestNativityGreeting> buildPriestGreetings({
    required String priestFullName,
    required String churchName,
  }) {
    final sig = churchName.isNotEmpty
        ? '\n— $priestFullName\n$churchName'
        : '\n— $priestFullName';
    return [
      PriestNativityGreeting(
        title: 'تهنئة صوم الميلاد وشهر كيهك لأولاد الاعتراف',
        audience: 'لجروب أولاد الاعتراف',
        body:
            'سلام ونعمة يا أولادي الأحباء، كل سنة وأنتم طيبين بمناسبة صوم الميلاد المجيد وشهر كيهك المبارك! ✝️🌟\n'
            'خلّوا الشهر ده فرصة حلوة للتسبحة والكتاب المقدس، ورتّبوا نفسكم للاعتراف والتناول قبل العيد عشان نستقبل الطفل يسوع بقلب نقي ومليان سلام. اذكروني في صلواتكم.$sig',
      ),
      PriestNativityGreeting(
        title: 'دعوة لحضور سهرة كيهك («سبعة وأربعة»)',
        audience: 'لشعب الكنيسة والشباب',
        body:
            'أولادي وبناتي الغاليين، مستنيكم في سهرة تسبحة كيهك المباركة في الكنيسة! 🕯️🕊️\n'
            'أحلى وقت في السنة لما نرفع قلوبنا بتسبيح السيدة العذراء ونسهر مع بعض لحد القداس الإلهي. هاتوا أسركم وأصحابكم وتعالوا نفرح بالسما مع بعض.$sig',
      ),
      PriestNativityGreeting(
        title: 'تذكير أبوي بالاعتراف قبل عيد الميلاد',
        audience: 'لأولاد الاعتراف',
        body:
            'سلام المسيح يملأ بيوتكم يا أولادي 🙏✨\n'
            'أيام قليلة ونستقبل عيد الميلاد المجيد؛ ما تنسوش تحجزوا ميعاد اعترافكم بدري من تطبيق أرثوذكسيا عشان نلحق نقعد مع بعض براحتنا ونستعد للتناول في ليلة العيد بصفحة بيضا وفرح حقيقي.$sig',
      ),
      PriestNativityGreeting(
        title: 'تهنئة عيد الميلاد المجيد (إخريستوس آفماسي!)',
        audience: 'للشعب والأسر ليلة العيد',
        body:
            'إخريستوس آفماسي — المسيح وُلد! ✝️🎄🌟\n'
            'كل عام وأنتم وبيوتكم بكل خير وسلام وفرح بمناسبة عيد الميلاد المجيد. أصلّي أن يملأ الطفل يسوع بيوتكم نعمة وبركة وصحة، وأن تكون سنة جديدة مملوءة برجاء المسيح وحضوره الدائم.$sig',
      ),
    ];
  }
}
