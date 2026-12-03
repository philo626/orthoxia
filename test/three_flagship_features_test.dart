import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:orthodox_app/core/services/app_release_helper.dart';
import 'package:orthodox_app/core/services/content_moderation_service.dart';
import 'package:orthodox_app/core/services/coptic_calendar_service.dart';
import 'package:orthodox_app/core/services/firebase_service.dart';
import 'package:orthodox_app/core/services/live_liturgy_service.dart';
import 'package:orthodox_app/core/services/sign_language_liturgy_catalog.dart';
import 'package:orthodox_app/core/services/storage_service.dart';
import 'package:orthodox_app/models/church_resource_model.dart';
import 'package:orthodox_app/models/church_time_travel_model.dart';
import 'package:orthodox_app/models/liturgy_model.dart';
import 'package:orthodox_app/providers/church_mode_provider.dart';
import 'package:orthodox_app/providers/liturgy_provider.dart';
import 'package:orthodox_app/providers/theme_provider.dart';
import 'package:orthodox_app/views/community/church_resources_view.dart';
import 'package:orthodox_app/views/liturgies/liturgy_reader_view.dart';
import 'package:orthodox_app/views/liturgies/live_liturgy_sync_view.dart';
import 'package:orthodox_app/views/profile/profile_settings_view.dart';
import 'package:orthodox_app/views/treasures/church_time_travel_view.dart';
import 'package:orthodox_app/views/treasures/madayeh_library_view.dart';
import 'package:provider/provider.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    rootBundle.clear();
  });

  group('Feature 1 — «محتاجين / عندنا» Inter-Church Resource Sharing Network', () {
    test('PrivacyGuard blocks Egyptian mobile numbers, Arabic-Indic digits, +20, and hyphenated numbers while allowing clean ministry text', () {
      expect(ChurchResourcePrivacyGuard.containsPersonalPhone('اتصل على 01234567890'), isTrue);
      expect(ChurchResourcePrivacyGuard.containsPersonalPhone('رقم الخادم ٠١٠٩٨٧٦٥٤٣٢'), isTrue);
      expect(ChurchResourcePrivacyGuard.containsPersonalPhone('واتساب +20 11 2233 4455'), isTrue);
      expect(ChurchResourcePrivacyGuard.containsPersonalPhone('تليفون 015-1234-5678'), isTrue);

      expect(
        ChurchResourcePrivacyGuard.validatePublicText(
          'محتاجين بروجيكتور لمؤتمر ٦٠ طفل يوم الجمعة القادم باسم خدمة مدارس الأحد',
          fieldLabel: 'الوصف',
        ),
        isNull,
      );
      expect(
        ChurchResourcePrivacyGuard.validatePublicText(
          'للتواصل كلمني على 01223344556',
          fieldLabel: 'الوصف',
        ),
        isNotNull,
      );
    });

    testWidgets('ChurchResourcesView renders tabs, privacy banner, and Needs/Available cards cleanly at 320px width', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ctrl = StreamController<List<ChurchResourcePost>>.broadcast();
      addTearDown(ctrl.close);

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: ChurchResourcesView(overridePostsStream: ctrl.stream),
          ),
        ),
      );
      await tester.pump();

      ctrl.add([
        ChurchResourcePost(
          id: 'p1',
          postType: 'need',
          category: 'projector_screens',
          title: 'محتاجين بروجيكتور ليوم الجمعة لمؤتمر ٦٠ طفل',
          description: 'مؤتمر ابتدائي بالبساتين، التسليم والاستلام من خلال مسؤول الخدمة.',
          serviceName: 'خدمة مدارس الأحد',
          churchName: 'كنيسة مارمينا بالبساتين',
          diocese: 'المعادي والبساتين ودار السلام وطرة',
          neededDateText: 'الجمعة القادم',
          status: 'open',
          authorUid: 'u_need_1',
          isVerifiedChurch: true,
          offersCount: 2,
          createdAt: DateTime(2026, 12, 1),
        ),
        ChurchResourcePost(
          id: 'p2',
          postType: 'available',
          category: 'sign_language_servant',
          title: 'عندنا خادم مترجم لغة إشارة متاح يوم السبت',
          description: 'مستعد لمساعدة أي كنيسة مجاورة في ترجمة القداس أو الاجتماع.',
          serviceName: 'خدمة الصم وضعاف السمع',
          churchName: 'كنيسة العذراء بالمعادي',
          diocese: 'المعادي والبساتين ودار السلام وطرة',
          neededDateText: 'السبت القادم',
          status: 'open',
          authorUid: 'u_avail_2',
          isVerifiedChurch: false,
          offersCount: 0,
          createdAt: DateTime(2026, 12, 1),
        ),
      ]);
      await tester.pump();
      await tester.pump();

      expect(find.text('محتاجين / عندنا'), findsOneWidget);
      expect(find.textContaining('محتاجين بروجيكتور ليوم الجمعة'), findsOneWidget);
      expect(find.textContaining('نقدر نساعد'), findsWidgets);

      // Filter to Available tab only
      await tester.tap(find.text('🎁 عندنا متاح'));
      await tester.pump();
      expect(find.textContaining('خادم مترجم لغة إشارة'), findsOneWidget);
      expect(find.textContaining('محتاجين بروجيكتور ليوم الجمعة'), findsNothing);
    });
  });

  group('Feature 2 — «الكنيسة عبر الزمن» Historical Archival + 360° Explorer', () {
    test('church_time_travel.json loads 12 real historic Coptic churches with ALL 38 images on disk and valid hotspots', () {
      final file = File('assets/data/church_time_travel.json');
      expect(file.existsSync(), isTrue);

      final list = jsonDecode(file.readAsStringSync()) as List;
      final sites = list
          .whereType<Map<String, dynamic>>()
          .map(ChurchTimeTravelSite.fromJson)
          .toList();

      expect(sites.length, 12);

      for (final site in sites) {
        expect(site.name.trim(), isNotEmpty);
        expect(site.archiveYear.trim(), isNotEmpty);
        expect(site.archiveCredit.trim(), isNotEmpty);
        expect(site.modernCredit.trim(), isNotEmpty);
        expect(site.storyNarration.trim(), isNotEmpty);
        expect(site.whatChanged.trim(), isNotEmpty);

        expect(File(site.archiveImage).existsSync(), isTrue,
            reason: 'Missing archiveImage: ${site.archiveImage}');
        expect(File(site.modernImage).existsSync(), isTrue,
            reason: 'Missing modernImage: ${site.modernImage}');
        expect(File(site.panoramaImage).existsSync(), isTrue,
            reason: 'Missing panoramaImage: ${site.panoramaImage}');
        if (site.secondaryModernImage != null &&
            site.secondaryModernImage!.trim().isNotEmpty) {
          expect(File(site.secondaryModernImage!).existsSync(), isTrue,
              reason: 'Missing secondaryModernImage: ${site.secondaryModernImage}');
        }

        expect(site.hotspots.length, greaterThanOrEqualTo(3));
        for (final hs in site.hotspots) {
          expect(hs.title.trim(), isNotEmpty);
          expect(hs.details.trim(), isNotEmpty);
          expect(hs.x, inInclusiveRange(0.05, 0.95));
          expect(hs.y, inInclusiveRange(0.05, 0.95));
        }
      }
    });

    testWidgets('ChurchTimeTravelView loads real JSON assets and switches smoothly between Time-Slider and 360° Tour', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: ChurchTimeTravelView(),
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(find.text('الكنيسة عبر الزمن'), findsOneWidget);
      expect(find.textContaining('المعلقة'), findsWidgets);
      expect(find.byType(Slider), findsOneWidget);

      // Switch to 360° Interactive Pan & Hotspots mode
      final tourTab = find.textContaining('جولة ٣٦٠° ونقاط');
      expect(tourTab, findsOneWidget);
      await tester.tap(tourTab);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('لفّ يمين وشمال لاستكشاف المكان'), findsOneWidget);
      expect(find.text('لفّ تلقائي'), findsOneWidget);
      expect(find.text('ملء الشاشة'), findsOneWidget);
      expect(find.text('🧭 90° شرق • ٣٦٠° كامل'), findsOneWidget);
    });
  });

  group('Feature 3 — «القداس للجميع» 4 Inclusive Modes + Full English St. Basil + Sign Language Catalog', () {
    test('liturgies.json St. Basil has 100% church-standard English titleEn and verse translations', () {
      final raw = File('assets/data/liturgies.json').readAsStringSync();
      final list = jsonDecode(raw) as List;
      final liturgies = list
          .whereType<Map<String, dynamic>>()
          .map(Liturgy.fromJson)
          .toList();

      final basil = liturgies.firstWhere((l) => l.id == 'liturgy_basil');
      expect(basil.sections.length, 11);

      int translatedVerses = 0;
      int missedNonRubric = 0;
      for (final sec in basil.sections) {
        expect(sec.titleEn.trim(), isNotEmpty,
            reason: 'Missing titleEn on section ${sec.id}');
        for (final v in sec.verses) {
          if (v.role == 'rubric' || v.role == 'reading_slot') continue;
          if (v.english.trim().isNotEmpty) {
            translatedVerses++;
          } else {
            missedNonRubric++;
          }
        }
      }
      expect(translatedVerses, greaterThanOrEqualTo(270));
      expect(missedNonRubric, 0);
    });

    test('SignLanguageLiturgyCatalog extracts YouTube IDs cleanly and persists reviewed Deaf-ministry clips', () async {
      SharedPreferences.setMockInitialValues({});
      expect(SignLanguageLiturgyCatalog.extractYoutubeId('https://youtu.be/dQw4w9WgXcQ'), 'dQw4w9WgXcQ');
      expect(SignLanguageLiturgyCatalog.extractYoutubeId('https://www.youtube.com/watch?v=AbCdEf12345&t=12s'), 'AbCdEf12345');
      expect(SignLanguageLiturgyCatalog.extractYoutubeId('https://www.youtube.com/shorts/ZyXwVu98765'), 'ZyXwVu98765');
      expect(SignLanguageLiturgyCatalog.extractYoutubeId('not-a-valid-link'), isNull);

      final cat = SignLanguageLiturgyCatalog();
      await cat.clearReviewedClip('liturgy_basil', 0);
      final before = cat.getSectionMeta('liturgy_basil', 0);
      expect(before.hasReviewedVideo, isFalse);
      expect(before.visualCueAr, isNotEmpty);
      expect(before.altarActionAr, isNotEmpty);

      final saved = await cat.saveReviewedClip(
        liturgyId: 'liturgy_basil',
        sectionIndex: 0,
        rawYoutubeUrlOrId: 'https://youtu.be/AbCdEf12345',
        reviewerName: 'خدمة الصم بكاتدرائية العباسية',
      );
      expect(saved, isTrue);

      final after = cat.getSectionMeta('liturgy_basil', 0);
      expect(after.hasReviewedVideo, isTrue);
      expect(after.reviewedYoutubeId, 'AbCdEf12345');
      expect(after.reviewerNote, 'خدمة الصم بكاتدرائية العباسية');

      await cat.clearReviewedClip('liturgy_basil', 0);
    });

    testWidgets('LiveLiturgySyncView switches smoothly across all 4 «القداس للجميع» display modes (Coptic+Meaning, Large Senior, English, Sign Language)', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ctrl = StreamController<LiveLiturgySession?>.broadcast();
      addTearDown(ctrl.close);

      final sampleBasil = Liturgy(
        id: 'liturgy_basil',
        title: 'القداس الباسيلي',
        type: 'basil',
        description: 'القداس الباسيلي',
        sections: [
          LiturgySection(
            id: 'sec_anaphora',
            title: 'الأنافورا والتقديس',
            titleEn: 'The Anaphora & Institution',
            tafseer: 'قلب القداس الإلهي حيث نرفع قلوبنا إلى السماء.',
            verses: [
              LiturgyVerse(
                role: 'priest',
                roleArabic: 'الكاهن',
                coptic: 'Ⲁⲛⲱ ⲩⲙⲱⲛ ⲧⲁⲥ ⲕⲁⲣⲇⲓⲁⲥ',
                arabized: 'آنو إيمون تاس كارذياس',
                arabic: 'ارفعوا قلوبكم',
                english: 'Lift up your hearts.',
              ),
              LiturgyVerse(
                role: 'people',
                roleArabic: 'الشعب',
                coptic: 'Ⲉⲭⲟⲙⲉⲛ ⲡⲣⲟⲥ ⲧⲟⲛ Ⲕⲩⲣⲓⲟⲛ',
                arabized: 'إيخومين إبروس تون كيريون',
                arabic: 'هي عند الرب',
                english: 'We have them with the Lord.',
              ),
            ],
          ),
        ],
      );

      final liveSession = LiveLiturgySession(
        sessionId: 'sess_all_1',
        churchKey: LiveLiturgyService.buildChurchKey('المعادي', 'كنيسة العذراء بالمعادي'),
        churchName: 'كنيسة العذراء بالمعادي',
        diocese: 'المعادي',
        priestUid: 'priest_1',
        priestName: 'أبونا بولس',
        liturgyId: 'liturgy_basil',
        serviceTitleAr: 'القداس الباسيلي',
        currentSectionIndex: 0,
        currentSectionTitle: 'الأنافورا والتقديس',
        status: 'live',
        deaconInviteCode: 'DM-1234',
        updatedAt: DateTime(2026, 12, 1, 9, 0),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: MediaQuery(
              data: const MediaQueryData(
                size: Size(390, 844),
                disableAnimations: true,
              ),
              child: LiveLiturgySyncView(
                initialMode: LiveLiturgyViewMode.memberFollow,
                overrideSessionStream: ctrl.stream,
                overrideOfflineSnapshot: liveSession,
                overrideLiturgy: sampleBasil,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      // 1. Default Coptic + Meaning mode shows spiritual tafseer + Arabic + Arabized + Coptic
      final listScroll = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(find.textContaining('قلب القداس الإلهي'), 200, scrollable: listScroll);
      expect(find.textContaining('قلب القداس الإلهي'), findsOneWidget);
      expect(find.text('ارفعوا قلوبكم'), findsOneWidget);

      // 2. Switch to English Bilingual mode -> displays titleEn & church-standard English verses!
      await tester.scrollUntilVisible(find.text('English'), -200, scrollable: listScroll);
      await tester.tap(find.text('English'));
      await tester.pump();
      await tester.scrollUntilVisible(find.text('Lift up your hearts.'), 200, scrollable: listScroll);
      expect(find.text('The Anaphora & Institution'), findsOneWidget);
      expect(find.text('Lift up your hearts.'), findsOneWidget);
      expect(find.text('We have them with the Lord.'), findsOneWidget);

      // 3. Switch to Large Senior mode -> displays giant 25.5sp Arabic with clean uncluttered view
      await tester.scrollUntilVisible(find.text('خط كبير'), -200, scrollable: listScroll);
      await tester.tap(find.text('خط كبير'));
      await tester.pump();
      await tester.scrollUntilVisible(find.text('ارفعوا قلوبكم'), 200, scrollable: listScroll);
      final seniorText = tester.widget<Text>(find.text('ارفعوا قلوبكم'));
      expect(seniorText.style?.fontSize, greaterThanOrEqualTo(25.0));

      // 4. Switch to Sign Language mode -> displays visual altar cue & honest Deaf-ministry clip status
      await tester.scrollUntilVisible(find.text('لغة الإشارة'), -200, scrollable: listScroll);
      await tester.tap(find.text('لغة الإشارة'));
      await tester.pump();
      await tester.scrollUntilVisible(
        find.textContaining('وضع لغة الإشارة والتنبيه البصري'),
        200,
        scrollable: listScroll,
      );
      expect(find.textContaining('وضع لغة الإشارة والتنبيه البصري'), findsOneWidget);
      expect(find.textContaining('ما يحدث الآن على المذبح'), findsOneWidget);
    });
  });

  group('v1.2.1 Polish — All 3 English Liturgies, Madayeh Upgrade, UGC Safety & Privacy Policy', () {
    test('ALL 3 Divine Liturgies (Basil, Gregory, Cyril) have 100% English titleEn and verse coverage', () {
      final raw = File('assets/data/liturgies.json').readAsStringSync();
      final liturgies = (jsonDecode(raw) as List)
          .whereType<Map<String, dynamic>>()
          .map(Liturgy.fromJson)
          .toList();

      expect(liturgies.length, 3);
      int totalTranslated = 0;
      for (final lit in liturgies) {
        for (final sec in lit.sections) {
          expect(sec.titleEn.trim(), isNotEmpty,
              reason: 'Missing titleEn on ${lit.id} -> ${sec.title}');
          for (final v in sec.verses) {
            if (v.role == 'rubric' || v.role == 'reading_slot') continue;
            expect(v.english.trim(), isNotEmpty,
                reason: 'Missing English on ${lit.id} -> ${sec.title} -> ${v.arabic}');
            totalTranslated++;
          }
        }
      }
      expect(totalTranslated, greaterThanOrEqualTo(780));
    });

    test('ContentModerationService immediately hides reported UGC items locally', () async {
      SharedPreferences.setMockInitialValues({});
      final mod = ContentModerationService();
      await mod.clearHiddenForTests();

      expect(mod.isHidden('church_resource', 'post_42'), isFalse);
      await mod.submitReportAndHide(
        targetType: 'church_resource',
        targetId: 'post_42',
        reasonId: 'personal_phone_or_data',
      );
      expect(mod.isHidden('church_resource', 'post_42'), isTrue);
      expect(mod.isHidden('prayer_request', 'post_42'), isFalse);
      await mod.clearHiddenForTests();
    });

    test('Madayeh JSON has 385 clean authentic praises, ALL 4 authentic Abu Sefein praises, zero web boilerplate, fixed saints, and Play Store docs exist', () {
      final madRaw = File('assets/data/madayeh_tamagid.json').readAsStringSync();
      expect(madRaw.contains('غريرغوريوس'), isFalse);
      final lowRaw = madRaw.toLowerCase();
      expect(lowRaw.contains('ladlamp'), isFalse);
      expect(lowRaw.contains('facebook'), isFalse);
      expect(lowRaw.contains('http://'), isFalse);
      expect(lowRaw.contains('https://'), isFalse);
      expect(madRaw.contains('يسعدنا ان نقدم'), isFalse);
      expect(madRaw.contains('تنسيق أخر'), isFalse);
      final list = (jsonDecode(madRaw) as List).cast<Map<String, dynamic>>();
      expect(list.length, 385);

      final abuSefein = list.where((m) => '${m['saint']}'.contains('أبو سيفين')).toList();
      expect(abuSefein.length, 4);
      final abuTitles = abuSefein.map((m) => '${m['title']}').join(' | ');
      expect(abuTitles, contains('أفتح فاي'));
      expect(abuTitles, contains('أنا افتح'));
      expect(abuTitles, contains('تعالوا نتهلل'));
      expect(abuTitles, contains('أمدح فيكي'));

      // Verify misclassified saints are fixed (e.g., Abba Selwanos no longer under St. Pachomius)
      final selwanos = list.firstWhere((m) => m['id'] == 'mad_bishop_selwanos');
      expect('${selwanos['saint']}', contains('سلوانس'));

      // Verify authentic beloved saints & feasts exist
      expect(list.any((m) => '${m['saint']}'.contains('أبانوب النهيسي')), isTrue);
      expect(list.any((m) => '${m['saint']}'.contains('رافائيل')), isTrue);
      expect(list.any((m) => '${m['saint']}'.contains('بولس الرسول')), isTrue);
      expect(list.any((m) => '${m['saint']}'.contains('الصليب')), isTrue);
      expect(list.any((m) => '${m['saint']}'.contains('القيامة')), isTrue);

      // Verify Orsozoxi-style smart letter stripping («ال» + titles + aliases)
      expect(MadayehAlphabetIndex.extractCoreName('القديس الأنبا أنطونيوس الكبير'), startsWith('أنطونيوس'));
      expect(MadayehAlphabetIndex.extractCoreName('الشهيد العظيم مارجرجس الروماني'), startsWith('جرجس'));
      expect(MadayehAlphabetIndex.extractCoreName('القديسة الشهيدة دميانة'), startsWith('دميانة'));
      final abuLetters = MadayehAlphabetIndex.extractFilterLetters('الشهيد العظيم فيلوباتير مرقوريوس (أبو سيفين)');
      expect(abuLetters.containsAll({'أ', 'ف', 'م'}), isTrue);
      final maryLetters = MadayehAlphabetIndex.extractFilterLetters('السيدة العذراء مريم');
      expect(maryLetters.containsAll({'ع', 'م'}), isTrue);

      final privacyHtml = File('docs/privacy-policy.html');
      expect(privacyHtml.existsSync(), isTrue);
      final html = privacyHtml.readAsStringSync();
      expect(html.contains('سياسة الخصوصية'), isTrue);
      expect(html.contains('Privacy Policy'), isTrue);
      expect(html.contains('com.philo626.copticcompanion'), isTrue);
      expect(File('docs/PLAY_STORE_LAUNCH_KIT.md').existsSync(), isTrue);
    });

    test('AppReleaseHelper only shows store review card once after 4+ distinct calendar days', () async {
      SharedPreferences.setMockInitialValues({});
      final helper = AppReleaseHelper();
      expect(await helper.recordActiveDayAndCheckReview(nowOverride: DateTime(2026, 12, 1)), isFalse);
      expect(await helper.recordActiveDayAndCheckReview(nowOverride: DateTime(2026, 12, 1)), isFalse);
      expect(await helper.recordActiveDayAndCheckReview(nowOverride: DateTime(2026, 12, 2)), isFalse);
      expect(await helper.recordActiveDayAndCheckReview(nowOverride: DateTime(2026, 12, 3)), isFalse);
      expect(await helper.recordActiveDayAndCheckReview(nowOverride: DateTime(2026, 12, 4)), isTrue);
      await helper.markReviewHandled();
      expect(await helper.recordActiveDayAndCheckReview(nowOverride: DateTime(2026, 12, 5)), isFalse);
    });

    testWidgets('MadayehLibraryView renders category chips, favorites toggle, and focus mode cleanly', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(),
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: MadayehLibraryView(),
            ),
          ),
        ),
      );
      for (int i = 0; i < 30; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
        await tester.pump();
        if (find.text('العذراء وكيهك').evaluate().isNotEmpty) break;
      }

      expect(find.text('مدايح الشهداء والقديسين'), findsOneWidget);
      expect(find.text('العذراء وكيهك'), findsOneWidget);
      expect(find.textContaining('المفضلة'), findsOneWidget);
      // Verify verse/couplet counts are NOT shown anywhere on screen
      expect(find.textContaining('بيت كامل'), findsNothing);
      expect(find.textContaining('بيت)'), findsNothing);

      // Tap favorite star icon -> favorites count updates to 1
      final starBtn = find.byIcon(Icons.star_outline_rounded);
      expect(starBtn, findsOneWidget);
      await tester.tap(starBtn);
      await tester.pump();
      expect(find.byIcon(Icons.star_rounded), findsOneWidget);

      // Toggle Focus Mode -> selector chips hide cleanly
      await tester.tap(find.byIcon(Icons.fullscreen_rounded));
      await tester.pump();
      expect(find.byIcon(Icons.fullscreen_exit_rounded), findsOneWidget);
    });

    testWidgets('CopticCalendarService resolves FULL cross-chapter & Sunday Katameros readings for Liturgy of the Word', (tester) async {
      // Dec 1 2026 after 5pm = 23 Hathor -> Acts 15:36-16:5 (cross-chapter!)
      late Map<String, Map<String, String>> weekdayReadings;
      late Map<String, Map<String, String>> sundayReadings;
      await tester.runAsync(() async {
        weekdayReadings = await CopticCalendarService.getResolvedLiturgyReadings(
          DateTime(2026, 12, 1, 18, 0),
        );
        sundayReadings = await CopticCalendarService.getResolvedLiturgyReadings(
          DateTime(2026, 9, 13, 9, 0), // 1st Sunday of Tout
        );
      });
      for (final slot in ['pauline', 'catholic', 'acts', 'psalm', 'gospel']) {
        expect((weekdayReadings[slot]?['text'] ?? '').trim(), isNotEmpty,
            reason: 'Missing weekday text for $slot');
        expect((sundayReadings[slot]?['text'] ?? '').trim(), isNotEmpty,
            reason: 'Missing Sunday text for $slot');
      }
      // Cross-chapter Acts 15:36-16:5 must have all 11 verses (> 900 chars), NOT 1 truncated verse!
      expect((weekdayReadings['acts']?['text'] ?? '').length, greaterThan(900));
      expect(weekdayReadings['acts']?['ref'], contains('16: 5'));
      expect(sundayReadings['gospel']?['ref'], contains('الأحد الأول'));
    });

    testWidgets('LiturgyReaderView removes Sign Language and adds top-bar Rubrics («طقس») toggle off-by-default', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Render LiturgyReaderView and verify top bar pills & Rubrics («طقس») toggle
      final litProvider = LiturgyProvider();
      await tester.runAsync(() => litProvider.loadLiturgies());
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
            ChangeNotifierProvider(create: (_) => ChurchModeProvider()),
            ChangeNotifierProvider.value(value: litProvider),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: LiturgyReaderView(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(litProvider.selectedLiturgy, isNotNull);
      expect(find.text('EN'), findsOneWidget);
      expect(find.text('خط كبير'), findsOneWidget);
      expect(find.text('طقس'), findsOneWidget);
      expect(find.text('لغة الإشارة'), findsNothing);

      // Rubrics & section tafseer are OFF by default!
      final firstSec = litProvider.selectedLiturgy!.sections.first;
      final firstRubric = firstSec.verses.firstWhere((v) => v.role == 'rubric');
      expect(find.text(firstRubric.arabic), findsNothing);
      if (firstSec.tafseer.isNotEmpty) {
        expect(find.text(firstSec.tafseer), findsNothing);
      }

      // User enables English directly inside the normal Divine Liturgy
      await tester.ensureVisible(find.text('EN'));
      await tester.tap(find.text('EN'));
      await tester.pump();
      expect(find.textContaining(firstSec.titleEn), findsWidgets);

      // User enables Large Senior Print mode
      await tester.ensureVisible(find.text('خط كبير'));
      await tester.tap(find.text('خط كبير'));
      await tester.pump();

      // User enables «طقس» toggle in top bar -> rubrics & section ritual notes appear!
      await tester.ensureVisible(find.text('طقس'));
      await tester.tap(find.text('طقس'));
      await tester.pump();
      if (firstSec.tafseer.isNotEmpty) {
        expect(find.text(firstSec.tafseer), findsOneWidget);
      }
      expect(find.text(firstRubric.arabic), findsOneWidget);
    });

    test('Zero-card Vercel OTP server files exist and FirebaseService.normalizeOtpBaseUrl enforces HTTPS', () {
      expect(File('otp_server/package.json').existsSync(), isTrue);
      expect(File('otp_server/vercel.json').existsSync(), isTrue);
      expect(File('otp_server/lib/otp_core.js').existsSync(), isTrue);
      expect(File('otp_server/api/requestPasswordResetOtp.js').existsSync(), isTrue);
      expect(File('otp_server/api/confirmPasswordResetOtp.js').existsSync(), isTrue);
      expect(File('otp_server/api/health.js').existsSync(), isTrue);

      expect(
        FirebaseService.normalizeOtpBaseUrl('https://orthodoxia-otp.vercel.app/'),
        'https://orthodoxia-otp.vercel.app',
      );
      expect(FirebaseService.normalizeOtpBaseUrl('http://insecure.example.com'), isNull);
      expect(FirebaseService.normalizeOtpBaseUrl('   '), isNull);
    });

    testWidgets('ProfileSettingsView hides member->priest switching and removes unnecessary clutter', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.runAsync(() async {
        await StorageService().init();
        await StorageService().setGuestMode(false);
        await StorageService().setUserRole('member');
      });

      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(),
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: ProfileSettingsView(),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('حسابي والإعدادات'), findsOneWidget);
      expect(find.text('تسجيل الخروج'), findsOneWidget);
      // MUST NOT allow member to switch into Priest portal without signing out!
      expect(find.textContaining('بوابة الأب الكاهن'), findsNothing);
      expect(find.textContaining('التبديل إلى واجهة الشعب'), findsNothing);
      expect(find.textContaining('تجربة الإشعار'), findsNothing);
      expect(find.textContaining('دليل الآباء الكهنة'), findsNothing);
      expect(find.textContaining('الإصدار 1.0.0'), findsNothing);
    });

    test('Authentic Katameros (Sundays, Great Lent, 50-Day Holy Fifty) & liturgical cycle auto-detection', () {
      final raw = File('assets/data/katameros_complete.json').readAsStringSync();
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final sundaysMonths = data['sundays_katameros'] as List<dynamic>;
      final lentWeeks = data['great_lent_katameros'] as List<dynamic>;
      final fiftyWeeks = data['pentecost_katameros'] as List<dynamic>;

      // Verify Hathor (Month 3) & Kiahk (Month 4) Sundays have distinct authentic Gospels (not repeated!)
      final hathor = sundaysMonths.firstWhere((m) => m['month_num'] == 3) as Map<String, dynamic>;
      final hSuns = hathor['sundays'] as List<dynamic>;
      expect(hSuns.length, 4);
      expect((hSuns[0]['readings'] as List).last['ref'], contains('8:4-15'));
      expect((hSuns[1]['readings'] as List).last['ref'], contains('13:1-9'));
      expect((hSuns[2]['readings'] as List).last['ref'], contains('14:25-35'));
      expect((hSuns[3]['readings'] as List).last['ref'], contains('10:17-31'));

      final kiahk = sundaysMonths.firstWhere((m) => m['month_num'] == 4) as Map<String, dynamic>;
      final kSuns = kiahk['sundays'] as List<dynamic>;
      expect((kSuns[0]['readings'] as List).last['ref'], contains('1:1-25'));
      expect((kSuns[1]['readings'] as List).last['ref'], contains('1:26-38'));
      expect((kSuns[2]['readings'] as List).last['ref'], contains('1:39-56'));
      expect((kSuns[3]['readings'] as List).last['ref'], contains('1:57-80'));

      // Verify all 55 Jonah + Great Lent days and all 50 Holy Fifty days are present with real text
      final totalLentDays = lentWeeks.fold<int>(0, (s, w) => s + (w['days'] as List).length);
      final totalFiftyDays = fiftyWeeks.fold<int>(0, (s, w) => s + (w['days'] as List).length);
      expect(totalLentDays, 55);
      expect(totalFiftyDays, 50);

      // Verify cycle auto-detection: Weekday Dec 3 2026 -> Annual (3), Sunday Dec 6 2026 -> Sunday (0)
      final thuCycle = CopticCalendarService.detectActiveKatamerosCycle(DateTime(2026, 12, 3, 22, 0));
      expect(thuCycle.engineIndex, 3);
      final sunCycle = CopticCalendarService.detectActiveKatamerosCycle(DateTime(2026, 12, 6, 9, 0));
      expect(sunCycle.engineIndex, 0);

      // Verify deduplicated season subtitle (never repeats صوم الميلاد المجيد twice!)
      final sub = CopticCalendarService.formatSeasonSubtitle(thuCycle.copticDate);
      expect(sub, 'صوم الميلاد المجيد');
    });
  });
}
