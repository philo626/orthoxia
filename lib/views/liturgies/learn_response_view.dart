import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/services/audio_player_service.dart';
import '../../core/services/response_learning_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../models/hymn_model.dart';
import '../../providers/liturgy_provider.dart';
import 'liturgy_reader_view.dart';

/// «اتعلّم المرد معايا» — Guided Coptic Liturgical Response & Hymn Trainer:
/// - Loads ALL 300+ complete trilingual responses & hymns verbatim from `assets/data/hymns.json`
///   (NEVER generates Coptic text or pronunciation!).
/// - Lets the user browse, search, and filter by liturgical season across 300+ lessons.
/// - Displays each sentence in Coptic, Arabic phonetic pronunciation, and Arabic meaning.
/// - «جرّب لوحدك» hides the Arabic pronunciation and lets the user reveal it again anytime.
/// - Saves learning progress locally on device per response/hymn.
/// - Links directly to its liturgical place inside the Divine Liturgy when available.
/// - Plays the authorized full recording cleanly and honestly states what is missing
///   when church-reviewed per-sentence audio timestamps are not yet present.
class LearnResponseView extends StatefulWidget {
  final ResponseLesson? overrideLesson;
  final String? initialHymnId;
  final bool disableAudioBindings;

  const LearnResponseView({
    super.key,
    this.overrideLesson,
    this.initialHymnId,
    this.disableAudioBindings = false,
  });

  @override
  State<LearnResponseView> createState() => _LearnResponseViewState();
}

class _LearnResponseViewState extends State<LearnResponseView> {
  final ResponseLearningService _learning = ResponseLearningService();
  List<ResponseLesson> _allLessons = const [];
  Map<String, int> _masteredCountMap = {};
  int _selectedLessonIdx = 0;
  ResponseLesson? _lesson;
  bool _isLoading = true;
  int _activeSentenceIdx = 0;

  /// When true («جرّب لوحدك»), hides Arabic phonetic pronunciation (`arabized`)!
  bool _hidePronunciation = false;
  Set<int> _masteredIndices = <int>{};

  // Audio player bindings (disabled cleanly in headless widget tests if requested)
  AudioPlayerService? _audio;
  StreamSubscription<bool>? _playingSub;
  StreamSubscription<bool>? _loadingSub;
  StreamSubscription<String?>? _errorSub;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;
  StreamSubscription<(Duration?, Duration?)>? _abLoopSub;
  bool _isPlaying = false;
  bool _isAudioLoading = false;
  bool _isLooping = false;
  double _speed = 1.0;
  String? _audioError;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  Duration? _loopA;
  Duration? _loopB;

  @override
  void initState() {
    super.initState();
    _initLessons();
    if (!widget.disableAudioBindings) {
      _bindAudio();
    }
  }

  void _bindAudio() {
    final audio = AudioPlayerService();
    _audio = audio;
    _isLooping = audio.isLooping;
    _speed = audio.playbackSpeed;
    _playingSub = audio.isPlayingStream.listen((playing) {
      if (!mounted) return;
      final isThis = audio.currentHymn?.id == _lesson?.hymn.id;
      setState(() => _isPlaying = playing && isThis);
    });
    _loadingSub = audio.isLoadingStream.listen((loading) {
      if (!mounted) return;
      setState(() => _isAudioLoading = loading);
    });
    _errorSub = audio.errorStream.listen((err) {
      if (!mounted) return;
      setState(() => _audioError = err);
    });
    _posSub = audio.positionStream.listen((pos) {
      if (!mounted) return;
      if (audio.currentHymn?.id == _lesson?.hymn.id) {
        setState(() => _position = pos);
      }
    });
    _durSub = audio.durationStream.listen((dur) {
      if (!mounted) return;
      if (audio.currentHymn?.id == _lesson?.hymn.id) {
        setState(() => _duration = dur);
      }
    });
    _loopA = audio.loopPointA;
    _loopB = audio.loopPointB;
    _abLoopSub = audio.abLoopStream.listen((pair) {
      if (!mounted) return;
      setState(() {
        _loopA = pair.$1;
        _loopB = pair.$2;
      });
    });
  }

  Future<void> _initLessons() async {
    if (widget.overrideLesson != null) {
      final lesson = widget.overrideLesson!;
      final mastered = await _learning.loadMasteredSentences(lesson.hymn.id);
      if (mounted) {
        setState(() {
          _allLessons = [lesson];
          _selectedLessonIdx = 0;
          _lesson = lesson;
          _masteredIndices = mastered;
          _isLoading = false;
        });
      }
      return;
    }

    final lessons = await _learning.loadAllLessons();
    int initialIdx = 0;
    if (widget.initialHymnId != null && widget.initialHymnId!.isNotEmpty) {
      final found = lessons.indexWhere((l) => l.hymn.id == widget.initialHymnId);
      if (found >= 0) initialIdx = found;
    }
    final active = lessons.isNotEmpty ? lessons[initialIdx] : null;
    final mastered = active != null
        ? await _learning.loadMasteredSentences(active.hymn.id)
        : <int>{};
    final countMap = await _learning.loadAllMasteredCounts(lessons);

    if (mounted) {
      setState(() {
        _allLessons = lessons;
        _selectedLessonIdx = initialIdx;
        _lesson = active;
        _masteredIndices = mastered;
        _masteredCountMap = countMap;
        _isPlaying = _audio != null &&
            _audio!.isPlaying &&
            _audio!.currentHymn?.id == active?.hymn.id;
        _isLoading = false;
      });
    }
  }

  Future<void> _selectLessonIndex(int index) async {
    if (index < 0 || index >= _allLessons.length) return;
    HapticFeedback.selectionClick();
    final next = _allLessons[index];
    if (_audio != null && _audio!.isPlaying && _audio!.currentHymn?.id != next.hymn.id) {
      await _audio!.pause();
    }
    final mastered = await _learning.loadMasteredSentences(next.hymn.id);
    if (!mounted) return;
    setState(() {
      _selectedLessonIdx = index;
      _lesson = next;
      _activeSentenceIdx = 0;
      _masteredIndices = mastered;
      _isPlaying = _audio != null &&
          _audio!.isPlaying &&
          _audio!.currentHymn?.id == next.hymn.id;
      _position = Duration.zero;
      _duration = Duration.zero;
      _audioError = null;
    });
  }

  void _openLessonsLibrarySheet() {
    if (_allLessons.isEmpty) return;
    final p = context.palette;
    String activeSeason = 'الكل';
    String query = '';

    final seasons = <String>[
      'الكل',
      ...ResponseLearningService.seasonOrder.where(
        (s) => _allLessons.any((l) => l.categoryName == s),
      ),
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final q = query.trim().toLowerCase();
          final filtered = <({int originalIdx, ResponseLesson lesson})>[];
          for (int i = 0; i < _allLessons.length; i++) {
            final l = _allLessons[i];
            if (activeSeason != 'الكل' && l.categoryName != activeSeason) continue;
            if (q.isNotEmpty &&
                !l.hymn.title.toLowerCase().contains(q) &&
                !l.categoryName.toLowerCase().contains(q) &&
                !l.hymn.cantor.toLowerCase().contains(q)) {
              continue;
            }
            filtered.add((originalIdx: i, lesson: l));
          }

          return Container(
            height: MediaQuery.of(ctx).size.height * 0.84,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
              border: Border(top: BorderSide(color: p.goldBorder)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    CopticCross(size: 18, color: p.gold),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'اختار المرد أو اللحن (${_allLessons.length})',
                        style: GoogleFonts.amiri(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: p.inkMuted),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  onChanged: (v) => setSheet(() => query = v),
                  style: GoogleFonts.cairo(fontSize: 13.5, color: p.ink),
                  decoration: InputDecoration(
                    hintText: 'ابحث باسم المرد أو اللحن (مثال: أجيوس، الراقدين، أسبازموس...)',
                    hintStyle: GoogleFonts.cairo(fontSize: 12, color: p.inkMuted),
                    prefixIcon: Icon(Icons.search_rounded, color: p.gold, size: 20),
                    isDense: true,
                    filled: true,
                    fillColor: p.surfaceSubtle,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: p.border),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: seasons.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (_, sIdx) {
                      final s = seasons[sIdx];
                      final sel = s == activeSeason;
                      return ChoiceChip(
                        selected: sel,
                        onSelected: (_) => setSheet(() => activeSeason = s),
                        selectedColor: p.accent,
                        backgroundColor: p.surfaceSubtle,
                        label: Text(
                          s,
                          style: GoogleFonts.cairo(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: sel ? p.onAccent : p.ink,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'النتائج: ${filtered.length} مرد ولحن (كلهم بالقبطي + النطق بالعربي + المعنى + صوت)',
                  style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Text(
                            'مفيش نتائج مطابقة للبحث ده.',
                            style: GoogleFonts.cairo(fontSize: 13, color: p.inkMuted),
                          ),
                        )
                      : ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 7),
                          itemBuilder: (_, idx) {
                            final entry = filtered[idx];
                            final l = entry.lesson;
                            final isCurrent = entry.originalIdx == _selectedLessonIdx;
                            final masteredCount = _masteredCountMap[l.hymn.id] ?? 0;
                            final total = l.sentences.length;
                            final fullyDone = total > 0 && masteredCount >= total;

                            return InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () {
                                Navigator.pop(ctx);
                                _selectLessonIndex(entry.originalIdx);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: isCurrent ? p.goldSoft : p.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: isCurrent ? p.gold : p.border,
                                    width: isCurrent ? 1.4 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: fullyDone
                                            ? p.sage.withValues(alpha: 0.16)
                                            : (isCurrent ? p.gold : p.surface),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        fullyDone
                                            ? Icons.check_circle_rounded
                                            : Icons.music_note_rounded,
                                        size: 18,
                                        color: fullyDone
                                            ? p.sage
                                            : (isCurrent ? const Color(0xFF1A140A) : p.gold),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            l.hymn.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.cairo(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: p.ink,
                                            ),
                                          ),
                                          Text(
                                            '${l.categoryName} • $total جمل • ${l.hymn.cantor}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.cairo(
                                              fontSize: 11,
                                              color: p.inkSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (masteredCount > 0)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: p.sage.withValues(alpha: 0.16),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          fullyDone ? 'محفوظ ✓' : '$masteredCount/$total',
                                          style: GoogleFonts.cairo(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.bold,
                                            color: p.sage,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _playingSub?.cancel();
    _loadingSub?.cancel();
    _errorSub?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _abLoopSub?.cancel();
    super.dispose();
  }

  Future<void> _togglePlayFull() async {
    final lesson = _lesson;
    final audio = _audio;
    if (lesson == null || audio == null) return;
    HapticFeedback.lightImpact();
    if (_isPlaying) {
      await audio.pause();
    } else if (audio.currentHymn?.id == lesson.hymn.id && _position > Duration.zero) {
      await audio.resume();
    } else {
      await audio.playHymn(lesson.hymn);
    }
  }

  Future<void> _replayFullFromStart() async {
    final lesson = _lesson;
    final audio = _audio;
    if (lesson == null || audio == null) return;
    HapticFeedback.lightImpact();
    if (audio.currentHymn?.id == lesson.hymn.id) {
      await audio.seek(Duration.zero);
      await audio.resume();
    } else {
      await audio.playHymn(lesson.hymn);
    }
  }

  Future<void> _playReviewedSentenceSlice(HymnVerse verse) async {
    final lesson = _lesson;
    final audio = _audio;
    if (lesson == null || audio == null || !lesson.hasReviewedPerLineTimestamps) return;
    if (audio.currentHymn?.id != lesson.hymn.id) {
      await audio.playHymn(lesson.hymn);
    }
    await audio.seek(Duration(milliseconds: verse.startMs));
    await audio.resume();
  }

  Future<void> _toggleMastered(int idx) async {
    final lesson = _lesson;
    if (lesson == null) return;
    HapticFeedback.selectionClick();
    final updated = Set<int>.from(_masteredIndices);
    if (updated.contains(idx)) {
      updated.remove(idx);
    } else {
      updated.add(idx);
    }
    setState(() {
      _masteredIndices = updated;
      if (updated.isEmpty) {
        _masteredCountMap.remove(lesson.hymn.id);
      } else {
        _masteredCountMap[lesson.hymn.id] = updated.length;
      }
    });
    await _learning.saveMasteredSentences(lesson.hymn.id, updated);
  }

  Future<void> _openInLiturgy() async {
    final lesson = _lesson;
    if (lesson == null || !lesson.hasLiturgyLink) return;
    final prov = context.read<LiturgyProvider>();
    await prov.loadLiturgies();
    prov.selectLiturgyById(lesson.liturgyId);
    if (!mounted) return;
    Navigator.push(
      context,
      luxeRoute(LiturgyReaderView(initialSectionIndex: lesson.liturgySectionIndex)),
    );
  }

  String _fmtDuration(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        elevation: 0,
        title: Text(
          'اتعلّم المرد معايا',
          style: GoogleFonts.amiri(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: p.ink,
          ),
        ),
        actions: [
          if (_allLessons.length > 1)
            Padding(
              padding: const EdgeInsets.only(left: 10),
              child: TextButton.icon(
                onPressed: _openLessonsLibrarySheet,
                style: TextButton.styleFrom(
                  foregroundColor: p.gold,
                  backgroundColor: p.goldSoft,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: p.goldBorder),
                  ),
                ),
                icon: const Icon(Icons.library_music_rounded, size: 17),
                label: Text(
                  '${_allLessons.length} لحن',
                  style: GoogleFonts.cairo(fontSize: 11.5, fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: _isLoading
                ? Center(child: CircularProgressIndicator(color: p.gold))
                : (_lesson == null
                    ? _buildUnavailableState(p)
                    : _buildLessonBody(p, _lesson!)),
          ),
        ),
      ),
    );
  }

  Widget _buildUnavailableState(AppPalette p) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        'تعذر تحميل نص المرد المعتمد من مكتبة الألحان.',
        textAlign: TextAlign.center,
        style: GoogleFonts.cairo(fontSize: 14, color: p.inkSecondary),
      ),
    );
  }

  Widget _buildLessonBody(AppPalette p, ResponseLesson lesson) {
    final sentences = lesson.sentences;
    final total = sentences.length;
    final safeIdx = total == 0 ? 0 : _activeSentenceIdx.clamp(0, total - 1);
    final currentVerse = total > 0 ? sentences[safeIdx] : null;
    final masteredCount = _masteredIndices.where((i) => i >= 0 && i < total).length;
    final progressRatio = total == 0 ? 0.0 : (masteredCount / total).clamp(0.0, 1.0);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
      children: [
        // 0. MULTI-HYMN PICKER BAR (305+ Complete Responses & Hymns!)
        if (_allLessons.length > 1) ...[
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: BoxDecoration(
              color: p.surfaceElevated,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.goldBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: p.goldSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        lesson.categoryName,
                        style: GoogleFonts.cairo(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: p.gold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'مرد ${_selectedLessonIdx + 1} من ${_allLessons.length}',
                        style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: _openLessonsLibrarySheet,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: p.accent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.swap_horiz_rounded, size: 15, color: p.onAccent),
                            const SizedBox(width: 4),
                            Text(
                              'اختار لحن تاني',
                              style: GoogleFonts.cairo(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: p.onAccent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _selectedLessonIdx > 0
                            ? () => _selectLessonIndex(_selectedLessonIdx - 1)
                            : null,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          side: BorderSide(color: p.border),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.chevron_right_rounded, size: 17),
                        label: Text('اللحن السابق', style: GoogleFonts.cairo(fontSize: 11.5)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _selectedLessonIdx < _allLessons.length - 1
                            ? () => _selectLessonIndex(_selectedLessonIdx + 1)
                            : null,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          side: BorderSide(color: p.border),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.chevron_left_rounded, size: 17),
                        label: Text('اللحن التالي', style: GoogleFonts.cairo(fontSize: 11.5)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],

        // 1. Lesson Masthead + Local Progress Bar + Link to Liturgy Place
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.goldBorder, width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CopticCross(size: 18, color: p.gold),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lesson.hymn.title,
                          style: GoogleFonts.amiri(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                          ),
                        ),
                        Text(
                          'بصوت ${lesson.hymn.cantor} • نص معتمد من مكتبة التطبيق',
                          style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'تقدّمك المحفوظ على جهازك: $masteredCount من $total جمل',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                  ),
                  if (masteredCount > 0)
                    TextButton(
                      onPressed: () async {
                        setState(() {
                          _masteredIndices = <int>{};
                          _masteredCountMap.remove(lesson.hymn.id);
                        });
                        await _learning.resetProgress(lesson.hymn.id);
                      },
                      child: Text(
                        'إعادة',
                        style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkMuted),
                      ),
                    ),
                ],
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progressRatio,
                  minHeight: 7,
                  backgroundColor: p.surfaceElevated,
                  valueColor: AlwaysStoppedAnimation<Color>(p.sage),
                ),
              ),
              if (lesson.hasLiturgyLink) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _openInLiturgy,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: p.ink,
                    side: BorderSide(color: p.goldBorder),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: Icon(Icons.menu_book_rounded, size: 17, color: p.gold),
                  label: Text(
                    'موضعه في القداس: ${lesson.liturgySectionTitle}',
                    style: GoogleFonts.cairo(fontSize: 11.5, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 12),

        // 2. Audio Player Card (Full Authorized Recording + Honest Timestamps Disclosure!)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.headphones_rounded, color: p.gold, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      lesson.hasReviewedPerLineTimestamps
                          ? 'الاستماع والتكرار (بتوقيتات مراجَعة لكل جملة)'
                          : 'استماع للتسجيل الكامل المعتمد وتكراره',
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: _isAudioLoading ? null : _togglePlayFull,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: p.accent,
                      foregroundColor: p.onAccent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: _isAudioLoading
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: p.onAccent),
                          )
                        : Icon(_isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                    label: Text(
                      _isPlaying ? 'إيقاف مؤقت' : 'تشغيل التسجيل الكامل',
                      style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.bold),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _replayFullFromStart,
                    icon: const Icon(Icons.replay_rounded, size: 17),
                    label: Text('إعادة من الأول', style: GoogleFonts.cairo(fontSize: 12)),
                  ),
                  ChoiceChip(
                    selected: _isLooping,
                    onSelected: (_) {
                      final audio = _audio;
                      if (audio != null) {
                        audio.toggleLoop();
                        setState(() => _isLooping = audio.isLooping);
                      } else {
                        setState(() => _isLooping = !_isLooping);
                      }
                    },
                    label: Text('تكرار مستمر', style: GoogleFonts.cairo(fontSize: 11.5)),
                  ),
                  ChoiceChip(
                    selected: _speed != 1.0,
                    onSelected: (_) async {
                      final double next = _speed < 0.9
                          ? 1.0
                          : (_speed < 1.1 ? 1.25 : 0.75);
                      setState(() => _speed = next);
                      await _audio?.setSpeed(next);
                    },
                    label: Text(
                      'السرعة ${_speed}x',
                      style: GoogleFonts.cairo(fontSize: 11.5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // A-B Segment Loop bar (repeat any tricky phrase in the response!)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: p.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (_loopA != null && _loopB != null)
                        ? p.gold
                        : p.border,
                  ),
                ),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Icon(
                      Icons.loop_rounded,
                      size: 16,
                      color: (_loopA != null && _loopB != null)
                          ? p.gold
                          : p.inkMuted,
                    ),
                    Text(
                      (_loopA != null && _loopB != null)
                          ? 'تكرار ${_fmtDuration(_loopA!)} ← ${_fmtDuration(_loopB!)}'
                          : 'تكرار مقطع A-B:',
                      style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: (_loopA != null && _loopB != null)
                            ? p.accent
                            : p.inkSecondary,
                      ),
                    ),
                    ActionChip(
                      label: Text(
                        _loopA != null ? 'A ${_fmtDuration(_loopA!)}' : 'تحديد A',
                        style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        _audio?.setLoopPointA();
                      },
                    ),
                    ActionChip(
                      label: Text(
                        _loopB != null ? 'B ${_fmtDuration(_loopB!)}' : 'تحديد B',
                        style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        _audio?.setLoopPointB();
                      },
                    ),
                    if (_loopA != null || _loopB != null)
                      ActionChip(
                        label: Text(
                          'إلغاء A-B',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: p.crimson,
                          ),
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          _audio?.clearABLoop();
                        },
                      ),
                  ],
                ),
              ),
              if (_duration > Duration.zero) ...[
                const SizedBox(height: 8),
                Text(
                  '${_fmtDuration(_position)} / ${_fmtDuration(_duration)}',
                  style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
                ),
              ],
              if (_audioError != null && _audioError!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  _audioError!,
                  style: GoogleFonts.cairo(fontSize: 11.5, color: p.crimson),
                ),
              ],
              if (!lesson.hasReviewedPerLineTimestamps) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: p.goldSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.goldBorder),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded, size: 17, color: p.gold),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'التسجيل الموجود تسجيل كامل للمرد بدون توقيتات مراجَعة لتقطيع كل جملة. بنشغّله كاملاً مع التكرار والتبطيء، ولتفعيل التكرار الصوتي جملة بجملة بدقة يلزم ملف توقيتات مراجَع كنسياً لكل جملة.',
                          style: GoogleFonts.cairo(fontSize: 11.5, color: p.ink, height: 1.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 14),

        // 3. «جرّب لوحدك» Practice Mode Toggle + Sentence Selector
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: _hidePronunciation ? p.accent.withValues(alpha: 0.12) : p.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _hidePronunciation ? p.accent : p.border,
              width: _hidePronunciation ? 1.3 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    _hidePronunciation ? Icons.visibility_off_rounded : Icons.school_outlined,
                    color: _hidePronunciation ? p.accent : p.gold,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _hidePronunciation ? 'وضع «جرّب لوحدك» مُفعّل' : 'جرّب لوحدك',
                          style: GoogleFonts.cairo(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                          ),
                        ),
                        Text(
                          _hidePronunciation
                              ? 'النطق بالعربي مخفي دلوقتي عشان تختبر نفسك — تقدر تظهره تاني في أي وقت.'
                              : 'اخفِ النطق بالعربي واقرأ من القبطي لوحدك للتدريب.',
                          style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => _hidePronunciation = !_hidePronunciation);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _hidePronunciation ? p.surfaceElevated : p.accent,
                  foregroundColor: _hidePronunciation ? p.ink : p.onAccent,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(
                  _hidePronunciation ? 'أظهر النطق تاني' : 'جرّب لوحدك',
                  style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Compact Horizontally Scrollable Sentence Stepper (clean even on 40-verse hymns!)
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: total,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) => ChoiceChip(
              selected: i == safeIdx,
              onSelected: (_) => setState(() => _activeSentenceIdx = i),
              avatar: _masteredIndices.contains(i)
                  ? Icon(Icons.check_circle_rounded, size: 16, color: p.sage)
                  : null,
              label: Text(
                'الجملة ${i + 1}',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: i == safeIdx ? p.onAccent : p.ink,
                ),
              ),
              selectedColor: p.accent,
              backgroundColor: p.surface,
            ),
          ),
        ),

        const SizedBox(height: 12),

        // 4. Focused Active Sentence Training Card
        if (currentVerse != null)
          _buildSentenceCard(
            p: p,
            index: safeIdx,
            total: total,
            verse: currentVerse,
            lesson: lesson,
          ),
      ],
    );
  }

  Widget _buildSentenceCard({
    required AppPalette p,
    required int index,
    required int total,
    required HymnVerse verse,
    required ResponseLesson lesson,
  }) {
    final isMastered = _masteredIndices.contains(index);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isMastered ? p.sage : p.goldBorder, width: 1.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'الجملة ${index + 1} من $total',
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: p.accent,
                  ),
                ),
              ),
              if (lesson.hasReviewedPerLineTimestamps)
                TextButton.icon(
                  onPressed: () => _playReviewedSentenceSlice(verse),
                  icon: const Icon(Icons.volume_up_rounded, size: 17),
                  label: Text('اسمع الجملة', style: GoogleFonts.cairo(fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 8),

          // Coptic (Original)
          Text(
            'القبطي:',
            style: GoogleFonts.cairo(fontSize: 11.5, fontWeight: FontWeight.bold, color: p.inkSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            verse.coptic,
            style: TextStyle(
              fontFamily: 'Coptic',
              fontSize: 18,
              height: 1.65,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 12),

          // Arabic Phonetic Pronunciation (Hidden when «جرّب لوحدك» is ON!)
          Text(
            'النطق بالعربي:',
            style: GoogleFonts.cairo(fontSize: 11.5, fontWeight: FontWeight.bold, color: p.inkSecondary),
          ),
          const SizedBox(height: 4),
          if (_hidePronunciation)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: p.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.border),
              ),
              child: Row(
                children: [
                  Icon(Icons.visibility_off_outlined, size: 17, color: p.inkMuted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'النطق مخفي للتدريب — اضغط «أظهر النطق تاني» لو احتجت تراجعه.',
                      style: GoogleFonts.cairo(fontSize: 12, color: p.inkSecondary),
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: p.goldSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.goldBorder),
              ),
              child: Text(
                verse.arabized,
                style: GoogleFonts.cairo(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                  height: 1.7,
                ),
              ),
            ),

          const SizedBox(height: 12),

          // Arabic Meaning
          Text(
            'المعنى بالعربي:',
            style: GoogleFonts.cairo(fontSize: 11.5, fontWeight: FontWeight.bold, color: p.inkSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            verse.arabic,
            style: GoogleFonts.amiri(
              fontSize: 19,
              height: 1.8,
              color: p.ink,
            ),
          ),

          const SizedBox(height: 16),

          // Mastered Button + Next/Prev Sentence Controls
          ElevatedButton.icon(
            onPressed: () => _toggleMastered(index),
            style: ElevatedButton.styleFrom(
              backgroundColor: isMastered ? p.sage : p.accent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: Icon(isMastered ? Icons.check_circle_rounded : Icons.check_circle_outline_rounded),
            label: Text(
              isMastered ? 'أتممت هذه الجملة ✓ (اضغط للإلغاء)' : 'اتقنت هذه الجملة ✓',
              style: GoogleFonts.cairo(fontSize: 13.5, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: index > 0 ? () => setState(() => _activeSentenceIdx = index - 1) : null,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                  label: Text('الجملة السابقة', style: GoogleFonts.cairo(fontSize: 12.5)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: index < total - 1
                      ? () => setState(() => _activeSentenceIdx = index + 1)
                      : null,
                  icon: const Icon(Icons.arrow_back_rounded, size: 17),
                  label: Text('الجملة التالية', style: GoogleFonts.cairo(fontSize: 12.5)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
