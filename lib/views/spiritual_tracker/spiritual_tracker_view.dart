import 'dart:async';
import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/services/security_guard_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../providers/spiritual_tracker_provider.dart';
import '../liturgical/agpeya_view.dart';
import '../prayer_rope/coptic_prayer_rope_view.dart';

class SpiritualTrackerView extends StatefulWidget {
  const SpiritualTrackerView({super.key});

  @override
  State<SpiritualTrackerView> createState() => _SpiritualTrackerViewState();
}

class _SpiritualTrackerViewState extends State<SpiritualTrackerView>
    with SingleTickerProviderStateMixin {
  static const List<String> _arabicWeekdays = [
    'إثنين',
    'ثلاثاء',
    'أربعاء',
    'خميس',
    'جمعة',
    'سبت',
    'أحد',
  ];

  static const List<({String id, String label})> _agpeyaHours = [
    (id: 'prime', label: 'باكر'),
    (id: 'terce', label: 'الثالثة'),
    (id: 'sext', label: 'السادسة'),
    (id: 'none', label: 'التاسعة'),
    (id: 'vespers', label: 'الغروب'),
    (id: 'compline', label: 'النوم'),
    (id: 'midnight', label: 'نصف الليل'),
  ];

  static const List<String> _gratitudePrompts = [
    'أشكرك يا رب النهاردة على...',
    'بسلّمك في صلاتي النهاردة...',
    'نفسي أصلّي لأجل...',
  ];

  final TextEditingController _reflectionCtrl = TextEditingController();
  late final AnimationController _haloCtrl;
  Timer? _savedBannerTimer;
  int _encouragementOffset = 0;
  bool _reflectionInitialized = false;
  bool _noteJustSaved = false;

  @override
  void initState() {
    super.initState();
    SecurityGuardService().setSecureScreen(true);
    _haloCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat();
  }

  @override
  void dispose() {
    _savedBannerTimer?.cancel();
    _haloCtrl.dispose();
    _reflectionCtrl.dispose();
    SecurityGuardService().setSecureScreen(false);
    super.dispose();
  }

  String get _friendlyFirstName {
    final storage = StorageService();
    if (!storage.hasCustomUserName()) return '';
    final raw = storage.getUserName().trim();
    if (raw.isEmpty || raw == 'ضيف أرثوذكسيا' || raw == 'صديق أرثوذكسيا') {
      return '';
    }
    return raw.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final firstName = _friendlyFirstName;

    return Consumer<SpiritualTrackerProvider>(
      builder: (context, trackerProv, _) {
        final today = trackerProv.todayLog;
        if (!_reflectionInitialized) {
          _reflectionCtrl.text = today.reflectionNote;
          _reflectionInitialized = true;
        }
        final weekLogs = trackerProv.last7DaysLogs;
        final streak = trackerProv.activeStreakDays;
        final progress = trackerProv.todayProgressScore;
        final dailyMsg = trackerProv.getDailyEncouragement(
          offset: _encouragementOffset,
        );
        final pastNotes = trackerProv.recentReflections
            .where((l) => l.date != today.date)
            .toList();

        double maxActivity = 6.0;
        for (final l in weekLogs) {
          final score = (l.bibleChaptersRead + l.agpeyaHoursCompleted).toDouble();
          if (score > maxActivity) maxActivity = score + 1;
        }
        final hasAnyWeekData = weekLogs.any(
          (l) => l.bibleChaptersRead > 0 || l.agpeyaHoursCompleted > 0,
        );

        return Scaffold(
          backgroundColor: p.background,
          appBar: AppBar(
            backgroundColor: p.background,
            elevation: 0,
            title: Text(
              'نوتتي الروحية',
              style: GoogleFonts.amiri(
                fontWeight: FontWeight.w700,
                fontSize: 23,
                color: p.ink,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'صلي الأجبية',
                icon: Icon(Icons.auto_stories_rounded, color: p.accent, size: 22),
                onPressed: () => Navigator.push(
                  context,
                  luxeRoute(const AgpeyaView()),
                ),
              ),
              IconButton(
                tooltip: 'صلاة يسوع والمطانيات',
                icon: Icon(Icons.self_improvement_rounded, color: p.accent, size: 22),
                onPressed: () => Navigator.push(
                  context,
                  luxeRoute(const CopticPrayerRopeView()),
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 34),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Living Daily Personal Encouragement Card with Gentle Floating Christ Medallion
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: p.isDark
                          ? [const Color(0xFF281D13), const Color(0xFF19130D)]
                          : [const Color(0xFFFFFBF2), const Color(0xFFF6ECDA)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: p.goldBorder, width: 1.2),
                    boxShadow: [
                      BoxShadow(
                        color: p.shadow.withValues(alpha: 0.16),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          AnimatedBuilder(
                            animation: _haloCtrl,
                            builder: (_, child) {
                              final dy = math.sin(_haloCtrl.value * 2 * math.pi) * 2.5;
                              return Transform.translate(
                                offset: Offset(0, dy),
                                child: child,
                              );
                            },
                            child: Container(
                              width: 48,
                              height: 48,
                              padding: const EdgeInsets.all(2.2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFF5D88E), Color(0xFFA97F2E)],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: p.gold.withValues(alpha: 0.35),
                                    blurRadius: 10,
                                  ),
                                ],
                              ),
                              child: ClipOval(
                                child: Image.asset(
                                  'assets/images/christ_good_shepherd.jpg',
                                  fit: BoxFit.cover,
                                  alignment: Alignment.topCenter,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  firstName.isNotEmpty
                                      ? 'رسالة تشجيع ليك النهاردة يا $firstName ✨'
                                      : 'رسالة تشجيع لقلبك النهاردة ✨',
                                  style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: p.accent,
                                  ),
                                ),
                                Text(
                                  dailyMsg.title,
                                  style: GoogleFonts.amiri(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: p.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'رسالة تشجيع تانية',
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() => _encouragementOffset++);
                            },
                            icon: Icon(Icons.refresh_rounded, color: p.accent, size: 21),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        dailyMsg.body,
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          color: p.ink,
                          height: 1.65,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          color: p.surface.withValues(alpha: p.isDark ? 0.55 : 0.8),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: p.border),
                        ),
                        child: Column(
                          children: [
                            Text(
                              dailyMsg.verse,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.amiri(
                                fontSize: 16.5,
                                fontWeight: FontWeight.bold,
                                color: p.ink,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              dailyMsg.reference,
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: p.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Peaceful Daily Rhythm Bar & Streak
                      Row(
                        children: [
                          Icon(Icons.local_fire_department_rounded,
                              size: 16, color: p.gold),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              streak > 0
                                  ? 'أيام مواظبتك الهادئة: $streak ${streak == 1 ? "يوم" : "أيام"}'
                                  : 'ابدأ أول خطوة بسيطة النهاردة بسلام',
                              style: GoogleFonts.cairo(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: p.inkSecondary,
                              ),
                            ),
                          ),
                          Text(
                            '${(progress * 100).round()}٪',
                            style: GoogleFonts.cairo(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: p.accent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 7,
                          backgroundColor: p.border,
                          valueColor: AlwaysStoppedAnimation<Color>(p.accent),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // 2. Interactive Agpeya Hours Checklist
                Row(
                  children: [
                    Icon(Icons.access_time_filled_rounded, size: 17, color: p.crimson),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'صلوات الأجبية اليوم (${today.agpeyaHoursCompleted} / ٧)',
                        style: GoogleFonts.cairo(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: p.ink,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        luxeRoute(const AgpeyaView()),
                      ),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      child: Text(
                        'افتح الأجبية ←',
                        style: GoogleFonts.cairo(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: p.accent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _agpeyaHours.map((h) {
                    final done = today.completedAgpeyaHourIds.contains(h.id);
                    return FilterChip(
                      selected: done,
                      showCheckmark: true,
                      checkmarkColor: p.onAccent,
                      selectedColor: p.accent,
                      backgroundColor: p.surfaceElevated,
                      side: BorderSide(color: done ? p.accent : p.border),
                      label: Text(
                        h.label,
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: done ? p.onAccent : p.ink,
                        ),
                      ),
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        trackerProv.toggleAgpeyaHour(h.id);
                      },
                    );
                  }).toList(),
                ),

                const SizedBox(height: 20),

                // 3. Daily Spiritual Habits Counters (with both + and - undo controls!)
                Text(
                  'أعمال اليوم الروحية',
                  style: GoogleFonts.cairo(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: p.accent,
                  ),
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: _buildCounterTile(
                        p: p,
                        title: 'أصحاحات الإنجيل',
                        count: '${today.bibleChaptersRead}',
                        unit: 'أصحاح',
                        icon: Icons.menu_book_rounded,
                        accentColor: p.accent,
                        onIncrement: () {
                          HapticFeedback.lightImpact();
                          trackerProv.incrementBibleChapters();
                        },
                        onDecrement: today.bibleChaptersRead > 0
                            ? () {
                                HapticFeedback.selectionClick();
                                trackerProv.decrementBibleChapters();
                              }
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildCounterTile(
                        p: p,
                        title: 'الصلاة السرية',
                        count: '${today.personalPrayerMinutes}',
                        unit: 'دقيقة',
                        icon: Icons.self_improvement_rounded,
                        accentColor: p.crimson,
                        onIncrement: () {
                          HapticFeedback.lightImpact();
                          trackerProv.addPersonalPrayerMinutes(5);
                        },
                        onDecrement: today.personalPrayerMinutes >= 5
                            ? () {
                                HapticFeedback.selectionClick();
                                trackerProv.addPersonalPrayerMinutes(-5);
                              }
                            : null,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: _buildCounterTile(
                        p: p,
                        title: 'صلاة يسوع / مطانيات',
                        count: '${today.metanoiasCount}',
                        unit: 'مرة',
                        icon: Icons.grain_rounded,
                        accentColor: p.gold,
                        onIncrement: () {
                          HapticFeedback.lightImpact();
                          trackerProv.addMetanoias(5);
                        },
                        onDecrement: today.metanoiasCount >= 5
                            ? () {
                                HapticFeedback.selectionClick();
                                trackerProv.addMetanoias(-5);
                              }
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: p.surfaceElevated,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: p.border),
                        ),
                        child: Column(
                          children: [
                            _checkRow(
                              p: p,
                              label: 'التناول المقدس',
                              checked: today.tookCommunion,
                              color: p.accent,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                trackerProv.toggleCommunion();
                              },
                            ),
                            Divider(color: p.border, height: 12),
                            _checkRow(
                              p: p,
                              label: 'أعمال المحبة',
                              checked: today.actsOfCharity,
                              color: p.success,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                trackerProv.toggleCharity();
                              },
                            ),
                            Divider(color: p.border, height: 12),
                            _checkRow(
                              p: p,
                              label: 'الصوم / الضبط',
                              checked: today.keptFasting,
                              color: p.crimson,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                trackerProv.toggleFasting();
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 22),

                // 4. Encrypted Daily Reflection & Gratitude Journal («كلمة لربنا / شكر النهاردة 🔒»)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: p.surfaceElevated,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.goldBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.edit_note_rounded, color: p.accent, size: 22),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              'كلمة لربنا وشكر النهاردة',
                              style: GoogleFonts.cairo(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: p.ink,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: p.goldSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.lock_rounded, size: 11, color: p.accent),
                                const SizedBox(width: 3),
                                Text(
                                  'مشفّرة محلياً',
                                  style: GoogleFonts.cairo(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: p.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'اكتب شكر النهاردة أو تأمل بسيط أو طلبة قلبك — محفوظة بتشفير AES-256 على موبايلك فقط.',
                        style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkMuted),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _gratitudePrompts
                            .map(
                              (prompt) => ActionChip(
                                backgroundColor: p.surfaceSubtle,
                                side: BorderSide(color: p.border),
                                label: Text(
                                  prompt,
                                  style: GoogleFonts.cairo(
                                    fontSize: 10.5,
                                    color: p.inkSecondary,
                                  ),
                                ),
                                onPressed: () {
                                  final cur = _reflectionCtrl.text.trim();
                                  _reflectionCtrl.text =
                                      cur.isEmpty ? '$prompt ' : '$cur\n$prompt ';
                                  _reflectionCtrl.selection =
                                      TextSelection.collapsed(
                                    offset: _reflectionCtrl.text.length,
                                  );
                                },
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _reflectionCtrl,
                        maxLines: 3,
                        style: GoogleFonts.cairo(
                          fontSize: 13.5,
                          color: p.ink,
                          height: 1.55,
                        ),
                        decoration: InputDecoration(
                          hintText: 'اكتب كلمتك لربنا هنا...',
                          hintStyle: GoogleFonts.cairo(
                            fontSize: 12.5,
                            color: p.inkMuted,
                          ),
                          filled: true,
                          fillColor: p.surfaceSubtle,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: p.border),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _noteJustSaved
                                ? Text(
                                    'تم الحفظ بأمان على جهازك ✓',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.cairo(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: p.sage,
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              FocusScope.of(context).unfocus();
                              trackerProv.updateTodayReflectionNote(
                                _reflectionCtrl.text,
                              );
                              setState(() => _noteJustSaved = true);
                              _savedBannerTimer?.cancel();
                              _savedBannerTimer = Timer(const Duration(seconds: 3), () {
                                if (mounted) {
                                  setState(() => _noteJustSaved = false);
                                }
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 9,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(Icons.save_outlined, size: 17),
                            label: Text(
                              'حفظ في نوتتي',
                              style: GoogleFonts.cairo(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                if (pastNotes.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text(
                    'ذكرياتي الروحية السابقة',
                    style: GoogleFonts.cairo(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: p.accent,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...pastNotes.take(4).map(
                        (entry) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: p.surfaceSubtle,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: p.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.date,
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: p.accent,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                entry.reflectionNote,
                                style: GoogleFonts.cairo(
                                  fontSize: 12.5,
                                  color: p.ink,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                ],

                const SizedBox(height: 22),

                // 5. REAL Weekly Growth Chart (100% bound to user's actual logs)
                Text(
                  'سجل آخر ٧ أيام الفعلي',
                  style: GoogleFonts.cairo(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: p.accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hasAnyWeekData
                      ? 'مجموع الأصحاحات وصلوات الأجبية المسجلة يومياً'
                      : 'ابدأ بتسجيل أول أصحاح أو صلاة أجبية اليوم ليظهر تقدمك الحقيقي هنا',
                  style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkMuted),
                ),
                const SizedBox(height: 12),

                Container(
                  height: 195,
                  padding: const EdgeInsets.fromLTRB(14, 20, 14, 10),
                  decoration: BoxDecoration(
                    color: p.surfaceElevated,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.border),
                  ),
                  child: BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: maxActivity,
                      barTouchData: BarTouchData(enabled: false),
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (val, meta) {
                              final idx = val.toInt();
                              if (idx < 0 || idx >= weekLogs.length) {
                                return const SizedBox.shrink();
                              }
                              final parsed =
                                  DateTime.tryParse(weekLogs[idx].date) ??
                                      DateTime.now();
                              final label = idx == 6
                                  ? 'اليوم'
                                  : _arabicWeekdays[parsed.weekday - 1];
                              return Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  label,
                                  style: GoogleFonts.cairo(
                                    color: idx == 6 ? p.accent : p.inkMuted,
                                    fontWeight: idx == 6
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    fontSize: 10,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: 2,
                        getDrawingHorizontalLine: (_) =>
                            FlLine(color: p.border, strokeWidth: 0.7),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: List.generate(weekLogs.length, (i) {
                        final log = weekLogs[i];
                        final realVal =
                            (log.bibleChaptersRead + log.agpeyaHoursCompleted)
                                .toDouble();
                        return BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: realVal,
                              color: i == 6
                                  ? p.accent
                                  : p.accent.withValues(alpha: 0.45),
                              width: 16,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                              backDrawRodData: BackgroundBarChartRodData(
                                show: true,
                                toY: maxActivity,
                                color: p.surfaceMuted,
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _checkRow({
    required AppPalette p,
    required String label,
    required bool checked,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Icon(
              checked
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: checked ? color : p.inkSubtle,
              size: 19,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.cairo(
                  fontSize: 11.8,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCounterTile({
    required AppPalette p,
    required String title,
    required String count,
    required String unit,
    required IconData icon,
    required Color accentColor,
    required VoidCallback onIncrement,
    VoidCallback? onDecrement,
  }) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accentColor, size: 21),
              const Spacer(),
              if (onDecrement != null)
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline_rounded, size: 22),
                  color: p.inkMuted,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: onDecrement,
                ),
              const SizedBox(width: 6),
              IconButton(
                icon: const Icon(Icons.add_circle_rounded, size: 25),
                color: accentColor,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: onIncrement,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(fontSize: 11.8, color: p.inkMuted),
          ),
          const SizedBox(height: 2),
          Text(
            '$count $unit',
            style: GoogleFonts.cairo(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: p.ink,
            ),
          ),
        ],
      ),
    );
  }
}
