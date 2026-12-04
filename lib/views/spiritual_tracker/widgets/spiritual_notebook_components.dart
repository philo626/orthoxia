import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/coptic_cross.dart';
import '../../../core/widgets/sapphire_home_widgets.dart';
import '../../../providers/spiritual_tracker_provider.dart';

/// Heart-state spiritual check-in definition paired with authentic Patristic/Scriptural balm.
class HeartMoodItem {
  final String id;
  final String label;
  final IconData icon;
  final Color accent;
  final String verse;
  final String patristicWord;
  final String fatherName;

  const HeartMoodItem({
    required this.id,
    required this.label,
    required this.icon,
    required this.accent,
    required this.verse,
    required this.patristicWord,
    required this.fatherName,
  });
}

const List<HeartMoodItem> kSpiritualHeartMoods = [
  HeartMoodItem(
    id: 'peace',
    label: 'سلام وفرح',
    icon: Icons.wb_sunny_outlined,
    accent: Color(0xFFEAC774),
    verse: '«أَمَّا ثَمَرُ الرُّوحِ فَهُوَ: مَحَبَّةٌ فَرَحٌ سَلاَمٌ» (غلاطية ٥: ٢٢)',
    patristicWord: 'احفظ هذا السلام بالشكر والاتضاع، ووزّع منه كلمة طيبة على كل من تقابله اليوم.',
    fatherName: 'القديس أنبا أنطونيوس الكبير',
  ),
  HeartMoodItem(
    id: 'grateful',
    label: 'شاكر ربنا',
    icon: Icons.volunteer_activism_outlined,
    accent: Color(0xFF4FB286),
    verse: '«اِشْكُرُوا فِي كُلِّ شَيْءٍ، لأَنَّ هذِهِ هِيَ مَشِيئَةُ اللهِ» (١ تسالونيكي ٥: ١٨)',
    patristicWord: 'ليس هناك موهبة بلا زيادة إلا التي بلا شكر.. الشكر يفتح خزائن مراحم الله.',
    fatherName: 'القديس مار إسحق السرياني',
  ),
  HeartMoodItem(
    id: 'anxious',
    label: 'محتاج هدوء',
    icon: Icons.water_drop_outlined,
    accent: Color(0xFF6FA8FF),
    verse: '«سَلاَمًا أَتْرُكُ لَكُمْ. سَلاَمِي أُعْطِيكُمْ» (يوحنا ١٤: ٢٧)',
    patristicWord: 'لا تقلق من الغد ولا تخف من التفاصيل؛ لأن الله موجود في الغد بالفعل قبل أن تصل إليه.',
    fatherName: 'قداسة البابا شنودة الثالث',
  ),
  HeartMoodItem(
    id: 'tired',
    label: 'تعبان / مضغوط',
    icon: Icons.nights_stay_outlined,
    accent: Color(0xFFE8A25B),
    verse: '«تَعَالَوْا إِلَيَّ يَا جَمِيعَ الْمُتْعَبِينَ وَالثَّقِيلِي الأَحْمَالِ، وَأَنَا أُرِيحُكُمْ» (متى ١١: ٢٨)',
    patristicWord: 'حين تعجز عن الكلمات الطويلة، يكفي أن تسند رأسك أمام الرب وتقول بهدوء: «يا رب أنا تعبان.. اسندني».',
    fatherName: 'الأب القمص بيشوي كامل',
  ),
  HeartMoodItem(
    id: 'longing',
    label: 'مشتاق لربنا',
    icon: Icons.local_fire_department_outlined,
    accent: Color(0xFFE07A8B),
    verse: '«كَمَا يَشْتَاقُ الإِيَّلُ إِلَى جَدَاوِلِ الْمِيَاهِ، هكَذَا تَشْتَاقُ نَفْسِي إِلَيْكَ يَا اللهُ» (مزمور ٤٢: ١)',
    patristicWord: 'هذا الاشتياق في قلبك هو صوت الروح القدس يناديك لتقترب أكثر.. لا تؤجل وقفة الخلوة اليوم.',
    fatherName: 'الأب متى المسكين',
  ),
];

HeartMoodItem? findHeartMoodById(String id) {
  for (final m in kSpiritualHeartMoods) {
    if (m.id == id) return m;
  }
  return null;
}

/// Animated Glowing Coptic Altar Sanctuary Lamp («قنديل صلاتك اليوم»).
/// Its flame and halo softly brighten as today's spiritual rule progresses from 0.0 -> 1.0!
class SanctuaryLampWidget extends StatefulWidget {
  final double brightness; // 0.0..1.0
  final double size;

  const SanctuaryLampWidget({
    super.key,
    required this.brightness,
    this.size = 64,
  });

  @override
  State<SanctuaryLampWidget> createState() => _SanctuaryLampWidgetState();
}

class _SanctuaryLampWidgetState extends State<SanctuaryLampWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flickerCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _flickerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _flickerCtrl,
      builder: (_, _) {
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(
            painter: _SanctuaryLampPainter(
              brightness: widget.brightness.clamp(0.0, 1.0),
              pulse: _flickerCtrl.value,
            ),
          ),
        );
      },
    );
  }
}

class _SanctuaryLampPainter extends CustomPainter {
  final double brightness;
  final double pulse;

  _SanctuaryLampPainter({required this.brightness, required this.pulse});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final glowStrength = 0.22 + (brightness * 0.68) + (pulse * 0.10);

    // 1. Warm Candlelight Halo
    final haloCenter = Offset(cx, size.height * 0.36);
    final haloRadius = size.width * (0.42 + brightness * 0.16 + pulse * 0.04);
    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFE59D).withValues(alpha: (0.55 * glowStrength).clamp(0.0, 0.75)),
          const Color(0xFFEAC774).withValues(alpha: (0.20 * glowStrength).clamp(0.0, 0.35)),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: haloCenter, radius: haloRadius));
    canvas.drawCircle(haloCenter, haloRadius, haloPaint);

    // 2. Hanging Brass Chains
    final brassPaint = Paint()
      ..color = const Color(0xFFEAC774).withValues(alpha: 0.78)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(cx, size.height * 0.06),
      Offset(cx - size.width * 0.16, size.height * 0.50),
      brassPaint,
    );
    canvas.drawLine(
      Offset(cx, size.height * 0.06),
      Offset(cx + size.width * 0.16, size.height * 0.50),
      brassPaint,
    );
    canvas.drawCircle(
      Offset(cx, size.height * 0.06),
      2.4,
      Paint()..color = const Color(0xFFF6DF9E),
    );

    // 3. Flame (grows & illuminates with daily progress!)
    final flameH = size.height * (0.14 + brightness * 0.10 + pulse * 0.025);
    final flameW = size.width * (0.075 + brightness * 0.035);
    final flameBaseY = size.height * 0.48;
    final flamePath = Path()
      ..moveTo(cx, flameBaseY - flameH)
      ..quadraticBezierTo(
        cx + flameW,
        flameBaseY - flameH * 0.35,
        cx,
        flameBaseY,
      )
      ..quadraticBezierTo(
        cx - flameW,
        flameBaseY - flameH * 0.35,
        cx,
        flameBaseY - flameH,
      )
      ..close();

    final flamePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFFFFFBF0),
          const Color(0xFFFFD875),
          const Color(0xFFE6943B).withValues(alpha: 0.85),
        ],
      ).createShader(Rect.fromLTWH(cx - flameW, flameBaseY - flameH, flameW * 2, flameH));
    canvas.drawPath(flamePath, flamePaint);

    // 4. Ornate Coptic Brass Lamp Bowl
    final bowlTop = size.height * 0.50;
    final bowlBottom = size.height * 0.76;
    final bowlPath = Path()
      ..moveTo(cx - size.width * 0.21, bowlTop)
      ..lineTo(cx + size.width * 0.21, bowlTop)
      ..quadraticBezierTo(
        cx + size.width * 0.17,
        bowlBottom,
        cx,
        bowlBottom + size.height * 0.04,
      )
      ..quadraticBezierTo(
        cx - size.width * 0.17,
        bowlBottom,
        cx - size.width * 0.21,
        bowlTop,
      )
      ..close();

    final bowlFill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0xFFF6DF9E),
          Color(0xFFD6A84C),
          Color(0xFF8C6625),
        ],
      ).createShader(Rect.fromLTWH(cx - size.width * 0.22, bowlTop, size.width * 0.44, bowlBottom - bowlTop));
    canvas.drawPath(bowlPath, bowlFill);

    // Tiny Cross Pendant under the lamp bowl
    final crossPaint = Paint()
      ..color = const Color(0xFFF3D891)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final crossTop = bowlBottom + size.height * 0.05;
    canvas.drawLine(Offset(cx, crossTop), Offset(cx, crossTop + size.height * 0.12), crossPaint);
    canvas.drawLine(
      Offset(cx - size.width * 0.06, crossTop + size.height * 0.045),
      Offset(cx + size.width * 0.06, crossTop + size.height * 0.045),
      crossPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _SanctuaryLampPainter old) =>
      old.brightness != brightness || old.pulse != pulse;
}

/// Serene Built-In Quiet Breathing & Jesus-Prayer Mini-Retreat Bottom Sheet.
/// Uses AnimationController (zero dangling Timers!) to guide peaceful 8-second Orthodox breaths.
class QuietJesusPrayerSheet extends StatefulWidget {
  final ValueChanged<int> onCompletedMinutes;

  const QuietJesusPrayerSheet({super.key, required this.onCompletedMinutes});

  static Future<void> show(
    BuildContext context, {
    required ValueChanged<int> onCompletedMinutes,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QuietJesusPrayerSheet(
        onCompletedMinutes: onCompletedMinutes,
      ),
    );
  }

  @override
  State<QuietJesusPrayerSheet> createState() => _QuietJesusPrayerSheetState();
}

class _QuietJesusPrayerSheetState extends State<QuietJesusPrayerSheet>
    with TickerProviderStateMixin {
  int _selectedMinutes = 2;
  bool _running = false;
  bool _finished = false;

  late final AnimationController _breathCtrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  );

  late AnimationController _sessionCtrl;

  @override
  void initState() {
    super.initState();
    _sessionCtrl = AnimationController(
      vsync: this,
      duration: Duration(minutes: _selectedMinutes),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          _breathCtrl.stop();
          HapticFeedback.heavyImpact();
          setState(() {
            _running = false;
            _finished = true;
          });
          widget.onCompletedMinutes(_selectedMinutes);
        }
      });
  }

  void _setMinutes(int mins) {
    if (_running) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedMinutes = mins;
      _finished = false;
      _sessionCtrl.duration = Duration(minutes: mins);
      _sessionCtrl.reset();
    });
  }

  void _toggleStartPause() {
    HapticFeedback.mediumImpact();
    if (_running) {
      _breathCtrl.stop();
      _sessionCtrl.stop();
      setState(() => _running = false);
    } else {
      if (_finished) {
        _sessionCtrl.reset();
        _finished = false;
      }
      _breathCtrl.repeat();
      _sessionCtrl.forward();
      setState(() => _running = true);
    }
  }

  @override
  void dispose() {
    _breathCtrl.dispose();
    _sessionCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 26),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: p.isDark
                  ? const [Color(0xFF16254A), Color(0xFF0B1328)]
                  : [p.surface, p.canvas],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: p.goldBorder, width: 1.2)),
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
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CopticCross(size: 16, color: p.gold),
                      const SizedBox(width: 8),
                      Text(
                        'خلوة هدوء وصلاة يسوع',
                        style: AppTypography.sacred(
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'اقفل عيونك وتنفّس بهدوء مع صلاة يسوع السهمية',
                    textAlign: TextAlign.center,
                    style: AppTypography.ui(fontSize: 12.5, color: p.inkSecondary),
                  ),
                  const SizedBox(height: 14),
                  // Duration selector chips
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [1, 2, 3, 5].map((m) {
                      final sel = _selectedMinutes == m;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          showCheckmark: false,
                          selected: sel,
                          selectedColor: p.gold,
                          backgroundColor: p.surfaceElevated,
                          side: BorderSide(color: sel ? p.gold : p.border),
                          label: Text(
                            '${toArabicDigits('$m')} ${m == 1 ? "دقيقة" : "دقايق"}',
                            style: AppTypography.ui(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: sel ? const Color(0xFF0A1224) : p.ink,
                            ),
                          ),
                          onSelected: (_) => _setMinutes(m),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 22),

                  // Breathing Luminous Halo Orb
                  AnimatedBuilder(
                    animation: Listenable.merge([_breathCtrl, _sessionCtrl]),
                    builder: (_, _) {
                      // 0..0.5 = Inhale (expand), 0.5..1.0 = Exhale (settle)
                      final t = _breathCtrl.value;
                      final isInhale = t < 0.5;
                      final phase = isInhale
                          ? Curves.easeInOutSine.transform(t * 2)
                          : Curves.easeInOutSine.transform((1.0 - t) * 2);
                      final orbScale = _running ? (0.86 + phase * 0.24) : 0.92;

                      final totalSecs = _selectedMinutes * 60;
                      final remSecs = ((1.0 - _sessionCtrl.value) * totalSecs)
                          .ceil()
                          .clamp(0, totalSecs);
                      final mm = (remSecs ~/ 60).toString();
                      final ss = (remSecs % 60).toString().padLeft(2, '0');

                      return Column(
                        children: [
                          SizedBox(
                            height: 158,
                            child: Center(
                              child: Transform.scale(
                                scale: orbScale,
                                child: Container(
                                  width: 132,
                                  height: 132,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [
                                        p.gold.withValues(alpha: _running ? 0.42 : 0.22),
                                        p.gold.withValues(alpha: 0.08),
                                      ],
                                    ),
                                    border: Border.all(
                                      color: p.gold.withValues(alpha: 0.72),
                                      width: 1.6,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: p.gold.withValues(alpha: _running ? 0.30 : 0.12),
                                        blurRadius: 28,
                                        spreadRadius: 2,
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        CopticCross(size: 20, color: p.gold),
                                        const SizedBox(height: 6),
                                        Text(
                                          _finished
                                              ? 'تمّت بسلام ✓'
                                              : toArabicDigits('$mm:$ss'),
                                          style: AppTypography.ui(
                                            fontSize: _finished ? 14 : 22,
                                            fontWeight: FontWeight.w700,
                                            color: p.ink,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 350),
                            child: Text(
                              _finished
                                  ? 'الرب يملأ قلبك بسلامه العجيب — تم تسجيل خلوتك في النوتة ☦'
                                  : (!_running
                                      ? '«يا ربي يسوع المسيح ابن الله الحي، ارحمني أنا الخاطئ»'
                                      : (isInhale
                                          ? 'شهيق هادئ.. «يا ربي يسوع المسيح ابن الله الحي»'
                                          : 'زفير بسلام.. «ارحمني أنا الخاطئ»')),
                              key: ValueKey('$_finished-$_running-$isInhale'),
                              textAlign: TextAlign.center,
                              style: AppTypography.sacred(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: p.gold,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _toggleStartPause,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            backgroundColor: p.gold,
                            foregroundColor: const Color(0xFF0A1224),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: Icon(
                            _running
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          label: Text(
                            _running
                                ? 'إيقاف مؤقت'
                                : (_finished ? 'خلوة تانية' : 'ابدأ الهدوء مع ربنا'),
                            style: AppTypography.ui(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      if (_running || _sessionCtrl.value > 0) ...[
                        const SizedBox(width: 10),
                        OutlinedButton(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            final elapsedMins = math.max(
                              1,
                              (_sessionCtrl.value * _selectedMinutes).round(),
                            );
                            widget.onCompletedMinutes(elapsedMins);
                            Navigator.pop(context);
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            side: BorderSide(color: p.goldBorder),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            'إنهاء وحفظ',
                            style: AppTypography.ui(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: p.gold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Private 100% On-Device 30-Day Pre-Confession Mirror Sheet («ملخص الشهر قبل الاعتراف»).
class PreConfessionMirrorSheet extends StatelessWidget {
  final SpiritualMonthlySummary summary;
  final VoidCallback onOpenConscienceExam;

  const PreConfessionMirrorSheet({
    super.key,
    required this.summary,
    required this.onOpenConscienceExam,
  });

  static Future<void> show(
    BuildContext context, {
    required SpiritualMonthlySummary summary,
    required VoidCallback onOpenConscienceExam,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PreConfessionMirrorSheet(
        summary: summary,
        onOpenConscienceExam: onOpenConscienceExam,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final moodObj = findHeartMoodById(summary.dominantMood);

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
          decoration: BoxDecoration(
            color: p.surface.withValues(alpha: p.isDark ? 0.96 : 0.99),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: p.goldBorder, width: 1.2)),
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
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: p.goldSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: p.goldBorder),
                        ),
                        child: Icon(Icons.auto_stories_rounded,
                            color: p.gold, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'مرآة آخر ٣٠ يوماً (خاص بك فقط)',
                              style: AppTypography.sacred(
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                                color: p.ink,
                              ),
                            ),
                            Text(
                              'ملخص هادئ ومحفّز يساعدك قبل الجلوس مع أب اعترافك — لا يُرفع لأي سحابة',
                              style: AppTypography.ui(
                                fontSize: 11.5,
                                color: p.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _statPill(
                        p: p,
                        icon: Icons.calendar_month_rounded,
                        value: toArabicDigits('${summary.activeDays} يوم'),
                        label: 'أيام وقفت فيها مع ربنا',
                      ),
                      _statPill(
                        p: p,
                        icon: Icons.auto_stories_rounded,
                        value: toArabicDigits('${summary.totalAgpeyaPrayers}'),
                        label: 'صلوات أجبية مسجّلة',
                      ),
                      _statPill(
                        p: p,
                        icon: Icons.menu_book_rounded,
                        value: toArabicDigits('${summary.totalBibleChapters}'),
                        label: 'أصحاحات كتاب مقدس',
                      ),
                      _statPill(
                        p: p,
                        icon: Icons.church_rounded,
                        value: toArabicDigits('${summary.communionDays}'),
                        label: 'مرات التناول المسجلة',
                      ),
                      _statPill(
                        p: p,
                        icon: Icons.edit_note_rounded,
                        value: toArabicDigits('${summary.reflectionsCount}'),
                        label: 'كلمات وتأملات لربنا',
                      ),
                      _statPill(
                        p: p,
                        icon: Icons.auto_awesome_rounded,
                        value: toArabicDigits('${summary.answeredPrayersCount}'),
                        label: 'استجابات شكر لله',
                      ),
                    ],
                  ),
                  if (moodObj != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: p.surfaceSubtle,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: moodObj.accent.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(moodObj.icon, color: moodObj.accent, size: 22),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'أكتر حالة قلب مرّت عليك الشهر ده: ${moodObj.label}',
                                  style: AppTypography.ui(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: p.ink,
                                  ),
                                ),
                                Text(
                                  'تقدر تشارك أبونا الإحساس ده عشان يسندك في صلاته.',
                                  style: AppTypography.ui(
                                    fontSize: 11.2,
                                    color: p.inkSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onOpenConscienceExam();
                    },
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                      backgroundColor: p.gold,
                      foregroundColor: const Color(0xFF0A1224),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.lock_outline_rounded, size: 19),
                    label: Text(
                      'افتح نوتة الاعتراف المشفّرة',
                      style: AppTypography.ui(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _statPill({
    required AppPalette p,
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Container(
      width: 152,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: p.gold),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.ui(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.ui(fontSize: 11, color: p.inkSecondary),
          ),
        ],
      ),
    );
  }
}
