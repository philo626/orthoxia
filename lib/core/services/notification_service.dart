import 'dart:ui' show Color;
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'coptic_calendar_service.dart';
import 'coptic_fast_service.dart';
import 'patron_saint_service.dart';
import 'storage_service.dart';

class DailyBibleVerse {
  final String text;
  final String reference;
  final String encouragement;

  const DailyBibleVerse({
    required this.text,
    required this.reference,
    this.encouragement = '',
  });
}

/// Manages:
/// 1) 30-day rolling distinct Daily Bible Verse (65-verse per-user salted pool) & Patron Saint notifications
/// 2) Real customizable Agpeya Hour prayer alarms («يلا بينا نصلي يا [اسمك] — صلاة [الساعة]») — strictly opt-in
/// 3) Optional gentle Family Prayer reminder + Coptic Birthday & Patron Feast
/// 4) Crisp Orthodoxia app logo (monochrome status icon + full-color largeIcon + Coptic gold accent) on EVERY notification!
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static const int _dailyVerseBaseId = 1100; // 1100..1129 (30 distinct rolling days)
  static const int _patronSaintBaseId = 3100; // 3100..3113 (14 distinct rolling days)
  static const int _copticBriefingBaseId = 6100; // 6100..6113 (14 rolling days of Coptic Synaxarium & Fasting)
  static const int _fastingEveBaseId = 6200; // 6200..6213 (8:00 PM eve-of-fasting reminders for next 14 days)
  static const int _familyPrayerNotificationId = 2001;
  static const int _copticBirthdayNotificationId = 5001;
  static const int _patronFeastNotificationId = 5002;
  static const String agpeyaAlarmsPrefsKey = 'agpeya_optional_alarms_v1';

  static const Color _kNotifGold = Color(0xFFC99B3B);
  static const String _kSmallIcon = '@drawable/ic_stat_orthodoxia';
  // Real raster 256x256 PNG inside res/drawable-nodpi/ so Android BitmapFactory
  // ALWAYS renders the full-color Orthodoxia logo (unlike AdaptiveIcon @mipmap/ic_launcher XML!).
  static const DrawableResourceAndroidBitmap _kLargeAppLogo =
      DrawableResourceAndroidBitmap('notif_app_logo');

  /// Optional callback fired when user taps an Agpeya prayer notification (`hourId` = prime/terce/...).
  static void Function(String hourId)? onPrayerNotificationTapped;

  /// Unified deep-link callback fired whenever ANY notification (Agpeya hour, Daily Verse,
  /// Synaxarium, Fasting/Feast, Patron Saint, Coptic Birthday, or Confession alert) is tapped.
  static void Function(String payload)? onNotificationTapped;

  /// Queued payload when the app was cold-launched by tapping a notification before the
  /// main navigation shell mounted. Consumed automatically once the shell initializes.
  static String? _pendingPayload;

  static String? consumePendingPayload() {
    final p = _pendingPayload;
    _pendingPayload = null;
    return p;
  }

  static void dispatchPayload(String rawPayload) {
    final payload = rawPayload.trim();
    if (payload.isEmpty) return;

    if (onNotificationTapped != null) {
      _pendingPayload = null;
      onNotificationTapped!.call(payload);
    } else {
      _pendingPayload = payload;
    }

    if (payload.startsWith('agpeya:')) {
      final hourId = payload.substring('agpeya:'.length).trim();
      if (hourId.isNotEmpty) {
        onPrayerNotificationTapped?.call(hourId);
      }
    }
  }

  static const Map<
      String,
      ({
        int id,
        int hour,
        int minute,
        String hourNameAr,
        String title,
        String body,
      })> agpeyaAlarmCatalog = {
    'prime': (
      id: 4001,
      hour: 6,
      minute: 30,
      hourNameAr: 'باكر',
      title: 'وقت صلاة باكر',
      body: '«باكر يا رب تسمع صوتي، بالغداة أقف أمامك وتراني» — دقائق هادئة تبارك بداية يومك.',
    ),
    'terce': (
      id: 4002,
      hour: 9,
      minute: 0,
      hourNameAr: 'الساعة الثالثة',
      title: 'وقت صلاة الساعة الثالثة',
      body: 'تذكار حلول الروح القدس المعزي — ارفع قلبك بصلاة قصيرة تملأ شغلك ويومك نعمة.',
    ),
    'sext': (
      id: 4003,
      hour: 12,
      minute: 0,
      hourNameAr: 'الساعة السادسة',
      title: 'وقت صلاة الساعة السادسة',
      body: 'تذكار صلب رب المجد — استراحة روحية صغيرة في نص اليوم تريح قلبك.',
    ),
    'none': (
      id: 4004,
      hour: 15,
      minute: 0,
      hourNameAr: 'الساعة التاسعة',
      title: 'وقت صلاة الساعة التاسعة',
      body: '«اذكرني يا رب متى جئت في ملكوتك» — لحظة هدوء وتسليم لربنا.',
    ),
    'vespers': (
      id: 4005,
      hour: 17,
      minute: 30,
      hourNameAr: 'الغروب',
      title: 'وقت صلاة الغروب',
      body: 'بداية المساء واليوم القبطي الجديد — اشكر ربنا على ستره ومعونته طول النهار.',
    ),
    'compline': (
      id: 4006,
      hour: 21,
      minute: 0,
      hourNameAr: 'النوم',
      title: 'وقت صلاة النوم',
      body: 'سلّم يومك وقلبك بين إيدين ربنا عشان يهبك ليلة هادية وسلام عميق.',
    ),
    'midnight': (
      id: 4007,
      hour: 23,
      minute: 30,
      hourNameAr: 'نصف الليل',
      title: 'وقت صلاة نصف الليل',
      body: '«في نصف الليل أقوم لأحمدك على أحكام عدلك» — سهر هادي ومناجاة حلوة مع الفادي.',
    ),
  };

  static const List<String> _rotatingPrayerEncouragements = [
    'دقيقتين مع ربنا دلوقتي هيغيّروا باقي يومك كله بالسلام والفرح.',
    'ربنا مستني يسمع صوتك مش عشان الكلام الكتير، بل عشان بيحب يقعد معاك.',
    'اركن هموم اليوم لحظة، وابدأ صلاتك.. المسيح شايل عنك كل تقِل.',
    'حتى لو مشغول، مزمور واحد من قلبك بيفتح السما قدامك دلوقتي.',
    'الصلاة هي النفس اللي بيحيي الروح — خُد نَفس هادي وابدأ مع يسوع.',
    'قلب واحد مرفوع للسما أقوى من ألف قلق.. يلا نبدأ بهدوء.',
    'كل مرة بتختار تقف قدام ربنا، هو بيسبقك ويملاك طمأنينة وقوة جديدة.',
  ];

  /// 65 distinct, verified Arabic Bible verses with unique daily encouragement reflections.
  static const List<DailyBibleVerse> dailyVerses = [
    DailyBibleVerse(
      text: '«اَلرَّبُّ رَاعِيَّ فَلاَ يُعْوِزُنِي شَيْءٌ. فِي مَرَاعٍ خُضْرٍ يُرْبِضُنِي. إِلَى مِيَاهِ الرَّاحَةِ يُورِدُنِي»',
      reference: 'مزمور ٢٣: ١-٢',
      encouragement: 'مهما كان يومك مليان تفاصيل، الراعي الصالح ماشي قدامك ومرتّب كل خطوة.',
    ),
    DailyBibleVerse(
      text: '«تَعَالَوْا إِلَيَّ يَا جَمِيعَ الْمُتْعَبِينَ وَالثَّقِيلِي الأَحْمَالِ، وَأَنَا أُرِيحُكُمْ»',
      reference: 'متى ١١: ٢٨',
      encouragement: 'مش لازم تشيل هم بكرة لوحدك.. سيبه النهاردة عند رجلين يسوع.',
    ),
    DailyBibleVerse(
      text: '«لاَ تَخَفْ لأَنِّي مَعَكَ. لاَ تَتَلَفَّتْ لأَنِّي إِلهُكَ. قَدْ أَيَّدْتُكَ وَأَعَنْتُكَ»',
      reference: 'إشعياء ٤١: ١٠',
      encouragement: 'إيد ربنا سانداك النهاردة قبل ما تطلب حتى — امشِ بطمأنينة.',
    ),
    DailyBibleVerse(
      text: '«أَسْتَطِيعُ كُلَّ شَيْءٍ فِي الْمَسِيحِ الَّذِي يُقَوِّينِي»',
      reference: 'فيلبي ٤: ١٣',
      encouragement: 'القوة مش من مجهودك لوحده، بل من نعمة المسيح اللي شغّالة جواك.',
    ),
    DailyBibleVerse(
      text: '«اَلرَّبُّ نُورِي وَخَلاَصِي، مِمَّنْ أَخَافُ؟ الرَّبُّ حِصْنُ حَيَاتِي، مِمَّنْ أَرْتَعِبُ؟»',
      reference: 'مزمور ٢٧: ١',
      encouragement: 'لما ربنا يكون نورك، مفيش ضلمة ولا حيرة تقدر تكسرك.',
    ),
    DailyBibleVerse(
      text: '«سَلاَماً أَتْرُكُ لَكُمْ. سَلاَمِي أُعْطِيكُمْ. لاَ تَضْطَرِبْ قُلُوبُكُمْ وَلاَ تَرْهَبْ»',
      reference: 'يوحنا ١٤: ٢٧',
      encouragement: 'اطلب سلام المسيح في قلبك النهاردة؛ ده سلام مفيش ظروف تقدر تاخده منك.',
    ),
    DailyBibleVerse(
      text: '«نَعْلَمُ أَنَّ كُلَّ الأَشْيَاءِ تَعْمَلُ مَعاً لِلْخَيْرِ لِلَّذِينَ يُحِبُّونَ اللهَ»',
      reference: 'رومية ٨: ٢٨',
      encouragement: 'حتى الحاجات اللي لسه مش فاهمها دلوقتي، ربنا بيحيكها للخير في وقته.',
    ),
    DailyBibleVerse(
      text: '«تَوَكَّلْ عَلَى الرَّبِّ بِكُلِّ قَلْبِكَ، وَعَلَى فَهْمِكَ لاَ تَعْتَمِدْ»',
      reference: 'أمثال ٣: ٥',
      encouragement: 'سلّم طريقك للرب النهاردة وثق إنه شايف الصورة الكاملة أكتر مننا.',
    ),
    DailyBibleVerse(
      text: '«أَلْقِ عَلَى الرَّبِّ هَمَّكَ فَهُوَ يَعُولُكَ. لاَ يَدَعُ الصِّدِّيقَ يَتَزَعْزَعُ إِلَى الأَبَدِ»',
      reference: 'مزمور ٥٥: ٢٢',
      encouragement: 'ربنا بيعولك وبيهتم بأصغر تفصيلة في حياتك وبيتك.',
    ),
    DailyBibleVerse(
      text: '«اِفْرَحُوا فِي الرَّبِّ كُلَّ حِينٍ، وَأَقُولُ أَيْضاً: افْرَحُوا»',
      reference: 'فيلبي ٤: ٤',
      encouragement: 'الفرح الحقيقي قرار وثقة إن ربنا معانا في كل لحظة.',
    ),
    DailyBibleVerse(
      text: '«اَلرَّبُّ يُقَاتِلُ عَنْكُمْ وَأَنْتُمْ تَصْمُتُونَ»',
      reference: 'خروج ١٤: ١٤',
      encouragement: 'في معارك مش محتاجة قلقك.. محتاجة صلاتك وهدوء ثقتك في ربنا.',
    ),
    DailyBibleVerse(
      text: '«لأَنَّهُ هكَذَا أَحَبَّ اللهُ الْعَالَمَ حَتَّى بَذَلَ ابْنَهُ الْوَحِيدَ، لِكَيْ لاَ يَهْلِكَ كُلُّ مَنْ يُؤْمِنُ بِهِ»',
      reference: 'يوحنا ٣: ١٦',
      encouragement: 'أنت غالي جداً عند الله — قيمتك اتكتبت بدم المسيح على الصليب.',
    ),
    DailyBibleVerse(
      text: '«سِرَاجٌ لِرِجْلِي كَلاَمُكَ وَنُورٌ لِسَبِيلِي»',
      reference: 'مزمور ١١٩: ١٠٥',
      encouragement: 'افتح الإنجيل ولو ٥ دقايق النهاردة، كلمة واحدة منه تنوّرلك خطوتك الجاية.',
    ),
    DailyBibleVerse(
      text: '«تَكْفِيكَ نِعْمَتِي، لأَنَّ قُوَّتِي فِي الضَّعْفِ تُكْمَلُ»',
      reference: '٢ كورنثوس ١٢: ٩',
      encouragement: 'ما تخجلش من ضعفك قدام ربنا؛ ده بالظبط المكان اللي نعمته بتبان فيه.',
    ),
    DailyBibleVerse(
      text: '«مُلْقِينَ كُلَّ هَمِّكُمْ عَلَيْهِ، لأَنَّهُ هُوَ يَعْتَنِي بِكُمْ»',
      reference: '١ بطرس ٥: ٧',
      encouragement: 'تعبير «يعتني بكم» يعني قلب أب سهران عليك ومش ناسي احتياجك.',
    ),
    DailyBibleVerse(
      text: '«أَنَا هُوَ نُورُ الْعَالَمِ. مَنْ يَتْبَعْنِي فَلاَ يَمْشِي فِي الظُّلْمَةِ بَلْ يَكُونُ لَهُ نُورُ الْحَيَاةِ»',
      reference: 'يوحنا ٨: ١٢',
      encouragement: 'خلّي عينك على نور المسيح النهاردة، والباقي كله هيبقى واضح.',
    ),
    DailyBibleVerse(
      text: '«اُطْلُبُوا أَوَّلاً مَلَكُوتَ اللهِ وَبِرَّهُ، وَهذِهِ كُلُّهَا تُزَادُ لَكُمْ»',
      reference: 'متى ٦: ٣٣',
      encouragement: 'لما تبدأ يومك بربنا، هو يتولى بركة شغلك وبيتك وكل احتياجك.',
    ),
    DailyBibleVerse(
      text: '«لاَ تَهْتَمُّوا بِشَيْءٍ، بَلْ فِي كُلِّ شَيْءٍ بِالصَّلاَةِ وَالدُّعَاءِ مَعَ الشُّكْرِ»',
      reference: 'فيلبي ٤: ٦',
      encouragement: 'حوّل كل فكرة قلق النهاردة لصلاة قصيرة وشكر، وشوف السلام اللي هيملى قلبك.',
    ),
    DailyBibleVerse(
      text: '«قَلْباً نَقِيّاً اخْلُقْ فِيَّ يَا اللهُ، وَرُوحاً مُسْتَقِيماً جَدِّدْ فِي دَاخِلِي»',
      reference: 'مزمور ٥١: ١٠',
      encouragement: 'كل يوم مع ربنا بداية جديدة ونعمة بتجدّد القلب من جوه.',
    ),
    DailyBibleVerse(
      text: '«أَمَّا أَنَا وَبَيْتِي فَنَعْبُدُ الرَّبَّ»',
      reference: 'يشوع ٢٤: ١٥',
      encouragement: 'صلاة قصيرة في البيت بتخليه كنيسة صغيرة مليانة بركة وسلام.',
    ),
    DailyBibleVerse(
      text: '«لأَنَّهُ حَيْثُمَا اجْتَمَعَ اثْنَانِ أَوْ ثَلاَثَةٌ بِاسْمِي فَهُنَاكَ أَكُونُ فِي وَسْطِهِمْ»',
      reference: 'متى ١٨: ٢٠',
      encouragement: 'المسيح حاضر في وسط بيتك وعيلتك كل ما تذكروا اسمه بالمحبة.',
    ),
    DailyBibleVerse(
      text: '«ذُوقُوا وَانْظُرُوا مَا أَطْيَبَ الرَّبَّ! طُوبَى لِلرَّجُلِ الْمُتَوَكِّلِ عَلَيْهِ»',
      reference: 'مزمور ٣٤: ٨',
      encouragement: 'العلاقة مع ربنا مش واجب تقيل.. دي أطيب وأحلى عِشرة تريح النفس.',
    ),
    DailyBibleVerse(
      text: '«قَرِيبٌ هُوَ الرَّبُّ مِنَ الْمُنْكَسِرِي الْقُلُوبِ، وَيُخَلِّصُ الْمُنْسَحِقِي الرُّوحِ»',
      reference: 'مزمور ٣٤: ١٨',
      encouragement: 'لو قلبك متضايق النهاردة، تأكد إن ربنا أقرب ليك من أي وقت تاني.',
    ),
    DailyBibleVerse(
      text: '«فَرِحِينَ فِي الرَّجَاءِ، صَابِرِينَ فِي الضَّيْقِ، مُواظِبِينَ عَلَى الصَّلاَةِ»',
      reference: 'رومية ١٢: ١٢',
      encouragement: 'تلات مفاتيح ليوم مبارك: رجاء حلو، صبر هادي، وصلاة بسيطة متواصلة.',
    ),
    DailyBibleVerse(
      text: '«إِنَّمَا خَيْرٌ وَرَحْمَةٌ يَتْبَعَانِنِي كُلَّ أَيَّامِ حَيَاتِي»',
      reference: 'مزمور ٢٣: ٦',
      encouragement: 'الرحمة والخير مش صدفة.. ده وعد ربنا ماشي وراك كل يوم.',
    ),
    DailyBibleVerse(
      text: '«تَشَدَّدْ وَتَشَجَّعْ! لاَ تَرْهَبْ وَلاَ تَرْتَعِبْ لأَنَّ الرَّبَّ إِلهَكَ مَعَكَ حَيْثُمَا تَذْهَبُ»',
      reference: 'يشوع ١: ٩',
      encouragement: 'ادخل يومك بشجاعة؛ لأنك مش رايح لوحدك، ربنا معاك في كل مكان.',
    ),
    DailyBibleVerse(
      text: '«وَأَمَّا مُنْتَظِرُو الرَّبِّ فَيُجَدِّدُونَ قُوَّةً. يَرْفَعُونَ أَجْنِحَةً كَالنُّسُورِ»',
      reference: 'إشعياء ٤٠: ٣١',
      encouragement: 'الانتظار مع ربنا مش تأخير — ده تجهيز وتجديد قوة عشان تطير لفوق.',
    ),
    DailyBibleVerse(
      text: '«سَلِّمْ لِلرَّبِّ طَرِيقَكَ وَاتَّكِلْ عَلَيْهِ وَهُوَ يُجْرِي»',
      reference: 'مزمور ٣٧: ٥',
      encouragement: 'اعمل اللي عليك بأمانة، وسيب النتيجة على اللي بيدبّر كل حاجة أحسن مننا.',
    ),
    DailyBibleVerse(
      text: '«مَحَبَّةً أَبَدِيَّةً أَحْبَبْتُكِ، مِنْ أَجْلِ ذلِكَ أَدَمْتُ لَكِ الرَّحْمَةَ»',
      reference: 'إرميا ٣١: ٣',
      encouragement: 'محبة ربنا ليك ثابتة ومش بتتغيّر بتغيّر مزاجك ولا ظروفك.',
    ),
    DailyBibleVerse(
      text: '«إِذَا جُزْتَ فِي الْمِيَاهِ فَأَنَا مَعَكَ، وَفِي الأَنْهَارِ فَلاَ تَغْمُرُكَ»',
      reference: 'إشعياء ٤٣: ٢',
      encouragement: 'مفيش ضيقة هتغلبك طول ما إيد المسيح ماسكة إيدك.',
    ),
    DailyBibleVerse(
      text: '«اِحْمَدُوا الرَّبَّ لأَنَّهُ صَالِحٌ، لأَنَّ إِلَى الأَبَدِ رَحْمَتَهُ»',
      reference: 'مزمور ١٣٦: ١',
      encouragement: 'ابدأ يومك بحاجة واحدة تشكر ربنا عليها.. الشكر بيفتح أبواب بركة كتير.',
    ),
    DailyBibleVerse(
      text: '«هذَا هُوَ الْيَوْمُ الَّذِي صَنَعُهُ الرَّبُّ، نَبْتَهِجُ وَنَفْرَحُ فِيهِ»',
      reference: 'مزمور ١١٨: ٢٤',
      encouragement: 'النهاردة هدية جديدة من إيد ربنا — استقبله بابتسامة ورجاء.',
    ),
    DailyBibleVerse(
      text: '«لأَنَّهُ يَعْرِفُ طَرِيقِي. إِذَا جَرَّبَنِي أَخْرُجُ كَالذَّهَبِ»',
      reference: 'أيوب ٢٣: ١٠',
      encouragement: 'كل تجربة بتعدّي بيها بسلام بتنقّي قلبك وتخليك أقرب للسما.',
    ),
    DailyBibleVerse(
      text: '«اَللهُ لَنَا مَلْجَأٌ وَقُوَّةٌ. عَوْناً فِي الضِّيقَاتِ وُجِدَ شَدِيداً»',
      reference: 'مزمور ٤٦: ١',
      encouragement: 'في أي لحظة ضغط، ارفع صلاة سهمية: «يا رب يسوع المسيح أعنّي».',
    ),
    DailyBibleVerse(
      text: '«كُفُّوا وَاعْلَمُوا أَنِّي أَنَا اللهُ»',
      reference: 'مزمور ٤٦: ١٠',
      encouragement: 'اهدا شوية من دوشة الأفكار.. ربنا ضابط الكل وصاحب الكلمة الأخيرة.',
    ),
    DailyBibleVerse(
      text: '«إِنْ كَانَ اللهُ مَعَنَا، فَمَنْ عَلَيْنَا؟»',
      reference: 'رومية ٨: ٣١',
      encouragement: 'ربنا في صفّك وبيحرسك — كمّل طريقك بقلب مطمن.',
    ),
    DailyBibleVerse(
      text: '«وَإِلهُ الرَّجَاءِ لِيَمْلأْكُمْ كُلَّ سُرُورٍ وَسَلاَمٍ فِي الإِيمَانِ»',
      reference: 'رومية ١٥: ١٣',
      encouragement: 'اطلب من ربنا النهاردة قلب مليان رجاء يفرّحك ويفرّح اللي حواليك.',
    ),
    DailyBibleVerse(
      text: '«مِنْ قِبَلِ الرَّبِّ تَتَثَبَّتُ خَطَوَاتُ الإِنْسَانِ وَفِي طَرِيقِهِ يُسَرُّ»',
      reference: 'مزمور ٣٧: ٢٣',
      encouragement: 'خطوة واحدة صغيرة مع ربنا كل يوم بتعمل فرق عظيم على المدى الطويل.',
    ),
    DailyBibleVerse(
      text: '«لاَ يَغْلِبَنَّكَ الشَّرُّ بَلِ اغْلِبِ الشَّرَّ بِالْخَيْرِ»',
      reference: 'رومية ١٢: ٢١',
      encouragement: 'كلمة طيبة أو مسامحة النهاردة تقدر تغيّر يوم إنسان بالكامل.',
    ),
    DailyBibleVerse(
      text: '«طُوبَى لِصَانِعِي السَّلاَمِ، لأَنَّهُمْ أَبْنَاءَ اللهِ يُدْعَوْنَ»',
      reference: 'متى ٥: ٩',
      encouragement: 'خليك سبب سلام وراحة في المكان اللي أنت فيه النهاردة.',
    ),
    DailyBibleVerse(
      text: '«كُلُّ شَيْءٍ مُسْتَطَاعٌ لِلْمُؤْمِنِ»',
      reference: 'مرقس ٩: ٢٣',
      encouragement: 'اللي صعب عند الناس، سهل جداً وبسيط عند إلهنا الصالح.',
    ),
    DailyBibleVerse(
      text: '«أَشْكُرُ إِلهِي عِنْدَ كُلِّ ذِكْرِي إِيَّاكُمْ»',
      reference: 'فيلبي ١: ٣',
      encouragement: 'افتكر حبايبك النهاردة في صلاة قصيرة.. صلاتك لأجلهم بركة ليك وليهم.',
    ),
    DailyBibleVerse(
      text: '«بِصَبْرِكُمُ اقْتَنُوا أَنْفُسَكُمْ»',
      reference: 'لوقا ٢١: ١٩',
      encouragement: 'الصبر بهدوء مش ضعف — ده علامة قلب واثق إن ربنا بيتصرّف.',
    ),
    DailyBibleVerse(
      text: '«أَنَا مَعَكُمْ كُلَّ الأَيَّامِ إِلَى انْقِضَاءِ الدَّهْرِ»',
      reference: 'متى ٢٨: ٢٠',
      encouragement: 'مفيش يوم واحد هتصحى فيه لوحدك.. وعد المسيح شغّال النهاردة وكل يوم.',
    ),
    DailyBibleVerse(
      text: '«لأَنَّهُ يُوصِي مَلاَئِكَتَهُ بِكَ لِكَيْ يَحْفَظُوكَ فِي كُلِّ طُرُقِكَ»',
      reference: 'مزمور ٩١: ١١',
      encouragement: 'خروجك ودخولك محروسين بصلوات القديسين وملائكة السلام.',
    ),
    DailyBibleVerse(
      text: '«السَّاكِنُ فِي سِتْرِ الْعَلِيِّ، فِي ظِلِّ الْقَدِيرِ يَبِيتُ»',
      reference: 'مزمور ٩١: ١',
      encouragement: 'أأمن مكان في الدنيا هو إنك تستخبى تحت ستر ربنا بالصلاة.',
    ),
    DailyBibleVerse(
      text: '«أُعَلِّمُكَ وَأُرْشِدُكَ الطَّرِيقَ الَّتِي تَسْلُكُهَا. أَنْصَحُكَ. عَيْنِي عَلَيْكَ»',
      reference: 'مزمور ٣٢: ٨',
      encouragement: 'لو محتار في قرار، اطلب إرشاد ربنا.. عينه عليك ومش هيسيبك تتوه.',
    ),
    DailyBibleVerse(
      text: '«إِنَّ مَرَاحِمَهُ لاَ تَزُولُ. هِيَ جَدِيدَةٌ فِي كُلِّ صَبَاحٍ. كَثِيرَةٌ أَمَانَتُكَ»',
      reference: 'مراثي إرميا ٣: ٢٢-٢٣',
      encouragement: 'مهما كان إمبارح صعب، النهاردة صباح جديد ومراحم ربنا اتجددت ليك.',
    ),
    DailyBibleVerse(
      text: '«أَنَا أَعْرِفُ الأَفْكَارَ الَّتِي أَنَا مُفْتَكِرٌ بِهَا عَنْكُمْ، يَقُولُ الرَّبُّ، أَفْكَارَ سَلاَمٍ لاَ شَرٍّ»',
      reference: 'إرميا ٢٩: ١١',
      encouragement: 'خطة ربنا لحياتك دايماً فيها سلام ومستقبل أحلى مما تتخيل.',
    ),
    DailyBibleVerse(
      text: '«لاَ تَخَفْ لأَنِّي فَدَيْتُكَ. دَعَوْتُكَ بِاسْمِكَ. أَنْتَ لِي»',
      reference: 'إشعياء ٤٣: ١',
      encouragement: 'ربنا يعرفك باسمك وبيحبك بشخصك.. أنت بتاعه وفي إيده الأمينة.',
    ),
    DailyBibleVerse(
      text: '«بَارِكِي يَا نَفْسِي الرَّبَّ، وَلاَ تَنْسَيْ كُلَّ حَسَنَاتِهِ»',
      reference: 'مزمور ١٠٣: ٢',
      encouragement: 'عدّ النِعم الصغيرة اللي في حياتك النهاردة وهتحس بسلام عجيب.',
    ),
    DailyBibleVerse(
      text: '«يَشْفِي الْمُنْكَسِرِي الْقُلُوبِ، وَيَجْبُرُ كَسْرَهُمْ»',
      reference: 'مزمور ١٤٧: ٣',
      encouragement: 'الطبيب الحقيقي للنفوس قادر يجبر كل وجع ويرجّع الفرح لقلبك.',
    ),
    DailyBibleVerse(
      text: '«طَلَبْتُ إِلَى الرَّبِّ فَاسْتَجَابَ لِي، وَمِنْ كُلِّ مَخَاوِفِي أَنْقَذَنِي»',
      reference: 'مزمور ٣٤: ٤',
      encouragement: 'ارفع صوتك بالصلاة النهاردة؛ مفيش صلاة بتطلع بصدق وبترجع فاضية.',
    ),
    DailyBibleVerse(
      text: '«اَلرَّبُّ قُوَّتِي وَتُرْسِي. عَلَيْهِ اتَّكَلَ قَلْبِي فَانْتَصَرْتُ»',
      reference: 'مزمور ٢٨: ٧',
      encouragement: 'اتكالك على ربنا هو سر غلبتك الحقيقية في يومك.',
    ),
    DailyBibleVerse(
      text: '«اِصْنَعُوا كُلَّ شَيْءٍ بِمَحَبَّةٍ»',
      reference: '١ كورنثوس ١٦: ١٤',
      encouragement: 'المحبة الصادقة بتخلي أصغر عمل تعمله النهاردة ليه قيمة سماوية.',
    ),
    DailyBibleVerse(
      text: '«اَلْمَحَبَّةُ تَتَأَنَّى وَتَرْفُقُ... الْمَحَبَّةُ لاَ تَسْقُطُ أَبَداً»',
      reference: '١ كورنثوس ١٣: ٤، ٨',
      encouragement: 'لو احترت تتعامل إزاي مع حد النهاردة، اختار الرفق والمحبة وهتغلب.',
    ),
    DailyBibleVerse(
      text: '«صَلُّوا بِلاَ انْقِطَاعٍ. اشْكُرُوا فِي كُلِّ شَيْءٍ»',
      reference: '١ تسالونيكي ٥: ١٧-١٨',
      encouragement: 'الصلاة السهمية وسط الزحمة بتخلي قلبك متوصل بالسما طول النهار.',
    ),
    DailyBibleVerse(
      text: '«لأَنَّ اللهَ لَمْ يُعْطِنَا رُوحَ الْفَشَلِ، بَلْ رُوحَ الْقُوَّةِ وَالْمَحَبَّةِ وَالنُّصْحِ»',
      reference: '٢ تيموثاوس ١: ٧',
      encouragement: 'ابعد عن روح الخوف واليأس — جواك روح القوة والمحبة والحكمة.',
    ),
    DailyBibleVerse(
      text: '«اَلْجَمِيعَ قَدْ غَلَبْنَا فِيهِ بِالَّذِي أَحَبَّنَا»',
      reference: 'رومية ٨: ٣٧',
      encouragement: 'أنت مش ضعيف ولا مهزوم؛ في المسيح أنت أعظم من منتصر.',
    ),
    DailyBibleVerse(
      text: '«لاَ تَفْشَلْ فِي عَمَلِ الْخَيْرِ، لأَنَّنَا سَنَحْصُدُ فِي وَقْتِهِ إِنْ كُنَّا لاَ نَكِلُّ»',
      reference: 'غلاطية ٦: ٩',
      encouragement: 'كل تعب محبة أو صلاة أو خدمة بتزرعها النهاردة هتحصدها بركة في وقتها.',
    ),
    DailyBibleVerse(
      text: '«اَلرَّبُّ يَحْفَظُ خُرُوجَكَ وَدُخُولَكَ مِنَ الآنَ وَإِلَى الدَّهْرِ»',
      reference: 'مزمور ١٢١: ٨',
      encouragement: 'ارشم الصليب قبل ما تتحرك النهاردة وثق إن ربنا حافظ مشوارك.',
    ),
    DailyBibleVerse(
      text: '«أَرْفَعُ عَيْنَيَّ إِلَى الْجِبَالِ، مِنْ حَيْثُ يَأْتِي عَوْنِي. مَعُونَتِي مِنْ عِنْدِ الرَّبِّ»',
      reference: 'مزمور ١٢١: ١-٢',
      encouragement: 'لما الدنيا تضيق تحت، ارفع عينيك لفوق.. المعونة جاية من عند خالق السما والأرض.',
    ),
    DailyBibleVerse(
      text: '«اِفْرَحْ يَا قَلْبَ طَالِبِي الرَّبِّ»',
      reference: 'مزمور ١٠٥: ٣',
      encouragement: 'مجرد إنك بتدور على ربنا النهاردة، دي علامة إن نعمته شغالة في قلبك.',
    ),
    DailyBibleVerse(
      text: '«اَلرَّبُّ يَمْلِكُ إِلَى الأَبَدِ»',
      reference: 'خروج ١٥: ١٨',
      encouragement: 'اطمئن.. الكون كله والنهاردة وبكرة في إيد ملك الملوك.',
    ),
    DailyBibleVerse(
      text: '«لاَ تَشْمَتِي بِي يَا عَدُوَّتِي، إِذَا سَقَطْتُ أَقُومُ. إِذَا جَلَسْتُ فِي الظُّلْمَةِ فَالرَّبُّ نُورٌ لِي»',
      reference: 'ميخا ٧: ٨',
      encouragement: 'لو وقعت أو قصّرت في قانونك، قوم تاني بهدوء — التوبة دايماً بابها مفتوح.',
    ),
    DailyBibleVerse(
      text: '«أَمَّا أَنَا فَلْيَغِيثَنِي الرَّبُّ، لأَنِّي مِسْكِينٌ وَفَقِيرٌ. الرَّبُّ يَهْتَمُّ بِي»',
      reference: 'مزمور ٤٠: ١٧',
      encouragement: 'أكبر راحة في الدنيا إنك تتأكد إن ربنا بنفسه مهتم بتفاصيلك النهاردة.',
    ),
    DailyBibleVerse(
      text: '«قَرِيبٌ هُوَ الرَّبُّ لِكُلِّ الَّذِينَ يَدْعُونَهُ، الَّذِينَ يَدْعُونَهُ بِالْحَقِّ»',
      reference: 'مزمور ١٤٥: ١٨',
      encouragement: 'نداء واحد صادق من قلبك بيوصل للسما في لحظة.',
    ),
    DailyBibleVerse(
      text: '«إِلَيْكَ يَا رَبُّ أَرْفَعُ نَفْسِي. يَا إِلهِي عَلَيْكَ تَوَكَّلْتُ فَلاَ تَدَعْنِي أَخْزَى»',
      reference: 'مزمور ٢٥: ١-٢',
      encouragement: 'عمر اللي يتكل على ربنا ما يندم ولا يخزى أبداً.',
    ),
    DailyBibleVerse(
      text: '«لاَ تَخَفْ، آمِنْ فَقَطْ»',
      reference: 'مرقس ٥: ٣٦',
      encouragement: 'كلمتين بس من فم المسيح يطفوا أي خوف جواك النهاردة.',
    ),
    DailyBibleVerse(
      text: '«فِي الْعَالَمِ سَيَكُونُ لَكُمْ ضِيقٌ، وَلكِنْ ثِقُوا: أَنَا قَدْ غَلَبْتُ الْعَالَمَ»',
      reference: 'يوحنا ١٦: ٣٣',
      encouragement: 'ثق إن اللي ماسك إيدك غلب العالم وكل ضيقاته بالفعل.',
    ),
    DailyBibleVerse(
      text: '«أُحِبُّكَ يَا رَبُّ يَا قُوَّتِي. الرَّبُّ صَخْرَتِي وَحِصْنِي وَمُنْقِذِي»',
      reference: 'مزمور ١٨: ١-٢',
      encouragement: 'لما تتسند على الصخرة الحقيقية، مفيش ريح تهزّك.',
    ),
    DailyBibleVerse(
      text: '«أُبَارِكُ الرَّبَّ فِي كُلِّ حِينٍ. دَائِماً تَسْبِيحُهُ فِي فَمِي»',
      reference: 'مزمور ٣٤: ١',
      encouragement: 'الشكر في وسط اليوم بيحوّل التعب لفرح وسلام داخلي.',
    ),
    DailyBibleVerse(
      text: '«لأَنَّ عِنْدَكَ يَنْبُوعَ الْحَيَاةِ. بِنُورِكَ نَرَى نُوراً»',
      reference: 'مزمور ٣٦: ٩',
      encouragement: 'لو الطريق مش واضح قدامك، اطلب نور ربنا وهتشوف الخطوة الجاية بوضوح.',
    ),
    DailyBibleVerse(
      text: '«يَعْطِي الْمُعْيِيَ قُدْرَةً، وَلِعَدِيمِ الْقُوَّةِ يُكَثِّرُ شِدَّةً»',
      reference: 'إشعياء ٤٠: ٢٩',
      encouragement: 'لو حاسس إنك تعبان ومش قادر تكمل، ربنا بيديك قوة جديدة مخصوص النهاردة.',
    ),
    DailyBibleVerse(
      text: '«يَسُوعُ الْمَسِيحُ هُوَ هُوَ أَمْساً وَالْيَوْمَ وَإِلَى الأَبَدِ»',
      reference: 'عبرانيين ١٣: ٨',
      encouragement: 'المسيح اللي عمل معجزات زمان هو نفسه اللي واقف معاك النهاردة.',
    ),
    DailyBibleVerse(
      text: '«أَشْكُرُكَ مِنْ أَجْلِ أَنِّي قَدِ امْتَزْتُ عَجَباً. عَجِيبَةٌ هِيَ أَعْمَالُكَ»',
      reference: 'مزمور ١٣٩: ١٤',
      encouragement: 'ربنا خلقك بحب وهدف جميل.. اشكره على نعمته في حياتك.',
    ),
    DailyBibleVerse(
      text: '«أَنْقِذْنِي يَا رَبُّ... فَإِنَّ رَحْمَتَكَ قَدْ عَظُمَتْ إِلَى السَّمَاوَاتِ»',
      reference: 'مزمور ٥٧: ١٠',
      encouragement: 'رحمة ربنا أوسع من أي غلطة وأكبر من أي أزمة.',
    ),
    DailyBibleVerse(
      text: '«مَا أَحْلَى مَسَاكِنَكَ يَا رَبَّ الْجُنُودِ»',
      reference: 'مزمور ٨٤: ١',
      encouragement: 'زيارة صغيرة للكنيسة أو وقفة صلاة هادية بتغسل تعب الأسبوع كله.',
    ),
    DailyBibleVerse(
      text: '«اِفْرَحْ بِالرَّبِّ فَيُعْطِيَكَ سُؤْلَ قَلْبِكَ»',
      reference: 'مزمور ٣٧: ٤',
      encouragement: 'ربنا سامع أمنيات قلبك الحلوة وبيدبّرلك الخير في وقته.',
    ),
    DailyBibleVerse(
      text: '«فَرَحُ الرَّبِّ هُوَ قُوَّتُكُمْ»',
      reference: 'نحميا ٨: ١٠',
      encouragement: 'ما تسيبش الكآبة تسرق يومك.. افرح إنك ابن للملك.',
    ),
    DailyBibleVerse(
      text: '«اَلرَّبُّ حَافِظُكَ. الرَّبُّ ظِلٌّ لَكَ عَنْ يَدِكَ الْيُمْنَى»',
      reference: 'مزمور ١٢١: ٥',
      encouragement: 'حفظ ربنا محاوطك في شغلك ومواصلاتك وبيتك النهاردة.',
    ),
    DailyBibleVerse(
      text: '«اُثْبُتُوا فِيَّ وَأَنَا فِيكُمْ... لأَنَّكُمْ بِدُونِي لاَ تَقْدِرُونَ أَنْ تَفْعَلُوا شَيْئاً»',
      reference: 'يوحنا ١٥: ٤-٥',
      encouragement: 'اتكل على المسيح في بداية كل عمل تعمله النهاردة وقول: «معاك يا رب».',
    ),
    DailyBibleVerse(
      text: '«قُومِي اسْتَنِيرِي لأَنَّهُ قَدْ جَاءَ نُورُكِ، وَمَجْدُ الرَّبِّ أَشْرَقَ عَلَيْكِ»',
      reference: 'إشعياء ٦٠: ١',
      encouragement: 'ابدأ يومك بطاقة حلوة ورجاء؛ نور ربنا مشرق عليك.',
    ),
    DailyBibleVerse(
      text: '«فَإِنَّ لِكُلِّ شَيْءٍ زَمَاناً، وَلِكُلِّ أَمْرٍ تَحْتَ السَّمَاوَاتِ وَقْتاً»',
      reference: 'جامعة ٣: ١',
      encouragement: 'ما تستعجلش على حاجة.. توقيت ربنا دايماً مظبوط بالثانية.',
    ),
    DailyBibleVerse(
      text: '«طُوبَى لِلرُّحَمَاءِ، لأَنَّهُمْ يُرْحَمُونَ»',
      reference: 'متى ٥: ٧',
      encouragement: 'خليك رحيم ولطيف في كلامك النهاردة، وهتشوف رحمة ربنا بترجعلك أضعاف.',
    ),
    DailyBibleVerse(
      text: '«لأَنَّهُ يَقُولُ: لاَ أُهْمِلُكَ وَلاَ أَتْرُكُكَ»',
      reference: 'عبرانيين ١٣: ٥',
      encouragement: 'ده عهد من الله شخصياً — مش هيسيبك لوحدك في أي موقف.',
    ),
    DailyBibleVerse(
      text: '«عَلِّمْنِي يَا رَبُّ طَرِيقَكَ. أَسْلُكْ فِي حَقِّكَ»',
      reference: 'مزمور ٨٦: ١١',
      encouragement: 'صلاة قصيرة في بداية اليوم: «عرّفني يا رب الطريق اللي يرضيك».',
    ),
    DailyBibleVerse(
      text: '«اِنْتَظِرِ الرَّبَّ. لِيَتَشَدَّدْ وَلْيَتَشَجَّعْ قَلْبُكَ، وَانْتَظِرِ الرَّبَّ»',
      reference: 'مزمور ٢٧: ١٤',
      encouragement: 'ربنا شغّال في الخفاء لحل الموضوع اللي شاغل بالك — اصبر بثقة.',
    ),
    DailyBibleVerse(
      text: '«تَعَظَّمَ الرَّبُّ بِالْعَمَلِ مَعَنَا، وَصِرْنَا فَرِحِينَ»',
      reference: 'مزمور ١٢٦: ٣',
      encouragement: 'افتكر كام مرة ربنا أنقذك قبل كده، وهتطمّن على بكرة فوراً.',
    ),
    DailyBibleVerse(
      text: '«خَيْرٌ لِلإِنْسَانِ أَنْ يَنْتَظِرَ وَيَتَوَقَّعَ بِسُكُوتٍ خَلاَصَ الرَّبِّ»',
      reference: 'مراثي إرميا ٣: ٢٦',
      encouragement: 'الهدوء الداخلي هو أعلى درجات الإيمان والثقة في الله.',
    ),
    DailyBibleVerse(
      text: '«كَلِمَةٌ مَقُولَةٌ فِي مَحَلِّهَا هِيَ كَتُفَّاحٍ مِنْ ذَهَبٍ فِي مَصُوغٍ مِنْ فِضَّةٍ»',
      reference: 'أمثال ٢٥: ١١',
      encouragement: 'اختار كلمة حلوة تشجّع بيها حد النهاردة وتفرّح قلبه.',
    ),
    DailyBibleVerse(
      text: '«اَلرَّبُّ رَحِيمٌ وَرَؤُوفٌ، طَوِيلُ الرُّوحِ وَكَثِيرُ الرَّحْمَةِ»',
      reference: 'مزمور ١٠٣: ٨',
      encouragement: 'تعامل مع ربنا كأب حنين بيحبك وبيستناك دايماً.',
    ),
    DailyBibleVerse(
      text: '«اِحْفَظْنِي يَا اللهُ لأَنِّي عَلَيْكَ تَوَكَّلْتُ»',
      reference: 'مزمور ١٦: ١',
      encouragement: 'خليها صلاتك وأنت خارج من البيت النهاردة.',
    ),
    DailyBibleVerse(
      text: '«هُوَذَا عَلَى كَفَّيَّ نَقَشْتُكِ»',
      reference: 'إشعياء ٤٩: ١٦',
      encouragement: 'اسمك منقوش على إيدين المسيح — مستحيل ينساك لحظة.',
    ),
    DailyBibleVerse(
      text: '«فَإِنَّ عَيْنَيِ الرَّبِّ تَجُولاَنِ فِي كُلِّ الأَرْضِ لِيَتَشَدَّدَ مَعَ الَّذِينَ قُلُوبُهُمْ كَامِلَةٌ نَحْوَهُ»',
      reference: '٢ أخبار ١٦: ٩',
      encouragement: 'ربنا بيدوّر على القلب الصادق عشان يسنده ويباركه.',
    ),
    DailyBibleVerse(
      text: '«وَتَعْرِفُونَ الْحَقَّ، وَالْحَقُّ يُحَرِّرُكُمْ»',
      reference: 'يوحنا ٨: ٣٢',
      encouragement: 'الحرية الحقيقية في القرب من المسيح وصدق القلب.',
    ),
    DailyBibleVerse(
      text: '«طُوبَى لِلأَنْقِيَاءِ الْقَلْبِ، لأَنَّهُمْ يُعَايِنُونَ اللهَ»',
      reference: 'متى ٥: ٨',
      encouragement: 'صفّي قلبك من أي زعل أو خصام النهاردة وهتحس بحضور ربنا قريب جداً.',
    ),
    DailyBibleVerse(
      text: '«كُونُوا لُطَفَاءَ بَعْضُكُمْ نَحْوَ بَعْضٍ، شَفُوقِينَ مُتَسَامِحِينَ كَمَا سَامَحَكُمُ اللهُ أَيْضاً فِي الْمَسِيحِ»',
      reference: 'أفسس ٤: ٣٢',
      encouragement: 'المسامحة بتريّح قلبك أنت قبل أي حد تاني.',
    ),
    DailyBibleVerse(
      text: '«أَمَّا ثَمَرُ الرُّوحِ فَهُوَ: مَحَبَّةٌ فَرَحٌ سَلاَمٌ، طُولُ أَنَاةٍ لُطْفٌ صَلاَحٌ، إِيمَانٌ وَدَاعَةٌ تَعَفُّفٌ»',
      reference: 'غلاطية ٥: ٢٢-٢٣',
      encouragement: 'اختار ثمرة واحدة منهم تعيش بيها النهاردة في بيتك وشغلك.',
    ),
    DailyBibleVerse(
      text: '«اَلرَّبُّ يُعْطِي عِزّاً لِشَعْبِهِ. الرَّبُّ يُبَارِكُ شَعْبَهُ بِالسَّلاَمِ»',
      reference: 'مزمور ٢٩: ١١',
      encouragement: 'بركة السلام تملأ يومك وبيتك وكل اللي بتحبهم النهاردة ✝️.',
    ),
  ];

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// Returns a varied, non-repeating daily verse using a per-user salt so
  /// different users receive distinct daily verses rather than one static verse for everyone.
  static DailyBibleVerse getTodayVerse([DateTime? date, int? userSaltOverride]) {
    final now = date ?? DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    final salt = userSaltOverride ?? StorageService().getUserVerseSalt();
    final idx = (dayOfYear + salt + (now.year * 13)) % dailyVerses.length;
    return dailyVerses[idx.abs() % dailyVerses.length];
  }

  /// Formats personalized prayer alarm copy:
  /// When opted in with name -> «يلا بينا نصلي يا [الاسم الأول] — صلاة [الساعة] ☦️»
  static ({String title, String body, String spokenText}) buildPersonalizedPrayerCopy({
    required String hourId,
    required String userName,
    required bool optInName,
    int dayOffset = 0,
  }) {
    final slot = agpeyaAlarmCatalog[hourId] ?? agpeyaAlarmCatalog['prime']!;
    final cleanName = userName.trim();
    final isGenericDefault = cleanName.isEmpty ||
        cleanName == 'ضيف أرثوذكسيا' ||
        cleanName == 'صديق أرثوذكسيا' ||
        cleanName == 'أبونا الحبيب';
    final firstName = isGenericDefault ? '' : cleanName.split(RegExp(r'\s+')).first;

    final title = (optInName && firstName.isNotEmpty)
        ? 'يلا بينا نصلي يا $firstName — صلاة ${slot.hourNameAr} ☦️'
        : 'يلا بينا نصلي — صلاة ${slot.hourNameAr} ☦️';

    final spokenText = (optInName && firstName.isNotEmpty)
        ? 'يلا بينا نصلي يا $firstName، وقت صلاة ${slot.hourNameAr}.'
        : 'يلا بينا نصلي، وقت صلاة ${slot.hourNameAr}.';

    final encourage =
        _rotatingPrayerEncouragements[(DateTime.now().day + dayOffset + slot.id) % _rotatingPrayerEncouragements.length];
    final body = '${slot.body}\n$encourage';
    return (title: title, body: body, spokenText: spokenText);
  }

  static String agpeyaVoiceChannelId(String hourId) {
    final safe = agpeyaAlarmCatalog.containsKey(hourId) ? hourId : 'prime';
    return 'orthodoxia_agpeya_v4_$safe';
  }

  static String agpeyaRawSoundName(String hourId) {
    final safe = agpeyaAlarmCatalog.containsKey(hourId) ? hourId : 'prime';
    return 'alarm_$safe';
  }

  AndroidNotificationDetails _buildAndroidDetails({
    required String channelId,
    required String channelName,
    required String channelDesc,
    required String body,
    String? title,
    String? rawSoundName,
    NotificationVisibility visibility = NotificationVisibility.public,
  }) {
    return AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDesc,
      icon: _kSmallIcon,
      largeIcon: _kLargeAppLogo,
      color: _kNotifGold,
      importance: Importance.high,
      priority: Priority.high,
      visibility: visibility,
      playSound: true,
      sound: rawSoundName != null
          ? RawResourceAndroidNotificationSound(rawSoundName)
          : null,
      styleInformation: BigTextStyleInformation(
        body,
        contentTitle: title,
        summaryText: 'أرثوذكسيا',
      ),
    );
  }

  Future<void> init() async {
    if (_initialized) return;
    try {
      tz.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
      } catch (_) {}

      const androidInit = AndroidInitializationSettings(_kSmallIcon);
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const settings = InitializationSettings(android: androidInit, iOS: iosInit);
      await _plugin.initialize(
        settings,
        onDidReceiveNotificationResponse: _handleNotificationResponse,
      );

      // Handle cold-launch from a prayer notification tap
      try {
        final launchDetails = await _plugin.getNotificationAppLaunchDetails();
        if (launchDetails?.didNotificationLaunchApp == true &&
            launchDetails?.notificationResponse != null) {
          _handleNotificationResponse(launchDetails!.notificationResponse!);
        }
      } catch (_) {}

      // Pre-create high-priority Android notification channels so alerts wake locked screens cleanly
      try {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        if (androidImpl != null) {
          await androidImpl.createNotificationChannel(
            const AndroidNotificationChannel(
              'orthodoxia_queue_updates',
              'تحديثات دور الموعد',
              description: 'تنبيه عام يحفظ الخصوصية على شاشة القفل للشعب',
              importance: Importance.high,
              enableVibration: true,
              playSound: true,
            ),
          );
          await androidImpl.createNotificationChannel(
            const AndroidNotificationChannel(
              'orthodoxia_priest_service',
              'إشعارات خدمة قدس أبونا',
              description: 'إشعار عام يحفظ خصوصية الأسماء على شاشة قفل أبونا',
              importance: Importance.high,
              enableVibration: true,
              playSound: true,
            ),
          );
          await androidImpl.createNotificationChannel(
            const AndroidNotificationChannel(
              'orthodoxia_agpeya_alarms',
              'منبّه مواعيد الصلاة (الأجبية)',
              description: 'تنبيه شخصي بمواعيد صلوات الأجبية اللي اخترتها',
              importance: Importance.high,
              enableVibration: true,
              playSound: true,
            ),
          );
          for (final entry in agpeyaAlarmCatalog.entries) {
            final hourKey = entry.key;
            final slot = entry.value;
            await androidImpl.createNotificationChannel(
              AndroidNotificationChannel(
                agpeyaVoiceChannelId(hourKey),
                'منبّه صلاة ${slot.hourNameAr} (صوت مصري)',
                description:
                    'تذكير صوتي دافئ بالعامية المصرية لموعد صلاة ${slot.hourNameAr} حتى والموبايل مقفول',
                importance: Importance.high,
                enableVibration: true,
                playSound: true,
                sound: RawResourceAndroidNotificationSound(
                  agpeyaRawSoundName(hourKey),
                ),
              ),
            );
          }
          await androidImpl.createNotificationChannel(
            const AndroidNotificationChannel(
              'orthodoxia_daily_verse',
              'آية اليوم والتشجيع اليومي',
              description: 'آية يومية متجددة ورسالة تشجيع مختلفة كل يوم',
              importance: Importance.high,
              enableVibration: true,
              playSound: true,
            ),
          );
          await androidImpl.createNotificationChannel(
            const AndroidNotificationChannel(
              'orthodoxia_coptic_morning',
              'صباحك القبطي (السنكسار والصوم)',
              description: 'التاريخ القبطي وتذكار السنكسار وحالة الصوم كل صباح',
              importance: Importance.high,
              enableVibration: true,
              playSound: true,
            ),
          );
          await androidImpl.createNotificationChannel(
            const AndroidNotificationChannel(
              'orthodoxia_patron_saint',
              'رسالة شفيعك اليومي',
              description: 'أقوال وتعاليم شفيعك المختار يومياً',
              importance: Importance.defaultImportance,
              enableVibration: false,
              playSound: true,
            ),
          );
        }
      } catch (_) {}

      _initialized = true;
    } catch (e) {
      if (kDebugMode) debugPrint('NotificationService init skipped: $e');
    }
  }

  void _handleNotificationResponse(NotificationResponse response) {
    final payload = response.payload ?? '';
    if (payload.isNotEmpty) {
      dispatchPayload(payload);
    }
  }

  Future<bool> requestPermission() async {
    await init();
    try {
      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (androidImpl != null) {
        final granted = await androidImpl.requestNotificationsPermission();
        return granted ?? true;
      }
      final iosImpl = _plugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      if (iosImpl != null) {
        final granted = await iosImpl.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? true;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Schedules 30 distinct rolling days of Daily Verse + 14 days of Patron Saint quotes
  /// PLUS Family Prayer Reminder & all enabled customized Agpeya Hour alarms.
  Future<void> syncScheduledNotifications() async {
    await init();
    if (!_initialized) return;

    final storage = StorageService();
    final now = tz.TZDateTime.now(tz.local);
    final salt = storage.getUserVerseSalt();

    // 1. Daily Verse (30 distinct rolling days) + Patron Saint (14 days)
    for (int d = 0; d < 30; d++) {
      await _plugin.cancel(_dailyVerseBaseId + d);
      if (d < 14) {
        await _plugin.cancel(_patronSaintBaseId + d);
      }
    }

    if (storage.isDailyVerseNotificationEnabled()) {
      final saint = PatronSaintService.getSaintById(storage.getPatronSaintId());
      final vHour = storage.getDailyVerseHour();
      final vMin = storage.getDailyVerseMinute();

      for (int d = 0; d < 30; d++) {
        final targetDate = now.add(Duration(days: d));
        final verseAt = tz.TZDateTime(
          tz.local,
          targetDate.year,
          targetDate.month,
          targetDate.day,
          vHour,
          vMin,
        );
        if (verseAt.isAfter(now)) {
          final verse = getTodayVerse(targetDate, salt);
          final bodyText = verse.encouragement.isNotEmpty
              ? '${verse.text}\n✨ ${verse.encouragement}'
              : verse.text;
          await _scheduleOneShot(
            id: _dailyVerseBaseId + d,
            scheduled: verseAt,
            channelId: 'orthodoxia_daily_verse',
            channelName: 'آية اليوم والتشجيع اليومي',
            channelDesc: 'إشعار يومي بآية متجددة ورسالة تشجيع مختلفة كل يوم',
            title: 'آية يومك (${verse.reference}) ☦️',
            body: bodyText,
            payload: 'daily_verse',
          );
        }

        if (d < 14) {
          final saintAt = tz.TZDateTime(
            tz.local,
            targetDate.year,
            targetDate.month,
            targetDate.day,
            14,
            0,
          );
          if (saintAt.isAfter(now)) {
            final saintQuote = PatronSaintService.getDailyQuote(saint.id, targetDate);
            await _scheduleOneShot(
              id: _patronSaintBaseId + d,
              scheduled: saintAt,
              channelId: 'orthodoxia_patron_saint',
              channelName: 'رسالة شفيعك اليومي',
              channelDesc: 'أقوال وتعاليم شفيعك المختار يومياً',
              title: 'رسالة شفيعك: ${saint.shortName}',
              body: '«${saintQuote.quote}»',
              payload: 'patron_saint',
            );
          }
        }
      }
    }

    // 2. Optional Family Prayer Reminder
    if (storage.isFamilyPrayerReminderEnabled()) {
      await _scheduleDailyAt(
        id: _familyPrayerNotificationId,
        hour: storage.getFamilyPrayerHour(),
        minute: storage.getFamilyPrayerMinute(),
        channelId: 'orthodoxia_family_prayer',
        channelName: 'تذكير صلاة العائلة',
        channelDesc: 'تذكير لطيف واختياري لموعد صلاة العائلة',
        title: 'وقت صلاة العائلة ☦️',
        body: '«حيثما اجتمع اثنان أو ثلاثة باسمي فهناك أكون في وسطهم» — دقائق صلاة تملأ البيت سلاماً.',
        payload: 'family_prayer',
      );
    } else {
      await _plugin.cancel(_familyPrayerNotificationId);
    }

    // 3. Real Customized & Personalized Agpeya Hour Alarms
    final prefs = await SharedPreferences.getInstance();
    final enabledHours = (prefs.getStringList(agpeyaAlarmsPrefsKey) ?? []).toSet();
    await syncAgpeyaAlarms(enabledHours);

    // 4. Optional Morning Coptic Day Briefing (Synaxarium + Fasting status — 14 rolling days!)
    for (int d = 0; d < 14; d++) {
      await _plugin.cancel(_copticBriefingBaseId + d);
    }
    if (storage.isCopticMorningBriefingEnabled()) {
      await CopticCalendarService.ensureLectionaryLoaded();
      final mHour = storage.getCopticMorningHour();
      final mMin = storage.getCopticMorningMinute();
      for (int d = 0; d < 14; d++) {
        final targetDate = now.add(Duration(days: d));
        final at = tz.TZDateTime(
          tz.local,
          targetDate.year,
          targetDate.month,
          targetDate.day,
          mHour,
          mMin,
        );
        if (at.isAfter(now)) {
          final brief = buildCopticMorningBriefing(targetDate);
          await _scheduleOneShot(
            id: _copticBriefingBaseId + d,
            scheduled: at,
            channelId: 'orthodoxia_coptic_morning',
            channelName: 'صباحك القبطي (السنكسار والصوم)',
            channelDesc: 'التاريخ القبطي وتذكار السنكسار وحالة الصوم كل صباح',
            title: brief.title,
            body: brief.body,
            payload: 'synaxarium',
          );
        }
      }
    }

    // 5. Smart Evening Fasting Reminders (8:00 PM the night before Wed/Fri or any Canonical Fast!)
    // Automatically skips Holy 50 Days, Nativity & Epiphany using exact Alexandrian Computus.
    for (int d = 0; d < 14; d++) {
      await _plugin.cancel(_fastingEveBaseId + d);
    }
    if (storage.isCopticMorningBriefingEnabled()) {
      for (int d = 0; d < 14; d++) {
        final eveDate = now.add(Duration(days: d));
        final tomorrow = eveDate.add(const Duration(days: 1));
        final tomorrowFast = CopticFastService.getTodayFastStatus(tomorrow);
        if (!tomorrowFast.isFastingToday) continue;

        final todayFast = CopticFastService.getTodayFastStatus(eveDate);
        final isNewFastStart = !todayFast.isFastingToday || todayFast.title != tomorrowFast.title;
        final isWedOrFri = tomorrow.weekday == DateTime.wednesday || tomorrow.weekday == DateTime.friday;
        if (!isNewFastStart && !isWedOrFri) continue;

        final at = tz.TZDateTime(tz.local, eveDate.year, eveDate.month, eveDate.day, 20, 0);
        if (!at.isAfter(now)) continue;

        final fishNote = tomorrowFast.fishAllowed ? 'مسموح بالسمك' : 'صوم نباتي بدون سمك';
        final title = isNewFastStart
            ? 'بكرة بداية ${tomorrowFast.title} ☦️'
            : 'تذكير صوم بكرة (${tomorrow.weekday == DateTime.wednesday ? "الأربعاء" : "الجمعة"}) ☦️';
        final body = '$fishNote — ${tomorrowFast.spiritualMessage}';

        await _scheduleOneShot(
          id: _fastingEveBaseId + d,
          scheduled: at,
          channelId: 'orthodoxia_coptic_fasting',
          channelName: 'تنبيهات الأصوام القبطية',
          channelDesc: 'تذكير مساء الثلاثاء والخميس وعشية بداية كل صوم كنسي',
          title: title,
          body: body,
          payload: 'tasbeha_feasts',
        );
      }
    }

    // 6. User's Next Coptic Birthday & Patron Saint's Next Coptic Feast Day!
    await _syncCopticBirthdayAndPatronFeast(storage, now);
  }

  /// Builds today's authentic Coptic Morning Briefing (Date + Fasting + Primary Synaxarium Saint).
  static ({String title, String body}) buildCopticMorningBriefing([DateTime? date]) {
    final target = date ?? DateTime.now();
    final c = CopticCalendarService.fromGregorian(target);
    final events = CopticCalendarService.getSynaxariumEventsForDate(c.month, c.day);
    final firstTitle = events.isNotEmpty
        ? '${events.first['title'] ?? ''}'.trim()
        : 'تذكار قديسي اليوم المبارك';
    final fastNote = CopticCalendarService.formatSeasonSubtitle(c);
    final title = 'صباح الخير ☦️ ${c.day} ${c.monthName}';
    final body = '$fastNote\nتذكار اليوم: $firstTitle';
    return (title: title, body: body);
  }

  /// Parses an Arabic Coptic date like «١٥ هاتور» or «29 برمهات» into `(month, day)`.
  static ({int month, int day})? parseCopticFeastDayMonth(String raw) {
    if (raw.trim().isEmpty) return null;
    const arDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    var norm = raw.trim();
    for (int i = 0; i < arDigits.length; i++) {
      norm = norm.replaceAll(arDigits[i], '$i');
    }
    int? monthIdx;
    for (int m = 0; m < CopticCalendarService.copticMonths.length; m++) {
      final mName = CopticCalendarService.copticMonths[m];
      if (norm.contains(mName)) {
        monthIdx = m + 1;
        break;
      }
    }
    if (monthIdx == null) return null;
    final match = RegExp(r'(\d{1,2})').firstMatch(norm);
    if (match == null) return null;
    final day = int.tryParse(match.group(1) ?? '');
    if (day == null || day < 1 || day > 30) return null;
    return (month: monthIdx, day: day);
  }

  Future<void> _syncCopticBirthdayAndPatronFeast(
    StorageService storage,
    tz.TZDateTime now,
  ) async {
    await _plugin.cancel(_copticBirthdayNotificationId);
    await _plugin.cancel(_patronFeastNotificationId);

    // A) User's next Coptic Birthday
    final birthIso = storage.getUserBirthDateIso();
    final birthDt = birthIso.isNotEmpty ? DateTime.tryParse(birthIso) : null;
    if (birthDt != null) {
      final copticBirth = CopticCalendarService.fromGregorian(birthDt);
      final nextGreg = CopticCalendarService.nextGregorianOccurrence(
        copticBirth.month,
        copticBirth.day,
      );
      var scheduled = tz.TZDateTime(
        tz.local,
        nextGreg.year,
        nextGreg.month,
        nextGreg.day,
        9,
        0,
      );
      if (!scheduled.isAfter(now)) {
        final nextYear = CopticCalendarService.nextGregorianOccurrence(
          copticBirth.month,
          copticBirth.day,
          nextGreg.add(const Duration(days: 2)),
        );
        scheduled = tz.TZDateTime(
          tz.local,
          nextYear.year,
          nextYear.month,
          nextYear.day,
          9,
          0,
        );
      }
      if (scheduled.isAfter(now)) {
        await _scheduleOneShot(
          id: _copticBirthdayNotificationId,
          scheduled: scheduled,
          channelId: 'orthodoxia_feasts_birthdays',
          channelName: 'أعياد الميلاد وشفيعك القبطي',
          channelDesc: 'تهنئة بعيد ميلادك القبطي وعيد شفيعك المختار',
          title: 'كل سنة وأنت طيب — عيد ميلادك القبطي النهاردة ☦✨',
          body:
              'النهاردة ${copticBirth.day} ${copticBirth.monthName} — نفس اليوم القبطي اللي اتولدت فيه! افتح «اتولدت إمتى؟» وتأمل في قديسين يوم ميلادك.',
          payload: 'coptic_birthday',
        );
      }
    }

    // B) User's Patron Saint next Coptic Feast Day
    final saint = PatronSaintService.getSaintById(storage.getPatronSaintId());
    final parsed = parseCopticFeastDayMonth(saint.feastDate);
    if (parsed != null) {
      final nextFeast = CopticCalendarService.nextGregorianOccurrence(
        parsed.month,
        parsed.day,
      );
      var scheduled = tz.TZDateTime(
        tz.local,
        nextFeast.year,
        nextFeast.month,
        nextFeast.day,
        9,
        30,
      );
      if (!scheduled.isAfter(now)) {
        final nextYearFeast = CopticCalendarService.nextGregorianOccurrence(
          parsed.month,
          parsed.day,
          nextFeast.add(const Duration(days: 2)),
        );
        scheduled = tz.TZDateTime(
          tz.local,
          nextYearFeast.year,
          nextYearFeast.month,
          nextYearFeast.day,
          9,
          30,
        );
      }
      if (scheduled.isAfter(now)) {
        await _scheduleOneShot(
          id: _patronFeastNotificationId,
          scheduled: scheduled,
          channelId: 'orthodoxia_feasts_birthdays',
          channelName: 'أعياد الميلاد وشفيعك القبطي',
          channelDesc: 'تهنئة بعيد ميلادك القبطي وعيد شفيعك المختار',
          title: 'النهاردة عيد شفيعك: ${saint.shortName} ☦',
          body:
              'كل سنة وأنت بخير في تذكار ${saint.name} (${saint.feastDate}) — اطلب شفاعته اليوم وتأمل في سيرته.',
          payload: 'patron_saint',
        );
      }
    }
  }

  /// Schedules or cancels real daily OS notifications for each enabled Agpeya hour
  /// using the user's custom chosen times and personalized opt-in name greeting!
  Future<void> syncAgpeyaAlarms(Set<String> enabledHourIds) async {
    await init();
    if (!_initialized) return;

    final storage = StorageService();
    final customTimes = storage.getCustomAgpeyaTimes();
    final userName = storage.getUserName();
    final optInName = storage.isPersonalizedPrayerAlarmOptIn();
    final useVoiceAlarm = storage.isPrayerVoiceGreetingEnabled();

    for (final entry in agpeyaAlarmCatalog.entries) {
      final hourKey = entry.key;
      final slot = entry.value;
      if (enabledHourIds.contains(hourKey)) {
        final chosenTime = customTimes[hourKey];
        final hour = chosenTime?.hour ?? slot.hour;
        final minute = chosenTime?.minute ?? slot.minute;
        final copy = buildPersonalizedPrayerCopy(
          hourId: hourKey,
          userName: userName,
          optInName: optInName,
        );
        await _scheduleDailyAt(
          id: slot.id,
          hour: hour,
          minute: minute,
          channelId: useVoiceAlarm
              ? agpeyaVoiceChannelId(hourKey)
              : 'orthodoxia_agpeya_alarms',
          channelName: useVoiceAlarm
              ? 'منبّه صلاة ${slot.hourNameAr} (بصوت مصري)'
              : 'منبّه مواعيد الصلاة (الأجبية)',
          channelDesc: 'تذكير يومي شخصي بمواعيد صلوات السواعي المختارة',
          title: copy.title,
          body: copy.body,
          payload: 'agpeya:$hourKey',
          rawSoundName: useVoiceAlarm ? agpeyaRawSoundName(hourKey) : null,
        );
      } else {
        await _plugin.cancel(slot.id);
      }
    }
  }

  Future<void> _scheduleOneShot({
    required int id,
    required tz.TZDateTime scheduled,
    required String channelId,
    required String channelName,
    required String channelDesc,
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      final details = NotificationDetails(
        android: _buildAndroidDetails(
          channelId: channelId,
          channelName: channelName,
          channelDesc: channelDesc,
          title: title,
          body: body,
        ),
        iOS: const DarwinNotificationDetails(),
      );
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        details,
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Schedule one-shot error: $e');
    }
  }

  Future<void> _scheduleDailyAt({
    required int id,
    required int hour,
    required int minute,
    required String channelId,
    required String channelName,
    required String channelDesc,
    required String title,
    required String body,
    String? payload,
    String? rawSoundName,
  }) async {
    try {
      final now = tz.TZDateTime.now(tz.local);
      var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
      if (scheduled.isBefore(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }

      final details = NotificationDetails(
        android: _buildAndroidDetails(
          channelId: channelId,
          channelName: channelName,
          channelDesc: channelDesc,
          title: title,
          body: body,
          rawSoundName: rawSoundName,
        ),
        iOS: const DarwinNotificationDetails(),
      );

      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        details,
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Schedule notification error: $e');
    }
  }

  /// Smart Confession Reminder: schedules a warm local reminder 1 hour before
  /// the booked confession session (and reminds the user to review Conscience Exam!).
  Future<bool> scheduleConfessionReminder({
    required String sessionId,
    required String fatherName,
    required String dateIso,
    required String startTimeAr,
    required String dayLabelAr,
  }) async {
    await init();
    if (!_initialized) return false;
    final target = _parseConfessionDateTime(dateIso, startTimeAr);
    if (target == null) return false;

    final now = tz.TZDateTime.now(tz.local);
    var remindAt = target.subtract(const Duration(hours: 1));
    if (remindAt.isBefore(now)) {
      remindAt = target.subtract(const Duration(minutes: 15));
      if (remindAt.isBefore(now)) return false;
    }

    final notifId = 8000 + (sessionId.hashCode.abs() % 900);
    await _scheduleOneShot(
      id: notifId,
      scheduled: remindAt,
      channelId: 'orthodoxia_confession_reminder',
      channelName: 'منبّه ميعاد الاعتراف',
      channelDesc: 'تذكير لطيف قبل ميعاد اعترافك بساعة لمراجعة فحص الضمير',
      title: 'ميعاد اعترافك قرب مع $fatherName 🙏',
      body: 'النهاردة ($dayLabelAr - $startTimeAr). فكّرنا نذكّرك تفتح «فحص الضمير» المشفّر تراجع نفسك بهدوء قبل ما تروح الكنيسة.',
    );
    return true;
  }

  /// Schedules a gentle return-to-confession reminder on the exact follow-up date
  /// chosen by Abouna after the member confessed!
  Future<bool> scheduleNextConfessionFollowUp({
    required String fatherName,
    required String nextDateIso,
    required int intervalDays,
    String followUpNote = '',
  }) async {
    await init();
    if (!_initialized || nextDateIso.isEmpty) return false;
    final dt = DateTime.tryParse(nextDateIso);
    if (dt == null) return false;
    final now = tz.TZDateTime.now(tz.local);
    final remindAt = tz.TZDateTime(tz.local, dt.year, dt.month, dt.day, 10, 0);
    if (!remindAt.isAfter(now)) return false;

    final noteLine = followUpNote.trim().isNotEmpty ? '\nرسالة قدس أبونا: «$followUpNote»' : '';
    await _scheduleOneShot(
      id: 8950,
      scheduled: remindAt,
      channelId: 'orthodoxia_confession_followup',
      channelName: 'ميعاد الرجوع للاعتراف',
      channelDesc: 'تذكير بالميعاد الجاي للاعتراف اللي حدده قدس أبونا',
      title: 'حان ميعاد اعترافك مع $fatherName 🙏',
      body: 'عدّت المدة اللي قدس أبونا حددها ($intervalDays يوم) — افتح «مواعيد أبونا» واحجز ميعادك الجديد.$noteLine',
    );
    return true;
  }

  Future<void> cancelConfessionReminder(String sessionId) async {
    await init();
    if (!_initialized) return;
    final notifId = 8000 + (sessionId.hashCode.abs() % 900);
    try {
      await _plugin.cancel(notifId);
    } catch (_) {}
  }

  static tz.TZDateTime? _parseConfessionDateTime(String dateIso, String startTimeAr) {
    try {
      final parts = dateIso.split('-');
      if (parts.length != 3) return null;
      final year = int.parse(parts[0]);
      final month = int.parse(parts[1]);
      final day = int.parse(parts[2]);

      var norm = startTimeAr;
      const ar = '٠١٢٣٤٥٦٧٨٩';
      for (int i = 0; i < ar.length; i++) {
        norm = norm.replaceAll(ar[i], '$i');
      }
      final match = RegExp(r'(\d{1,2})\s*:\s*(\d{2})').firstMatch(norm);
      int hour = 17;
      int minute = 0;
      if (match != null) {
        hour = int.parse(match.group(1)!);
        minute = int.parse(match.group(2)!);
        final isPm = norm.contains('مساء') || norm.contains('م') || norm.toLowerCase().contains('pm');
        final isAm = norm.contains('صباح') || norm.contains('ص') || norm.toLowerCase().contains('am');
        if (isPm && hour < 12) hour += 12;
        if (isAm && hour == 12) hour = 0;
      }
      return tz.TZDateTime(tz.local, year, month, day, hour, minute);
    } catch (_) {
      return null;
    }
  }

  /// Privacy-First Lock-Screen Queue Update for Congregation Members («نبّهني لما يقرب دوري»):
  /// Lock screen ALWAYS displays strictly generic text: «عندك تحديث بخصوص موعدك».
  Future<void> showPrivacySafeQueueAlert({
    required String sessionId,
  }) async {
    await init();
    if (!_initialized) return;
    final notifId = 7800 + (sessionId.hashCode.abs() % 150);
    const lockBody = 'عندك تحديث بخصوص موعدك';
    try {
      await _plugin.show(
        notifId,
        'أرثوذكسيا',
        lockBody,
        NotificationDetails(
          android: _buildAndroidDetails(
            channelId: 'orthodoxia_queue_updates',
            channelName: 'تحديثات دور الموعد',
            channelDesc: 'تنبيه عام يحفظ الخصوصية على شاشة القفل',
            body: lockBody,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: 'confession_queue',
      );
    } catch (_) {}
  }

  /// Privacy-First Lock-Screen Notification for Priests:
  /// ALWAYS displays generic text on the lock screen (ZERO personal name leaked!)
  Future<void> showPrivacySafePriestAlert({
    bool isCancellation = false,
  }) async {
    await init();
    if (!_initialized) return;
    final body = isCancellation
        ? 'يا أبونا، تم تحديث قائمة الحضور في مواعيد قدسك.'
        : 'يا أبونا، فيه تسجيل حضور جديد.';
    try {
      await _plugin.show(
        7701,
        'خدمتي النهارده • أرثوذكسيا',
        body,
        NotificationDetails(
          android: _buildAndroidDetails(
            channelId: 'orthodoxia_priest_service',
            channelName: 'إشعارات خدمة الاعترافات',
            channelDesc: 'إشعار عام يحفظ خصوصية الأسماء على شاشة القفل',
            body: body,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: 'priest_service',
      );
    } catch (_) {}
  }

  /// Sends an immediate preview of the user's personalized prayer reminder with the app logo
  /// and plays the warm Egyptian male voice notification sound directly from Android!
  Future<void> sendTestPrayerReminderNow({
    String hourId = 'prime',
    String? overrideName,
    bool? overrideOptInName,
    bool speakNow = false,
  }) async {
    await init();
    final storage = StorageService();
    final slot = agpeyaAlarmCatalog[hourId] ?? agpeyaAlarmCatalog['prime']!;
    final copy = buildPersonalizedPrayerCopy(
      hourId: hourId,
      userName: overrideName ?? storage.getUserName(),
      optInName: overrideOptInName ?? storage.isPersonalizedPrayerAlarmOptIn(),
    );
    if (!_initialized) return;
    try {
      await _plugin.show(
        9998,
        copy.title,
        copy.body,
        NotificationDetails(
          android: _buildAndroidDetails(
            channelId: speakNow
                ? agpeyaVoiceChannelId(hourId)
                : 'orthodoxia_agpeya_alarms',
            channelName: speakNow
                ? 'منبّه صلاة ${slot.hourNameAr} (بصوت مصري)'
                : 'منبّه مواعيد الصلاة (الأجبية)',
            channelDesc: 'تذكير يومي شخصي بمواعيد صلوات السواعي المختارة',
            title: copy.title,
            body: copy.body,
            rawSoundName: speakNow ? agpeyaRawSoundName(hourId) : null,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: 'agpeya:$hourId',
      );
    } catch (_) {}
  }

  Future<void> sendTestDailyVerseNow() async {
    await init();
    if (!_initialized) return;
    final verse = getTodayVerse();
    final body = verse.encouragement.isNotEmpty
        ? '${verse.text}\n✨ ${verse.encouragement}'
        : verse.text;
    try {
      final title = 'آية يومك (${verse.reference}) ☦️';
      await _plugin.show(
        9999,
        title,
        body,
        NotificationDetails(
          android: _buildAndroidDetails(
            channelId: 'orthodoxia_daily_verse',
            channelName: 'آية اليوم والتشجيع اليومي',
            channelDesc: 'آية يومية متجددة ورسالة تشجيع مختلفة كل يوم',
            title: title,
            body: body,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
      );
    } catch (_) {}
  }

  /// Sends an immediate preview of today's Coptic Morning Briefing with the full-color app logo.
  Future<void> sendTestCopticBriefingNow() async {
    await init();
    if (!_initialized) return;
    await CopticCalendarService.ensureLectionaryLoaded();
    final brief = buildCopticMorningBriefing();
    try {
      await _plugin.show(
        9997,
        brief.title,
        brief.body,
        NotificationDetails(
          android: _buildAndroidDetails(
            channelId: 'orthodoxia_coptic_morning',
            channelName: 'صباحك القبطي (السنكسار والصوم)',
            channelDesc: 'التاريخ القبطي وتذكار السنكسار وحالة الصوم كل صباح',
            title: brief.title,
            body: brief.body,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: 'synaxarium',
      );
    } catch (_) {}
  }
}
