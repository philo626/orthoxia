import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/services/offline_audio_cache_service.dart';
import '../../core/services/response_learning_service.dart';
import '../../core/services/security_guard_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../models/hymn_model.dart';
import '../../providers/audio_provider.dart';
import '../../providers/theme_provider.dart';
import '../liturgies/learn_response_view.dart';
import 'widgets/youtube_hymn_player.dart';

class HymnDetailView extends StatefulWidget {
  final Hymn hymn;
  final List<Hymn>? playlist;

  const HymnDetailView({super.key, required this.hymn, this.playlist});

  @override
  State<HymnDetailView> createState() => _HymnDetailViewState();
}

class _HymnDetailViewState extends State<HymnDetailView>
    with SingleTickerProviderStateMixin {
  final OfflineAudioCacheService _audioCache = OfflineAudioCacheService();
  late Hymn _activeHymn;
  bool _showThreeColumnCards = true; // Clean 3-script Cantor Study View by default
  bool _showCoptic = true;
  bool _showArabized = true;
  bool _showArabic = true;
  bool _sanctuaryFocusMode = false; // Distraction-free large-print church mode!
  double _localFontBoost = 0.0;
  bool _useYouTubeMode = false;
  Duration _youtubePosition = Duration.zero;
  final ScrollController _lyricsScrollCtrl = ScrollController();
  int _lastScrolledIdx = -1;

  late final AnimationController _waveController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void initState() {
    super.initState();
    _activeHymn = widget.hymn;
    // Prefer direct MP3 audio when available so Media Notification + Dynamic Island + synced lyrics work seamlessly!
    _useYouTubeMode = _activeHymn.audioUrl.isEmpty && _activeHymn.hasVerifiedYoutube;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final audioProv = context.read<AudioProvider>();
      if (widget.playlist != null && widget.playlist!.isNotEmpty) {
        audioProv.setPlaylist(widget.playlist!);
      }
      audioProv.clearError();
      if (_useYouTubeMode) {
        audioProv.pause();
      } else {
        if (audioProv.currentHymn?.id != _activeHymn.id || !audioProv.isPlaying) {
          audioProv.play(_activeHymn, playlist: widget.playlist);
        }
      }
    });
  }

  @override
  void dispose() {
    _lyricsScrollCtrl.dispose();
    _waveController.dispose();
    super.dispose();
  }

  void _maybeAutoScrollToActiveVerse(int activeIdx, int totalVerses) {
    if (activeIdx == _lastScrolledIdx || totalVerses <= 1) return;
    _lastScrolledIdx = activeIdx;
    if (!_lyricsScrollCtrl.hasClients) return;
    final maxExtent = _lyricsScrollCtrl.position.maxScrollExtent;
    if (maxExtent <= 0) return;
    final target = ((activeIdx / (totalVerses - 1).clamp(1, 999)) * maxExtent)
        .clamp(0.0, maxExtent);
    _lyricsScrollCtrl.animateTo(
      target,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  String _formatClock(Duration d, {bool negative = false}) {
    final totalSec = d.inSeconds.abs();
    final m = (totalSec ~/ 60).toString();
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '${negative ? "-" : ""}$m:$s';
  }

  void _skipHymn(int delta) {
    final list = widget.playlist;
    if (list == null || list.isEmpty) return;
    final idx = list.indexWhere((h) => h.id == _activeHymn.id);
    final nextIdx = idx == -1 ? 0 : (idx + delta) % list.length;
    final resolvedIdx = nextIdx < 0 ? list.length - 1 : nextIdx;
    HapticFeedback.selectionClick();
    final audioProv = context.read<AudioProvider>();
    audioProv.clearError();
    setState(() {
      _activeHymn = list[resolvedIdx];
      _youtubePosition = Duration.zero;
      _useYouTubeMode = _activeHymn.audioUrl.isEmpty && _activeHymn.hasVerifiedYoutube;
    });
    if (_useYouTubeMode) {
      audioProv.pause();
    } else {
      audioProv.play(_activeHymn);
    }
  }

  void _cycleAudioSpeed(AudioProvider audioProv) {
    HapticFeedback.selectionClick();
    const speeds = [0.75, 1.0, 1.25];
    final idx = speeds.indexOf(audioProv.playbackSpeed);
    final next = speeds[(idx + 1) % speeds.length];
    audioProv.setSpeed(next);
  }

  Future<void> _openYoutubeSearch() async {
    final url = SecurityGuardService.upgradeToHttps(_activeHymn.youtubeSearchUrl);
    if (!SecurityGuardService.isSafeExternalUrl(url)) return;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _showOptionsAndAnalysisSheet(
      BuildContext context, AudioProvider audioProv) {
    final p = context.palette;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        height: MediaQuery.of(context).size.height * 0.72,
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border.all(color: p.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: p.borderStrong,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              _activeHymn.title,
              textAlign: TextAlign.center,
              style: GoogleFonts.amiri(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: p.ink,
              ),
            ),
            if (_activeHymn.recordings.length > 1) ...[
              const SizedBox(height: 12),
              Text(
                'اختر المرتل / التسجيل الصوتي:',
                style: GoogleFonts.cairo(fontSize: 12.5, color: p.inkMuted),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _activeHymn.recordings.map((rec) {
                  final sel = audioProv.activeAudioUrl == rec.url;
                  return ActionChip(
                    avatar: Icon(
                      sel ? Icons.volume_up_rounded : Icons.mic_rounded,
                      size: 15,
                      color: sel ? p.onAccent : p.accent,
                    ),
                    backgroundColor: sel ? p.accent : p.surfaceElevated,
                    side: BorderSide(color: sel ? p.accent : p.border),
                    label: Text(
                      rec.cantor,
                      style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: sel ? p.onAccent : p.ink,
                      ),
                    ),
                    onPressed: () {
                      setState(() => _useYouTubeMode = false);
                      audioProv.play(
                        _activeHymn,
                        customAudioUrl: rec.url,
                        customCantor: rec.cantor,
                      );
                      Navigator.pop(context);
                    },
                  );
                }).toList(),
              ),
            ],
            Divider(color: p.border, height: 24),
            Row(
              children: [
                Icon(Icons.translate_rounded, color: p.accent, size: 18),
                const SizedBox(width: 8),
                Text(
                  'تحليل الكلمات القبطية ومعانيها (${_activeHymn.analysis.length})',
                  style: GoogleFonts.cairo(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _activeHymn.analysis.isEmpty
                  ? Center(
                      child: Text(
                        'الكلمات معروضة بالكامل في شاشة اللحن الرئيسية (قبطي • معرب • عربي).',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.cairo(
                            color: p.inkMuted, fontSize: 13),
                      ),
                    )
                  : ListView.separated(
                      itemCount: _activeHymn.analysis.length,
                      separatorBuilder: (_, _) =>
                          Divider(color: p.border, height: 1),
                      itemBuilder: (context, idx) {
                        final item = _activeHymn.analysis[idx];
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 10, horizontal: 6),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 4,
                                child: Text(
                                  item.coptic,
                                  textDirection: TextDirection.ltr,
                                  style: TextStyle(
                                    fontFamily: 'Coptic',
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: p.accent,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                              if (item.origin.isNotEmpty)
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    item.origin,
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.cairo(
                                      fontSize: 11.5,
                                      color: p.inkMuted,
                                    ),
                                  ),
                                ),
                              Expanded(
                                flex: 4,
                                child: Text(
                                  item.meaning,
                                  textAlign: TextAlign.right,
                                  style: GoogleFonts.cairo(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: p.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _toneBadgeForCategory(String categoryId) {
    switch (categoryId) {
      case 'resurrection':
      case 'feasts':
        return 'فرايحي';
      case 'holy_week':
        return 'حزايني';
      case 'great_lent':
        return 'صيامي';
      case 'kiahk_nativity':
        return 'كيهكي / فرايحي';
      default:
        return 'سنوي';
    }
  }

  bool get _canTrainInLearnResponse {
    if (_activeHymn.verses.isEmpty ||
        !_activeHymn.audioUrl.trim().startsWith('http')) {
      return false;
    }
    return _activeHymn.verses.every((v) =>
        v.coptic.trim().length > 2 &&
        v.arabized.trim().length > 2 &&
        v.arabic.trim().length > 2);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final baseScale = context.watch<ThemeProvider>().fontScale;
    final fontScale = (baseScale + _localFontBoost).clamp(0.8, 1.85);
    final isFav = _audioCache.isFavorite(_activeHymn.id);

    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Consumer<AudioProvider>(
          builder: (context, audioProv, _) {
            final isLoaded = audioProv.currentHymn?.id == _activeHymn.id;
            final isAudioPlaying = isLoaded && audioProv.isPlaying;
            final isAudioLoading = isLoaded && audioProv.isLoading;
            final audioError = isLoaded ? audioProv.playbackError : null;

            final pos = _useYouTubeMode
                ? _youtubePosition
                : (isLoaded ? audioProv.position : Duration.zero);

            final dur = _useYouTubeMode
                ? const Duration(minutes: 5)
                : (isLoaded && audioProv.duration > Duration.zero
                    ? audioProv.duration
                    : Duration.zero);

            final rem = dur > pos ? dur - pos : Duration.zero;
            final maxSec =
                dur.inMilliseconds > 0 ? dur.inMilliseconds.toDouble() : 1.0;
            final curSec = pos.inMilliseconds.toDouble().clamp(0.0, maxSec);

            int activeIdx = -1;
            final posMs = pos.inMilliseconds;
            final verses = _activeHymn.verses;
            final hasVerifiedSync =
                ResponseLearningService.detectReviewedLineTimestamps(verses);
            if (hasVerifiedSync && verses.isNotEmpty) {
              for (int i = 0; i < verses.length; i++) {
                if (verses[i].endMs > 0 &&
                    posMs >= verses[i].startMs &&
                    posMs < verses[i].endMs) {
                  activeIdx = i;
                  break;
                }
              }
            }

            return Column(
              children: [
                // 1. Top Header Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      LuxeCircleButton(
                        icon: Icons.keyboard_arrow_down_rounded,
                        onTap: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              _activeHymn.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: AppTypography.ui(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: p.ink,
                              ),
                            ),
                            Text(
                              '${isLoaded ? audioProv.activeCantor : _activeHymn.cantor} • ${_toneBadgeForCategory(_activeHymn.categoryId)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: AppTypography.ui(
                                fontSize: 11,
                                color: p.gold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_canTrainInLearnResponse) ...[
                            InkWell(
                              borderRadius: BorderRadius.circular(11),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                Navigator.push(
                                  context,
                                  luxeRoute(
                                    LearnResponseView(
                                      initialHymnId: _activeHymn.id,
                                    ),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 6),
                                decoration: BoxDecoration(
                                  color: p.goldSoft,
                                  borderRadius: BorderRadius.circular(11),
                                  border: Border.all(color: p.goldBorder),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.school_rounded,
                                        size: 14, color: p.gold),
                                    const SizedBox(width: 4),
                                    Text(
                                      'تدرّب',
                                      style: AppTypography.ui(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: p.gold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          LuxeCircleButton(
                            icon: isFav
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              _audioCache.toggleFavorite(_activeHymn.id);
                              setState(() {});
                            },
                          ),
                          const SizedBox(width: 6),
                          LuxeCircleButton(
                            icon: Icons.translate_rounded,
                            onTap: () =>
                                _showOptionsAndAnalysisSheet(context, audioProv),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // 2. Mode Switcher Pill (only shown when this hymn has a genuinely verified matching YouTube video)
                if (_activeHymn.hasVerifiedYoutube)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: p.surfaceMuted,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _useYouTubeMode = false);
                              audioProv.play(_activeHymn);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 7, horizontal: 6),
                              decoration: BoxDecoration(
                                color: !_useYouTubeMode
                                    ? p.surfaceElevated
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(11),
                                border: !_useYouTubeMode
                                    ? Border.all(
                                        color: p.accent.withValues(alpha: 0.55))
                                    : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.audiotrack_rounded,
                                    size: 15,
                                    color: !_useYouTubeMode
                                        ? p.accent
                                        : p.inkMuted,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      'الصوت المباشر (MP3)',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.ibmPlexSansArabic(
                                        fontSize: 11.5,
                                        fontWeight: !_useYouTubeMode
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        color: !_useYouTubeMode
                                            ? p.ink
                                            : p.inkMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _useYouTubeMode = true);
                              audioProv.pause();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 7, horizontal: 6),
                              decoration: BoxDecoration(
                                color: _useYouTubeMode
                                    ? p.surfaceElevated
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(11),
                                border: _useYouTubeMode
                                    ? Border.all(
                                        color: p.crimson.withValues(alpha: 0.45))
                                    : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.play_circle_filled_rounded,
                                    size: 15,
                                    color: _useYouTubeMode
                                        ? p.crimson
                                        : p.inkMuted,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      'فيديو يوتيوب موثّق',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.ibmPlexSansArabic(
                                        fontSize: 11.5,
                                        fontWeight: _useYouTubeMode
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        color: _useYouTubeMode
                                            ? p.ink
                                            : p.inkMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // 3. YouTube Online Player OR Audio Studio Card (collapsible in Sanctuary Focus Mode!)
                if (!_sanctuaryFocusMode) ...[
                  if (_useYouTubeMode)
                    YouTubeHymnPlayer(
                      hymn: _activeHymn,
                      onPositionChanged: (posYt) =>
                          setState(() => _youtubePosition = posYt),
                      onSwitchToAudio: () {
                        setState(() => _useYouTubeMode = false);
                        audioProv.play(_activeHymn);
                      },
                    )
                  else
                    _buildAudioStudioCard(
                      p: p,
                      audioProv: audioProv,
                      isAudioPlaying: isAudioPlaying,
                      isAudioLoading: isAudioLoading,
                      audioError: audioError,
                    ),
                ],

                // 4a. LIVE «اللي بيتقال دلوقتي» ONLY when verified per-line timestamps exist (never jump to wrong verse!)
                if (hasVerifiedSync && activeIdx >= 0 && verses.isNotEmpty) ...[
                  Builder(
                    builder: (_) {
                      final safeIdx = activeIdx.clamp(0, verses.length - 1);
                      final cur = verses[safeIdx];
                      if (isAudioPlaying || _useYouTubeMode) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) _maybeAutoScrollToActiveVerse(safeIdx, verses.length);
                        });
                      }
                      return Container(
                        margin: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                        decoration: BoxDecoration(
                          color: p.goldSoft,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: p.gold, width: 1.4),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  isAudioPlaying
                                      ? Icons.graphic_eq_rounded
                                      : Icons.subtitles_outlined,
                                  size: 16,
                                  color: p.accent,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'اللي بيتقال دلوقتي • فقرة ${safeIdx + 1} من ${verses.length}',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: p.accent,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            if (cur.arabized.isNotEmpty)
                              Text(
                                cur.arabized,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontSize: 13 * fontScale,
                                  fontWeight: FontWeight.bold,
                                  color: p.crimson,
                                  height: 1.4,
                                ),
                              ),
                            if (cur.arabic.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                cur.arabic,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.amiri(
                                  fontSize: 17 * fontScale,
                                  fontWeight: FontWeight.bold,
                                  color: p.ink,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ],

                // 4. Clean Script Filter, Font Zoom & Sanctuary Focus Bar (قبطي • معرّب • عربي • A-/A+ • وضع الكنيسة)
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _scriptPill(
                        p: p,
                        label: 'قبطي',
                        active: _showCoptic,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          if (_showCoptic && !_showArabized && !_showArabic) {
                            return;
                          }
                          setState(() => _showCoptic = !_showCoptic);
                        },
                      ),
                      const SizedBox(width: 6),
                      _scriptPill(
                        p: p,
                        label: 'معرّب',
                        active: _showArabized,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          if (_showArabized && !_showCoptic && !_showArabic) {
                            return;
                          }
                          setState(() => _showArabized = !_showArabized);
                        },
                      ),
                      const SizedBox(width: 6),
                      _scriptPill(
                        p: p,
                        label: 'عربي',
                        active: _showArabic,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          if (_showArabic && !_showCoptic && !_showArabized) {
                            return;
                          }
                          setState(() => _showArabic = !_showArabic);
                        },
                      ),
                      const SizedBox(width: 8),
                      _scriptPill(
                        p: p,
                        label: 'A-',
                        active: _localFontBoost < 0,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _localFontBoost =
                              (_localFontBoost - 0.12).clamp(-0.24, 0.48));
                        },
                      ),
                      const SizedBox(width: 5),
                      _scriptPill(
                        p: p,
                        label: 'A+',
                        active: _localFontBoost > 0,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _localFontBoost =
                              (_localFontBoost + 0.12).clamp(-0.24, 0.48));
                        },
                      ),
                      const SizedBox(width: 8),
                      _scriptPill(
                        p: p,
                        label: _sanctuaryFocusMode ? 'إنهاء التكبير' : 'وضع الخورس',
                        active: _sanctuaryFocusMode,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(
                              () => _sanctuaryFocusMode = !_sanctuaryFocusMode);
                        },
                      ),
                      const SizedBox(width: 6),
                      _scriptPill(
                        p: p,
                        label: _showThreeColumnCards ? 'قراءة مركّزة' : 'بطاقات',
                        active: !_showThreeColumnCards,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() =>
                              _showThreeColumnCards = !_showThreeColumnCards);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),

                // 5. Center Synchronized Lyrics Area
                Expanded(
                  child: _showThreeColumnCards
                      ? _buildThreeColumnList(
                          p,
                          audioProv,
                          activeIdx,
                          isAudioPlaying || _useYouTubeMode,
                          fontScale,
                        )
                      : _buildTeleprompterLyrics(
                          p, audioProv, activeIdx, fontScale),
                ),

                // 6. Bottom Cantor Transport Controls
                if (!_useYouTubeMode)
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
                    decoration: BoxDecoration(
                      color: p.surfaceElevated,
                      border: Border(top: BorderSide(color: p.border)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 3.0,
                            thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 6),
                            overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 13),
                            activeTrackColor: p.accent,
                            inactiveTrackColor: p.border,
                            thumbColor: p.accent,
                          ),
                          child: Slider(
                            value: curSec,
                            min: 0.0,
                            max: maxSec,
                            onChanged: dur > Duration.zero
                                ? (v) => audioProv
                                    .seek(Duration(milliseconds: v.round()))
                                : null,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                dur > Duration.zero
                                    ? _formatClock(rem, negative: true)
                                    : '--:--',
                                style: GoogleFonts.roboto(
                                  fontSize: 11,
                                  color: p.inkMuted,
                                ),
                              ),
                              Text(
                                _formatClock(pos),
                                style: GoogleFonts.roboto(
                                  fontSize: 11,
                                  color: p.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              // Cantor Speed Trainer button (0.75x / 1.0x / 1.25x)
                              InkWell(
                                onTap: () => _cycleAudioSpeed(audioProv),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 9, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: p.accentSoft,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${audioProv.playbackSpeed}x',
                                    style: GoogleFonts.cairo(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: p.accent,
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.skip_previous_rounded,
                                  color: p.ink,
                                  size: 28,
                                ),
                                onPressed: () {
                                  if (pos.inSeconds > 4) {
                                    audioProv.seek(Duration.zero);
                                  } else {
                                    _skipHymn(-1);
                                  }
                                },
                              ),
                              GestureDetector(
                                onTap: () {
                                  HapticFeedback.mediumImpact();
                                  if (isAudioPlaying) {
                                    audioProv.pause();
                                  } else if (isLoaded &&
                                      audioProv.activeAudioUrl.isNotEmpty) {
                                    audioProv.resume();
                                  } else {
                                    audioProv.play(_activeHymn);
                                  }
                                },
                                child: Container(
                                  width: 54,
                                  height: 54,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: p.accent,
                                  ),
                                  child: isAudioLoading
                                      ? Padding(
                                          padding: const EdgeInsets.all(14),
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            color: p.onAccent,
                                          ),
                                        )
                                      : Icon(
                                          isAudioPlaying
                                              ? Icons.pause_rounded
                                              : Icons.play_arrow_rounded,
                                          color: p.onAccent,
                                          size: 30,
                                        ),
                                ),
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.skip_next_rounded,
                                  color: p.ink,
                                  size: 28,
                                ),
                                onPressed: () => _skipHymn(1),
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.repeat_rounded,
                                  color: audioProv.isLooping
                                      ? p.accent
                                      : p.inkMuted,
                                  size: 21,
                                ),
                                tooltip: 'تكرار للحفظ',
                                onPressed: audioProv.toggleLoop,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                    decoration: BoxDecoration(
                      color: p.surfaceElevated,
                      border: Border(top: BorderSide(color: p.border)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: Icon(Icons.skip_previous_rounded,
                              color: p.ink, size: 26),
                          onPressed: () => _skipHymn(-1),
                          tooltip: 'اللحن السابق',
                        ),
                        const SizedBox(width: 14),
                        Text(
                          _activeHymn.categoryName,
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: p.inkMuted,
                          ),
                        ),
                        const SizedBox(width: 14),
                        IconButton(
                          icon: Icon(Icons.skip_next_rounded,
                              color: p.ink, size: 26),
                          onPressed: () => _skipHymn(1),
                          tooltip: 'اللحن التالي',
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildAudioStudioCard({
    required AppPalette p,
    required AudioProvider audioProv,
    required bool isAudioPlaying,
    required bool isAudioLoading,
    required String? audioError,
  }) {
    if (audioError != null) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.surfaceElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.crimson.withValues(alpha: 0.4)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.cloud_off_rounded, color: p.crimson, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    audioError,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: p.ink,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (_activeHymn.hasVerifiedYoutube)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: p.crimson,
                      foregroundColor: Colors.white,
                      elevation: 0,
                    ),
                    onPressed: () => setState(() => _useYouTubeMode = true),
                    icon: const Icon(Icons.play_circle_filled_rounded, size: 16),
                    label: Text(
                      'تشغيل فيديو يوتيوب الموثّق',
                      style: GoogleFonts.cairo(
                          fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: p.ink,
                    side: BorderSide(color: p.borderStrong),
                  ),
                  onPressed: _openYoutubeSearch,
                  icon: const Icon(Icons.search_rounded, size: 15),
                  label: Text(
                    'بحث على يوتيوب',
                    style: GoogleFonts.cairo(fontSize: 11.5),
                  ),
                ),
                TextButton(
                  onPressed: () => audioProv.play(_activeHymn),
                  child: Text(
                    'إعادة المحاولة',
                    style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        color: p.accent,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // Unused global search import removed if needed - keep clean studio card with A-B Phrase Repeat!
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.goldBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: const SizedBox(
                  width: 64,
                  height: 64,
                  child: SafeAssetImage(
                    'assets/images/hymn_album_art.jpg',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAudioLoading
                          ? 'جارٍ تحميل التسجيل الصوتي...'
                          : (isAudioPlaying
                              ? 'استوديو المرتل — قيد التشغيل ♫'
                              : 'استوديو المرتل — جاهز للتشغيل'),
                      style: AppTypography.ui(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: p.gold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 20,
                      child: AnimatedBuilder(
                        animation: _waveController,
                        builder: (_, _) => CustomPaint(
                          size: const Size(double.infinity, 20),
                          painter: _WaveformPainter(
                            phase: _waveController.value,
                            active: isAudioPlaying,
                            color: p.gold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _miniLoopPill(
                          p: p,
                          label: audioProv.loopPointA != null
                              ? 'A ${_formatClock(audioProv.loopPointA!)}'
                              : 'تحديد A',
                          active: audioProv.loopPointA != null,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            audioProv.setLoopPointA();
                          },
                        ),
                        _miniLoopPill(
                          p: p,
                          label: audioProv.loopPointB != null
                              ? 'B ${_formatClock(audioProv.loopPointB!)}'
                              : 'تحديد B',
                          active: audioProv.loopPointB != null,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            audioProv.setLoopPointB();
                          },
                        ),
                        if (audioProv.loopPointA != null ||
                            audioProv.loopPointB != null)
                          _miniLoopPill(
                            p: p,
                            label: 'إلغاء A-B',
                            active: false,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              audioProv.clearABLoop();
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniLoopPill({
    required AppPalette p,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: active ? p.goldSoft : p.surfaceSubtle,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? p.gold : p.border),
        ),
        child: Text(
          label,
          style: AppTypography.ui(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: active ? p.gold : p.inkSecondary,
          ),
        ),
      ),
    );
  }

  bool _isSectionHeaderVerse(HymnVerse v) {
    final ar = v.arabic.trim();
    final co = v.coptic.trim();
    return ar.startsWith('++') || co.startsWith('++') || co.startsWith('+ +');
  }

  String _cleanSectionHeaderText(String raw) {
    return raw
        .replaceAll('+ +', '')
        .replaceAll('++', '')
        .replaceAll(RegExp(r':\s*$'), '')
        .trim();
  }

  Widget _buildSectionHeaderBanner(AppPalette p, HymnVerse v, double fontScale) {
    final arTitle = _cleanSectionHeaderText(v.arabic);
    final abTitle = _cleanSectionHeaderText(v.arabized);
    final coTitle = _cleanSectionHeaderText(v.coptic);
    final displayTitle = arTitle.isNotEmpty
        ? arTitle
        : (abTitle.isNotEmpty ? abTitle : coTitle);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: p.accentSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CopticCross(size: 13, color: p.accent),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              displayTitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.amiri(
                fontSize: 17 * fontScale,
                fontWeight: FontWeight.w700,
                color: p.accent,
                height: 1.3,
              ),
            ),
          ),
          if (_showCoptic && coTitle.isNotEmpty && coTitle != displayTitle) ...[
            const SizedBox(width: 8),
            Text(
              coTitle,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontFamily: 'Coptic',
                fontSize: 14 * fontScale,
                fontWeight: FontWeight.w700,
                color: p.accent,
              ),
            ),
          ],
          const SizedBox(width: 8),
          CopticCross(size: 13, color: p.accent),
        ],
      ),
    );
  }

  /// Centered Teleprompter Lyrics
  Widget _buildTeleprompterLyrics(
    AppPalette p,
    AudioProvider audioProv,
    int activeIdx,
    double fontScale,
  ) {
    final verses = _activeHymn.verses;
    if (verses.isEmpty) {
      return Center(
        child: Text(
          'لا توجد كلمات مضافة لهذا اللحن',
          style: GoogleFonts.ibmPlexSansArabic(color: p.inkMuted),
        ),
      );
    }

    return ListView.builder(
      controller: _lyricsScrollCtrl,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
      itemCount: verses.length,
      itemBuilder: (context, idx) {
        final v = verses[idx];
        if (_isSectionHeaderVerse(v)) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _buildSectionHeaderBanner(p, v, fontScale),
          );
        }
        final isCurrent = activeIdx >= 0 && idx == activeIdx;
        String mainText;
        bool mainIsCoptic = false;
        if (_showArabic && v.arabic.isNotEmpty) {
          mainText = v.arabic;
        } else if (_showArabized && v.arabized.isNotEmpty) {
          mainText = v.arabized;
        } else if (_showCoptic && v.coptic.isNotEmpty) {
          mainText = v.coptic;
          mainIsCoptic = true;
        } else {
          mainText = v.arabic.isNotEmpty ? v.arabic : v.arabized;
        }

        String subText = '';
        bool subIsCoptic = false;
        if (_showArabized && v.arabized.isNotEmpty && v.arabized != mainText) {
          subText = v.arabized;
        } else if (_showCoptic && v.coptic.isNotEmpty && v.coptic != mainText) {
          subText = v.coptic;
          subIsCoptic = true;
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isCurrent ? p.accentSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Text(
                mainText,
                textAlign: TextAlign.center,
                textDirection: mainIsCoptic ? TextDirection.ltr : null,
                style: mainIsCoptic
                    ? TextStyle(
                        fontFamily: 'Coptic',
                        fontSize: (isCurrent ? 18 : 16.5) * fontScale,
                        fontWeight: FontWeight.w600,
                        height: 1.6,
                        color: p.ink,
                      )
                    : GoogleFonts.amiri(
                        fontSize: (isCurrent ? 22 : 20) * fontScale,
                        fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w600,
                        height: 1.6,
                        color: p.ink,
                      ),
              ),
              if (subText.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  subText,
                  textAlign: TextAlign.center,
                  textDirection: subIsCoptic ? TextDirection.ltr : null,
                  style: subIsCoptic
                      ? TextStyle(
                          fontFamily: 'Coptic',
                          fontSize: 14 * fontScale,
                          color: p.accent,
                          height: 1.55,
                        )
                      : GoogleFonts.ibmPlexSansArabic(
                          fontSize: 13.5 * fontScale,
                          color: p.accent,
                          height: 1.5,
                        ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _scriptPill({
    required AppPalette p,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: active ? p.accentSoft : p.surfaceElevated,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? p.accent.withValues(alpha: 0.65) : p.border,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.ibmPlexSansArabic(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: active ? p.accent : p.inkMuted,
          ),
        ),
      ),
    );
  }

  /// Detailed 3-Script Stanza Cards (Coptic + Arabized + Arabic)
  Widget _buildThreeColumnList(
    AppPalette p,
    AudioProvider audioProv,
    int activeIdx,
    bool isPlaying,
    double fontScale,
  ) {
    return ListView.separated(
      controller: _lyricsScrollCtrl,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      itemCount: _activeHymn.verses.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final verse = _activeHymn.verses[index];
        if (_isSectionHeaderVerse(verse)) {
          return _buildSectionHeaderBanner(p, verse, fontScale);
        }
        final isActive = isPlaying && activeIdx >= 0 && activeIdx == index;
        final hasCoptic = _showCoptic && verse.coptic.isNotEmpty;
        final hasArabized = _showArabized && verse.arabized.isNotEmpty;
        final hasArabic = _showArabic && verse.arabic.isNotEmpty;
        // Always display at least one available script if user toggled off all populated ones on this verse
        final fallbackArabic =
            !hasCoptic && !hasArabized && !hasArabic && verse.arabic.isNotEmpty;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isActive ? p.accentSoft : p.surfaceElevated,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isActive ? p.accent : p.border,
              width: isActive ? 1.3 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasCoptic) ...[
                Text(
                  verse.coptic,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontFamily: 'Coptic',
                    fontSize: 15.5 * fontScale,
                    fontWeight: FontWeight.w600,
                    color: p.accent,
                    height: 1.6,
                  ),
                ),
                if (hasArabized || hasArabic) const SizedBox(height: 6),
              ],
              if (hasArabized) ...[
                Text(
                  verse.arabized,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.ibmPlexSansArabic(
                    fontSize: 13.5 * fontScale,
                    fontWeight: FontWeight.w600,
                    color: p.crimson,
                    height: 1.55,
                  ),
                ),
                if (hasArabic) const SizedBox(height: 6),
              ],
              if (hasArabic || fallbackArabic)
                Text(
                  verse.arabic,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.amiri(
                    fontSize: 18.5 * fontScale,
                    fontWeight: FontWeight.w600,
                    color: p.ink,
                    height: 1.65,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final double phase;
  final bool active;
  final Color color;

  _WaveformPainter({
    required this.phase,
    required this.active,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const bars = 26;
    final spacing = size.width / bars;
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.4;

    for (int i = 0; i < bars; i++) {
      final centerFactor = 1.0 - ((i - bars / 2).abs() / (bars / 2));
      final wave = active
          ? (0.3 + 0.7 * math.sin((phase * 2 * math.pi) + i * 0.55).abs())
          : 0.22;
      final h =
          (size.height * 0.85 * centerFactor * wave).clamp(2.5, size.height);
      final x = i * spacing + spacing / 2;
      canvas.drawLine(
        Offset(x, size.height - h),
        Offset(x, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter old) =>
      old.phase != phase || old.active != active || old.color != color;
}
