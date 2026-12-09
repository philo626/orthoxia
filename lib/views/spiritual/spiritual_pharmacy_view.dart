import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../home/widgets/share_verse_dialog.dart';
import '../../providers/bible_provider.dart';
import '../bible/bible_reader_view.dart';

class EmotionalRemedy {
  final String id;
  final String label;
  final String subtitle;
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

/// «حاسس بإيه دلوقتي؟» — الصيدلية الروحية الفورية (Orthodox Emotional Care)
class SpiritualPharmacyView extends StatelessWidget {
  final String? initialMoodId;

  const SpiritualPharmacyView({super.key, this.initialMoodId});

  static const List<EmotionalRemedy> remedies = [
    EmotionalRemedy(
      id: 'anxiety',
      label: 'قلق وخوف',
      subtitle: 'لما بالك مشغول وخايف من بكرة',
      icon: Icons.shield_moon_outlined,
      tint: Color(0xFF3A7BB8),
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
      icon: Icons.water_drop_outlined,
      tint: Color(0xFF6B5CA5),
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
      icon: Icons.spa_outlined,
      tint: Color(0xFF3E8E63),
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
      icon: Icons.explore_outlined,
      tint: Color(0xFFC89B3C),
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
      icon: Icons.favorite_border_rounded,
      tint: Color(0xFFB5303B),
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
      icon: Icons.nights_stay_outlined,
      tint: Color(0xFF4F6D9A),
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
      icon: Icons.volunteer_activism_outlined,
      tint: Color(0xFFD97736),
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
      id: 'gratitude',
      label: 'فرح وشكر',
      subtitle: 'لما قلبك مبسوط وعايز تشكر ربنا',
      icon: Icons.wb_sunny_outlined,
      tint: Color(0xFFD4A017),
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

  void _openRemedySheet(BuildContext context, EmotionalRemedy item) {
    HapticFeedback.selectionClick();
    final p = context.palette;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.86,
        minChildSize: 0.55,
        maxChildSize: 0.94,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: item.tint.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(item.icon, color: item.tint, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.label,
                        style: GoogleFonts.amiri(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                        ),
                      ),
                      Text(
                        item.subtitle,
                        style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // 1. Recommended Psalm Card
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: p.goldSoft,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.goldBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CopticCross(size: 14, color: p.gold),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          item.psalmTitle,
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.psalmExcerpt,
                    style: GoogleFonts.amiri(
                      fontSize: 19,
                      height: 1.85,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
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
                        Navigator.pop(ctx);
                        Navigator.push(context, luxeRoute(const BibleReaderView()));
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.accent,
                      side: BorderSide(color: p.goldBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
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

            const SizedBox(height: 16),

            // 2. Three Comforting Verses
            Text(
              'آيات معزية لقلبك الآن:',
              style: GoogleFonts.cairo(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 8),
            for (final v in item.verses)
              Container(
                margin: const EdgeInsets.only(bottom: 9),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.surfaceSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '«${v.text}»',
                      style: GoogleFonts.amiri(
                        fontSize: 18.5,
                        height: 1.75,
                        color: p.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          v.ref,
                          style: GoogleFonts.cairo(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: p.accent,
                          ),
                        ),
                        const Spacer(),
                        InkWell(
                          onTap: () => ShareVerseDialog.show(
                            context,
                            verseText: v.text,
                            reference: v.ref,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.share_rounded, size: 14, color: p.gold),
                              const SizedBox(width: 4),
                              Text(
                                'مشاركة ستوري',
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: p.gold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 10),

            // 3. Patristic Quote
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: item.tint.withValues(alpha: p.isDark ? 0.14 : 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border(right: BorderSide(color: item.tint, width: 3.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'كلمة أب قديس ليك:',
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
                      fontSize: 18,
                      height: 1.7,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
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

            const SizedBox(height: 14),

            // 4. Short Heartfelt Prayer
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.goldBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'صلِّ هذه الصلاة القصيرة الآن:',
                    style: GoogleFonts.cairo(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: p.gold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.shortPrayer,
                    style: GoogleFonts.amiri(
                      fontSize: 19,
                      height: 1.8,
                      color: p.ink,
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

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        title: Text(
          'حاسس بإيه دلوقتي؟',
          style: GoogleFonts.amiri(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: p.ink,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.goldSoft,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.goldBorder),
            ),
            child: Row(
              children: [
                CopticCross(size: 20, color: p.gold),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'اختار الشعور اللي في قلبك دلوقتي.. وهنطلّعلك فوراً المزمور المناسب، ٣ آيات معزية، قول أب قديس، وصلاة قصيرة تريّح قلبك.',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: p.ink,
                      height: 1.55,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: remedies.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 11,
              mainAxisSpacing: 11,
              childAspectRatio: 1.12,
            ),
            itemBuilder: (context, idx) {
              final item = remedies[idx];
              return InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => _openRemedySheet(context, item),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: item.tint.withValues(alpha: 0.35)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: item.tint.withValues(alpha: p.isDark ? 0.20 : 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(item.icon, color: item.tint, size: 22),
                      ),
                      const Spacer(),
                      Text(
                        item.label,
                        style: GoogleFonts.cairo(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 10.5,
                          color: p.inkMuted,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
