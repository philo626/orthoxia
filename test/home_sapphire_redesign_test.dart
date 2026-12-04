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
import 'package:orthodox_app/core/theme/app_palette.dart';
import 'package:orthodox_app/core/theme/app_theme.dart';
import 'package:orthodox_app/core/widgets/sapphire_home_widgets.dart';
import 'package:orthodox_app/providers/audio_provider.dart';
import 'package:orthodox_app/providers/bible_provider.dart';
import 'package:orthodox_app/providers/books_provider.dart';
import 'package:orthodox_app/providers/church_mode_provider.dart';
import 'package:orthodox_app/providers/liturgy_provider.dart';
import 'package:orthodox_app/providers/spiritual_tracker_provider.dart';
import 'package:orthodox_app/providers/theme_provider.dart';
import 'package:orthodox_app/views/home/home_dashboard_view.dart';
import 'package:orthodox_app/views/main_navigation_shell.dart';
import 'package:orthodox_app/views/onboarding/auth_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Midnight Royal Sapphire Redesign («ليالي السماء»)', () {
    test('Offline Lottie celebration JSON asset is valid Bodymovin vector data', () {
      final f = File('assets/animations/prayer_complete_glow.json');
      expect(f.existsSync(), isTrue);
      final parsed = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      expect(parsed['v'], isNotEmpty);
      expect(parsed['layers'], isA<List>());
      expect((parsed['layers'] as List).length, greaterThanOrEqualTo(3));
    });

    test('SkyAtmosphere produces distinct greetings and prayers for morning vs night', () {
      final morning = SkyAtmosphere.forTime(DateTime(2026, 12, 4, 7, 30), firstName: 'كيرلس');
      expect(morning.greeting, contains('صباح السلام'));
      expect(morning.greeting, contains('كيرلس'));
      expect(morning.agpeyaHourId, 'prime');
      expect(morning.ctaLabel, 'ابدأ صلاة باكر');

      final vespers = SkyAtmosphere.forTime(DateTime(2026, 12, 4, 18, 15));
      expect(vespers.agpeyaHourId, 'vespers');
      expect(vespers.ctaLabel, 'ابدأ صلاة الغروب');

      final earlyNight = SkyAtmosphere.forTime(DateTime(2026, 12, 4, 19, 30));
      expect(earlyNight.agpeyaHourId, 'compline');
      expect(earlyNight.ctaLabel, 'ابدأ صلاة النوم');

      final night = SkyAtmosphere.forTime(DateTime(2026, 12, 4, 21, 30));
      expect(night.greeting, contains('مساء السلام'));
      expect(night.agpeyaHourId, 'compline');
      expect(night.ctaLabel, 'ابدأ صلاة النوم');
      expect(night.isNightSky, isTrue);
    });

    test('Default dark palette is Midnight Royal Sapphire & Soft Gold', () {
      final theme = AppTheme.getTheme(AppThemeMode.darkGold);
      final palette = theme.extension<AppPalette>();
      expect(palette, isNotNull);
      expect(palette!.canvas, const Color(0xFF0A1020));
      expect(palette.gold, const Color(0xFFEAC774));
    });

    testWidgets('HomeDashboardView & MainNavigationShell render Concept #2 cleanly without overflow', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
        await StorageService().setNotificationPromptShown(true);
        await CopticCalendarService.ensureLectionaryLoaded();
        await PatronSaintService.ensureLoaded();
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
            ChangeNotifierProvider(create: (_) => SpiritualTrackerProvider()),
            ChangeNotifierProvider(create: (_) => BibleProvider()),
            ChangeNotifierProvider(create: (_) => BooksProvider()),
            ChangeNotifierProvider(create: (_) => LiturgyProvider()),
            ChangeNotifierProvider(create: (_) => ChurchModeProvider()),
          ],
          child: MaterialApp(
            theme: AppTheme.getTheme(AppThemeMode.darkGold),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: MainNavigationShell(),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 950));

      expect(find.byType(HomeDashboardView), findsOneWidget);
      expect(find.byType(AnimatedProgressRing), findsOneWidget);
      expect(find.text('الخولاجي المقدس والقداسات'), findsOneWidget);
      expect(find.text('القطمارس اليومي'), findsOneWidget);
      expect(find.text('السنكسار اليومي'), findsOneWidget);
      expect(find.text('الأجبية'), findsOneWidget);
      expect(find.text('نوتتي الروحية'), findsOneWidget);
      expect(find.text('خلوة ٥ دقايق'), findsOneWidget);

      // Verify Floating Glass Navigation Bar tabs exist (including 5th tab «نوتتي»)
      expect(find.text('يومي'), findsOneWidget);
      expect(find.text('صلواتي'), findsOneWidget);
      expect(find.text('الكتاب'), findsOneWidget);
      expect(find.text('الألحان'), findsOneWidget);
      expect(find.text('نوتتي'), findsOneWidget);
      expect(find.text('افتح نوتتي الروحية ✦'), findsOneWidget);

      // Scroll Home smoothly to verify Parallax ScrollController works cleanly
      await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -320));
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Harmonized AuthView renders Royal Sapphire login cleanly without overflow', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
        await PatronSaintService.ensureLoaded();
      });

      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
            ChangeNotifierProvider(create: (_) => ChurchModeProvider()),
          ],
          child: MaterialApp(
            theme: AppTheme.getTheme(AppThemeMode.darkGold),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: AuthView(),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));

      expect(find.text('فرد من الشعب'), findsOneWidget);
      expect(find.text('أب كاهن'), findsOneWidget);
      expect(find.text('تسجيل الدخول'), findsWidgets);

      await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -240));
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull);
    });
  });
}
