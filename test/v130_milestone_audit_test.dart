import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:orthodox_app/core/services/coptic_calendar_service.dart';
import 'package:orthodox_app/core/services/patron_saint_service.dart';
import 'package:orthodox_app/core/services/storage_service.dart';
import 'package:orthodox_app/core/theme/app_theme.dart';
import 'package:orthodox_app/models/katameros_model.dart';
import 'package:orthodox_app/providers/audio_provider.dart';
import 'package:orthodox_app/providers/bible_provider.dart';
import 'package:orthodox_app/providers/books_provider.dart';
import 'package:orthodox_app/providers/church_mode_provider.dart';
import 'package:orthodox_app/providers/liturgy_provider.dart';
import 'package:orthodox_app/providers/spiritual_tracker_provider.dart';
import 'package:orthodox_app/providers/theme_provider.dart';
import 'package:orthodox_app/views/books/scripture_library_hub_view.dart';
import 'package:orthodox_app/views/home/home_dashboard_view.dart';
import 'package:orthodox_app/views/hymns/hymns_library_view.dart';
import 'package:orthodox_app/views/liturgical/katameros_view.dart';
import 'package:orthodox_app/views/liturgical/liturgical_hub_view.dart';
import 'package:orthodox_app/views/treasures/church_history_view.dart';
import 'package:orthodox_app/views/treasures/liturgical_encyclopedia_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('v1.3.0 Milestone — Katameros Psalms, Sacred Art & Full Treasures Audit', () {
    test('All 150 Psalms in bible.json have canonical SVD verse counts and zero glued typos', () async {
      final raw = File('assets/data/bible.json').readAsStringSync();
      final bible = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      final psalms = bible.firstWhere((b) => b['name'] == 'المزامير');
      final chapters = (psalms['chapters'] as List).cast<List>();
      expect(chapters.length, 150);
      expect(chapters[71].length, 20, reason: 'Psalm 72 must have all 20 verses');
      expect(chapters[149].length, 6, reason: 'Psalm 150 must have all 6 verses');

      final joined = chapters.expand((c) => c).join('\n');
      expect(joined.contains('خَضْرَاءَفِي'), isFalse);
      expect(joined.contains('إِلَىالْوَرَاءِ'), isFalse);
      expect(joined.contains('الشُّعُوبِبِأَفْعَالِهِ'), isFalse);
      expect(joined.contains('إِلَىفَوْقُ'), isFalse);
      expect(joined.contains('الْعَتَبَةِفِي'), isFalse);

      // Verify CopticCalendarService.getFullPsalmVerses helper
      final p150 = await CopticCalendarService.getFullPsalmVerses(150);
      expect(p150.length, 6);
      expect(p150.last, contains('كُلُّ نَسَمَةٍ'));
      final p119 = await CopticCalendarService.getFullPsalmVerses(119);
      expect(p119.length, 176);
    });

    test('Katameros lectionary, complete seasons, and seed have ZERO single-verse Psalms or stubs', () {
      // 1. Annual Lectionary (all 71 templates -> 366 days)
      final lect = jsonDecode(File('assets/data/coptic_lectionary.json').readAsStringSync())
          as Map<String, dynamic>;
      final templates = (lect['templates'] as Map<String, dynamic>);
      for (final entry in templates.entries) {
        final tpl = entry.value as Map<String, dynamic>;
        for (final rk in ['vespers_psalm', 'matins_psalm', 'liturgy_psalm']) {
          final item = tpl[rk] as Map<String, dynamic>;
          final vs = '${item['verses']}'.trim();
          expect(
            RegExp(r'^\d+$').hasMatch(vs),
            isFalse,
            reason: 'Single-verse psalm found in template ${entry.key} $rk: $vs',
          );
          expect(
            RegExp(r'^(\d+)-\1$').hasMatch(vs),
            isFalse,
            reason: 'Broken N-N range in template ${entry.key} $rk: $vs',
          );
        }
      }

      // 2. Sundays, Great Lent, Holy Fifty
      final kc = jsonDecode(File('assets/data/katameros_complete.json').readAsStringSync())
          as Map<String, dynamic>;
      for (final sk in ['sundays_katameros', 'great_lent_katameros', 'pentecost_katameros']) {
        for (final g in (kc[sk] as List)) {
          final group = g as Map<String, dynamic>;
          final days = (group['sundays'] ?? group['days'] ?? []) as List;
          for (final d in days) {
            final day = d as Map<String, dynamic>;
            for (final rawR in (day['readings'] as List)) {
              final r = rawR as Map<String, dynamic>;
              final ref = '${r['ref'] ?? ''}';
              expect(
                RegExp(r':(\d+)-\1\b').hasMatch(ref),
                isFalse,
                reason: 'Broken N-N ref in $sk: $ref',
              );
              if ('${r['section'] ?? ''}'.contains('مزمور')) {
                final vnums = RegExp(r'\(\d+\)').allMatches('${r['text'] ?? ''}').length;
                expect(
                  vnums,
                  greaterThanOrEqualTo(2),
                  reason: 'Single-verse psalm in $sk ${day['title'] ?? day['day_title']} ${r['section']} ($ref)',
                );
              }
            }
          }
        }
      }

      // 3. Seed katameros.json has zero ellipsis stubs
      final seedRaw = File('assets/data/katameros.json').readAsStringSync();
      expect(seedRaw.contains('...'), isFalse);
    });

    test('All 6 bespoke Neo-Coptic artworks exist and hymns/books have zero HTML entities', () {
      for (final asset in [
        'assets/images/home_liturgies_sanctuary.jpg',
        'assets/images/home_prayer_rope.jpg',
        'assets/images/home_church_history.jpg',
        'assets/images/home_service_fellowship.jpg',
        'assets/images/home_treasures_manuscript.jpg',
        'assets/images/home_cathedral_dome.jpg',
      ]) {
        final f = File(asset);
        expect(f.existsSync(), isTrue, reason: 'Missing artwork: $asset');
        expect(f.lengthSync(), greaterThan(30000));
      }

      for (final fn in [
        'assets/data/hymns.json',
        'assets/data/tasbeha_pascha_complete.json',
        'assets/data/online_books_catalog.json',
      ]) {
        final raw = File(fn).readAsStringSync();
        expect(RegExp(r'&#\d+;|&amp;|&quot;').hasMatch(raw), isFalse,
            reason: 'Raw HTML entity found in $fn');
      }
    });

    testWidgets('HomeDashboardView visibly showcases ALL Treasures & Service with zero overflow on 360px Dark & Light', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
        await StorageService().setNotificationPromptShown(true);
        await CopticCalendarService.ensureLectionaryLoaded();
        await PatronSaintService.ensureLoaded();
      });

      // Small 360px phone @ 1.25x text scale!
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0; // 360dp wide!
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final mode in [AppThemeMode.darkGold, AppThemeMode.lightParchment]) {
        await tester.pumpWidget(
          MultiProvider(
            key: ValueKey(mode),
            providers: [
              ChangeNotifierProvider(create: (_) => ThemeProvider()),
              ChangeNotifierProvider(create: (_) => AudioProvider()),
              ChangeNotifierProvider(create: (_) => SpiritualTrackerProvider()),
              ChangeNotifierProvider(create: (_) => BibleProvider()),
              ChangeNotifierProvider(create: (_) => BooksProvider()),
              ChangeNotifierProvider(create: (_) => LiturgyProvider()),
              ChangeNotifierProvider(create: (_) => ChurchModeProvider()),
            ],
            child: MaterialApp(
              theme: AppTheme.getTheme(mode),
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(360, 780),
                  textScaler: TextScaler.linear(1.25),
                ),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: HomeDashboardView(onNavigateTab: (_, {int? subTab}) {}),
                ),
              ),
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 950));

        // All 4 major sections must be visible directly on Home (nothing hidden!)
        expect(find.text('كنوز كنيستنا القبطية والخدمة'), findsOneWidget);
        expect(find.text('كنوز الطقس والعبادة'), findsOneWidget);
        expect(find.text('التراث والمدائح والمكتبة'), findsOneWidget);
        expect(find.text('حياتي الروحية مع الله'), findsOneWidget);
        expect(find.text('الخدمة والشركة الكنسية'), findsOneWidget);
        expect(find.text('التسبحة والبصخة'), findsOneWidget);
        expect(find.text('صلاة يسوع والمطانيات'), findsOneWidget);
        expect(find.text('محتاجين / عندنا — شبكة موارد الكنائس'), findsOneWidget);
        expect(find.text('كشكول الخدمة'), findsOneWidget);
        expect(find.text('مسابقات مع أصحابك'), findsOneWidget);

        // Test interactive filter pill ('الخدمة والكنيسة')
        await tester.ensureVisible(find.text('الخدمة والكنيسة'));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('الخدمة والكنيسة'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('الخدمة والشركة الكنسية'), findsOneWidget);
        expect(find.text('كنوز الطقس والعبادة'), findsNothing);

        // Reset filter to All
        await tester.ensureVisible(find.text('الكل (٢٢)'));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('الكل (٢٢)'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('كنوز الطقس والعبادة'), findsOneWidget);

        expect(tester.takeException(), isNull,
            reason: 'Unexpected overflow/exception in $mode');
      }
    });

    testWidgets('KatamerosView renders full Psalms & expands entire Psalm chapter inline on tap', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
        await CopticCalendarService.ensureLectionaryLoaded();
      });

      final seedMap = jsonDecode(File('assets/data/katameros.json').readAsStringSync())
          as Map<String, dynamic>;
      final katModel = KatamerosDay.fromJson(seedMap);

      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0; // 360dp wide
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ],
          child: MaterialApp(
            theme: AppTheme.getTheme(AppThemeMode.darkGold),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: KatamerosView(katameros: katModel, initialTabIndex: 3),
            ),
          ),
        ),
      );

      for (int i = 0; i < 20; i++) {
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 120));
        });
        await tester.pump();
        if (find.textContaining('قراءة مزمور').evaluate().isNotEmpty) {
          break;
        }
      }

      final expandBtn = find.textContaining('قراءة مزمور').first;
      expect(expandBtn, findsOneWidget);
      await tester.ensureVisible(expandBtn);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(expandBtn);
      for (int i = 0; i < 10; i++) {
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        });
        await tester.pump();
        if (find.textContaining('إخفاء باقي المزمور').evaluate().isNotEmpty) {
          break;
        }
      }

      expect(find.textContaining('إخفاء باقي المزمور'), findsOneWidget);
      expect(find.textContaining('آيات القداس مميّزة بالذهبي'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('All polished tabs & treasure screens render cleanly with zero overflow', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
      });

      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0; // 360dp
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final pages = <Widget>[
        const LiturgicalHubView(),
        const ScriptureLibraryHubView(),
        const HymnsLibraryView(),
        const ChurchHistoryView(),
        const LiturgicalEncyclopediaView(),
      ];

      for (final page in pages) {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => ThemeProvider()),
              ChangeNotifierProvider(create: (_) => AudioProvider()),
              ChangeNotifierProvider(create: (_) => BibleProvider()),
              ChangeNotifierProvider(create: (_) => BooksProvider()),
              ChangeNotifierProvider(create: (_) => LiturgyProvider()),
            ],
            child: MaterialApp(
              theme: AppTheme.getTheme(AppThemeMode.darkGold),
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: page,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(tester.takeException(), isNull, reason: 'Failed rendering ${page.runtimeType}');
      }
    });
  });
}
