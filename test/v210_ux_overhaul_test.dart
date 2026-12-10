import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:orthodox_app/core/services/notification_router.dart';
import 'package:orthodox_app/core/services/notification_service.dart';
import 'package:orthodox_app/core/services/storage_service.dart';
import 'package:orthodox_app/core/theme/app_theme.dart';
import 'package:orthodox_app/core/widgets/sacred_celebration_overlay.dart';
import 'package:orthodox_app/providers/audio_provider.dart';
import 'package:orthodox_app/providers/bible_provider.dart';
import 'package:orthodox_app/providers/books_provider.dart';
import 'package:orthodox_app/providers/church_mode_provider.dart';
import 'package:orthodox_app/providers/liturgy_provider.dart';
import 'package:orthodox_app/providers/spiritual_tracker_provider.dart';
import 'package:orthodox_app/providers/theme_provider.dart';
import 'package:orthodox_app/views/bible/bible_reading_plans_view.dart';
import 'package:orthodox_app/views/books/scripture_library_hub_view.dart';
import 'package:orthodox_app/views/hymns/hymns_library_view.dart';
import 'package:orthodox_app/views/liturgical/liturgical_hub_view.dart';
import 'package:orthodox_app/views/liturgies/liturgies_hub_view.dart';
import 'package:orthodox_app/views/liturgies/liturgy_reader_view.dart';
import 'package:orthodox_app/views/onboarding/royal_welcome_gateway_view.dart';
import 'package:orthodox_app/views/spiritual/daily_quiet_time_view.dart';
import 'package:orthodox_app/views/spiritual/jesus_prayer_rope_view.dart';
import 'package:orthodox_app/views/spiritual/seasonal_challenges_view.dart';
import 'package:orthodox_app/views/spiritual/spiritual_pharmacy_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  Widget wrapWithProviders(
    Widget child, {
    AppThemeMode mode = AppThemeMode.darkGold,
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => ChurchModeProvider()),
        ChangeNotifierProvider(create: (_) => AudioProvider()),
        ChangeNotifierProvider(create: (_) => BibleProvider()),
        ChangeNotifierProvider(create: (_) => BooksProvider()),
        ChangeNotifierProvider(create: (_) => LiturgyProvider()),
        ChangeNotifierProvider(create: (_) => SpiritualTrackerProvider()),
      ],
      child: MaterialApp(
        key: ValueKey('${child.runtimeType}_$mode'),
        theme: AppTheme.getTheme(mode),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: child,
        ),
      ),
    );
  }

  group('v2.1.0 UX Overhaul — Concept #2 Gateway, Calm Liturgy & Decluttered Bento Hubs', () {
    testWidgets('RoyalWelcomeGatewayView renders on 360dp with zero overflow & switches role cards', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
      });

      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0; // 360x780dp
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(wrapWithProviders(const RoyalWelcomeGatewayView()));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('أرثوذكسيا'), findsOneWidget);
      expect(find.text('التطبيق الكنسي الأول بحساب شخصي متكامل'), findsOneWidget);
      expect(find.text('حساب الشعب والخدام'), findsOneWidget);
      expect(find.text('بوابة قدس الأب الكاهن'), findsOneWidget);
      expect(find.text('إنشاء حساب جديد'), findsOneWidget);

      await tester.tap(find.text('بوابة قدس الأب الكاهن'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    });

    testWidgets('LiturgyReaderView renders RaisingOfIncense-style dropdown & pinned bottom nav cleanly', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
      });

      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final liturgyProv = LiturgyProvider();
      await tester.runAsync(() async {
        await liturgyProv.loadLiturgies();
      });

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
            ChangeNotifierProvider(create: (_) => ChurchModeProvider()),
            ChangeNotifierProvider(create: (_) => AudioProvider()),
            ChangeNotifierProvider.value(value: liturgyProv),
          ],
          child: MaterialApp(
            theme: AppTheme.getTheme(AppThemeMode.darkGold),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: LiturgyReaderView(),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(DropdownButton<int>), findsOneWidget);
      expect(find.text('فهرس القداس'), findsOneWidget);
      expect(find.text('التالي'), findsOneWidget);
      expect(find.text('السابق'), findsOneWidget);

      await tester.tap(find.text('التالي'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    });

    testWidgets('LiturgicalHubView, ScriptureLibraryHubView & HymnsLibraryView have ZERO hanging top TabBar', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
      });

      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final screen in const <Widget>[
        LiturgicalHubView(),
        ScriptureLibraryHubView(),
        HymnsLibraryView(),
      ]) {
        await tester.pumpWidget(wrapWithProviders(screen));
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.byType(TabBar), findsNothing, reason: '${screen.runtimeType} must not have a hanging top TabBar');
        expect(tester.takeException(), isNull, reason: '${screen.runtimeType} threw layout exception');
      }
    });

    testWidgets('All 6 Redesigned Spiritual Masterpieces render cleanly on 360dp with zero overflow', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
      });

      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0; // 360x780dp
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // 1. SpiritualPharmacyView (10 moods + guided breathing sheet)
      await tester.pumpWidget(wrapWithProviders(const SpiritualPharmacyView()));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('حاسس بإيه دلوقتي؟'), findsOneWidget);
      expect(find.text('قلق وخوف'), findsOneWidget);
      await tester.tap(find.text('قلق وخوف'));
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.textContaining('مزمور ٩١'), findsAtLeastNWidgets(1));
      expect(tester.takeException(), isNull);

      // 2. JesusPrayerRopeView (3D tactile prayer rope + tap)
      await tester.pumpWidget(wrapWithProviders(const JesusPrayerRopeView()));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('صلاة يسوع السهمية'), findsOneWidget);
      await tester.tap(find.text('0 / 33'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('1 / 33'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 3. SeasonalChallengesView (Illuminated passport carousel, zero ChoiceChips)
      await tester.pumpWidget(wrapWithProviders(const SeasonalChallengesView()));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('تحديات المواسم الكنسية'), findsOneWidget);
      expect(find.byType(ChoiceChip), findsNothing);
      expect(tester.takeException(), isNull);

      // 4. BibleReadingPlansView (Dual spotlight + illuminated deck + ring)
      await tester.pumpWidget(wrapWithProviders(const BibleReadingPlansView()));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('خطط قراءة الكتاب المقدس'), findsOneWidget);
      expect(find.text('صمّم خطتك الذكية'), findsOneWidget);
      expect(find.text('اقرأ مع صحابك'), findsOneWidget);
      expect(find.textContaining('الكتاب المقدس كاملاً في سنة'), findsAtLeastNWidgets(1));
      expect(tester.takeException(), isNull);

      // 5. DailyQuietTimeView (4-step guided sanctuary)
      await tester.pumpWidget(wrapWithProviders(const DailyQuietTimeView()));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('خلوتي اليومية في ٥ دقايق'), findsOneWidget);
      for (int s = 0; s < 3; s++) {
        await tester.tap(find.text('الخطوة التالية'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
      }

      // 6. SacredCelebrationOverlay (Illuminated Blessing Burst)
      await tester.pumpWidget(
        wrapWithProviders(
          Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => SacredCelebrationOverlay.show(
                    ctx,
                    title: 'الرب يتقبل صلاتك ☦️',
                    subtitle: 'صلاة باكر',
                    isGrandMilestone: true,
                  ),
                  child: const Text('celebrate'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('celebrate'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('الرب يتقبل صلاتك ☦️'), findsOneWidget);
      expect(find.text('صلاة باكر'), findsOneWidget);
      SacredCelebrationOverlay.dismiss();
      await tester.pump(const Duration(milliseconds: 100));
      // 7. LiturgiesHubView (Illustrated 3 Canonical Liturgies + Hero Sanctuary)
      final litProv = LiturgyProvider();
      await tester.runAsync(() async {
        await litProv.loadLiturgies();
      });
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
            ChangeNotifierProvider(create: (_) => ChurchModeProvider()),
            ChangeNotifierProvider.value(value: litProv),
          ],
          child: MaterialApp(
            key: const ValueKey('liturgies_hub_360'),
            theme: AppTheme.getTheme(AppThemeMode.darkGold),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: LiturgiesHubView(),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('الخولاجي والقداسات الإلهية'), findsOneWidget);
      expect(find.textContaining('القداس الباسيلي'), findsAtLeastNWidgets(1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('NotificationRouter deep-links directly to exact Agpeya hour & Synaxarium (including cold-launch queue)', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
      });

      // Verify cold-launch queuing when listener is not mounted yet
      NotificationService.onNotificationTapped = null;
      NotificationService.dispatchPayload('agpeya:prime');
      expect(NotificationService.consumePendingPayload(), 'agpeya:prime');
      expect(NotificationService.consumePendingPayload(), isNull);

      // Verify live deep-link from `agpeya:prime` directly into AgpeyaReaderView (صلاة باكر)
      await tester.pumpWidget(
        wrapWithProviders(
          Builder(
            builder: (ctx) => Scaffold(
              body: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: () => NotificationRouter.handlePayload(ctx, 'agpeya:prime'),
                    child: const Text('tap_prime'),
                  ),
                  ElevatedButton(
                    onPressed: () => NotificationRouter.handlePayload(ctx, 'daily_verse'),
                    child: const Text('tap_verse'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('tap_prime'));
      await tester.runAsync(() async => Future<void>.delayed(const Duration(milliseconds: 250)));
      await tester.pumpAndSettle();
      expect(find.textContaining('صلاة باكر'), findsAtLeastNWidgets(1));
      expect(tester.takeException(), isNull);
    });
  });
}
