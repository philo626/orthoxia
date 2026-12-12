import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:orthodox_app/core/services/priest_ministry_service.dart';
import 'package:orthodox_app/core/services/storage_service.dart';
import 'package:orthodox_app/providers/church_mode_provider.dart';
import 'package:orthodox_app/providers/liturgy_provider.dart';
import 'package:orthodox_app/providers/theme_provider.dart';
import 'package:orthodox_app/views/priest/priest_altar_hub_view.dart';
import 'package:orthodox_app/views/priest/priest_home_dashboard_view.dart';
import 'package:orthodox_app/views/priest/priest_pastoral_care_view.dart';
import 'package:orthodox_app/views/priest/priest_pocket_prayers_view.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('1. Priestly Ministry Engine — Rubric, Pocket Prayers, Sermons & Reminders', () {
    test('Computes canonical Seasonal Litany, Adam/Watos, and Tune across the Coptic year', () {
      // Dec 12, 2026 = Saturday (Watos), 3 Kiahk -> Plants litany & Kiahk tune
      final kiahk = PriestMinistryService.getTodayAltarRubric(DateTime(2026, 12, 12));
      expect(kiahk.adamOrWatosAr, contains('واطس'));
      expect(kiahk.seasonalLitanyAr, 'أوشية الزروع والعشب');
      expect(kiahk.tuneTypeAr, contains('الكيهكي'));

      // July 20, 2026 = Monday (Adam), Epep -> Waters litany
      final waters = PriestMinistryService.getTodayAltarRubric(DateTime(2026, 7, 20));
      expect(waters.adamOrWatosAr, contains('آدام'));
      expect(waters.seasonalLitanyAr, 'أوشية المياه');

      // March 15, 2027 = Monday (Adam), Paremhat -> Winds/Air litany
      final winds = PriestMinistryService.getTodayAltarRubric(DateTime(2027, 3, 15));
      expect(winds.seasonalLitanyAr, 'أوشية الأهوية وثمار الأرض');
    });

    test('Contains all 6 Pocket Prayers, 8 Sermon Templates, and 6 Good Shepherd Quotes', () {
      expect(PriestMinistryService.pocketPrayers.length, 6);
      for (final p in PriestMinistryService.pocketPrayers) {
        expect(p.title.isNotEmpty, isTrue);
        expect(p.sections.isNotEmpty, isTrue);
      }

      expect(PriestMinistryService.sermonTemplates.length, 8);
      for (final t in PriestMinistryService.sermonTemplates) {
        expect(t.points.length, greaterThanOrEqualTo(3));
        expect(t.patristicQuote.isNotEmpty, isTrue);
        expect(t.toDraftBody(), contains(t.scriptureRef));
      }

      expect(PriestMinistryService.shepherdQuotes.length, greaterThanOrEqualTo(6));
      final todayQ = PriestMinistryService.getTodayShepherdQuote(DateTime(2026, 12, 12));
      expect(todayQ.quote.isNotEmpty, isTrue);
    });

    test('Persists Priest Quick Pastoral Reminders cleanly', () async {
      final item = PriestQuickReminder(
        id: 'rem_1',
        text: 'افتقاد عم جرجس في المستشفى الساعة ٥',
        category: 'افتقاد',
        createdAtIso: DateTime(2026, 12, 12).toIso8601String(),
      );
      await PriestMinistryService.saveReminders([item]);
      final loaded = await PriestMinistryService.loadReminders();
      expect(loaded.length, 1);
      expect(loaded.first.text, contains('عم جرجس'));
    });

    test('Both bespoke Priestly Neo-Coptic banners exist on disk', () {
      expect(File('assets/images/banner_priest_altar.jpg').existsSync(), isTrue);
      expect(File('assets/images/banner_priest_pastoral.jpg').existsSync(), isTrue);
    });
  });

  group('2. 360dp Zero-Overflow Widget Smoke Tests for Upgraded Priest Portal', () {
    Future<void> pumpPriest(WidgetTester tester, Widget child) async {
      await tester.runAsync(() async {
        await StorageService().init();
      });
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
            ChangeNotifierProvider(create: (_) => ChurchModeProvider()),
            ChangeNotifierProvider(create: (_) => LiturgyProvider()),
          ],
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

    testWidgets('PriestHomeDashboardView renders Rubric, KPIs, Pocket Prayers & Consolation with 0 overflow', (tester) async {
      await pumpPriest(
        tester,
        PriestHomeDashboardView(onNavigateTab: (tab, {subTab}) {}),
      );
      expect(find.text('مصباح المذبح — دليل طقس اليوم تلقائياً'), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, -450));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('حقيبة صلوات قدس أبونا السريعة'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('PriestAltarHubView renders decluttered Bento Altar Hub with 0 overflow', (tester) async {
      await pumpPriest(tester, const PriestAltarHubView());
      expect(find.text('الخولاجي المقدس ومكتبة المذبح'), findsOneWidget);
      expect(find.text('القداس الباسيلي'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('PriestPocketPrayersView & Reader render cleanly at 360dp', (tester) async {
      await pumpPriest(tester, const PriestPocketPrayersView());
      expect(find.text('صلاة على مريض (في البيت أو المستشفى)'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await pumpPriest(
        tester,
        PriestPocketPrayerReaderView(
          prayer: PriestMinistryService.pocketPrayers.first,
        ),
      );
      expect(find.text('١. البدء وصلاة الشكر'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('PriestPastoralCareView renders Banners & 8 Sermon Templates cleanly at 360dp', (tester) async {
      final notifier = ValueNotifier<int>(2);
      addTearDown(notifier.dispose);
      await pumpPriest(tester, PriestPastoralCareView(externalTabNotifier: notifier));
      expect(find.text('أسماء الذكر على المذبح المقدس'), findsOneWidget);

      await tester.tap(find.text('تحضير العظات'));
      await tester.pumpAndSettle();
      expect(find.text('مساعد تحضير العظات والكرازة'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
