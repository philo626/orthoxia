import 'package:flutter/services.dart';
import 'coptic_calendar_service.dart';
import 'coptic_fast_service.dart';

class DailyCompanionMoment {
  final String headline;
  final String arrowPrayer;
  final String verse;
  final String verseRef;

  const DailyCompanionMoment({
    required this.headline,
    required this.arrowPrayer,
    required this.verse,
    required this.verseRef,
  });
}

/// Syncs «نوتتي الروحية» daily streak, weekly progress, and comforting Egyptian Arabic
/// arrow-prayer directly to the native Android Home Screen Widget (`com.orthodox.app/home_widget`).
class HomeWidgetSyncService {
  static final HomeWidgetSyncService _instance = HomeWidgetSyncService._internal();
  factory HomeWidgetSyncService() => _instance;
  HomeWidgetSyncService._internal();

  static const MethodChannel _channel = MethodChannel('com.orthodox.app/home_widget');

  static const List<DailyCompanionMoment> moments = [
    DailyCompanionMoment(
      headline: 'وسط الدوشة... اطلب سلامه',
      arrowPrayer: 'قول في سرك: يا رب املأ قلبي سلام',
      verse: '«قريب هو الرب لكل الذين يدعونه بالحق» — صلاة سهمية في سرك توصله في ثانية',
      verseRef: 'مزمور ١٤٥ : ١٨',
    ),
    DailyCompanionMoment(
      headline: 'لو يومك تقيل... ارمي همك عليه',
      arrowPrayer: 'قول في سرك: يا رب يسوع المسيح أعنّي',
      verse: '«تَعَالَوْا إِلَيَّ يَا جَمِيعَ الْمُتْعَبِينَ وَالثَّقِيلِي الأَحْمَالِ، وَأَنَا أُرِيحُكُمْ»',
      verseRef: 'متى ١١ : ٢٨',
    ),
    DailyCompanionMoment(
      headline: 'دقيقة هدوء مع ربنا تفرق في يومك',
      arrowPrayer: 'قول في سرك: يا رب بارك يومي وخطواتي',
      verse: '«الرَّبُّ رَاعِيَّ فَلاَ يُعْوِزُنِي شَيْءٌ»',
      verseRef: 'مزمور ٢٣ : ١',
    ),
    DailyCompanionMoment(
      headline: 'حتى لو كسّلت إمبارح... ابدأ من دلوقتي',
      arrowPrayer: 'قول في سرك: ارحمني يا الله كعظيم رحمتك',
      verse: '«مَرَاحِمُ الرَّبِّ لَا تَزُولُ، هِيَ جَدِيدَةٌ فِي كُلِّ صَبَاحٍ»',
      verseRef: 'مراثي ٣ : ٢٢-٢٣',
    ),
    DailyCompanionMoment(
      headline: 'قلبك محتاج نفس هادي النهاردة',
      arrowPrayer: 'قول في سرك: سلامك يا رب يحرس قلبي وفكري',
      verse: '«سَلاَماً أَتْرُكُ لَكُمْ. سَلاَمِي أُعْطِيكُمْ. لاَ تَضْطَرِبْ قُلُوبُكُمْ»',
      verseRef: 'يوحنا ١٤ : ٢٧',
    ),
    DailyCompanionMoment(
      headline: 'خطوة صغيرة كل يوم أحسن من الكسل',
      arrowPrayer: 'قول في سرك: قوّيني يا رب أثبت فيك',
      verse: '«أَسْتَطِيعُ كُلَّ شَيْءٍ فِي الْمَسِيحِ الَّذِي يُقَوِّينِي»',
      verseRef: 'فيلبي ٤ : ١٣',
    ),
    DailyCompanionMoment(
      headline: 'ربنا سمعك حتى قبل ما تتكلم',
      arrowPrayer: 'قول في سرك: أشكرك يا رب على كل حال',
      verse: '«لاَ تَخَفْ لأَنِّي مَعَكَ. لاَ تَتَلَفَّتْ لأَنِّي إِلَهُكَ»',
      verseRef: 'إشعياء ٤١ : ١٠',
    ),
  ];

  static DailyCompanionMoment todayMoment([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final dayOfYear = dt.difference(DateTime(dt.year, 1, 1)).inDays;
    return moments[dayOfYear % moments.length];
  }

  static String milestoneLabelAr(int streakDays) {
    if (streakDays <= 0) {
      return 'ابدأ أول يوم في نوتتك الروحية النهاردة';
    }
    final rem = 7 - (streakDays % 7);
    if (streakDays < 7) {
      if (rem == 1) return 'باقي يوم واحد على أول أسبوع';
      if (rem == 2) return 'باقي يومين على أول أسبوع';
      return 'باقي $rem أيام على أول أسبوع';
    }
    final weeks = streakDays ~/ 7;
    if (streakDays % 7 == 0) {
      return weeks == 1
          ? 'أتممت أول أسبوع بنعمة ربنا! كمّل'
          : 'أتممت $weeks أسابيع بنعمة ربنا! كمّل';
    }
    return rem == 1
        ? 'باقي يوم واحد على الأسبوع ${weeks + 1}'
        : 'باقي $rem أيام على الأسبوع ${weeks + 1}';
  }

  static double weeklyProgressRatio(int streakDays) {
    if (streakDays <= 0) return 0.08;
    final mod = streakDays % 7;
    if (mod == 0) return 1.0;
    return (mod / 7.0).clamp(0.12, 1.0);
  }

  static String streakTitleAr(int streakDays) {
    if (streakDays <= 0) return 'ابدأ النهاردة';
    if (streakDays == 1) return 'يوم ١';
    if (streakDays == 2) return 'يومين';
    return '$streakDays أيام';
  }

  /// Pushes latest spiritual streak, Coptic date + fasting badge, and comforting daily text
  /// to the native Android Home Screen Widget.
  Future<void> syncToHomeWidget({
    required int streakDays,
    required bool prayedToday,
  }) async {
    final m = todayMoment();
    final progressPct = (weeklyProgressRatio(streakDays) * 100).round().clamp(0, 100);
    final coptic = CopticCalendarService.todayLiturgical();
    final fast = CopticFastService.getTodayFastStatus();
    final fastLabel = !fast.isFastingToday
        ? 'فطار'
        : (fast.fishAllowed ? 'صوم بسمك' : 'صوم نباتي');
    final copticBadge = '${coptic.formatted} • $fastLabel ☦';
    try {
      await _channel.invokeMethod('updateWidget', {
        'headline': m.headline,
        'arrowPrayer': m.arrowPrayer,
        'streakDays': streakDays,
        'streakLabel': streakTitleAr(streakDays),
        'verse': m.verse,
        'verseRef': m.verseRef,
        'milestone': milestoneLabelAr(streakDays),
        'progressPct': progressPct,
        'prayedToday': prayedToday,
        'copticBadge': copticBadge,
      });
    } catch (_) {
      // Safe no-op on non-Android platforms or headless tests
    }
  }
}
