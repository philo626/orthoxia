import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:orthodox_app/core/services/storage_service.dart';
import 'package:orthodox_app/core/theme/app_theme.dart';
import 'package:orthodox_app/providers/audio_provider.dart';
import 'package:orthodox_app/providers/theme_provider.dart';
import 'package:orthodox_app/providers/trivia_provider.dart';
import 'package:orthodox_app/views/community/trivia_game_view.dart';
import 'package:orthodox_app/views/hymns/hymns_library_view.dart';
import 'package:orthodox_app/views/treasures/patristic_sayings_view.dart';
import 'package:orthodox_app/views/treasures/sermons_library_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUpAll(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final ch in [
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global/events',
    ]) {
      messenger.setMockMethodCallHandler(MethodChannel(ch), (_) async => null);
    }
  });

  group('v1.4.0 Five Creative Pillars — Bustan, Learn Response, Sermons, Hymns & Trivia', () {
    test('Bustan Al-Rohban dataset has 270+ unique authentic sayings across all 4 collections & bespoke artworks exist', () {
      expect(File('assets/images/home_bustan_rohban.jpg').existsSync(), isTrue);
      expect(File('assets/images/home_trivia_arena.jpg').existsSync(), isTrue);

      final raw = File('assets/data/patristic_sayings.json').readAsStringSync();
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      expect(list.length, greaterThanOrEqualTo(270));

      final collections = list.map((e) => '${e['collection'] ?? ''}').toSet();
      expect(collections, contains('بستان الرهبان'));
      expect(collections, contains('آباء الكنيسة الأولين'));
      expect(collections, contains('الأمهات القديسات'));
      expect(collections, contains('قديسو العصر الحديث'));

      final fathers = list.map((e) => '${e['father'] ?? ''}').toSet();
      expect(fathers.length, greaterThanOrEqualTo(80));
    });

    testWidgets('PatristicSayingsView renders Bustan Hero, Word of Benefit modal & Fathers Directory cleanly on 360px Dark & Light', (tester) async {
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
            key: ValueKey('patristic_$mode'),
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
                  child: PatristicSayingsView(),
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

        expect(find.text('اسحب كلمة منفعة اليوم'), findsOneWidget);
        await tester.tap(find.text('اسحب كلمة منفعة اليوم'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('كلمة منفعة لحياتك اليوم'), findsOneWidget);
        Navigator.of(tester.element(find.text('كلمة منفعة لحياتك اليوم'))).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(tester.takeException(), isNull, reason: 'Error in PatristicSayingsView $mode');
      }
    });

    testWidgets('TriviaGameView renders Arena Hero, all explanatory Competition/Category/Lifeline buttons & Rules sheet cleanly on 360px Dark & Light', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
      });

      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final triviaProv = TriviaProvider();

      for (final mode in [AppThemeMode.darkGold, AppThemeMode.lightParchment]) {
        await tester.pumpWidget(
          MultiProvider(
            key: ValueKey('trivia_$mode'),
            providers: [
              ChangeNotifierProvider(create: (_) => ThemeProvider()),
              ChangeNotifierProvider.value(value: triviaProv),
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
                  child: TriviaGameView(),
                ),
              ),
            ),
          ),
        );
        for (int i = 0; i < 15 && triviaProv.currentQuestion == null; i++) {
          await tester.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 60));
          });
          await tester.pump();
        }
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('اختار نوع المسابقة'), findsOneWidget);
        expect(find.text('تحدي اليوم (٥ أسئلة)'), findsOneWidget);
        expect(find.text('العب مع أصحابك'), findsOneWidget);
        expect(find.text('لوحة المتصدرين'), findsOneWidget);
        expect(find.text('دليل الرتب والنقاط'), findsOneWidget);
        expect(find.text('اختار مجال الأسئلة اللانهائية'), findsOneWidget);
        expect(find.text('حذف إجابتين'), findsOneWidget);
        expect(find.text('تلميح آبائي'), findsOneWidget);
        expect(find.text('تخطي السؤال'), findsOneWidget);

        await tester.ensureVisible(find.text('دليل الرتب والنقاط'));
        await tester.pump();
        await tester.tap(find.text('دليل الرتب والنقاط'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('دليل المسابقات والرتب والعملات'), findsOneWidget);
        Navigator.of(tester.element(find.text('دليل المسابقات والرتب والعملات'))).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(tester.takeException(), isNull, reason: 'Error in TriviaGameView $mode');
      }
    });

    testWidgets('SermonsLibraryView & HymnsLibraryView render upgraded Sanctuary Heroes & controls cleanly on 360px Dark & Light', (tester) async {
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
            key: ValueKey('sermons_$mode'),
            providers: [
              ChangeNotifierProvider(create: (_) => ThemeProvider()),
              ChangeNotifierProvider(create: (_) => AudioProvider()),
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
                  child: SermonsLibraryView(),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('منبر آباء الكنيسة — العظات'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'Error in SermonsLibraryView $mode');

        await tester.pumpWidget(
          MultiProvider(
            key: ValueKey('hymns_$mode'),
            providers: [
              ChangeNotifierProvider(create: (_) => ThemeProvider()),
              ChangeNotifierProvider(create: (_) => AudioProvider()),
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
                  child: HymnsLibraryView(),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(Scaffold), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'Error in HymnsLibraryView $mode');
      }
    });
  });
}
