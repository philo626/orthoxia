import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'coptic_calendar_service.dart';
import 'coptic_fast_service.dart';

class DailyAltarRubric {
  final String copticDateFormatted;
  final String tuneTypeAr; // سنوي / كيهكي / صوم كبير / فرايحي / خماسين / شعانيني
  final String adamOrWatosAr; // آدام (أحد-ثلاثاء) | واطس (أربعاء-سبت)
  final String seasonalLitanyAr; // أوشية المياه / الزروع / الأهوية
  final String seasonalLitanyRange;
  final String suggestedLiturgyId;
  final String suggestedLiturgyName;
  final String suggestedFractionTitle;
  final String fastBadgeAr;
  final String altarNoteAr;

  const DailyAltarRubric({
    required this.copticDateFormatted,
    required this.tuneTypeAr,
    required this.adamOrWatosAr,
    required this.seasonalLitanyAr,
    required this.seasonalLitanyRange,
    required this.suggestedLiturgyId,
    required this.suggestedLiturgyName,
    required this.suggestedFractionTitle,
    required this.fastBadgeAr,
    required this.altarNoteAr,
  });
}

class PriestPocketPrayerSection {
  final String heading;
  final String body;
  final String? rubricNote;

  const PriestPocketPrayerSection({
    required this.heading,
    required this.body,
    this.rubricNote,
  });
}

class PriestPocketPrayer {
  final String id;
  final String title;
  final String subtitle;
  final String badge;
  final String imageAsset;
  final List<PriestPocketPrayerSection> sections;

  const PriestPocketPrayer({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.imageAsset,
    required this.sections,
  });
}

class PriestSermonTemplate {
  final String id;
  final String seasonTag;
  final String title;
  final String scriptureRef;
  final String keyVerse;
  final List<String> points;
  final String patristicQuote;
  final String patristicAuthor;

  const PriestSermonTemplate({
    required this.id,
    required this.seasonTag,
    required this.title,
    required this.scriptureRef,
    required this.keyVerse,
    required this.points,
    required this.patristicQuote,
    required this.patristicAuthor,
  });

  String toDraftBody() {
    final buf = StringBuffer();
    buf.writeln('الآية المحورية: «$keyVerse» ($scriptureRef)');
    buf.writeln('');
    buf.writeln('محاور العظة:');
    for (int i = 0; i < points.length; i++) {
      buf.writeln('${i + 1}) ${points[i]}');
    }
    buf.writeln('');
    buf.writeln('قول آبائي: «$patristicQuote» — $patristicAuthor');
    return buf.toString().trim();
  }
}

class ShepherdQuote {
  final String quote;
  final String author;
  final String scripture;
  final String scriptureRef;

  const ShepherdQuote({
    required this.quote,
    required this.author,
    required this.scripture,
    required this.scriptureRef,
  });
}

class PriestQuickReminder {
  final String id;
  final String text;
  final String category; // افتقاد | إكليل | معمودية | قداس | عام
  final bool done;
  final String createdAtIso;

  const PriestQuickReminder({
    required this.id,
    required this.text,
    required this.category,
    this.done = false,
    required this.createdAtIso,
  });

  PriestQuickReminder copyWith({bool? done}) => PriestQuickReminder(
        id: id,
        text: text,
        category: category,
        done: done ?? this.done,
        createdAtIso: createdAtIso,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'category': category,
        'done': done,
        'createdAtIso': createdAtIso,
      };

  factory PriestQuickReminder.fromJson(Map<String, dynamic> j) =>
      PriestQuickReminder(
        id: (j['id'] ?? '').toString(),
        text: (j['text'] ?? '').toString(),
        category: (j['category'] ?? 'عام').toString(),
        done: j['done'] == true,
        createdAtIso: (j['createdAtIso'] ?? '').toString(),
      );
}

/// Comprehensive Coptic Orthodox Priestly Ministry Engine:
/// 1. Automatic Daily Liturgical Altar Rubric («مصباح المذبح»)
/// 2. Priest Pocket Prayers («جيب الكاهن» — Hospital/Sick, Home Blessing, Baptism/Hameem, Matrimony, Funeral, Secret Altar Prayers)
/// 3. Encrypted/Local Quick Pastoral Reminders («مفكرة قدس أبونا»)
/// 4. Structured Sermon Preparation Templates with Scripture & Patristic Quotes
/// 5. Daily Good Shepherd Consolation Quotes for Abouna's own heart
class PriestMinistryService {
  static const String _kRemindersKey = 'priest_quick_reminders_v1';

  /// 1. Computes today's exact Coptic liturgical altar rubric automatically.
  static DailyAltarRubric getTodayAltarRubric([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final coptic = CopticCalendarService.todayLiturgical(dt);
    final fast = CopticFastService.getTodayFastStatus(dt);

    // Adam (Sun, Mon, Tue) vs Watos (Wed, Thu, Fri, Sat)
    final isAdam = dt.weekday == DateTime.sunday ||
        dt.weekday == DateTime.monday ||
        dt.weekday == DateTime.tuesday;
    final adamOrWatos =
        isAdam ? 'آدام (الأحد – الثلاثاء)' : 'واطس (الأربعاء – السبت)';

    // Canonical Coptic Seasonal Litany (الأوشية الموسمية):
    // - أوشية المياه: ١٢ بؤونة (month 10, day 12) حتى ٩ بابه (month 2, day 9)
    // - أوشية الزروع والعشب: ١٠ بابه (month 2, day 10) حتى ١٠ طوبة (month 5, day 10)
    // - أوشية الأهوية وثمار الأرض: ١١ طوبة (month 5, day 11) حتى ١١ بؤونة (month 10, day 11)
    final m = coptic.month;
    final d = coptic.day;
    final String litany;
    final String litanyRange;
    if ((m == 10 && d >= 12) || m >= 11 || m == 1 || (m == 2 && d <= 9)) {
      litany = 'أوشية المياه';
      litanyRange = 'من ١٢ بؤونة حتى ٩ بابه';
    } else if ((m == 2 && d >= 10) || m == 3 || m == 4 || (m == 5 && d <= 10)) {
      litany = 'أوشية الزروع والعشب';
      litanyRange = 'من ١٠ بابه حتى ١٠ طوبة';
    } else {
      litany = 'أوشية الأهوية وثمار الأرض';
      litanyRange = 'من ١١ طوبة حتى ١١ بؤونة';
    }

    // Tune, Suggested Liturgy, Fraction & Altar Note
    final season = coptic.seasonName;
    String tune = 'اللحن السنوي';
    String litId = 'liturgy_basil';
    String litName = 'القداس الباسيلي';
    String fraction = 'القسمة السنوية (للآب / للابن)';
    String note = 'تُقال أوشية $litany بعد الإنجيل وفي أواشي القداس، ومجمع القديسين السنوي.';

    if (season.contains('كيهك') || m == 4) {
      tune = 'اللحن الكيهكي';
      litId = 'liturgy_cyril';
      litName = 'القداس الكيرلسي أو الباسيلي';
      fraction = 'قسمة صوم الميلاد وشهر كيهك';
      note = 'تُقال أرباع الناقوس الكيهكي، ويزاد ربع الملاك جبرائيل ويوحنا المعمدان في الهيتنيات مع $litany.';
    }
    if (season.contains('الميلاد') && (m == 4 && d >= 29 || m == 5 && d <= 2)) {
      tune = 'اللحن الفرايحي (عيد الميلاد)';
      litId = 'liturgy_gregory';
      litName = 'القداس الغريغوري';
      fraction = 'قسمة عيد الميلاد المجيد';
      note = 'يُصلّى باللحن الفرايحي المبهج بدون ميطانيات مع لحن «إخريستوس آفماسي» ومردّات الميلاد.';
    } else if (season.contains('الصوم الكبير') || season.contains('صوم يونان')) {
      tune = 'لحن الصوم الكبير الحزايني/الصيامي';
      litId = 'liturgy_cyril';
      litName = 'القداس الكيرلسي أو الباسيلي';
      fraction = 'قسمة الصوم الكبير المقدس';
      note = 'في أيام الصوم (عدا السبت والأحد) تُرفع الذبيحة متأخراً مع قراءة النبوات والمردّات الصيامية.';
    } else if (season.contains('البصخة') || season.contains('الآلام')) {
      tune = 'اللحن الإدريبي (أسبوع الآلام)';
      litId = 'liturgy_basil';
      litName = 'صلوات البصخة المقدسة';
      fraction = 'قسمة خميس العهد (يا حمل الله)';
      note = 'لا يُرفع بخور ولا قداسات في الاثنين والثلاثاء والأربعاء؛ ويُصلّى لقان وقداس خميس العهد ثم سبت الفرح.';
    } else if (season.contains('الخماسين') || season.contains('القيامة')) {
      tune = 'اللحن الفرايحي (الخماسين المقدسة)';
      litId = 'liturgy_gregory';
      litName = 'القداس الغريغوري أو الباسيلي';
      fraction = 'قسمة عيد القيامة والخماسين';
      note = 'فطار طوال الخماسين بدون ميطانيات، مع لحن «إخريستوس آنيستي» و«يا كل الصفوف السمائيين».';
    } else if (season.contains('عيد') || season.contains('النيروز') || season.contains('الصليب')) {
      tune = season.contains('الصليب') || season.contains('الشعانين')
          ? 'اللحن الشعانيني'
          : 'اللحن الفرايحي';
      litId = 'liturgy_gregory';
      litName = 'القداس الغريغوري أو الباسيلي';
      fraction = 'قسمة الأعياد السيدية';
      note = 'طقس عيد مبارك — تُقال أرباع ومردات المناسبة مع $litany.';
    }

    final fastLabel = !fast.isFastingToday
        ? 'فطار'
        : (fast.fishAllowed ? 'صوم بسمك' : 'صوم نباتي انقطاعي');

    return DailyAltarRubric(
      copticDateFormatted: coptic.formatted,
      tuneTypeAr: tune,
      adamOrWatosAr: adamOrWatos,
      seasonalLitanyAr: litany,
      seasonalLitanyRange: litanyRange,
      suggestedLiturgyId: litId,
      suggestedLiturgyName: litName,
      suggestedFractionTitle: fraction,
      fastBadgeAr: fastLabel,
      altarNoteAr: note,
    );
  }

  /// 2. Daily rotating Good Shepherd quote & Scripture for Abouna's heart.
  static ShepherdQuote getTodayShepherdQuote([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final dayOfYear = dt.difference(DateTime(dt.year, 1, 1)).inDays;
    return shepherdQuotes[dayOfYear % shepherdQuotes.length];
  }

  static const List<ShepherdQuote> shepherdQuotes = [
    ShepherdQuote(
      quote: 'الكهنوت يُمارَس على الأرض لكنه يحمل رتبة السمائيين؛ لأن الروح القدس هو الذي أقام هذه الخدمة.',
      author: 'القديس يوحنا ذهبي الفم — كتاب الكهنوت',
      scripture: 'أَنَا هُوَ الرَّاعِي الصَّالِحُ، وَالرَّاعِي الصَّالِحُ يَبْذِلُ نَفْسَهُ عَنِ الْخِرَافِ.',
      scriptureRef: 'يوحنا ١٠: ١١',
    ),
    ShepherdQuote(
      quote: 'صلِّ لأجل أولادك بدموع في الخفاء، فيحفظهم الله بنعمته ويريح قلبك من كل قلق الخدمة.',
      author: 'القديس البابا كيرلس السادس',
      scripture: 'اِرْعَوْا رَعِيَّةَ اللهِ الَّتِي بَيْنَكُمْ نُظَّاراً، لاَ عَنِ اضْطِرَارٍ بَلْ بِالاخْتِيَارِ.',
      scriptureRef: '١ بطرس ٥: ٢',
    ),
    ShepherdQuote(
      quote: 'المحبة الأبوية المتضعة تفتح أصعب القلوب التي لا تفتحها مئة عظة.',
      author: 'القمص بيشوي كامل',
      scripture: 'كُنْ قُدْوَةً لِلْمُؤْمِنِينَ فِي الْكَلاَمِ، فِي التَّصَرُّفِ، فِي الْمَحَبَّةِ، فِي الرُّوحِ، فِي الإِيمَانِ، فِي الطَّهَارَةِ.',
      scriptureRef: '١ تيموثاوس ٤: ١٢',
    ),
    ShepherdQuote(
      quote: 'قبل أن نتكلم مع الناس عن الله، ينبغي أن نتكلم مع الله طويلاً عن الناس.',
      author: 'القديس غريغوريوس اللاهوتي',
      scripture: 'وَأَمَّا نَحْنُ فَنُوَاظِبُ عَلَى الصَّلاَةِ وَخِدْمَةِ الْكَلِمَةِ.',
      scriptureRef: 'أعمال الرسل ٦: ٤',
    ),
    ShepherdQuote(
      quote: 'الكاهن هو قلب الكنيسة النابض؛ حين يمتلئ بالسلام، يفيض السلام على كل بيت يدخله.',
      author: 'الأب متى المسكين',
      scripture: 'سَلاَمٌ لَكُمْ! كَمَا أَرْسَلَنِي الآبُ أُرْسِلُكُمْ أَنَا.',
      scriptureRef: 'يوحنا ٢٠: ٢١',
    ),
    ShepherdQuote(
      quote: 'لا تحزن إن أتعبتك الرعاية؛ فكل خطوة افتقاد مسجَّلة أمام المذبح السماوي بأجر لا يزول.',
      author: 'قداسة البابا شنودة الثالث',
      scripture: 'وَمَتَى ظَهَرَ رَئِيسُ الرُّعَاةِ تَنَالُونَ إِكْلِيلَ الْمَجْدِ الَّذِي لاَ يَبْلَى.',
      scriptureRef: '١ بطرس ٥: ٤',
    ),
  ];

  /// 3. Persistent Quick Pastoral Reminders («مفكرة قدس أبونا السريعة»)
  static Future<List<PriestQuickReminder>> loadReminders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kRemindersKey);
      if (raw == null || raw.isEmpty) return [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => PriestQuickReminder.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveReminders(List<PriestQuickReminder> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kRemindersKey,
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  /// 4. Priest Pocket Prayers («حقيبة صلوات أبونا السريعة — جيب الكاهن»)
  static const List<PriestPocketPrayer> pocketPrayers = [
    PriestPocketPrayer(
      id: 'sick_hospital',
      title: 'صلاة على مريض (في البيت أو المستشفى)',
      subtitle: 'صلاة الشكر • أوشية المرضى • مزمور ٦ • إنجيل الشفاء • التحليل والبركة',
      badge: 'افتقاد المرضى',
      imageAsset: 'assets/images/banner_priest_pastoral.jpg',
      sections: [
        PriestPocketPrayerSection(
          heading: '١. البدء وصلاة الشكر',
          rubricNote: 'يرشم قدس أبونا الصليب على المريض ويبدأ بخشوع:',
          body: 'باسم الآب والابن والروح القدس، الإله الواحد. آمين.\n'
              'يا رب ارحم. يا رب ارحم. يا رب بارك. آمين.\n'
              'فلنشكر صانع الخيرات الرحوم الله، أبا ربنا وإلهنا ومخلصنا يسوع المسيح، لأنه سترنا وأعاننا وحفظنا وقبلنا إليه وأشفق علينا وعضدنا وأتى بنا إلى هذه الساعة. هو أيضاً فلنسأله أن يحفظنا في هذا اليوم المقدس وكل أيام حياتنا بكل سلام، الضابط الكل الرب إلهنا.',
        ),
        PriestPocketPrayerSection(
          heading: '٢. أوشية المرضى الكاملة',
          body: 'وأيضاً نسأل الله ضابط الكل، أبا ربنا وإلهنا ومخلصنا يسوع المسيح، نسأل ونطلب من صلاحك يا محب البشر:\n'
              'اذكر يا رب مرضى شعبك، وخاصة عبدك / أمتك (يُذكر الاسم). تعهّدهم بالمراحم والرأفات واشفهم. انزع عنهم وعنا كل مرض وكل سقم، وروح الأمراض اطرده. والذين أبطأوا مطروحين في الأمراض أقمهم وعزّهم.\n'
              'والمعذَّبين من الأرواح النجسة أعتقهم جميعهم. والذين في السجون أو المطابق أو الذين في النفي أو السبي، يا رب أعتقهم جميعهم وارحمهم. لأنك أنت الذي تحل المربوطين وتقيم الساقطين، رجاء من ليس له رجاء ومعين من ليس له معين، عزاء صغيري القلوب وميناء الذين في العاصف.\n'
              'كل الأنفس المتضايقة أو المقبوض عليها، أعطها يا رب رحمة، أعطها نياحاً، أعطها برودة، أعطها معونة، أعطها خلاصاً وغفراناً لخطاياها وآثامها. ونحن أيضاً يا رب أمراض نفوسنا اشفها، والتي لأجسادنا عافها، أيها الطبيب الحقيقي الذي لأنفسنا وأجسادنا، يا أسقف كل جسد، تعهّدنا بخلاصك.',
        ),
        PriestPocketPrayerSection(
          heading: '٣. إنجيل شفاء المريض (مرقس ١٦ / متى ٨)',
          body: '«وَهذِهِ الآيَاتُ تَتْبَعُ الْمُؤْمِنِينَ: يُخْرِجُونَ الشَّيَاطِينَ بِاسْمِي... وَيَضَعُونَ أَيْدِيَهُمْ عَلَى الْمَرْضَى فَيَبْرَأُونَ.» (مر ١٦: ١٧–١٨)\n\n'
              '«هُوَ أَخَذَ أَسْقَامَنَا وَحَمَلَ أَمْرَاضَنَا.» (مت ٨: ١٧)\n'
              'والمجد لله دائماً أبدياً آمين.',
        ),
        PriestPocketPrayerSection(
          heading: '٤. صلاة وضع اليد والتحليل والبركة',
          rubricNote: 'يضع قدس أبونا الصليب على رأس المريض ويصلّي:',
          body: 'أيها السيد الرب الإله ضابط الكل، طبيب الأنفس والأجساد، مدّ يدك الشافية المباركة على عبدك / أمتك (الاسم) وارفع عنه كل ألم وضعف، وامنحه شفاءً كاملاً وعافيةً وسلاماً يملأ قلبه وبيته. حالِّل يا رب واغفر له كل خطاياه، وبشفاعة والدة الإله القديسة مريم وجميع قديسيك أقمْه سالماً ليشكر اسمك القدوس.\n'
              'والآن محبة الله الآب ونعمة الابن الوحيد ربنا يسوع المسيح وشركة وموهبة الروح القدس تكون معكم. امضوا بسلام، سلام الرب معكم.',
        ),
      ],
    ),
    PriestPocketPrayer(
      id: 'home_blessing',
      title: 'صلاة تبريك منزل جديد',
      subtitle: 'صلاة الشكر • مزمور ١٢٦ • إنجيل بيت زكا • تقديس ورش الماء المبارك',
      badge: 'تبريك البيوت',
      imageAsset: 'assets/images/banner_priest_confession.jpg',
      sections: [
        PriestPocketPrayerSection(
          heading: '١. صلاة الشكر وبداية التبريك',
          body: 'باسم الآب والابن والروح القدس، الإله الواحد. آمين.\n'
              'المجد للآب والابن والروح القدس، الآن وكل أوان وإلى دهر الدهور كلها. آمين.\n'
              'اللهم اجعلنا مستحقين أن نقول بشكر: أبانا الذي في السماوات...\n'
              'فلنشكر صانع الخيرات الرحوم الله... (صلاة الشكر).',
        ),
        PriestPocketPrayerSection(
          heading: '٢. مزمور بركة البيت (مزمور ١٢٧ / ١٢٦ قبطي)',
          body: 'إِنْ لَمْ يَبْنِ الرَّبُّ الْبَيْتَ، فَبَاطِلاً يَتْعَبُ الْبَنَّاؤُونَ. إِنْ لَمْ يَحْفَظِ الرَّبُّ الْمَدِينَةَ، فَبَاطِلاً يَسْهَرُ الْحَارِسُ.\n'
              'طُوبَى لِكُلِّ مَنْ يَتَّقِي الرَّبَّ، وَيَسْلُكُ فِي طُرُقِهِ. لأَنَّكَ تَأْكُلُ تَعَبَ يَدَيْكَ، طُوبَاكَ وَخَيْرٌ لَكَ. هلليلويا.',
        ),
        PriestPocketPrayerSection(
          heading: '٣. إنجيل دخول المسيح البيت (لوقا ١٩: ١–١٠)',
          body: '«ثُمَّ دَخَلَ وَاجْتَازَ فِي أَرِيحَا... فَقَالَ لَهُ يَسُوعُ: يَا زَكَّا، أَسْرِعْ وَانْزِلْ، لأَنَّهُ يَنْبَغِي أَنْ أَمْكُثَ الْيَوْمَ فِي بَيْتِكَ. فَأَسْرَعَ وَنَزَلَ وَقَبِلَهُ فَرِحاً... فَقَالَ لَهُ يَسُوعُ: الْيَوْمَ حَصَلَ خَلاَصٌ لِهذَا الْبَيْتِ... لأَنَّ ابْنَ الإِنْسَانِ قَدْ جَاءَ لِكَيْ يَطْلُبَ وَيُخَلِّصَ مَا قَدْ هَلَكَ.»\n'
              'والمجد لله دائماً.',
        ),
        PriestPocketPrayerSection(
          heading: '٤. طلبة تبريك المسكن ورش الماء',
          rubricNote: 'يرشم قدس أبونا الماء بالصليب ٣ مرات ويرش أركان البيت قائلاً:',
          body: 'أيها السيد الرب الإله ضابط الكل، الذي بارك بيت إبراهيم وإسحق ويعقوب ودخل بيت زكا فوهبه خلاصاً وسلاماً؛ نسألك يا محب البشر أن تحلّ ببركتك السماوية على هذا البيت وعلى كل الساكنين فيه.\n'
              'املأه سلاماً ومحبةً وطهارةً ووفرةً في كل خير، واصرف عنه كل حسد وكل تجربة وكل فعل العدو الشرير، واحفظ دخوله وخروجه بملائكتك القديسين الآن وكل أوان. آمين.',
        ),
      ],
    ),
    PriestPocketPrayer(
      id: 'newborn_hameem',
      title: 'صلاة الحميم والطشت وتبريك مولود',
      subtitle: 'شكر على عطية المولود • مزمور ١٢٧ • بركة الأم والطفل',
      badge: 'بركة المولود',
      imageAsset: 'assets/images/banner_nativity_fast.jpg',
      sections: [
        PriestPocketPrayerSection(
          heading: '١. صلاة الشكر على عطية الله',
          body: 'باسم الآب والابن والروح القدس، الإله الواحد. آمين.\n'
              'نشكرك يا رب يا واهب الحياة ومُعطي النسل الصالح، لأنك أشرقت بالفرح على هذه الأسرة ووهبتها هذا المولود المبارك.',
        ),
        PriestPocketPrayerSection(
          heading: '٢. صلاة التبريك على الأم والمولود',
          body: 'أيها السيد الرب الإله خالق كل نفس، الذي بارك الأطفال ووضع يديه الطاهرتين عليهم قائلاً: «دعوا الأولاد يأتون إليّ لأن لمثل هؤلاء ملكوت السماوات».\n'
              'بارك يا رب هذا الطفل (الاسم) واحفظه من كل شر ومرض، وأنْمِهِ في القامة والحكمة والنعمة أمامك وأمام الناس، ليصل إلى سر المعمودية المقدسة ويصير ابناً مباركاً لكنيستك المقدسة. وقوِّ يا رب والديه وامنحهما حكمة ونعمة في تربيته بمخافتك ومحبتك. آمين.',
        ),
      ],
    ),
    PriestPocketPrayer(
      id: 'matrimony_engagement',
      title: 'صلاة الخطوبة وبركة العروسين',
      subtitle: 'صلاة الشكر • أوشية الزيجة • إنجيل قانا الجليل • تبريك الخواتم',
      badge: 'الخطوبة والإكليل',
      imageAsset: 'assets/images/banner_sacraments.jpg',
      sections: [
        PriestPocketPrayerSection(
          heading: '١. صلاة الشكر وطلبة البركة',
          body: 'باسم الآب والابن والروح القدس، الإله الواحد. آمين.\n'
              'يا الله العظيم الأبدي الذي جبل الإنسان على صورته ومثاله وبارك العرس في قانا الجليل بحضوره الإلهي؛ نسألك أن تبارك عبدك (الاسم) وأمتك (الاسم) وتجمع قلبيهما بالمحبة النقية والوفاق والسلام.',
        ),
        PriestPocketPrayerSection(
          heading: '٢. الإنجيل المقدس (متى ١٩: ٤–٦)',
          body: '«أَمَا قَرَأْتُمْ أَنَّ الَّذِي خَلَقَ مِنَ الْبَدْءِ خَلَقَهُمَا ذَكَراً وَأُنْثَى؟ وَقَالَ: مِنْ أَجْلِ هذَا يَتْرُكُ الرَّجُلُ أَبَاهُ وَأُمَّهُ وَيَلْتَصِقُ بِامْرَأَتِهِ، وَيَكُونُ الاثْنَانِ جَسَداً وَاحِداً... فَالَّذِي جَمَعَهُ اللهُ لاَ يُفَرِّقُهُ إِنْسَانٌ.»',
        ),
        PriestPocketPrayerSection(
          heading: '٣. بركة الدبل والختام',
          body: 'بارك يا رب هذه الخواتم لتكون علامة عهد صادق ومحبة دائمة، واحفظهما بنعمتك حتى يتكللا بسر الزيجة المقدس في كنيستك بسلام وفرح، بشفاعة والدة الإله القديسة مريم وجميع قديسيك. آمين.',
        ),
      ],
    ),
    PriestPocketPrayer(
      id: 'funeral_comfort',
      title: 'صلوات التجنيز وتعزية الأسرة',
      subtitle: 'أوشية الراقدين • مزمور ٢٢ • إنجيل القيامة • التحليل والبركة',
      badge: 'التجنيز والتعزية',
      imageAsset: 'assets/images/home_church_history.jpg',
      sections: [
        PriestPocketPrayerSection(
          heading: '١. أوشية الراقدين الكاملة',
          body: 'وأيضاً نسأل الله ضابط الكل، أبا ربنا وإلهنا ومخلصنا يسوع المسيح، نسأل ونطلب من صلاحك يا محب البشر:\n'
              'اذكر يا رب أنفس عبيدك الذين رقدوا، آبائنا وإخوتنا، وخاصة نفس عبدك / أمتك (الاسم). تفضّل يا رب نيّح أنفسهم جميعاً في أحضان آبائنا القديسين إبراهيم وإسحق ويعقوب. عُلهم في موضع خضرة على ماء الراحة في فردوس النعيم، الموضع الذي هرب منه الحزن والكآبة والتنهد في نور قديسيك.\n'
              'أقم أجسادهم في اليوم الذي رسمته كمواعيدك الحقيقية غير الكاذبة. هب لهم خيرات مواعيدك، ما لم تره عين ولم تسمع به أذن ولم يخطر على قلب بشر، التي أعددتها يا الله لمحبي اسمك القدوس؛ لأنه لا يكون موت لعبيدك بل هو انتقال.',
        ),
        PriestPocketPrayerSection(
          heading: '٢. مزمور الراعي الصالح (مزمور ٢٣ / ٢٢ قبطي)',
          body: 'الرَّبُّ رَاعِيَّ فَلاَ يُعْوِزُنِي شَيْءٌ. فِي مَرَاعٍ خُضْرٍ يُرْبِضُنِي. إِلَى مِيَاهِ الرَّاحَةِ يُورِدُنِي. يَرُدُّ نَفْسِي. يَهْدِينِي إِلَى سُبُلِ الْبِرِّ مِنْ أَجْلِ اسْمِهِ. أَيْضاً إِذَا سِرْتُ فِي وَادِي ظِلِّ الْمَوْتِ لاَ أَخَافُ شَرّاً، لأَنَّكَ أَنْتَ مَعِي.',
        ),
        PriestPocketPrayerSection(
          heading: '٣. إنجيل الرجاء والقيامة (يوحنا ٥: ٢٤–٢٩ / ١١: ٢٥)',
          body: '«أَنَا هُوَ الْقِيَامَةُ وَالْحَيَاةُ. مَنْ آمَنَ بِي وَلَوْ مَاتَ فَسَيَحْيَا، وَكُلُّ مَنْ كَانَ حَيّاً وَآمَنَ بِي فَلَنْ يَمُوتَ إِلَى الأَبَدِ.» (يو ١١: ٢٥–٢٦)\n'
              'اللهم عزِّ قلوب الأسرة والأحباء بتعزيات روحك القدوس، وامنحنا وإياهم نصيباً وميراثاً مع جميع قديسيك. آمين.',
        ),
      ],
    ),
    PriestPocketPrayer(
      id: 'secret_altar_prayers',
      title: 'صلوات أبونا السرية والاستعداد للمذبح',
      subtitle: 'صلاة الاستعداد السرية • التحاليل الثلاثة • صلاة الحجاب والخدمة',
      badge: 'صلوات المذبح السرية',
      imageAsset: 'assets/images/banner_priest_altar.jpg',
      sections: [
        PriestPocketPrayerSection(
          heading: '١. صلاة الاستعداد السرية قبل القداس',
          rubricNote: 'يقولها قدس أبونا سراً بخشوع واتضاع أمام الهيكل:',
          body: 'يا رب العارف قلب كل أحد، القدوس المستريح في قديسيه، الذي بلا خطية وحده والقادر على مغفرة الخطايا: أنت تعلم يا سيدي أني غير مستحق ولا مستعد لهذه الخدمة المقدسة التي لك، وليس لي وجه أن أقترب وأفتح فمي أمام مجدك القدوس.\n'
              'بل ككثرة رأفاتك اغفر لي أنا الخاطئ، وامنحني أن أجد نعمة ورحمة في هذه الساعة، وأرسل لي قوة من العلاء لكي أستطيع وأكون مستأهلاً أن أُكمل خدمتك المقدسة، كمسرتك، رائحة بخور طيبة.',
        ),
        PriestPocketPrayerSection(
          heading: '٢. تحليل الخدام (بعد صلاة الشكر)',
          body: 'يا سيدنا يسوع المسيح الابن الوحيد وكلمة الله الآب، الذي قطع كل رباطات خطايانا من قبل آلامه المحيية، ونفخ في وجوه تلاميذه القديسين ورسله الأطهار قائلاً: «اقبلوا الروح القدس، من غفرتم لهم خطاياهم غُفرت لهم، ومن أمسكتموها عليهم أُمسكت».\n'
              'أنت الآن أيضاً يا سيدنا... نطلب من صلاحك يا محب البشر عن عبيدك آبائي وإخوتي وضعفي؛ هب لنا ولهم رحمة، واقطع كل رباطات خطايانا، واجعلنا كلنا مستحقين أن نقف أمام مذبحك المقدس بقلب طاهر وضمير نقي. آمين.',
        ),
        PriestPocketPrayerSection(
          heading: '٣. صلاة الحجاب السرية قبل التقديس',
          body: 'أيها الله الذي لمحبته للبشر التي لا يُنطق بها أرسل ابنه الوحيد إلى العالم ليرد الخروف الضال؛ نسألك يا سيدنا لا تردنا إلى خلف إذ نضع أيدينا على هذه الذبيحة الرهيبة غير الدموية، لأننا لا نتكل على برنا بل على رحمتك الصالحة التي بها أحييت جنسنا.',
        ),
      ],
    ),
  ];

  /// 5. Structured Sermon Preparation Templates with Scripture & Patristic Quotes
  static const List<PriestSermonTemplate> sermonTemplates = [
    PriestSermonTemplate(
      id: 'nativity_kiahk_emmanuel',
      seasonTag: 'صوم الميلاد وكيهك',
      title: 'عمانوئيل الله معنا — كيف نصير مزوداً للمسيح؟',
      scriptureRef: 'متى ١: ٢٣ • لوقا ٢: ٧',
      keyVerse: '«وَيَدْعُونَ اسْمَهُ عِمَّانُوئِيلَ الَّذِي تَفْسِيرُهُ: اَللهُ مَعَنَا»',
      points: [
        'لماذا اختار الله المذود المتضع ورفض القصور؟ (الاتضاع شرط السكنى الإلهية).',
        'كيف نُخلي موضعاً للمسيح في قلوبنا المزدحمة بهموم العالم؟',
        'شخصية العذراء في كيهك: «ليكن لي كقولك» والتسبيح والخدمة.',
        'تدريب عملي للشعب: التوبة والاعتراف ومشاركة إخوة الرب قبل ليلة العيد.',
      ],
      patristicQuote: 'صار الله إنساناً لكي يرفع الإنسان ويُشركه في الحياة الإلهية بالنعمة.',
      patristicAuthor: 'البابا أثناسيوس الرسولي (تجسد الكلمة)',
    ),
    PriestSermonTemplate(
      id: 'repentance_prodigal',
      seasonTag: 'التوبة والاعتراف',
      title: 'سر التوبة: حضن الآب المفتوح لا محكمة قاسية',
      scriptureRef: 'لوقا ١٥: ١٧–٢٤',
      keyVerse: '«وَإِذْ كَانَ لَمْ يَزَلْ بَعِيداً رَآهُ أَبُوهُ، فَتَحَنَّنَ وَرَكَضَ وَوَقَعَ عَلَى عُنُقِهِ وَقَبَّلَهُ»',
      points: [
        'الرجوع إلى النفس: لحظة الصدق الأولى مع الله بدون تبرير.',
        'موقف الآب السماوي: يركض نحو التائب ويلبسه الحلة الأولى والخاتم.',
        'الفرق بين الندم القاتل (يهوذا) والتوبة المملوءة رجاء (بطرس).',
        'دعوة عملية لعدم تأجيل الاعتراف وبداية صفحة بيضاء مع الله.',
      ],
      patristicQuote: 'الله طبيب النفوس وليس قاضياً قاسياً؛ إنما ينتظر أن تكشف له جرحك ليشفيك.',
      patristicAuthor: 'القديس يوحنا ذهبي الفم (عظات في التوبة)',
    ),
    PriestSermonTemplate(
      id: 'christian_family',
      seasonTag: 'الأسرة والزواج',
      title: 'البيت المسيحي كنيسة صغيرة وسط تحديات العصر',
      scriptureRef: 'أفسس ٥: ٢١–٣٣ • يشوع ٢٤: ١٥',
      keyVerse: '«أَمَّا أَنَا وَبَيْتِي فَنَعْبُدُ الرَّبَّ»',
      points: [
        'المسيح هو الضلع الثالث في المثلث الزوجي؛ كلما اقتربنا منه اقتربنا من بعضنا.',
        'لغة الغفران اليومي واللطف داخل البيت أهم من الفوز في الجدال.',
        'المذبح العائلي: ٥ دقائق صلاة وإنجيل مع الأولاد تصنع حصناً للأسرة.',
        'تربية الأبناء بالقدوة والمحبة والحوار الهادئ لا بالإكراه.',
      ],
      patristicQuote: 'اجعل بيتك كنيسة؛ حيث يوجد زوج وزوجة وأولاد مجتمعون باسم المسيح، هناك يكون المسيح في وسطهم.',
      patristicAuthor: 'القديس يوحنا ذهبي الفم',
    ),
    PriestSermonTemplate(
      id: 'youth_anxiety',
      seasonTag: 'الشباب والرجاء',
      title: 'السلام الداخلي والانتصار على القلق وحروب الأفكار',
      scriptureRef: 'فيلبي ٤: ٦–٧ • متى ٦: ٢٥–٣٤',
      keyVerse: '«لاَ تَهْتَمُّوا بِشَيْءٍ، بَلْ فِي كُلِّ شَيْءٍ بِالصَّلاَةِ وَالدُّعَاءِ مَعَ الشُّكْرِ»',
      points: [
        'جذور القلق: محاولة السيطرة على الغد ونسيان أبوة الله الساهرة.',
        'علاج الكتاب المقدس للقلق: الصلاة + الشكر + إفراز الأفكار.',
        'كيف تحول صلاة يسوع القصيرة يومك المزدحم إلى واحة سلام.',
        'بناء صداقة حقيقية مع الكنيسة والخدمة للخروج من العزلة.',
      ],
      patristicQuote: 'عِش مطمئناً لأن الذي يدبر الكون كله يحفظ حياتك بأدق تفاصيلها.',
      patristicAuthor: 'قداسة البابا شنودة الثالث',
    ),
    PriestSermonTemplate(
      id: 'great_lent_journey',
      seasonTag: 'الصوم الكبير',
      title: 'الصوم المقبول: رحلة شفاء القلب نحو القيامة',
      scriptureRef: 'إشعياء ٥٨: ٦–٩ • متى ٦: ١٦–١٨',
      keyVerse: '«يَكُونُ صَوْمُكُمْ بِالْفَرَحِ وَالابْتِهَاجِ وَالأَعْيَادِ الطَّيِّبَةِ»',
      points: [
        'الصوم ليس نظاماً غذائياً بل تدريب على إخضاع الجسد للروح.',
        'أجنحة الصوم الثلاثة: الصلاة المخدعية + الصدقة الخفية + المصالحة.',
        'التدرج في آحاد الصوم الكبير من الكنوز حتى التناصير.',
      ],
      patristicQuote: 'ليصم اللسان عن الإدانة والعين عن النظرة الشريرة والأذن عن النميمة، هذا هو الصوم الحقيقي.',
      patristicAuthor: 'القديس باسيليوس الكبير',
    ),
    PriestSermonTemplate(
      id: 'resurrection_joy',
      seasonTag: 'القيامة والخماسين',
      title: 'قوة القيامة في حياتنا اليومية',
      scriptureRef: '١ كورنثوس ١٥: ٥٥–٥٧ • فيلبي ٣: ١٠',
      keyVerse: '«لأَعْرِفَهُ، وَقُوَّةَ قِيَامَتِهِ، وَشَرِكَةَ آلاَمِهِ»',
      points: [
        'القيامة ليست حدثاً في الماضي بل قوة حية تقيمنا من كل ضعف اليوم.',
        'تحوّل التلاميذ من الخوف خلف الأبواب المغلقة إلى الشهادة الجريئة.',
        'كيف نعيش كأبناء قيامة وفرح حتى وسط التجارب.',
      ],
      patristicQuote: 'بدخول القيامة صار الموت عبوراً للحياة وصار الفرح هو العلامة الأولى للمسيحي.',
      patristicAuthor: 'الأب متى المسكين',
    ),
    PriestSermonTemplate(
      id: 'comfort_trials_funeral',
      seasonTag: 'التعزية والتجارب',
      title: 'رجاء الحياة الأبدية وتعزية الله في الألم',
      scriptureRef: 'يوحنا ١١: ٢٥ • ٢ كورنثوس ١: ٣–٤',
      keyVerse: '«إِلهُ كُلِّ تَعْزِيَةٍ، الَّذِي يُعَزِّينَا فِي كُلِّ ضِيقَتِنَا»',
      points: [
        'المسيح بكى عند قبر لعازر؛ الله يشاركنا دموعنا ولا يستهين بألمنا.',
        'لا يكون موت لعبيدك بل هو انتقال إلى نور القديسين وأحضان الآباء.',
        'أحباؤنا سبقونا إلى الكنيسة المنتصرة ونلتقي بهم في كل قداس عند المذبح.',
      ],
      patristicQuote: 'ليس لنا هنا مدينة باقية، لكننا نطلب العتيدة؛ حيث يمسح الله كل دمعة من عيوننا.',
      patristicAuthor: 'القمص بيشوي كامل',
    ),
    PriestSermonTemplate(
      id: 'service_humility',
      seasonTag: 'الخدمة والافتقاد',
      title: 'الخدمة المتضعة: غسل الأرجل بالمحبة العملية',
      scriptureRef: 'يوحنا ١٣: ١٢–١٧ • متى ٢٠: ٢٦–٢٨',
      keyVerse: '«لأَنَّ ابْنَ الإِنْسَانِ أَيْضاً لَمْ يَأْتِ لِيُخْدَمَ بَلْ لِيَخْدِمَ»',
      points: [
        'المقياس الحقيقي للنجاح الروحي هو مقدار المحبة والاتضاع لا التصفيق.',
        'الافتقاد الفردي هو سر ربح النفوس البعيدة والمجروحة.',
        'ثبات الخادم في مخدعه هو مصدر القوة والنعمة في خدمته.',
      ],
      patristicQuote: 'الخادم الحقيقي يختفي لكي يظهر المسيح وحده أمام المخدومين.',
      patristicAuthor: 'الأنبا موسى (أسقف الشباب)',
    ),
  ];
}
