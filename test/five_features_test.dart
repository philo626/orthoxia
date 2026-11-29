import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:orthodox_app/core/services/church_visitor_guide_service.dart';
import 'package:orthodox_app/core/services/confession_queue_engine.dart';
import 'package:orthodox_app/core/services/live_liturgy_service.dart';
import 'package:orthodox_app/core/services/response_learning_service.dart';
import 'package:orthodox_app/core/services/service_prep_pack_service.dart';
import 'package:orthodox_app/models/confession_models.dart';
import 'package:orthodox_app/models/hymn_model.dart';
import 'package:orthodox_app/models/liturgy_model.dart';
import 'package:orthodox_app/views/church/church_page_view.dart';
import 'package:orthodox_app/views/liturgies/learn_response_view.dart';
import 'package:orthodox_app/views/liturgies/live_liturgy_sync_view.dart';
import 'package:orthodox_app/views/priest/prepare_service_pack_view.dart';

void main() {
  group('Phase 1 — ConfessionQueueEngine («نبّهني لما يقرب دوري»)', () {
    ConfessionSession makeSession({
      List<int> arrivedTickets = const [],
      bool isEnded = false,
      bool isCancelled = false,
      bool isOpen = true,
    }) {
      return ConfessionSession(
        id: 'sess_1',
        priestUid: 'priest_a',
        priestName: 'أبونا بولس',
        church: 'كنيسة العذراء بالمعادي',
        diocese: 'المعادي',
        dateIso: '2026-11-28',
        dayLabelAr: 'السبت ٢٨ نوفمبر',
        startTimeAr: '٤:٠٠ مساءً',
        isOpen: isOpen,
        isEnded: isEnded,
        isCancelled: isCancelled,
        lastArrivalTicket: arrivedTickets.isEmpty ? 0 : arrivedTickets.reduce((a, b) => a > b ? a : b),
        arrivedTicketNumbers: arrivedTickets,
        confirmedCount: 3,
        waitlistCount: 0,
      );
    }

    ConfessionAttendee makeAttendee({
      required String uid,
      String status = 'confirmed',
      String stage = 'planned',
      int arrivalNumber = 0,
      bool notify = true,
      bool sent = false,
      bool confessed = false,
    }) {
      return ConfessionAttendee(
        attendeeUid: uid,
        sessionId: 'sess_1',
        attendeeName: 'عضو $uid',
        queueNumber: 1,
        status: status,
        attendanceStage: stage,
        arrivalNumber: arrivalNumber,
        notifyNearTurn: notify,
        nearTurnAlertSent: sent,
        dayLabelAr: 'السبت ٢٨ نوفمبر',
        startTimeAr: '٤:٠٠ مساءً',
        confessed: confessed,
      );
    }

    test('Distinguishes «هحضر» (planned) from «وصلت» (arrived): planned member NEVER triggers queue alert', () {
      final session = makeSession(arrivedTickets: [1]);
      final planned = makeAttendee(uid: 'u2', stage: 'planned', arrivalNumber: 0, notify: true);
      final snap = ConfessionQueueEngine.evaluateForMember(session: session, myAttendance: planned);

      expect(snap.phase, MemberQueuePhase.plannedNotArrived);
      expect(snap.shouldFireNearTurnAlert, isFalse);
    });

    test('Fires alert ONCE when exactly 1 arrived person is ahead, and NOT when 2+ are ahead', () {
      final session = makeSession(arrivedTickets: [1, 2, 3]);
      final third = makeAttendee(uid: 'u3', stage: 'arrived', arrivalNumber: 3, notify: true);
      final second = makeAttendee(uid: 'u2', stage: 'arrived', arrivalNumber: 2, notify: true);

      final snap3 = ConfessionQueueEngine.evaluateForMember(session: session, myAttendance: third);
      expect(snap3.phase, MemberQueuePhase.arrivedWaiting);
      expect(snap3.peopleAhead, 2);
      expect(snap3.shouldFireNearTurnAlert, isFalse);

      final snap2 = ConfessionQueueEngine.evaluateForMember(session: session, myAttendance: second);
      expect(snap2.phase, MemberQueuePhase.onePersonAhead);
      expect(snap2.peopleAhead, 1);
      expect(snap2.shouldFireNearTurnAlert, isTrue);
      expect(snap2.alertReason, 'one_ahead');

      // After nearTurnAlertSent is marked true, repeated evaluations NEVER fire again
      final secondAlreadySent = makeAttendee(
        uid: 'u2',
        stage: 'arrived',
        arrivalNumber: 2,
        notify: true,
        sent: true,
      );
      final snap2Again = ConfessionQueueEngine.evaluateForMember(
        session: session,
        myAttendance: secondAlreadySent,
      );
      expect(snap2Again.shouldFireNearTurnAlert, isFalse);
    });

    test('Fires alert immediately when member becomes next directly due to ahead cancellation', () {
      // Ticket 1 cancelled before u2 was alerted -> only ticket 2 remains
      final sessionAfterCancel = makeSession(arrivedTickets: [2]);
      final u2 = makeAttendee(uid: 'u2', stage: 'arrived', arrivalNumber: 2, notify: true, sent: false);
      final snap = ConfessionQueueEngine.evaluateForMember(
        session: sessionAfterCancel,
        myAttendance: u2,
      );

      expect(snap.phase, MemberQueuePhase.nextImmediately);
      expect(snap.peopleAhead, 0);
      expect(snap.shouldFireNearTurnAlert, isTrue);
      expect(snap.alertReason, 'next_now');
    });

    test('NEVER fires stale alert after session ends or is cancelled, or if user opted out', () {
      final ended = makeSession(arrivedTickets: [1, 2], isEnded: true);
      final cancelled = makeSession(arrivedTickets: [1, 2], isCancelled: true);
      final active = makeSession(arrivedTickets: [1, 2]);
      final optedIn = makeAttendee(uid: 'u2', stage: 'arrived', arrivalNumber: 2, notify: true);
      final optedOut = makeAttendee(uid: 'u2', stage: 'arrived', arrivalNumber: 2, notify: false);

      expect(ConfessionQueueEngine.evaluateForMember(session: ended, myAttendance: optedIn).shouldFireNearTurnAlert, isFalse);
      expect(ConfessionQueueEngine.evaluateForMember(session: cancelled, myAttendance: optedIn).shouldFireNearTurnAlert, isFalse);
      expect(ConfessionQueueEngine.evaluateForMember(session: active, myAttendance: optedOut).shouldFireNearTurnAlert, isFalse);
      expect(ConfessionQueueEngine.lockScreenSafeBody, 'عندك تحديث بخصوص موعدك');
    });

    test('orderedArrivedWaiting excludes planned, cancelled, and confessed attendees and respects arrival order', () {
      final list = [
        makeAttendee(uid: 'planned', stage: 'planned', arrivalNumber: 0),
        makeAttendee(uid: 'done', stage: 'arrived', arrivalNumber: 1, confessed: true),
        makeAttendee(uid: 'late', stage: 'arrived', arrivalNumber: 4),
        makeAttendee(uid: 'early', stage: 'arrived', arrivalNumber: 2),
        makeAttendee(uid: 'cancel', status: 'cancelled', stage: 'arrived', arrivalNumber: 3),
      ];
      final ordered = ConfessionQueueEngine.orderedArrivedWaiting(list);
      expect(ordered.map((e) => e.attendeeUid).toList(), ['early', 'late']);

      final alertable = ConfessionQueueEngine.findNewlyAlertable(
        session: makeSession(arrivedTickets: [2, 4]),
        remainingArrivedWaiting: ordered,
      );
      expect(alertable.length, 2);
      expect(alertable[0].reason, 'next_now');
      expect(alertable[1].reason, 'one_ahead');
    });
  });

  group('Phase 2 — LiveLiturgyService & LiveLiturgySyncView («إحنا فين في القداس؟»)', () {
    Liturgy sampleLiturgy() => Liturgy(
          id: 'liturgy_basil',
          title: 'القداس الباسيلي',
          type: 'basil',
          description: 'القداس الباسيلي',
          sections: [
            LiturgySection(
              id: 'sec_0',
              title: 'تقديم الحمل',
              verses: [
                LiturgyVerse(
                  role: 'people',
                  roleArabic: 'الشعب',
                  coptic: 'Ⲁⲗⲗⲏⲗⲟⲩⲓⲁ',
                  arabized: 'الليلويا',
                  arabic: 'المجد والإكرام للثالوث القدوس',
                ),
              ],
            ),
            LiturgySection(
              id: 'sec_1',
              title: 'قداس الكلمة (البولس)',
              verses: [
                LiturgyVerse(
                  role: 'deacon',
                  roleArabic: 'الشماس',
                  coptic: 'Ⲡⲁⲩⲗⲟⲥ',
                  arabized: 'بولس عبد يسوع المسيح',
                  arabic: 'فصل من رسالة معلمنا بولس الرسول',
                ),
              ],
            ),
            LiturgySection(
              id: 'sec_2',
              title: 'الإنجيل المقدس',
              verses: [
                LiturgyVerse(
                  role: 'priest',
                  roleArabic: 'الكاهن',
                  coptic: 'Ⲉⲩⲁⲅⲅⲉⲗⲓⲟⲛ',
                  arabized: 'إفأنجليون',
                  arabic: 'قفوا بخوف أمام الله لنسمع الإنجيل المقدس',
                ),
              ],
            ),
          ],
        );

    LiveLiturgySession makeLiveSession({
      int idx = 1,
      String title = 'قداس الكلمة (البولس)',
      String status = 'live',
      bool offlineCache = false,
    }) =>
        LiveLiturgySession(
          sessionId: 'sess_live_1',
          churchKey: LiveLiturgyService.buildChurchKey('المعادي والبساتين ودار السلام وطرة', 'كنيسة العذراء بالمعادي'),
          churchName: 'كنيسة العذراء بالمعادي',
          diocese: 'المعادي والبساتين ودار السلام وطرة',
          priestUid: 'priest_a',
          priestName: 'أبونا بولس',
          liturgyId: 'liturgy_basil',
          serviceTitleAr: 'القداس الباسيلي',
          currentSectionIndex: idx,
          currentSectionTitle: title,
          status: status,
          deaconInviteCode: 'DM-7K9P',
          isFromOfflineCache: offlineCache,
          updatedAt: DateTime(2026, 11, 27, 8, 30),
        );

    test('Per-church key isolates different churches deterministically and deacon code normalizes cleanly', () {
      final keyA = LiveLiturgyService.buildChurchKey('المعادي', 'كنيسة العذراء بالمعادي');
      final keyA2 = LiveLiturgyService.buildChurchKey('المعادي', 'كنيسة العذراء بالمعادي');
      final keyB = LiveLiturgyService.buildChurchKey('المعادي', 'كنيسة مارجرجس بكوتسيكا');

      expect(keyA, keyA2);
      expect(keyA, isNot(keyB));
      expect(LiveLiturgyService.normalizeDeaconCode(' dm 4821 '), 'DM-4821');
      expect(LiveLiturgyService.normalizeDeaconCode('dm٤٨٢١'), 'DM-4821');
      expect(LiveLiturgyService.normalizeDeaconCode('7k9p'), 'DM-7K9P');
    });

    test('Offline snapshot saves & restores per church cleanly', () async {
      SharedPreferences.setMockInitialValues({});
      final svc = LiveLiturgyService();
      final s = makeLiveSession(idx: 2, title: 'الإنجيل المقدس');
      await svc.saveOfflineSnapshot(s);

      final loaded = await svc.loadOfflineSnapshot(s.churchKey);
      expect(loaded, isNotNull);
      expect(loaded!.currentSectionIndex, 2);
      expect(loaded.currentSectionTitle, 'الإنجيل المقدس');
      expect(loaded.isFromOfflineCache, isTrue);
    });

    testWidgets('Member follows live part, browses freely, sees «ارجع للجزء الحالي», offline «آخر جزء وصلك», reconnect & ended states', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final ctrl = StreamController<LiveLiturgySession?>.broadcast();
      addTearDown(ctrl.close);

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(1.6),
                disableAnimations: true,
              ),
              child: LiveLiturgySyncView(
                initialMode: LiveLiturgyViewMode.memberFollow,
                overrideSessionStream: ctrl.stream,
                overrideOfflineSnapshot: makeLiveSession(idx: 1, title: 'قداس الكلمة (البولس)', offlineCache: true),
                overrideLiturgy: sampleLiturgy(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // 1. Offline fallback immediately keeps saved text open with «آخر جزء وصلك»
      final listScroll = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(find.textContaining('آخر جزء وصلك'), 200, scrollable: listScroll);
      expect(find.textContaining('آخر جزء وصلك'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('فصل من رسالة معلمنا بولس الرسول'), 200, scrollable: listScroll);
      expect(find.text('فصل من رسالة معلمنا بولس الرسول'), findsOneWidget);

      // 2. Live connection returns -> status updates clearly & advances to Gospel
      ctrl.add(makeLiveSession(idx: 2, title: 'الإنجيل المقدس', offlineCache: false));
      await tester.pump();
      await tester.pump();
      await tester.scrollUntilVisible(find.textContaining('عاد الاتصال'), -200, scrollable: listScroll);
      expect(find.textContaining('عاد الاتصال'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('قفوا بخوف أمام الله لنسمع الإنجيل المقدس'), 200, scrollable: listScroll);
      expect(find.text('قفوا بخوف أمام الله لنسمع الإنجيل المقدس'), findsOneWidget);

      // 3. Member taps another part to read freely -> sticky «ارجع للجزء الحالي» appears
      final firstChip = find.text('تقديم الحمل');
      await tester.scrollUntilVisible(firstChip, -200, scrollable: listScroll);
      await tester.ensureVisible(firstChip);
      await tester.pump();
      await tester.tap(firstChip);
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('ارجع للجزء الحالي'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('المجد والإكرام للثالوث القدوس'), 200, scrollable: listScroll);
      expect(find.text('المجد والإكرام للثالوث القدوس'), findsOneWidget);

      // 4. Tapping «ارجع للجزء الحالي» snaps right back to live part (Gospel)
      await tester.tap(find.textContaining('ارجع للجزء الحالي'));
      await tester.pump();
      await tester.pump();
      await tester.scrollUntilVisible(find.text('قفوا بخوف أمام الله لنسمع الإنجيل المقدس'), 200, scrollable: listScroll);
      expect(find.text('قفوا بخوف أمام الله لنسمع الإنجيل المقدس'), findsOneWidget);

      // 5. Priest ends service -> clear ended status while text stays readable
      ctrl.add(makeLiveSession(idx: 2, title: 'الإنجيل المقدس', status: 'ended'));
      await tester.pump();
      await tester.pump();
      await tester.scrollUntilVisible(find.textContaining('انتهت الخدمة'), -200, scrollable: listScroll);
      expect(find.textContaining('انتهت الخدمة'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('قفوا بخوف أمام الله لنسمع الإنجيل المقدس'), 200, scrollable: listScroll);
      expect(find.text('قفوا بخوف أمام الله لنسمع الإنجيل المقدس'), findsOneWidget);
    });
  });

  group('Phase 3 — ChurchVisitorGuide («أول مرة أزور الكنيسة»)', () {
    test('Empty/unconfirmed guide NEVER guesses and returns «المعلومة لسه ما اتأكدتش» for all missing fields', () {
      final g = ChurchVisitorGuide.empty(
        diocese: 'المعادي والبساتين ودار السلام وطرة',
        churchName: 'كنيسة السيدة العذراء بالمعادي',
      );
      expect(g.displayLandmark, 'المعلومة لسه ما اتأكدتش');
      expect(g.displayDirections, 'المعلومة لسه ما اتأكدتش');
      expect(g.displayWheelchairStatus, 'المعلومة لسه ما اتأكدتش');
      expect(g.displayMeetingLocation, 'المعلومة لسه ما اتأكدتش');
      expect(g.displayLastUpdated, 'المعلومة لسه ما اتأكدتش');
      expect(g.hasSafePhotoUrl, isFalse);
    });

    testWidgets('Unconfirmed church card renders «المعلومة لسه ما اتأكدتش» with zero overflow on 320px @ 1.6x font scale and hides edit for regular member', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final emptyGuide = ChurchVisitorGuide.empty(
        diocese: 'المعادي والبساتين ودار السلام وطرة',
        churchName: 'كنيسة السيدة العذراء بالمعادي',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(1.6),
                disableAnimations: true,
              ),
              child: ChurchPageView(
                overrideGuide: emptyGuide,
                overrideCanEdit: false,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('أول مرة أزور الكنيسة'), findsOneWidget);
      expect(find.text('المعلومة لسه ما اتأكدتش'), findsWidgets);
      expect(find.text('تحديث'), findsNothing); // Regular member cannot edit
    });

    testWidgets('Confirmed church card displays written directions & accessibility even without photo, and shows edit button ONLY to authorized steward', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final confirmed = ChurchVisitorGuide(
        churchKey: 'ch_test_1',
        diocese: 'المعادي والبساتين ودار السلام وطرة',
        churchName: 'كنيسة السيدة العذراء بالمعادي',
        entrancePhotoUrl: '', // No photo loaded — written text MUST stay available!
        nearestLandmark: 'بجوار محطة مترو المعادي',
        arrivalDirections: 'الدخول من البوابة الرئيسية على كورنيش النيل.',
        wheelchairAccessStatus: 'yes',
        wheelchairNote: 'منحدر عند البوابة الجنوبية',
        meetingLocation: 'قاعة الاجتماع بالدور الأرضي يمين الحوش',
        updatedByUid: 'steward_1',
        updatedByName: 'أ. مينا مسؤول الكنيسة',
        lastUpdatedAt: DateTime(2026, 11, 27),
        isConfirmedRecord: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 720),
                textScaler: TextScaler.linear(1.4),
                disableAnimations: true,
              ),
              child: ChurchPageView(
                overrideGuide: confirmed,
                overrideCanEdit: true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('بجوار محطة مترو المعادي'), findsOneWidget);
      expect(find.text('الدخول من البوابة الرئيسية على كورنيش النيل.'), findsOneWidget);
      expect(find.textContaining('نعم — يوجد مدخل مناسب للكراسي المتحركة'), findsOneWidget);
      expect(find.text('قاعة الاجتماع بالدور الأرضي يمين الحوش'), findsOneWidget);
      expect(find.textContaining('27/11/2026'), findsOneWidget);
      expect(find.text('تحديث'), findsOneWidget);
    });
  });

  group('Phase 4 — ResponseLearningService & LearnResponseView («اتعلّم المرد معايا»)', () {
    test('Loads authentic primary response verbatim from assets/data/hymns.json and honestly flags synthetic 16s timestamps', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      final svc = ResponseLearningService();
      final lesson = await svc.loadPrimaryLesson();

      expect(lesson, isNotNull);
      expect(lesson!.hymn.id, 'departed-litany-response');
      expect(lesson.hymn.title, 'مرد أوشية الراقدين');
      expect(lesson.sentences.length, 3);
      expect(lesson.sentences.first.coptic, isNotEmpty);
      expect(lesson.sentences.first.arabized, isNotEmpty);
      expect(lesson.sentences.first.arabic, isNotEmpty);
      // Uniform 16000ms blocks MUST be detected as unreviewed timestamps!
      expect(lesson.hasReviewedPerLineTimestamps, isFalse);

      // Local progress round-trip
      await svc.saveMasteredSentences(lesson.hymn.id, {0, 2});
      final loaded = await svc.loadMasteredSentences(lesson.hymn.id);
      expect(loaded, {0, 2});
    });

    testWidgets('«جرّب لوحدك» hides and restores Arabic pronunciation, persists local mastery, and discloses missing line timestamps on 320px @ 1.6x', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final mockLesson = ResponseLesson(
        hymn: Hymn(
          id: 'departed-litany-response',
          title: 'مرد أوشية الراقدين',
          categoryId: 'liturgical',
          categoryName: 'القداس',
          cantor: 'المرتل إبراهيم عياد',
          audioUrl: 'https://example.com/audio.mp3',
          versesCount: 2,
          verses: [
            HymnVerse(
              coptic: '+ Ⲧⲱⲃϩ ⲉ̀ϫⲉⲛ ⲛⲉⲛⲓⲟϯ',
              arabized: 'طوبه إيچين نينيوتي',
              arabic: 'اطلبوا عن آبائنا',
              startMs: 0,
              endMs: 16000,
            ),
            HymnVerse(
              coptic: '+ Ϩⲓⲛⲁ ⲛ̀ⲧⲉ Ⲡⲓⲭ̀ⲣⲓⲥⲧⲟⲥ',
              arabized: 'هينا إنتي بيخريستوس',
              arabic: 'لكي المسيح إلهنا',
              startMs: 16000,
              endMs: 32000,
            ),
          ],
        ),
        liturgyId: 'liturgy_basil',
        liturgySectionIndex: 7,
        liturgySectionTitle: '٨. السبع أواشي الصغار ومجمع الآباء القديسين والترحيم',
        hasReviewedPerLineTimestamps: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(1.6),
                disableAnimations: true,
              ),
              child: LearnResponseView(
                overrideLesson: mockLesson,
                disableAudioBindings: true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      // Honest disclosure about unreviewed timestamps (scroll into 320x640 @ 1.6x viewport)
      final learnScroll = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(find.textContaining('بدون توقيتات مراجَعة'), 200, scrollable: learnScroll);
      expect(find.textContaining('بدون توقيتات مراجَعة'), findsOneWidget);

      // Scroll down inside the 320x640 @ 1.6x viewport to reach the sentence training card
      final copticFinder = find.text('+ Ⲧⲱⲃϩ ⲉ̀ϫⲉⲛ ⲛⲉⲛⲓⲟϯ');
      await tester.scrollUntilVisible(copticFinder, 200, scrollable: learnScroll);
      await tester.pump();

      // Coptic + Pronunciation + Meaning visible initially
      expect(copticFinder, findsOneWidget);
      await tester.scrollUntilVisible(find.text('طوبه إيچين نينيوتي'), 200, scrollable: learnScroll);
      expect(find.text('طوبه إيچين نينيوتي'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('اطلبوا عن آبائنا'), 200, scrollable: learnScroll);
      expect(find.text('اطلبوا عن آبائنا'), findsOneWidget);

      // Scroll slightly to «جرّب لوحدك» toggle button -> pronunciation hides!
      final tryBtn = find.widgetWithText(ElevatedButton, 'جرّب لوحدك');
      await tester.scrollUntilVisible(tryBtn, -200, scrollable: learnScroll);
      await tester.ensureVisible(tryBtn);
      await tester.pump();
      await tester.tap(tryBtn);
      await tester.pump();
      expect(find.text('أظهر النطق تاني'), findsOneWidget);
      await tester.scrollUntilVisible(copticFinder, 200, scrollable: learnScroll);
      expect(find.text('طوبه إيچين نينيوتي'), findsNothing);

      // Scroll back & tap «أظهر النطق تاني» -> pronunciation reappears!
      final showBtn = find.text('أظهر النطق تاني');
      await tester.scrollUntilVisible(showBtn, -200, scrollable: learnScroll);
      await tester.ensureVisible(showBtn);
      await tester.pump();
      await tester.tap(showBtn);
      await tester.pump();
      await tester.scrollUntilVisible(find.text('طوبه إيچين نينيوتي'), 200, scrollable: learnScroll);
      expect(find.text('طوبه إيچين نينيوتي'), findsOneWidget);

      // Mark sentence mastered -> progress persists locally
      final masterBtn = find.text('اتقنت هذه الجملة ✓');
      await tester.scrollUntilVisible(masterBtn, 200, scrollable: learnScroll);
      await tester.ensureVisible(masterBtn);
      await tester.pump();
      await tester.tap(masterBtn);
      await tester.pump();
      await tester.pump();
      final saved = await ResponseLearningService().loadMasteredSentences('departed-litany-response');
      expect(saved, contains(0));
    });
  });

  group('Phase 5 — ServicePrepPackService & PrepareServicePackView («جهّزلي خدمة بكرة»)', () {
    test('Assembles real tomorrow pack, deduplicates identical downloads, retries failed items, keeps partial pack usable, and survives simulated airplane-mode restart with saved last position', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      final tempDir = await Directory.systemTemp.createTemp('orthodox_pack_test_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      int downloadHits = 0;
      bool failFirstUrlOnce = true;
      String? failedUrl;

      final mockClient = MockClient((req) async {
        if (req.method == 'HEAD') {
          return http.Response('', 200, headers: {'content-length': '204800'});
        }
        downloadHits++;
        if (failFirstUrlOnce) {
          failFirstUrlOnce = false;
          failedUrl = req.url.toString();
          return http.Response('error', 503);
        }
        return http.Response.bytes(List<int>.filled(4096, 7), 200);
      });

      final svc = ServicePrepPackService();
      final tomorrow = DateTime(2026, 11, 28);
      final assembled = await svc.assemblePack(
        diocese: 'المعادي والبساتين ودار السلام وطرة',
        churchName: 'كنيسة السيدة العذراء بالمعادي',
        date: tomorrow,
        serviceType: 'liturgy_basil',
        probeRemoteSizes: true,
        overrideCacheDir: tempDir,
        overrideHttpClient: mockClient,
      );

      expect(assembled.items, isNotEmpty);
      expect(assembled.readyCount, greaterThan(5)); // Readings + Synaxarium + Liturgy sections
      expect(assembled.pendingCount, greaterThan(0)); // Remote audio hymns
      expect(assembled.totalPendingDownloadBytes, greaterThan(0));

      // Download all pending -> first hymn fails once, rest succeed!
      final afterFirstRun = await svc.downloadPendingItems(
        assembled,
        overrideCacheDir: tempDir,
        overrideHttpClient: mockClient,
      );
      expect(afterFirstRun.failedCount, 1);
      expect(afterFirstRun.usableItems.length, greaterThan(5)); // Partial pack stays usable!
      final hitsAfterFirstRun = downloadHits;

      // Retry pending/failed -> ONLY the 1 failed item downloads; already-cached files are NEVER re-downloaded!
      final afterRetry = await svc.downloadPendingItems(
        afterFirstRun,
        overrideCacheDir: tempDir,
        overrideHttpClient: mockClient,
      );
      expect(afterRetry.failedCount, 0);
      expect(afterRetry.pendingCount, 0);
      expect(downloadHits, hitsAfterFirstRun + 1); // Strictly 1 extra HTTP GET, ZERO duplicate downloads!
      expect(failedUrl, isNotNull);

      // Save last part position & simulate app kill + reopen in Airplane Mode (ZERO network!)
      await svc.saveLastPartIndex(afterRetry.packId, 3);
      final reloaded = await svc.loadPackById(afterRetry.packId, verifyFiles: true);
      expect(reloaded, isNotNull);
      expect(reloaded!.lastPartIndex, 3);
      expect(reloaded.pendingCount, 0);
      expect(reloaded.readyCount, afterRetry.readyCount);

      // Assembling a SECOND pack on another date reusing the same hymns MUST deduplicate from disk (0 new GETs!)
      final secondPack = await svc.assemblePack(
        diocese: 'المعادي والبساتين ودار السلام وطرة',
        churchName: 'كنيسة السيدة العذراء بالمعادي',
        date: DateTime(2026, 11, 29),
        serviceType: 'liturgy_basil',
        probeRemoteSizes: false,
        overrideCacheDir: tempDir,
        overrideHttpClient: mockClient,
      );
      final hitsBeforeSecond = downloadHits;
      await svc.downloadPendingItems(
        secondPack,
        overrideCacheDir: tempDir,
        overrideHttpClient: mockClient,
      );
      expect(downloadHits, hitsBeforeSecond); // Zero duplicate downloads across packs!
    });

    testWidgets('Displays «جاهز بدون نت», «محتاج تنزيل», «غير متاح», pre-download size, retry, and «ابدأ الخدمة» opening part 0 & saving position on 320px @ 1.6x', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final samplePack = PreparedServicePack(
        packId: 'pack_ui_1',
        churchKey: 'ch_test',
        diocese: 'المعادي والبساتين ودار السلام وطرة',
        churchName: 'كنيسة السيدة العذراء بالمعادي',
        dateIso: '2026-11-28',
        copticDateLabel: '١٩ هاتور ١٧٤٣ ش',
        copticSeasonName: 'طقس سنوي',
        serviceType: 'liturgy_basil',
        serviceTypeLabel: 'القداس الباسيلي',
        items: const [
          ServicePackItem(
            id: 'r1',
            title: 'قراءة البولس',
            subtitle: 'رومية ٨ : ١-١٠',
            kind: PackItemKind.reading,
            contentText: 'إذًا لا شيء من الدينونة الآن...',
            availability: PackItemAvailability.readyOffline,
          ),
          ServicePackItem(
            id: 'p1',
            title: 'تقدمة الحمل',
            subtitle: 'القداس الباسيلي',
            kind: PackItemKind.prayer,
            contentText: 'فلنشكر صانع الخيرات الرحوم',
            availability: PackItemAvailability.readyOffline,
          ),
          ServicePackItem(
            id: 'h1',
            title: 'لحن: مرد أوشية الراقدين',
            subtitle: 'بصوت المرتل إبراهيم عياد',
            kind: PackItemKind.hymnAudio,
            remoteUrl: 'https://example.com/a.mp3',
            sizeBytes: 512 * 1024,
            availability: PackItemAvailability.needsDownload,
          ),
          ServicePackItem(
            id: 'h2',
            title: 'لحن فاشل مؤقتاً',
            subtitle: 'بصوت المرتل',
            kind: PackItemKind.hymnAudio,
            remoteUrl: 'https://example.com/b.mp3',
            sizeBytes: 256 * 1024,
            availability: PackItemAvailability.failed,
            errorMessage: 'تعذر التنزيل — أعد المحاولة',
          ),
          ServicePackItem(
            id: 'h3',
            title: 'لحن بدون تسجيل',
            subtitle: 'تسجيل صوتي غير متاح',
            kind: PackItemKind.hymnAudio,
            availability: PackItemAvailability.unavailable,
          ),
        ],
        lastPartIndex: 0,
        updatedAtIso: '2026-11-27T00:00:00Z',
      );
      await ServicePrepPackService().savePack(samplePack);

      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(1.6),
                disableAnimations: true,
              ),
              child: PrepareServicePackView(overridePack: samplePack),
            ),
          ),
        ),
      );
      await tester.pump();

      // Scroll to pack summary & verify pre-download size + exact statuses + retry button
      final startBtn = find.textContaining('ابدأ الخدمة');
      await tester.scrollUntilVisible(startBtn, 200, scrollable: find.byType(Scrollable).first);
      expect(find.textContaining('حجم التنزيل المطلوب'), findsOneWidget);
      expect(find.textContaining('768 ك.ب'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('غير متاح'), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text('جاهز بدون نت'), findsWidgets);
      expect(find.text('محتاج تنزيل'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
      expect(find.text('غير متاح'), findsOneWidget);

      // Scroll back and center «ابدأ الخدمة» in the 320x640 viewport -> opens first usable part!
      await tester.scrollUntilVisible(startBtn, -200, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(startBtn);
      await tester.pump();
      await tester.tap(startBtn);
      await tester.pumpAndSettle();

      expect(find.text('قراءة البولس'), findsWidgets);
      expect(find.text('إذًا لا شيء من الدينونة الآن...'), findsOneWidget);

      // Tap «الجزء التالي» -> moves to part 2 and persists lastPartIndex = 1!
      await tester.tap(find.text('الجزء التالي'));
      await tester.pump();
      expect(find.text('تقدمة الحمل'), findsWidgets);
      final persisted = await ServicePrepPackService().loadPackById('pack_ui_1', verifyFiles: false);
      expect(persisted?.lastPartIndex, 1);
    });
  });
}
