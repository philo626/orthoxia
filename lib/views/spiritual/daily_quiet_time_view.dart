import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';

/// «خلوتي اليومية في ٥ دقايق» — Guided Daily Quiet Time (Glorify/Hallow-style Orthodox Ritual)
/// 4 peaceful steps: 1) Today's Verse  2) Desert Father Saying  3) 60s Jesus Prayer Quiet Timer  4) Quick Gratitude & Streak
class DailyQuietTimeView extends StatefulWidget {
  const DailyQuietTimeView({super.key});

  @override
  State<DailyQuietTimeView> createState() => _DailyQuietTimeViewState();
}

class _DailyQuietTimeViewState extends State<DailyQuietTimeView> {
  static const String _kStreakKey = 'orthodoxia_quiet_time_streak_v1';
  static const String _kLastDayKey = 'orthodoxia_quiet_time_last_day_v1';
  static const String _kLastGratitudeKey = 'orthodoxia_quiet_time_gratitude_v1';

  static const List<({String quote, String father})> _dailyFathers = [
    (
      quote: 'احفظ سلام قلبك، فإن ألف نفس حولك تخلص بسلامك الداخلي.',
      father: 'القديس سيرافيم ساروفسكي',
    ),
    (
      quote: 'إذا بدأت يومك بالصلاة، فقد أعطيت لله دفة السفينة ليقودك في بحر هذا اليوم.',
      father: 'القديس البابا كيرلس السادس',
    ),
    (
      quote: 'الصلاة هي تنفّس النفس؛ بلا صلاة تختنق الروح، وبالصلاة تستعيد حياتها.',
      father: 'القديس يوحنا ذهبي الفم',
    ),
    (
      quote: 'لا تطلب من الله أن يزيل كل الصعاب، بل اطلب قلباً قوياً يثق أن الله معه فيها.',
      father: 'القديس الأنبا أنطونيوس الكبير',
    ),
    (
      quote: 'قليل من الصلاة بقلب حاضر خير من ساعات طويلة بفكر شارد.',
      father: 'القديس الأنبا مقار الكبير',
    ),
    (
      quote: 'عندما تتعب من الكلام مع الناس، اصعد إلى مخدعك وتكلم مع أبوك السماوي في الخفاء.',
      father: 'القديس إسحق السرياني',
    ),
    (
      quote: 'اذكر الله أكثر مما تتنفس، فيصير يومك كله تسبحة حية أمامه.',
      father: 'القديس غريغوريوس الناطق بالإلهيات',
    ),
  ];

  int _step = 0; // 0..3
  int _timerSeconds = 60;
  bool _timerRunning = false;
  Timer? _timer;
  int _streak = 0;
  bool _doneToday = false;
  final TextEditingController _gratitudeCtrl = TextEditingController();

  String get _todayIso {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getString(_kLastDayKey) ?? '';
    final streak = prefs.getInt(_kStreakKey) ?? 0;
    final lastNote = prefs.getString(_kLastGratitudeKey) ?? '';
    if (mounted) {
      setState(() {
        _streak = streak;
        _doneToday = last == _todayIso;
        if (_doneToday && lastNote.isNotEmpty) {
          _gratitudeCtrl.text = lastNote;
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _gratitudeCtrl.dispose();
    super.dispose();
  }

  void _toggleTimer() {
    HapticFeedback.selectionClick();
    if (_timerRunning) {
      _timer?.cancel();
      setState(() => _timerRunning = false);
      return;
    }
    if (_timerSeconds <= 0) _timerSeconds = 60;
    setState(() => _timerRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_timerSeconds <= 1) {
        t.cancel();
        HapticFeedback.heavyImpact();
        setState(() {
          _timerSeconds = 0;
          _timerRunning = false;
        });
      } else {
        setState(() => _timerSeconds--);
      }
    });
  }

  Future<void> _completeQuietTime() async {
    HapticFeedback.heavyImpact();
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getString(_kLastDayKey) ?? '';
    int newStreak = _streak;
    if (last != _todayIso) {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final yIso =
          '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';
      newStreak = (last == yIso) ? _streak + 1 : 1;
      await prefs.setInt(_kStreakKey, newStreak);
      await prefs.setString(_kLastDayKey, _todayIso);
    }
    final note = _gratitudeCtrl.text.trim();
    if (note.isNotEmpty) {
      await prefs.setString(_kLastGratitudeKey, note);
    }
    if (!mounted) return;
    setState(() {
      _streak = newStreak;
      _doneToday = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          'أتممت خلوتك اليومية بنعمة ربنا! سلسلة أيامك: $_streak يوم ☦️✨',
          style: GoogleFonts.cairo(fontSize: 12),
        ),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final verse = NotificationService.getTodayVerse();
    final father = _dailyFathers[DateTime.now().day % _dailyFathers.length];

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        title: Text(
          'خلوتي اليومية في ٥ دقايق',
          style: GoogleFonts.amiri(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: p.ink,
          ),
        ),
        actions: [
          if (_streak > 0)
            Container(
              margin: const EdgeInsets.only(left: 12, top: 12, bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: p.goldSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.goldBorder),
              ),
              child: Row(
                children: [
                  Icon(Icons.local_fire_department_rounded, size: 15, color: p.gold),
                  const SizedBox(width: 4),
                  Text(
                    '$_streak يوم',
                    style: GoogleFonts.cairo(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 4-Step Progress Bar
            Row(
              children: List.generate(4, (i) {
                final active = i <= _step;
                return Expanded(
                  child: Container(
                    height: 5,
                    margin: EdgeInsets.only(left: i < 3 ? 6 : 0),
                    decoration: BoxDecoration(
                      color: active ? p.gold : p.surfaceSubtle,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 8),
            Text(
              'الخطوة ${_step + 1} من ٤',
              style: GoogleFonts.cairo(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: p.gold,
              ),
            ),
            const SizedBox(height: 16),

            Expanded(
              child: SingleChildScrollView(
                child: switch (_step) {
                  0 => _buildVerseStep(p, verse),
                  1 => _buildFatherStep(p, father),
                  2 => _buildTimerStep(p),
                  _ => _buildGratitudeStep(p),
                },
              ),
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                if (_step > 0)
                  OutlinedButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _step--);
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                      side: BorderSide(color: p.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'السابق',
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                  ),
                if (_step > 0) const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _step < 3
                        ? () {
                            HapticFeedback.selectionClick();
                            setState(() => _step++);
                          }
                        : _completeQuietTime,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: p.accent,
                      foregroundColor: p.onAccent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: Icon(
                      _step < 3 ? Icons.arrow_back_rounded : Icons.check_circle_rounded,
                      size: 19,
                    ),
                    label: Text(
                      _step < 3 ? 'الخطوة التالية' : 'أتممت خلوتي اليومية ☦️',
                      style: GoogleFonts.cairo(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerseStep(AppPalette p, DailyBibleVerse verse) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.goldBorder),
      ),
      child: Column(
        children: [
          CopticCross(size: 26, color: p.gold),
          const SizedBox(height: 12),
          Text(
            '١. اسمع صوت ربنا ليك النهاردة',
            style: GoogleFonts.cairo(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: p.gold,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            '«${verse.text}»',
            textAlign: TextAlign.center,
            style: GoogleFonts.amiri(
              fontSize: 24,
              height: 1.9,
              fontWeight: FontWeight.bold,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: p.goldSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              verse.reference,
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: p.accent,
              ),
            ),
          ),
          if (verse.encouragement.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              verse.encouragement,
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                fontSize: 12.5,
                color: p.inkSecondary,
                height: 1.6,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFatherStep(AppPalette p, ({String quote, String father}) item) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.goldBorder),
      ),
      child: Column(
        children: [
          Icon(Icons.auto_stories_rounded, size: 32, color: p.gold),
          const SizedBox(height: 12),
          Text(
            '٢. تأمل آبائي قصير',
            style: GoogleFonts.cairo(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: p.gold,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            '«${item.quote}»',
            textAlign: TextAlign.center,
            style: GoogleFonts.amiri(
              fontSize: 23,
              height: 1.9,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '— ${item.father}',
            style: GoogleFonts.cairo(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: p.accent,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'خد نفس هادي وفكّر: إزاي أعيش الكلمة دي في يومي النهاردة؟',
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(fontSize: 12, color: p.inkMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildTimerStep(AppPalette p) {
    final progress = (60 - _timerSeconds) / 60.0;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.goldBorder),
      ),
      child: Column(
        children: [
          Text(
            '٣. دقيقة هدوء مع صلاة يسوع',
            style: GoogleFonts.cairo(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: p.gold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'ردّد بهدوء في قلبك:',
            style: GoogleFonts.cairo(fontSize: 12, color: p.inkMuted),
          ),
          const SizedBox(height: 6),
          Text(
            '«يا ربي يسوع المسيح ابن الله الحي،\nارحمني أنا الخاطئ»',
            textAlign: TextAlign.center,
            style: GoogleFonts.amiri(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              height: 1.7,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: 140,
            height: 140,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 140,
                  height: 140,
                  child: CircularProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    strokeWidth: 7,
                    backgroundColor: p.surfaceSubtle,
                    valueColor: AlwaysStoppedAnimation<Color>(p.gold),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '00:${_timerSeconds.toString().padLeft(2, '0')}',
                      style: GoogleFonts.cairo(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                    Text(
                      _timerSeconds == 0 ? 'آمين ☦️' : 'ثانية هدوء',
                      style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: _toggleTimer,
            style: OutlinedButton.styleFrom(
              foregroundColor: p.accent,
              side: BorderSide(color: p.goldBorder),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: Icon(_timerRunning ? Icons.pause_rounded : Icons.play_arrow_rounded),
            label: Text(
              _timerRunning
                  ? 'إيقاف مؤقت'
                  : (_timerSeconds == 0 ? 'إعادة الدقيقة' : 'ابدأ دقيقة الهدوء'),
              style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGratitudeStep(AppPalette p) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.goldBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: Icon(Icons.volunteer_activism_rounded, size: 32, color: p.gold)),
          const SizedBox(height: 10),
          Text(
            '٤. شكر وطلبة سريعة من قلبك',
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: p.gold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'اكتب حاجة واحدة بتشكر ربنا عليها النهاردة أو طلبة صغيرة في قلبك (اختياري):',
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(fontSize: 12, color: p.inkSecondary),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _gratitudeCtrl,
            maxLines: 4,
            style: GoogleFonts.cairo(fontSize: 13.5, color: p.ink),
            decoration: InputDecoration(
              hintText: 'أشكرك يا رب النهاردة على...',
              hintStyle: GoogleFonts.cairo(fontSize: 12.5, color: p.inkMuted),
              filled: true,
              fillColor: p.surfaceSubtle,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: p.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: p.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: p.gold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
