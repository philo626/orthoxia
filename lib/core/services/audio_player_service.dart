import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../../models/hymn_model.dart';
import 'offline_audio_cache_service.dart';
import 'security_guard_service.dart';

class AudioPlayerService {
  static final AudioPlayerService _instance = AudioPlayerService._internal();
  factory AudioPlayerService() => _instance;

  static const MethodChannel _mediaChannel =
      MethodChannel('com.orthodox.app/media_controls');

  final AudioPlayer _player = AudioPlayer();
  final LinkedHashMap<String, Uint8List> _audioCache =
      LinkedHashMap<String, Uint8List>();
  static const int _maxCachedTracks = 3;
  static const int _maxAudioBytes = 25 * 1024 * 1024; // 25 MB safety cap

  List<Hymn> _playlist = [];
  DateTime _lastNotifSync = DateTime.fromMillisecondsSinceEpoch(0);

  Hymn? _currentHymn;
  String _activeAudioUrl = '';
  String _activeCantor = '';
  bool _isPlaying = false;
  bool _isLoading = false;
  String? _lastError;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  double _playbackSpeed = 1.0;
  bool _isLooping = false;
  Timer? _sleepTimer;
  Duration? _sleepTimerRemaining;
  Duration? _loopPointA;
  Duration? _loopPointB;
  DateTime _lastAbLoopJump = DateTime.fromMillisecondsSinceEpoch(0);

  final _hymnStreamController = StreamController<Hymn?>.broadcast();
  final _playingStreamController = StreamController<bool>.broadcast();
  final _loadingStreamController = StreamController<bool>.broadcast();
  final _errorStreamController = StreamController<String?>.broadcast();
  final _positionStreamController = StreamController<Duration>.broadcast();
  final _durationStreamController = StreamController<Duration>.broadcast();
  final _sleepTimerStreamController = StreamController<Duration?>.broadcast();
  final _abLoopStreamController =
      StreamController<(Duration?, Duration?)>.broadcast();

  Stream<Hymn?> get currentHymnStream => _hymnStreamController.stream;
  Stream<bool> get isPlayingStream => _playingStreamController.stream;
  Stream<bool> get isLoadingStream => _loadingStreamController.stream;
  Stream<String?> get errorStream => _errorStreamController.stream;
  Stream<Duration> get positionStream => _positionStreamController.stream;
  Stream<Duration> get durationStream => _durationStreamController.stream;
  Stream<Duration?> get sleepTimerStream => _sleepTimerStreamController.stream;
  Stream<(Duration?, Duration?)> get abLoopStream =>
      _abLoopStreamController.stream;

  Hymn? get currentHymn => _currentHymn;
  String get activeAudioUrl => _activeAudioUrl;
  String get activeCantor => _activeCantor;
  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;
  String? get lastError => _lastError;
  Duration get duration => _duration;
  Duration get position => _position;
  double get playbackSpeed => _playbackSpeed;
  bool get isLooping => _isLooping;
  Duration? get sleepTimerRemaining => _sleepTimerRemaining;
  Duration? get loopPointA => _loopPointA;
  Duration? get loopPointB => _loopPointB;
  bool get hasABLoop =>
      _loopPointA != null && _loopPointB != null && _loopPointB! > _loopPointA!;

  AudioPlayerService._internal() {
    _mediaChannel.setMethodCallHandler((call) async {
      if (call.method != 'onMediaAction') return;
      final cmd = '${call.arguments ?? ''}';
      if (cmd == 'play') {
        await resume();
      } else if (cmd == 'pause') {
        await pause();
      } else if (cmd == 'stop') {
        await stop();
      } else if (cmd == 'next') {
        await skipRelative(1);
      } else if (cmd == 'previous') {
        await skipRelative(-1);
      } else if (cmd.startsWith('seek:')) {
        final ms = int.tryParse(cmd.substring(5)) ?? 0;
        await seek(Duration(milliseconds: ms));
      }
    });

    _player.setPlayerMode(PlayerMode.mediaPlayer);
    _player.setAudioContext(
      AudioContext(
        android: const AudioContextAndroid(
          isSpeakerphoneOn: false,
          stayAwake: true,
          contentType: AndroidContentType.music,
          usageType: AndroidUsageType.media,
          audioFocus: AndroidAudioFocus.gain,
        ),
        iOS: AudioContextIOS(
          category: AVAudioSessionCategory.playback,
        ),
      ),
    );

    _player.onPlayerStateChanged.listen((state) {
      _isPlaying = state == PlayerState.playing;
      if (_isPlaying) {
        _isLoading = false;
        _loadingStreamController.add(false);
      }
      _playingStreamController.add(_isPlaying);
      _syncNativeMediaNotification(force: true);
    });

    _player.onDurationChanged.listen((newDuration) {
      if (newDuration > Duration.zero) {
        _duration = newDuration;
        _durationStreamController.add(_duration);
        _syncNativeMediaNotification(force: true);
      }
    });

    _player.onPositionChanged.listen((newPosition) {
      _position = newPosition;
      _positionStreamController.add(_position);
      if (hasABLoop && newPosition >= _loopPointB!) {
        final now = DateTime.now();
        if (now.difference(_lastAbLoopJump).inMilliseconds > 350) {
          _lastAbLoopJump = now;
          seek(_loopPointA!);
        }
      }
      _syncNativeMediaNotification();
    });

    _player.onPlayerComplete.listen((_) {
      if (_isLooping) {
        seek(hasABLoop ? _loopPointA! : Duration.zero);
        resume();
      } else if (_playlist.length > 1 && _currentHymn != null) {
        final idx = _playlist.indexWhere((h) => h.id == _currentHymn!.id);
        if (idx >= 0 && idx + 1 < _playlist.length) {
          playHymn(_playlist[idx + 1]);
          return;
        }
        _isPlaying = false;
        _position = Duration.zero;
        _playingStreamController.add(false);
        _positionStreamController.add(Duration.zero);
        _syncNativeMediaNotification(force: true);
      } else {
        _isPlaying = false;
        _position = Duration.zero;
        _playingStreamController.add(false);
        _positionStreamController.add(Duration.zero);
        _syncNativeMediaNotification(force: true);
      }
    });
  }

  void setPlaylist(List<Hymn> playlist) {
    _playlist = List<Hymn>.from(playlist);
  }

  Future<void> skipRelative(int delta) async {
    if (_playlist.isEmpty || _currentHymn == null) return;
    final idx = _playlist.indexWhere((h) => h.id == _currentHymn!.id);
    if (idx == -1) return;
    final nextIdx = (idx + delta) % _playlist.length;
    final resolved = nextIdx < 0 ? _playlist.length - 1 : nextIdx;
    await playHymn(_playlist[resolved]);
  }

  void _syncNativeMediaNotification({bool force = false}) {
    final hymn = _currentHymn;
    if (hymn == null) return;
    final now = DateTime.now();
    if (!force && now.difference(_lastNotifSync).inMilliseconds < 4000) return;
    _lastNotifSync = now;
    try {
      _mediaChannel.invokeMethod('updateMediaNotification', {
        'title': hymn.title,
        'cantor': _activeCantor.isNotEmpty ? _activeCantor : hymn.cantor,
        'isPlaying': _isPlaying,
        'durationMs': _duration.inMilliseconds,
        'positionMs': _position.inMilliseconds,
      });
    } catch (_) {}
  }

  void _clearNativeMediaNotification() {
    try {
      _mediaChannel.invokeMethod('clearMediaNotification');
    } catch (_) {}
  }

  String _normalizeUrl(String url) {
    final upgraded = SecurityGuardService.upgradeToHttps(url);
    return upgraded.replaceFirst(
      'https://media.stgeorgesaman.com/uploads/',
      'https://stgeorgesaman.com/wp-content/uploads/',
    );
  }

  void clearError() {
    _lastError = null;
    _errorStreamController.add(null);
  }

  Future<bool> _tryPlaySource(String rawSource) async {
    final source = _normalizeUrl(rawSource);
    if (source.isEmpty) return false;
    try {
      await _player.stop();
      await _player.setPlayerMode(PlayerMode.mediaPlayer);
      if (source.startsWith('assets/')) {
        final assetPath = source.replaceFirst('assets/', '');
        await _player.play(AssetSource(assetPath));
        await _player.setPlaybackRate(_playbackSpeed);
        return true;
      } else if (SecurityGuardService.isSafeExternalUrl(source)) {
        final mime =
            source.toLowerCase().endsWith('.wav') ? 'audio/wav' : 'audio/mpeg';

        // 1. Check tiny in-memory LRU cache first
        Uint8List? bytes = _audioCache[source];
        if (bytes == null) {
          // 2. Fetch with standard browser User-Agent so liturgical servers
          //    (e.g. stgeorgesaman.com) do not reject Android MediaPlayer with HTTP 406.
          try {
            final resp = await http.get(
              Uri.parse(source),
              headers: {
                'User-Agent':
                    'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
                'Accept': 'audio/mpeg, audio/wav, audio/*;q=0.9, */*;q=0.5',
                if (source.contains('stgeorgesaman.com'))
                  'Referer': 'https://stgeorgesaman.com/',
              },
            ).timeout(const Duration(seconds: 15));
            if (resp.statusCode == 200 &&
                resp.bodyBytes.length > 1024 &&
                resp.bodyBytes.length <= _maxAudioBytes) {
              bytes = resp.bodyBytes;
              _audioCache[source] = bytes;
              if (_audioCache.length > _maxCachedTracks) {
                _audioCache.remove(_audioCache.keys.first);
              }
            }
          } catch (_) {
            bytes = null;
          }
        }

        if (bytes != null) {
          await _player
              .play(BytesSource(bytes, mimeType: mime))
              .timeout(const Duration(seconds: 12));
          await _player.setPlaybackRate(_playbackSpeed);
          return true;
        }

        // 3. Direct stream fallback for non-WAF hosts
        await _player
            .play(UrlSource(source, mimeType: mime))
            .timeout(const Duration(seconds: 12));
        await _player.setPlaybackRate(_playbackSpeed);
        return true;
      }
    } catch (_) {
      return false;
    }
    return false;
  }

  /// Attempts to play real audio from local asset or verified remote recording.
  /// Never simulates fake silent playback on network failure — instead reports
  /// an honest error so the UI can switch smoothly to YouTube or inform the user.
  Future<bool> playHymn(
    Hymn hymn, {
    String? customAudioUrl,
    String? customCantor,
  }) async {
    if (_currentHymn?.id != hymn.id) {
      clearABLoop();
    }
    _currentHymn = hymn;
    _activeCantor = customCantor ?? hymn.cantor;
    _isLoading = true;
    _isPlaying = false;
    _position = Duration.zero;
    _duration = Duration.zero;
    _lastError = null;

    _hymnStreamController.add(_currentHymn);
    _loadingStreamController.add(true);
    _playingStreamController.add(false);
    _positionStreamController.add(Duration.zero);
    _durationStreamController.add(Duration.zero);
    _errorStreamController.add(null);

    // 0. Offline-first: if user downloaded this track locally, play directly without network!
    if (customAudioUrl == null || customAudioUrl.isEmpty) {
      final offlineCache = OfflineAudioCacheService();
      await offlineCache.ensureInitialized();
      final localPath = offlineCache.getCachedPath(hymn.id);
      if (localPath != null && File(localPath).existsSync()) {
        try {
          await _player.stop();
          await _player.setPlayerMode(PlayerMode.mediaPlayer);
          await _player.play(DeviceFileSource(localPath));
          await _player.setPlaybackRate(_playbackSpeed);
          _activeAudioUrl = localPath;
          _activeCantor = customCantor ?? hymn.cantor;
          _isLoading = false;
          _isPlaying = true;
          _lastError = null;
          _loadingStreamController.add(false);
          _playingStreamController.add(true);
          _errorStreamController.add(null);
          _hymnStreamController.add(_currentHymn);
          _syncNativeMediaNotification(force: true);
          return true;
        } catch (_) {
          // Fall through to remote/asset candidates
        }
      }
    }

    final candidates = <Map<String, String>>[];

    if (customAudioUrl != null && customAudioUrl.isNotEmpty) {
      candidates
          .add({'url': customAudioUrl, 'cantor': customCantor ?? hymn.cantor});
    }
    if (hymn.localAsset.isNotEmpty) {
      candidates.add({'url': hymn.localAsset, 'cantor': hymn.cantor});
    }
    if (hymn.audioUrl.isNotEmpty) {
      candidates.add({'url': hymn.audioUrl, 'cantor': hymn.cantor});
    }
    for (final rec in hymn.recordings) {
      if (rec.url.isNotEmpty) {
        candidates.add({'url': rec.url, 'cantor': rec.cantor});
      }
    }

    final tried = <String>{};
    for (final cand in candidates) {
      final url = cand['url']!;
      if (tried.contains(url)) continue;
      tried.add(url);
      final ok = await _tryPlaySource(url);
      if (ok) {
        _activeAudioUrl = url;
        _activeCantor = cand['cantor'] ?? hymn.cantor;
        _isLoading = false;
        _isPlaying = true;
        _lastError = null;
        _loadingStreamController.add(false);
        _playingStreamController.add(true);
        _errorStreamController.add(null);
        _hymnStreamController.add(_currentHymn);
        _syncNativeMediaNotification(force: true);
        return true;
      }
    }

    // Honest failure: do NOT tick a fake silent timer.
    _isLoading = false;
    _isPlaying = false;
    _activeAudioUrl = '';
    _lastError =
        'خادم الصوت المباشر لهذا اللحن غير مستجيب حالياً — يمكنك الاستماع عبر يوتيوب مباشرة.';
    _loadingStreamController.add(false);
    _playingStreamController.add(false);
    _errorStreamController.add(_lastError);
    return false;
  }

  /// Plays a locally downloaded audio file completely offline (e.g. from «جهّزلي خدمة بكرة»).
  Future<bool> playLocalFile(
    String filePath, {
    required String title,
    String cantor = 'ألحان الكنيسة',
  }) async {
    _currentHymn = Hymn(
      id: 'offline_${filePath.hashCode}',
      title: title,
      categoryId: 'liturgical',
      categoryName: 'باقة الخدمة بدون نت',
      cantor: cantor,
      audioUrl: '',
      versesCount: 0,
      verses: const [],
    );
    _activeCantor = cantor;
    _isLoading = true;
    _isPlaying = false;
    _position = Duration.zero;
    _duration = Duration.zero;
    _lastError = null;
    _hymnStreamController.add(_currentHymn);
    _loadingStreamController.add(true);
    _playingStreamController.add(false);
    _errorStreamController.add(null);

    try {
      await _player.stop();
      await _player.play(DeviceFileSource(filePath));
      if (_playbackSpeed != 1.0) {
        await _player.setPlaybackRate(_playbackSpeed);
      }
      _activeAudioUrl = filePath;
      _isLoading = false;
      _isPlaying = true;
      _loadingStreamController.add(false);
      _playingStreamController.add(true);
      _syncNativeMediaNotification(force: true);
      return true;
    } catch (_) {
      _isLoading = false;
      _isPlaying = false;
      _lastError = 'تعذر تشغيل الملف الصوتي المحفوظ محلياً.';
      _loadingStreamController.add(false);
      _playingStreamController.add(false);
      _errorStreamController.add(_lastError);
      return false;
    }
  }

  Future<void> pause() async {
    _isPlaying = false;
    _playingStreamController.add(false);
    _syncNativeMediaNotification(force: true);
    try {
      await _player.pause();
    } catch (_) {}
  }

  Future<void> resume() async {
    if (_activeAudioUrl.isEmpty && _currentHymn != null) {
      await playHymn(_currentHymn!);
      return;
    }
    _isPlaying = true;
    _playingStreamController.add(true);
    _syncNativeMediaNotification(force: true);
    try {
      await _player.resume();
    } catch (_) {}
  }

  Future<void> stop() async {
    clearABLoop();
    setSleepTimer(null);
    _isPlaying = false;
    _isLoading = false;
    _lastError = null;
    _position = Duration.zero;
    _duration = Duration.zero;
    _playingStreamController.add(false);
    _loadingStreamController.add(false);
    _errorStreamController.add(null);
    _positionStreamController.add(Duration.zero);
    _durationStreamController.add(Duration.zero);
    try {
      await _player.stop();
    } catch (_) {}
    _currentHymn = null;
    _activeAudioUrl = '';
    _hymnStreamController.add(null);
    _clearNativeMediaNotification();
  }

  Future<void> seek(Duration target) async {
    _position = target;
    _positionStreamController.add(target);
    try {
      await _player.seek(target);
    } catch (_) {}
  }

  Future<void> setSpeed(double speed) async {
    _playbackSpeed = speed;
    try {
      await _player.setPlaybackRate(speed);
    } catch (_) {}
  }

  void toggleLoop() {
    _isLooping = !_isLooping;
  }

  /// Sets or cancels the playback sleep timer. Automatically pauses audio when it hits zero.
  void setSleepTimer(Duration? duration) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    if (duration == null || duration <= Duration.zero) {
      _sleepTimerRemaining = null;
      _sleepTimerStreamController.add(null);
      return;
    }
    _sleepTimerRemaining = duration;
    _sleepTimerStreamController.add(_sleepTimerRemaining);
    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final rem = _sleepTimerRemaining;
      if (rem == null || rem <= const Duration(seconds: 1)) {
        timer.cancel();
        _sleepTimer = null;
        _sleepTimerRemaining = null;
        _sleepTimerStreamController.add(null);
        pause();
      } else {
        _sleepTimerRemaining = rem - const Duration(seconds: 1);
        _sleepTimerStreamController.add(_sleepTimerRemaining);
      }
    });
  }

  /// Marks point A for A-B segment looping (defaults to current playback position).
  void setLoopPointA([Duration? point]) {
    _loopPointA = point ?? _position;
    if (_loopPointB != null && _loopPointB! <= _loopPointA!) {
      _loopPointB = null;
    }
    _abLoopStreamController.add((_loopPointA, _loopPointB));
  }

  /// Marks point B for A-B segment looping and immediately loops between A and B.
  void setLoopPointB([Duration? point]) {
    final targetB = point ?? _position;
    _loopPointA ??= Duration.zero;
    if (targetB <= _loopPointA!) {
      _loopPointB = _loopPointA! + const Duration(seconds: 3);
    } else {
      _loopPointB = targetB;
    }
    _abLoopStreamController.add((_loopPointA, _loopPointB));
  }

  void clearABLoop() {
    if (_loopPointA == null && _loopPointB == null) return;
    _loopPointA = null;
    _loopPointB = null;
    _abLoopStreamController.add((null, null));
  }

  void dispose() {
    _sleepTimer?.cancel();
    _player.dispose();
    _hymnStreamController.close();
    _playingStreamController.close();
    _loadingStreamController.close();
    _errorStreamController.close();
    _positionStreamController.close();
    _durationStreamController.close();
    _sleepTimerStreamController.close();
    _abLoopStreamController.close();
  }
}
