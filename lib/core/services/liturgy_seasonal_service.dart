import 'dart:convert';
import 'package:flutter/services.dart';
import 'coptic_calendar_service.dart';

/// Loads `assets/data/liturgy_seasonal_pack.json` containing:
/// - All 12 canonical Coptic Orthodox seasonal occasions (Cymbals, Praxis, Gospel,
///   Aspasmos Adam/Watos, Hiten & Distribution responses)
/// - The 3 canonical seasonal litanies (Waters of the River, Crops/Herbs, Airs/Fruits)
///   automatically selected by the exact Coptic calendar date.
class LiturgySeasonalService {
  static Map<String, dynamic>? _cache;

  static Future<Map<String, dynamic>> loadPack() async {
    if (_cache != null) return _cache!;
    try {
      final raw = await rootBundle.loadString('assets/data/liturgy_seasonal_pack.json');
      _cache = jsonDecode(raw) as Map<String, dynamic>;
      return _cache!;
    } catch (_) {
      return const {'seasonal_litanies': [], 'occasions': []};
    }
  }

  /// Exact canonical Coptic Orthodox seasonal litany ID for any Coptic date:
  /// - 12 Paona (month 10, day 12) .. 9 Baba (month 2, day 9) -> 'waters' (مياه النهر)
  /// - 10 Baba (month 2, day 10) .. 10 Toba (month 5, day 10) -> 'crops' (الزروع والعشب)
  /// - 11 Toba (month 5, day 11) .. 11 Paona (month 10, day 11) -> 'airs' (الأهوية والثمار)
  static String activeLitanyIdForDate(CopticDate c) {
    final md = c.month * 100 + c.day;
    if (md >= 1012 || md <= 209) return 'waters';
    if (md >= 210 && md <= 510) return 'crops';
    return 'airs';
  }

  /// Auto-detects the most specific of the 12 occasions for today's Coptic liturgical date.
  static String detectOccasionKey(CopticDate c) {
    final s = c.seasonName;
    if (c.month == 4 && c.day == 29) return 'nativity';
    if (c.month == 5 && c.day == 11) return 'epiphany';
    if (c.month == 4 && c.day <= 28) return 'kiahk';
    if (s.contains('الشعانين')) return 'palm_sunday';
    if (s.contains('الصعود')) return 'ascension';
    if (s.contains('العنصرة')) return 'pentecost';
    if (s.contains('القيامة') || s.contains('الخماسين')) return 'resurrection';
    if (s.contains('الكبير') || s.contains('نينوى') || s.contains('البصخة')) {
      return 'great_lent';
    }
    if (s.contains('الرسل')) return 'apostles';
    if (s.contains('العذراء') || (c.month == 12 && c.day <= 16)) {
      return 'virgin_mary';
    }
    if (s.contains('النيروز') || s.contains('الصليب') || (c.month == 1 && c.day <= 19)) {
      return 'nayrouz_cross';
    }
    return 'annual';
  }

  static Future<Map<String, dynamic>?> getActiveLitany([CopticDate? cDate]) async {
    final pack = await loadPack();
    final c = cDate ?? CopticCalendarService.todayLiturgical();
    final id = activeLitanyIdForDate(c);
    final list = (pack['seasonal_litanies'] as List? ?? []);
    for (final item in list) {
      if (item is Map && item['id'] == id) {
        return Map<String, dynamic>.from(item);
      }
    }
    return list.isNotEmpty ? Map<String, dynamic>.from(list.first as Map) : null;
  }

  static Future<List<Map<String, dynamic>>> getAllOccasions() async {
    final pack = await loadPack();
    return (pack['occasions'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }
}
