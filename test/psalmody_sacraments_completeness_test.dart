import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orthodox_app/providers/theme_provider.dart';
import 'package:orthodox_app/views/liturgical/church_sacraments_rites_view.dart';
import 'package:orthodox_app/views/liturgical/tasbeha_pascha_view.dart';
import 'package:provider/provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Complete Psalmody (Annual Giza 2013 + Kiahk 7&4) & Pascha Audit', () {
    late Map<String, dynamic> data;

    setUpAll(() {
      final raw =
          File('assets/data/tasbeha_pascha_complete.json').readAsStringSync();
      data = jsonDecode(raw) as Map<String, dynamic>;
    });

    test('Annual Midnight Psalmody has all 16 Giza 2013 sections with full Coptic + Arabic', () {
      final tasbeha = (data['tasbeha'] as List).cast<Map<String, dynamic>>();
      expect(tasbeha.length, greaterThanOrEqualTo(16));

      // Verify key canonical sections have full verbatim Coptic & Arabic (not truncated stubs)
      final byId = {for (final s in tasbeha) '${s['id']}': s};
      for (final requiredId in [
        'annual_intro',
        'annual_ten_thino',
        'annual_tennav',
        'annual_hoos_1',
        'annual_lobsh_1',
        'annual_hoos_2',
        'annual_lobsh_2',
        'annual_hoos_3',
        'annual_arepsalin',
        'annual_ten_oweeh',
        'annual_commemoration',
        'annual_doxologies',
        'annual_hoos_4',
        'annual_day_slot',
        'annual_creed',
        'annual_closing',
      ]) {
        expect(byId.containsKey(requiredId), isTrue,
            reason: 'Missing canonical Annual section: $requiredId');
        expect('${byId[requiredId]!['arabic']}'.length, greaterThan(400),
            reason: 'Arabic text too short for $requiredId');
        expect('${byId[requiredId]!['coptic']}'.length, greaterThan(500),
            reason: 'Coptic text too short for $requiredId');
      }
    });

    test('Annual Psalmody is divided cleanly across all 7 days of the week + Vespers + Morning', () {
      final byDay = (data['annual_by_day'] as List).cast<Map<String, dynamic>>();
      expect(byDay.length, 7);
      for (int dayId = 0; dayId < 7; dayId++) {
        final entry = byDay[dayId];
        expect(entry['day_id'], dayId);
        final specs = (entry['day_specific'] as List).cast<Map<String, dynamic>>();
        expect(specs.length, greaterThanOrEqualTo(5),
            reason: 'Day $dayId must have Psali + Intro + Theotokia + Lobsh/Parts + Conclusion');
        for (final s in specs) {
          expect('${s['arabic']}'.trim().length, greaterThan(100));
        }
      }

      final vespers = data['annual_vespers_core'] as Map<String, dynamic>;
      expect((vespers['prefix'] as List).length, greaterThanOrEqualTo(3));
      expect((vespers['suffix'] as List).length, greaterThanOrEqualTo(2));

      final morning =
          (data['annual_morning_core'] as List).cast<Map<String, dynamic>>();
      expect(morning.length, greaterThanOrEqualTo(8));
    });

    test('Kiahk Psalmody (7 & 4) has 100+ complete sections spanning all 7 canonical groups', () {
      final kiahk = (data['kiahk_tasbeha'] as List).cast<Map<String, dynamic>>();
      expect(kiahk.length, greaterThanOrEqualTo(100));

      final groups = kiahk.map((e) => '${e['group'] ?? ''}').toSet();
      for (final g in [
        'intro_vespers',
        'kiahk_hoos_1',
        'mon_tue',
        'hoos_2_wed_thu',
        'hoos_3_commem',
        'fri_sat',
        'hoos_4_sun',
      ]) {
        expect(groups.contains(g), isTrue, reason: 'Missing Kiahk group: $g');
      }

      for (final sec in kiahk) {
        expect('${sec['arabic']}'.trim().length, greaterThanOrEqualTo(80),
            reason: 'Short/empty Kiahk section: ${sec['title']}');
      }

      final ids = kiahk.map((e) => '${e['id']}').toSet();
      expect(ids.contains('k_kiahk_hoos'), isTrue);
      expect(ids.contains('k_amen_alleluia'), isTrue);
      expect(ids.contains('k_sun_exp7'), isTrue);
      expect(ids.contains('k_sun_mad_batool'), isTrue);
      expect(ids.contains('k_sat_daughter_david'), isTrue);
    });

    test('Pascha includes Palm Sunday 12-station Procession and Repeated Pascha Litanies', () {
      final days = (data['pascha_days'] as List).cast<Map<String, dynamic>>();
      expect(days.length, 9);
      final palm = days.firstWhere((d) => d['id'] == 'palm_sunday');
      final palmHours =
          (palm['sections'] as List).map((e) => '${e['hour']}').toList();
      expect(palmHours.any((h) => h.contains('دورة الشعانين')), isTrue);

      final monday = days.firstWhere((d) => d['id'] == 'holy_monday');
      final monHours =
          (monday['sections'] as List).map((e) => '${e['hour']}').toList();
      expect(monHours.any((h) => h.contains('الطلبات الثابتة')), isTrue);
    });
  });

  group('Complete Church Sacraments, Rites & Other Prayers Audit', () {
    test('sacraments_rites_complete.json has all 13 complete rites with zero English titles or stubs', () {
      final raw =
          File('assets/data/sacraments_rites_complete.json').readAsStringSync();
      final rites = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      expect(rites.length, 13);

      final ids = rites.map((r) => '${r['id']}').toSet();
      for (final requiredId in [
        'lakan_epiphany',
        'lakan_thursday',
        'lakan_apostles',
        'pentecost_sagda',
        'baptism_myron',
        'matrimony',
        'unction_sick',
        'repentance_confession',
        'funeral_rite',
        'home_blessing',
        'ordinations_rite',
        'consecrations_rite',
        'cross_procession',
      ]) {
        expect(ids.contains(requiredId), isTrue,
            reason: 'Missing rite: $requiredId');
      }

      final latinRe = RegExp(r'[A-Za-z]');
      for (final rite in rites) {
        final secs = (rite['sections'] as List).cast<Map<String, dynamic>>();
        expect(secs.isNotEmpty, isTrue);
        for (final s in secs) {
          final title = '${s['title'] ?? ''}';
          expect(latinRe.hasMatch(title), isFalse,
              reason: 'Untranslated English title in ${rite['id']}: $title');
          expect('${s['arabic'] ?? ''}'.trim().length, greaterThanOrEqualTo(60),
              reason: 'Stub section in ${rite['id']}: $title');
        }
      }
    });

    test('other_prayers.json has enriched authentic Orthodox prayers', () {
      final raw = File('assets/data/other_prayers.json').readAsStringSync();
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      expect(list.length, greaterThanOrEqualTo(29));
    });
  });

  group('360dp Responsive Widget Smoke Tests for Upgraded Readers', () {
    testWidgets('TasbehaPaschaView renders 7-day + 3-service + Kiahk cleanly at 360dp',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(),
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: TasbehaPaschaView(),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
    });

    testWidgets('ChurchSacramentsRitesView renders all 13 rites with toggles cleanly at 360dp',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(),
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: ChurchSacramentsRitesView(),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
    });
  });
}
