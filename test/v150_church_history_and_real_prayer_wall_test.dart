import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:orthodox_app/core/services/storage_service.dart';
import 'package:orthodox_app/core/theme/app_theme.dart';
import 'package:orthodox_app/providers/prayer_wall_provider.dart';
import 'package:orthodox_app/providers/theme_provider.dart';
import 'package:orthodox_app/views/community/prayer_wall_view.dart';
import 'package:orthodox_app/views/treasures/church_history_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('v1.5.0 — Expanded Church History Encyclopedia & 100% Real Prayer Wall', () {
    test('church_history_encyclopedia.json has 6 eras, 38 rich stations, 4 councils, 16 popes & 10 monasteries', () {
      final f = File('assets/data/church_history_encyclopedia.json');
      expect(f.existsSync(), isTrue);
      final data = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;

      final eras = data['eras'] as List;
      final stations = data['stations'] as List;
      final councils = data['councils'] as List;
      final popes = data['landmarkPopes'] as List;
      final monasteries = data['monasteries'] as List;

      expect(eras.length, 6);
      expect(stations.length, greaterThanOrEqualTo(36));
      expect(councils.length, 4);
      expect(popes.length, greaterThanOrEqualTo(15));
      expect(monasteries.length, greaterThanOrEqualTo(10));

      for (final s in stations) {
        expect('${s['title']}'.trim(), isNotEmpty);
        expect('${s['summary']}'.trim().length, greaterThan(80));
        expect((s['keyFacts'] as List).length, greaterThanOrEqualTo(2));
      }
    });

    testWidgets('PrayerWallProvider has ZERO fake seeded requests and PrayerWallView shows welcoming authentic empty state cleanly', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
      });

      final prov = PrayerWallProvider();
      expect(prov.requests, isEmpty, reason: 'Prayer wall must NEVER contain fake seeded users');

      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final mode in [AppThemeMode.darkGold, AppThemeMode.lightParchment]) {
        await tester.pumpWidget(
          MultiProvider(
            key: ValueKey('pw_$mode'),
            providers: [
              ChangeNotifierProvider(create: (_) => ThemeProvider()),
              ChangeNotifierProvider.value(value: prov),
            ],
            child: MaterialApp(
              theme: AppTheme.getTheme(mode),
              home: const MediaQuery(
                data: MediaQueryData(
                  size: Size(360, 780),
                  textScaler: TextScaler.linear(1.15),
                ),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: PrayerWallView(),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.textContaining('مريم عادل'), findsNothing);
        expect(find.textContaining('مينا كمال'), findsNothing);
        expect(find.text('حائط الصلاة مفتوح لأول طلبة حقيقية ☦'), findsOneWidget);
        expect(find.text('ارفع أول طلبة صلاة الآن'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'Error in PrayerWallView $mode');
      }
    });

    testWidgets('ChurchHistoryView renders all 4 organized tabs and opens Station Deep Reader cleanly on 360px Dark & Light', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
      });

      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final mode in [AppThemeMode.darkGold, AppThemeMode.lightParchment]) {
        await tester.pumpWidget(
          MultiProvider(
            key: ValueKey('hist_$mode'),
            providers: [ChangeNotifierProvider(create: (_) => ThemeProvider())],
            child: MaterialApp(
              theme: AppTheme.getTheme(mode),
              home: const MediaQuery(
                data: MediaQueryData(
                  size: Size(360, 780),
                  textScaler: TextScaler.linear(1.15),
                ),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: ChurchHistoryView(),
                ),
              ),
            ),
          ),
        );
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 120));
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.text('الخط الزمني'), findsOneWidget);
        expect(find.text('المجامع'), findsOneWidget);
        expect(find.text('بطاركة خالدون'), findsOneWidget);
        expect(find.text('الأديرة'), findsOneWidget);

        // Switch through Councils, Popes, Monasteries tabs cleanly
        await tester.tap(find.text('المجامع'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('مجمع نيقية المسكوني الأول'), findsOneWidget);

        await tester.tap(find.text('بطاركة خالدون'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('القديس مارمرقس الإنجيلي'), findsOneWidget);

        await tester.tap(find.text('الأديرة'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('دير القديس الأنبا أنطونيوس'), findsOneWidget);

        // Back to Timeline & open first station Deep Reader sheet
        await tester.tap(find.text('الخط الزمني'));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.ensureVisible(find.text('رحلة العائلة المقدسة إلى أرض مصر'));
        await tester.pump();
        await tester.tap(find.text('رحلة العائلة المقدسة إلى أرض مصر'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('حقائق تاريخية هامة'), findsOneWidget);
        Navigator.of(tester.element(find.text('حقائق تاريخية هامة'))).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(tester.takeException(), isNull, reason: 'Error in ChurchHistoryView $mode');
      }
    });
  });
}
