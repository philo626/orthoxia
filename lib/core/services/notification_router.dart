import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/agpeya_model.dart';
import '../../views/confession/fathers_directory_view.dart';
import '../../views/confession/priest_dashboard_view.dart';
import '../../views/liturgical/agpeya_reader_view.dart';
import '../../views/liturgical/agpeya_view.dart';
import '../../views/liturgical/tasbeha_pascha_view.dart';
import '../../views/spiritual/daily_quiet_time_view.dart';
import '../../views/synaxarium/coptic_birthday_saints_view.dart';
import '../../views/synaxarium/my_patron_saint_view.dart';
import '../../views/synaxarium/synaxarium_daily_view.dart';
import '../widgets/luxe_widgets.dart';

/// Unified Notification Deep-Link Router:
/// Routes EVERY local & FCM notification tap (cold launch, background resume, or foreground)
/// straight to its exact destination screen — e.g.:
/// - `agpeya:prime`    -> opens `AgpeyaReaderView` directly on صلاة باكر
/// - `agpeya:terce`    -> opens `AgpeyaReaderView` directly on صلاة الساعة الثالثة
/// - `agpeya:sext`     -> opens `AgpeyaReaderView` directly on صلاة الساعة السادسة
/// - `agpeya:none`     -> opens `AgpeyaReaderView` directly on صلاة الساعة التاسعة
/// - `agpeya:vespers`  -> opens `AgpeyaReaderView` directly on صلاة الغروب
/// - `agpeya:compline` -> opens `AgpeyaReaderView` directly on صلاة النوم
/// - `agpeya:veil`     -> opens `AgpeyaReaderView` directly on صلاة الستار
/// - `agpeya:midnight` -> opens `AgpeyaReaderView` directly on صلاة نصف الليل
/// - `daily_verse`     -> opens `DailyQuietTimeView`
/// - `patron_saint`    -> opens `MyPatronSaintView`
/// - `family_prayer`   -> opens `AgpeyaView`
/// - `synaxarium`      -> opens `SynaxariumDailyView`
/// - `tasbeha_feasts`  -> opens `TasbehaPaschaView(initialTab: 2)` (الأعياد والأصوام)
/// - `coptic_birthday` -> opens `CopticBirthdaySaintsView`
/// - `confession_queue`-> opens `FathersDirectoryView`
/// - `priest_service`  -> switches to tab 2 on Priest shell or pushes `PriestDashboardView`
class NotificationRouter {
  static List<AgpeyaHour>? _cachedHours;
  static bool _isNavigating = false;

  static Future<List<AgpeyaHour>> _loadAgpeyaHours() async {
    if (_cachedHours != null && _cachedHours!.isNotEmpty) {
      return _cachedHours!;
    }
    try {
      final raw = await rootBundle.loadString('assets/data/agpeya.json');
      final list = jsonDecode(raw) as List;
      _cachedHours = list.map((item) => AgpeyaHour.fromJson(item)).toList();
      return _cachedHours!;
    } catch (_) {
      return const [];
    }
  }

  static Future<void> handlePayload(
    BuildContext context,
    String rawPayload, {
    void Function(int tabIndex)? onSelectTab,
    bool isPriestShell = false,
  }) async {
    final payload = rawPayload.trim();
    if (payload.isEmpty || _isNavigating || !context.mounted) return;
    _isNavigating = true;

    try {
      // 1. Direct Agpeya Hour Deep-Link (`agpeya:prime`, `agpeya:terce`, ...)
      if (payload.startsWith('agpeya:')) {
        final hourId = payload.substring('agpeya:'.length).trim();
        final hours = await _loadAgpeyaHours();
        if (!context.mounted) return;
        if (hours.isNotEmpty) {
          final target = hours.firstWhere(
            (h) => h.id == hourId,
            orElse: () => hours.first,
          );
          Navigator.of(context).push(
            luxeRoute(AgpeyaReaderView(hour: target, allHours: hours)),
          );
        } else {
          Navigator.of(context).push(luxeRoute(const AgpeyaView()));
        }
        return;
      }

      // 2. All other canonical notification types
      switch (payload) {
        case 'daily_verse':
          Navigator.of(context).push(luxeRoute(const DailyQuietTimeView()));
          return;
        case 'patron_saint':
          Navigator.of(context).push(luxeRoute(const MyPatronSaintView()));
          return;
        case 'family_prayer':
          Navigator.of(context).push(luxeRoute(const AgpeyaView()));
          return;
        case 'synaxarium':
          Navigator.of(context).push(luxeRoute(const SynaxariumDailyView()));
          return;
        case 'tasbeha_feasts':
          Navigator.of(context).push(
            luxeRoute(const TasbehaPaschaView(initialTab: 2)),
          );
          return;
        case 'coptic_birthday':
          Navigator.of(context).push(luxeRoute(const CopticBirthdaySaintsView()));
          return;
        case 'confession_queue':
          Navigator.of(context).push(luxeRoute(const FathersDirectoryView()));
          return;
        case 'priest_service':
          if (isPriestShell && onSelectTab != null) {
            onSelectTab(2);
          } else {
            Navigator.of(context).push(luxeRoute(const PriestDashboardView()));
          }
          return;
        default:
          return;
      }
    } finally {
      _isNavigating = false;
    }
  }
}
