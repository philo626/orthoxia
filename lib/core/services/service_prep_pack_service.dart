import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/hymn_model.dart';
import '../../models/liturgy_model.dart';
import 'coptic_calendar_service.dart';
import 'live_liturgy_service.dart';
import 'security_guard_service.dart';

/// Availability status for each item inside a prepared offline service pack («جهّزلي خدمة بكرة»).
enum PackItemAvailability {
  readyOffline,
  needsDownload,
  downloading,
  failed,
  unavailable,
}

enum PackItemKind { reading, synaxarium, prayer, hymnAudio }

class ServicePackItem {
  final String id;
  final String title;
  final String subtitle;
  final PackItemKind kind;

  /// Offline text body (readings, synaxarium, or liturgy section prayers) — ALWAYS readable offline.
  final String contentText;

  /// Optional Coptic / Arabized lines for liturgical prayers or hymns.
  final String copticText;
  final String arabizedText;

  /// Remote HTTPS audio URL (for hymns). Empty when text-only or unavailable.
  final String remoteUrl;

  /// Deterministic local cache file path once downloaded on device.
  final String localFilePath;

  /// Byte size (`0` for already bundled text assets; remote size in bytes for downloadable audio).
  final int sizeBytes;
  final bool sizeIsEstimate;
  final PackItemAvailability availability;
  final String errorMessage;

  const ServicePackItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.kind,
    this.contentText = '',
    this.copticText = '',
    this.arabizedText = '',
    this.remoteUrl = '',
    this.localFilePath = '',
    this.sizeBytes = 0,
    this.sizeIsEstimate = false,
    required this.availability,
    this.errorMessage = '',
  });

  bool get isUsableNow =>
      availability == PackItemAvailability.readyOffline ||
      (contentText.trim().isNotEmpty && availability != PackItemAvailability.unavailable);

  String get statusLabelAr {
    switch (availability) {
      case PackItemAvailability.readyOffline:
        return 'جاهز بدون نت';
      case PackItemAvailability.needsDownload:
        return 'محتاج تنزيل';
      case PackItemAvailability.downloading:
        return 'جاري التنزيل...';
      case PackItemAvailability.failed:
        return 'فشل التنزيل';
      case PackItemAvailability.unavailable:
        return 'غير متاح';
    }
  }

  ServicePackItem copyWith({
    String? localFilePath,
    int? sizeBytes,
    bool? sizeIsEstimate,
    PackItemAvailability? availability,
    String? errorMessage,
  }) {
    return ServicePackItem(
      id: id,
      title: title,
      subtitle: subtitle,
      kind: kind,
      contentText: contentText,
      copticText: copticText,
      arabizedText: arabizedText,
      remoteUrl: remoteUrl,
      localFilePath: localFilePath ?? this.localFilePath,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      sizeIsEstimate: sizeIsEstimate ?? this.sizeIsEstimate,
      availability: availability ?? this.availability,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'kind': kind.name,
        'contentText': contentText,
        'copticText': copticText,
        'arabizedText': arabizedText,
        'remoteUrl': remoteUrl,
        'localFilePath': localFilePath,
        'sizeBytes': sizeBytes,
        'sizeIsEstimate': sizeIsEstimate,
        'availability': availability.name,
        'errorMessage': errorMessage,
      };

  factory ServicePackItem.fromJson(Map<String, dynamic> m) {
    final kindName = '${m['kind'] ?? 'reading'}';
    final availName = '${m['availability'] ?? 'unavailable'}';
    return ServicePackItem(
      id: '${m['id'] ?? ''}',
      title: '${m['title'] ?? ''}',
      subtitle: '${m['subtitle'] ?? ''}',
      kind: PackItemKind.values.firstWhere(
        (k) => k.name == kindName,
        orElse: () => PackItemKind.reading,
      ),
      contentText: '${m['contentText'] ?? ''}',
      copticText: '${m['copticText'] ?? ''}',
      arabizedText: '${m['arabizedText'] ?? ''}',
      remoteUrl: '${m['remoteUrl'] ?? ''}',
      localFilePath: '${m['localFilePath'] ?? ''}',
      sizeBytes: (m['sizeBytes'] as num?)?.toInt() ?? 0,
      sizeIsEstimate: m['sizeIsEstimate'] == true,
      availability: PackItemAvailability.values.firstWhere(
        (a) => a.name == availName,
        orElse: () => PackItemAvailability.unavailable,
      ),
      errorMessage: '${m['errorMessage'] ?? ''}',
    );
  }
}

class PreparedServicePack {
  final String packId;
  final String churchKey;
  final String diocese;
  final String churchName;
  final String dateIso; // YYYY-MM-DD
  final String copticDateLabel;
  final String copticSeasonName;
  final String serviceType; // 'liturgy_basil' | 'liturgy_gregory' | 'liturgy_cyril' | 'raising_incense'
  final String serviceTypeLabel;
  final List<ServicePackItem> items;
  final int lastPartIndex;
  final String updatedAtIso;

  const PreparedServicePack({
    required this.packId,
    required this.churchKey,
    required this.diocese,
    required this.churchName,
    required this.dateIso,
    required this.copticDateLabel,
    required this.copticSeasonName,
    required this.serviceType,
    required this.serviceTypeLabel,
    required this.items,
    this.lastPartIndex = 0,
    required this.updatedAtIso,
  });

  int get readyCount =>
      items.where((i) => i.availability == PackItemAvailability.readyOffline).length;

  int get pendingCount =>
      items.where((i) => i.availability == PackItemAvailability.needsDownload).length;

  int get failedCount =>
      items.where((i) => i.availability == PackItemAvailability.failed).length;

  int get unavailableCount =>
      items.where((i) => i.availability == PackItemAvailability.unavailable).length;

  int get totalPendingDownloadBytes => items
      .where((i) =>
          i.availability == PackItemAvailability.needsDownload ||
          i.availability == PackItemAvailability.failed)
      .fold<int>(0, (sum, i) => sum + i.sizeBytes);

  bool get hasAnyEstimatedSize => items.any((i) =>
      (i.availability == PackItemAvailability.needsDownload ||
          i.availability == PackItemAvailability.failed) &&
      i.sizeIsEstimate);

  List<ServicePackItem> get usableItems => items.where((i) => i.isUsableNow).toList();

  PreparedServicePack copyWith({
    List<ServicePackItem>? items,
    int? lastPartIndex,
    String? updatedAtIso,
  }) {
    return PreparedServicePack(
      packId: packId,
      churchKey: churchKey,
      diocese: diocese,
      churchName: churchName,
      dateIso: dateIso,
      copticDateLabel: copticDateLabel,
      copticSeasonName: copticSeasonName,
      serviceType: serviceType,
      serviceTypeLabel: serviceTypeLabel,
      items: items ?? this.items,
      lastPartIndex: lastPartIndex ?? this.lastPartIndex,
      updatedAtIso: updatedAtIso ?? this.updatedAtIso,
    );
  }

  Map<String, dynamic> toJson() => {
        'packId': packId,
        'churchKey': churchKey,
        'diocese': diocese,
        'churchName': churchName,
        'dateIso': dateIso,
        'copticDateLabel': copticDateLabel,
        'copticSeasonName': copticSeasonName,
        'serviceType': serviceType,
        'serviceTypeLabel': serviceTypeLabel,
        'items': items.map((e) => e.toJson()).toList(),
        'lastPartIndex': lastPartIndex,
        'updatedAtIso': updatedAtIso,
      };

  factory PreparedServicePack.fromJson(Map<String, dynamic> m) {
    final rawItems = (m['items'] as List?) ?? const [];
    return PreparedServicePack(
      packId: '${m['packId'] ?? ''}',
      churchKey: '${m['churchKey'] ?? ''}',
      diocese: '${m['diocese'] ?? ''}',
      churchName: '${m['churchName'] ?? ''}',
      dateIso: '${m['dateIso'] ?? ''}',
      copticDateLabel: '${m['copticDateLabel'] ?? ''}',
      copticSeasonName: '${m['copticSeasonName'] ?? ''}',
      serviceType: '${m['serviceType'] ?? 'liturgy_basil'}',
      serviceTypeLabel: '${m['serviceTypeLabel'] ?? 'القداس الباسيلي'}',
      items: rawItems
          .map((e) => ServicePackItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      lastPartIndex: (m['lastPartIndex'] as num?)?.toInt() ?? 0,
      updatedAtIso: '${m['updatedAtIso'] ?? ''}',
    );
  }
}

/// Offline Service Preparation Service («جهّزلي خدمة بكرة»):
/// - Assembles readings, Synaxarium, liturgical prayers, and seasonal hymns for any chosen
///   Church + Date + Service Type using the project's authentic Coptic calendar & bundled texts.
/// - Shows full item list, pre-download byte size, and clear per-item status:
///   «جاهز بدون نت» | «محتاج تنزيل» | «غير متاح».
/// - Deduplicates remote audio downloads by deterministic URL hash so the same file is NEVER
///   downloaded twice across services or retries.
/// - Supports per-item retry on failure, partial-pack usability if any item is missing/unavailable,
///   and persistent last-position resume after killing and reopening the app in Airplane Mode!
class ServicePrepPackService {
  static final ServicePrepPackService _instance = ServicePrepPackService._internal();
  factory ServicePrepPackService() => _instance;
  ServicePrepPackService._internal();

  static const String _packsStorageKey = 'prepared_service_packs_v1';
  static const int _fallbackAudioEstimateBytes = 900 * 1024; // ~900 KB conservative estimate if HEAD unavailable
  static const int _maxSingleAudioBytes = 25 * 1024 * 1024; // 25 MB safety cap

  static const List<({String id, String label, String subtitle})> serviceTypes = [
    (id: 'liturgy_basil', label: 'القداس الباسيلي', subtitle: 'القراءات + السنكسار + الخولاجي الباسيلي + ألحان الموسم'),
    (id: 'liturgy_gregory', label: 'القداس الغريغوري', subtitle: 'القراءات + السنكسار + الخولاجي الغريغوري + ألحان الأعياد'),
    (id: 'liturgy_cyril', label: 'القداس الكيرلسي', subtitle: 'القراءات + السنكسار + الخولاجي الكيرلسي + ألحان الأصوام'),
    (id: 'raising_incense', label: 'رفع بخور عشية وباكر', subtitle: 'صلوات رفع البخور + السنكسار + القراءات + ألحان البخور'),
  ];

  static String formatBytesAr(int bytes, {bool isEstimate = false}) {
    final prefix = isEstimate ? '~ ' : '';
    if (bytes <= 0) return '0 ك.ب (مدمج بالتطبيق)';
    if (bytes < 1024) return '$prefix$bytes بايت';
    if (bytes < 1024 * 1024) {
      return '$prefix${(bytes / 1024).toStringAsFixed(0)} ك.ب';
    }
    return '$prefix${(bytes / (1024 * 1024)).toStringAsFixed(1)} م.ب';
  }

  /// Deterministic filename for a remote URL so the exact same audio file is NEVER downloaded twice!
  static String deterministicAudioFileName(String remoteUrl) {
    final normalized = remoteUrl.trim().toLowerCase();
    int h1 = 0x811c9dc5;
    int h2 = 0x01000193;
    for (final unit in normalized.codeUnits) {
      h1 = ((h1 ^ unit) * 16777619) & 0x7fffffff;
      h2 = ((h2 ^ (unit * 31)) * 2246822519) & 0x7fffffff;
    }
    return 'audio_${h1.toRadixString(16)}_${h2.toRadixString(16)}.mp3';
  }

  static String buildPackId({
    required String churchKey,
    required String dateIso,
    required String serviceType,
  }) =>
      '${churchKey}_${dateIso}_$serviceType';

  Future<Directory> _resolveAudioCacheDir({Directory? overrideDir}) async {
    if (overrideDir != null) {
      if (!await overrideDir.exists()) {
        await overrideDir.create(recursive: true);
      }
      return overrideDir;
    }
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}${Platform.pathSeparator}service_packs_audio');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Assembles a complete service pack for [date], [churchName], and [serviceType]
  /// using the project's authentic Coptic Calendar, Lectionary, Bible, Synaxarium, Liturgies, and Hymns.
  Future<PreparedServicePack> assemblePack({
    required String diocese,
    required String churchName,
    required DateTime date,
    required String serviceType,
    bool probeRemoteSizes = true,
    Directory? overrideCacheDir,
    http.Client? overrideHttpClient,
  }) async {
    // Use 08:00 AM on the chosen calendar day so 5 PM Vespers rollover does not shift the user's explicit date!
    final morningDate = DateTime(date.year, date.month, date.day, 8, 0);
    final copticDate = CopticCalendarService.fromGregorian(morningDate);
    final dateIso =
        '${morningDate.year}-${morningDate.month.toString().padLeft(2, '0')}-${morningDate.day.toString().padLeft(2, '0')}';
    final churchKey = LiveLiturgyService.buildChurchKey(diocese, churchName);
    final packId = buildPackId(churchKey: churchKey, dateIso: dateIso, serviceType: serviceType);
    final meta = serviceTypes.firstWhere(
      (s) => s.id == serviceType,
      orElse: () => serviceTypes.first,
    );

    final items = <ServicePackItem>[];

    // 1. Authentic Daily Readings from bundled Coptic Lectionary + Bible (Ready Offline Immediately!)
    final readings = await CopticCalendarService.getResolvedLiturgyReadings(morningDate);
    const readingSpecs = <(String key, String title)>[
      ('pauline', 'قراءة البولس'),
      ('catholic', 'قراءة الكاثوليكون'),
      ('acts', 'قراءة الإبركسيس'),
      ('psalm', 'مزمور القداس'),
      ('gospel', 'الإنجيل المقدس'),
    ];
    for (final spec in readingSpecs) {
      final r = readings[spec.$1];
      final text = r?['text']?.trim() ?? '';
      final ref = r?['ref']?.trim() ?? copticDate.formatted;
      items.add(
        ServicePackItem(
          id: 'reading_${spec.$1}',
          title: spec.$2,
          subtitle: ref,
          kind: PackItemKind.reading,
          contentText: text,
          sizeBytes: 0,
          availability: text.isNotEmpty
              ? PackItemAvailability.readyOffline
              : PackItemAvailability.unavailable,
        ),
      );
    }

    // 2. Authentic Daily Synaxarium (Ready Offline Immediately!)
    await CopticCalendarService.ensureLectionaryLoaded();
    final synaxText = CopticCalendarService.getSynaxariumForDate(copticDate.month, copticDate.day).trim();
    items.add(
      ServicePackItem(
        id: 'synaxarium_day',
        title: 'سنكسار اليوم (${copticDate.day} ${copticDate.monthName})',
        subtitle: copticDate.seasonName,
        kind: PackItemKind.synaxarium,
        contentText: synaxText,
        sizeBytes: 0,
        availability: synaxText.isNotEmpty
            ? PackItemAvailability.readyOffline
            : PackItemAvailability.unavailable,
      ),
    );

    // 3. Service Prayers (Bundled Liturgies or Raising of Incense — Ready Offline Immediately!)
    if (serviceType == 'raising_incense') {
      try {
        final rawInc = await rootBundle.loadString('assets/data/raising_of_incense.json');
        final incJson = jsonDecode(rawInc);
        final secList = (incJson is Map ? (incJson['sections'] as List? ?? const []) : (incJson as List));
        for (int i = 0; i < secList.length && i < 6; i++) {
          final sec = secList[i] as Map<String, dynamic>;
          final secTitle = '${sec['title'] ?? 'صلاة رفع بخور ${i + 1}'}';
          final verses = (sec['verses'] as List?) ?? const [];
          final arBuf = StringBuffer();
          for (final v in verses) {
            if (v is Map && '${v['arabic'] ?? ''}'.trim().isNotEmpty) {
              arBuf.writeln('${v['arabic']}'.trim());
            }
          }
          final body = arBuf.toString().trim();
          items.add(
            ServicePackItem(
              id: 'incense_sec_$i',
              title: secTitle,
              subtitle: 'رفع بخور عشية وباكر • نص مدمج',
              kind: PackItemKind.prayer,
              contentText: body.isNotEmpty ? body : secTitle,
              sizeBytes: 0,
              availability: PackItemAvailability.readyOffline,
            ),
          );
        }
      } catch (_) {}
    } else {
      try {
        final rawLit = await rootBundle.loadString('assets/data/liturgies.json');
        final list = (jsonDecode(rawLit) as List).map((e) => Liturgy.fromJson(e)).toList();
        final liturgy = list.firstWhere(
          (l) => l.id == serviceType,
          orElse: () => list.first,
        );
        for (int i = 0; i < liturgy.sections.length; i++) {
          final sec = liturgy.sections[i];
          final arBuf = StringBuffer();
          final copBuf = StringBuffer();
          final abBuf = StringBuffer();
          for (final v in sec.verses) {
            if (v.role == 'reading_slot') continue;
            if (v.arabic.trim().isNotEmpty) arBuf.writeln(v.arabic.trim());
            if (v.coptic.trim().isNotEmpty) copBuf.writeln(v.coptic.trim());
            if (v.arabized.trim().isNotEmpty) abBuf.writeln(v.arabized.trim());
          }
          items.add(
            ServicePackItem(
              id: '${liturgy.id}_sec_$i',
              title: sec.title,
              subtitle: '${liturgy.title} • نص مدمج',
              kind: PackItemKind.prayer,
              contentText: arBuf.toString().trim(),
              copticText: copBuf.toString().trim(),
              arabizedText: abBuf.toString().trim(),
              sizeBytes: 0,
              availability: PackItemAvailability.readyOffline,
            ),
          );
        }
      } catch (_) {}
    }

    // 4. Season-Appropriate & Core Service Hymns (Checks local disk cache first for deduplication!)
    final cacheDir = await _resolveAudioCacheDir(overrideDir: overrideCacheDir);
    final client = overrideHttpClient ?? http.Client();
    final shouldCloseClient = overrideHttpClient == null;
    try {
      final rawHymns = await rootBundle.loadString('assets/data/hymns.json');
      final allHymns = (jsonDecode(rawHymns) as List).map((e) => Hymn.fromJson(e)).toList();
      final selectedHymns = _selectHymnsForSeasonAndService(
        allHymns: allHymns,
        seasonName: copticDate.seasonName,
      );

      for (final hymn in selectedHymns) {
        final url = hymn.audioUrl.trim();
        final versesAr = hymn.verses.map((v) => v.arabic.trim()).where((s) => s.isNotEmpty).join('\n');
        final versesCop = hymn.verses.map((v) => v.coptic.trim()).where((s) => s.isNotEmpty).join('\n');
        final versesAb = hymn.verses.map((v) => v.arabized.trim()).where((s) => s.isNotEmpty).join('\n');

        if (url.isEmpty || !SecurityGuardService.isSafeExternalUrl(url)) {
          items.add(
            ServicePackItem(
              id: 'hymn_${hymn.id}',
              title: 'لحن: ${hymn.title}',
              subtitle: 'تسجيل صوتي غير متاح في المكتبة',
              kind: PackItemKind.hymnAudio,
              contentText: versesAr,
              copticText: versesCop,
              arabizedText: versesAb,
              remoteUrl: '',
              sizeBytes: 0,
              availability: PackItemAvailability.unavailable,
            ),
          );
          continue;
        }

        final fileName = deterministicAudioFileName(url);
        final cachedFile = File('${cacheDir.path}${Platform.pathSeparator}$fileName');
        if (await cachedFile.exists() && await cachedFile.length() > 0) {
          final existingSize = await cachedFile.length();
          items.add(
            ServicePackItem(
              id: 'hymn_${hymn.id}',
              title: 'لحن: ${hymn.title}',
              subtitle: 'بصوت ${hymn.cantor} • محفوظ بالفعل بدون نت',
              kind: PackItemKind.hymnAudio,
              contentText: versesAr,
              copticText: versesCop,
              arabizedText: versesAb,
              remoteUrl: url,
              localFilePath: cachedFile.path,
              sizeBytes: existingSize,
              sizeIsEstimate: false,
              availability: PackItemAvailability.readyOffline,
            ),
          );
          continue;
        }

        int sizeBytes = _fallbackAudioEstimateBytes;
        bool isEstimate = true;
        if (probeRemoteSizes) {
          final probed = await _probeContentLength(client, url);
          if (probed != null && probed > 0) {
            sizeBytes = probed;
            isEstimate = false;
          }
        }

        items.add(
          ServicePackItem(
            id: 'hymn_${hymn.id}',
            title: 'لحن: ${hymn.title}',
            subtitle: 'بصوت ${hymn.cantor}',
            kind: PackItemKind.hymnAudio,
            contentText: versesAr,
            copticText: versesCop,
            arabizedText: versesAb,
            remoteUrl: url,
            localFilePath: '',
            sizeBytes: sizeBytes,
            sizeIsEstimate: isEstimate,
            availability: PackItemAvailability.needsDownload,
          ),
        );
      }
    } catch (_) {
    } finally {
      if (shouldCloseClient) client.close();
    }

    // Preserve previous lastPartIndex if this exact pack was prepared earlier
    final existing = await loadPackById(packId);
    final pack = PreparedServicePack(
      packId: packId,
      churchKey: churchKey,
      diocese: diocese,
      churchName: churchName,
      dateIso: dateIso,
      copticDateLabel: copticDate.formatted,
      copticSeasonName: copticDate.seasonName,
      serviceType: serviceType,
      serviceTypeLabel: meta.label,
      items: items,
      lastPartIndex: existing?.lastPartIndex ?? 0,
      updatedAtIso: DateTime.now().toIso8601String(),
    );

    await savePack(pack);
    return pack;
  }

  List<Hymn> _selectHymnsForSeasonAndService({
    required List<Hymn> allHymns,
    required String seasonName,
  }) {
    String seasonalCat = 'liturgical';
    if (seasonName.contains('كيهك') || seasonName.contains('الميلاد') || seasonName.contains('الغطاس')) {
      seasonalCat = 'kiahk_nativity';
    } else if (seasonName.contains('الآلام') || seasonName.contains('البصخة')) {
      seasonalCat = 'holy_week';
    } else if (seasonName.contains('القيامة') || seasonName.contains('الخماسين')) {
      seasonalCat = 'resurrection';
    } else if (seasonName.contains('الكبير') || seasonName.contains('نينوى')) {
      seasonalCat = 'great_lent';
    }

    final chosen = <Hymn>[];
    final seenIds = <String>{};

    // Always include core liturgy responses first if present
    for (final priorityId in const ['departed-litany-response', 'letusgivethanks', 'raise-them-to-their-measure']) {
      for (final h in allHymns) {
        if (h.id == priorityId && seenIds.add(h.id)) {
          chosen.add(h);
        }
      }
    }
    // Add up to 2 hymns matching the liturgical season
    for (final h in allHymns) {
      if (chosen.length >= 5) break;
      if (h.categoryId == seasonalCat && h.audioUrl.trim().isNotEmpty && seenIds.add(h.id)) {
        chosen.add(h);
      }
    }
    return chosen;
  }

  Future<int?> _probeContentLength(http.Client client, String url) async {
    try {
      final resp = await client.head(Uri.parse(url)).timeout(const Duration(seconds: 4));
      if (resp.statusCode >= 200 && resp.statusCode < 400) {
        final lenHeader = resp.headers['content-length'];
        final parsed = int.tryParse(lenHeader ?? '');
        if (parsed != null && parsed > 0 && parsed <= _maxSingleAudioBytes) {
          return parsed;
        }
      }
    } catch (_) {}
    return null;
  }

  /// Downloads a single remote item to persistent storage — strictly deduplicated by URL hash!
  /// If the file already exists on disk (even from another service pack!), returns immediately
  /// WITHOUT hitting the network a second time!
  Future<ServicePackItem> downloadItem(
    ServicePackItem item, {
    Directory? overrideCacheDir,
    http.Client? overrideHttpClient,
  }) async {
    if (item.availability == PackItemAvailability.unavailable || item.remoteUrl.trim().isEmpty) {
      return item;
    }
    if (!SecurityGuardService.isSafeExternalUrl(item.remoteUrl.trim())) {
      return item.copyWith(
        availability: PackItemAvailability.unavailable,
        errorMessage: 'الرابط غير مدعوم',
      );
    }

    final cacheDir = await _resolveAudioCacheDir(overrideDir: overrideCacheDir);
    final fileName = deterministicAudioFileName(item.remoteUrl);
    final targetFile = File('${cacheDir.path}${Platform.pathSeparator}$fileName');

    // STRICT DEDUPLICATION: never download the same file twice!
    if (await targetFile.exists() && await targetFile.length() > 0) {
      final len = await targetFile.length();
      return item.copyWith(
        localFilePath: targetFile.path,
        sizeBytes: len,
        sizeIsEstimate: false,
        availability: PackItemAvailability.readyOffline,
        errorMessage: '',
      );
    }

    final client = overrideHttpClient ?? http.Client();
    final shouldClose = overrideHttpClient == null;
    try {
      final resp = await client
          .get(Uri.parse(item.remoteUrl.trim()))
          .timeout(const Duration(seconds: 20));
      if (resp.statusCode < 200 || resp.statusCode >= 300 || resp.bodyBytes.isEmpty) {
        return item.copyWith(
          availability: PackItemAvailability.failed,
          errorMessage: 'فشل التنزيل (رمز ${resp.statusCode}) — أعد المحاولة',
        );
      }
      if (resp.bodyBytes.length > _maxSingleAudioBytes) {
        return item.copyWith(
          availability: PackItemAvailability.failed,
          errorMessage: 'حجم الملف أكبر من الحد الآمن المسموح به',
        );
      }
      // Atomic write via temp file then rename so partial downloads never corrupt cache
      final tmp = File('${targetFile.path}.part');
      await tmp.writeAsBytes(resp.bodyBytes, flush: true);
      await tmp.rename(targetFile.path);

      return item.copyWith(
        localFilePath: targetFile.path,
        sizeBytes: resp.bodyBytes.length,
        sizeIsEstimate: false,
        availability: PackItemAvailability.readyOffline,
        errorMessage: '',
      );
    } catch (_) {
      return item.copyWith(
        availability: PackItemAvailability.failed,
        errorMessage: 'تعذر التنزيل — تأكد من الاتصال وأعد المحاولة',
      );
    } finally {
      if (shouldClose) client.close();
    }
  }

  /// Downloads all pending or failed items inside [pack] (skipping already-cached files!)
  /// and saves the updated pack manifest locally.
  Future<PreparedServicePack> downloadPendingItems(
    PreparedServicePack pack, {
    void Function(PreparedServicePack progress)? onProgress,
    Directory? overrideCacheDir,
    http.Client? overrideHttpClient,
  }) async {
    var workingItems = List<ServicePackItem>.from(pack.items);
    for (int i = 0; i < workingItems.length; i++) {
      final item = workingItems[i];
      if (item.availability != PackItemAvailability.needsDownload &&
          item.availability != PackItemAvailability.failed) {
        continue;
      }
      workingItems[i] = item.copyWith(availability: PackItemAvailability.downloading);
      onProgress?.call(pack.copyWith(items: List.unmodifiable(workingItems)));

      final updated = await downloadItem(
        item,
        overrideCacheDir: overrideCacheDir,
        overrideHttpClient: overrideHttpClient,
      );
      workingItems[i] = updated;
      final intermediate = pack.copyWith(
        items: List.unmodifiable(workingItems),
        updatedAtIso: DateTime.now().toIso8601String(),
      );
      await savePack(intermediate);
      onProgress?.call(intermediate);
    }
    final finalPack = pack.copyWith(
      items: List.unmodifiable(workingItems),
      updatedAtIso: DateTime.now().toIso8601String(),
    );
    await savePack(finalPack);
    return finalPack;
  }

  /// Persists the prepared pack manifest to `SharedPreferences` (survives app kill & Airplane Mode!).
  Future<void> savePack(PreparedServicePack pack) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await loadSavedPacks(verifyFiles: false);
    final filtered = existing.where((p) => p.packId != pack.packId).toList();
    filtered.insert(0, pack);
    // Keep most recent 10 prepared service packs
    final capped = filtered.take(10).map((p) => p.toJson()).toList();
    await prefs.setString(_packsStorageKey, jsonEncode(capped));
  }

  /// Persists last reading position inside a prepared service pack so reopening in Airplane Mode
  /// resumes at the exact part Abouna or the Deacon reached!
  Future<void> saveLastPartIndex(String packId, int partIndex) async {
    final packs = await loadSavedPacks(verifyFiles: false);
    final idx = packs.indexWhere((p) => p.packId == packId);
    if (idx == -1) return;
    final updated = packs[idx].copyWith(
      lastPartIndex: partIndex.clamp(0, 999),
      updatedAtIso: DateTime.now().toIso8601String(),
    );
    await savePack(updated);
  }

  Future<PreparedServicePack?> loadPackById(String packId, {bool verifyFiles = true}) async {
    final all = await loadSavedPacks(verifyFiles: verifyFiles);
    for (final p in all) {
      if (p.packId == packId) return p;
    }
    return null;
  }

  /// Loads all saved service packs from device storage (100% offline!).
  /// Verifies cached audio file existence on disk so status stays truthful after restarts.
  Future<List<PreparedServicePack>> loadSavedPacks({bool verifyFiles = true}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_packsStorageKey);
      if (raw == null || raw.isEmpty) return const [];
      final list = (jsonDecode(raw) as List)
          .map((e) => PreparedServicePack.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      if (!verifyFiles) return list;

      final verified = <PreparedServicePack>[];
      for (final pack in list) {
        final checkedItems = <ServicePackItem>[];
        for (final item in pack.items) {
          if (item.kind == PackItemKind.hymnAudio && item.localFilePath.isNotEmpty) {
            final f = File(item.localFilePath);
            final exists = await f.exists() && await f.length() > 0;
            checkedItems.add(
              exists
                  ? item.copyWith(availability: PackItemAvailability.readyOffline)
                  : item.copyWith(
                      localFilePath: '',
                      availability: item.remoteUrl.isNotEmpty
                          ? PackItemAvailability.needsDownload
                          : PackItemAvailability.unavailable,
                    ),
            );
          } else {
            checkedItems.add(item);
          }
        }
        verified.add(pack.copyWith(items: checkedItems));
      }
      return verified;
    } catch (_) {
      return const [];
    }
  }
}
