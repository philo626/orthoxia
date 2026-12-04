import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/services/audio_player_service.dart';
import '../../core/services/response_learning_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sacred_celebration_overlay.dart';
import '../../core/widgets/sapphire_home_widgets.dart';
import '../../models/hymn_model.dart';
import '../../providers/liturgy_provider.dart';
import 'liturgy_reader_view.dart';

/// «اتعلّم المرد معايا — معهد الشماس التفاعلي»
/// Guided Coptic Liturgical Response & Hymn Trainer:
/// - Loads ALL 300+ complete trilingual responses & hymns verbatim from `assets/data/hymns.json`
///   (NEVER generates Coptic text or pronunciation!).
/// - Step-by-step deacon training: Listen + A-B Phrase Loop + Speed Control (0.75x/1x/1.25x),
///   Coptic/Arabized/Arabic breakdown, «جرّب لوحدك» pronunciation hide/reveal,
///   meaning self-check toggle, Flashcard Flip Drill modal, Full Chorus View toggle,
///   live Coptic font scaler, liturgical context tip & persistent local mastery.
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
  bool _hideMeaning = false;
  bool _showFullChorusView = false;
  double _copticFontDelta = 0.0;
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
      final found =
          lessons.indexWhere((l) => l.hymn.id == widget.initialHymnId);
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
    if (_audio != null &&
        _audio!.isPlaying &&
        _audio!.currentHymn?.id != next.hymn.id) {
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

  int get _fullyMasteredLessonsCount {
    int count = 0;
    for (final l in _allLessons) {
      final m = _masteredCountMap[l.hymn.id] ?? 0;
      if (l.sentences.isNotEmpty && m >= l.sentences.length) count++;
    }
    return count;
  }

  String _liturgicalRoleHint(ResponseLesson lesson) {
    final title = lesson.hymn.title;
    if (title.contains('مرد') || title.contains('أسبازموس') || title.contains('اسبازموس')) {
      return 'يردّه الشعب والشمامسة معاً بصوت واحد في الكنيسة';
    }
    if (title.contains('أوشية') || title.contains('هيتين')) {
      return 'يُتلى في صلوات الأواشي والقداس الإلهي بروح خشوع';
    }
    if (lesson.categoryName.contains('أسبوع الآلام')) {
      return 'يُرتَّل بالنغمة الحزايني في صلوات البصخة المقدسة';
    }
    if (lesson.categoryName.contains('كيهك')) {
      return 'يُرتَّل في سهرات شهر كيهك المريمي وأعياد الميلاد والغطاس';
    }
    if (lesson.categoryName.contains('القيامة')) {
      return 'يُرتَّل بالنغمة الفرايحي المبهجة طوال الخماسين المقدسة';
    }
    return 'لحن كنسي معتمد بالنص القبطي والمعرّب والمعنى العربي';
  }

  void _openLessonsLibrarySheet() {
    if (_allLessons.isEmpty) return;
    final p = context.palette;
    String activeSeason = 'الكل';
    bool onlyMastered = false;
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
            if (activeSeason != 'الكل' && l.categoryName != activeSeason) {
              continue;
            }
            if (onlyMastered) {
              final m = _masteredCountMap[l.hymn.id] ?? 0;
              if (l.sentences.isEmpty || m < l.sentences.length) continue;
            }
            if (q.isNotEmpty &&
                !l.hymn.title.toLowerCase().contains(q) &&
                !l.categoryName.toLowerCase().contains(q) &&
                !l.hymn.cantor.toLowerCase().contains(q)) {
              continue;
            }
            filtered.add((originalIdx: i, lesson: l));
          }

          return Container(
            height: MediaQuery.of(ctx).size.height * 0.85,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(26)),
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
                        'اختار المرد أو اللحن (${toArabicDigits('${_allLessons.length}')})',
                        style: AppTypography.sacred(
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
                  style: AppTypography.ui(fontSize: 13.5, color: p.ink),
                  decoration: InputDecoration(
                    hintText:
                        'ابحث باسم المرد أو اللحن (مثال: أجيوس، الراقدين، أسبازموس...)',
                    hintStyle:
                        AppTypography.ui(fontSize: 12, color: p.inkMuted),
                    prefixIcon:
                        Icon(Icons.search_rounded, color: p.gold, size: 20),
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
                    itemCount: seasons.length + 1,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (_, sIdx) {
                      if (sIdx == 0) {
                        return FilterChip(
                          selected: onlyMastered,
                          showCheckmark: false,
                          selectedColor: p.sage,
                          backgroundColor: p.surfaceSubtle,
                          side: BorderSide(
                              color: onlyMastered ? p.sage : p.border),
                          label: Text(
                            'المحفوظة ✓ (${toArabicDigits('$_fullyMasteredLessonsCount')})',
                            style: AppTypography.ui(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: onlyMastered ? Colors.white : p.ink,
                            ),
                          ),
                          onSelected: (_) =>
                              setSheet(() => onlyMastered = !onlyMastered),
                        );
                      }
                      final s = seasons[sIdx - 1];
                      final sel = s == activeSeason;
                      return ChoiceChip(
                        selected: sel,
                        showCheckmark: false,
                        onSelected: (_) => setSheet(() => activeSeason = s),
                        selectedColor: p.gold,
                        backgroundColor: p.surfaceSubtle,
                        side: BorderSide(color: sel ? p.gold : p.border),
                        label: Text(
                          s,
                          style: AppTypography.ui(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: sel ? const Color(0xFF0A1224) : p.ink,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'النتائج: ${toArabicDigits('${filtered.length}')} مرد ولحن (قبطي + نطق بالعربي + معنى + صوت)',
                  style: AppTypography.ui(fontSize: 11, color: p.inkMuted),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Text(
                            'مفيش نتائج مطابقة للبحث ده.',
                            style: AppTypography.ui(
                                fontSize: 13, color: p.inkMuted),
                          ),
                        )
                      : ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 7),
                          itemBuilder: (_, idx) {
                            final entry = filtered[idx];
                            final l = entry.lesson;
                            final isCurrent =
                                entry.originalIdx == _selectedLessonIdx;
                            final masteredCount =
                                _masteredCountMap[l.hymn.id] ?? 0;
                            final total = l.sentences.length;
                            final fullyDone =
                                total > 0 && masteredCount >= total;

                            return InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () {
                                Navigator.pop(ctx);
                                _selectLessonIndex(entry.originalIdx);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: isCurrent
                                      ? p.goldSoft
                                      : p.surfaceSubtle,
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
                                            : (isCurrent
                                                ? const Color(0xFF0A1224)
                                                : p.gold),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            l.hymn.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography.ui(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: p.ink,
                                            ),
                                          ),
                                          Text(
                                            '${l.categoryName} • ${toArabicDigits('$total')} جمل • ${l.hymn.cantor}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography.ui(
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
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          fullyDone
                                              ? 'محفوظ ✓'
                                              : '${toArabicDigits('$masteredCount')}/${toArabicDigits('$total')}',
                                          style: AppTypography.ui(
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

  /// Interactive Deacon Flashcard Flip Drill («بطاقة التسميع السريع»)
  void _openFlashcardDrillSheet(ResponseLesson lesson) {
    if (lesson.sentences.isEmpty) return;
    HapticFeedback.mediumImpact();
    final p = context.palette;
    int cardIdx = _activeSentenceIdx.clamp(0, lesson.sentences.length - 1);
    bool revealed = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final verse = lesson.sentences[cardIdx];
          final total = lesson.sentences.length;
          final isMastered = _masteredIndices.contains(cardIdx);
          return Container(
            margin: const EdgeInsets.only(top: 52),
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(top: BorderSide(color: p.goldBorder, width: 1.4)),
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: p.border,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(Icons.style_rounded, color: p.gold, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'بطاقة التسميع السريع (${toArabicDigits('${cardIdx + 1}')} من ${toArabicDigits('$total')})',
                            style: AppTypography.sacred(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: Icon(Icons.close_rounded, color: p.inkMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setSheet(() => revealed = !revealed);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: revealed ? p.goldSoft : p.surfaceElevated,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: revealed ? p.gold : p.goldBorder,
                            width: 1.4,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'اقرأ القبطي بصوتك الأول، وبعدين اضغط للكشف:',
                              style: AppTypography.ui(
                                fontSize: 11.5,
                                color: p.gold,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              verse.coptic,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Coptic',
                                fontSize: 21 + _copticFontDelta,
                                height: 1.65,
                                color: p.ink,
                              ),
                            ),
                            const SizedBox(height: 14),
                            if (!revealed)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 12, horizontal: 14),
                                decoration: BoxDecoration(
                                  color: p.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: p.border),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.touch_app_rounded,
                                        size: 18, color: p.gold),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        'اضغط هنا لكشف النطق والمعنى',
                                        style: AppTypography.ui(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.bold,
                                          color: p.gold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else ...[
                              Divider(color: p.goldBorder),
                              const SizedBox(height: 8),
                              Text(
                                verse.arabized,
                                textAlign: TextAlign.center,
                                style: AppTypography.ui(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: p.ink,
                                  height: 1.6,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                verse.arabic,
                                textAlign: TextAlign.center,
                                style: AppTypography.sacred(
                                  fontSize: 18,
                                  color: p.inkSecondary,
                                  height: 1.65,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: cardIdx > 0
                                ? () => setSheet(() {
                                      cardIdx--;
                                      revealed = false;
                                    })
                                : null,
                            icon: const Icon(Icons.arrow_forward_rounded,
                                size: 17),
                            label: Text('السابقة', style: AppTypography.ui()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isMastered ? p.sage : p.gold,
                              foregroundColor: isMastered
                                  ? Colors.white
                                  : const Color(0xFF0A1224),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () async {
                              await _toggleMastered(cardIdx);
                              setSheet(() {
                                if (cardIdx < total - 1 && !isMastered) {
                                  cardIdx++;
                                  revealed = false;
                                }
                              });
                            },
                            icon: Icon(isMastered
                                ? Icons.check_circle_rounded
                                : Icons.verified_outlined),
                            label: Text(
                              isMastered ? 'حفظتها ✓' : 'أتقنتها ← التالية',
                              style: AppTypography.ui(
                                  fontSize: 12.5, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: cardIdx < total - 1
                                ? () => setSheet(() {
                                      cardIdx++;
                                      revealed = false;
                                    })
                                : null,
                            icon: const Icon(Icons.arrow_back_rounded, size: 17),
                            label: Text('التالية', style: AppTypography.ui()),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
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
    } else if (audio.currentHymn?.id == lesson.hymn.id &&
        _position > Duration.zero) {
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
    if (lesson == null ||
        audio == null ||
        !lesson.hasReviewedPerLineTimestamps) {
      return;
    }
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
    final wasAlreadyMastered = _masteredIndices.contains(idx);
    final updated = Set<int>.from(_masteredIndices);
    if (wasAlreadyMastered) {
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
    if (!wasAlreadyMastered &&
        lesson.sentences.isNotEmpty &&
        updated.length == lesson.sentences.length &&
        !widget.disableAudioBindings &&
        mounted) {
      SacredCelebrationOverlay.show(
        context,
        title: 'بارك الرب تعبك! أتممت حفظ المرد ☦',
        subtitle: lesson.hymn.title,
      );
    }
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
      luxeRoute(
          LiturgyReaderView(initialSectionIndex: lesson.liturgySectionIndex)),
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
          style: AppTypography.sacred(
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: p.goldBorder),
                  ),
                ),
                icon: const Icon(Icons.library_music_rounded, size: 17),
                label: Text(
                  '${toArabicDigits('${_allLessons.length}')} لحن',
                  style: AppTypography.ui(
                      fontSize: 11.5, fontWeight: FontWeight.bold),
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
        style: AppTypography.ui(fontSize: 14, color: p.inkSecondary),
      ),
    );
  }

  Widget _buildLessonBody(AppPalette p, ResponseLesson lesson) {
    final sentences = lesson.sentences;
    final total = sentences.length;
    final safeIdx = total == 0 ? 0 : _activeSentenceIdx.clamp(0, total - 1);
    final currentVerse = total > 0 ? sentences[safeIdx] : null;
    final masteredCount =
        _masteredIndices.where((i) => i >= 0 && i < total).length;
    final progressRatio =
        total == 0 ? 0.0 : (masteredCount / total).clamp(0.0, 1.0);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
      children: [
        // 0. MULTI-HYMN PICKER BAR (305+ Complete Responses & Hymns!)
        if (_allLessons.length > 1) ...[
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: BoxDecoration(
              color: p.surfaceElevated,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.goldBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: p.goldSoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            lesson.categoryName,
                            style: AppTypography.ui(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: p.gold,
                            ),
                          ),
                        ),
                        Text(
                          'مرد ${toArabicDigits('${_selectedLessonIdx + 1}')} من ${toArabicDigits('${_allLessons.length}')}',
                          style: AppTypography.ui(
                              fontSize: 11.5, color: p.inkSecondary),
                        ),
                      ],
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: _openLessonsLibrarySheet,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: p.gold,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.swap_horiz_rounded,
                                size: 15, color: Color(0xFF0A1224)),
                            const SizedBox(width: 4),
                            Text(
                              'اختار لحن تاني',
                              style: AppTypography.ui(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF0A1224),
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
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          side: BorderSide(color: p.border),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11)),
                        ),
                        icon: const Icon(Icons.chevron_right_rounded, size: 17),
                        label: Text('اللحن السابق',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.ui(fontSize: 11.5)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _selectedLessonIdx < _allLessons.length - 1
                            ? () => _selectLessonIndex(_selectedLessonIdx + 1)
                            : null,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          side: BorderSide(color: p.border),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11)),
                        ),
                        icon: const Icon(Icons.chevron_left_rounded, size: 17),
                        label: Text('اللحن التالي',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.ui(fontSize: 11.5)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],

        // 1. Illuminated Deacon Academy Masthead + Progress Ring + Liturgical Context
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: p.isDark
                  ? [const Color(0xFF142142), const Color(0xFF0C142B)]
                  : [p.surfaceElevated, p.goldSoft],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: p.goldBorder, width: 1.3),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: p.isDark
                          ? Colors.transparent
                          : const Color(0xFF101D3D),
                    ),
                    child: AnimatedProgressRing(
                      completed: masteredCount,
                      total: total == 0 ? 1 : total,
                      size: 62,
                      label: 'حفظ',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CopticCross(size: 14, color: p.gold),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'بيت الشماس التفاعلي',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.ui(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: p.gold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          lesson.hymn.title,
                          style: AppTypography.sacred(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                            height: 1.25,
                          ),
                        ),
                        Text(
                          'بصوت ${lesson.hymn.cantor}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.ui(
                              fontSize: 11.5, color: p.inkSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Liturgical Context & Role Hint
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: p.surfaceSubtle.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  children: [
                    Icon(Icons.church_rounded, size: 15, color: p.gold),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        _liturgicalRoleHint(lesson),
                        style: AppTypography.ui(
                            fontSize: 11.2, color: p.inkSecondary, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'تقدّمك المحفوظ على جهازك: $masteredCount من $total جمل',
                      style: AppTypography.ui(
                        fontSize: 11.8,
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
                        style: AppTypography.ui(
                            fontSize: 11.5, color: p.inkMuted),
                      ),
                    ),
                ],
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progressRatio,
                  minHeight: 7,
                  backgroundColor: p.surfaceSubtle,
                  valueColor: AlwaysStoppedAnimation<Color>(p.sage),
                ),
              ),
              if (lesson.hasLiturgyLink) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _openInLiturgy,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: p.ink,
                    side: BorderSide(color: p.goldBorder),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 9),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: Icon(Icons.menu_book_rounded, size: 17, color: p.gold),
                  label: Text(
                    'موضعه في القداس: ${lesson.liturgySectionTitle}',
                    style: AppTypography.ui(
                        fontSize: 11.5, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 12),

        // 1b. 3-Step Quick Learning Guide Pills
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: p.surfaceElevated,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: p.border),
          ),
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceEvenly,
            children: [
              _stepMiniBadge(
                p: p,
                num: '١',
                label: 'اسمع التسجيل',
                active: _isPlaying,
              ),
              _stepMiniBadge(
                p: p,
                num: '٢',
                label: 'ردّد جملة بجملة',
                active: !_hidePronunciation,
              ),
              _stepMiniBadge(
                p: p,
                num: '٣',
                label: 'جرّب لوحدك',
                active: _hidePronunciation,
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // 2. Audio Player Card (Full Authorized Recording + Scrubber + A-B Repeat + Honest Disclosure)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.surfaceElevated,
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
                      style: AppTypography.ui(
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
                      backgroundColor: p.gold,
                      foregroundColor: const Color(0xFF0A1224),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: _isAudioLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Color(0xFF0A1224)),
                          )
                        : Icon(_isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded),
                    label: Text(
                      _isPlaying ? 'إيقاف مؤقت' : 'تشغيل التسجيل الكامل',
                      style: AppTypography.ui(
                          fontSize: 12.5, fontWeight: FontWeight.bold),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _replayFullFromStart,
                    icon: const Icon(Icons.replay_rounded, size: 17),
                    label: Text('إعادة من الأول',
                        style: AppTypography.ui(fontSize: 12)),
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
                    label: Text('تكرار مستمر',
                        style: AppTypography.ui(fontSize: 11.5)),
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
                      style: AppTypography.ui(fontSize: 11.5),
                    ),
                  ),
                ],
              ),
              if (_duration > Duration.zero) ...[
                const SizedBox(height: 6),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 6),
                    activeTrackColor: p.gold,
                    inactiveTrackColor: p.border,
                    thumbColor: p.gold,
                  ),
                  child: Slider(
                    value: _position.inMilliseconds
                        .toDouble()
                        .clamp(0.0, _duration.inMilliseconds.toDouble()),
                    min: 0.0,
                    max: _duration.inMilliseconds.toDouble(),
                    onChanged: (v) =>
                        _audio?.seek(Duration(milliseconds: v.round())),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_fmtDuration(_position),
                          style: AppTypography.ui(
                              fontSize: 11, color: p.inkSecondary)),
                      Text(_fmtDuration(_duration),
                          style: AppTypography.ui(
                              fontSize: 11, color: p.inkMuted)),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              // A-B Segment Loop bar (repeat any tricky melisma!)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: p.surfaceSubtle,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color:
                        (_loopA != null && _loopB != null) ? p.gold : p.border,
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
                          : 'تكرار مقطع صعب A-B:',
                      style: AppTypography.ui(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: (_loopA != null && _loopB != null)
                            ? p.gold
                            : p.inkSecondary,
                      ),
                    ),
                    ActionChip(
                      label: Text(
                        _loopA != null
                            ? 'A ${_fmtDuration(_loopA!)}'
                            : 'تحديد A',
                        style: AppTypography.ui(
                            fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        _audio?.setLoopPointA();
                      },
                    ),
                    ActionChip(
                      label: Text(
                        _loopB != null
                            ? 'B ${_fmtDuration(_loopB!)}'
                            : 'تحديد B',
                        style: AppTypography.ui(
                            fontSize: 11, fontWeight: FontWeight.bold),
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
                          style: AppTypography.ui(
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
              if (_audioError != null && _audioError!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  _audioError!,
                  style: AppTypography.ui(fontSize: 11.5, color: p.crimson),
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
                          'التسجيل الموجود تسجيل كامل للمرد بدون توقيتات مراجَعة لتقطيع كل جملة. بنشغّله كاملاً مع التكرار والتبطيء وتكرار مقطع A-B، ولتفعيل التكرار الصوتي جملة بجملة بدقة يلزم ملف توقيتات مراجَع كنسياً لكل جملة.',
                          style: AppTypography.ui(
                              fontSize: 11.2, color: p.ink, height: 1.5),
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

        // 3. «جرّب لوحدك» Practice Mode + Smart Deacon Drill Tools
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: _hidePronunciation
                ? p.accent.withValues(alpha: 0.14)
                : p.surfaceElevated,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _hidePronunciation ? p.accent : p.goldBorder,
              width: _hidePronunciation ? 1.4 : 1.1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    _hidePronunciation
                        ? Icons.visibility_off_rounded
                        : Icons.school_outlined,
                    color: _hidePronunciation ? p.accent : p.gold,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _hidePronunciation
                              ? 'وضع «جرّب لوحدك» مُفعّل'
                              : 'جرّب لوحدك',
                          style: AppTypography.ui(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                          ),
                        ),
                        Text(
                          _hidePronunciation
                              ? 'النطق بالعربي مخفي دلوقتي عشان تختبر نفسك — تقدر تظهره تاني في أي وقت.'
                              : 'اخفِ النطق بالعربي واقرأ من القبطي لوحدك للتدريب.',
                          style: AppTypography.ui(
                              fontSize: 11.5, color: p.inkSecondary),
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
                  backgroundColor: _hidePronunciation ? p.surfaceSubtle : p.accent,
                  foregroundColor: _hidePronunciation ? p.ink : p.onAccent,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11)),
                ),
                child: Text(
                  _hidePronunciation ? 'أظهر النطق تاني' : 'جرّب لوحدك',
                  style: AppTypography.ui(
                      fontSize: 12.5, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  ActionChip(
                    avatar: Icon(Icons.style_rounded, size: 15, color: p.gold),
                    backgroundColor: p.goldSoft,
                    side: BorderSide(color: p.goldBorder),
                    label: Text(
                      'بطاقة التسميع السريع',
                      style: AppTypography.ui(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: p.ink),
                    ),
                    onPressed: () => _openFlashcardDrillSheet(lesson),
                  ),
                  FilterChip(
                    selected: _hideMeaning,
                    showCheckmark: false,
                    selectedColor: p.accent,
                    backgroundColor: p.surfaceSubtle,
                    side: BorderSide(
                        color: _hideMeaning ? p.accent : p.border),
                    label: Text(
                      _hideMeaning ? 'إظهار المعنى' : 'اخفِ المعنى',
                      style: AppTypography.ui(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: _hideMeaning ? p.onAccent : p.inkSecondary,
                      ),
                    ),
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => _hideMeaning = !_hideMeaning);
                    },
                  ),
                  FilterChip(
                    selected: _showFullChorusView,
                    showCheckmark: false,
                    selectedColor: p.gold,
                    backgroundColor: p.surfaceSubtle,
                    side: BorderSide(
                        color: _showFullChorusView ? p.gold : p.border),
                    label: Text(
                      _showFullChorusView ? 'جملة بجملة' : 'عرض المرد كاملاً',
                      style: AppTypography.ui(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: _showFullChorusView
                            ? const Color(0xFF0A1224)
                            : p.inkSecondary,
                      ),
                    ),
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(
                          () => _showFullChorusView = !_showFullChorusView);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        if (_showFullChorusView)
          _buildFullChorusReviewCard(p, lesson)
        else ...[
          // Compact Horizontally Scrollable Sentence Stepper (clean even on 40-verse hymns!)
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: total,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ChoiceChip(
                selected: i == safeIdx,
                showCheckmark: false,
                onSelected: (_) => setState(() => _activeSentenceIdx = i),
                avatar: _masteredIndices.contains(i)
                    ? Icon(Icons.check_circle_rounded, size: 16, color: p.sage)
                    : null,
                label: Text(
                  'الجملة ${i + 1}',
                  style: AppTypography.ui(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: i == safeIdx ? p.onAccent : p.ink,
                  ),
                ),
                selectedColor: p.accent,
                backgroundColor: p.surfaceElevated,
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
      ],
    );
  }

  Widget _stepMiniBadge({
    required AppPalette p,
    required String num,
    required String label,
    required bool active,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? p.gold : p.surfaceSubtle,
            border: Border.all(color: active ? p.gold : p.border),
          ),
          alignment: Alignment.center,
          child: Text(
            num,
            style: AppTypography.ui(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: active ? const Color(0xFF0A1224) : p.inkMuted,
            ),
          ),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.ui(
              fontSize: 11,
              fontWeight: active ? FontWeight.bold : FontWeight.w600,
              color: active ? p.ink : p.inkMuted,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFullChorusReviewCard(AppPalette p, ResponseLesson lesson) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.goldBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CopticCross(size: 14, color: p.gold),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'وضع الخورس — المرد كاملاً (${toArabicDigits('${lesson.sentences.length}')} جمل)',
                  style: AppTypography.ui(
                      fontSize: 13, fontWeight: FontWeight.bold, color: p.gold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < lesson.sentences.length; i++) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _masteredIndices.contains(i)
                    ? p.sage.withValues(alpha: 0.10)
                    : p.surfaceSubtle,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _masteredIndices.contains(i) ? p.sage : p.border,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    lesson.sentences[i].coptic,
                    style: TextStyle(
                      fontFamily: 'Coptic',
                      fontSize: 17 + _copticFontDelta,
                      height: 1.55,
                      color: p.ink,
                    ),
                  ),
                  if (!_hidePronunciation) ...[
                    const SizedBox(height: 6),
                    Text(
                      lesson.sentences[i].arabized,
                      style: AppTypography.ui(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: p.gold,
                        height: 1.55,
                      ),
                    ),
                  ],
                  if (!_hideMeaning) ...[
                    const SizedBox(height: 4),
                    Text(
                      lesson.sentences[i].arabic,
                      style: AppTypography.sacred(
                        fontSize: 17,
                        color: p.inkSecondary,
                        height: 1.6,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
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
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: isMastered ? p.sage : p.goldBorder, width: 1.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'الجملة ${index + 1} من $total',
                style: AppTypography.ui(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: p.gold,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _fontStepPill(
                    p: p,
                    label: 'A-',
                    onTap: () => setState(() =>
                        _copticFontDelta = (_copticFontDelta - 2).clamp(-4, 8)),
                  ),
                  const SizedBox(width: 5),
                  _fontStepPill(
                    p: p,
                    label: 'A+',
                    onTap: () => setState(() =>
                        _copticFontDelta = (_copticFontDelta + 2).clamp(-4, 8)),
                  ),
                ],
              ),
              if (lesson.hasReviewedPerLineTimestamps)
                TextButton.icon(
                  onPressed: () => _playReviewedSentenceSlice(verse),
                  icon: const Icon(Icons.volume_up_rounded, size: 17),
                  label: Text('اسمع الجملة',
                      style: AppTypography.ui(fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // Coptic (Original)
          Text(
            'القبطي:',
            style: AppTypography.ui(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: p.inkSecondary),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.surfaceSubtle,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Text(
              verse.coptic,
              style: TextStyle(
                fontFamily: 'Coptic',
                fontSize: 18.5 + _copticFontDelta,
                height: 1.65,
                color: p.ink,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Arabic Phonetic Pronunciation (Hidden when «جرّب لوحدك» is ON!)
          Text(
            'النطق بالعربي:',
            style: AppTypography.ui(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: p.inkSecondary),
          ),
          const SizedBox(height: 4),
          if (_hidePronunciation)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: p.surfaceSubtle,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.border),
              ),
              child: Row(
                children: [
                  Icon(Icons.visibility_off_outlined,
                      size: 17, color: p.inkMuted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'النطق مخفي للتدريب — اضغط «أظهر النطق تاني» لو احتجت تراجعه.',
                      style:
                          AppTypography.ui(fontSize: 12, color: p.inkSecondary),
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.goldSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.goldBorder),
              ),
              child: Text(
                verse.arabized,
                style: AppTypography.ui(
                  fontSize: 14.5 + (_copticFontDelta * 0.4),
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
            style: AppTypography.ui(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: p.inkSecondary),
          ),
          const SizedBox(height: 4),
          if (_hideMeaning)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: p.surfaceSubtle,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.border),
              ),
              child: Text(
                'المعنى مخفي لاختبار الفهم — اضغط «إظهار المعنى» لمراجعته.',
                style: AppTypography.ui(fontSize: 11.5, color: p.inkMuted),
              ),
            )
          else
            Text(
              verse.arabic,
              style: AppTypography.sacred(
                fontSize: 19 + (_copticFontDelta * 0.4),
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
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            icon: Icon(isMastered
                ? Icons.check_circle_rounded
                : Icons.check_circle_outline_rounded),
            label: Text(
              isMastered
                  ? 'أتممت هذه الجملة ✓ (اضغط للإلغاء)'
                  : 'اتقنت هذه الجملة ✓',
              style:
                  AppTypography.ui(fontSize: 13.5, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: index > 0
                      ? () => setState(() => _activeSentenceIdx = index - 1)
                      : null,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                  label: Text('الجملة السابقة',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.ui(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: index < total - 1
                      ? () => setState(() => _activeSentenceIdx = index + 1)
                      : null,
                  icon: const Icon(Icons.arrow_back_rounded, size: 17),
                  label: Text('الجملة التالية',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.ui(fontSize: 12)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _fontStepPill({
    required AppPalette p,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: p.surfaceSubtle,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: p.border),
        ),
        child: Text(
          label,
          style: AppTypography.ui(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: p.gold,
          ),
        ),
      ),
    );
  }
}
