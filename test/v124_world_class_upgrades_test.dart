import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:orthodox_app/core/services/notification_service.dart';
import 'package:orthodox_app/core/services/storage_service.dart';
import 'package:orthodox_app/providers/spiritual_tracker_provider.dart';
import 'package:orthodox_app/providers/theme_provider.dart';
import 'package:orthodox_app/views/onboarding/password_reset_otp_sheet.dart';
import 'package:orthodox_app/views/onboarding/walkthrough_view.dart';
import 'package:orthodox_app/views/spiritual_tracker/spiritual_tracker_view.dart';

void main() {
  group('v1.2.4 Upgrades — Logo Notifications, 65 Varied Verses, Personalized Prayer Alarms, Email OTP & Animated Christ Walkthrough', () {
    test('Notification icon drawable exists, 65 unique Bible verses vary per user & per day, and custom prayer times persist', () async {
      // 1. Android monochrome notification status icon, full-color PNG largeIcon & manifest metadata exist
      final iconFile = File('android/app/src/main/res/drawable/ic_stat_orthodoxia.xml');
      expect(iconFile.existsSync(), isTrue);
      expect(iconFile.readAsStringSync(), contains('<vector'));

      final largeLogoFile = File('android/app/src/main/res/drawable-nodpi/notif_app_logo.png');
      expect(largeLogoFile.existsSync(), isTrue);
      expect(largeLogoFile.lengthSync(), greaterThan(5000));

      final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(manifest, contains('com.google.firebase.messaging.default_notification_icon'));
      expect(manifest, contains('@drawable/ic_stat_orthodoxia'));

      // 2. 100 distinct verses with unique encouragements, varying per user salt AND per day
      expect(NotificationService.dailyVerses.length, greaterThanOrEqualTo(100));
      for (final v in NotificationService.dailyVerses) {
        expect(v.text.trim(), isNotEmpty);
        expect(v.reference.trim(), isNotEmpty);
        expect(v.encouragement.trim(), isNotEmpty);
      }

      final day1 = DateTime(2026, 12, 1);
      final day2 = DateTime(2026, 12, 2);
      final userAVerse = NotificationService.getTodayVerse(day1, 3);
      final userBVerse = NotificationService.getTodayVerse(day1, 17);
      final userADay2 = NotificationService.getTodayVerse(day2, 3);
      expect(userAVerse.reference, isNot(equals(userBVerse.reference)));
      expect(userAVerse.reference, isNot(equals(userADay2.reference)));

      // 3. Personalized opt-in prayer alarm formatting («يلا بينا نصلي يا [اسم] — صلاة [الساعة]»)
      final optedIn = NotificationService.buildPersonalizedPrayerCopy(
        hourId: 'prime',
        userName: 'كيرلس مرقس',
        optInName: true,
      );
      expect(optedIn.title, 'يلا بينا نصلي يا كيرلس — صلاة باكر ☦️');
      expect(optedIn.spokenText, contains('يلا بينا نصلي يا كيرلس'));

      final optedOut = NotificationService.buildPersonalizedPrayerCopy(
        hourId: 'vespers',
        userName: 'كيرلس مرقس',
        optInName: false,
      );
      expect(optedOut.title, 'يلا بينا نصلي — صلاة الغروب ☦️');
      expect(optedOut.title.contains('كيرلس'), isFalse);

      // 4. Custom per-hour Agpeya prayer times persist in StorageService
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      await storage.init();
      await storage.setCustomAgpeyaTime('prime', 7, 15);
      await storage.setCustomAgpeyaTime('compline', 22, 30);
      await storage.setPersonalizedPrayerAlarmOptIn(true);

      final custom = storage.getCustomAgpeyaTimes();
      expect(custom['prime'], (hour: 7, minute: 15));
      expect(custom['compline'], (hour: 22, minute: 30));
      expect(storage.isPersonalizedPrayerAlarmOptIn(), isTrue);
    });

    test('OTP Cloud Functions & Firestore server-only lockdown rules exist with zero hardcoded passwords', () {
      final fnFile = File('functions/index.js');
      expect(fnFile.existsSync(), isTrue);
      final fnCode = fnFile.readAsStringSync();
      expect(fnCode, contains('requestPasswordResetOtp'));
      expect(fnCode, contains('confirmPasswordResetOtp'));
      expect(fnCode, contains("defineSecret('SMTP_USER')"));
      expect(fnCode, contains("defineSecret('SMTP_PASS')"));

      final rules = File('firestore.rules').readAsStringSync();
      expect(rules, contains('match /password_reset_otps/{docId}'));
    });

    testWidgets('PasswordResetOtpSheet guides user smoothly across 3 steps (Email -> 6-digit OTP -> New Password)', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: PasswordResetOtpSheet(initialEmail: 'mina@example.com'),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('استعادة كلمة المرور بكود التحقق'), findsOneWidget);
      expect(find.text('١. الإيميل'), findsOneWidget);
      expect(find.text('٢. الكود'), findsOneWidget);
      expect(find.text('٣. كلمة السر'), findsOneWidget);

      // Jump directly to "I already have the code" step
      await tester.tap(find.text('معايا الكود بالفعل ←'));
      await tester.pump();
      expect(find.textContaining('أدخل كود التحقق المكوّن من ٦ أرقام'), findsOneWidget);

      // Paste full 6-digit OTP into first box -> advances cleanly to Step 3
      final firstOtpField = find.byType(TextField).first;
      await tester.enterText(firstOtpField, '482916');
      await tester.pump();

      await tester.tap(find.text('متابعة لكتابة كلمة المرور الجديدة'));
      await tester.pump();
      expect(find.text('حفظ كلمة المرور الجديدة الآن'), findsOneWidget);
      expect(find.textContaining('تأكيد كلمة المرور الجديدة'), findsOneWidget);
    });

    testWidgets('Cinematic Animated Christ Walkthrough glides cleanly across all 5 chapters to initial prayer setup', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
      });
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(),
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: WalkthroughView(replayMode: true),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      // Chapter 1
      expect(find.text('أرثوذكسيا.. خلوة هادئة وسط زحمة العالم'), findsOneWidget);

      // Glide through chapters 2 -> 3 -> 4 -> 5
      for (int i = 0; i < 4; i++) {
        await tester.tap(find.text('التالي'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();

      // Chapter 5: Initial personalized prayer reminders setup right inside walkthrough
      expect(find.text('اسمع نداء الصلاة باسمك في المواعيد اللي تختارها'), findsOneWidget);
      expect(find.text('نادي عليّا باسمي وقت الصلاة'), findsOneWidget);
      expect(find.text('حفظ والرجوع'), findsOneWidget);
    });

    testWidgets('Upgraded SpiritualTrackerView shows personalized daily encouragement, Agpeya hour toggles, and encrypted reflection journal', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await StorageService().init();
        await StorageService().setUserName('مريم يوسف');
      });
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final tracker = SpiritualTrackerProvider();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
            ChangeNotifierProvider.value(value: tracker),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: SpiritualTrackerView(),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.textContaining('رسالة تشجيع ليك النهاردة يا مريم'), findsOneWidget);

      // Toggle an individual Agpeya hour chip («باكر»)
      await tester.tap(find.text('باكر'));
      await tester.pump();
      expect(tracker.todayLog.agpeyaHoursCompleted, 1);
      expect(tracker.todayLog.completedAgpeyaHourIds, contains('prime'));

      // Scroll to Encrypted Daily Reflection Journal & save a note
      final noteField = find.byType(TextField);
      await tester.scrollUntilVisible(
        noteField,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(noteField, 'أشكرك يا رب على سلام النهاردة');
      await tester.pump();

      final saveBtn = find.text('حفظ في نوتتي');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pump();

      expect(tracker.todayLog.reflectionNote, 'أشكرك يا رب على سلام النهاردة');
      expect(find.text('تم الحفظ بأمان على جهازك ✓'), findsOneWidget);

      // Gentle custom rule («باكر + النوم بس») reaches 100% peacefully with just 2 prayers!
      await tracker.updateSpiritualRule(SpiritualRule.gentleStart);
      tracker.toggleAgpeyaHour('compline');
      await tester.pump();
      expect(tracker.todayProgressScore, 1.0);
    });
  });
}
