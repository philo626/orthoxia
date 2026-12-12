import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:orthodox_app/core/services/online_coptic_library_service.dart';
import 'package:orthodox_app/core/services/storage_service.dart';
import 'package:orthodox_app/core/theme/app_palette.dart';
import 'package:orthodox_app/providers/books_provider.dart';
import 'package:orthodox_app/providers/theme_provider.dart';
import 'package:orthodox_app/views/books/books_library_view.dart';
import 'package:orthodox_app/views/books/online_book_reader_view.dart';
import 'package:orthodox_app/views/confession/confession_companion_guide_view.dart';
import 'package:orthodox_app/views/confession/fathers_directory_view.dart';
import 'package:orthodox_app/views/confession/priest_dashboard_view.dart';
import 'package:orthodox_app/views/coptic_academy/coptic_academy_view.dart';
import 'package:orthodox_app/views/liturgical/agpeya_view.dart';
import 'package:orthodox_app/views/liturgies/widgets/kholagy_style_preferences.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('1. Kholagy Font & Color Picker', () {
    test('Supports all 5 liturgical fonts and 6 color presets with persistence', () async {
      expect(KholagyFontChoice.values.length, 5);
      expect(KholagyColorPreset.values.length, 6);

      await KholagyStyleStore.save(
        KholagyFontChoice.scheherazade,
        KholagyColorPreset.ivoryParchment,
      );
      final loaded = await KholagyStyleStore.load();

      expect(loaded.font, KholagyFontChoice.scheherazade);
      expect(loaded.color, KholagyColorPreset.ivoryParchment);

      for (final font in KholagyFontChoice.values) {
        final style = font.buildArabicStyle(
          fontSize: 20,
          height: 1.8,
          color: Colors.white,
        );
        expect(style.color, Colors.white);
      }

      for (final preset in KholagyColorPreset.values) {
        final resolved = preset.resolvePalette(AppPalette.darkCharcoal);
        expect(resolved.canvas, isNotNull);
        expect(resolved.ink, isNotNull);
      }
    });
  });

  group('2. Complete Agpeya Verification', () {
    test('All 8 canonical hours are complete including 3 Midnight watches & 30 Veil psalms', () {
      final raw = File('assets/data/agpeya.json').readAsStringSync();
      final hours = (jsonDecode(raw) as List<dynamic>).cast<Map<String, dynamic>>();

      expect(hours.length, 8);

      final midnight = hours.firstWhere((h) => h['id'] == 'midnight');
      final midnightSections = (midnight['sections'] as List<dynamic>).cast<Map<String, dynamic>>();
      final midnightTitles = midnightSections.map((s) => s['title'].toString()).join(' | ');
      // Watch 2 restored Ascension Psalms (119-128) + Trisagion + Creed + Absolution
      expect(midnightSections.length, greaterThanOrEqualTo(45));
      expect(midnightTitles, contains('المزمور 119'));
      expect(midnightTitles, contains('المزمور 128'));
      expect(midnightTitles, contains('الخدمة الثانية'));
      expect(midnightTitles, contains('الخدمة الثالثة'));
      expect(midnightTitles, contains('قانون الإيمان'));

      final veil = hours.firstWhere((h) => h['id'] == 'veil');
      final veilSections = (veil['sections'] as List<dynamic>).cast<Map<String, dynamic>>();
      final veilPsalmCount = veilSections
          .where((s) => s['type'] == 'psalm' || s['title'].toString().contains('المزمور'))
          .length;
      expect(veilPsalmCount, greaterThanOrEqualTo(30));

      final compline = hours.firstWhere((h) => h['id'] == 'compline');
      final complineText = jsonEncode(compline);
      expect(complineText, contains('تحليل صلاة النوم'));
      expect(complineText, contains('قانون الإيمان'));
    });
  });

  group('3. Copyright-Safe Expanded Orthodox Library Verification', () {
    test('Contains all 19 requested authors and all 4 requested church centers with copyright notices', () {
      final raw = File('assets/data/online_books_catalog.json').readAsStringSync();
      final list = (jsonDecode(raw) as List<dynamic>)
          .map((e) => OnlineBookEntry.fromJson(e as Map<String, dynamic>))
          .toList();

      expect(list.length, greaterThanOrEqualTo(750));

      const requiredAuthors = [
        'البابا شنودة الثالث',
        'الأب متى المسكين',
        'الأنبا غريغوريوس',
        'الأنبا يؤانس المتنيح (أسقف الغربية)',
        'الأب أثناسيوس المقاري',
        'الأب سيرافيم البراموسي',
        'د. جوزيف موريس فلتس',
        'البابا أثناسيوس الرسولي',
        'البابا كيرلس عمود الدين',
        'القديس يوحنا ذهبي الفم',
        'د. عماد موريس إسكندر',
        'د. عادل حكيم',
        'د. جورج فرج',
        'الباحث شريف رمزي',
        'القمص تادرس يعقوب ملطي',
        'القمص بيشوي كامل',
        'الأنبا موسى (أسقف الشباب)',
        'القمص داود لمعي',
        'البابا تواضروس الثاني',
      ];

      for (final author in requiredAuthors) {
        final count = list.where((b) => b.author == author).length;
        expect(count, greaterThanOrEqualTo(4), reason: 'Missing or insufficient books for author: $author');
      }

      const requiredCenters = [
        'إصدارات باناريون',
        'المركز الآبائي الأرثوذكسي',
        'مدرسة الإسكندرية',
        'كنيسة إسبورتنج بالإسكندرية',
      ];

      for (final center in requiredCenters) {
        final count = list.where((b) => b.publisher == center).length;
        expect(count, greaterThanOrEqualTo(5), reason: 'Missing or insufficient releases for center: $center');
      }

      // Every curated catalog_guide entry has copyright notice, themes, and HTTPS URL
      final guides = list.where((b) => b.isCatalogGuide).toList();
      expect(guides.length, greaterThanOrEqualTo(100));
      for (final g in guides) {
        expect(g.copyrightNote.isNotEmpty, isTrue);
        expect(g.keyThemes.isNotEmpty, isTrue);
        expect(g.url.startsWith('https://'), isTrue);
      }
    });
  });

  group('4. Bespoke Neo-Coptic Sacred Art Assets', () {
    test('All 4 newly generated sacred art banners exist on disk', () {
      const assets = [
        'assets/images/banner_agpeya_hours.jpg',
        'assets/images/banner_priest_confession.jpg',
        'assets/images/banner_laity_confession.jpg',
        'assets/images/banner_orthodox_library.jpg',
      ];
      for (final path in assets) {
        final f = File(path);
        expect(f.existsSync(), isTrue, reason: 'Missing asset $path');
        expect(f.lengthSync(), greaterThan(30000), reason: 'Asset $path looks too small');
      }
    });
  });

  group('5. 360dp Zero-Overflow Widget Smoke Tests', () {
    Future<void> pumpWrapped(WidgetTester tester, Widget child) async {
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
            ChangeNotifierProvider(create: (_) => BooksProvider()),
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

    testWidgets('CopticAcademyView renders 4 tabs including Reading Rules with 0 overflow', (tester) async {
      await pumpWrapped(tester, const CopticAcademyView());
      expect(find.text('القواعد'), findsOneWidget);
      await tester.tap(find.text('القواعد'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('الجِنكِم'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('FathersDirectoryView & ConfessionCompanionGuideView render cleanly at 360dp', (tester) async {
      await pumpWrapped(tester, const FathersDirectoryView());
      expect(find.text('فحص الضمير'), findsOneWidget);
      expect(find.text('رفيق التوبة'), findsOneWidget);

      await pumpWrapped(tester, const ConfessionCompanionGuideView(initialTab: 0));
      expect(find.text('قبل الاعتراف'), findsAtLeastNWidgets(1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('PriestDashboardView guest sanctuary state renders cleanly at 360dp', (tester) async {
      await pumpWrapped(tester, const PriestDashboardView());
      expect(find.text('مكتب قدس أبونا للاعترافات'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('OnlineBookReaderView catalog_guide showcase renders cleanly at 360dp', (tester) async {
      const sample = OnlineBookEntry(
        id: 'test_guide',
        title: 'تجسد الكلمة',
        author: 'البابا أثناسيوس الرسولي',
        publisher: 'المركز الآبائي الأرثوذكسي',
        category: 'آبائيات ودراسات آبائية',
        source: 'المركز الأرثوذكسي للدراسات الآبائية',
        url: 'https://patristiccenter.org/',
        readerType: 'catalog_guide',
        description: 'أثر لاهوتي خالد يشرح سر التجسد الإلهي والفداء.',
        keyThemes: ['الخلق والسقوط', 'تجسد الكلمة وإبطال الموت'],
        copyrightNote: 'حقوق الترجمة محفوظة للمركز الآبائي الأرثوذكسي.',
      );
      await pumpWrapped(tester, const OnlineBookReaderView(book: sample));
      expect(find.text('احترام حقوق النشر والملكية الكنسية'), findsOneWidget);
      expect(find.text('أبرز محاور وموضوعات الكتاب'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('BooksLibraryView renders 4 tabs cleanly at 360dp', (tester) async {
      await pumpWrapped(tester, const BooksLibraryView(initialTabIndex: 3));
      expect(find.text('المؤلفون والمراكز'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AgpeyaView renders with new sacred banner cleanly at 360dp', (tester) async {
      await pumpWrapped(tester, const AgpeyaView());
      expect(tester.takeException(), isNull);
    });
  });
}
