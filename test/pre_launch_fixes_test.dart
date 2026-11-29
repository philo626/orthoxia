import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orthodox_app/core/services/fcm_push_service.dart';
import 'package:orthodox_app/core/services/firebase_service.dart';
import 'package:orthodox_app/core/services/response_learning_service.dart';
import 'package:orthodox_app/core/services/storage_service.dart';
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
  });
}
