import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/services/security_guard_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sacred_celebration_overlay.dart';
import '../../models/spiritual_tracker_model.dart';
import '../../providers/spiritual_tracker_provider.dart';
import '../liturgical/agpeya_view.dart';
import '../prayer_rope/coptic_prayer_rope_view.dart';

/// Ultra-simple, customizable, zero-guilt Spiritual Note («نوتتي الروحية»).
/// Adapts 100% to the user's OWN chosen daily rule («قانوني اليومي»):
/// whether just 2 prayers (باكر + النوم) or a full monastic rhythm — 1 tap per item!
class SpiritualTrackerView extends StatefulWidget {
  const SpiritualTrackerView({super.key});

  @override
  State<SpiritualTrackerView> createState() => _SpiritualTrackerViewState();
}

class _SpiritualTrackerViewState extends State<SpiritualTrackerView> {
  static const List<String> _arabicWeekdays = [
    'ن',
    'ث',
    'ر',
    'خ',
    'ج',
    'س',
    'ح',
  ];

  static const List<({String id, String label, String hint})> _allAgpeyaHours = [
    (id: 'prime', label: 'باكر', hint: 'صلاة الصباح'),
    (id: 'terce', label: 'الثالثة', hint: '٩ صباحاً'),
    (id: 'sext', label: 'السادسة', hint: '١٢ ظهراً'),
    (id: 'none', label: 'التاسعة', hint: '٣ عصراً'),
    (id: 'vespers', label: 'الغروب', hint: 'المساء'),
    (id: 'compline', label: 'النوم', hint: 'قبل النوم'),
    (id: 'midnight', label: 'نصف الليل', hint: 'السهر الروحي'),
  ];

  static const List<String> _gratitudePrompts = [
    'أشكرك يا رب النهاردة على...',
    'بسلّمك في صلاتي النهاردة...',
    'نفسي أصلّي لأجل...',
  ];

  final TextEditingController _reflectionCtrl = TextEditingController();
  Timer? _savedBannerTimer;
  int _encouragementOffset = 0;
  bool _reflectionInitialized = false;
  bool _noteJustSaved = false;
  bool _showExtras = false;

  @override
  void initState() {
    super.initState();
    SecurityGuardService().setSecureScreen(true);
  }

  @override
  void dispose() {
    _savedBannerTimer?.cancel();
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

  void _openCustomizeRuleSheet(
    BuildContext context,
    SpiritualTrackerProvider trackerProv,
  ) {
    final p = context.palette;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Consumer<SpiritualTrackerProvider>(
        builder: (_, prov, __) {
          final rule = prov.spiritualRule;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: p.border,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'ظبّط قانونك اليومي على قدّك ✝️',
                      style: GoogleFonts.amiri(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'اختار بس الحاجات اللي ناوي تواظب عليها — ولو آخر يومك صلاة أو اتنين بس، دي بداية عظيمة جداً عند ربنا.',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        color: p.inkSecondary,
                        height: 1.55,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'اختيارات سريعة جاهزة:',
                      style: GoogleFonts.cairo(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: p.accent,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _presetPill(
                          p: p,
                          title: 'بداية هادية (باكر + النوم بس)',
                          onTap: () {
                            HapticFeedback.selectionClick();
                            prov.updateSpiritualRule(SpiritualRule.gentleStart);
                          },
                        ),
                        _presetPill(
                          p: p,
                          title: 'متوازن (باكر + النوم + إنجيل)',
                          onTap: () {
                            HapticFeedback.selectionClick();
                            prov.updateSpiritualRule(SpiritualRule.balancedDaily);
                          },
                        ),
                        _presetPill(
                          p: p,
                          title: 'أجبية أعمق (٥ صلوات + إنجيل)',
                          onTap: () {
                            HapticFeedback.selectionClick();
                            prov.updateSpiritualRule(SpiritualRule.deepAgpeya);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'صلوات الأجبية اللي في قانونك:',
                      style: GoogleFonts.cairo(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _allAgpeyaHours.map((h) {
                        final selected = rule.agpeyaHourIds.contains(h.id);
                        return FilterChip(
                          selected: selected,
                          showCheckmark: true,
                          checkmarkColor: p.onAccent,
                          selectedColor: p.accent,
                          backgroundColor: p.surfaceElevated,
                          side: BorderSide(color: selected ? p.accent : p.border),
                          label: Text(
                            h.label,
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: selected ? p.onAccent : p.ink,
                            ),
                          ),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            prov.toggleRuleAgpeyaHour(h.id);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'عادات تانية تحب تتابعها:',
                      style: GoogleFonts.cairo(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _ruleSwitchTile(
                      p: p,
                      label: 'قراءة الإنجيل اليومي',
                      value: rule.trackBible,
                      onChanged: (v) =>
                          prov.updateSpiritualRule(rule.copyWith(trackBible: v)),
                    ),
                    _ruleSwitchTile(
                      p: p,
                      label: 'وقفة صلاة خاصة / خلوة قصيرة',
                      value: rule.trackHeartPrayer,
                      onChanged: (v) => prov.updateSpiritualRule(
                          rule.copyWith(trackHeartPrayer: v)),
                    ),
                    _ruleSwitchTile(
                      p: p,
                      label: 'صلاة يسوع أو مطانيات',
                      value: rule.trackMetanoias,
                      onChanged: (v) => prov.updateSpiritualRule(
                          rule.copyWith(trackMetanoias: v)),
                    ),
                    _ruleSwitchTile(
                      p: p,
                      label: 'الصوم والضبط',
                      value: rule.trackFasting,
                      onChanged: (v) =>
                          prov.updateSpiritualRule(rule.copyWith(trackFasting: v)),
                    ),
                    _ruleSwitchTile(
                      p: p,
                      label: 'التناول المقدس',
                      value: rule.trackCommunion,
                      onChanged: (v) => prov.updateSpiritualRule(
                          rule.copyWith(trackCommunion: v)),
                    ),
                    _ruleSwitchTile(
                      p: p,
                      label: 'عمل محبة اليوم',
                      value: rule.trackCharity,
                      onChanged: (v) =>
                          prov.updateSpiritualRule(rule.copyWith(trackCharity: v)),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'تم الحفظ ✓',
                        style: GoogleFonts.cairo(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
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

  bool _hasAnyActivity(SpiritualLog log) {
    return log.agpeyaHoursCompleted > 0 ||
        log.bibleChaptersRead > 0 ||
        log.personalPrayerMinutes > 0 ||
        log.tookCommunion ||
        log.actsOfCharity ||
        log.keptFasting ||
        log.metanoiasCount > 0 ||
        log.reflectionNote.trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final firstName = _friendlyFirstName;

    return Consumer<SpiritualTrackerProvider>(
      builder: (context, trackerProv, _) {
        final today = trackerProv.todayLog;
        final rule = trackerProv.spiritualRule;
        if (!_reflectionInitialized) {
          _reflectionCtrl.text = today.reflectionNote;
          _reflectionInitialized = true;
        }

        final weekLogs = trackerProv.last7DaysLogs;
        final streak = trackerProv.activeStreakDays;
        final doneCount = trackerProv.todayRuleCompletedCount;
        final totalCount = trackerProv.todayRuleTotalCount;
        final progress = trackerProv.todayProgressScore;
        final ruleCompleted = progress >= 1.0;
        final dailyMsg = trackerProv.getDailyEncouragement(
          offset: _encouragementOffset,
        );
        final pastNotes = trackerProv.recentReflections
            .where((l) => l.date != today.date)
            .toList();

        // Active rule Agpeya hours vs extra optional Agpeya hours
        final myHours = _allAgpeyaHours
            .where((h) => rule.agpeyaHourIds.contains(h.id))
            .toList();
        final extraHours = _allAgpeyaHours
            .where((h) => !rule.agpeyaHourIds.contains(h.id))
            .toList();

        return Scaffold(
          backgroundColor: p.background,
          appBar: AppBar(
            backgroundColor: p.background,
            elevation: 0,
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Hero(
                  tag: 'hero_tracker_icon',
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: p.gold.withValues(alpha: 0.14),
                      border: Border.all(color: p.gold.withValues(alpha: 0.35)),
                    ),
                    child: Icon(Icons.edit_note_rounded, size: 17, color: p.gold),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'نوتتي الروحية',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.amiri(
                      fontWeight: FontWeight.w700,
                      fontSize: 23,
                      color: p.ink,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton.icon(
                onPressed: () => _openCustomizeRuleSheet(context, trackerProv),
                icon: Icon(Icons.tune_rounded, size: 17, color: p.accent),
                label: Text(
                  'قانوني',
                  style: GoogleFonts.cairo(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: p.accent,
                  ),
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Calm Daily Encouragement & MY-RULE Progress Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: p.isDark
                          ? [const Color(0xFF1A2B52), const Color(0xFF101B36)]
                          : [const Color(0xFFFDFBF6), const Color(0xFFEEF1F8)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: ruleCompleted ? p.accent : p.goldBorder,
                      width: ruleCompleted ? 1.5 : 1.1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: p.gold, width: 1.5),
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                'assets/images/christ_good_shepherd.jpg',
                                fit: BoxFit.cover,
                                alignment: Alignment.topCenter,
                              ),
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  firstName.isNotEmpty
                                      ? 'رسالة تشجيع ليك النهاردة يا $firstName ✨'
                                      : 'رسالة تشجيع لقلبك النهاردة ✨',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: p.accent,
                                  ),
                                ),
                                Text(
                                  dailyMsg.title,
                                  style: GoogleFonts.amiri(
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                    color: p.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'رسالة تانية',
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() => _encouragementOffset++);
                            },
                            icon: Icon(
                              Icons.refresh_rounded,
                              color: p.accent,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        dailyMsg.body,
                        style: GoogleFonts.cairo(
                          fontSize: 12.5,
                          color: p.inkSecondary,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(
                            ruleCompleted
                                ? Icons.check_circle_rounded
                                : Icons.local_fire_department_rounded,
                            size: 16,
                            color: ruleCompleted ? p.sage : p.gold,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              ruleCompleted
                                  ? 'عاش! كمّلت قانونك اليومي بسلام ✝️'
                                  : (streak > 0
                                      ? 'مواظبتك: $streak ${streak == 1 ? "يوم" : "أيام"} • $doneCount من $totalCount النهاردة'
                                      : 'ابدأ بخطوة واحدة بسيطة • $doneCount من $totalCount'),
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: ruleCompleted ? p.sage : p.ink,
                              ),
                            ),
                          ),
                          Text(
                            '${(progress * 100).round()}٪',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: p.accent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 7,
                          backgroundColor: p.border,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            ruleCompleted ? p.sage : p.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // 2. MY SIMPLE DAILY RULE («قانوني النهاردة» — 1 tap per item!)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'قانوني النهاردة',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.amiri(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _openCustomizeRuleSheet(context, trackerProv),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: p.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: p.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.edit_rounded, size: 13, color: p.accent),
                            const SizedBox(width: 4),
                            Text(
                              'تعديل على قدّي',
                              style: GoogleFonts.cairo(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: p.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Big, effortless 1-tap cards for user's chosen Agpeya prayers
                if (myHours.isNotEmpty) ...[
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: myHours.map((h) {
                      final done = today.completedAgpeyaHourIds.contains(h.id);
                      return _bigPrayerTile(
                        p: p,
                        label: h.label,
                        hint: h.hint,
                        done: done,
                        onTap: () {
                          final wasDone = done;
                          trackerProv.toggleAgpeyaHour(h.id);
                          if (!wasDone) {
                            SacredCelebrationOverlay.show(
                              context,
                              title: trackerProv.todayProgressScore >= 1.0
                                  ? 'أتممت قانونك اليوم ☦'
                                  : 'الرب يتقبل صلاتك ☦',
                              subtitle: 'صلاة ${h.label}',
                            );
                          } else {
                            HapticFeedback.selectionClick();
                          }
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                ],

                // 1-Tap Bible Card (if enabled in rule)
                if (rule.trackBible) ...[
                  _simpleHabitCard(
                    p: p,
                    icon: Icons.menu_book_rounded,
                    title: 'قراءة من الإنجيل',
                    subtitle: today.bibleChaptersRead > 0
                        ? 'قرأت ${today.bibleChaptersRead} ${today.bibleChaptersRead == 1 ? "أصحاح" : "أصحاحات"} النهاردة ✓'
                        : 'اضغط ضغطة واحدة لما تقرأ حتى لو آيات بسيطة',
                    done: today.bibleChaptersRead > 0,
                    onTap: () {
                      final wasDone = today.bibleChaptersRead > 0;
                      trackerProv.toggleBibleToday();
                      if (!wasDone) {
                        SacredCelebrationOverlay.show(
                          context,
                          title: 'بارك الرب قراءتك ☦',
                          subtitle: 'سراج لرجلي كلامك ونور لسبيلي',
                        );
                      } else {
                        HapticFeedback.selectionClick();
                      }
                    },
                    trailing: today.bibleChaptersRead > 0
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _miniStepBtn(
                                p: p,
                                icon: Icons.remove_rounded,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  trackerProv.decrementBibleChapters();
                                },
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 7),
                                child: Text(
                                  '${today.bibleChaptersRead}',
                                  style: GoogleFonts.cairo(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: p.ink,
                                  ),
                                ),
                              ),
                              _miniStepBtn(
                                p: p,
                                icon: Icons.add_rounded,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  trackerProv.incrementBibleChapters();
                                },
                              ),
                            ],
                          )
                        : null,
                  ),
                  const SizedBox(height: 10),
                ],

                // Other enabled rule items (1-tap!)
                if (rule.trackHeartPrayer) ...[
                  _simpleHabitCard(
                    p: p,
                    icon: Icons.self_improvement_rounded,
                    title: 'وقفة صلاة خاصة / خلوة',
                    subtitle: today.personalPrayerMinutes > 0
                        ? 'وقفت قدام ربنا النهاردة ✓'
                        : 'دقايق هادية من قلبك مع ربنا',
                    done: today.personalPrayerMinutes > 0,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      trackerProv.toggleHeartPrayerToday();
                    },
                  ),
                  const SizedBox(height: 10),
                ],

                if (rule.trackMetanoias) ...[
                  _simpleHabitCard(
                    p: p,
                    icon: Icons.spa_rounded,
                    title: 'صلاة يسوع / مطانيات',
                    subtitle: today.metanoiasCount > 0
                        ? 'تمت النهاردة ✓'
                        : 'يا ربي يسوع المسيح ارحمني',
                    done: today.metanoiasCount > 0,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      trackerProv.toggleMetanoiasToday();
                    },
                  ),
                  const SizedBox(height: 10),
                ],

                if (rule.trackFasting) ...[
                  _simpleHabitCard(
                    p: p,
                    icon: Icons.restaurant_outlined,
                    title: 'الصوم والضبط',
                    subtitle: today.keptFasting ? 'تم النهاردة ✓' : 'حسب طقس اليوم',
                    done: today.keptFasting,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      trackerProv.toggleFasting();
                    },
                  ),
                  const SizedBox(height: 10),
                ],

                if (rule.trackCommunion) ...[
                  _simpleHabitCard(
                    p: p,
                    icon: Icons.church_rounded,
                    title: 'التناول المقدس',
                    subtitle: today.tookCommunion
                        ? 'اتناولت النهاردة — بركة ونعمة ✓'
                        : 'اضغط لو حضرت قداس وتناولت',
                    done: today.tookCommunion,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      trackerProv.toggleCommunion();
                    },
                  ),
                  const SizedBox(height: 10),
                ],

                if (rule.trackCharity) ...[
                  _simpleHabitCard(
                    p: p,
                    icon: Icons.volunteer_activism_rounded,
                    title: 'عمل محبة النهاردة',
                    subtitle: today.actsOfCharity
                        ? 'فرحت قلب حد النهاردة ✓'
                        : 'كلمة طيبة أو مساعدة بسيطة',
                    done: today.actsOfCharity,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      trackerProv.toggleCharity();
                    },
                  ),
                  const SizedBox(height: 10),
                ],

                // Quick shortcuts row: Open Agpeya / Open Prayer Rope
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          luxeRoute(const AgpeyaView()),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: p.ink,
                          side: BorderSide(color: p.border),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        icon: Icon(Icons.auto_stories_rounded,
                            size: 16, color: p.accent),
                        label: Text(
                          'صلّي الأجبية',
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          luxeRoute(const CopticPrayerRopeView()),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: p.ink,
                          side: BorderSide(color: p.border),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        icon: Icon(Icons.spa_rounded, size: 16, color: p.accent),
                        label: Text(
                          'صلاة يسوع',
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // 3. Quiet Collapsible «إضافات اختيارية» (ONLY if user wants to log extra things today)
                Container(
                  decoration: BoxDecoration(
                    color: p.surfaceElevated,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.border),
                  ),
                  child: Column(
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _showExtras = !_showExtras);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.add_circle_outline_rounded,
                                size: 18,
                                color: p.inkMuted,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'حاجات تانية عملتها النهاردة؟ (اختياري)',
                                  style: GoogleFonts.cairo(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: p.inkSecondary,
                                  ),
                                ),
                              ),
                              Icon(
                                _showExtras
                                    ? Icons.expand_less_rounded
                                    : Icons.expand_more_rounded,
                                color: p.inkMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_showExtras) ...[
                        Divider(height: 1, color: p.border),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (extraHours.isNotEmpty) ...[
                                Text(
                                  'صلوات أجبية إضافية:',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11.5,
                                    color: p.inkMuted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 7,
                                  runSpacing: 7,
                                  children: extraHours.map((h) {
                                    final done = today.completedAgpeyaHourIds
                                        .contains(h.id);
                                    return FilterChip(
                                      selected: done,
                                      showCheckmark: true,
                                      checkmarkColor: p.onAccent,
                                      selectedColor: p.accent,
                                      backgroundColor: p.surfaceSubtle,
                                      side: BorderSide(
                                        color: done ? p.accent : p.border,
                                      ),
                                      label: Text(
                                        h.label,
                                        style: GoogleFonts.cairo(
                                          fontSize: 11.5,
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
                                const SizedBox(height: 10),
                              ],
                              Wrap(
                                spacing: 7,
                                runSpacing: 7,
                                children: [
                                  if (!rule.trackBible)
                                    _extraToggleChip(
                                      p: p,
                                      label: 'قرأت إنجيل',
                                      done: today.bibleChaptersRead > 0,
                                      onTap: trackerProv.toggleBibleToday,
                                    ),
                                  if (!rule.trackHeartPrayer)
                                    _extraToggleChip(
                                      p: p,
                                      label: 'خلوة / صلاة خاصة',
                                      done: today.personalPrayerMinutes > 0,
                                      onTap: trackerProv.toggleHeartPrayerToday,
                                    ),
                                  if (!rule.trackMetanoias)
                                    _extraToggleChip(
                                      p: p,
                                      label: 'صلاة يسوع / مطانيات',
                                      done: today.metanoiasCount > 0,
                                      onTap: trackerProv.toggleMetanoiasToday,
                                    ),
                                  if (!rule.trackCommunion)
                                    _extraToggleChip(
                                      p: p,
                                      label: 'التناول المقدس',
                                      done: today.tookCommunion,
                                      onTap: trackerProv.toggleCommunion,
                                    ),
                                  if (!rule.trackFasting)
                                    _extraToggleChip(
                                      p: p,
                                      label: 'الصوم',
                                      done: today.keptFasting,
                                      onTap: trackerProv.toggleFasting,
                                    ),
                                  if (!rule.trackCharity)
                                    _extraToggleChip(
                                      p: p,
                                      label: 'عمل محبة',
                                      done: today.actsOfCharity,
                                      onTap: trackerProv.toggleCharity,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // 4. Encrypted Daily Reflection & Gratitude Note
                Container(
                  padding: const EdgeInsets.all(15),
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
                          Icon(Icons.edit_note_rounded, color: p.accent, size: 21),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              'كلمة لربنا النهاردة',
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
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _gratitudePrompts
                            .map(
                              (prompt) => ActionChip(
                                backgroundColor: p.surfaceSubtle,
                                side: BorderSide(color: p.border),
                                visualDensity: VisualDensity.compact,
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
                      const SizedBox(height: 8),
                      TextField(
                        controller: _reflectionCtrl,
                        maxLines: 3,
                        style: GoogleFonts.cairo(
                          fontSize: 13.5,
                          color: p.ink,
                          height: 1.55,
                        ),
                        decoration: InputDecoration(
                          hintText: 'شكر بسيط أو طلبة أو تأمل النهاردة...',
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
                              _savedBannerTimer = Timer(
                                const Duration(seconds: 3),
                                () {
                                  if (mounted) {
                                    setState(() => _noteJustSaved = false);
                                  }
                                },
                              );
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
                  const SizedBox(height: 16),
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

                const SizedBox(height: 18),

                // 5. Calm 7-Day Spiritual Rhythm Strip (peaceful dots instead of stressful charts)
                Container(
                  padding: const EdgeInsets.all(14),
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
                          Icon(Icons.calendar_today_rounded,
                              size: 15, color: p.accent),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'أسبوعك مع ربنا',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.cairo(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: p.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(weekLogs.length, (i) {
                          final log = weekLogs[i];
                          final active = _hasAnyActivity(log);
                          final isToday = i == weekLogs.length - 1;
                          final parsed =
                              DateTime.tryParse(log.date) ?? DateTime.now();
                          final dayLabel = isToday
                              ? 'اليوم'
                              : _arabicWeekdays[parsed.weekday - 1];
                          return Column(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: active
                                      ? p.accent
                                      : (isToday
                                          ? p.goldSoft
                                          : p.surfaceSubtle),
                                  border: Border.all(
                                    color: active || isToday
                                        ? p.accent
                                        : p.border,
                                    width: isToday ? 1.5 : 1,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: active
                                    ? Icon(
                                        Icons.check_rounded,
                                        size: 18,
                                        color: p.onAccent,
                                      )
                                    : Text(
                                        isToday ? '•' : '',
                                        style: GoogleFonts.cairo(
                                          color: p.accent,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                dayLabel,
                                style: GoogleFonts.cairo(
                                  fontSize: 10.5,
                                  fontWeight: isToday
                                      ? FontWeight.bold
                                      : FontWeight.w600,
                                  color: isToday ? p.accent : p.inkMuted,
                                ),
                              ),
                            ],
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _bigPrayerTile({
    required AppPalette p,
    required String label,
    required String hint,
    required bool done,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        constraints: const BoxConstraints(minWidth: 146),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: done ? p.accentSoft : p.surfaceElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: done ? p.accent : p.border,
            width: done ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              done
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: done ? p.accent : p.inkMuted,
              size: 22,
            ),
            const SizedBox(width: 9),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.cairo(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                  ),
                ),
                Text(
                  done ? 'تمت ✓' : hint,
                  style: GoogleFonts.cairo(
                    fontSize: 10.5,
                    color: done ? p.accent : p.inkMuted,
                    fontWeight: done ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _simpleHabitCard({
    required AppPalette p,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool done,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: done ? p.accentSoft : p.surfaceElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: done ? p.accent : p.border,
            width: done ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              done
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: done ? p.accent : p.inkMuted,
              size: 23,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 15, color: p.accent),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          title,
                          style: GoogleFonts.cairo(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.cairo(
                      fontSize: 11.2,
                      color: done ? p.accent : p.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing,
            ],
          ],
        ),
      ),
    );
  }

  Widget _miniStepBtn({
    required AppPalette p,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: p.border),
        ),
        child: Icon(icon, size: 16, color: p.accent),
      ),
    );
  }

  Widget _extraToggleChip({
    required AppPalette p,
    required String label,
    required bool done,
    required VoidCallback onTap,
  }) {
    return FilterChip(
      selected: done,
      showCheckmark: true,
      checkmarkColor: p.onAccent,
      selectedColor: p.accent,
      backgroundColor: p.surfaceSubtle,
      side: BorderSide(color: done ? p.accent : p.border),
      label: Text(
        label,
        style: GoogleFonts.cairo(
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          color: done ? p.onAccent : p.ink,
        ),
      ),
      onSelected: (_) {
        HapticFeedback.selectionClick();
        onTap();
      },
    );
  }

  Widget _presetPill({
    required AppPalette p,
    required String title,
    required VoidCallback onTap,
  }) {
    return ActionChip(
      backgroundColor: p.goldSoft,
      side: BorderSide(color: p.goldBorder),
      label: Text(
        title,
        style: GoogleFonts.cairo(
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          color: p.ink,
        ),
      ),
      onPressed: onTap,
    );
  }

  Widget _ruleSwitchTile({
    required AppPalette p,
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile.adaptive(
      dense: true,
      contentPadding: EdgeInsets.zero,
      activeThumbColor: p.accent,
      title: Text(
        label,
        style: GoogleFonts.cairo(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: p.ink,
        ),
      ),
      value: value,
      onChanged: (v) {
        HapticFeedback.selectionClick();
        onChanged(v);
      },
    );
  }
}
