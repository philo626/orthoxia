import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:orthodox_app/core/services/storage_service.dart';
import 'package:orthodox_app/core/theme/app_theme.dart';
import 'package:orthodox_app/providers/audio_provider.dart';
import 'package:orthodox_app/providers/bible_provider.dart';
import 'package:orthodox_app/providers/books_provider.dart';
import 'package:orthodox_app/providers/church_mode_provider.dart';
import 'package:orthodox_app/providers/liturgy_provider.dart';
import 'package:orthodox_app/providers/theme_provider.dart';
import 'package:orthodox_app/views/books/scripture_library_hub_view.dart';
import 'package:orthodox_app/views/hymns/hymns_library_view.dart';
import 'package:orthodox_app/views/liturgical/liturgical_hub_view.dart';
import 'package:orthodox_app/views/liturgies/liturgy_reader_view.dart';
import 'package:orthodox_app/views/onboarding/royal_welcome_gateway_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  Widget wrapWithProviders(Widget child) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => ChurchModeProvider()),
        ChangeNotifierProvider(create: (_) => AudioProvider()),
        ChangeNotifierProvider(create: (_) => BibleProvider()),
        ChangeNotifierProvider(create: (_) => BooksProvider()),
        ChangeNotifierProvider(create: (_) => LiturgyProvider()),
      ],
      child: MaterialApp(
        theme: AppTheme.getTheme(AppThemeMode.darkGold),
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

      // Tap Priest Gateway card and verify zero errors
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
      tester.view.devicePixelRatio = 3.0; // 360x780dp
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

      // Advance to section 2 via pinned bottom bar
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
      tester.view.devicePixelRatio = 3.0; // 360x780dp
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
  });
}
