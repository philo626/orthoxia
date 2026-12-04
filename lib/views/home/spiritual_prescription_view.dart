import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/services/speech_pronunciation_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/blessing_poster_studio_sheet.dart';
import '../../core/widgets/coptic_cross.dart';

class SpiritualMoodPrescription {
  final String id;
  final String label;
  final IconData icon;
  final String verse;
  final String verseRef;
  final String psalmExcerpt;
  final String psalmRef;
  final String patristicSaying;
  final String patristicAuthor;
  final String personalPrayer;

  const SpiritualMoodPrescription({
    required this.id,
    required this.label,
    required this.icon,
    required this.verse,
    required this.verseRef,
    required this.psalmExcerpt,
    required this.psalmRef,
    required this.patristicSaying,
    required this.patristicAuthor,
    required this.personalPrayer,
  });
}

class SpiritualPrescriptionView extends StatefulWidget {
  final int initialMoodIndex;

  const SpiritualPrescriptionView({super.key, this.initialMoodIndex = 0});

  static const List<SpiritualMoodPrescription> prescriptions = [
    SpiritualMoodPrescription(
      id: 'anxiety',
      label: 'قلق وخوف',
      icon: Icons.shield_outlined,
      verse:
          'لاَ تَخَفْ لأَنِّي مَعَكَ. لاَ تَتَلَفَّتْ لأَنِّي إِلهُكَ. قَدْ أَيَّدْتُكَ وَأَعَنْتُكَ وَعَضَدْتُكَ بِيَمِينِ بِرِّي.',
      verseRef: 'إشعياء ٤١ : ١٠',
      psalmExcerpt:
          'الرَّبُّ نُورِي وَخَلاَصِي، مِمَّنْ أَخَافُ؟ الرَّبُّ حِصْنُ حَيَاتِي، مِمَّنْ أَرْتَعِبُ؟',
      psalmRef: 'مزمور ٢٧ : ١',
      patristicSaying:
          'كن مطمئناً جداً جداً، ولا تفكر في الأمر كثيراً، بل دع الأمر لمن بيده الأمر.',
      patristicAuthor: 'القديس البابا كيرلس السادس',
      personalPrayer:
          'يا ربي يسوع المسيح ملك السلام، أضع بين يديك كل قلقي وخوفي من الغد. أنت قلت تعالوا إليّ يا جميع المتعبين وأنا أريحكم؛ املأ قلبي بسلامك الفائق لكل عقل. آمين.',
    ),
    SpiritualMoodPrescription(
      id: 'sadness',
      label: 'حزن وضيق',
      icon: Icons.water_drop_outlined,
      verse:
          'قَرِيبٌ هُوَ الرَّبُّ مِنَ الْمُنْكَسِرِي الْقُلُوبِ، وَيُخَلِّصُ الْمُنْسَحِقِي الرُّوحِ.',
      verseRef: 'مزمور ٣٤ : ١٨',
      psalmExcerpt:
          'عِنْدَ كَثْرَةِ هُمُومِي فِي دَاخِلِي، تَعْزِيَاتُكَ تُلَذِّذُ نَفْسِي.',
      psalmRef: 'مزمور ٩٤ : ١٩',
      patristicSaying:
          'مسيرها تنتهي... لا توجد ضيقة دائمة تستمر مدى الحياة، وثق أن الله يحول كل ضيق إلى بركة.',
      patristicAuthor: 'قداسة البابا شنودة الثالث',
      personalPrayer:
          'أيها الرب الحنون معزي الحزانى، انظر إلى تعب قلبي وامسح بيدك المثقوبة كل دمعة وحزن، وهبني رجاءً حياً وفرحاً سماوياً لا ينزعه أحد مني. آمين.',
    ),
    SpiritualMoodPrescription(
      id: 'lukewarm',
      label: 'فتور روحي',
      icon: Icons.local_fire_department_outlined,
      verse: 'اِقْتَرِبُوا إِلَى اللهِ فَيَقْتَرِبَ إِلَيْكُمْ.',
      verseRef: 'يعقوب ٤ : ٨',
      psalmExcerpt:
          'قَلْباً نَقِيّاً اخْلُقْ فِيَّ يَا اللهُ، وَرُوحاً مُسْتَقِيماً جَدِّدْ فِي دَاخِلِي.',
      psalmRef: 'مزمور ٥١ : ١٠',
      patristicSaying:
          'كما أن السمك إذا خرج من الماء يموت، هكذا النفس إن ابتعدت عن الصلاة تفتر؛ ارفع يديك الآن وقل: يا رب أعنّي.',
      patristicAuthor: 'القديس الأنبا أنطونيوس الكبير',
      personalPrayer:
          'يا روح الله القدوس الناري، أشعل قلبي الفاتر بمحبتك من جديد، وانزع عني الكسل والتأجيل لأذوق حلاوة الوقوف أمامك كل يوم. آمين.',
    ),
    SpiritualMoodPrescription(
      id: 'confusion',
      label: 'حيرة وقرار',
      icon: Icons.explore_outlined,
      verse:
          'تَوَكَّلْ عَلَى الرَّبِّ بِكُلِّ قَلْبِكَ، وَعَلَى فَهْمِكَ لاَ تَعْتَمِدْ. فِي كُلِّ طُرُقِكَ اعْرِفْهُ، وَهُوَ يُقَوِّمُ سُبُلَكَ.',
      verseRef: 'أمثال ٣ : ٥ - ٦',
      psalmExcerpt:
          'عَرِّفْنِي يَا رَبُّ طُرُقَكَ، وَسُبُلَكَ عَلِّمْنِي. دَرِّبْنِي فِي حَقِّكَ وَعَلِّمْنِي.',
      psalmRef: 'مزمور ٢٥ : ٤ - ٥',
      patristicSaying:
          'حين تسلّم دفة السفينة لله بهدوء، يقودك بروحه القدوس إلى الميناء الأمين دون أن تضل.',
      patristicAuthor: 'القديس يوحنا ذهبي الفم',
      personalPrayer:
          'يا رب الحكمة والنور، أرشدني في قراري هذا؛ إن كان هذا الطريق منك فباركه وافتح أبوابه بسلام، وإن لم يكن حسب مشيئتك فأغلق بابه وعوضني خيراً. آمين.',
    ),
    SpiritualMoodPrescription(
      id: 'repentance',
      label: 'توبة ورجوع',
      icon: Icons.favorite_border_rounded,
      verse:
          'إِنِ اعْتَرَفْنَا بِخَطَايَانَا فَهُوَ أَمِينٌ وَعَادِلٌ، حَتَّى يَغْفِرَ لَنَا خَطَايَانَا وَيُطَهِّرَنَا مِنْ كُلِّ إِثْمٍ.',
      verseRef: '١ يوحنا ١ : ٩',
      psalmExcerpt:
          'ارْحَمْنِي يَا اللهُ كَعَظِيمِ رَحْمَتِكَ، وَمِثْلَ كَثْرَةِ رَأْفَتِكَ امْحُ مَآثِمِي.',
      psalmRef: 'مزمور ٥١ : ١',
      patristicSaying:
          'لا توجد خطية بلا مغفرة إلا التي بلا توبة؛ وكما أن كمشة رمل لا تقف أمام البحر، هكذا خطايانا أمام رحمة الله.',
      patristicAuthor: 'القديس الأنبا موسى القوي ومارإسحق السرياني',
      personalPrayer:
          'يا مخلصي الصالح الذي فتح ذراعيه على الصليب لكي يقبل الخطاة، اقبلني اليوم كالابن الضال، واغسلني بدمك الثمين وهبني بداية جديدة طاهرة. آمين.',
    ),
    SpiritualMoodPrescription(
      id: 'gratitude',
      label: 'فرح وشكر',
      icon: Icons.wb_sunny_outlined,
      verse: 'بَارِكِي يَا نَفْسِي الرَّبَّ، وَلاَ تَنْسَيْ كُلَّ حَسَنَاتِهِ.',
      verseRef: 'مزمور ١٠٣ : ٢',
      psalmExcerpt:
          'هذَا هُوَ الْيَوْمُ الَّذِي صَنَعَهُ الرَّبُّ، نَبْتَهِجُ وَنَفْرَحُ فِيهِ.',
      psalmRef: 'مزمور ١١٨ : ٢٤',
      patristicSaying:
          'المجد لله على كل حال! القلب الشاكر يجذب نعم الله ويزيد البركة أضعافاً.',
      patristicAuthor: 'القديس يوحنا ذهبي الفم',
      personalPrayer:
          'فلنشكر صانع الخيرات الرحوم الله، لأنك سترتنا وأعنتنا وحفظتنا وقبلتنا إليك وأشفقت علينا وعضدتنا وأتيت بنا إلى هذه الساعة. لك المجد إلى الأبد. آمين.',
    ),
    SpiritualMoodPrescription(
      id: 'anger',
      label: 'غضب وانفعال',
      icon: Icons.self_improvement_rounded,
      verse:
          'اَلْجَوَابُ اللَّيِّنُ يَصْرِفُ الْغَضَبَ، وَالْكَلاَمُ الْمُوجِعُ يُهَيِّجُ السَّخَطَ.',
      verseRef: 'أمثال ١٥ : ١',
      psalmExcerpt:
          'ضَعْ يَا رَبُّ حَافِظاً لِفَمِي. احْفَظْ بَابَ شَفَتَيَّ.',
      psalmRef: 'مزمور ١٤١ : ٣',
      patristicSaying:
          'الغضب يفقد الإنسان سلامه ورؤيته الصافية؛ اصمت دقيقة وصلِّ «يا رب يسوع ارحمني» فتنطفئ نار الانفعال فوراً.',
      patristicAuthor: 'القديس الأنبا موسى القوي',
      personalPrayer:
          'يا ربي يسوع الوديع والمتواضع القلب، هدّئ ثورة نفسي واحفظ لساني من كل كلمة جارحة، وهبني حلمك ووداعتك في التعامل مع كل أحد. آمين.',
    ),
    SpiritualMoodPrescription(
      id: 'loneliness',
      label: 'وحدة وعزلة',
      icon: Icons.nights_stay_outlined,
      verse:
          'وَهَا أَنَا مَعَكُمْ كُلَّ الأَيَّامِ إِلَى انْقِضَاءِ الدَّهْرِ.',
      verseRef: 'متى ٢٨ : ٢٠',
      psalmExcerpt:
          'إِنَّ أَبِي وَأُمِّي قَدْ تَرَكَانِي وَالرَّبُّ يَضُمُّنِي.',
      psalmRef: 'مزمور ٢٧ : ١٠',
      patristicSaying:
          'لا يشعر بالوحدة قط من اتخذ المسيح صديقاً حقيقياً يحادثه في كل وقت؛ فالله أقرب إليك من أنفاسك.',
      patristicAuthor: 'القديس أوغسطينوس',
      personalPrayer:
          'يا صديقي الأوفى والأقرب إلى قلبي، حين أشعر بالوحدة املأ غرفتي وقلبي بحضورك الدافئ، وذكّرني أنني لست وحدي أبداً ما دمت معي. آمين.',
    ),
    SpiritualMoodPrescription(
      id: 'sickness',
      label: 'مرض وتعب جسدي',
      icon: Icons.healing_outlined,
      verse:
          'تَكْفِيكَ نِعْمَتِي، لأَنَّ قُوَّتِي فِي الضَّعْفِ تُكْمَلُ.',
      verseRef: '٢ كورنثوس ١٢ : ٩',
      psalmExcerpt:
          'الرَّبُّ يَعْضُدُهُ وَهُوَ عَلَى فِرَاشِ الضُّعْفِ. مَهَّدْتَ مَضْجَعَهُ كُلَّهُ فِي مَرَضِهِ.',
      psalmRef: 'مزمور ٤١ : ٣',
      patristicSaying:
          'الله لا يسمح بمرض إلا ومعه تعزية مضاعفة وإكليل صبر وشكر؛ ثق أن الطبيب الحقيقي السماوي واقف بجوار سريرك.',
      patristicAuthor: 'القديس القمص فلتاؤس السرياني',
      personalPrayer:
          'يا طبيب النفوس والأجساد، المس جسدي المتعب بيدك الشافية، وهبني قوة وصبر وشكر، وبارك كل دواء وعلاج لمجد اسمك القدوس. آمين.',
    ),
    SpiritualMoodPrescription(
      id: 'exams',
      label: 'امتحانات ودراسة',
      icon: Icons.school_outlined,
      verse:
          'أَسْتَطِيعُ كُلَّ شَيْءٍ فِي الْمَسِيحِ الَّذِي يُقَوِّينِي.',
      verseRef: 'فيلبي ٤ : ١٣',
      psalmExcerpt:
          'إِلَهُ السَّمَاءِ يُعْطِينَا النَّجَاحَ، وَنَحْنُ عَبِيدُهُ نَقُومُ وَنَبْنِي.',
      psalmRef: 'نحميا ٢ : ٢٠',
      patristicSaying:
          'اجتهد بأمانة واذكر ربنا قبل المذاكرة وفي اللجنة، وثق أن الرب يبارك تعبك ويهبك هدوء الذهن والتركيز.',
      patristicAuthor: 'قداسة البابا شنودة الثالث',
      personalPrayer:
          'يا رب الحكمة والفهم، بارك وقت مذاكرتي وأنر ذهني وقوِّ ذاكرتي، وانزع عني كل توتر أو خوف من الامتحان، واعطني نجاحاً يمجد اسمك. آمين.',
    ),
    SpiritualMoodPrescription(
      id: 'work_stress',
      label: 'ضغط شغل ورزق',
      icon: Icons.work_outline_rounded,
      verse:
          'تَعَالَوْا إِلَيَّ يَا جَمِيعَ الْمُتْعَبِينَ وَالثَّقِيلِي الأَحْمَالِ، وَأَنَا أُرِيحُكُمْ.',
      verseRef: 'متى ١١ : ٢٨',
      psalmExcerpt:
          'سَلِّمْ لِلرَّبِّ طَرِيقَكَ وَاتَّكِلْ عَلَيْهِ وَهُوَ يُجْرِي.',
      psalmRef: 'مزمور ٣٧ : ٥',
      patristicSaying:
          'اعمل ما عليك بأمانة واترك باب الرزق والتدبير لمن يطعم طيور السماء ولا ينسى أحداً من أولاده.',
      patristicAuthor: 'القديس البابا كيرلس السادس',
      personalPrayer:
          'يا رب السماء والأرض، بارك عملي وتعب يديّ، وارفع عني ضغط الأعباء وافتح لي أبواب البركة والرزق الحلال بسلام وطمأنينة. آمين.',
    ),
    SpiritualMoodPrescription(
      id: 'family_conflict',
      label: 'خلاف أسري وصفح',
      icon: Icons.handshake_outlined,
      verse:
          'كُونُوا لُطَفَاءَ بَعْضُكُمْ نَحْوَ بَعْضٍ، شَفُوقِينَ مُتَسَامِحِينَ كَمَا سَامَحَكُمُ اللهُ أَيْضاً فِي الْمَسِيحِ.',
      verseRef: 'أفسس ٤ : ٣٢',
      psalmExcerpt:
          'هُوَذَا مَا أَحْسَنَ وَمَا أَجْمَلَ أَنْ يَسْكُنَ الإِخْوَةُ مَعاً!',
      psalmRef: 'مزمور ١٣٣ : ١',
      patristicSaying:
          'طوبى لصانعي السلام! التنازل بالمحبة داخل البيت ليس ضعفاً، بل هو أعظم قوة تحفظ الأسرة وتطرد الشيطان.',
      patristicAuthor: 'الأم الفاضلة تماف إيريني',
      personalPrayer:
          'يا ملك السلام، ادخل بيتنا واجمع قلوبنا بالمحبة والتفاهم، واعطني قلباً كبيراً يبادر بالصفح واللطف ليبقى بيتنا كنيسة صغيرة لك. آمين.',
    ),
    SpiritualMoodPrescription(
      id: 'grief',
      label: 'فقدان وتعزية',
      icon: Icons.spa_outlined,
      verse:
          'أَنَا هُوَ الْقِيَامَةُ وَالْحَيَاةُ. مَنْ آمَنَ بِي وَلَوْ مَاتَ فَسَيَحْيَا.',
      verseRef: 'يوحنا ١١ : ٢٥',
      psalmExcerpt:
          'أَيْضاً إِذَا سِرْتُ فِي وَادِي ظِلِّ الْمَوْتِ لاَ أَخَافُ شَرّاً، لأَنَّكَ أَنْتَ مَعِي.',
      psalmRef: 'مزمور ٢٣ : ٤',
      patristicSaying:
          'أحباؤنا لم ينتهوا بل سبقونا إلى بيت الآب السماوي؛ ليس موت لعبيدك بل هو انتقال إلى حياة أبدية مملوءة نوراً.',
      patristicAuthor: 'القديس أثناسيوس الرسولي',
      personalPrayer:
          'يا رب الأرواح ورب كل جسد، نيّح نفوس أحبائنا في فردوس النعيم، واسكب تعزيتك السماوية الفائقة على قلوبنا المجروحة برجاء اللقاء في الملكوت. آمين.',
    ),
    SpiritualMoodPrescription(
      id: 'temptation',
      label: 'حرب فكرية وتجربة',
      icon: Icons.security_outlined,
      verse:
          'لكِنَّ اللهَ أَمِينٌ، الَّذِي لاَ يَدَعُكُمْ تُجَرَّبُونَ فَوْقَ مَا تَسْتَطِيعُونَ، بَلْ سَيَجْعَلُ مَعَ التَّجْرِبَةِ أَيْضاً الْمَنْفَذَ.',
      verseRef: '١ كورنثوس ١٠ : ١٣',
      psalmExcerpt:
          'اَلرَّبُّ لِي فَلاَ أَخَافُ. مَاذَا يَصْنَعُ بِي الإِنْسَانُ؟',
      psalmRef: 'مزمور ١١٨ : ٦',
      patristicSaying:
          'لا تتفاوض مع الفكر الشرير؛ اقطعه فوراً باسم يسوع المسيح وعلامة الصليب، فاسم يسوع يحرق كل سهام العدو.',
      patristicAuthor: 'القديس الأنبا أنطونيوس الكبير',
      personalPrayer:
          'يا ربي يسوع المسيح، قوّني في لحظة الضعف واحفظ أفكاري وحواسي نقية لك، وامنحني منفذ النصرة بقوة صليبك المحيي. آمين.',
    ),
  ];

  @override
  State<SpiritualPrescriptionView> createState() =>
      _SpiritualPrescriptionViewState();
}

class _SpiritualPrescriptionViewState extends State<SpiritualPrescriptionView> {
  final SpeechPronunciationService _speech = SpeechPronunciationService();
  late int _selectedIdx;

  @override
  void initState() {
    super.initState();
    _selectedIdx = widget.initialMoodIndex.clamp(
      0,
      SpiritualPrescriptionView.prescriptions.length - 1,
    );
  }

  @override
  void dispose() {
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final item = SpiritualPrescriptionView.prescriptions[_selectedIdx];

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.background,
        elevation: 0,
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Hero(
              tag: 'hero_retreat_icon',
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.gold.withValues(alpha: 0.14),
                  border: Border.all(color: p.gold.withValues(alpha: 0.35)),
                ),
                child: Icon(Icons.schedule_rounded, size: 16, color: p.gold),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'خلوة هادئة لقلبك',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.amiri(
                  fontWeight: FontWeight.w700,
                  fontSize: 22,
                  color: p.ink,
                ),
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: List.generate(
                SpiritualPrescriptionView.prescriptions.length, (i) {
              final mood = SpiritualPrescriptionView.prescriptions[i];
              final sel = i == _selectedIdx;
              return ChoiceChip(
                avatar: Icon(
                  mood.icon,
                  size: 15,
                  color: sel ? p.onAccent : p.accent,
                ),
                label: Text(
                  mood.label,
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: sel ? p.onAccent : p.ink,
                  ),
                ),
                selected: sel,
                selectedColor: p.accent,
                backgroundColor: p.surfaceElevated,
                showCheckmark: false,
                side: BorderSide(color: sel ? p.accent : p.border),
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  _speech.stop();
                  setState(() => _selectedIdx = i);
                },
              );
            }),
          ),
          const SizedBox(height: 18),
          _buildSectionCard(
            p: p,
            icon: Icons.auto_stories_rounded,
            badge: '١. وعد الله لك الآن (${item.verseRef})',
            body: '«${item.verse}»',
            isScripture: true,
          ),
          const SizedBox(height: 12),
          _buildSectionCard(
            p: p,
            icon: Icons.music_note_rounded,
            badge: '٢. صرخة المزمور (${item.psalmRef})',
            body: '«${item.psalmExcerpt}»',
            isScripture: true,
          ),
          const SizedBox(height: 12),
          _buildSectionCard(
            p: p,
            icon: Icons.format_quote_rounded,
            badge: '٣. إرشاد الآباء (${item.patristicAuthor})',
            body: '«${item.patristicSaying}»',
            isScripture: false,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: p.surfaceElevated,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.accent.withValues(alpha: 0.45)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CopticCross(size: 18, color: p.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '٤. صلاتك الشخصية الآن',
                        style: GoogleFonts.cairo(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: p.accent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  item.personalPrayer,
                  style: GoogleFonts.amiri(
                    fontSize: 19.5,
                    height: 1.75,
                    color: p.ink,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ValueListenableBuilder<bool>(
                        valueListenable: _speech.isSpeakingNotifier,
                        builder: (context, speaking, _) {
                          return ElevatedButton.icon(
                            onPressed: () {
                              if (speaking) {
                                _speech.stop();
                              } else {
                                final fullAudio =
                                    'وعد الله لك: ${item.verse}. من المزمور: ${item.psalmExcerpt}. يقول ${item.patristicAuthor}: ${item.patristicSaying}. صلاتك الآن: ${item.personalPrayer}';
                                _speech.speakText(fullAudio,
                                    label: 'خلوة ${item.label}');
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: speaking ? p.crimson : p.accent,
                              foregroundColor:
                                  speaking ? Colors.white : p.onAccent,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: Icon(
                                speaking
                                    ? Icons.stop_rounded
                                    : Icons.volume_up_rounded,
                                size: 18),
                            label: Text(
                              speaking ? 'إيقاف الصوت' : 'استماع للخلوة',
                              style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.w700, fontSize: 12.5),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          BlessingPosterStudioSheet.show(
                            context,
                            title: 'رسالة تعزية ورجاء (${item.label})',
                            bodyText: item.verse,
                            reference: item.verseRef,
                            footerPrayer: item.personalPrayer,
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: p.accent,
                          side: BorderSide(color: p.accent),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: Icon(Icons.photo_camera_back_rounded,
                            size: 18, color: p.accent),
                        label: Text(
                          'مشاركة كبطاقة',
                          style: GoogleFonts.cairo(
                              fontWeight: FontWeight.w700, fontSize: 12.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required AppPalette p,
    required IconData icon,
    required String badge,
    required String body,
    required bool isScripture,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: p.accent, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  badge,
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: p.accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: isScripture
                ? GoogleFonts.amiri(fontSize: 19, height: 1.75, color: p.ink)
                : GoogleFonts.cairo(fontSize: 14, height: 1.65, color: p.ink),
          ),
        ],
      ),
    );
  }
}
