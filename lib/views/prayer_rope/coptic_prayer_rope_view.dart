import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/speech_pronunciation_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../providers/spiritual_tracker_provider.dart';

class CopticPrayerRopeView extends StatefulWidget {
  const CopticPrayerRopeView({super.key});

  @override
  State<CopticPrayerRopeView> createState() => _CopticPrayerRopeViewState();
}

class _CopticPrayerRopeViewState extends State<CopticPrayerRopeView>
    with SingleTickerProviderStateMixin {
  static const String _kTodayIsoKey = 'prayer_rope_today_iso_v1';
  static const String _kTodayRoundsKey = 'prayer_rope_today_rounds_v1';
  static const String _kTodayMetaniasKey = 'prayer_rope_today_metanias_v1';
  static const String _kTotalRoundsKey = 'prayer_rope_total_rounds_v1';
  static const String _kTotalMetaniasKey = 'prayer_rope_total_metanias_v1';

  int _totalBeads = 41; // 41 (Coptic Kyrie Eleison count) or 33 (Years of Christ)
  int _currentBead = 0;
  int _todayRounds = 0;
  int _totalRounds = 0;
  int _todayMetanias = 0;
  int _totalMetanias = 0;
  int _selectedPrayerIdx = 0;
  bool _eyesClosedMode = false;

  late final AnimationController _pulseCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  static const List<Map<String, String>> _prayers = [
    {
      'title': 'صلاة يسوع (السهمية)',
      'coptic':
          'Ⲡⲁϭⲟⲓⲥ Ⲓⲏⲥⲟⲩⲥ Ⲡⲓⲭ̀ⲣⲓⲥⲧⲟⲥ Ⲡ̀ϣⲏⲣⲓ ⲙ̀Ⲫ̀ⲛⲟⲩϯ ⲉⲧⲟⲛϧ: ⲛⲁⲓ ⲛⲏⲓ ⲁ̀ⲛⲟⲕ ϧⲁ ⲡⲓⲣⲉϥⲉⲣⲛⲟⲃⲓ.',
      'arabized':
          'باشويس إيسوس بي إخريستوس إبشيري إم إفنوتي إت أونخ: ناي ني آنوك خا بي ريف إيرنوفي.',
      'arabic': 'يا ربي يسوع المسيح ابن الله الحي، ارحمني أنا الخاطئ.',
    },
    {
      'title': 'كيرياليسون (٤١ مرة)',
      'coptic': 'Ⲕⲩⲣⲓⲉ ⲉ̀ⲗⲉⲏ̀ⲥⲟⲛ (ⲙ̅ⲁ̅)',
      'arabized': 'كيرياليسون • يا رب ارحم',
      'arabic': 'يا رب ارحم (٤١ حبة على مثال الـ ٣٩ جلدة والحربة وإكليل الشوك).',
    },
    {
      'title': 'صلاة العشار التائب',
      'coptic': 'Ⲫ̀ⲛⲟⲩϯ ⲭⲱ ⲛⲏⲓ ⲉ̀ⲃⲟⲗ ⲁ̀ⲛⲟⲕ ϧⲁ ⲡⲓⲣⲉϥⲉⲣⲛⲟⲃⲓ.',
      'arabized': 'إفنوتي كو ني إيفول آنوك خا بي ريف إيرنوفي.',
      'arabic': 'اللهم ارحمني أنا الخاطئ، اللهم اغفر لي كثرة آثامي.',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  String _todayIso() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _loadStats() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedDate = prefs.getString(_kTodayIsoKey) ?? '';
      final today = _todayIso();
      final sameDay = savedDate == today;
      if (!mounted) return;
      setState(() {
        _todayRounds = sameDay ? (prefs.getInt(_kTodayRoundsKey) ?? 0) : 0;
        _todayMetanias = sameDay ? (prefs.getInt(_kTodayMetaniasKey) ?? 0) : 0;
        _totalRounds = prefs.getInt(_kTotalRoundsKey) ?? 0;
        _totalMetanias = prefs.getInt(_kTotalMetaniasKey) ?? 0;
      });
    } catch (_) {}
  }

  Future<void> _saveStats() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kTodayIsoKey, _todayIso());
      await prefs.setInt(_kTodayRoundsKey, _todayRounds);
      await prefs.setInt(_kTodayMetaniasKey, _todayMetanias);
      await prefs.setInt(_kTotalRoundsKey, _totalRounds);
      await prefs.setInt(_kTotalMetaniasKey, _totalMetanias);
    } catch (_) {}
  }

  @override
  void dispose() {
    SpeechPronunciationService().stop();
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _celebrateRoundComplete() async {
    HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 110));
    HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 110));
    HapticFeedback.heavyImpact();
  }

  void _advanceBead() {
    final nextBead = _currentBead + 1;
    if (nextBead >= _totalBeads) {
      setState(() {
        _currentBead = 0;
        _todayRounds++;
        _totalRounds++;
      });
      _saveStats();
      _celebrateRoundComplete();
      try {
        context.read<SpiritualTrackerProvider>().addPersonalPrayerMinutes(2);
      } catch (_) {}
      if (mounted && !_eyesClosedMode) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
            content: Text(
              'أتممت دورة $_totalBeads صلاة — الرب يقبل صلاتك ☦',
              style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        );
      }
    } else {
      if (nextBead % 10 == 0) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.lightImpact();
      }
      setState(() => _currentBead = nextBead);
    }
  }

  void _recordMetania() {
    HapticFeedback.mediumImpact();
    setState(() {
      _todayMetanias++;
      _totalMetanias++;
    });
    _saveStats();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final prayer = _prayers[_selectedPrayerIdx];

    // Eyes-closed contemplative full-canvas counting mode (dark calm surface + tactile pulses)
    if (_eyesClosedMode) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _advanceBead,
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setState(() => _eyesClosedMode = false);
                        },
                        icon: Icon(Icons.visibility_rounded,
                            size: 18, color: p.gold.withValues(alpha: 0.8)),
                        label: Text(
                          'رجوع للوضع العادي',
                          style: GoogleFonts.cairo(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: p.gold.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                      Text(
                        'دورات اليوم: $_todayRounds • مطانيات: $_todayMetanias',
                        style: GoogleFonts.cairo(
                          fontSize: 11.5,
                          color: Colors.white38,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CopticCross(size: 52, color: p.gold.withValues(alpha: 0.45)),
                        const SizedBox(height: 22),
                        Text(
                          '${_currentBead + 1} / $_totalBeads',
                          style: GoogleFonts.roboto(
                            fontSize: 52,
                            fontWeight: FontWeight.w300,
                            color: p.gold.withValues(alpha: 0.65),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: Text(
                            prayer['arabic']!,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.amiri(
                              fontSize: 21,
                              color: Colors.white54,
                              height: 1.6,
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          'وضع العين المغمضة — المس أي مكان في الشاشة للتسبيح\nنبضة خفيفة لكل صلاة، وثلاث نبضات قوية عند تمام $_totalBeads',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(
                            fontSize: 11.5,
                            color: Colors.white30,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: p.canvas,
      body: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: Opacity(
              opacity: p.isDark ? 0.14 : 0.08,
              child: Image.asset(
                'assets/images/banner_jesus_prayer_rope.jpg',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
          SafeArea(
            child: Column(
          children: [
            // Top Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(
                children: [
                  // Toggle 41 vs 33 beads
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _totalBeads = _totalBeads == 41 ? 33 : 41;
                        _currentBead = 0;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: p.surfaceElevated,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: p.goldBorder),
                      ),
                      child: Text(
                        '$_totalBeads حبة',
                        style: GoogleFonts.cairo(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: p.accent,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Eyes-closed contemplative mode button
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      setState(() => _eyesClosedMode = true);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: p.goldSoft,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: p.goldBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.visibility_off_rounded, size: 14, color: p.gold),
                          const SizedBox(width: 4),
                          Text(
                            'العين المغمضة',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'صلاة يسوع',
                    style: GoogleFonts.amiri(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(width: 8),
                  LuxeCircleButton(
                    icon: Icons.chevron_right_rounded,
                    onTap: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Persistent Daily & Total Spiritual Stats Ribbon
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 2, 18, 6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _statPill(p, 'دورات اليوم', '$_todayRounds'),
                    Container(width: 1, height: 18, color: p.border),
                    _statPill(p, 'مطانيات اليوم', '$_todayMetanias'),
                    Container(width: 1, height: 18, color: p.border),
                    _statPill(p, 'الإجمالي', '$_totalRounds دورة • $_totalMetanias م'),
                  ],
                ),
              ),
            ),

            // Prayer Type Selector Chips
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                itemCount: _prayers.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final sel = idx == _selectedPrayerIdx;
                  return ChoiceChip(
                    label: Text(
                      _prayers[idx]['title']!,
                      style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: sel ? p.onAccent : p.ink,
                      ),
                    ),
                    selected: sel,
                    selectedColor: p.accent,
                    backgroundColor: p.surfaceElevated,
                    side: BorderSide(
                      color: sel ? p.accent : p.border,
                    ),
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedPrayerIdx = idx);
                    },
                  );
                },
              ),
            ),

            // Interactive Circular 33/41-Bead Coptic Prayer Rope
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _advanceBead,
                child: Center(
                  child: AnimatedBuilder(
                    animation: _pulseCtrl,
                    builder: (_, _) {
                      return SizedBox(
                        width: 280,
                        height: 280,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CustomPaint(
                              size: const Size(280, 280),
                              painter: _PrayerRopePainter(
                                totalBeads: _totalBeads,
                                currentBead: _currentBead,
                                phase: _pulseCtrl.value,
                                palette: p,
                              ),
                            ),
                            // Center Counter & Coptic Cross
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CopticCross(
                                  size: 42,
                                  color: p.gold,
                                  glow: p.isDark ? 0.7 : 0.2,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${_currentBead + 1} / $_totalBeads',
                                  style: GoogleFonts.roboto(
                                    fontSize: 27,
                                    fontWeight: FontWeight.bold,
                                    color: p.ink,
                                  ),
                                ),
                                Text(
                                  'اضغط في أي مكان للتسبيح',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11.5,
                                    color: p.inkMuted,
                                  ),
                                ),
                                if (_todayRounds > 0) ...[
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.goldSoft,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: p.goldBorder),
                                    ),
                                    child: Text(
                                      'أكملت $_todayRounds دورة اليوم ☦',
                                      style: GoogleFonts.cairo(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: p.accent,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            // Trilingual Jesus Prayer Card (adapts to Dark & Light Parchment!)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 18),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.surfaceElevated,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: p.goldBorder),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: p.isDark ? 0.42 : 0.08),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: Column(
                children: [
                  Text(
                    prayer['coptic']!,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontFamily: 'Coptic',
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: p.gold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    prayer['arabized']!,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: p.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    prayer['arabic']!,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.amiri(
                      fontSize: 17.5,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SpeechPlayStopButton(
                    textToSpeak: '${prayer['arabized']}. ${prayer['arabic']}',
                    label: prayer['title']!,
                    playText: 'استمع لنطق الصلاة السهمية',
                    stopText: 'إيقاف الصوت',
                    compact: true,
                  ),
                ],
              ),
            ).animate(key: ValueKey(_selectedPrayerIdx)).fadeIn(duration: 260.ms),

            const SizedBox(height: 10),

            // Bottom Row: Metanias Counter + Reset Current Bead
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
              child: Row(
                children: [
                  Expanded(
                    child: PressScale(
                      onTap: _recordMetania,
                      child: Container(
                        height: 50,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: p.accent,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: p.accent.withValues(alpha: 0.28),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.self_improvement_rounded,
                                color: p.onAccent, size: 22),
                            const SizedBox(width: 8),
                            Text(
                              'تسجيل مطانية ($_todayMetanias)',
                              style: GoogleFonts.cairo(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: p.onAccent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  LuxeCircleButton(
                    icon: Icons.refresh_rounded,
                    size: 48,
                    tooltip: 'تصفير الدورة الحالية',
                    onTap: () {
                      HapticFeedback.lightImpact();
                      setState(() => _currentBead = 0);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
          ),
        ],
      ),
    );
  }

  Widget _statPill(AppPalette p, String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: GoogleFonts.cairo(fontSize: 10, color: p.inkMuted),
        ),
        Text(
          value,
          style: GoogleFonts.cairo(
            fontSize: 11.5,
            fontWeight: FontWeight.bold,
            color: p.accent,
          ),
        ),
      ],
    );
  }
}

class _PrayerRopePainter extends CustomPainter {
  final int totalBeads;
  final int currentBead;
  final double phase;
  final AppPalette palette;

  _PrayerRopePainter({
    required this.totalBeads,
    required this.currentBead,
    required this.phase,
    required this.palette,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width * 0.42;

    // Subtle knotted cord circle
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = palette.gold.withValues(alpha: 0.28),
    );

    for (int i = 0; i < totalBeads; i++) {
      // Start from bottom (pi/2) where the Coptic cross tassel hangs
      final angle = (math.pi / 2) + (i / totalBeads) * 2 * math.pi;
      final pos = center + Offset(math.cos(angle), math.sin(angle)) * radius;

      final isPassed = i <= currentBead;
      final isCurrent = i == currentBead;
      final isDividerBead = i > 0 && i % 10 == 0;

      final beadRadius = isCurrent ? 8.5 : (isDividerBead ? 6.5 : 5.0);

      if (isCurrent) {
        final glowR = 14.0 + 4.0 * math.sin(phase * 2 * math.pi);
        canvas.drawCircle(
          pos,
          glowR,
          Paint()
            ..color = palette.gold.withValues(alpha: 0.45)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        );
      }

      final unpassedColors = palette.isDark
          ? const [Color(0xFF3A3630), Color(0xFF1B1916)]
          : const [Color(0xFFD6CBB8), Color(0xFFB3A58F)];

      final beadPaint = Paint()
        ..shader = RadialGradient(
          colors: isPassed
              ? [const Color(0xFFFFF2D6), palette.gold, palette.accent]
              : unpassedColors,
        ).createShader(Rect.fromCircle(center: pos, radius: beadRadius));

      canvas.drawCircle(pos, beadRadius, beadPaint);
      canvas.drawCircle(
        pos,
        beadRadius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = isPassed
              ? palette.gold
              : palette.border,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PrayerRopePainter old) =>
      old.currentBead != currentBead ||
      old.totalBeads != totalBeads ||
      old.phase != phase ||
      old.palette.isDark != palette.isDark;
}
