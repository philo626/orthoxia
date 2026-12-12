import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:orthodox_app/core/services/nativity_kiahk_service.dart';
import 'package:orthodox_app/core/services/storage_service.dart';
import 'package:orthodox_app/providers/theme_provider.dart';
import 'package:orthodox_app/views/spiritual/nativity_kiahk_hub_view.dart';
import 'package:orthodox_app/views/spiritual/widgets/nativity_kiahk_seasonal_cards.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('1. Nativity Fast & Kiahk Canonical Data & Calendar Logic', () {
    test('Detects Nativity Fast (Dec 12), Nativity Feast (Jan 7), and Off-Season (May 15) accurately', () {
      final fastStatus = NativityKiahkService.getStatus(DateTime(2026, 12, 12));
      expect(fastStatus.isNativityFast, isTrue);
      expect(fastStatus.isKiahkMonth, isTrue);
      expect(fastStatus.isNativityFeast, isFalse);
      expect(fastStatus.isActiveSeason, isTrue);
      expect(fastStatus.fastDayNumber, 18);
      expect(fastStatus.daysUntilNativity, 26);

      final feastStatus = NativityKiahkService.getStatus(DateTime(2027, 1, 7));
      expect(feastStatus.isNativityFeast, isTrue);
      expect(feastStatus.isActiveSeason, isTrue);
      expect(feastStatus.daysUntilNativity, 0);
      expect(feastStatus.headlineAr, contains('إخريستوس آفماسي'));

      final offSeason = NativityKiahkService.getStatus(DateTime(2027, 5, 15));
      expect(offSeason.isNativityFast, isFalse);
      expect(offSeason.isNativityFeast, isFalse);
      expect(offSeason.isKiahkMonth, isFalse);
      expect(offSeason.isActiveSeason, isFalse);
    });

    test('Contains all 43 distinct Bethlehem Stars, 4 Kiahk Sundays, 8 Mary Symbols, 6 Madayeh & Priest Pack', () {
      expect(NativityKiahkService.allStars.length, 43);
      for (int i = 0; i < 43; i++) {
        final s = NativityKiahkService.allStars[i];
        expect(s.day, i + 1);
        expect(s.title.isNotEmpty, isTrue);
        expect(s.prophecyVerse.isNotEmpty, isTrue);
        expect(s.prophecyRef.isNotEmpty, isTrue);
        expect(s.reflection.isNotEmpty, isTrue);
        expect(s.practice.isNotEmpty, isTrue);
      }

      expect(NativityKiahkService.kiahkSundays.length, 4);
      expect(NativityKiahkService.sevenAndFourSteps.length, 8);
      expect(NativityKiahkService.virginMarySymbols.length, 8);
      expect(NativityKiahkService.kiahkMadayeh.length, 6);
      expect(NativityKiahkService.priestKiahkChants.length, 5);

      final greetings = NativityKiahkService.buildPriestGreetings(
        priestFullName: 'القس بولس جرجس',
        churchName: 'كنيسة مارجرجس',
      );
      expect(greetings.length, 4);
      expect(greetings.first.body, contains('القس بولس جرجس'));
    });

    test('Persists lit Bethlehem stars and Kiahk Marian praise counter cleanly', () async {
      final lit1 = await NativityKiahkService.toggleStarLit(12, DateTime(2026, 12, 12));
      expect(lit1.contains(12), isTrue);
      final reloaded = await NativityKiahkService.loadLitStars(DateTime(2026, 12, 12));
      expect(reloaded.contains(12), isTrue);

      await NativityKiahkService.saveKiahkPraiseCount(33);
      expect(await NativityKiahkService.loadKiahkPraiseCount(), 33);
    });

    test('Bespoke Nativity and Kiahk sacred banner assets exist on disk', () {
      expect(File('assets/images/banner_nativity_fast.jpg').existsSync(), isTrue);
      expect(File('assets/images/banner_kiahk_tent.jpg').existsSync(), isTrue);
    });
  });

  group('2. 360dp Zero-Overflow Widget Smoke Tests', () {
    Future<void> pumpAt360(WidgetTester tester, Widget child) async {
      await tester.runAsync(() async {
        await StorageService().init();
      });
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(),
          child: MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: child,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull);
    }

    testWidgets('NativityKiahkHubView renders all 4 tabs cleanly at 360dp', (tester) async {
      await pumpAt360(tester, const NativityKiahkHubView(key: ValueKey(0), initialTabIndex: 0));
      expect(find.text('٤٣ نجمة'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await pumpAt360(tester, const NativityKiahkHubView(key: ValueKey(1), initialTabIndex: 1));
      expect(find.text('مسبحة كيهك الهادئة'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await pumpAt360(tester, const NativityKiahkHubView(key: ValueKey(2), initialTabIndex: 2));
      expect(find.text('الأحد الأول من كيهك'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await pumpAt360(tester, const NativityKiahkHubView(key: ValueKey(3), initialTabIndex: 3));
      expect(find.text('كارت معايدة (واتساب)'), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, -400));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('حفظ ومشاركة الكارت كصورة الآن'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('NativityKiahkHomeCard & PriestNativityKiahkCard render cleanly in season and hide off-season', (tester) async {
      await pumpAt360(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                NativityKiahkHomeCard(overrideNow: DateTime(2026, 12, 12)),
                PriestNativityKiahkCard(
                  priestFullName: 'القس يوحنا مرقس',
                  churchName: 'كنيسة العذراء بالمعادي',
                  overrideNow: DateTime(2026, 12, 12),
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.text('خيمة كيهك'), findsOneWidget);
      expect(find.text('أرباع ومردّات المذبح'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Verify automatic hide off-season (May 15)
      await pumpAt360(
        tester,
        Scaffold(
          body: Column(
            children: [
              NativityKiahkHomeCard(overrideNow: DateTime(2027, 5, 15)),
              PriestNativityKiahkCard(
                priestFullName: 'القس يوحنا مرقس',
                churchName: 'كنيسة العذراء بالمعادي',
                overrideNow: DateTime(2027, 5, 15),
              ),
            ],
          ),
        ),
      );
      expect(find.text('خيمة كيهك'), findsNothing);
      expect(find.text('أرباع ومردّات المذبح'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
