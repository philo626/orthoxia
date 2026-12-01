import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/hymn_model.dart';
import 'security_guard_service.dart';

/// Persistent On-Device Offline Audio Cache + Audio Favorites Service:
/// - Downloads hymns and sermons as real MP3/WAV files into app documents storage
/// - Persists local path index and favorite track IDs in SharedPreferences
/// - Broadcasts live updates via ValueNotifiers so UI reacts instantly
class OfflineAudioCacheService {
  static final OfflineAudioCacheService _instance =
      OfflineAudioCacheService._internal();
  factory OfflineAudioCacheService() => _instance;
  OfflineAudioCacheService._internal();

  static const String _cacheMapKey = 'offline_audio_map_v1';
  static const String _favoritesKey = 'audio_favorites_ids_v1';
  static const int _maxDownloadBytes = 40 * 1024 * 1024; // 40 MB safety cap

  bool _initialized = false;
  final Map<String, String> _cachedPaths = {};
  final Set<String> _favoriteIds = {};
  final Set<String> _downloadingIds = {};

  final ValueNotifier<Set<String>> cachedIdsNotifier =
      ValueNotifier<Set<String>>(<String>{});
  final ValueNotifier<Set<String>> favoritesNotifier =
      ValueNotifier<Set<String>>(<String>{});
  final ValueNotifier<Set<String>> downloadingIdsNotifier =
      ValueNotifier<Set<String>>(<String>{});

  Future<void> ensureInitialized() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawMap = prefs.getString(_cacheMapKey);
      if (rawMap != null && rawMap.isNotEmpty) {
        final decoded = jsonDecode(rawMap) as Map<String, dynamic>;
        final valid = <String, String>{};
        for (final entry in decoded.entries) {
          final path = '${entry.value}';
          if (path.isNotEmpty && File(path).existsSync()) {
            valid[entry.key] = path;
          }
        }
        _cachedPaths
          ..clear()
          ..addAll(valid);
        if (valid.length != decoded.length) {
          await prefs.setString(_cacheMapKey, jsonEncode(_cachedPaths));
        }
      }
      final favs = prefs.getStringList(_favoritesKey) ?? const <String>[];
      _favoriteIds
        ..clear()
        ..addAll(favs);
      cachedIdsNotifier.value = Set<String>.from(_cachedPaths.keys);
      favoritesNotifier.value = Set<String>.from(_favoriteIds);
    } catch (_) {}
  }

  bool isCached(String id) {
    final path = _cachedPaths[id];
    if (path == null || path.isEmpty) return false;
    return File(path).existsSync();
  }

  String? getCachedPath(String id) {
    final path = _cachedPaths[id];
    if (path == null || path.isEmpty) return null;
    if (!File(path).existsSync()) return null;
    return path;
  }

  bool isFavorite(String id) => _favoriteIds.contains(id);

  bool isDownloading(String id) => _downloadingIds.contains(id);

  Set<String> get cachedIds => Set<String>.unmodifiable(_cachedPaths.keys);
  Set<String> get favoriteIds => Set<String>.unmodifiable(_favoriteIds);

  Future<bool> toggleFavorite(String id) async {
    await ensureInitialized();
    final added = !_favoriteIds.contains(id);
    if (added) {
      _favoriteIds.add(id);
    } else {
      _favoriteIds.remove(id);
    }
    favoritesNotifier.value = Set<String>.from(_favoriteIds);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_favoritesKey, _favoriteIds.toList());
    } catch (_) {}
    return added;
  }

  String _normalizeUrl(String url) {
    final upgraded = SecurityGuardService.upgradeToHttps(url);
    return upgraded.replaceFirst(
      'https://media.stgeorgesaman.com/uploads/',
      'https://stgeorgesaman.com/wp-content/uploads/',
    );
  }

  String _bestDownloadUrl(Hymn hymn, {String? overrideUrl}) {
    if (overrideUrl != null && overrideUrl.isNotEmpty && !overrideUrl.startsWith('assets/')) {
      return _normalizeUrl(overrideUrl);
    }
    if (hymn.audioUrl.isNotEmpty && !hymn.audioUrl.startsWith('assets/')) {
      return _normalizeUrl(hymn.audioUrl);
    }
    for (final rec in hymn.recordings) {
      if (rec.url.isNotEmpty && !rec.url.startsWith('assets/')) {
        return _normalizeUrl(rec.url);
      }
    }
    return '';
  }

  /// Downloads a hymn or sermon audio track to permanent local storage.
  /// Returns the local file path on success, or null if download failed.
  Future<String?> downloadTrack(Hymn hymn, {String? overrideUrl}) async {
    await ensureInitialized();
    final existing = getCachedPath(hymn.id);
    if (existing != null) return existing;

    final url = _bestDownloadUrl(hymn, overrideUrl: overrideUrl);
    if (url.isEmpty || !SecurityGuardService.isSafeExternalUrl(url)) {
      return null;
    }

    if (_downloadingIds.contains(hymn.id)) return null;
    _downloadingIds.add(hymn.id);
    downloadingIdsNotifier.value = Set<String>.from(_downloadingIds);

    try {
      final resp = await http.get(
        Uri.parse(url),
        headers: const {
          'User-Agent':
              'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
          'Accept': 'audio/mpeg, audio/wav, audio/*;q=0.9, */*;q=0.5',
        },
      ).timeout(const Duration(seconds: 45));

      if (resp.statusCode != 200 ||
          resp.bodyBytes.length <= 1024 ||
          resp.bodyBytes.length > _maxDownloadBytes) {
        return null;
      }

      final docsDir = await getApplicationDocumentsDirectory();
      final audioDir = Directory('${docsDir.path}${Platform.pathSeparator}offline_audio');
      if (!audioDir.existsSync()) {
        await audioDir.create(recursive: true);
      }
      final safeId = hymn.id.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
      final ext = url.toLowerCase().endsWith('.wav') ? 'wav' : 'mp3';
      final file = File('${audioDir.path}${Platform.pathSeparator}$safeId.$ext');
      await file.writeAsBytes(resp.bodyBytes, flush: true);

      _cachedPaths[hymn.id] = file.path;
      cachedIdsNotifier.value = Set<String>.from(_cachedPaths.keys);
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cacheMapKey, jsonEncode(_cachedPaths));
      } catch (_) {}
      return file.path;
    } catch (_) {
      return null;
    } finally {
      _downloadingIds.remove(hymn.id);
      downloadingIdsNotifier.value = Set<String>.from(_downloadingIds);
    }
  }

  Future<void> deleteCachedTrack(String id) async {
    await ensureInitialized();
    final path = _cachedPaths.remove(id);
    cachedIdsNotifier.value = Set<String>.from(_cachedPaths.keys);
    if (path != null && path.isNotEmpty) {
      try {
        final f = File(path);
        if (f.existsSync()) {
          await f.delete();
        }
      } catch (_) {}
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheMapKey, jsonEncode(_cachedPaths));
    } catch (_) {}
  }

  @visibleForTesting
  void resetForTest() {
    _initialized = false;
    _cachedPaths.clear();
    _favoriteIds.clear();
    _downloadingIds.clear();
    cachedIdsNotifier.value = <String>{};
    favoritesNotifier.value = <String>{};
    downloadingIdsNotifier.value = <String>{};
  }
}
