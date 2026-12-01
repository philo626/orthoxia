import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/infinite_trivia_engine.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../models/trivia_model.dart';

/// «تحدي النهاردة (٥ أسئلة يومية)»
/// - Uses deterministic date seed (`YYYYMMDD`) via `InfiniteTriviaEngine` so every Orthodox
///   user receives the EXACT same 5 daily questions completely offline!
/// - Persists today's score, answer marks (✅/❌), and consecutive daily challenge streak.
/// - Includes 1-tap Shareable Result Card for church WhatsApp groups!
class DailyFiveTriviaView extends StatefulWidget {
  final DateTime? overrideDate;

  const DailyFiveTriviaView({super.key, this.overrideDate});

  static int seedForDate(DateTime dt) =>
      dt.year * 10000 + dt.month * 100 + dt.day;

  static String isoForDate(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  @override
  State<DailyFiveTriviaView> createState() => _DailyFiveTriviaViewState();
}

class _DailyFiveTriviaViewState extends State<DailyFiveTriviaView> {
  static const String _kLastIsoKey = 'daily_five_trivia_last_iso_v1';
  static const String _kLastScoreKey = 'daily_five_trivia_last_score_v1';
  static const String _kLastMarksKey = 'daily_five_trivia_last_marks_v1';
  static const String _kStreakKey = 'daily_five_trivia_streak_v1';

  bool _loading = true;
  List<TriviaQuestion> _questions = const [];
  int _currentIdx = 0;
  int? _selectedOpt;
  List<bool> _marks = [];
  bool _alreadyDoneToday = false;
  int _dailyStreak = 0;

  DateTime get _today => widget.overrideDate ?? DateTime.now();
  String get _todayIso => DailyFiveTriviaView.isoForDate(_today);

  @override
  void initState() {
    super.initState();
    _initChallenge();
  }

  Future<void> _initChallenge() async {
    final engine = InfiniteTriviaEngine();
    await engine.ensureLoaded();
    final qs = engine.generateSeededMatch(
      seed: DailyFiveTriviaView.seedForDate(_today),
      count: 5,
      category: 'الكل',
    );
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastIso = prefs.getString(_kLastIsoKey) ?? '';
      final savedStreak = prefs.getInt(_kStreakKey) ?? 0;
      if (lastIso == _todayIso) {
        final savedMarksStr = prefs.getString(_kLastMarksKey) ?? '';
        final parsedMarks = savedMarksStr.isNotEmpty
            ? savedMarksStr.split(',').map((e) => e == '1').toList()
            : List<bool>.filled(
                qs.length,
                (prefs.getInt(_kLastScoreKey) ?? 0) == qs.length,
              );
        if (mounted) {
          setState(() {
            _questions = qs;
            _marks = parsedMarks;
            _alreadyDoneToday = true;
            _dailyStreak = savedStreak;
            _loading = false;
          });
        }
        return;
      }
      if (mounted) {
        setState(() {
          _questions = qs;
          _dailyStreak = savedStreak;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _questions = qs;
          _loading = false;
        });
      }
    }
  }

  Future<void> _finishChallenge() async {
    final score = _marks.where((m) => m).length;
    int nextStreak = 1;
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastIso = prefs.getString(_kLastIsoKey) ?? '';
      final prevStreak = prefs.getInt(_kStreakKey) ?? 0;
      final yesterday = DailyFiveTriviaView.isoForDate(
        _today.subtract(const Duration(days: 1)),
      );
      if (lastIso == yesterday) {
        nextStreak = prevStreak + 1;
      } else if (lastIso == _todayIso) {
        nextStreak = prevStreak > 0 ? prevStreak : 1;
      }
      await prefs.setString(_kLastIsoKey, _todayIso);
      await prefs.setInt(_kLastScoreKey, score);
      await prefs.setString(
        _kLastMarksKey,
        _marks.map((m) => m ? '1' : '0').join(','),
      );
      await prefs.setInt(_kStreakKey, nextStreak);
    } catch (_) {}

    if (mounted) {
      setState(() {
        _alreadyDoneToday = true;
        _dailyStreak = nextStreak;
      });
    }
  }

  void _pickOption(int idx) {
    if (_selectedOpt != null || _currentIdx >= _questions.length) return;
    final q = _questions[_currentIdx];
    final correct = idx == q.correctIndex;
    HapticFeedback.lightImpact();
    setState(() {
      _selectedOpt = idx;
      _marks.add(correct);
    });
  }

  void _nextQuestion() {
    HapticFeedback.selectionClick();
    if (_currentIdx + 1 >= _questions.length) {
      _finishChallenge();
    } else {
      setState(() {
        _currentIdx++;
        _selectedOpt = null;
      });
    }
  }

  String _buildShareText() {
    final score = _marks.where((m) => m).length;
    final total = _questions.isNotEmpty ? _questions.length : 5;
    final emojiBar = _marks.map((m) => m ? '✅' : '❌').join();
    return '☦ تحدي أرثوذكسيا اليومي ($_todayIso)\n'
        'النتيجة: $score / $total\n'
        '$emojiBar\n'
        'سلسلة التحدي اليومي: $_dailyStreak أيام 🔥\n'
        'جرّب تحدي النهاردة في تطبيق أرثوذكسيا!';
  }

  Future<void> _shareResult() async {
    HapticFeedback.mediumImpact();
    await SharePlus.instance.share(
      ShareParams(text: _buildShareText()),
    );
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
          'تحدي النهاردة (٥ أسئلة)',
          style: GoogleFonts.amiri(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: p.ink,
          ),
        ),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: p.accent))
          : _questions.isEmpty
              ? Center(
                  child: Text(
                    'تعذر تحميل أسئلة تحدي النهاردة.',
                    style: GoogleFonts.cairo(color: p.inkMuted),
                  ),
                )
              : (_alreadyDoneToday
                  ? _buildCompletedView(p)
                  : _buildQuestionView(p)),
    );
  }

  Widget _buildCompletedView(AppPalette p) {
    final score = _marks.where((m) => m).length;
    final total = _questions.length;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 520),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: p.surfaceElevated,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: p.goldBorder, width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CopticCross(size: 40, color: p.gold),
              const SizedBox(height: 12),
              Text(
                score == total
                    ? 'علامة كاملة! ممتاز جداً 🏆'
                    : (score >= 3 ? 'مجهود رائع في تحدي النهاردة ✨' : 'عاش! بكرا جولة جديدة أقوى 💪'),
                textAlign: TextAlign.center,
                style: GoogleFonts.amiri(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'تحدي يوم $_todayIso',
                style: GoogleFonts.cairo(fontSize: 12.5, color: p.inkMuted),
              ),
              const SizedBox(height: 16),
              Text(
                '$score / $total',
                style: GoogleFonts.roboto(
                  fontSize: 44,
                  fontWeight: FontWeight.w800,
                  color: p.accent,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: _marks
                    .map((ok) => Text(ok ? '✅' : '❌', style: const TextStyle(fontSize: 24)))
                    .toList(),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: p.goldSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.goldBorder),
                ),
                child: Text(
                  'سلسلة التحدي اليومي: $_dailyStreak يوم 🔥',
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: p.accent,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _shareResult,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.onAccent,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.share_rounded, size: 19),
                  label: Text(
                    'شارك نتيجتك في جروب الكنيسة',
                    style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () {
                  setState(() {
                    _alreadyDoneToday = false;
                    _currentIdx = 0;
                    _selectedOpt = null;
                    _marks = [];
                  });
                },
                child: Text(
                  'مراجعة أسئلة النهاردة تاني',
                  style: GoogleFonts.cairo(color: p.inkMuted, fontSize: 12.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionView(AppPalette p) {
    final q = _questions[_currentIdx];
    const letters = ['أ', 'ب', 'ج', 'د'];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
      children: [
        // 5-dot progress header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'السؤال ${_currentIdx + 1} من ${_questions.length}',
              style: GoogleFonts.cairo(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: p.ink,
              ),
            ),
            Row(
              children: List.generate(_questions.length, (i) {
                Color dotColor = p.border;
                if (i < _marks.length) {
                  dotColor = _marks[i] ? Colors.green.shade600 : p.crimson;
                } else if (i == _currentIdx) {
                  dotColor = p.gold;
                }
                return Container(
                  width: 12,
                  height: 12,
                  margin: const EdgeInsets.only(right: 5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: dotColor,
                  ),
                );
              }),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: p.surfaceElevated,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: p.goldBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: p.goldSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  q.category,
                  style: GoogleFonts.cairo(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: p.accent,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                q.question,
                style: GoogleFonts.amiri(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: p.ink,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (int i = 0; i < q.options.length; i++) ...[
          Builder(
            builder: (_) {
              final isCorrect = i == q.correctIndex;
              final isPicked = _selectedOpt == i;
              Color borderCol = p.border;
              Color bgCol = p.surface;
              if (_selectedOpt != null) {
                if (isCorrect) {
                  borderCol = Colors.green.shade600;
                  bgCol = Colors.green.withValues(alpha: 0.14);
                } else if (isPicked) {
                  borderCol = p.crimson;
                  bgCol = p.crimson.withValues(alpha: 0.14);
                }
              }
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _selectedOpt != null ? null : () => _pickOption(i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    decoration: BoxDecoration(
                      color: bgCol,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: borderCol, width: 1.3),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.goldSoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            letters[i % letters.length],
                            style: GoogleFonts.cairo(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: p.accent,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            q.options[i],
                            style: GoogleFonts.cairo(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: p.ink,
                            ),
                          ),
                        ),
                        if (_selectedOpt != null && isCorrect)
                          Icon(Icons.check_circle_rounded,
                              color: Colors.green.shade600, size: 20),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
        if (_selectedOpt != null) ...[
          if (q.explanation.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 4, bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.goldSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.goldBorder),
              ),
              child: Text(
                q.explanation,
                style: GoogleFonts.cairo(
                  fontSize: 12.5,
                  color: p.ink,
                  height: 1.6,
                ),
              ),
            ),
          ElevatedButton.icon(
            onPressed: _nextQuestion,
            style: ElevatedButton.styleFrom(
              backgroundColor: p.accent,
              foregroundColor: p.onAccent,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: Icon(
              _currentIdx + 1 >= _questions.length
                  ? Icons.emoji_events_rounded
                  : Icons.navigate_next_rounded,
            ),
            label: Text(
              _currentIdx + 1 >= _questions.length
                  ? 'عرض نتيجتي في تحدي النهاردة 🏆'
                  : 'السؤال التالي',
              style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ],
    );
  }
}
