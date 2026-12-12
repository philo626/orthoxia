import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sacred_section_banner.dart';

class CopticLetterInfo {
  final String symbol;
  final String name;
  final String sound;
  final String rule;
  final String exampleCoptic;
  final String exampleArabized;
  final String exampleMeaning;

  const CopticLetterInfo({
    required this.symbol,
    required this.name,
    required this.sound,
    required this.rule,
    required this.exampleCoptic,
    required this.exampleArabized,
    required this.exampleMeaning,
  });
}

class CopticFlashcardItem {
  final String coptic;
  final String arabized;
  final String meaning;
  final String liturgicalUsage;

  const CopticFlashcardItem({
    required this.coptic,
    required this.arabized,
    required this.meaning,
    required this.liturgicalUsage,
  });
}

/// Handcrafted Coptic Language Academy («أكاديمية اللغة القبطية»):
/// - Pure written Bahairi Coptic alphabet rules (32 letters) with exact Arabized examples
/// - ZERO synthesized TTS audio (prevents mispronunciation confusion!)
/// - Adaptive Warm Parchment / Charcoal editorial design with illuminated manuscript header
class CopticAcademyView extends StatefulWidget {
  const CopticAcademyView({super.key});

  static const List<CopticLetterInfo> alphabet = [
    CopticLetterInfo(symbol: 'Ⲁ ⲁ', name: 'ألفا', sound: 'آ / ا', rule: 'حرف متحرك للفتح يُنطق دائماً مثل الألف الممدودة المفتوحة (ا).', exampleCoptic: 'Ⲁⲅⲁⲡⲏ', exampleArabized: 'أغابي', exampleMeaning: 'محبة'),
    CopticLetterInfo(symbol: 'Ⲃ ⲃ', name: 'ڤيتا', sound: 'ڤ (V) / ب', rule: 'يُنطق (ڤ = V) إذا جاء بعده حرف متحرك، ويُنطق (ب) إذا جاء في آخر الكلمة أو بعده حرف ساكن أو في الأسماء الأعلام.', exampleCoptic: 'Ⲃⲏⲑⲗⲉⲉⲙ', exampleArabized: 'ڤيثلئيم', exampleMeaning: 'بيت لحم'),
    CopticLetterInfo(symbol: 'Ⲅ ⲅ', name: 'غاما', sound: 'ج / ن / غ', rule: 'يُنطق (ج معطّشة) قبل حروف الكسر (ⲉ, ⲏ, ⲓ, ⲩ)، و(ن) قبل الحروف الحلقية (ⲅ, ⲕ, ⲝ, ⲭ) مثل «أنجيلوس»، و(غ) فيما عدا ذلك.', exampleCoptic: 'Ⲁ̀ⲅⲓⲟⲥ', exampleArabized: 'آجيوس', exampleMeaning: 'قدوس'),
    CopticLetterInfo(symbol: 'Ⲇ ⲇ', name: 'ذلتا', sound: 'د / ذ', rule: 'يُنطق (د) في الأسماء الأعلام (مثل داڤيد ودانيال)، ويُنطق (ذ) في سائر الكلمات اليونانية مثل «ذوكصا».', exampleCoptic: 'Ⲇⲁⲩⲓⲇ', exampleArabized: 'داڤيد', exampleMeaning: 'داود'),
    CopticLetterInfo(symbol: 'Ⲉ ⲉ', name: 'إي', sound: 'إِ / ي خفيفة', rule: 'حرف متحرك للكسر الخفيف مثل (إِ) في أول الكلمة أو ياء قصيرة مائلة للفتح.', exampleCoptic: 'Ⲉ̀ⲕⲕⲗⲏⲥⲓⲁ̀', exampleArabized: 'إكليسيا', exampleMeaning: 'كنيسة'),
    CopticLetterInfo(symbol: 'Ⲋ ⲋ', name: 'سو', sound: 'رقم ٦', rule: 'لا يدخل في هجاء الكلمات بل يُستخدم كرقم (٦) في حساب الأبجدية القبطية والتقويم القبطي وأرباع التسبحة.', exampleCoptic: 'ⲋ̅', exampleArabized: 'سو', exampleMeaning: 'العدد ستة (٦)'),
    CopticLetterInfo(symbol: 'Ⲍ ⲍ', name: 'زيتا', sound: 'ز', rule: 'يُنطق دائماً مثل حرف الزاي (ز).', exampleCoptic: 'Ⲍⲱⲏ', exampleArabized: 'زؤي', exampleMeaning: 'حياة'),
    CopticLetterInfo(symbol: 'Ⲏ ⲏ', name: 'إيتا', sound: 'إي طويلة', rule: 'حرف متحرك للكسر الطويل الممدود (ياء مد: إي).', exampleCoptic: 'Ⲏⲗⲓⲁⲥ', exampleArabized: 'إيلياس', exampleMeaning: 'إيليا النبي'),
    CopticLetterInfo(symbol: 'Ⲑ ⲑ', name: 'ثيتا', sound: 'ت / ث', rule: 'يُنطق (ت) إذا سبقه حرف (ⲥ أو ϣ) مثل «إسطاثيتى»، ويُنطق (ث) فيما عدا ذلك.', exampleCoptic: 'Ⲑⲉⲟ̀ⲧⲟⲕⲟⲥ', exampleArabized: 'ثيؤطوكوس', exampleMeaning: 'والدة الإله'),
    CopticLetterInfo(symbol: 'Ⲓ ⲓ', name: 'يوتا', sound: 'ي / إِ', rule: 'حرف متحرك للكسر المتوسط أو ياء خفيفة.', exampleCoptic: 'Ⲓⲏⲥⲟⲩⲥ', exampleArabized: 'إيسوس', exampleMeaning: 'يسوع'),
    CopticLetterInfo(symbol: 'Ⲕ ⲕ', name: 'كابا', sound: 'ك', rule: 'يُنطق دائماً مثل حرف الكاف (ك).', exampleCoptic: 'Ⲕⲩⲣⲓⲉ̀', exampleArabized: 'كيريى', exampleMeaning: 'يا رب'),
    CopticLetterInfo(symbol: 'Ⲗ ⲗ', name: 'لاڤلا', sound: 'ل', rule: 'يُنطق دائماً مثل حرف اللام (ل).', exampleCoptic: 'Ⲗⲁⲟⲥ', exampleArabized: 'لاؤس', exampleMeaning: 'شعب'),
    CopticLetterInfo(symbol: 'Ⲙ ⲙ', name: 'مي', sound: 'م', rule: 'يُنطق دائماً مثل حرف الميم (م).', exampleCoptic: 'Ⲙⲁⲣⲓⲁ̀', exampleArabized: 'ماريا', exampleMeaning: 'مريم'),
    CopticLetterInfo(symbol: 'Ⲛ ⲛ', name: 'ني', sound: 'ن', rule: 'يُنطق دائماً مثل حرف النون (ن).', exampleCoptic: 'Ⲛⲟⲩϯ', exampleArabized: 'نوتي', exampleMeaning: 'الله'),
    CopticLetterInfo(symbol: 'Ⲝ ⲝ', name: 'إكسي', sound: 'كس', rule: 'حرف مزدوج يُنطق (ك + س) معاً في الكلمات اليونانية.', exampleCoptic: 'Ⲇⲟⲝⲁ', exampleArabized: 'ذوكصا', exampleMeaning: 'مجد'),
    CopticLetterInfo(symbol: 'Ⲟ ⲟ', name: 'أوميكرون', sound: 'أُ قصيرة', rule: 'حرف متحرك للضم القصير (أُ)، وإذا تبعه (ⲩ) كوّنا المقطع المركّب (ⲟⲩ = أو طويلة).', exampleCoptic: 'Ⲕⲟⲥⲙⲟⲥ', exampleArabized: 'كوزموس', exampleMeaning: 'العالم'),
    CopticLetterInfo(symbol: 'Ⲡ ⲡ', name: 'بي', sound: 'ب ثقيلة (P)', rule: 'يُنطق دائماً مثل حرف الباء الثقيلة (P).', exampleCoptic: 'Ⲡⲁⲧⲏⲣ', exampleArabized: 'باتير', exampleMeaning: 'آب'),
    CopticLetterInfo(symbol: 'Ⲣ ⲣ', name: 'رو', sound: 'ر', rule: 'يُنطق دائماً مثل حرف الراء (ر).', exampleCoptic: 'Ⲣⲁϣⲓ', exampleArabized: 'راشي', exampleMeaning: 'فرح'),
    CopticLetterInfo(symbol: 'Ⲥ ⲥ', name: 'سيما', sound: 'س / ز', rule: 'يُنطق (ز) في الكلمات اليونانية إذا جاء بعده حرف (ⲙ) مثل «كوزموس» و«أجيازموس»، ويُنطق (س) فيما عدا ذلك.', exampleCoptic: 'Ⲥⲱⲧⲏⲣ', exampleArabized: 'سوتير', exampleMeaning: 'مخلص'),
    CopticLetterInfo(symbol: 'Ⲧ ⲧ', name: 'تاڤ', sound: 'ت / د / ط', rule: 'يُنطق (د) بعد حرف (ⲛ) في الكلمات اليونانية فقط مثل «باندوكراتور»، و(ت) أو (ط) مفخمة فيما عدا ذلك.', exampleCoptic: 'Ⲧ̀ⲣⲓⲁⲥ', exampleArabized: 'إترياس', exampleMeaning: 'الثالوث'),
    CopticLetterInfo(symbol: 'Ⲩ ⲩ', name: 'إبسلون', sound: 'ڤ / أو / ي', rule: 'يُنطق (ڤ = V) بعد (ⲁ, ⲉ) مثل «إيڤانجيليون»، ويُنطق (أو) مضمومة بعد (ⲟ) مثل «أورو»، ويُنطق (ي) فيما عدا ذلك.', exampleCoptic: 'Ⲉⲩⲁⲅⲅⲉⲗⲓⲟⲛ', exampleArabized: 'إيڤانجيليون', exampleMeaning: 'الإنجيل (البشارة)'),
    CopticLetterInfo(symbol: 'Ⲫ ⲫ', name: 'في', sound: 'ف', rule: 'يُنطق دائماً مثل حرف الفاء (ف).', exampleCoptic: 'Ⲫ̀ⲛⲟⲩϯ', exampleArabized: 'إفنوتي', exampleMeaning: 'الله'),
    CopticLetterInfo(symbol: 'Ⲭ ⲭ', name: 'كي', sound: 'ك / ش / خ', rule: 'يُنطق (ك) في الكلمات القبطية الأصيلة مثل «خو/كو»، وفي الكلمات اليونانية يُنطق (ش) قبل حروف الكسر مثل «شيرى» و(خ) قبل غيرها مثل «إخريستوس».', exampleCoptic: 'Ⲡⲓⲭ̀ⲣⲓⲥⲧⲟⲥ', exampleArabized: 'بي إخريستوس', exampleMeaning: 'المسيح'),
    CopticLetterInfo(symbol: 'Ⲯ ⲯ', name: 'إبسي', sound: 'بس', rule: 'حرف مزدوج يُنطق (ب + س) معاً.', exampleCoptic: 'Ⲯⲁⲗⲙⲟⲥ', exampleArabized: 'إبصالموس', exampleMeaning: 'مزمور'),
    CopticLetterInfo(symbol: 'Ⲱ ⲱ', name: 'أوميجا', sound: 'أو طويلة', rule: 'حرف متحرك للضم الطويل الممدود (واو مد: أو).', exampleCoptic: 'Ⲱ̀ⲥⲁⲛⲛⲁ', exampleArabized: 'أوصنا', exampleMeaning: 'خلصنا (أوصنا)'),
    CopticLetterInfo(symbol: 'Ϣ ϣ', name: 'شاي', sound: 'ش', rule: 'حرف قبطي أصيل من الديموطيقية يُنطق دائماً (ش).', exampleCoptic: 'Ϣⲏⲣⲓ', exampleArabized: 'شيري', exampleMeaning: 'ابن'),
    CopticLetterInfo(symbol: 'Ϥ ϥ', name: 'فاي', sound: 'ف', rule: 'حرف قبطي أصيل من الديموطيقية يُنطق دائماً (ف) ويُستخدم كثيراً كضمير غائب مذكر.', exampleCoptic: 'Ϥⲁⲓ', exampleArabized: 'فاي', exampleMeaning: 'يرفع / يحمل'),
    CopticLetterInfo(symbol: 'Ϧ ϧ', name: 'خاي', sound: 'خ', rule: 'حرف قبطي أصيل من الديموطيقية يُنطق دائماً مثل الخاء العربية (خ).', exampleCoptic: 'Ϧⲉⲛ', exampleArabized: 'خين', exampleMeaning: 'في / بـ'),
    CopticLetterInfo(symbol: 'Ϩ ϩ', name: 'هوري', sound: 'هـ', rule: 'حرف قبطي أصيل من الديموطيقية يُنطق دائماً مثل الهاء (هـ).', exampleCoptic: 'Ϩⲓⲣⲏⲛⲏ', exampleArabized: 'هيريني', exampleMeaning: 'سلام'),
    CopticLetterInfo(symbol: 'Ϫ ϫ', name: 'جنجا', sound: 'ج معطّشة / ج قاهرية', rule: 'حرف قبطي أصيل يُنطق (ج معطّشة فصحى) قبل حروف الكسر (ⲉ, ⲏ, ⲓ, ⲩ) مثل «جى = Ϫⲉ»، ويُنطق (ج قاهرية صلبة) قبل غيرها مثل «جوم = قوة».', exampleCoptic: 'Ϫⲟⲙ', exampleArabized: 'جوم', exampleMeaning: 'قوة'),
    CopticLetterInfo(symbol: 'Ϭ ϭ', name: 'تشيما', sound: 'تش / ش', rule: 'حرف قبطي أصيل يُنطق (تش) مثل «إتشرومبي = حمامة»، ويُسمع في التقليد الكنسي الحديث (ش) في «Ⲡ̀ϭⲟⲓⲥ = إبشويس».', exampleCoptic: 'Ϭ̀ⲣⲟⲙⲡⲓ', exampleArabized: 'إتشرومبي', exampleMeaning: 'حمامة'),
    CopticLetterInfo(symbol: 'Ϯ ϯ', name: 'تي', sound: 'تي', rule: 'حرف قبطي أصيل يمثل مقطعاً كاملاً (ت + ي = تي)، ويعني «يعطي» أو أداة تعريف للمفرد المؤنث.', exampleCoptic: 'Ϯϣⲟⲩⲣⲏ', exampleArabized: 'تي شوري', exampleMeaning: 'المجمرة'),
  ];

  static const List<CopticFlashcardItem> flashcards = [
    CopticFlashcardItem(coptic: 'Ⲫ̀ⲛⲟⲩϯ', arabized: 'إفنوتي', meaning: 'الله', liturgicalUsage: 'تتكرر في صلاة الشكر وأرباع الناقوس'),
    CopticFlashcardItem(coptic: 'Ⲡ̀ϭⲟⲓⲥ', arabized: 'إبشويس', meaning: 'الرب / السيد', liturgicalUsage: 'تتكرر في المزامير والأواشي (آري إفميفئي إبشويس)'),
    CopticFlashcardItem(coptic: 'Ⲡⲓⲭ̀ⲣⲓⲥⲧⲟⲥ', arabized: 'بي إخريستوس', meaning: 'المسيح', liturgicalUsage: 'إخرستوس آنستي (المسيح قام)'),
    CopticFlashcardItem(coptic: 'Ϣ̀ⲗⲏⲗ', arabized: 'إشليل', meaning: 'صلِّ / للصلاة', liturgicalUsage: 'نداء الكاهن قبل كل أوشية وصلاة في القداس'),
    CopticFlashcardItem(coptic: 'Ⲓⲣⲏⲛⲏ ⲡⲁⲥⲓ', arabized: 'إيريني باسي', meaning: 'السلام لجميعكم', liturgicalUsage: 'بركة السلام التي يمنحها الكاهن للشعب'),
    CopticFlashcardItem(coptic: 'Ⲕⲉ ⲧⲱ ⲡ̀ⲛⲉⲩⲙⲁⲧⲓ ⲥⲟⲩ', arabized: 'كي طو إبنيفماتي سو', meaning: 'ولروحك أيضاً', liturgicalUsage: 'مرد الشعب على الكاهن بعد إيريني باسي'),
    CopticFlashcardItem(coptic: 'Ⲙⲁⲣⲉⲛϣⲉⲡϩ̀ⲙⲟⲧ', arabized: 'مارين شيب إهموت', meaning: 'فلنشكر', liturgicalUsage: 'بداية صلاة الشكر في القداس ورفع البخور'),
    CopticFlashcardItem(coptic: 'Ⲧⲉⲛⲟⲩⲱϣⲧ', arabized: 'تين أوأوشت', meaning: 'نسجد', liturgicalUsage: 'لحن البركة (نسجد لآب النور) وأرباع الناقوس'),
    CopticFlashcardItem(coptic: 'Ⲁ̀ⲅⲓⲟⲥ ⲟ̀ Ⲑⲉⲟⲥ', arabized: 'أجيوس أو ثيؤس', meaning: 'قدوس الله', liturgicalUsage: 'لحن الثلاث تقديسات قبل أوشية الإنجيل'),
    CopticFlashcardItem(coptic: 'Ⲕⲩⲣⲓⲉ ⲉ̀ⲗⲉⲏ̀ⲥⲟⲛ', arabized: 'كيرياليسون', meaning: 'يا رب ارحم', liturgicalUsage: 'أشهر مرد في الكنيسة القبطية في كل الصلوات'),
    CopticFlashcardItem(coptic: 'Ⲡ̀ⲟⲩⲣⲟ', arabized: 'إبؤرو', meaning: 'يا ملك (السلام)', liturgicalUsage: 'لحن إبؤرو الفرايحي ومردات الأعياد'),
    CopticFlashcardItem(coptic: 'Ⲭⲉⲣⲉ Ⲙⲁⲣⲓⲁ', arabized: 'شيري ماريا', meaning: 'السلام لكِ يا مريم', liturgicalUsage: 'الهيتينيات وتسبحة كيهك والثيؤطوكيات'),
    CopticFlashcardItem(coptic: 'Ⲑⲉⲟ̀ⲧⲟⲕⲟⲥ', arabized: 'ثيؤطوكوس', meaning: 'والدة الإله', liturgicalUsage: 'لقب السيدة العذراء مريم العقيدي'),
    CopticFlashcardItem(coptic: 'Ⲉ̀ⲕⲕⲗⲏⲥⲓⲁ', arabized: 'إكليسيا', meaning: 'الكنيسة', liturgicalUsage: 'أوشية سلام الكنيسة الواحدة الوحيدة المقدسة'),
    CopticFlashcardItem(coptic: 'Ⲥ̀ⲙⲟⲩ ⲉ̀ⲣⲟϥ', arabized: 'إسمو إيروف', meaning: 'سبحوه / باركوه', liturgicalUsage: 'الهوس الثالث والمزمور ١٥٠ في التوزيع'),
    CopticFlashcardItem(coptic: 'Ⲁ̀ⲝⲓⲟⲥ', arabized: 'أكسيوس', meaning: 'مستحق', liturgicalUsage: 'تُرتل للآباء البطاركة والأساقفة والقديسين'),
    CopticFlashcardItem(coptic: 'Ⲁⲅⲁⲡⲏ', arabized: 'أغابي', meaning: 'محبة', liturgicalUsage: 'المحبة الإلهية والاجتماع الكنسي (مائدة الأغابي)'),
    CopticFlashcardItem(coptic: 'Ⲉⲩⲭⲁⲣⲓⲥⲧⲓⲁ', arabized: 'إفخارستيا', meaning: 'شكر / التناول المقدس', liturgicalUsage: 'سر الشكر الأقدس (جسد ودم الرب)'),
    CopticFlashcardItem(coptic: 'Ⲓⲏⲥⲟⲩⲥ Ⲡⲓⲭ̀ⲣⲓⲥⲧⲟⲥ', arabized: 'إيسوس بي إخريستوس', meaning: 'يسوع المسيح', liturgicalUsage: 'صلاة يسوع وقلب كل التسابيح والألحان'),
    CopticFlashcardItem(coptic: 'Ⲡ̀ⲛⲉⲩⲙⲁ Ⲉⲑⲟⲩⲁⲃ', arabized: 'إبنيفما إثؤواب', meaning: 'الروح القدس', liturgicalUsage: 'تُقال عند الرشم: «خين إفران إم إف يوت نيم إبشيري نيم بي إبنيفما إثؤواب»'),
    CopticFlashcardItem(coptic: 'Ⲫ̀ⲓⲱⲧ', arabized: 'إفيوت', meaning: 'الآب', liturgicalUsage: 'البسملة القبطية وقانون الإيمان'),
    CopticFlashcardItem(coptic: 'Ⲡ̀ϣⲏⲣⲓ', arabized: 'إبشيري', meaning: 'الابن', liturgicalUsage: 'الابن الوحيد الجنس ربنا يسوع المسيح'),
    CopticFlashcardItem(coptic: 'Ⲉ̀ⲑⲟⲩⲁⲃ', arabized: 'إثؤواب', meaning: 'قدوس / مقدس', liturgicalUsage: 'تتكرر في «بي إبنيڤما إثؤواب» (الروح القدس) و«ثي إثؤواب ماريا» (القديسة مريم)'),
    CopticFlashcardItem(coptic: 'Ⲛⲁⲓ ⲛⲁⲛ', arabized: 'ناي نان', meaning: 'ارحمنا', liturgicalUsage: 'يا رب ارحمنا (إبشويس ناي نان / إفنوتي ناي نان)'),
    CopticFlashcardItem(coptic: 'Ⲁ̀ⲙⲏⲛ', arabized: 'آمين', meaning: 'حقاً / ليكن كذلك', liturgicalUsage: 'ختام كل صلاة وأوشية في الكنيسة'),
    CopticFlashcardItem(coptic: 'Ⲁ̀ⲗⲗⲏⲗⲟⲩⲓⲁ', arabized: 'الليلويا', meaning: 'سبحوا الله', liturgicalUsage: 'تسبحة الفرح في التقدمة والمزامير والتوزيع'),
    CopticFlashcardItem(coptic: 'Ⲭ̀ⲣⲓⲥⲧⲟⲥ ⲁ̀ⲛⲉⲥⲧⲏ', arabized: 'إخريستوس آنستي', meaning: 'المسيح قام', liturgicalUsage: 'تحية عيد القيامة طوال الخماسين المقدسة'),
    CopticFlashcardItem(coptic: 'Ⲁ̀ⲗⲏⲑⲱⲥ ⲁ̀ⲛⲉⲥⲧⲏ', arabized: 'أليثوس آنستي', meaning: 'بالحقيقة قام', liturgicalUsage: 'الرد على تحية القيامة (إخريستوس آنستي)'),
    CopticFlashcardItem(coptic: 'Ⲡⲓⲥ̀ⲧⲁⲩⲣⲟⲥ', arabized: 'بي إسطاڤروس', meaning: 'الصليب', liturgicalUsage: 'لحن فاي إيطاف إنف وتذكار عيد الصليب'),
    CopticFlashcardItem(coptic: 'Ⲧⲁⲓϣⲟⲩⲣⲏ', arabized: 'طاي شوري', meaning: 'هذه المجمرة', liturgicalUsage: 'لحن طاي شوري الشهير في قداس البخور'),
    CopticFlashcardItem(coptic: 'Ϯϣⲟⲩⲣⲏ', arabized: 'تي شوري', meaning: 'المجمرة', liturgicalUsage: 'لحن تي شوري في الأيام السنوية والصوم (أداة التعريف المؤنثة Ϯ)'),
    CopticFlashcardItem(coptic: 'Ⲅⲟⲗⲅⲟⲑⲁ', arabized: 'غولغوثا', meaning: 'الجلجثة (موضع الجمجمة)', liturgicalUsage: 'أشهر لحن حزائني في ختام الجمعة العظيمة'),
    CopticFlashcardItem(coptic: 'Ⲑⲱⲕ ⲧⲉ ϯϫⲟⲙ', arabized: 'ثوك تى تي جوم', meaning: 'لك القوة', liturgicalUsage: 'تسبحة أسبوع البصخة المقدسة (لك القوة والمجد والبركة والعزة)'),
    CopticFlashcardItem(coptic: 'Ⲡⲓⲱ̀ⲟⲩ', arabized: 'بي أوؤ', meaning: 'المجد', liturgicalUsage: 'المجد لك يا رب (بي أوؤ فاك بى)'),
    CopticFlashcardItem(coptic: 'Ⲡⲓⲥ̀ⲙⲟⲩ', arabized: 'بي إسمو', meaning: 'البركة', liturgicalUsage: 'طلب البركة من الله في كل صلاة'),
    CopticFlashcardItem(coptic: 'Ⲡⲓⲁ̀ⲙⲁϩⲓ', arabized: 'بي آماهي', meaning: 'العزة / القدرة', liturgicalUsage: 'تتكرر في تسبحة البصخة المقدسة'),
    CopticFlashcardItem(coptic: 'Ⲉⲩⲗⲟⲅⲏⲙⲉⲛⲟⲥ', arabized: 'إيڤلوجي مينوس', meaning: 'مبارك', liturgicalUsage: 'مبارك الآتي باسم الرب (أحد الشعانين والقداس)'),
    CopticFlashcardItem(coptic: 'Ⲱ̀ⲥⲁⲛⲛⲁ', arabized: 'أوصنا', meaning: 'خلّصنا الآن', liturgicalUsage: 'تسبحة استقبال الملك في أحد الشعانين'),
    CopticFlashcardItem(coptic: 'Ⲡⲓⲱⲓⲕ ⲛ̀ⲧⲉ ⲡ̀ⲱⲛϧ', arabized: 'بي أويك إنتى إب أونخ', meaning: 'خبز الحياة', liturgicalUsage: 'قراءات الخماسين وسر التناول المقدس'),
    CopticFlashcardItem(coptic: 'Ⲡ̀ⲱⲛϧ ⲛ̀ⲉ̀ⲛⲉϩ', arabized: 'إب أونخ إن إينيه', meaning: 'الحياة الأبدية', liturgicalUsage: 'الاعتراف الأخير في القداس الإلهي'),
    CopticFlashcardItem(coptic: 'Ⲡⲓⲟⲩⲱⲓⲛⲓ', arabized: 'بي أوؤيني', meaning: 'النور', liturgicalUsage: 'نور من نور — تسبحة باكر وقانون الإيمان'),
    CopticFlashcardItem(coptic: 'Ϯϩⲓⲣⲏⲛⲏ', arabized: 'تي هيريني', meaning: 'السلام', liturgicalUsage: 'أوشية السلام والبركة الرسولية (بأداة التعريف المؤنثة Ϯ)'),
    CopticFlashcardItem(coptic: 'Ⲡⲓⲛⲁϩϯ', arabized: 'بي ناهتي', meaning: 'الإيمان', liturgicalUsage: 'إيماننا الأرثوذكسي المستقيم'),
    CopticFlashcardItem(coptic: 'Ϯϩⲉⲗⲡⲓⲥ', arabized: 'تي هيلبيس', meaning: 'الرجاء', liturgicalUsage: 'الرجاء الحي في قيامة المسيح (بأداة التعريف المؤنثة Ϯ)'),
    CopticFlashcardItem(coptic: 'Ⲙⲉⲧⲁ̀ⲛⲟⲓⲁ̀', arabized: 'ميطانيا', meaning: 'توبة / سجدة اتضاع', liturgicalUsage: 'سجدة التوبة والخشوع في الصوم والصلاة'),
    CopticFlashcardItem(coptic: 'Ⲡ̀ⲣⲟⲥⲉⲩⲝⲁⲥⲑⲉ', arabized: 'إبروس إڤكساسثى', meaning: 'صلّوا', liturgicalUsage: 'نداء الشماس للشعب قبل الأواشي في القداس'),
    CopticFlashcardItem(coptic: 'Ⲥ̀ⲧⲁⲑⲏⲧⲉ', arabized: 'إسطاثيتى', meaning: 'قفوا بخوف ورعدة', liturgicalUsage: 'نداء الشماس عند قراءة الإنجيل وحلول الروح القدس'),
    CopticFlashcardItem(coptic: 'Ⲡ̀ⲣⲟⲥⲭⲱⲙⲉⲛ', arabized: 'إبروسكومين', meaning: 'أنصتوا / انتبهوا', liturgicalUsage: 'نداء الشماس للانتباه عند الأسرار المقدسة'),
    CopticFlashcardItem(coptic: 'Ⲁ̀ⲅⲓⲁ̀ Ⲇⲱⲣⲁ', arabized: 'آجيا ذورا', meaning: 'القرابين المقدسة', liturgicalUsage: 'الإشارة إلى الحمل والأسرار على المذبح'),
    CopticFlashcardItem(coptic: 'Ⲡⲓⲙⲁⲣⲧⲩⲣⲟⲥ', arabized: 'بي مارتيروس', meaning: 'الشهيد', liturgicalUsage: 'تُرتل في ذكصولوجيات ومدائح الشهداء'),
    CopticFlashcardItem(coptic: 'Ⲡⲓⲁ̀ⲡⲟⲥⲧⲟⲗⲟⲥ', arabized: 'بي آبوسطولوس', meaning: 'الرسول', liturgicalUsage: 'تذكار الآباء الرسل وقراءة البولس'),
    CopticFlashcardItem(coptic: 'Ⲡⲓⲁⲅⲅⲉⲗⲟⲥ', arabized: 'بي آنجيلوس', meaning: 'الملاك', liturgicalUsage: 'ذكصولوجية الملائكة ورئيس الملائكة ميخائيل'),
    CopticFlashcardItem(coptic: 'Ⲡⲓⲣⲁϣⲓ', arabized: 'بي راشي', meaning: 'الفرح', liturgicalUsage: 'ألحان الأعياد السيدية والفرايحي'),
    CopticFlashcardItem(coptic: 'Ⲡⲓϩⲏⲧ', arabized: 'بي هيت', meaning: 'القلب', liturgicalUsage: 'ارفعوا قلوبكم (إبشوي إننيتين هيت / آنو إيمون طاس كارذياس)'),
    CopticFlashcardItem(coptic: 'Ⲧ̀ⲫⲉ', arabized: 'إتفي', meaning: 'السماء', liturgicalUsage: 'أبانا الذي في السماوات (خين نيفيؤي)'),
    CopticFlashcardItem(coptic: 'Ⲡⲓⲕⲁϩⲓ', arabized: 'بي كاهي', meaning: 'الأرض', liturgicalUsage: 'على الأرض السلام وبالناس المسرة'),
    CopticFlashcardItem(coptic: 'Ⲡⲓⲙⲱⲟⲩ', arabized: 'بي موؤ', meaning: 'الماء', liturgicalUsage: 'أوشية المياه (مباركة نهر النيل) وصلاة اللقان'),
    CopticFlashcardItem(coptic: 'Ⲫ̀ⲣⲏ', arabized: 'إفري', meaning: 'الشمس', liturgicalUsage: 'شمس البر ربنا يسوع المسيح في تسبحة كيهك (لاحظ حرف الفاء Ⲫ)'),
    CopticFlashcardItem(coptic: 'Ⲛⲟϥⲣⲓ', arabized: 'نوفري', meaning: 'خير / صالح', liturgicalUsage: 'تحية قبطية يومية: «نوفري إنتوؤي» (صباح الخير) و«نوفري إنروهي» (مساء الخير)'),
    CopticFlashcardItem(coptic: 'Ϣⲉⲡϩ̀ⲙⲟⲧ', arabized: 'شيب إهموت', meaning: 'شكراً / شكر', liturgicalUsage: '«تين شيب إهموت إنطوتك» — نشكرك يا الله'),
    CopticFlashcardItem(coptic: 'Ⲟⲩϫⲁⲓ ϧⲉⲛ Ⲡ̀ϭⲟⲓⲥ', arabized: 'أوجاي خين إبشويس', meaning: 'سلامةً وخلاصاً في الرب', liturgicalUsage: 'تحية الوداع القبطية الأصيلة في الحياة اليومية'),
    CopticFlashcardItem(coptic: 'Ⲁ̀ⲣⲓⲡⲁⲙⲉⲩⲓ̀', arabized: 'آري باميفئي', meaning: 'اذكرني', liturgicalUsage: '«آري باميفئي أو باشويس» — اذكرني يا سيدي'),
    CopticFlashcardItem(coptic: 'Ⲕⲉ ⲛⲩⲛ', arabized: 'كى نين', meaning: 'والآن وكل أوان', liturgicalUsage: 'الذوكصابتري (المجد للآب والابن والروح القدس الآن وكل أوان)'),
    CopticFlashcardItem(coptic: 'Ⲉⲩⲁⲅⲅⲉⲗⲓⲟⲛ', arabized: 'إيڤانجيليون', meaning: 'البشارة السارة (الإنجيل)', liturgicalUsage: 'مقدمة قراءة الإنجيل المقدس في القداس والأجبية'),
    CopticFlashcardItem(coptic: 'Ⲥ̀ⲙⲟⲩ ⲉ̀ⲣⲟⲓ', arabized: 'إسمو إيروي', meaning: 'بارك عليّ', liturgicalUsage: 'تحية التواضع عند لقاء الآباء الكهنة والرهبان'),
    CopticFlashcardItem(coptic: 'Ⲭⲱ ⲛⲏⲓ ⲉ̀ⲃⲟⲗ', arabized: 'كو نيي إيڤول', meaning: 'اغفر لي / سامحني', liturgicalUsage: 'صلاة المطانية وطلب السماح في الكنيسة'),
    CopticFlashcardItem(coptic: 'Ⲡ̀ϭⲟⲓⲥ ⲛⲉⲙⲁⲕ', arabized: 'إبشويس نيماك', meaning: 'الرب معك', liturgicalUsage: 'الرد على السلام والبركة الكنسية'),
    CopticFlashcardItem(coptic: 'Ⲙⲁϣⲉⲛⲱⲧⲉⲛ ϧⲉⲛ ⲟⲩϩⲓⲣⲏⲛⲏ', arabized: 'ماشينوتين خين أوهيريني', meaning: 'امضوا بسلام', liturgicalUsage: 'تسريح الشعب في ختام القداس الإلهي ورفع البخور'),
  ];

  @override
  State<CopticAcademyView> createState() => _CopticAcademyViewState();
}

class _CopticAcademyViewState extends State<CopticAcademyView> {
  static const String _kMasteredLettersKey = 'coptic_academy_mastered_letters_v1';
  static const String _kMasteredWordsKey = 'coptic_academy_mastered_words_v1';
  static const String _kBestQuizKey = 'coptic_academy_best_quiz_v1';
  static const int _quizTotalQuestions = 20;

  int _activeTab = 0; // 0: الأبجدية الـ 32, 1: بطاقات الكلمات, 2: اختبار (٢٠ سؤال)
  int _selectedLetterIdx = 0;

  // Persistent Mastery Progress
  Set<int> _masteredLetters = {};
  Set<int> _masteredWords = {};
  int _bestQuizScore = 0;

  // Flashcards state
  int _flashcardIdx = 0;
  bool _flashcardFlipped = false;

  // 20-Question Mixed Quiz state
  int _quizIdx = 0;
  int _quizScore = 0;
  int? _selectedOptionIdx;
  bool _quizFinished = false;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final letters = (prefs.getStringList(_kMasteredLettersKey) ?? const [])
          .map(int.tryParse)
          .whereType<int>()
          .toSet();
      final words = (prefs.getStringList(_kMasteredWordsKey) ?? const [])
          .map(int.tryParse)
          .whereType<int>()
          .toSet();
      final best = prefs.getInt(_kBestQuizKey) ?? 0;
      if (mounted) {
        setState(() {
          _masteredLetters = letters;
          _masteredWords = words;
          _bestQuizScore = best;
        });
      }
    } catch (_) {}
  }

  Future<void> _saveProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _kMasteredLettersKey,
        _masteredLetters.map((i) => '$i').toList(),
      );
      await prefs.setStringList(
        _kMasteredWordsKey,
        _masteredWords.map((i) => '$i').toList(),
      );
      await prefs.setInt(_kBestQuizKey, _bestQuizScore);
    } catch (_) {}
  }

  void _toggleLetterMastered(int idx) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_masteredLetters.contains(idx)) {
        _masteredLetters.remove(idx);
      } else {
        _masteredLetters.add(idx);
      }
    });
    _saveProgress();
  }

  void _toggleWordMastered(int idx) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_masteredWords.contains(idx)) {
        _masteredWords.remove(idx);
      } else {
        _masteredWords.add(idx);
      }
    });
    _saveProgress();
  }

  String get _levelTitle {
    final totalMastered = _masteredLetters.length + _masteredWords.length;
    if (totalMastered >= 45 || _bestQuizScore >= 16) return 'متقن القبطي ☦';
    if (totalMastered >= 15 || _bestQuizScore >= 10) return 'قارئ قداس ✨';
    return 'مبتدئ';
  }

  double get _overallProgress {
    final total =
        CopticAcademyView.alphabet.length + CopticAcademyView.flashcards.length;
    if (total == 0) return 0;
    return ((_masteredLetters.length + _masteredWords.length) / total)
        .clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final letter = CopticAcademyView.alphabet[_selectedLetterIdx];

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        elevation: 0,
        title: Text(
          'أكاديمية اللغة القبطية',
          style: GoogleFonts.amiri(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: p.ink,
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              // Handcrafted Illuminated Manuscript Banner
              const SacredSectionBanner(
                imageAsset: 'assets/images/banner_coptic_academy.jpg',
                title: 'الأبجدية القبطية البحيرية',
                subtitle: '٣٢ حرفاً بقواعد النطق الدقيقة وأشهر كلمات القداس',
                badge: 'تراث الكنيسة القبطية',
                height: 102,
                margin: EdgeInsets.fromLTRB(16, 4, 16, 8),
              ),

              // Live Persistent Level & Mastery Progress Strip
              Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.goldBorder),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.workspace_premium_rounded, size: 17, color: p.gold),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'المستوى: $_levelTitle',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'حروف ${_masteredLetters.length}/32 • كلمات ${_masteredWords.length}/${CopticAcademyView.flashcards.length}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontSize: 10.2,
                              color: p.accent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: _overallProgress,
                        minHeight: 5,
                        backgroundColor: p.surfaceSubtle,
                        valueColor: AlwaysStoppedAnimation<Color>(p.gold),
                      ),
                    ),
                  ],
                ),
              ),

              // 4 Interactive Tabs Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                child: Row(
                  children: [
                    _buildTabChip(p, 0, 'الأبجدية'),
                    const SizedBox(width: 5),
                    _buildTabChip(p, 1, 'الكلمات'),
                    const SizedBox(width: 5),
                    _buildTabChip(p, 2, 'القواعد'),
                    const SizedBox(width: 5),
                    _buildTabChip(p, 3, 'اختبار'),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              Expanded(
                child: switch (_activeTab) {
                  0 => _buildAlphabetTab(p, letter),
                  1 => _buildFlashcardsTab(p),
                  2 => _buildReadingRulesTab(p),
                  _ => _buildQuizTab(p),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabChip(AppPalette p, int idx, String label) {
    final sel = _activeTab == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _activeTab = idx);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: sel ? p.accent : p.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: sel ? p.accent : p.border),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: sel ? p.onAccent : p.ink,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAlphabetTab(AppPalette p, CopticLetterInfo letter) {
    return Column(
      children: [
        // Active Letter Rule Showcase Card (Pure written rules — zero synthetic TTS)
        Container(
          margin: const EdgeInsets.fromLTRB(16, 2, 16, 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: p.goldBorder, width: 1.3),
            boxShadow: p.isDark
                ? null
                : [
                    BoxShadow(
                      color: p.shadow,
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 78,
                    height: 78,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.goldSoft,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: p.goldBorder),
                    ),
                    child: Text(
                      letter.symbol,
                      style: TextStyle(
                        fontFamily: 'Coptic',
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: p.isDark ? p.gold : p.accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'حرف ${letter.name}',
                              style: GoogleFonts.amiri(
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                                color: p.ink,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: p.accent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'النطق: ${letter.sound}',
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: p.onAccent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          letter.rule,
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            color: p.inkSecondary,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      Text('الكلمة بالقبطي',
                          style: GoogleFonts.cairo(fontSize: 10.5, color: p.inkMuted)),
                      const SizedBox(height: 2),
                      Text(
                        letter.exampleCoptic,
                        style: TextStyle(
                          fontFamily: 'Coptic',
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: p.isDark ? p.gold : p.accent,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      Text('النطق المعرّب',
                          style: GoogleFonts.cairo(fontSize: 10.5, color: p.crimson)),
                      const SizedBox(height: 2),
                      Text(
                        letter.exampleArabized,
                        style: GoogleFonts.cairo(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: p.crimson,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      Text('المعنى العربي',
                          style: GoogleFonts.cairo(fontSize: 10.5, color: p.inkMuted)),
                      const SizedBox(height: 2),
                      Text(
                        letter.exampleMeaning,
                        style: GoogleFonts.cairo(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: _masteredLetters.contains(_selectedLetterIdx)
                        ? p.sage.withValues(alpha: 0.14)
                        : Colors.transparent,
                    side: BorderSide(
                      color: _masteredLetters.contains(_selectedLetterIdx)
                          ? p.sage
                          : p.border,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => _toggleLetterMastered(_selectedLetterIdx),
                  icon: Icon(
                    _masteredLetters.contains(_selectedLetterIdx)
                        ? Icons.check_circle_rounded
                        : Icons.check_circle_outline_rounded,
                    size: 16,
                    color: _masteredLetters.contains(_selectedLetterIdx)
                        ? p.sage
                        : p.inkMuted,
                  ),
                  label: Text(
                    _masteredLetters.contains(_selectedLetterIdx)
                        ? 'أتقنت حرف ${letter.name} ✓'
                        : 'سجّل أنك أتقنت حرف ${letter.name}',
                    style: GoogleFonts.cairo(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: _masteredLetters.contains(_selectedLetterIdx)
                          ? p.sage
                          : p.ink,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ).animate(key: ValueKey(_selectedLetterIdx)).fadeIn(duration: 200.ms),

        // 32 Coptic Letters Clean Grid
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.88,
            ),
            itemCount: CopticAcademyView.alphabet.length,
            itemBuilder: (context, idx) {
              final item = CopticAcademyView.alphabet[idx];
              final sel = idx == _selectedLetterIdx;
              return PressScale(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedLetterIdx = idx);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  decoration: BoxDecoration(
                    color: sel ? p.accent : p.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: sel ? p.accent : p.border,
                      width: sel ? 1.5 : 1.0,
                    ),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item.symbol,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Coptic',
                            fontSize: 18,
                            height: 1.1,
                            fontWeight: FontWeight.bold,
                            color: sel ? p.onAccent : (p.isDark ? p.gold : p.accent),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 10.5,
                            height: 1.15,
                            fontWeight: FontWeight.bold,
                            color: sel ? p.onAccent : p.ink,
                          ),
                        ),
                        Text(
                          item.sound,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 9,
                            height: 1.15,
                            color: sel ? p.onAccent.withValues(alpha: 0.85) : p.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFlashcardsTab(AppPalette p) {
    final cards = CopticAcademyView.flashcards;
    final card = cards[_flashcardIdx % cards.length];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'بطاقة ${_flashcardIdx + 1} من ${cards.length} • اضغط على البطاقة لإظهار المعنى',
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(fontSize: 12, color: p.inkMuted),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _flashcardFlipped = !_flashcardFlipped);
              },
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: p.goldBorder, width: 1.5),
                  boxShadow: p.isDark
                      ? null
                      : [
                          BoxShadow(
                            color: p.shadow,
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: p.goldSoft,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: p.goldBorder),
                      ),
                      child: Text(
                        _flashcardFlipped ? 'المعنى والاستخدام الطقسي' : 'الكلمة القبطية ونطقها',
                        style: GoogleFonts.cairo(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: p.accent,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      card.coptic,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Coptic',
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                        color: p.isDark ? p.gold : p.accent,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'النطق المعرّب: ${card.arabized}',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: p.crimson,
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (_flashcardFlipped)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: p.surfaceSubtle,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: p.border),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'المعنى: «${card.meaning}»',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.amiri(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: p.ink,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'في القداس: ${card.liturgicalUsage}',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.cairo(
                                fontSize: 12.5,
                                color: p.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Text(
                        'اضغط هنا لكشف المعنى والاستخدام في القداس',
                        style: GoogleFonts.cairo(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: p.inkMuted,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: _masteredWords.contains(_flashcardIdx % cards.length)
                    ? p.sage.withValues(alpha: 0.14)
                    : Colors.transparent,
                side: BorderSide(
                  color: _masteredWords.contains(_flashcardIdx % cards.length)
                      ? p.sage
                      : p.border,
                ),
                padding: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => _toggleWordMastered(_flashcardIdx % cards.length),
              icon: Icon(
                _masteredWords.contains(_flashcardIdx % cards.length)
                    ? Icons.check_circle_rounded
                    : Icons.check_circle_outline_rounded,
                size: 17,
                color: _masteredWords.contains(_flashcardIdx % cards.length)
                    ? p.sage
                    : p.inkMuted,
              ),
              label: Text(
                _masteredWords.contains(_flashcardIdx % cards.length)
                    ? 'أتقنت هذه الكلمة ✓'
                    : 'سجّل أنك أتقنت هذه الكلمة',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: _masteredWords.contains(_flashcardIdx % cards.length)
                      ? p.sage
                      : p.ink,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _flashcardIdx = (_flashcardIdx - 1 + cards.length) % cards.length;
                    _flashcardFlipped = false;
                  });
                },
                icon: Icon(Icons.arrow_back_rounded, size: 16, color: p.accent),
                label: Text('السابقة', style: GoogleFonts.cairo(color: p.ink)),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _flashcardIdx = (_flashcardIdx + 1) % cards.length;
                    _flashcardFlipped = false;
                  });
                },
                icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                label: Text('الكلمة التالية', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuizTab(AppPalette p) {
    if (_quizFinished) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: p.goldBorder, width: 1.4),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.workspace_premium_rounded, size: 52, color: p.gold),
                const SizedBox(height: 10),
                Text(
                  _quizScore >= 16
                      ? 'رائع! مستواك متقن القبطي ☦'
                      : (_quizScore >= 10
                          ? 'ممتاز! أنت في مستوى قارئ قداس ✨'
                          : 'بداية جميلة — كرّر التدريب على الحروف والكلمات'),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.amiri(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '$_quizScore / $_quizTotalQuestions',
                  style: GoogleFonts.roboto(
                    fontSize: 42,
                    fontWeight: FontWeight.w800,
                    color: p.accent,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'أعلى نتيجة مسجّلة: $_bestQuizScore / $_quizTotalQuestions',
                  style: GoogleFonts.cairo(fontSize: 12.5, color: p.inkSecondary),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _quizIdx = 0;
                      _quizScore = 0;
                      _selectedOptionIdx = null;
                      _quizFinished = false;
                    });
                  },
                  icon: const Icon(Icons.replay_rounded),
                  label: Text(
                    'إعادة الاختبار (٢٠ سؤال)',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final isLetterQ = _quizIdx % 3 == 2; // Mixes Word-Meaning & Letter-Sound questions!
    final cards = CopticAcademyView.flashcards;
    final letters = CopticAcademyView.alphabet;

    final String promptTitle;
    final String copticDisplay;
    final String subtitleDisplay;
    final List<({String label, bool isCorrect})> rotated;

    if (isLetterQ) {
      final lIdx = (_quizIdx * 3) % letters.length;
      final curL = letters[lIdx];
      promptTitle = 'ما هو اسم ونطق الحرف القبطي التالي؟';
      copticDisplay = curL.symbol;
      subtitleDisplay = 'مثال: ${curL.exampleCoptic} (${curL.exampleMeaning})';
      final rawOpts = [
        (label: '${curL.name} (${curL.sound})', isCorrect: true),
        (
          label:
              '${letters[(lIdx + 5) % letters.length].name} (${letters[(lIdx + 5) % letters.length].sound})',
          isCorrect: false,
        ),
        (
          label:
              '${letters[(lIdx + 11) % letters.length].name} (${letters[(lIdx + 11) % letters.length].sound})',
          isCorrect: false,
        ),
        (
          label:
              '${letters[(lIdx + 17) % letters.length].name} (${letters[(lIdx + 17) % letters.length].sound})',
          isCorrect: false,
        ),
      ];
      final shift = _quizIdx % 4;
      rotated = [...rawOpts.sublist(shift), ...rawOpts.sublist(0, shift)];
    } else {
      final wIdx = (_quizIdx * 3) % cards.length;
      final current = cards[wIdx];
      promptTitle = 'ما هو معنى الكلمة القبطية الكنسية التالية؟';
      copticDisplay = current.coptic;
      subtitleDisplay = '(${current.arabized})';
      final rawOpts = [
        (label: current.meaning, isCorrect: true),
        (label: cards[(wIdx + 5) % cards.length].meaning, isCorrect: false),
        (label: cards[(wIdx + 13) % cards.length].meaning, isCorrect: false),
        (label: cards[(wIdx + 23) % cards.length].meaning, isCorrect: false),
      ];
      final shift = _quizIdx % 4;
      rotated = [...rawOpts.sublist(shift), ...rawOpts.sublist(0, shift)];
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'السؤال ${_quizIdx + 1} من $_quizTotalQuestions',
              style: GoogleFonts.cairo(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: p.ink,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: p.goldSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.goldBorder),
              ),
              child: Text(
                'النتيجة: $_quizScore / $_quizTotalQuestions',
                style: GoogleFonts.cairo(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: p.accent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: p.goldBorder),
          ),
          child: Column(
            children: [
              Text(
                promptTitle,
                style: GoogleFonts.cairo(fontSize: 13, color: p.inkSecondary),
              ),
              const SizedBox(height: 10),
              Text(
                copticDisplay,
                style: TextStyle(
                  fontFamily: 'Coptic',
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: p.isDark ? p.gold : p.accent,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitleDisplay,
                style: GoogleFonts.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: p.crimson,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...List.generate(rotated.length, (i) {
          final opt = rotated[i];
          final isCorrect = opt.isCorrect;
          final isPicked = _selectedOptionIdx == i;
          Color borderCol = p.border;
          Color bgCol = p.surface;
          if (_selectedOptionIdx != null) {
            if (isCorrect) {
              borderCol = p.sage;
              bgCol = p.sage.withValues(alpha: 0.14);
            } else if (isPicked) {
              borderCol = p.danger;
              bgCol = p.danger.withValues(alpha: 0.14);
            }
          }
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _selectedOptionIdx != null
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _selectedOptionIdx = i;
                        if (isCorrect) _quizScore++;
                      });
                    },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                decoration: BoxDecoration(
                  color: bgCol,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderCol, width: 1.3),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        opt.label,
                        style: GoogleFonts.cairo(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                        ),
                      ),
                    ),
                    if (_selectedOptionIdx != null && isCorrect)
                      Icon(Icons.check_circle_rounded, color: p.sage, size: 20),
                  ],
                ),
              ),
            ),
          );
        }),
        if (_selectedOptionIdx != null)
          ElevatedButton.icon(
            onPressed: () {
              HapticFeedback.selectionClick();
              if (_quizIdx + 1 >= _quizTotalQuestions) {
                setState(() {
                  _quizFinished = true;
                  if (_quizScore > _bestQuizScore) {
                    _bestQuizScore = _quizScore;
                  }
                });
                _saveProgress();
              } else {
                setState(() {
                  _quizIdx++;
                  _selectedOptionIdx = null;
                });
              }
            },
            icon: Icon(
              _quizIdx + 1 >= _quizTotalQuestions
                  ? Icons.emoji_events_rounded
                  : Icons.navigate_next_rounded,
            ),
            label: Text(
              _quizIdx + 1 >= _quizTotalQuestions
                  ? 'عرض نتيجتي النهائية'
                  : 'السؤال التالي',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
      ],
    );
  }

  Widget _buildReadingRulesTab(AppPalette p) {
    final ruleCards = <({String title, String coptic, String body, String examples})>[
      (
        title: '١. الجِنكِم ( ◌̀ ) — سر قراءة القبطي',
        coptic: 'Ⲡ̀ϭⲟⲓⲥ • Ⲫ̀ⲛⲟⲩϯ • Ϣ̀ⲗⲏⲗ',
        body: 'علامة صغيرة توضع فوق الحرف الساكن فتجعل قبله همزة مكسورة خفيفة «إِ» كأنه مقطع مستقل، وفوق الحرف المتحرك تمنع إدغامه فيما قبله.',
        examples: 'Ⲡ̀ϭⲟⲓⲥ (إبشويس) • Ⲫ̀ⲓⲱⲧ (إفيوت) • Ⲧ̀ⲫⲉ (إتفي) • Ϣ̀ⲗⲏⲗ (إشليل)',
      ),
      (
        title: '٢. الحروف المتحركة السبعة (٧)',
        coptic: 'Ⲁ • Ⲉ • Ⲏ • Ⲓ • Ⲟ • Ⲩ • Ⲱ',
        body: '• للفتح: (Ⲁ) ألف مفتوحة.\n• للكسر (٤ حروف): (Ⲉ) كسر خفيف، (Ⲓ) كسر متوسط، (Ⲏ) كسر طويل ممدود، (Ⲩ) كسر (ي) ما لم يسبقه ⲁ أو ⲉ أو ⲟ.\n• للضم (٢): (Ⲟ) ضم قصير، (Ⲱ) ضم طويل ممدود.',
        examples: 'Ⲁⲅⲁⲡⲏ (أغابي) • Ⲏⲗⲓⲁⲥ (إيلياس) • Ⲥⲱⲧⲏⲣ (سوتير)',
      ),
      (
        title: '٣. الحروف المركّبة (المقاطع المزدوجة)',
        coptic: 'ⲞⲨ • ⲀⲨ • ⲈⲨ • ⲞⲒ',
        body: '• (ⲞⲨ) = واو مد مضمومة (أو) مثل «Ⲛⲟⲩϯ = نوتي».\n• (ⲀⲨ) = آڤ مثل «Ⲁⲩⲓ̀ = آڤ إي».\n• (ⲈⲨ) = إيڤ مثل «Ⲉⲩⲁⲅⲅⲉⲗⲓⲟⲛ = إيڤانجيليون».\n• (ⲞⲒ) = أوي مثل «Ⲡ̀ϭⲟⲓⲥ = إبشويس».',
        examples: 'Ⲟⲩⲣⲟ (أورو = ملك) • Ⲉⲩⲭⲁⲣⲓⲥⲧⲓⲁ (إيڤخارستيا = شكر)',
      ),
      (
        title: '٤. الاختصارات المقدسة في الخولاجي (Nomina Sacra)',
        coptic: 'Ⲡ̅ⲥ̅ • Ⲫ̅ϯ̅ • Ⲓⲏ̅ⲥ̅ • Ⲡⲭ̅ⲥ̅ • Ⲡ̅ⲛ̅ⲁ̅ • Ⲉ̅ⲑ̅ⲩ̅',
        body: 'يكتب النساخ خطاً أفقياً فوق الأسماء الإلهية إكراماً لها، وتُقرأ كاملةً ولا تُنطق بحروفها المختصرة:\n• Ⲡ̅ⲥ̅ = Ⲡ̀ϭⲟⲓⲥ (إبشويس = الرب)\n• Ⲫ̅ϯ̅ = Ⲫ̀ⲛⲟⲩϯ (إفنوتي = الله)\n• Ⲓⲏ̅ⲥ̅ = Ⲓⲏⲥⲟⲩⲥ (إيسوس = يسوع)\n• Ⲡⲭ̅ⲥ̅ = Ⲡⲓⲭ̀ⲣⲓⲥⲧⲟⲥ (بي إخريستوس = المسيح)\n• Ⲡ̅ⲛ̅ⲁ̅ = Ⲡ̀ⲛⲉⲩⲙⲁ (إبنيڤما = الروح)\n• Ⲉ̅ⲑ̅ⲩ̅ = Ⲉⲑⲟⲩⲁⲃ (إثؤواب = القدوس)',
        examples: 'Ⲓⲏ̅ⲥ̅ Ⲡⲭ̅ⲥ̅ Ⲡ̀ϣⲏⲣⲓ ⲙ̀Ⲫ̅ϯ̅ = يسوع المسيح ابن الله',
      ),
      (
        title: '٥. أدوات التعريف والتنكير في القبطية',
        coptic: 'Ⲡⲓ / Ⲫ̀ • Ϯ / Ⲑ̀ • Ⲛⲓ • Ⲟⲩ / Ϩⲁⲛ',
        body: '• للمفرد المذكر: Ⲡⲓ (بي) أو Ⲡ̀ / Ⲫ̀ — مثال: Ⲡⲓⲣⲱⲙⲓ (الإنسان).\n• للمفرد المؤنث: Ϯ (تي) أو Ⲧ̀ / Ⲑ̀ — مثال: Ϯϩⲓⲣⲏⲛⲏ (السلام).\n• للجمع بنوعيه: Ⲛⲓ (ني) — مثال: Ⲛⲓⲁⲅⲅⲉⲗⲟⲥ (الملائكة).\n• للتنكير: Ⲟⲩ (أو) للمفرد، Ϩⲁⲛ (هان) للجمع.',
        examples: 'Ⲡⲓⲱⲓⲕ (الخبز) • Ϯϣⲟⲩⲣⲏ (المجمرة) • Ⲛⲓⲫⲏⲟⲩⲓ̀ (السموات)',
      ),
    ];

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
      itemCount: ruleCards.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) {
        final item = ruleCards[i];
        return Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.goldBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                item.title,
                style: GoogleFonts.amiri(
                  fontSize: 19.5,
                  fontWeight: FontWeight.bold,
                  color: p.gold,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: p.surfaceSubtle,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.border),
                ),
                child: Text(
                  item.coptic,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontFamily: 'Coptic',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                item.body,
                style: GoogleFonts.cairo(
                  fontSize: 12.8,
                  color: p.ink,
                  height: 1.65,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: p.goldSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'أمثلة من الخولاجي: ${item.examples}',
                  style: GoogleFonts.cairo(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: p.accent,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
