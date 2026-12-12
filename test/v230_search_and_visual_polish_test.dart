import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:orthodox_app/core/services/storage_service.dart';
import 'package:orthodox_app/core/theme/app_theme.dart';
import 'package:orthodox_app/core/widgets/sacred_animations.dart';
import 'package:orthodox_app/core/widgets/sacred_section_banner.dart';
import 'package:orthodox_app/providers/bible_provider.dart';
import 'package:orthodox_app/providers/liturgy_provider.dart';
import 'package:orthodox_app/providers/theme_provider.dart';
import 'package:orthodox_app/views/bible/bible_explorer_view.dart';
import 'package:orthodox_app/views/community/church_resources_view.dart';
import 'package:orthodox_app/views/liturgical/remember_them_view.dart';
import 'package:orthodox_app/views/profile/profile_settings_view.dart';
import 'package:orthodox_app/views/search/global_search_view.dart';
import 'package:orthodox_app/views/search/global_smart_search_view.dart';
import 'package:orthodox_app/views/spiritual_tracker/communion_readiness_view.dart';
import 'package:orthodox_app/views/synaxarium/coptic_birthday_saints_view.dart';
import 'package:orthodox_app/views/synaxarium/my_patron_saint_view.dart';
import 'package:orthodox_app/views/treasures/service_notebook_view.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await StorageService().init();
  });

  Widget wrap360(Widget child, {AppThemeMode mode = AppThemeMode.darkGold}) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => BibleProvider()),
        ChangeNotifierProvider(create: (_) => LiturgyProvider()),
      ],
      child: MaterialApp(
        theme: AppTheme.getTheme(mode),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: child,
        ),
      ),
    );
  }

  group('1. Neo-Coptic Sacred Art Assets', () {
    test('All 8 new v2.3.0 sacred art banners exist and are valid non-empty JPEGs', () {
      const assets = [
        'assets/images/banner_universal_search.jpg',
        'assets/images/banner_bible_explorer.jpg',
        'assets/images/banner_raising_incense.jpg',
        'assets/images/banner_spiritual_retreat.jpg',
        'assets/images/banner_jesus_prayer_rope.jpg',
        'assets/images/banner_remember_them.jpg',
        'assets/images/banner_coptic_birthday.jpg',
        'assets/images/banner_community_fellowship.jpg',
      ];

      for (final path in assets) {
        final file = File(path);
        expect(file.existsSync(), isTrue, reason: 'Missing sacred banner: $path');
        final bytes = file.readAsBytesSync();
        expect(bytes.length, greaterThan(20 * 1024),
            reason: 'Banner unexpectedly small: $path');
        // JPEG SOI marker 0xFF 0xD8
        expect(bytes[0], 0xFF, reason: 'Not a valid JPEG header: $path');
        expect(bytes[1], 0xD8, reason: 'Not a valid JPEG header: $path');
      }
    });
  });

  group('2. Global Cinematic Transitions & Sacred Animation Primitives', () {
    test('All 3 theme modes wire SacredCopticPageTransitionsBuilder', () {
      for (final mode in AppThemeMode.values) {
        final theme = AppTheme.getTheme(mode);
        final builders = theme.pageTransitionsTheme.builders;
        expect(
          builders[TargetPlatform.android],
          isA<SacredCopticPageTransitionsBuilder>(),
          reason: 'Theme $mode missing Android SacredCopticPageTransitionsBuilder',
        );
        expect(
          builders[TargetPlatform.iOS],
          isA<SacredCopticPageTransitionsBuilder>(),
          reason: 'Theme $mode missing iOS SacredCopticPageTransitionsBuilder',
        );
      }
    });

    testWidgets('SacredSectionBanner, SacredStaggerReveal, and SacredAnimatedTabStage settle cleanly',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      int tabIdx = 0;
      await tester.pumpWidget(
        wrap360(
          Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => Column(
                children: [
                  const SacredSectionBanner(
                    imageAsset: 'assets/images/banner_universal_search.jpg',
                    title: 'البحث الشامل الملكي',
                    subtitle: '١١ محرك بحث في كل أرثوذكسيا',
                    badge: 'أرثوذكسيا',
                  ),
                  const SacredStaggerReveal(
                    index: 1,
                    child: Text('بطاقة متدرجة'),
                  ),
                  Expanded(
                    child: SacredAnimatedTabStage(
                      currentIndex: tabIdx,
                      children: const [
                        Center(child: Text('تبويب ١')),
                        Center(child: Text('تبويب ٢')),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('البحث الشامل الملكي'), findsOneWidget);
      expect(find.text('بطاقة متدرجة'), findsOneWidget);
      expect(find.text('تبويب ١'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('3. 11-Engine Universal Coptic Search', () {
    testWidgets('GlobalSmartSearchView renders at 360dp with zero overflow and searches across engines',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(wrap360(const GlobalSmartSearchView()));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(tester.takeException(), isNull);
      expect(find.byType(TextField), findsOneWidget);

      // Search for a canonical Orthodox term across books, psalmody, madayeh, synaxarium
      await tester.enterText(find.byType(TextField), 'العذراء');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 450));

      expect(tester.takeException(), isNull);
      // Should display live category filter pills & hits
      expect(find.textContaining('الكل'), findsWidgets);
    });

    testWidgets('GlobalSearchView delegates cleanly to GlobalSmartSearchView', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(wrap360(const GlobalSearchView()));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(GlobalSmartSearchView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('4. Sacred Art Visual Polish Across Upgraded Views (360dp Zero Overflow)', () {
    final viewsToVerify = <String, Widget Function()>{
      'RememberThemView': () => const RememberThemView(),
      'CopticBirthdaySaintsView': () => const CopticBirthdaySaintsView(),
      'ProfileSettingsView': () => const ProfileSettingsView(),
      'ServiceNotebookView': () => const ServiceNotebookView(),
      'CommunionReadinessView': () => const CommunionReadinessView(),
      'ChurchResourcesView': () => const ChurchResourcesView(
            overridePostsStream: Stream.empty(),
          ),
      'BibleExplorerView': () => const BibleExplorerView(),
      'MyPatronSaintView': () => const MyPatronSaintView(),
    };

    for (final entry in viewsToVerify.entries) {
      testWidgets('${entry.key} renders at 360dp with zero overflow', (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(wrap360(entry.value()));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 400));

        expect(
          tester.takeException(),
          isNull,
          reason: '${entry.key} threw exception or overflow at 360dp',
        );
      });
    }
  });
}
