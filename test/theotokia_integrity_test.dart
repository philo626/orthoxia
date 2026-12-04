import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:orthodox_app/core/services/storage_service.dart';
import 'package:orthodox_app/core/theme/app_theme.dart';
import 'package:orthodox_app/models/hymn_model.dart';
import 'package:orthodox_app/providers/audio_provider.dart';
import 'package:orthodox_app/providers/theme_provider.dart';
import 'package:orthodox_app/views/hymns/hymn_detail_view.dart';
import 'package:orthodox_app/views/liturgical/tasbeha_pascha_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Theotokia Lyrics & Coptic Font Integrity', () {
    test('All 12 Theotokias in hymns.json have accurate, complete, non-truncated verses', () {
      final raw = File('assets/data/hymns.json').readAsStringSync();
      final hymns = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();

      // No stale placeholder recordings anywhere
      for (final h in hymns) {
        final recs = (h['recordings'] as List? ?? []);
        for (final r in recs) {
          expect(
            (r as Map<String, dynamic>)['youtube_id'],
            isNot('r8W1q6p3T2s'),
            reason: 'Stale placeholder youtube_id in ${h['id']}',
          );
        }
      }

      final byId = {for (final h in hymns) h['id'] as String: h};

      // 1. Sunday Theotokia Piece 7 (Cemoty) must start directly at Cemoty, not Shere
      final cemoty = byId['sunday-theotokia7-cemoty']!;
      final cemotyVerses = (cemoty['verses'] as List).cast<Map<String, dynamic>>();
      expect(cemotyVerses.length, 7);
      expect(cemotyVerses.first['arabized'], contains('سيموتي'));
      expect(cemotyVerses.first['arabic'], contains('مَدْعُوَّةٌ'));
      expect(cemotyVerses.first['coptic'], contains('Ⲥⲉⲙⲟⲩϯ'));

      // 2. Sunday Theotokia Piece 15 must translate ⲡⲓⲓ̀ⲗⲁⲥⲧⲏⲣⲓⲟⲛ as الغطاء (الكفارة)
      final p15 = byId['sunday-theotokia15']!;
      final p15Ar = (p15['verses'] as List)
          .map((v) => (v as Map<String, dynamic>)['arabic'] as String)
          .join('\n');
      expect(p15Ar, contains('الْغِطَاءَ'));

      // 3. No truncated '...' refrains or digits inside Coptic in any Theotokia
      final theos = hymns.where((h) =>
          (h['id'] as String).contains('theotok') ||
          (h['title_ar'] as String? ?? '').contains('ثيؤطوك'));
      expect(theos.length, 12);

      for (final h in theos) {
        final verses = (h['verses'] as List).cast<Map<String, dynamic>>();
        expect(verses, isNotEmpty, reason: '${h['id']} should have verses');
        for (final v in verses) {
          final ar = v['arabic'] as String? ?? '';
          final ab = v['arabized'] as String? ?? '';
          final co = v['coptic'] as String? ?? '';
          expect(ar.contains('...'), isFalse,
              reason: 'Truncated Arabic refrain in ${h['id']}: $ar');
          expect(ab.contains('...'), isFalse,
              reason: 'Truncated Arabized refrain in ${h['id']}: $ab');
          expect(RegExp(r'[0-9]').hasMatch(co), isFalse,
              reason: 'Digit typo inside Coptic in ${h['id']}: $co');
        }
      }
    });

    test('tasbeha_pascha_complete.json has zero Latin Franco arabized, zero HTML entities, and aligned lines', () {
      final raw = File('assets/data/tasbeha_pascha_complete.json').readAsStringSync();
      expect(RegExp(r'&#\d+;').hasMatch(raw), isFalse,
          reason: 'No raw numeric HTML entities should remain');

      final data = jsonDecode(raw) as Map<String, dynamic>;
      final latinWord = RegExp(r'[A-Za-z]{2,}');

      for (final key in [
        'tasbeha',
        'weekday_tasbeha',
        'kiahk_tasbeha',
        'seasonal_doxologies',
      ]) {
        final list = (data[key] as List).cast<Map<String, dynamic>>();
        expect(list, isNotEmpty);
        for (int i = 0; i < list.length; i++) {
          final item = list[i];
          final ab = item['arabized'] as String? ?? '';
          final title = item['title'] as String? ?? '';
          expect(
            latinWord.hasMatch(ab),
            isFalse,
            reason: 'Latin Franco found in $key[$i] ($title): ${ab.substring(0, ab.length.clamp(0, 60))}',
          );
          expect(
            RegExp(r'[A-Za-z]{3,}').hasMatch(title),
            isFalse,
            reason: 'Untranslated English title in $key[$i]: $title',
          );
        }
      }

      // Annual Sunday Theotokia (tasbeha[10]) must be full Sunday Theotokia (not 2-line stub)
      final annual = (data['tasbeha'] as List).cast<Map<String, dynamic>>();
      final sunTheo = annual[10];
      expect(sunTheo['arabized'], contains('سيموتي إيرو ذيكيؤس'));
      expect(sunTheo['arabic'], contains('القطعة الأولى'));
      final sunArLines = (sunTheo['arabic'] as String)
          .split('\n')
          .where((l) => l.trim().isNotEmpty)
          .length;
      final sunCoLines = (sunTheo['coptic'] as String)
          .split('\n')
          .where((l) => l.trim().isNotEmpty)
          .length;
      final sunAbLines = (sunTheo['arabized'] as String)
          .split('\n')
          .where((l) => l.trim().isNotEmpty)
          .length;
      expect(sunArLines, greaterThan(100));
      expect(sunArLines, sunCoLines);
      expect(sunArLines, sunAbLines);

      // All 24 weekday_tasbeha entries must be 1-to-1 line-aligned for stanza cards
      final weekdays = (data['weekday_tasbeha'] as List).cast<Map<String, dynamic>>();
      expect(weekdays.length, 24);
      for (final item in weekdays) {
        final arL = (item['arabic'] as String)
            .split('\n')
            .where((l) => l.trim().isNotEmpty)
            .length;
        final coL = (item['coptic'] as String)
            .split('\n')
            .where((l) => l.trim().isNotEmpty)
            .length;
        final abL = (item['arabized'] as String)
            .split('\n')
            .where((l) => l.trim().isNotEmpty)
            .length;
        expect(arL, coL, reason: 'Line mismatch in ${item['title']}');
        expect(arL, abL, reason: 'Arabized line mismatch in ${item['title']}');
      }
    });

    testWidgets('HymnDetailView renders Saturday Theotokia with Coptic fontFamily and piece headers', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
      });

      final raw = File('assets/data/hymns.json').readAsStringSync();
      final hymns = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      final satMap = hymns.firstWhere((h) => h['id'] == 'saturday-theotokia');
      final satHymn = Hymn.fromJson(satMap);

      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
            ChangeNotifierProvider(create: (_) => AudioProvider()),
          ],
          child: MaterialApp(
            theme: AppTheme.getTheme(AppThemeMode.darkGold),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: HymnDetailView(hymn: satHymn),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Piece 1 header should be stripped of raw ++ markers
      expect(find.text('اَلْقِطْعَةُ اَلْأُولَى'), findsOneWidget);
      expect(find.text('++ اَلْقِطْعَةُ اَلْأُولَى: ++'), findsNothing);

      // Verify Coptic text uses bundled 'Coptic' fontFamily
      final copticTexts = tester
          .widgetList<Text>(find.byType(Text))
          .where((t) => t.style?.fontFamily == 'Coptic')
          .toList();
      expect(copticTexts, isNotEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TasbehaPaschaView renders aligned stanza cards with Coptic fontFamily', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
      });

      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
            ChangeNotifierProvider(create: (_) => AudioProvider()),
          ],
          child: MaterialApp(
            theme: AppTheme.getTheme(AppThemeMode.darkGold),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: TasbehaPaschaView(),
            ),
          ),
        ),
      );

      for (int i = 0; i < 25; i++) {
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 150));
        });
        await tester.pump();
        if (find.byType(DropdownButton<String>).evaluate().isNotEmpty) {
          break;
        }
      }

      // Open the Psalmody Type dropdown and pick Weekday Theotokias ('ثيؤطوكيات أيام الأسبوع')
      final modeDropdown = find.byType(DropdownButton<String>);
      expect(modeDropdown, findsOneWidget);
      await tester.tap(modeDropdown);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final weekdaysOption = find.textContaining('ثيؤطوكيات أيام الأسبوع').last;
      await tester.tap(weekdaysOption);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Verify aligned piece header & Arabic-script arabized & Coptic font
      expect(find.text('القطعة الأولى'), findsWidgets);
      expect(find.textContaining('تي هويتي'), findsWidgets);
      final copticTexts = tester
          .widgetList<Text>(find.byType(Text))
          .where((t) => t.style?.fontFamily == 'Coptic')
          .toList();
      expect(copticTexts, isNotEmpty);
      expect(tester.takeException(), isNull);
    });
  });
}
