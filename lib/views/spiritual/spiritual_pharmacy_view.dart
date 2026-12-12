import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sacred_celebration_overlay.dart';
import '../../providers/bible_provider.dart';
import '../bible/bible_reader_view.dart';
import '../home/widgets/share_verse_dialog.dart';

class EmotionalRemedy {
  final String id;
  final String label;
  final String subtitle;
  final String comfortTag;
  final IconData icon;
  final Color tint;
  final int psalmNumber;
  final String psalmTitle;
  final String psalmExcerpt;
  final List<({String text, String ref})> verses;
  final String patristicQuote;
  final String patristicAuthor;
  final String shortPrayer;

  const EmotionalRemedy({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.comfortTag,
    required this.icon,
    required this.tint,
    required this.psalmNumber,
    required this.psalmTitle,
    required this.psalmExcerpt,
    required this.verses,
    required this.patristicQuote,
    required this.patristicAuthor,
    required this.shortPrayer,
  });
}

/// «حاسس بإيه دلوقتي؟» — مرآة القلب والشفاء الروحي (Illuminated Orthodox Emotional Care)
class SpiritualPharmacyView extends StatefulWidget {
  final String? initialMoodId;

  const SpiritualPharmacyView({super.key, this.initialMoodId});

  static const List<EmotionalRemedy> remedies = [
    EmotionalRemedy(
      id: 'anxiety',
      label: 'قلق وخوف',
      subtitle: 'لما بالك مشغول وخايف من بكرة',
      comfortTag: 'مزمور ٩١ • سلام الله',
      icon: Icons.shield_moon_rounded,
      tint: Color(0xFF5B9BF0),
      psalmNumber: 91,
      psalmTitle: 'مزمور ٩١ — الساكن في ستر العلي',
      psalmExcerpt:
          'اَلسَّاكِنُ فِي سِتْرِ الْعَلِيِّ، فِي ظِلِّ الْقَدِيرِ يَبِيتُ. أَقُولُ لِلرَّبِّ: «مَلْجَإِي وَحِصْنِي. إِلهِي فَأَتَّكِلُ عَلَيْهِ».',
      verses: [
        (
          text: 'سَلاَماً أَتْرُكُ لَكُمْ. سَلاَمِي أُعْطِيكُمْ... لاَ تَضْطَرِبْ قُلُوبُكُمْ وَلاَ تَرْهَبْ.',
          ref: 'يوحنا ١٤: ٢٧',
        ),
        (
          text: 'مُلْقِينَ كُلَّ هَمِّكُمْ عَلَيْهِ، لأَنَّهُ هُوَ يَعْتَنِي بِكُمْ.',
          ref: '١ بطرس ٥: ٧',
        ),
        (
          text: 'لاَ تَخَفْ لأَنِّي مَعَكَ. لاَ تَتَلَفَّتْ لأَنِّي إِلهُكَ. قَدْ أَيَّدْتُكَ وَأَعَنْتُكَ.',
          ref: 'إشعياء ٤١: ١٠',
        ),
      ],
      patristicQuote:
          'لا تضطرب من الغد، فالذي دبر أمسك واليوم هو بعينه يدبر غدك بحكمة ومحبة تفوق عقلك.',
      patristicAuthor: 'القديس البابا كيرلس السادس',
      shortPrayer:
          'يا ربي يسوع المسيح، أضع كل خوفي وقلقي بين يديك الآن. املأ قلبي بسلامك الذي يفوق كل عقل، وذكّرني دائماً إنك معايا ومش هتسيبني أبداً. آمين.',
    ),
    EmotionalRemedy(
      id: 'sadness',
      label: 'ضيق وحزن',
      subtitle: 'لما قلبك تقيل ومحتاج تعزية',
      comfortTag: 'مزمور ٣٤ • تعزية سماوية',
      icon: Icons.water_drop_rounded,
      tint: Color(0xFF8C7AE6),
      psalmNumber: 34,
      psalmTitle: 'مزمور ٣٤ — قريب هو الرب من المنكسري القلوب',
      psalmExcerpt:
          'قَرِيبٌ هُوَ الرَّبُّ مِنَ الْمُنْكَسِرِي الْقُلُوبِ، وَيُخَلِّصُ الْمُنْسَحِقِي الرُّوحِ.',
      verses: [
        (
          text: 'طُوبَى لِلْحَزَانَى، لأَنَّهُمْ يَتَعَزَّوْنَ.',
          ref: 'متى ٥: ٤',
        ),
        (
          text: 'عِنْدَ الْمَسَاءِ يَبِيتُ الْبُكَاءُ، وَفِي الصَّبَاحِ تَرَنُّمٌ.',
          ref: 'مزمور ٣٠: ٥',
        ),
        (
          text: 'يَشْفِي الْمُنْكَسِرِي الْقُلُوبِ، وَيَجْبُرُ كَسْرَهُمْ.',
          ref: 'مزمور ١٤٧: ٣',
        ),
      ],
      patristicQuote:
          'الدموع التي تُسكب أمام الله لا تضيع أبداً، بل تتحول إلى بذور فرح وتعزية سماوية في وقتها.',
      patristicAuthor: 'القديس يوحنا ذهبي الفم',
      shortPrayer:
          'يا رب يا طبيب النفوس والأجساد، أنت شايف وجع قلبي وحاسس بيا قبل ما أتكلم. عزّيني بروحك القدوس واجبر كسر قلبي وحوّل حزني لفرح وسلام. آمين.',
    ),
    EmotionalRemedy(
      id: 'exhaustion',
      label: 'تعب وضغط شغل',
      subtitle: 'لما طاقتك خلصانة ومحتاج راحة',
      comfortTag: 'مزمور ٢٣ • راحة وتجديد',
      icon: Icons.spa_rounded,
      tint: Color(0xFF5EC295),
      psalmNumber: 23,
      psalmTitle: 'مزمور ٢٣ — الرب راعيّ فلا يعوزني شيء',
      psalmExcerpt:
          'اَلرَّبُّ رَاعِيَّ فَلاَ يُعْوِزُنِي شَيْءٌ. فِي مَرَاعٍ خُضْرٍ يُرْبِضُنِي. إِلَى مِيَاهِ الرَّاحَةِ يُورِدُنِي.',
      verses: [
        (
          text: 'تَعَالَوْا إِلَيَّ يَا جَمِيعَ الْمُتْعَبِينَ وَالثَّقِيلِي الأَحْمَالِ، وَأَنَا أُرِيحُكُمْ.',
          ref: 'متى ١١: ٢٨',
        ),
        (
          text: 'أَمَّا مُنْتَظِرُو الرَّبِّ فَيُجَدِّدُونَ قُوَّةً. يَرْفَعُونَ أَجْنِحَةً كَالنُّسُورِ.',
          ref: 'إشعياء ٤٠: ٣١',
        ),
        (
          text: 'أَسْتَطِيعُ كُلَّ شَيْءٍ فِي الْمَسِيحِ الَّذِي يُقَوِّينِي.',
          ref: 'فيلبي ٤: ١٣',
        ),
      ],
      patristicQuote:
          'اطلب من الله القوة قبل أن تبدأ عملك، فتجد نعمته تحمل عنك نصف التعب وتبارك وقتك.',
      patristicAuthor: 'القديس الأنبا أنطونيوس الكبير',
      shortPrayer:
          'يا رب، طاقتي خلصت وتعبت من ضغط اليوم. جدّد قوتي بنعمتك، وادّيني هدوء في بالي وبركة في وقتي وراحة حقيقية في حضنك. آمين.',
    ),
    EmotionalRemedy(
      id: 'guidance',
      label: 'حيرة وقرار صعب',
      subtitle: 'لما مش عارف تختار أنهي طريق',
      comfortTag: 'مزمور ٢٥ • إرشاد وحكمة',
      icon: Icons.explore_rounded,
      tint: Color(0xFFEAC774),
      psalmNumber: 25,
      psalmTitle: 'مزمور ٢٥ — طرقك يا رب عرّفني',
      psalmExcerpt:
          'طُرُقَكَ يَا رَبُّ عَرِّفْنِي. سُبُلَكَ عَلِّمْنِي. دَرِّبْنِي فِي حَقِّكَ وَعَلِّمْنِي، لأَنَّكَ أَنْتَ إِلهُ خَلاَصِي.',
      verses: [
        (
          text: 'تَوَكَّلْ عَلَى الرَّبِّ بِكُلِّ قَلْبِكَ، وَعَلَى فَهْمِكَ لاَ تَعْتَمِدْ. فِي كُلِّ طُرُقِكَ اعْرِفْهُ، وَهُوَ يُقَوِّمُ سُبُلَكَ.',
          ref: 'أمثال ٣: ٥-٦',
        ),
        (
          text: 'أُعَلِّمُكَ وَأُرْشِدُكَ الطَّرِيقَ الَّتِي تَسْلُكُهَا. أَنْصَحُكَ. عَيْنِي عَلَيْكَ.',
          ref: 'مزمور ٣٢: ٨',
        ),
        (
          text: 'وَإِنَّمَا إِنْ كَانَ أَحَدُكُمْ تُعْوِزُهُ حِكْمَةٌ، فَلْيَطْلُبْ مِنَ اللهِ الَّذِي يُعْطِي الْجَمِيعَ بِسَخَاءٍ.',
          ref: 'يعقوب ١: ٥',
        ),
      ],
      patristicQuote:
          'المشيئة الإلهية يرافقها دائماً سلام عميق في القلب، حتى لو بدا الطريق ضيقاً في البداية.',
      patristicAuthor: 'مثلث الرحمات قداسة البابا شنودة الثالث',
      shortPrayer:
          'يا رب، أنا محتار ومش شايف الصورة كاملة. نوّر عقلي بحكمتك، افتح الباب اللي فيه خيري واقفل أي باب يبعدني عنك، ولتكن مشيئتك في حياتي. آمين.',
    ),
    EmotionalRemedy(
      id: 'repentance',
      label: 'ضعف وتوبة',
      subtitle: 'لما وقعت وعايز تقوم وترجع لربنا',
      comfortTag: 'مزمور ٥١ • بداية جديدة',
      icon: Icons.favorite_rounded,
      tint: Color(0xFFD66A77),
      psalmNumber: 51,
      psalmTitle: 'مزمور ٥١ (٥٠ بالأجبية) — ارحمني يا الله',
      psalmExcerpt:
          'قَلْباً نَقِيّاً اخْلُقْ فِيَّ يَا اَللهُ، وَرُوحاً مُسْتَقِيماً جَدِّدْ فِي دَاخِلِي. لاَ تَطْرَحْنِي مِنْ قُدَّامِ وَجْهِكَ.',
      verses: [
        (
          text: 'إِنِ اعْتَرَفْنَا بِخَطَايَانَا فَهُوَ أَمِينٌ وَعَادِلٌ، حَتَّى يَغْفِرَ لَنَا خَطَايَانَا وَيُطَهِّرَنَا مِنْ كُلِّ إِثْمٍ.',
          ref: '١ يوحنا ١: ٩',
        ),
        (
          text: 'لاَ تَشْمَتِي بِي يَا عَدُوَّتِي، إِذَا سَقَطْتُ أَقُومُ. إِذَا جَلَسْتُ فِي الظُّلْمَةِ فَالرَّبُّ نُورٌ لِي.',
          ref: 'ميخا ٧: ٨',
        ),
        (
          text: 'مَنْ يُقْبِلْ إِلَيَّ لاَ أُخْرِجْهُ خَارِجاً.',
          ref: 'يوحنا ٦: ٣٧',
        ),
      ],
      patristicQuote:
          'لا تيأس مهما سقطت، بل قم في الحال وقل: ارحمني يا رب. فالسقوط ليس هزيمة، بل البقاء على الأرض هو الهزيمة.',
      patristicAuthor: 'القديس الأنبا مقار الكبير',
      shortPrayer:
          'يا ربي يسوع، أخطأت إليك وأنا آسف من كل قلبي. اقبل توبتي زي ما قبلت الابن الضال، اغسلني وطهّرني وادّيني بداية جديدة وقوة إني أقف تاني بنعمتك. آمين.',
    ),
    EmotionalRemedy(
      id: 'loneliness',
      label: 'وحدة وشعور بالبعد',
      subtitle: 'لما حاسس إن مفيش حد فاهمك',
      comfortTag: 'مزمور ١٣٩ • حضور الله',
      icon: Icons.nights_stay_rounded,
      tint: Color(0xFF7098D6),
      psalmNumber: 139,
      psalmTitle: 'مزمور ١٣٩ — يا رب قد اختبرتني وعرفتني',
      psalmExcerpt:
          'يَا رَبُّ، قَدِ اخْتَبَرْتَنِي وَعَرَفْتَنِي. أَنْتَ عَرَفْتَ جُلُوسِي وَقِيَامِي. فَهِمْتَ فِكْرِي مِنْ بَعِيدٍ.',
      verses: [
        (
          text: 'وَهَا أَنَا مَعَكُمْ كُلَّ الأَيَّامِ إِلَى انْقِضَاءِ الدَّهْرِ.',
          ref: 'متى ٢٨: ٢٠',
        ),
        (
          text: 'لاَ أُهْمِلُكَ وَلاَ أَتْرُكُكَ.',
          ref: 'عبرانيين ١٣: ٥',
        ),
        (
          text: 'هُوَذَا عَلَى كَفَّيَّ نَقَشْتُكِ.',
          ref: 'إشعياء ٤٩: ١٦',
        ),
      ],
      patristicQuote:
          'من وجد الله في مخدعه لا يشعر بالوحدة أبداً، لأن السماء كلها تسكن معه.',
      patristicAuthor: 'القديس أغسطينوس',
      shortPrayer:
          'يا رب، حتى لو حسيت إني لوحدي ومحدش فاهمني، إنت أقرب ليّ من نفسي. حسّسني بحضورك معايا دلوقتي واملأ فراغ قلبي بحبك الحقيقي. آمين.',
    ),
    EmotionalRemedy(
      id: 'anger',
      label: 'غضب وصعوبة غفران',
      subtitle: 'لما حد ضايقك ومش قادر تسامح',
      comfortTag: 'مزمور ٣٧ • هدوء وغفران',
      icon: Icons.volunteer_activism_rounded,
      tint: Color(0xFFE09F5A),
      psalmNumber: 37,
      psalmTitle: 'مزمور ٣٧ — كُفَّ عن الغضب واترك السخط',
      psalmExcerpt:
          'كُفَّ عَنِ الْغَضَبِ، وَاتْرُكِ السَّخَطَ، وَلاَ تَغَرْ لِفِعْلِ الشَّرِّ. انْتَظِرِ الرَّبَّ وَاحْفَظْ طَرِيقَهُ.',
      verses: [
        (
          text: 'وَكُونُوا لُطَفَاءَ بَعْضُكُمْ نَحْوَ بَعْضٍ، شَفُوقِينَ مُتَسَامِحِينَ كَمَا سَامَحَكُمُ اللهُ أَيْضاً فِي الْمَسِيحِ.',
          ref: 'أفسس ٤: ٣٢',
        ),
        (
          text: 'اَلْجَوَابُ اللَّيِّنُ يَصْرِفُ الْغَضَبَ، وَالْكَلاَمُ الْمُوجِعُ يُهَيِّجُ السَّخَطَ.',
          ref: 'أمثال ١٥: ١',
        ),
        (
          text: 'لاَ يَغْلِبَنَّكَ الشَّرُّ بَلِ اغْلِبِ الشَّرَّ بِالْخَيْرِ.',
          ref: 'رومية ١٢: ٢١',
        ),
      ],
      patristicQuote:
          'حين تسامح من أساء إليك، فأنت تحرر قلبك أنت أولاً من سجن الغضب وتفتح الباب لسلام الله.',
      patristicAuthor: 'بستان الرهبان',
      shortPrayer:
          'يا رب، إنت على الصليب غفرت للي صلبوك. هدّي ناري وغضبي، وساعدني أسامح من قلبي عشان سلامي يرجعلي وماخسرش نعمتك. آمين.',
    ),
    EmotionalRemedy(
      id: 'study',
      label: 'ضغط مذاكرة وامتحانات',
      subtitle: 'لما محتاج تركيز وبركة في وقتك',
      comfortTag: 'مزمور ١١٩ • نور وفهم',
      icon: Icons.school_rounded,
      tint: Color(0xFF4FB3C4),
      psalmNumber: 119,
      psalmTitle: 'مزمور ١١٩ — فهّمني فأحيا',
      psalmExcerpt:
          'فَتْحُ كَلاَمِكَ يُنِيرُ، يُعَقِّلُ الْجُهَّالَ. أَعْطِنِي فَهْماً فَأَحْفَظَ شَرِيعَتَكَ.',
      verses: [
        (
          text: 'فَإِنَّ الرَّبَّ يُعْطِي حِكْمَةً. مِنْ فَمِهِ الْمَعْرِفَةُ وَالْفَهْمُ.',
          ref: 'أمثال ٢: ٦',
        ),
        (
          text: 'إِلهَ السَّمَاءِ يُعْطِينَا النَّجَاحَ، وَنَحْنُ عَبِيدُهُ نَقُومُ وَنَبْنِي.',
          ref: 'نحميا ٢: ٢٠',
        ),
        (
          text: 'لأَنَّ اللهَ لَمْ يُعْطِنَا رُوحَ الْفَشَلِ، بَلْ رُوحَ الْقُوَّةِ وَالْمَحَبَّةِ وَالنُّصْحِ.',
          ref: '٢ تيموثاوس ١: ٧',
        ),
      ],
      patristicQuote:
          'اعمل ما عليك بأمانة، واترك النتيجة في يد الله؛ فهو لا يُضيع تعب أحد يسأله بإيمان.',
      patristicAuthor: 'القديس البابا كيرلس السادس',
      shortPrayer:
          'يا رب يا مصدر كل حكمة ومعرفة، بارك ذهني وذاكرتي ووقتي. ابعد عني التوتر والتشتيت، وادّيني فهم وتركيز ونجاح يمجّد اسمك القدوس. آمين.',
    ),
    EmotionalRemedy(
      id: 'family',
      label: 'خوف على أهلي وأحبائي',
      subtitle: 'لما قلقان على بيتك واللي بتحبهم',
      comfortTag: 'مزمور ١٢١ • ستر وحفظ',
      icon: Icons.home_rounded,
      tint: Color(0xFF6BBF9B),
      psalmNumber: 121,
      psalmTitle: 'مزمور ١٢١ — حافظ إسرائيل لا ينعس ولا ينام',
      psalmExcerpt:
          'الرَّبُّ حَافِظُكَ. الرَّبُّ ظِلٌّ لَكَ عَنْ يَدِكَ الْيُمْنَى. الرَّبُّ يَحْفَظُ خُرُوجَكَ وَدُخُولَكَ مِنَ الآنَ وَإِلَى الدَّهْرِ.',
      verses: [
        (
          text: 'إِنْ لَمْ يَبْنِ الرَّبُّ الْبَيْتَ، فَبَاطِلاً يَتْعَبُ الْبَنَّاؤُونَ. إِنْ لَمْ يَحْفَظِ الرَّبُّ الْمَدِينَةَ، فَبَاطِلاً يَسْهَرُ الْحَارِسُ.',
          ref: 'مزمور ١٢٧: ١',
        ),
        (
          text: 'مَلاَكُ الرَّبِّ حَالٌّ حَوْلَ خَائِفِيهِ، وَيُنَجِّيهِمْ.',
          ref: 'مزمور ٣٤: ٧',
        ),
        (
          text: 'أَمَّا أَنَا وَبَيْتِي فَنَعْبُدُ الرَّبَّ.',
          ref: 'يشوع ٢٤: ١٥',
        ),
      ],
      patristicQuote:
          'سلّم أولادك وأحباءك ليد الله الأمينة، فهو يحبهم ويحفظهم أكثر مما تستطيع أنت أن تتخيل.',
      patristicAuthor: 'القديس باسيليوس الكبير',
      shortPrayer:
          'يا رب، أستودعك بيتي وأهلي وكل اللي بحبهم. احفظ دخولهم وخروجهم بملائكتك القديسين، واسترهم بظل جناحيك من كل شر ومرض وضيق. آمين.',
    ),
    EmotionalRemedy(
      id: 'gratitude',
      label: 'فرح وشكر',
      subtitle: 'لما قلبك مبسوط وعايز تشكر ربنا',
      comfortTag: 'مزمور ١٠٣ • قلب شاكر',
      icon: Icons.wb_sunny_rounded,
      tint: Color(0xFFF3D591),
      psalmNumber: 103,
      psalmTitle: 'مزمور ١٠٣ — باركي يا نفسي الرب',
      psalmExcerpt:
          'بَارِكِي يَا نَفْسِي الرَّبَّ، وَلاَ تَنْسَيْ كُلَّ حَسَنَاتِهِ. الَّذِي يَغْفِرُ جَمِيعَ ذُنُوبِكِ، الَّذِي يَشْفِي كُلَّ أَمْرَاضِكِ.',
      verses: [
        (
          text: 'اِشْكُرُوا فِي كُلِّ شَيْءٍ، لأَنَّ هذِهِ هِيَ مَشِيئَةُ اللهِ فِي الْمَسِيحِ يَسُوعَ مِنْ جِهَتِكُمْ.',
          ref: '١ تسالونيكي ٥: ١٨',
        ),
        (
          text: 'هذَا هُوَ الْيَوْمُ الَّذِي صَنَعُهُ الرَّبُّ، نَبْتَهِجُ وَنَفْرَحُ فِيهِ.',
          ref: 'مزمور ١١٨: ٢٤',
        ),
        (
          text: 'اِفْرَحُوا فِي الرَّبِّ كُلَّ حِينٍ، وَأَقُولُ أَيْضاً: افْرَحُوا.',
          ref: 'فيلبي ٤: ٤',
        ),
      ],
      patristicQuote:
          'الشكر على النعم الصغيرة هو المفتاح الذي يفتح خزائن النعم العظيمة.',
      patristicAuthor: 'القديس إسحق السرياني',
      shortPrayer:
          'أشكرك يا رب على كل نعمة في حياتي، على سترك ومحبتك وتدبيرك الجميل. احفظ الفرح ده في قلبي وخلّيني دايماً شاكر ليك في كل وقت. آمين.',
    ),
  ];

  @override
  State<SpiritualPharmacyView> createState() => _SpiritualPharmacyViewState();
}

class _SpiritualPharmacyViewState extends State<SpiritualPharmacyView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambientCtrl;

  @override
  void initState() {
    super.initState();
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat();

    if (widget.initialMoodId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final match = SpiritualPharmacyView.remedies.where(
          (e) => e.id == widget.initialMoodId,
        );
        if (match.isNotEmpty) {
          _openRemedySheet(context, match.first);
        }
      });
    }
  }

  @override
  void dispose() {
    _ambientCtrl.dispose();
    super.dispose();
  }

  void _openRemedySheet(BuildContext context, EmotionalRemedy item) {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _IlluminatedRemedySheet(item: item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      backgroundColor: p.canvas,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (p.isDark)
            Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -0.65),
                  radius: 1.15,
                  colors: [
                    Color(0xFF1F315D),
                    Color(0xFF131D34),
                    Color(0xFF0A1020),
                  ],
                ),
              ),
            ),
          SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  backgroundColor: Colors.transparent,
                  foregroundColor: p.ink,
                  pinned: true,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  title: Text(
                    'حاسس بإيه دلوقتي؟',
                    style: GoogleFonts.amiri(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: _buildSanctuaryHeroBanner(p),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 36),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.96,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, idx) {
                        final item = SpiritualPharmacyView.remedies[idx];
                        return _buildMoodCard(p, item);
                      },
                      childCount: SpiritualPharmacyView.remedies.length,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSanctuaryHeroBanner(AppPalette p) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: p.goldBorder, width: 1.25),
          boxShadow: [
            BoxShadow(
              color: p.gold.withValues(alpha: p.isDark ? 0.14 : 0.10),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/banner_spiritual_retreat.jpg',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: p.isDark
                        ? [
                            const Color(0xFF1B2C54).withValues(alpha: 0.78),
                            const Color(0xFF0E1832).withValues(alpha: 0.92),
                          ]
                        : [
                            const Color(0xFFFFFDF8).withValues(alpha: 0.84),
                            const Color(0xFFF5ECD8).withValues(alpha: 0.92),
                          ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  AnimatedBuilder(
                    animation: _ambientCtrl,
                    builder: (_, child) {
                      final pulse = 0.5 + 0.5 * math.sin(_ambientCtrl.value * 2 * math.pi);
                      return Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              p.gold.withValues(alpha: 0.30 + pulse * 0.18),
                              p.gold.withValues(alpha: 0.06),
                            ],
                          ),
                          border: Border.all(color: p.gold.withValues(alpha: 0.6)),
                        ),
                        child: child,
                      );
                    },
                    child: Center(child: CopticCross(size: 24, color: p.gold)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ربنا شايف قلبك دلوقتي 🤍',
                          style: GoogleFonts.amiri(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'اختار الشعور اللي جواك وهنجهزلك فوراً مزمورك، ٣ آيات معزية، كلمة أب قديس، وصلاة تريّح قلبك.',
                          style: GoogleFonts.cairo(
                            fontSize: 11.5,
                            color: p.inkSecondary,
                            height: 1.48,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMoodCard(AppPalette p, EmotionalRemedy item) {
    return PressScale(
      onTap: () => _openRemedySheet(context, item),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: p.isDark
                ? [
                    Color.lerp(const Color(0xFF1A284C), item.tint, 0.16)!,
                    const Color(0xFF101930),
                  ]
                : [
                    Colors.white,
                    Color.lerp(Colors.white, item.tint, 0.09)!,
                  ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: item.tint.withValues(alpha: p.isDark ? 0.48 : 0.35),
            width: 1.15,
          ),
          boxShadow: [
            BoxShadow(
              color: item.tint.withValues(alpha: p.isDark ? 0.14 : 0.08),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Soft corner ambient aura
            Positioned(
              top: -18,
              left: -18,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      item.tint.withValues(alpha: p.isDark ? 0.24 : 0.14),
                      item.tint.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: item.tint.withValues(alpha: p.isDark ? 0.22 : 0.14),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: item.tint.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Icon(item.icon, color: item.tint, size: 22),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: p.isDark
                              ? Colors.white.withValues(alpha: 0.07)
                              : item.tint.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Text(
                          'مز ${item.psalmNumber}',
                          style: GoogleFonts.cairo(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: item.tint,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 10.6,
                      color: p.inkSecondary,
                      height: 1.32,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IlluminatedRemedySheet extends StatefulWidget {
  final EmotionalRemedy item;
  const _IlluminatedRemedySheet({required this.item});

  @override
  State<_IlluminatedRemedySheet> createState() => _IlluminatedRemedySheetState();
}

class _IlluminatedRemedySheetState extends State<_IlluminatedRemedySheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breathCtrl;
  final PageController _versePageCtrl = PageController(viewportFraction: 0.94);
  int _verseIdx = 0;

  @override
  void initState() {
    super.initState();
    _breathCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  @override
  void dispose() {
    _breathCtrl.dispose();
    _versePageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final item = widget.item;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.88,
      minChildSize: 0.60,
      maxChildSize: 0.95,
      builder: (_, scrollCtrl) => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: p.isDark
                ? [
                    Color.lerp(const Color(0xFF1C2C55), item.tint, 0.14)!,
                    const Color(0xFF111C38),
                    const Color(0xFF0A1020),
                  ]
                : [
                    const Color(0xFFFFFDF9),
                    const Color(0xFFF6F1E6),
                  ],
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: p.goldBorder, width: 1.4)),
        ),
        child: ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4.5,
                decoration: BoxDecoration(
                  color: p.goldBorder,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Header with Calming Breath Aura
            Row(
              children: [
                AnimatedBuilder(
                  animation: _breathCtrl,
                  builder: (_, child) {
                    final s = 0.94 + 0.10 * math.sin(_breathCtrl.value * 2 * math.pi);
                    return Transform.scale(scale: s, child: child);
                  },
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: item.tint.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: item.tint.withValues(alpha: 0.65)),
                      boxShadow: [
                        BoxShadow(
                          color: item.tint.withValues(alpha: 0.28),
                          blurRadius: 16,
                        ),
                      ],
                    ),
                    child: Icon(item.icon, color: item.tint, size: 26),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.label,
                        style: GoogleFonts.amiri(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                          height: 1.15,
                        ),
                      ),
                      Text(
                        item.comfortTag,
                        style: GoogleFonts.cairo(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: item.tint,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Live 4s Inhale / 4s Exhale Calm Rhythm Bar
            AnimatedBuilder(
              animation: _breathCtrl,
              builder: (_, _) {
                final inhaling = _breathCtrl.value < 0.5;
                final phase = inhaling
                    ? (_breathCtrl.value * 2)
                    : ((1.0 - _breathCtrl.value) * 2);
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: p.isDark
                        ? Colors.white.withValues(alpha: 0.05)
                        : item.tint.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: item.tint.withValues(alpha: 0.25 + phase * 0.25),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: item.tint.withValues(alpha: 0.45 + phase * 0.55),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          inhaling
                              ? 'خد نفس هادي ببطء.. «سلامي أعطيكم»'
                              : 'طلّع النفس براحة.. سلّم همك كله لربنا',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: p.inkSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 16),

            // 1. Illuminated Manuscript Psalm Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: p.isDark
                      ? [
                          const Color(0xFF1F2D52),
                          const Color(0xFF141F3B),
                        ]
                      : [
                          const Color(0xFFFFFCF3),
                          const Color(0xFFF6ECDA),
                        ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: p.goldBorder, width: 1.2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CopticCross(size: 15, color: p.gold),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item.psalmTitle,
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: p.gold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    item.psalmExcerpt,
                    style: GoogleFonts.amiri(
                      fontSize: 20,
                      height: 1.85,
                      fontWeight: FontWeight.w600,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final bible = context.read<BibleProvider>();
                      if (bible.allBooks.isEmpty) await bible.loadBible();
                      final psalms = bible.allBooks.where(
                        (b) => b.abbrev == 'sl' || b.name.contains('المزامير'),
                      );
                      if (psalms.isNotEmpty && context.mounted) {
                        bible.setCurrentBookAndChapter(
                          psalms.first,
                          item.psalmNumber.clamp(1, psalms.first.chaptersCount),
                        );
                        Navigator.pop(context);
                        Navigator.push(context, luxeRoute(const BibleReaderView()));
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.accent,
                      side: BorderSide(color: p.goldBorder),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    icon: const Icon(Icons.menu_book_rounded, size: 17),
                    label: Text(
                      'اقرأ مزمور ${item.psalmNumber} كاملاً في الكتاب المقدس',
                      style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // 2. Swipeable Comforting Verses Deck
            Row(
              children: [
                CopticCross(size: 12, color: p.gold),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'آيات معزية لقلبك (اسحب للتقليب):',
                    style: GoogleFonts.cairo(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                ),
                Text(
                  '${_verseIdx + 1} / ${item.verses.length}',
                  style: GoogleFonts.cairo(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: p.gold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 162,
              child: PageView.builder(
                controller: _versePageCtrl,
                itemCount: item.verses.length,
                onPageChanged: (i) => setState(() => _verseIdx = i),
                itemBuilder: (_, idx) {
                  final v = item.verses[idx];
                  return Container(
                    margin: const EdgeInsets.only(left: 8),
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: item.tint.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Center(
                            child: Text(
                              '«${v.text}»',
                              textAlign: TextAlign.center,
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.amiri(
                                fontSize: 18.5,
                                height: 1.65,
                                fontWeight: FontWeight.w600,
                                color: p.ink,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                v.ref,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: item.tint,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => ShareVerseDialog.show(
                                context,
                                verseText: v.text,
                                reference: v.ref,
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(
                                  color: p.goldSoft,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.share_rounded, size: 13, color: p.gold),
                                    const SizedBox(width: 4),
                                    Text(
                                      'مشاركة ستوري',
                                      style: GoogleFonts.cairo(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.bold,
                                        color: p.gold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(item.verses.length, (i) {
                final active = i == _verseIdx;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 20 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: active ? item.tint : p.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),

            const SizedBox(height: 16),

            // 3. Patristic Quote Seal
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: item.tint.withValues(alpha: p.isDark ? 0.14 : 0.08),
                borderRadius: BorderRadius.circular(18),
                border: Border(right: BorderSide(color: item.tint, width: 4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'كلمة أب قديس لقلبك:',
                    style: GoogleFonts.cairo(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: item.tint,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '«${item.patristicQuote}»',
                    style: GoogleFonts.amiri(
                      fontSize: 18.5,
                      height: 1.75,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '— ${item.patristicAuthor}',
                    style: GoogleFonts.cairo(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: p.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 4. Short Heartfelt Prayer + Interactive Amen Blessing Button
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: p.goldBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'صلِّ هذه الصلاة القصيرة من قلبك:',
                    style: GoogleFonts.cairo(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: p.gold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.shortPrayer,
                    style: GoogleFonts.amiri(
                      fontSize: 19.5,
                      height: 1.85,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      SacredCelebrationOverlay.show(
                        context,
                        title: 'سلام المسيح يملا قلبك 🕊️',
                        subtitle: 'صلاة تعزية • ${item.label}',
                        verse: '«${item.verses.first.text}»',
                        badgeIcon: Icons.favorite_rounded,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: p.accent,
                      foregroundColor: p.onAccent,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.check_circle_rounded, size: 19),
                    label: Text(
                      'صلّيتها وارتاح قلبي — آمين ☦️',
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
