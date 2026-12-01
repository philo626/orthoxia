import 'dart:async';
import 'package:flutter/material.dart';
import '../core/services/audio_player_service.dart';
import '../models/hymn_model.dart';

class AudioProvider with ChangeNotifier {
  final AudioPlayerService _service = AudioPlayerService();
  final List<StreamSubscription<dynamic>> _subs = [];
  bool _disposed = false;

  Hymn? _currentHymn;
  bool _isPlaying = false;
  bool _isLoading = false;
  String? _playbackError;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  Duration? _sleepTimerRemaining;
  Duration? _loopPointA;
  Duration? _loopPointB;

  Hymn? get currentHymn => _currentHymn;
  String get activeAudioUrl => _service.activeAudioUrl;
  String get activeCantor => _service.activeCantor.isNotEmpty
      ? _service.activeCantor
      : (_currentHymn?.cantor ?? '');
  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;
  String? get playbackError => _playbackError;
  Duration get duration => _duration;
  Duration get position => _position;
  double get playbackSpeed => _service.playbackSpeed;
  bool get isLooping => _service.isLooping;
  Duration? get sleepTimerRemaining => _sleepTimerRemaining;
  Duration? get loopPointA => _loopPointA;
  Duration? get loopPointB => _loopPointB;
  bool get hasABLoop =>
      _loopPointA != null && _loopPointB != null && _loopPointB! > _loopPointA!;

  int get activeVerseIndex {
    if (_currentHymn == null || _currentHymn!.verses.isEmpty) {
      return 0;
    }
    final posMs = _position.inMilliseconds;
    final verses = _currentHymn!.verses;
    if (_duration > Duration.zero) {
      final progress = (posMs / _duration.inMilliseconds).clamp(0.0, 0.999);
      final idx = (progress * verses.length).floor();
      return idx.clamp(0, verses.length - 1);
    }
    for (int i = 0; i < verses.length; i++) {
      if (verses[i].endMs > 0 &&
          posMs >= verses[i].startMs &&
          posMs < verses[i].endMs) {
        return i;
      }
    }
    return 0;
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  AudioProvider() {
    _currentHymn = _service.currentHymn;
    _isPlaying = _service.isPlaying;
    _isLoading = _service.isLoading;
    _playbackError = _service.lastError;
    _duration = _service.duration;
    _position = _service.position;
    _sleepTimerRemaining = _service.sleepTimerRemaining;
    _loopPointA = _service.loopPointA;
    _loopPointB = _service.loopPointB;

    _subs.add(_service.currentHymnStream.listen((hymn) {
      _currentHymn = hymn;
      _safeNotify();
    }));

    _subs.add(_service.isPlayingStream.listen((playing) {
      _isPlaying = playing;
      _safeNotify();
    }));

    _subs.add(_service.isLoadingStream.listen((loading) {
      _isLoading = loading;
      _safeNotify();
    }));

    _subs.add(_service.errorStream.listen((err) {
      _playbackError = err;
      _safeNotify();
    }));

    _subs.add(_service.durationStream.listen((d) {
      _duration = d;
      _safeNotify();
    }));

    _subs.add(_service.positionStream.listen((pos) {
      _position = pos;
      _safeNotify();
    }));

    _subs.add(_service.sleepTimerStream.listen((remaining) {
      _sleepTimerRemaining = remaining;
      _safeNotify();
    }));

    _subs.add(_service.abLoopStream.listen((pair) {
      _loopPointA = pair.$1;
      _loopPointB = pair.$2;
      _safeNotify();
    }));
  }

  @override
  void dispose() {
    _disposed = true;
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    super.dispose();
  }

  Future<bool> play(
    Hymn hymn, {
    String? customAudioUrl,
    String? customCantor,
    List<Hymn>? playlist,
  }) {
    if (playlist != null && playlist.isNotEmpty) {
      _service.setPlaylist(playlist);
    }
    return _service.playHymn(
      hymn,
      customAudioUrl: customAudioUrl,
      customCantor: customCantor,
    );
  }

  void setPlaylist(List<Hymn> playlist) {
    _service.setPlaylist(playlist);
  }

  void skipNext() => _service.skipRelative(1);
  void skipPrevious() => _service.skipRelative(-1);

  void clearError() {
    _service.clearError();
    _playbackError = null;
    _safeNotify();
  }

  void pause() {
    _service.pause();
  }

  void resume() {
    _service.resume();
  }

  void stop() {
    _service.stop();
  }

  void seek(Duration pos) {
    _service.seek(pos);
  }

  void setSpeed(double speed) {
    _service.setSpeed(speed);
    _safeNotify();
  }

  void toggleLoop() {
    _service.toggleLoop();
    _safeNotify();
  }

  void setSleepTimer(Duration? duration) {
    _service.setSleepTimer(duration);
    _sleepTimerRemaining = _service.sleepTimerRemaining;
    _safeNotify();
  }

  void setLoopPointA([Duration? point]) {
    _service.setLoopPointA(point);
    _loopPointA = _service.loopPointA;
    _loopPointB = _service.loopPointB;
    _safeNotify();
  }

  void setLoopPointB([Duration? point]) {
    _service.setLoopPointB(point);
    _loopPointA = _service.loopPointA;
    _loopPointB = _service.loopPointB;
    _safeNotify();
  }

  void clearABLoop() {
    _service.clearABLoop();
    _loopPointA = null;
    _loopPointB = null;
    _safeNotify();
  }
}
