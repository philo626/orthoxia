import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:orthodox_app/core/services/storage_service.dart';
import 'package:orthodox_app/core/theme/app_theme.dart';
import 'package:orthodox_app/providers/spiritual_tracker_provider.dart';
import 'package:orthodox_app/providers/theme_provider.dart';
import 'package:orthodox_app/views/spiritual_tracker/spiritual_tracker_view.dart';
import 'package:orthodox_app/views/spiritual_tracker/widgets/spiritual_notebook_components.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Sacred Illuminated Spiritual Notebook («نوتتي الروحية»)', () {
    test('Bespoke Spiritual Notebook artwork exists and Provider handles mood, past days, prayer requests & 30-day summary', () async {
      final art = File('assets/images/home_spiritual_notebook.jpg');
      expect(art.existsSync(), isTrue);
      expect(art.lengthSync(), greaterThan(30000));

      SharedPreferences.setMockInitialValues({});
      await StorageService().init();
      final prov = SpiritualTrackerProvider();

      // 1. Heart mood + past-day logging
      final yesterdayIso = DateFormat('yyyy-MM-dd')
          .format(DateTime.now().subtract(const Duration(days: 1)));
      prov.toggleAgpeyaHourForDate(yesterdayIso, 'prime');
      prov.setHeartMoodForDate(yesterdayIso, 'grateful');
      prov.setHeartMoodForDate(prov.todayIso, 'anxious');
      prov.toggleBibleForDate(prov.todayIso);

      expect(prov.logForDate(yesterdayIso).completedAgpeyaHourIds, contains('prime'));
      expect(prov.logForDate(yesterdayIso).heartMood, 'grateful');
      expect(prov.todayLog.heartMood, 'anxious');
      expect(prov.todayLog.bibleChaptersRead, 1);

      // 2. Encrypted Personal Prayer Requests & Answered Thanksgiving Vault
      await prov.addPrayerRequest('سلام لبيتي وأسرتي');
      expect(prov.activePrayerRequests.length, 1);
      expect(prov.answeredPrayerRequests, isEmpty);

      final reqId = prov.activePrayerRequests.first.id;
      await prov.markPrayerAnswered(reqId, thanksgivingNote: 'المجد لله على سلامه العجيب');
      expect(prov.activePrayerRequests, isEmpty);
      expect(prov.answeredPrayerRequests.length, 1);
      expect(prov.answeredPrayerRequests.first.thanksgivingNote, contains('المجد لله'));

      // 3. 28-day calendar & 30-day Pre-Confession Mirror summary
      expect(prov.last28DaysLogs.length, 28);
      final summary = prov.getLast30DaysSummary();
      expect(summary.activeDays, greaterThanOrEqualTo(2));
      expect(summary.totalAgpeyaPrayers, 1);
      expect(summary.totalBibleChapters, 1);
      expect(summary.answeredPrayersCount, 1);
    });

    testWidgets('SpiritualTrackerView renders Living Lamp, Heart Mood balm, 28-day toggle, Retreat & Mirror cleanly on 360px Dark & Light', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
        await StorageService().setUserName('مينا بطرس');
      });

      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0; // 360dp wide
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final mode in [AppThemeMode.darkGold, AppThemeMode.lightParchment]) {
        await tester.runAsync(() async {
          await StorageService().init();
          await StorageService().saveSpiritualLogs([]);
          await StorageService().savePersonalPrayerRequests([]);
          await StorageService().setUserName('مينا بطرس');
        });
        final tracker = SpiritualTrackerProvider();
        await tester.pumpWidget(
          MultiProvider(
            key: ValueKey(mode),
            providers: [
              ChangeNotifierProvider(create: (_) => ThemeProvider()),
              ChangeNotifierProvider.value(value: tracker),
            ],
            child: MaterialApp(
              theme: AppTheme.getTheme(mode),
              home: const MediaQuery(
                data: MediaQueryData(
                  size: Size(360, 780),
                  textScaler: TextScaler.linear(1.2),
                ),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: SpiritualTrackerView(),
                ),
              ),
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // 1. Hero + Sanctuary Lamp + Greeting
        expect(find.byType(SanctuaryLampWidget), findsOneWidget);
        expect(find.textContaining('رسالة تشجيع ليك النهاردة يا مينا'), findsOneWidget);

        // 2. Heart Mood Check-in -> reveals Pope Shenouda balm for 'محتاج هدوء'
        await tester.ensureVisible(find.text('محتاج هدوء'));
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tap(find.text('محتاج هدوء'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(tracker.todayLog.heartMood, 'anxious');
        expect(find.textContaining('قداسة البابا شنودة الثالث'), findsOneWidget);

        // 3. Toggle full real monthly calendar (1..28/29/30/31) with month navigation
        await tester.ensureVisible(find.text('الشهر كامل'));
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tap(find.text('الشهر كامل'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.textContaining('شهرك مع ربنا'), findsOneWidget);
        expect(find.byTooltip('الشهر السابق'), findsOneWidget);
        await tester.tap(find.byTooltip('الشهر السابق'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          Provider.of<SpiritualTrackerProvider>(
            tester.element(find.byType(SpiritualTrackerView)),
            listen: false,
          ).logsForMonth(2024, 2).length,
          29,
        );

        // 4. Open Quiet Breathing Retreat sheet & close cleanly
        await tester.ensureVisible(find.text('خلوة دقيقتين'));
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tap(find.text('خلوة دقيقتين'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.text('خلوة هدوء وصلاة يسوع'), findsOneWidget);
        Navigator.of(tester.element(find.text('خلوة هدوء وصلاة يسوع'))).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // 5. Open 30-Day Pre-Confession Mirror sheet & close cleanly
        await tester.ensureVisible(find.text('ملخص الشهر'));
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tap(find.text('ملخص الشهر'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.text('مرآة آخر ٣٠ يوماً (خاص بك فقط)'), findsOneWidget);
        Navigator.of(tester.element(find.text('مرآة آخر ٣٠ يوماً (خاص بك فقط)'))).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(tester.takeException(), isNull,
            reason: 'Overflow or exception in $mode');
      }
    });
  });
}
