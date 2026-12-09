import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';

/// «سبحة صلاة يسوع التفاعلية» (Interactive Coptic Prayer Rope / Chotki)
/// - Tactile circular beaded prayer rope with haptic feedback on every knot
/// - Targets: 33, 50, 100, or 300 knots + lifetime & today counter
/// - Optional gentle sleep timer (10 / 20 / 30 min) for peaceful bedtime prayer
class JesusPrayerRopeView extends StatefulWidget {
  const JesusPrayerRopeView({super.key});

  @override
  State<JesusPrayerRopeView> createState() => _JesusPrayerRopeViewState();
}

class _JesusPrayerRopeViewState extends State<JesusPrayerRopeView> {
  static const String _kTotalKey = 'jesus_prayer_lifetime_v1';
  static const String _kTodayCountKey = 'jesus_prayer_today_count_v1';
  static const String _kTodayDateKey = 'jesus_prayer_today_date_v1';

  int _target = 33;
  int _sessionCount = 0;
  int _todayCount = 0;
  int _lifetimeCount = 0;
  int _selectedPhraseIdx = 0;
  int? _sleepMinutesLeft;
  Timer? _sleepTimer;

  static const List<String> _phrases = [
    'يا ربي يسوع المسيح ابن الله الحي، ارحمني أنا الخاطئ',
    'يا ربي يسوع المسيح، أعنّي وخلّصني',
    'كيرياليسون — يا رب ارحم',
    'أشكرك يا ربي يسوع على كل حال ومن أجل كل حال',
  ];

  String get _todayIso {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  @override
  void initState() {
    super.initState();
    _loadCounts();
  }

  Future<void> _loadCounts() async {
    final prefs = await SharedPreferences.getInstance();
    final savedDate = prefs.getString(_kTodayDateKey) ?? '';
    final today = savedDate == _todayIso ? (prefs.getInt(_kTodayCountKey) ?? 0) : 0;
    final total = prefs.getInt(_kTotalKey) ?? 0;
    if (mounted) {
      setState(() {
        _todayCount = today;
        _lifetimeCount = total;
      });
    }
  }

  Future<void> _onBeadTap() async {
    final nextSession = _sessionCount + 1;
    final isMilestone = nextSession % _target == 0;
    if (isMilestone) {
      HapticFeedback.heavyImpact();
    } else if (nextSession % 10 == 0) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.lightImpact();
    }

    setState(() {
      _sessionCount = nextSession;
      _todayCount++;
      _lifetimeCount++;
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTodayDateKey, _todayIso);
    await prefs.setInt(_kTodayCountKey, _todayCount);
    await prefs.setInt(_kTotalKey, _lifetimeCount);

    if (isMilestone && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          content: Text(
            'أتممت دورة $_target عُقدة بصلاة يسوع! ربنا يقبل صلاتك ☦️',
            style: GoogleFonts.cairo(fontSize: 12),
          ),
        ),
      );
    }
  }

  void _setSleepTimer(int? mins) {
    _sleepTimer?.cancel();
    if (mins == null) {
      setState(() => _sleepMinutesLeft = null);
      return;
    }
    setState(() => _sleepMinutesLeft = mins);
    _sleepTimer = Timer.periodic(const Duration(minutes: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if ((_sleepMinutesLeft ?? 1) <= 1) {
        t.cancel();
        HapticFeedback.mediumImpact();
        setState(() => _sleepMinutesLeft = null);
        if (Navigator.canPop(context)) Navigator.pop(context);
      } else {
        setState(() => _sleepMinutesLeft = (_sleepMinutesLeft ?? 1) - 1);
      }
    });
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final inCycle = _sessionCount % _target;
    final completedCycles = _sessionCount ~/ _target;

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        title: Text(
          'صلاة يسوع السهمية',
          style: GoogleFonts.amiri(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: p.ink,
          ),
        ),
        actions: [
          PopupMenuButton<int?>(
            tooltip: 'مؤقت النوم الهادئ',
            icon: Icon(
              _sleepMinutesLeft != null
                  ? Icons.bedtime_rounded
                  : Icons.bedtime_outlined,
              color: _sleepMinutesLeft != null ? p.gold : p.inkMuted,
            ),
            onSelected: _setSleepTimer,
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 10,
                child: Text('مؤقت نوم: ١٠ دقائق', style: GoogleFonts.cairo(fontSize: 12)),
              ),
              PopupMenuItem(
                value: 20,
                child: Text('مؤقت نوم: ٢٠ دقيقة', style: GoogleFonts.cairo(fontSize: 12)),
              ),
              PopupMenuItem(
                value: 30,
                child: Text('مؤقت نوم: ٣٠ دقيقة', style: GoogleFonts.cairo(fontSize: 12)),
              ),
              if (_sleepMinutesLeft != null)
                PopupMenuItem(
                  value: null,
                  child: Text('إيقاف مؤقت النوم', style: GoogleFonts.cairo(fontSize: 12)),
                ),
            ],
          ),
          IconButton(
            tooltip: 'تصفير العداد الحالي',
            icon: Icon(Icons.refresh_rounded, color: p.inkMuted),
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _sessionCount = 0);
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
        child: Column(
          children: [
            // Target selector (33 | 50 | 100 | 300)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final t in const [33, 50, 100, 300])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      showCheckmark: false,
                      selected: _target == t,
                      selectedColor: p.accent,
                      backgroundColor: p.surface,
                      side: BorderSide(color: _target == t ? p.accent : p.border),
                      label: Text(
                        '$t عُقدة',
                        style: GoogleFonts.cairo(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: _target == t ? p.onAccent : p.ink,
                        ),
                      ),
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() => _target = t);
                      },
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 12),

            // Tap phrase to cycle between 4 canonical short prayers
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _selectedPhraseIdx = (_selectedPhraseIdx + 1) % _phrases.length);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: p.goldSoft,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.goldBorder),
                ),
                child: Column(
                  children: [
                    Text(
                      '«${_phrases[_selectedPhraseIdx]}»',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.amiri(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        height: 1.6,
                        color: p.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'اضغط على النص لتبديل الصلاة السهمية',
                      style: GoogleFonts.cairo(fontSize: 10, color: p.inkMuted),
                    ),
                  ],
                ),
              ),
            ),

            if (_sleepMinutesLeft != null) ...[
              const SizedBox(height: 8),
              Text(
                'مؤقت النوم الهادئ: متبقي $_sleepMinutesLeft دقيقة 🌙',
                style: GoogleFonts.cairo(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: p.gold,
                ),
              ),
            ],

            // Interactive Circular Prayer Rope
            Expanded(
              child: Center(
                child: GestureDetector(
                  onTap: _onBeadTap,
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    width: 270,
                    height: 270,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CustomPaint(
                          size: const Size(270, 270),
                          painter: _PrayerRopePainter(
                            beadCount: math.min(_target, 33),
                            filledCount: ((inCycle / _target) * math.min(_target, 33)).round(),
                            goldColor: p.gold,
                            mutedColor: p.border,
                            accentColor: p.accent,
                          ),
                        ),
                        Container(
                          width: 158,
                          height: 158,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: p.surface,
                            border: Border.all(color: p.goldBorder, width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                color: p.gold.withValues(alpha: 0.14),
                                blurRadius: 20,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CopticCross(size: 22, color: p.gold),
                              const SizedBox(height: 6),
                              Text(
                                '$inCycle / $_target',
                                style: GoogleFonts.cairo(
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                  color: p.ink,
                                ),
                              ),
                              Text(
                                'اضغط للتسبيح',
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  color: p.inkMuted,
                                ),
                              ),
                              if (completedCycles > 0)
                                Text(
                                  '$completedCycles دورة مكتملة',
                                  style: GoogleFonts.cairo(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    color: p.gold,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Bottom Stats Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          '$_todayCount',
                          style: GoogleFonts.cairo(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: p.gold,
                          ),
                        ),
                        Text('صلوات اليوم', style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted)),
                      ],
                    ),
                  ),
                  Container(width: 1, height: 30, color: p.border),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          '$_lifetimeCount',
                          style: GoogleFonts.cairo(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: p.accent,
                          ),
                        ),
                        Text('الإجمالي', style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrayerRopePainter extends CustomPainter {
  final int beadCount;
  final int filledCount;
  final Color goldColor;
  final Color mutedColor;
  final Color accentColor;

  _PrayerRopePainter({
    required this.beadCount,
    required this.filledCount,
    required this.goldColor,
    required this.mutedColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 18;

    // Subtle rope ring
    final cordPaint = Paint()
      ..color = mutedColor.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    canvas.drawCircle(center, radius, cordPaint);

    for (int i = 0; i < beadCount; i++) {
      final angle = -math.pi / 2 + (2 * math.pi * i / beadCount);
      final pos = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      final isFilled = i < filledCount;
      final isMajor = i % 11 == 0;
      final beadPaint = Paint()
        ..color = isFilled ? goldColor : (isMajor ? accentColor.withValues(alpha: 0.5) : mutedColor);
      canvas.drawCircle(pos, isMajor ? 7.5 : 5.2, beadPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PrayerRopePainter old) =>
      old.filledCount != filledCount || old.beadCount != beadCount;
}
