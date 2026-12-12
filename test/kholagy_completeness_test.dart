import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:orthodox_app/core/services/storage_service.dart';
import 'package:orthodox_app/core/theme/app_theme.dart';
import 'package:orthodox_app/models/liturgy_model.dart';
import 'package:orthodox_app/providers/church_mode_provider.dart';
import 'package:orthodox_app/providers/liturgy_provider.dart';
import 'package:orthodox_app/providers/theme_provider.dart';
import 'package:orthodox_app/views/liturgical/raising_of_incense_view.dart';
import 'package:orthodox_app/views/liturgies/liturgy_reader_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  final truncPattern = RegExp(
    r'(\.\.\.|…|\bالخ\b|\bإلخ\b|إلى\s*[اأ]خره|كما\s+جاء\s+في|في\s+القداس\s+الباسيلي)',
  );

  final forbiddenTypos = [
    'ولا كخطاياك',
    'تجسر وتأنس',
    'الثالثوث',
    'ذهبي القم',
    'نخحدم',
    'يقوزل',
    'يشير اكاهن',
    'روحخية',
    'عبادة الوثان',
  ];

  group('Al-Muharraq 4th Edition Holy Kholagy — Data Completeness Audit', () {
    test('raising_of_incense.json is 100% complete, quadrilingual, and untruncated', () {
      final raw = File('assets/data/raising_of_incense.json').readAsStringSync();
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final sections = (data['sections'] as List).cast<Map<String, dynamic>>();

      expect(sections.length, 15);
      final allVerses = [
        for (final s in sections) ...(s['verses'] as List).cast<Map<String, dynamic>>(),
      ];
      final prayerVerses = allVerses.where((v) => v['role'] != 'rubric').toList();

      expect(allVerses.length, greaterThanOrEqualTo(220));
      expect(prayerVerses.length, greaterThanOrEqualTo(175));

      for (final v in prayerVerses) {
        final ar = (v['arabic'] as String? ?? '').trim();
        final ab = (v['arabized'] as String? ?? '').trim();
        final cop = (v['coptic'] as String? ?? '').trim();
        final en = (v['english'] as String? ?? '').trim();
        expect(ar, isNotEmpty);
        expect(ab, isNotEmpty, reason: 'Missing arabized for: ${ar.substring(0, ar.length.clamp(0, 40))}');
        expect(cop, isNotEmpty, reason: 'Missing coptic for: ${ar.substring(0, ar.length.clamp(0, 40))}');
        expect(en, isNotEmpty, reason: 'Missing english for: ${ar.substring(0, ar.length.clamp(0, 40))}');
        expect(truncPattern.hasMatch(ar), isFalse, reason: 'Truncated prayer: $ar');
      }

      // Verify essential Al-Muharraq Vespers & Matins prayers are present
      final fullText = allVerses.map((v) => v['arabic']).join('\n');
      expect(fullText, contains('طيب مسكوب هو اسمك القدوس')); // Secret of Vespers
      expect(fullText, contains('قرابين هابيل الصديق')); // Secret of Matins
      expect(fullText, contains('لأنه لا يكون موت لعبيدك بل هو انتقال')); // Litany of Departed
      expect(fullText, contains('تعهّدهم بالمراحم والرأفات إشفهم')); // Litany of Sick
      expect(fullText, contains('أو في الجو')); // Litany of Travelers (1993 Synod)
      expect(fullText, contains('يا الله الذي قبل إليه اعتراف اللص')); // Secret of Confession
      expect(fullText, contains('أنت يا رب الذي طأطأت السموات')); // Bowing to the Son
      expect(fullText, contains('الذي قطع كل رباطات خطايانا')); // 3rd Absolution to the Son
      expect(fullText, contains('أبينا الصديق العظيم أنبا أنطونيوس')); // Great Blessing
    });

    test('liturgies.json (Basil, Gregory, Cyril) has zero truncations, zero misclassified roles, and full Al-Muharraq prayers', () {
      final raw = File('assets/data/liturgies.json').readAsStringSync();
      final list = (jsonDecode(raw) as List)
          .map((e) => Liturgy.fromJson(e as Map<String, dynamic>))
          .toList();

      expect(list.length, 3);
      final basil = list.firstWhere((l) => l.id == 'liturgy_basil');
      final gregory = list.firstWhere((l) => l.id == 'liturgy_gregory');
      final cyril = list.firstWhere((l) => l.id == 'liturgy_cyril');

      for (final lit in [basil, gregory, cyril]) {
        for (final sec in lit.sections) {
          for (final v in sec.verses) {
            expect(
              truncPattern.hasMatch(v.arabic),
              isFalse,
              reason: 'Truncation in ${lit.id} / ${sec.title}: ${v.arabic}',
            );
            for (final typo in forbiddenTypos) {
              expect(
                v.arabic.contains(typo),
                isFalse,
                reason: 'OCR typo "$typo" in ${lit.id} / ${sec.title}',
              );
            }
          }
        }
        // Every liturgy starts with Preparation of Altar and ends with Full Blessing
        final s0Text = lit.sections.first.verses.map((v) => v.arabic).join('\n');
        expect(s0Text, contains('أيها الرب العارف قلب كل أحد'));
        expect(s0Text, contains('أنت يا رب علمتنا هذا السر العظيم'));

        final lastText = lit.sections.last.verses.map((v) => v.arabic).join('\n');
        expect(lastText, contains('يا ملاك هذه الصعيدة'));
        expect(lastText, contains('سادتي الآباء الراسمون خطيتي'));
      }

      // St. Gregory: Veil prayers + Consecration NOT tagged as rubric + Post-Communion AFTER Psalm 150
      final gregS5 = gregory.sections[5].verses.map((v) => v.arabic).join('\n');
      expect(gregS5, contains('الفاحص القلوب والكلى'));
      expect(gregS5, contains('بجسده غير المتغير'));
      final gregInst = gregory.sections[6].verses
          .where((v) => v.arabic.contains('أخذت خبزاً') || v.arabic.contains('أخذت كأساً'))
          .toList();
      expect(gregInst.length, greaterThanOrEqualTo(2));
      for (final v in gregInst) {
        expect(v.role, 'priest', reason: 'Gregory Institution Narrative must be priest, not rubric!');
      }
      final gregLast = gregory.sections.last.verses.map((v) => v.arabic).toList();
      final ps150IdxG = gregLast.indexWhere((t) => t.contains('سبحوا الله في جميع قديسيه'));
      final postThanksIdxG = gregLast.indexWhere((t) => t.contains('نشكرك أيها السيد المسيح إلهنا'));
      expect(ps150IdxG, greaterThan(-1));
      expect(postThanksIdxG, greaterThan(ps150IdxG));

      // St. Cyril: Veil prayers + Full Absolution to the Father + Post-Communion AFTER Psalm 150
      final cyrS5 = cyril.sections[5].verses.map((v) => v.arabic).join('\n');
      expect(cyrS5, contains('يا خالق البرية كلها'));
      expect(cyrS5, contains('أيها الرب إله القوات، ملك المجد'));
      final cyrS8 = cyril.sections[8].verses.map((v) => v.arabic).join('\n');
      expect(cyrS8, contains('شافي نفوسنا وأجسادنا وأرواحنا'));
      expect(cyrS8, contains('القدسات للقديسين'));
      final cyrLast = cyril.sections.last.verses.map((v) => v.arabic).toList();
      final ps150IdxC = cyrLast.indexWhere((t) => t.contains('سبحوا الله في جميع قديسيه'));
      final postThanksIdxC = cyrLast.indexWhere((t) => t.contains('أية بركة وأي تسبيح'));
      expect(ps150IdxC, greaterThan(-1));
      expect(postThanksIdxC, greaterThan(ps150IdxC));
    });
  });

  group('Al-Muharraq Kholagy Readers — 360dp Zero-Overflow Smoke Tests', () {
    testWidgets('RaisingOfIncenseView renders cleanly and filters Matins vs Vespers', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
      });

      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
            ChangeNotifierProvider(create: (_) => LiturgyProvider()),
          ],
          child: MaterialApp(
            theme: AppTheme.getTheme(AppThemeMode.darkGold),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: RaisingOfIncenseView(),
            ),
          ),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);

      // Tap عشية and باكر toggles
      await tester.tap(find.text('عشية'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('باكر'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    });

    testWidgets('LiturgyReaderView renders cleanly at 360dp with silent prayers & rubrics enabled', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
      });

      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final litProv = LiturgyProvider();
      await tester.runAsync(() async {
        await litProv.loadLiturgies();
      });
      litProv.selectLiturgyById('liturgy_gregory');

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
            ChangeNotifierProvider(create: (_) => ChurchModeProvider()),
            ChangeNotifierProvider.value(value: litProv),
          ],
          child: MaterialApp(
            theme: AppTheme.getTheme(AppThemeMode.darkGold),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: LiturgyReaderView(initialSectionIndex: 6),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      expect(find.text('القداس الغريغوري'), findsOneWidget);
    });
  });
}
