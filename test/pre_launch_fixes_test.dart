import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:orthodox_app/core/services/coptic_calendar_service.dart';
import 'package:orthodox_app/core/services/coptic_fast_service.dart';
import 'package:orthodox_app/core/services/fcm_push_service.dart';
import 'package:orthodox_app/core/services/firebase_service.dart';
import 'package:orthodox_app/core/services/infinite_trivia_engine.dart';
import 'package:orthodox_app/core/services/notification_service.dart';
import 'package:orthodox_app/core/services/offline_audio_cache_service.dart';
import 'package:orthodox_app/core/services/patron_saint_service.dart';
import 'package:orthodox_app/core/services/reading_state_service.dart';
import 'package:orthodox_app/core/services/response_learning_service.dart';
import 'package:orthodox_app/core/services/storage_service.dart';
import 'package:orthodox_app/views/bible/bible_reading_plans_view.dart';
import 'package:orthodox_app/views/community/daily_five_trivia_view.dart';
import 'package:orthodox_app/views/coptic_academy/coptic_academy_view.dart';
import 'package:orthodox_app/views/home/spiritual_prescription_view.dart';
import 'package:orthodox_app/views/icons/christ_icons_gallery_view.dart';
import 'package:orthodox_app/views/prayer_rope/coptic_prayer_rope_view.dart';
import 'package:orthodox_app/views/synaxarium/coptic_birthday_saints_view.dart';
import 'package:orthodox_app/views/treasures/sermons_library_view.dart';
import 'package:orthodox_app/providers/audio_provider.dart';
import 'package:orthodox_app/providers/bible_provider.dart';
import 'package:orthodox_app/providers/books_provider.dart';
import 'package:orthodox_app/providers/church_mode_provider.dart';
import 'package:orthodox_app/providers/liturgy_provider.dart';
import 'package:orthodox_app/providers/spiritual_tracker_provider.dart';
import 'package:orthodox_app/providers/theme_provider.dart';
import 'package:orthodox_app/views/main_navigation_shell.dart';
import 'package:orthodox_app/views/onboarding/auth_view.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Pre-Launch Fixes Verification', () {
    test('Complete 9-day Holy Week Pascha has zero English leaks and all 22 chapters of Revelation', () {
      final raw = File('assets/data/tasbeha_pascha_complete.json').readAsStringSync();
      final tp = jsonDecode(raw) as Map<String, dynamic>;
      final days = (tp['pascha_days'] as List).cast<Map<String, dynamic>>();

      // 1. All 9 canonical days from Lazarus Saturday to Resurrection Sunday
      expect(days.length, 9);
      final ids = days.map((d) => d['id']).toList();
      expect(ids, [
        'lazarus_saturday',
        'palm_sunday',
        'holy_monday',
        'holy_tuesday',
        'holy_wednesday',
        'maundy_thursday',
        'good_friday',
        'bright_saturday',
        'resurrection_sunday',
      ]);

      // 2. Zero raw English labels in hour or ref across ALL 131 sections
      final englishRx = RegExp(r'[A-Za-z]{3,}');
      int totalSections = 0;
      for (final d in days) {
        final secs = (d['sections'] as List).cast<Map<String, dynamic>>();
        totalSections += secs.length;
        for (final s in secs) {
          expect(englishRx.hasMatch('${s['hour'] ?? ''}'), isFalse, reason: 'English in hour: ${s['hour']}');
          expect(englishRx.hasMatch('${s['ref'] ?? ''}'), isFalse, reason: 'English in ref: ${s['ref']}');
        }
      }
      expect(totalSections, greaterThanOrEqualTo(131));

      // 3. Maundy Thursday includes Lakkan + Liturgy + Eve of Good Friday Gospels (John 13-17)
      final thu = days.firstWhere((d) => d['id'] == 'maundy_thursday');
      final thuText = (thu['sections'] as List).map((s) => '${s['hour']} ${s['text']}').join('\n');
      expect(thuText, contains('صلاة اللقان'));
      expect(thuText, contains('قداس خميس العهد'));
      expect(thuText, contains('ليلة الجمعة العظيمة — الساعة الأولى'));
      expect(thuText, contains('يوحنا ١٧'));

      // 4. Good Friday includes all 4 Gospels in Great Friday hours
      final gf = days.firstWhere((d) => d['id'] == 'good_friday');
      final gfText = (gf['sections'] as List).map((s) => '${s['hour']} ${s['text']}').join('\n');
      expect(gfText, contains('متى ٢٧: ١-١٤'));
      expect(gfText, contains('مرقس ١٥: ٢٦-٣٣'));
      expect(gfText, contains('لوقا ٢٣: ٤٥-٤٦'));
      expect(gfText, contains('يوحنا ١٩: ٣٨-٤٢'));

      // 5. Bright Saturday includes ALL 22 chapters of Revelation
      final bs = days.firstWhere((d) => d['id'] == 'bright_saturday');
      final bsText = (bs['sections'] as List).map((s) => '${s['text']}').join('\n');
      const arNums = [
        '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩', '١٠', '١١',
        '١٢', '١٣', '١٤', '١٥', '١٦', '١٧', '١٨', '١٩', '٢٠', '٢١', '٢٢',
      ];
      for (final ch in arNums) {
        expect(bsText, contains('رؤيا يوحنا اللاهوتي — الإصحاح $ch'),
            reason: 'Missing Revelation chapter $ch');
      }

      // 6. Resurrection Sunday includes Re-enactment + Easter Liturgy Gospel (John 20)
      final res = days.firstWhere((d) => d['id'] == 'resurrection_sunday');
      final resText = (res['sections'] as List).map((s) => '${s['hour']} ${s['text']}').join('\n');
      expect(resText, contains('إخرستوس أنيستي'));
      expect(resText, contains('يوحنا ٢٠: ١-١٨'));
    });

    test('FirebaseService email normalization and reset-link oobCode extraction work cleanly', () {
      expect(
        FirebaseService.normalizeEmail('  \u200EPhilo.Test@GMAIL.com \u200F '),
        'philo.test@gmail.com',
      );
      expect(
        FirebaseService.extractResetCode(
          'https://coptic-companion-e08f0.firebaseapp.com/__/auth/action?mode=resetPassword&oobCode=AbCdEf1234567890_xyz&apiKey=test',
        ),
        'AbCdEf1234567890_xyz',
      );
      expect(
        FirebaseService.extractResetCode(
          'اضغط هنا لتغيير كلمة المرور: https://philo626.github.io/orthoxia/reset-password.html?oobCode=ResetCode_99887766&mode=resetPassword',
        ),
        'ResetCode_99887766',
      );
      expect(FirebaseService.extractResetCode('short'), isNull);
    });

    test('FcmPushService deterministic opaque topic matches Node server push hash identically', () {
      // Exact cross-platform match verified against `vercel-api/api/queue-push.js`
      expect(
        FcmPushService.priestBroadcastTopic('priest_uid_test_123'),
        'father_7167db431a3960c6',
      );
      expect(FcmPushService.priestBroadcastTopic(''), '');
      expect(FcmPushService.tokenDocId('sample_fcm_token_abcdef1234567890'), startsWith('dev_'));
    });

    test('ResponseLearningService loads all 300+ complete trilingual hymns & responses across all 7 seasons', () async {
      final raw = File('assets/data/hymns.json').readAsStringSync();
      final lessons = await ResponseLearningService().loadAllLessons(overrideAssetJson: raw);
      expect(lessons.length, greaterThanOrEqualTo(300));
      expect(lessons.first.hymn.id, ResponseLearningService.primaryResponseId);
      final seasons = lessons.map((l) => l.categoryName).toSet();
      expect(seasons.length, greaterThanOrEqualTo(7));
      expect(lessons.every((l) => l.sentences.isNotEmpty && l.hymn.audioUrl.startsWith('http')), isTrue);
    });

    test('SermonAudioItem never claims verified YouTube or falls back to Taishory video', () {
      const sermon = SermonAudioItem(
        id: 'daoud_peacemakers',
        title: 'طوبى لصانعى السلام - ابونا داود لمعي',
        speaker: 'أبونا داود لمعي',
        category: 'حياة روحية',
        duration: '45:00',
        audioUrl: 'https://example.com/peacemakers.mp3',
      );
      final track = sermon.toPlayableTrack();
      expect(track.isSermon, isTrue);
      expect(track.hasVerifiedYoutube, isFalse);
      expect(track.resolvedYoutubeId, isEmpty);
      expect(track.resolvedYoutubeId, isNot('RIRb2ED0qvE'));
      expect(Uri.decodeFull(track.youtubeSearchUrl), contains('طوبى لصانعى السلام'));
      expect(Uri.decodeFull(track.youtubeSearchUrl), isNot(contains('لحن')));
    });

    testWidgets('AuthView displays Animated Christ welcome, app intro, and clean login controls', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
      });

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: AuthView(),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('أرثوذكسيا'), findsWidgets);
      expect(find.textContaining('رفيقك الروحي اليومي'), findsOneWidget);
      expect(find.text('الأجبية والقداسات والبصخة الكاملة'), findsOneWidget);
      expect(find.text('تسجيل الدخول'), findsWidgets);
      expect(find.text('حساب جديد'), findsOneWidget);
      expect(find.text('نسيت كلمة المرور؟'), findsOneWidget);
    });

    testWidgets('MainNavigationShell is simplified to 4 calm tabs with zero AI/Church/PrepareService links', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({'notification_prompt_shown_v1': true});
        await StorageService().init();
        await CopticCalendarService.ensureLectionaryLoaded();
        await PatronSaintService.ensureLoaded();
      });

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
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: MainNavigationShell(),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('يومي'), findsOneWidget);
      expect(find.text('صلواتي'), findsOneWidget);
      expect(find.text('الكتاب'), findsOneWidget);
      expect(find.text('الألحان'), findsOneWidget);
      // Removed features MUST NOT appear in bottom navigation or Home screen
      expect(find.text('المرشد'), findsNothing);
      expect(find.text('المرشد الآبائي'), findsNothing);
      expect(find.textContaining('جهّزلي خدمة'), findsNothing);
      expect(find.textContaining('أول مرة أزور'), findsNothing);
    });

    test('Coptic Calendar, Leap Years, Paramon & Fasts rules are 100% canonical', () {
      // 1. Leap year Coptic date precision (zero DST bugs!)
      final nasie6 = CopticCalendarService.fromGregorian(DateTime(2023, 9, 11));
      expect(nasie6.month, 13);
      expect(nasie6.day, 6);
      expect(nasie6.year, 1739);

      final nayrouzLeap = CopticCalendarService.fromGregorian(DateTime(2023, 9, 12));
      expect(nayrouzLeap.month, 1);
      expect(nayrouzLeap.day, 1);
      expect(nayrouzLeap.year, 1740);

      final nativityLeap = CopticCalendarService.fromGregorian(DateTime(2024, 1, 7));
      expect(nativityLeap.month, 4);
      expect(nativityLeap.day, 28);
      expect(nativityLeap.year, 1740);

      final epiphanyLeap = CopticCalendarService.copticDayInGregorianYear(5, 11, 2024);
      expect(epiphanyLeap, DateTime(2024, 1, 20));

      final summerAssumption = CopticCalendarService.fromGregorian(DateTime(2026, 8, 22));
      expect(summerAssumption.month, 12);
      expect(summerAssumption.day, 16);
      expect(summerAssumption.year, 1742);

      // 2. Orthodox Easter Computus across 5 years + Apostles' Fast durations
      expect(CopticCalendarService.computeOrthodoxEaster(2024), DateTime(2024, 5, 5));
      expect(CopticCalendarService.computeOrthodoxEaster(2025), DateTime(2025, 4, 20));
      expect(CopticCalendarService.computeOrthodoxEaster(2026), DateTime(2026, 4, 12));
      expect(CopticCalendarService.computeOrthodoxEaster(2027), DateTime(2027, 5, 2));
      expect(CopticCalendarService.computeOrthodoxEaster(2028), DateTime(2028, 4, 16));
      expect(CopticCalendarService.apostlesFastDurationForYear(2026), 41);
      expect(CopticCalendarService.apostlesFastDurationForYear(2027), 21);

      // 3. Jan 7, 2026 IS A WEDNESDAY — Christmas MUST NEVER be marked as fasting!
      final xmas2026Wed = CopticFastService.getTodayFastStatus(DateTime(2026, 1, 7));
      expect(xmas2026Wed.isFastingToday, isFalse);
      expect(xmas2026Wed.title, contains('عيد الميلاد'));

      // Leap-year Christmas (Jan 7, 2024 = 28 Kiahk) MUST NEVER be marked as Paramon!
      final xmas2024Leap = CopticFastService.getTodayFastStatus(DateTime(2024, 1, 7));
      expect(xmas2024Leap.isFastingToday, isFalse);

      // Christmas 2026 Paramon = 1 day ONLY (Tue Jan 6, NOT Jan 5!)
      final xmasParamon2026 = CopticFastService.getTodayFastStatus(DateTime(2026, 1, 6));
      expect(xmasParamon2026.isFastingToday, isTrue);
      expect(xmasParamon2026.fishAllowed, isFalse);
      expect(xmasParamon2026.title, contains('برامون عيد الميلاد'));

      final jan5Normal = CopticFastService.getTodayFastStatus(DateTime(2026, 1, 5));
      expect(jan5Normal.isFastingToday, isTrue);
      expect(jan5Normal.fishAllowed, isTrue); // Monday normal Nativity fast allows fish

      // Epiphany 2026 is Monday Jan 19 -> 3-day Paramon (Jan 16, 17, 18) without fish!
      for (final day in [16, 17, 18]) {
        final epiPar = CopticFastService.getTodayFastStatus(DateTime(2026, 1, day));
        expect(epiPar.isFastingToday, isTrue);
        expect(epiPar.fishAllowed, isFalse);
        expect(epiPar.title, contains('برامون عيد الغطاس'));
      }
      final epi2026 = CopticFastService.getTodayFastStatus(DateTime(2026, 1, 19));
      expect(epi2026.isFastingToday, isFalse);
      expect(epi2026.title, contains('عيد الغطاس'));

      // Epiphany 2024 (leap year = Jan 20)
      final epi2024 = CopticFastService.getTodayFastStatus(DateTime(2024, 1, 20));
      expect(epi2024.isFastingToday, isFalse);

      // Wednesday inside Holy 50 Days (Apr 15, 2026) -> NO fasting & accurate season!
      final holy50Wed = CopticFastService.getTodayFastStatus(DateTime(2026, 4, 15));
      expect(holy50Wed.isFastingToday, isFalse);
      final holy50Coptic = CopticCalendarService.fromGregorian(DateTime(2026, 4, 15));
      expect(holy50Coptic.seasonName, contains('الخماسين'));
      expect(holy50Coptic.fastingNote, contains('لا صوم'));

      // Apostles' Fast exact countdown (June 15, 2026 -> July 12, 2026 = 27 days)
      final apostlesMid = CopticFastService.getTodayFastStatus(DateTime(2026, 6, 15));
      expect(apostlesMid.isFastingToday, isTrue);
      expect(apostlesMid.fishAllowed, isTrue);
      expect(apostlesMid.daysToNextFeast, 27);

      // Annunciation 2026 (Apr 7) falls during Holy Week -> carries liturgical note!
      final feasts2026 = CopticCalendarService.getMovableFeastsForYear(2026);
      final ann2026 = feasts2026.firstWhere(
        (f) => '${f['name']}'.contains('عيد البشارة'),
      );
      expect('${ann2026['note']}', contains('أسبوع الآلام'));

      // Canonical 7 Coptic fasts catalog
      expect(CopticFastService.canonicalCopticFasts.length, 7);
    });

    testWidgets('CopticBirthdaySaintsView computes exact Coptic birthday and shows matching Synaxarium saints', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
        await CopticCalendarService.ensureLectionaryLoaded();
        await PatronSaintService.ensureLoaded();
        final annual = await CopticCalendarService.getResolvedReadingsForCopticDate(1, 1);
        expect(annual.isNotEmpty, isTrue);
        expect(annual.any((r) => (r['text'] ?? '').length > 80), isTrue);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: CopticBirthdaySaintsView(
              initialBirthDate: DateTime(1998, 1, 7),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('اتولدت إمتى؟'), findsOneWidget);
      // Jan 7, 1998 = 29 Kiahk 1714 AM!
      expect(find.textContaining('29 كيهك 1714 للشهداء'), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -350));
      await tester.pump();
      expect(find.textContaining('قديسين وتذكارات يوم 29 كيهك'), findsOneWidget);
    });

    test('Contemporary Coptic saints and documented earthly birthdays are complete across Synaxarium and PatronSaintService', () async {
      await CopticCalendarService.ensureLectionaryLoaded();
      expect(PatronSaintService.curatedSaints.length, greaterThanOrEqualTo(65));

      // Verify newly added contemporary saints exist on their exact canonical Coptic days
      final day8Baramhat = CopticCalendarService.getSynaxariumForDate(7, 8);
      expect(day8Baramhat, contains('فلتاؤس السرياني'));
      expect(day8Baramhat, contains('البابا شنوده'));

      expect(CopticCalendarService.getSynaxariumForDate(2, 21), contains('تماف إيريني'));
      expect(CopticCalendarService.getSynaxariumForDate(12, 15), contains('حبيب جرجس'));
      expect(CopticCalendarService.getSynaxariumForDate(6, 8), contains('شهداء ليبيا'));
      expect(CopticCalendarService.getSynaxariumForDate(8, 6), contains('عبد المسيح'));
      expect(CopticCalendarService.getSynaxariumForDate(4, 8), contains('يسطس الأنطوني'));
      expect(CopticCalendarService.getSynaxariumForDate(5, 15), contains('فانوس الأنبا بولا'));
      expect(CopticCalendarService.getSynaxariumForDate(3, 16), contains('الأنبا ونس'));

      // Verify documented earthly birthday matching
      final aug2 = PatronSaintService.getDocumentedBirthdaysOnDate(
        gregorianMonth: 8,
        gregorianDay: 2,
        copticMonth: 11,
        copticDay: 26,
      );
      expect(aug2.any((e) => e['saintId'] == 'pope_kyrillos'), isTrue);

      final feb9 = PatronSaintService.getDocumentedBirthdaysOnDate(
        gregorianMonth: 2,
        gregorianDay: 9,
        copticMonth: 6,
        copticDay: 1,
      );
      expect(feb9.any((e) => e['saintId'] == 'tamav_irini'), isTrue);

      final may9 = PatronSaintService.getDocumentedBirthdaysOnDate(
        gregorianMonth: 5,
        gregorianDay: 9,
        copticMonth: 9,
        copticDay: 1,
      );
      expect(may9.any((e) => e['saintId'] == 'virgin_mary'), isTrue);
    });

    test('All 73 Bible books (including 7 Deuterocanonical books) are 100% complete with zero Latin typos, all treasures expanded, and المسبحة renamed', () {
      final bible = jsonDecode(File('assets/data/bible.json').readAsStringSync()) as List;
      expect(bible.length, 73);
      int totalVerses = 0;
      int latinVerses = 0;
      final latinRe = RegExp(r'[A-Za-z]');
      final deutExpected = {
        'طوبيا': 14,
        'يهوديت': 16,
        'حكمة سليمان': 19,
        'يشوع بن سيراخ': 51,
        'باروخ': 6,
        'المكابيين الأول': 16,
        'المكابيين الثاني': 15,
      };
      for (final b in bible) {
        final name = '${b['name']}';
        final chapters = b['chapters'] as List;
        if (deutExpected.containsKey(name)) {
          expect(chapters.length, deutExpected[name], reason: 'Full Deuterocanonical chapters for $name');
        }
        for (final ch in chapters) {
          for (final v in (ch as List)) {
            totalVerses++;
            if (latinRe.hasMatch('$v')) latinVerses++;
          }
        }
      }
      expect(latinVerses, 0);
      expect(totalVerses, greaterThanOrEqualTo(35000));

      // Verify all expanded treasures & 8 Christ icons on disk
      expect(ChristIconsGalleryView.icons.length, 8);
      for (final icon in ChristIconsGalleryView.icons) {
        expect(File(icon.imagePath).existsSync(), isTrue, reason: 'Missing icon asset: ${icon.imagePath}');
      }
      expect(SpiritualPrescriptionView.prescriptions.length, 14);
      expect(CopticAcademyView.flashcards.length, greaterThanOrEqualTo(60));
      expect((jsonDecode(File('assets/data/patristic_sayings.json').readAsStringSync()) as List).length, greaterThanOrEqualTo(140));
      expect((jsonDecode(File('assets/data/liturgical_rites_encyclopedia.json').readAsStringSync()) as List).length, greaterThanOrEqualTo(36));
      expect((jsonDecode(File('assets/data/other_prayers.json').readAsStringSync()) as List).length, greaterThanOrEqualTo(25));
      expect(((jsonDecode(File('assets/data/trivia.json').readAsStringSync()) as Map)['questions'] as List).length, greaterThanOrEqualTo(160));

      // Verify «المسبحة» renamed everywhere in user-facing prayer-rope screens
      for (final path in [
        'lib/views/prayer_rope/coptic_prayer_rope_view.dart',
        'lib/views/home/home_dashboard_view.dart',
        'lib/views/liturgical/liturgical_hub_view.dart',
      ]) {
        expect(File(path).readAsStringSync().contains('المسبحة'), isFalse);
      }
    });

    test('v1.1.0 Bible diacritic-free search, verse highlights/notes, offline audio favorites, sleep timer, A-B loop, family birthdays & feast parsing', () async {
      SharedPreferences.setMockInitialValues({});
      await StorageService().init();

      // 1. Arabic normalization & diacritic-free Bible search
      expect(
        BibleProvider.normalizeArabic('اَلرَّبُّ رَاعِيَّ فَلاَ يُعْوِزُنِي شَيْءٌ'),
        'الرب راعي فلا يعوزني شيء',
      );
      expect(BibleProvider.normalizeArabic('إِنجِيلُ مَتَّى'), 'انجيل متي');

      final bibleProv = BibleProvider();
      await bibleProv.loadBible();
      expect(bibleProv.allBooks.length, 73);
      bibleProv.setTestament('العهد الجديد');
      bibleProv.searchVerses('الله محبة');
      expect(bibleProv.searchResults.isNotEmpty, isTrue);

      // 2. ReadingStateService 4-color highlights & personal reflections
      final rs = ReadingStateService();
      await rs.ensureLoaded();
      await rs.setVerseHighlight('jn', 3, 16, 'gold');
      expect(rs.getVerseHighlight('jn', 3, 16), 'gold');
      await rs.setVerseHighlight('jn', 3, 16, null);
      expect(rs.getVerseHighlight('jn', 3, 16), isNull);
      await rs.saveVerseNote(
        VerseNote(
          bookAbbrev: 'jn',
          bookName: 'يوحنا',
          chapter: 3,
          verse: 16,
          verseText: 'لأنه هكذا أحب الله العالم',
          note: 'محبة ربنا لا حدود لها',
          updatedAt: DateTime(2026, 12, 1),
        ),
      );
      expect(rs.getVerseNote('jn', 3, 16)?.note, 'محبة ربنا لا حدود لها');
      expect(rs.allNotes.any((n) => n.key == 'jn_3_16'), isTrue);

      // 3. Offline audio favorites + A-B loop & Sleep timer state
      final audioCache = OfflineAudioCacheService();
      audioCache.resetForTest();
      await audioCache.ensureInitialized();
      expect(audioCache.isFavorite('hymn_test_1'), isFalse);
      await audioCache.toggleFavorite('hymn_test_1');
      expect(audioCache.isFavorite('hymn_test_1'), isTrue);

      final audioProv = AudioProvider();
      audioProv.setLoopPointA(const Duration(seconds: 10));
      audioProv.setLoopPointB(const Duration(seconds: 25));
      expect(audioProv.hasABLoop, isTrue);
      expect(audioProv.loopPointA, const Duration(seconds: 10));
      expect(audioProv.loopPointB, const Duration(seconds: 25));
      audioProv.clearABLoop();
      expect(audioProv.hasABLoop, isFalse);

      audioProv.setSleepTimer(const Duration(minutes: 15));
      expect(audioProv.sleepTimerRemaining, const Duration(minutes: 15));
      audioProv.setSleepTimer(null);
      expect(audioProv.sleepTimerRemaining, isNull);

      // 4. Family & Friends birthdays persistence
      final storage = StorageService();
      await storage.saveFamilyBirthdays([
        {'name': 'ماما', 'iso': '1970-05-12'},
        {'name': 'مينا', 'iso': '2001-01-07'},
      ]);
      final savedFam = storage.getSavedFamilyBirthdays();
      expect(savedFam.length, 2);
      expect(savedFam.first['name'], 'ماما');

      // 5. Patron saint feast date parser
      final p1 = NotificationService.parseCopticFeastDayMonth('١٥ هاتور');
      expect(p1?.month, 3);
      expect(p1?.day, 15);
      final p2 = NotificationService.parseCopticFeastDayMonth('29 برمهات');
      expect(p2?.month, 7);
      expect(p2?.day, 29);
      final p3 = NotificationService.parseCopticFeastDayMonth('٢١ بابه');
      expect(p3?.month, 2);
      expect(p3?.day, 21);

      // 6. Deterministic daily 5-question Trivia match
      final engine = InfiniteTriviaEngine();
      await engine.ensureLoaded();
      final seed = DailyFiveTriviaView.seedForDate(DateTime(2026, 12, 1));
      final m1 = engine.generateSeededMatch(seed: seed, count: 5);
      final m2 = engine.generateSeededMatch(seed: seed, count: 5);
      expect(m1.length, 5);
      expect(m1.map((q) => q.question).toList(), m2.map((q) => q.question).toList());

      // 7. Zero literal `overline{` glitch in Jesus Prayer
      expect(
        File('lib/views/prayer_rope/coptic_prayer_rope_view.dart')
            .readAsStringSync()
            .contains('overline{'),
        isFalse,
      );
    });

    testWidgets('v1.1.0 BibleReadingPlansView & CopticPrayerRopeView eyes-closed mode render cleanly', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.runAsync(() => StorageService().init());

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
            ChangeNotifierProvider(create: (_) => BibleProvider()),
            ChangeNotifierProvider(create: (_) => SpiritualTrackerProvider()),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: BibleReadingPlansView(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('خطط قراءة الكتاب المقدس'), findsOneWidget);
      expect(find.textContaining('العهد الجديد في ٩٠ يوماً'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
            ChangeNotifierProvider(create: (_) => SpiritualTrackerProvider()),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: CopticPrayerRopeView(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('العين المغمضة'), findsOneWidget);
      await tester.tap(find.text('العين المغمضة'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('رجوع للوضع العادي'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 350));
    });
  });
}
