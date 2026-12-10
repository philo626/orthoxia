import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/services/coptic_calendar_service.dart';
import '../../core/services/security_guard_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sacred_celebration_overlay.dart';
import '../../core/widgets/sapphire_home_widgets.dart';
import '../../models/spiritual_tracker_model.dart';
import '../../providers/spiritual_tracker_provider.dart';
import '../conscience/conscience_exam_view.dart';
import '../liturgical/agpeya_view.dart';
import '../prayer_rope/coptic_prayer_rope_view.dart';
import 'widgets/spiritual_notebook_components.dart';

/// Sacred Illuminated Spiritual Notebook («نوتتي الروحية»):
/// - Living Glowing Coptic Sanctuary Lamp & Animated Progress Ring
/// - Heart-State Check-In with instant Patristic/Scriptural balm
/// - Built-in Quiet Breathing & Jesus-Prayer Mini-Retreat Timer
/// - Interactive 7-Day & 28-Day Illuminated Lantern Rhythm (tap any day to log!)
/// - Effortless 1-Tap Customizable Daily Rule (zero guilt!)
/// - AES-256 Locally Encrypted Daily Journal & Answered Prayers Thanksgiving Vault
/// - Private 30-Day Pre-Confession Mirror Sheet (100% on-device)
class SpiritualTrackerView extends StatefulWidget {
  final bool embeddedInShell;

  const SpiritualTrackerView({super.key, this.embeddedInShell = false});

  @override
  State<SpiritualTrackerView> createState() => _SpiritualTrackerViewState();
}

class _SpiritualTrackerViewState extends State<SpiritualTrackerView> {
  static const List<String> _arabicWeekdaysShort = [
    'إثن',
    'ثلا',
    'أرب',
    'خمي',
    'جمع',
    'سبت',
    'أحد',
  ];

  static const List<String> _arabicWeekdaysFull = [
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  /// Standard Egyptian calendar header columns starting on Saturday.
  static const List<String> _arabicCalendarColumns = [
    'سبت',
    'أحد',
    'إثن',
    'ثلا',
    'أرب',
    'خمي',
    'جمع',
  ];

  static const List<String> _arabicMonths = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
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
    'آية لمست قلبي النهاردة...',
    'استجابة حلوة شوفتها من ربنا...',
  ];

  final TextEditingController _reflectionCtrl = TextEditingController();
  Timer? _savedBannerTimer;
  int _encouragementOffset = 0;
  String _selectedDateIso = DateFormat('yyyy-MM-dd').format(DateTime.now());
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  String _loadedNoteForDate = '';
  bool _noteJustSaved = false;
  bool _showExtras = false;
  bool _showMonthlyGrid = false;
  bool _showAnsweredPrayers = false;

  @override
  void initState() {
    super.initState();
    if (!widget.embeddedInShell) {
      SecurityGuardService().setSecureScreen(true);
    }
  }

  @override
  void dispose() {
    _savedBannerTimer?.cancel();
    _reflectionCtrl.dispose();
    if (!widget.embeddedInShell) {
      SecurityGuardService().setSecureScreen(false);
    }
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

  String _friendlyArabicDate(String isoDate) {
    final parsed = DateTime.tryParse(isoDate);
    if (parsed == null) return isoDate;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(parsed.year, parsed.month, parsed.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'اليوم';
    final full = _fullGregorianDate(parsed);
    if (diff == 1) return 'أمس ($full)';
    return full;
  }

  /// e.g. «الجمعة ٤ ديسمبر ٢٠٢٦»
  String _fullGregorianDate(DateTime d) {
    return '${_arabicWeekdaysFull[d.weekday - 1]} '
        '${toArabicDigits('${d.day}')} ${_arabicMonths[d.month - 1]} '
        '${toArabicDigits('${d.year}')}';
  }

  /// e.g. «الجمعة ٤ ديسمبر ٢٠٢٦ • ٢٥ هاتور ١٧٤٣ ش»
  String _fullDualDate(DateTime d) {
    final coptic = CopticCalendarService.todayCivil(d);
    return '${_fullGregorianDate(d)} • ${toArabicDigits(coptic.formatted)}';
  }

  void _selectDate(String isoDate, SpiritualTrackerProvider prov) {
    HapticFeedback.selectionClick();
    final targetLog = prov.logForDate(isoDate);
    final parsedTarget = DateTime.tryParse(isoDate);
    setState(() {
      _selectedDateIso = isoDate;
      if (parsedTarget != null) {
        _focusedMonth = DateTime(parsedTarget.year, parsedTarget.month);
      }
      _loadedNoteForDate = isoDate;
      _reflectionCtrl.text = targetLog.reflectionNote;
      _noteJustSaved = false;
    });
  }

  void _openEncryptedBackupSheet(
    BuildContext context,
    SpiritualTrackerProvider trackerProv,
  ) {
    final p = context.palette;
    final passCtrl = TextEditingController();
    final restoreCtrl = TextEditingController();
    bool isRestoreMode = false;
    String? statusMsg;
    bool isError = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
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
                      Icon(Icons.shield_rounded, color: p.gold, size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'نسخة احتياطية مشفّرة لنوتتك 🔐',
                          style: AppTypography.sacred(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'احفظ كل صلواتك ومذكراتك وطلباتك في كود مشفّر (AES-256) عشان لو غيّرت موبايلك متضيعش حاجة.',
                    style: AppTypography.ui(fontSize: 12, color: p.inkSecondary, height: 1.5),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _vaultTabPill(
                          p: p,
                          label: 'حفظ نسخة جديدة',
                          selected: !isRestoreMode,
                          onTap: () => setSheet(() {
                            isRestoreMode = false;
                            statusMsg = null;
                          }),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _vaultTabPill(
                          p: p,
                          label: 'استرجاع نسخة سابقة',
                          selected: isRestoreMode,
                          onTap: () => setSheet(() {
                            isRestoreMode = true;
                            statusMsg = null;
                          }),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passCtrl,
                    obscureText: true,
                    style: AppTypography.ui(color: p.ink, fontSize: 13.5),
                    decoration: const InputDecoration(
                      hintText: 'كلمة سر التشفير (٤ حروف أو أرقام على الأقل)',
                      prefixIcon: Icon(Icons.key_rounded, size: 19),
                    ),
                  ),
                  if (isRestoreMode) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: restoreCtrl,
                      maxLines: 3,
                      style: AppTypography.ui(color: p.ink, fontSize: 12),
                      decoration: const InputDecoration(
                        hintText: 'الصق هنا كود النسخة الاحتياطية (ORTHODOXIA_NOTEBOOK_V1:...)',
                      ),
                    ),
                  ],
                  if (statusMsg != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      statusMsg!,
                      style: AppTypography.ui(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isError ? p.danger : p.sage,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: () async {
                      HapticFeedback.mediumImpact();
                      if (!isRestoreMode) {
                        try {
                          final code = trackerProv.exportEncryptedBackup(passCtrl.text);
                          await Clipboard.setData(ClipboardData(text: code));
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          await SharePlus.instance.share(
                            ShareParams(
                              text: code,
                              subject: 'نسخة احتياطية مشفّرة — نوتتي الروحية (أرثوذكسيا)',
                            ),
                          );
                        } catch (e) {
                          setSheet(() {
                            isError = true;
                            statusMsg = 'اكتب كلمة سر ٤ حروف أو أرقام على الأقل.';
                          });
                        }
                      } else {
                        final (ok, msg) = await trackerProv.importEncryptedBackup(
                          restoreCtrl.text,
                          passCtrl.text,
                        );
                        setSheet(() {
                          isError = !ok;
                          statusMsg = msg;
                        });
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: p.gold,
                      foregroundColor: const Color(0xFF0A1224),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    icon: Icon(
                      isRestoreMode ? Icons.restore_rounded : Icons.share_rounded,
                      size: 19,
                    ),
                    label: Text(
                      isRestoreMode
                          ? 'فك التشفير واسترجاع النوتة ✓'
                          : 'تشفير ومشاركة / حفظ النسخة الاحتياطية 🔐',
                      style: AppTypography.ui(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0A1224),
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

  void _openAddPrayerRequestSheet(
    BuildContext context,
    SpiritualTrackerProvider trackerProv,
  ) {
    final p = context.palette;
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: SafeArea(
          top: false,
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
                  CopticCross(size: 16, color: p.gold),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'ارفع طلبة جديدة لربنا',
                      style: AppTypography.sacred(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'مشفّرة ومحفوظة على موبايلك بس — ولما ربنا يستجيب، علّم عليها عشان تفتكر أمانته دايماً.',
                style: AppTypography.ui(
                  fontSize: 12,
                  color: p.inkSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                autofocus: true,
                maxLines: 3,
                style: AppTypography.ui(fontSize: 14, color: p.ink),
                decoration: InputDecoration(
                  hintText: 'مثال: سلام لبيتي، شفاء بابا، توفيق في الشغل أو الامتحان...',
                  hintStyle: AppTypography.ui(fontSize: 12.5, color: p.inkMuted),
                  filled: true,
                  fillColor: p.surfaceSubtle,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: p.border),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: () async {
                  final text = ctrl.text.trim();
                  if (text.isEmpty) return;
                  HapticFeedback.mediumImpact();
                  await trackerProv.addPrayerRequest(text);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 46),
                  backgroundColor: p.gold,
                  foregroundColor: const Color(0xFF0A1224),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.favorite_outline_rounded, size: 18),
                label: Text(
                  'حفظ الطلبة في نوتتي',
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
    );
  }

  void _openMarkAnsweredDialog(
    BuildContext context,
    SpiritualTrackerProvider trackerProv,
    PersonalPrayerRequest req,
  ) {
    final p = context.palette;
    final thanksCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            Icon(Icons.auto_awesome_rounded, color: p.gold, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'الشكر لله! ربنا استجاب',
                style: AppTypography.sacred(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: p.ink,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '«${req.text}»',
              style: AppTypography.ui(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: p.gold,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: thanksCtrl,
              maxLines: 2,
              style: AppTypography.ui(fontSize: 13, color: p.ink),
              decoration: InputDecoration(
                hintText: 'كلمة شكر قصيرة تفتكرها بعدين (اختياري)...',
                hintStyle: AppTypography.ui(fontSize: 12, color: p.inkMuted),
                filled: true,
                fillColor: p.surfaceSubtle,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: p.border),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('إلغاء', style: AppTypography.ui(color: p.inkMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: p.gold,
              foregroundColor: const Color(0xFF0A1224),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await trackerProv.markPrayerAnswered(
                req.id,
                thanksgivingNote: thanksCtrl.text,
              );
              if (context.mounted) {
                SacredCelebrationOverlay.show(
                  context,
                  title: 'الشكر لله! استجاب صلاتك ☦',
                  subtitle: 'تم حفظها في سجل الشكر واستجابات ربنا',
                );
              }
            },
            child: Text(
              'تسجيل الاستجابة ✓',
              style: AppTypography.ui(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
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
        builder: (_, prov, _) {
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
                    Row(
                      children: [
                        CopticCross(size: 16, color: p.gold),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'ظبّط قانونك اليومي على قدّك',
                            style: AppTypography.sacred(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'اختار بس الحاجات اللي ناوي تواظب عليها — ولو آخر يومك صلاة أو اتنين بس، دي بداية عظيمة جداً عند ربنا.',
                      style: AppTypography.ui(
                        fontSize: 12,
                        color: p.inkSecondary,
                        height: 1.55,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'اختيارات سريعة جاهزة:',
                      style: AppTypography.ui(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: p.gold,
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
                          title: 'قانون الصوم (باكر + نوم + إنجيل + صوم)',
                          onTap: () {
                            HapticFeedback.selectionClick();
                            prov.updateSpiritualRule(SpiritualRule.fastingSeason);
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
                      style: AppTypography.ui(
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
                            style: AppTypography.ui(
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
                      style: AppTypography.ui(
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
                        backgroundColor: p.gold,
                        foregroundColor: const Color(0xFF0A1224),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'تم الحفظ ✓',
                        style: AppTypography.ui(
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

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final firstName = _friendlyFirstName;

    return Consumer<SpiritualTrackerProvider>(
      builder: (context, trackerProv, _) {
        final todayIso = trackerProv.todayIso;
        final isViewingToday = _selectedDateIso == todayIso;
        final activeLog = trackerProv.logForDate(_selectedDateIso);
        final rule = trackerProv.spiritualRule;

        if (_loadedNoteForDate != _selectedDateIso) {
          _reflectionCtrl.text = activeLog.reflectionNote;
          _loadedNoteForDate = _selectedDateIso;
        }

        final weekLogs = trackerProv.last7DaysLogs;
        final monthLogs = trackerProv.logsForMonth(
          _focusedMonth.year,
          _focusedMonth.month,
        );
        final streak = trackerProv.activeStreakDays;
        final doneCount = trackerProv.ruleCompletedCountForLog(activeLog);
        final totalCount = trackerProv.todayRuleTotalCount;
        final progress = trackerProv.progressScoreForLog(activeLog);
        final ruleCompleted = progress >= 1.0;
        final dailyMsg = trackerProv.getDailyEncouragement(
          offset: _encouragementOffset,
        );
        final pastNotes = trackerProv.recentReflections
            .where((l) => l.date != _selectedDateIso)
            .toList();

        final myHours = _allAgpeyaHours
            .where((h) => rule.agpeyaHourIds.contains(h.id))
            .toList();
        final extraHours = _allAgpeyaHours
            .where((h) => !rule.agpeyaHourIds.contains(h.id))
            .toList();

        final selectedMoodObj = findHeartMoodById(activeLog.heartMood);
        final activeRequests = trackerProv.activePrayerRequests;
        final answeredRequests = trackerProv.answeredPrayerRequests;

        return Scaffold(
          backgroundColor: p.canvas,
          appBar: AppBar(
            backgroundColor: p.canvas,
            elevation: 0,
            automaticallyImplyLeading: !widget.embeddedInShell,
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.embeddedInShell)
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: p.gold.withValues(alpha: 0.14),
                      border: Border.all(color: p.gold.withValues(alpha: 0.40)),
                    ),
                    child: Icon(Icons.edit_note_rounded, size: 18, color: p.gold),
                  )
                else
                  Hero(
                    tag: 'hero_tracker_icon',
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: p.gold.withValues(alpha: 0.14),
                        border:
                            Border.all(color: p.gold.withValues(alpha: 0.40)),
                      ),
                      child:
                          Icon(Icons.edit_note_rounded, size: 18, color: p.gold),
                    ),
                  ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'نوتتي الروحية',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.sacred(
                      fontWeight: FontWeight.w700,
                      fontSize: 23,
                      color: p.ink,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'نسخة احتياطية مشفّرة (حفظ / استرجاع)',
                onPressed: () => _openEncryptedBackupSheet(context, trackerProv),
                icon: Icon(Icons.shield_outlined, size: 20, color: p.gold),
              ),
              IconButton(
                tooltip: 'ملخص آخر ٣٠ يوماً قبل الاعتراف',
                onPressed: () {
                  HapticFeedback.selectionClick();
                  PreConfessionMirrorSheet.show(
                    context,
                    summary: trackerProv.getLast30DaysSummary(),
                    onOpenConscienceExam: () => Navigator.push(
                      context,
                      luxeRoute(const ConscienceExamView()),
                    ),
                  );
                },
                icon: Icon(Icons.insights_rounded, size: 21, color: p.gold),
              ),
              TextButton.icon(
                onPressed: () => _openCustomizeRuleSheet(context, trackerProv),
                icon: Icon(Icons.tune_rounded, size: 17, color: p.gold),
                label: Text(
                  'قانوني',
                  style: AppTypography.ui(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: p.gold,
                  ),
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  18,
                  6,
                  18,
                  widget.embeddedInShell ? 118 : 42,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. LIVING SANCTUARY HERO CARD (Glowing Coptic Lamp + Artwork + Ring + Encouragement)
                    _buildSanctuaryHeroCard(
                      p: p,
                      firstName: firstName,
                      copticFormatted: _fullDualDate(DateTime.now()),
                      dailyMsg: dailyMsg,
                      progress: progress,
                      doneCount: doneCount,
                      totalCount: totalCount,
                      streak: streak,
                      ruleCompleted: ruleCompleted,
                      trackerProv: trackerProv,
                    ),

                    const SizedBox(height: 16),

                    // 2. INTERACTIVE 7-DAY / 28-DAY ILLUMINATED LANTERN RHYTHM
                    _buildInteractiveCalendarCard(
                      p: p,
                      weekLogs: weekLogs,
                      monthLogs: monthLogs,
                      todayIso: todayIso,
                      isViewingToday: isViewingToday,
                      trackerProv: trackerProv,
                    ),

                    const SizedBox(height: 16),

                    // 3. HEART-STATE CHECK-IN («حالة قلبي النهاردة» + Patristic Balm)
                    _buildHeartMoodSection(
                      p: p,
                      activeLog: activeLog,
                      selectedMood: selectedMoodObj,
                      trackerProv: trackerProv,
                    ),

                    const SizedBox(height: 18),

                    // 4. EFFORTLESS 1-TAP DAILY RULE («قانوني النهاردة»)
                    Row(
                      children: [
                        CopticCross(size: 15, color: p.gold),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isViewingToday
                                ? 'قانوني النهاردة'
                                : 'قانوني يوم ${_friendlyArabicDate(_selectedDateIso)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.sacred(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () =>
                              _openCustomizeRuleSheet(context, trackerProv),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: p.surfaceElevated,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: p.goldBorder),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.edit_rounded, size: 13, color: p.gold),
                                const SizedBox(width: 4),
                                Text(
                                  'تعديل على قدّي',
                                  style: AppTypography.ui(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: p.gold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    if (myHours.isNotEmpty) ...[
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: myHours.map((h) {
                          final done =
                              activeLog.completedAgpeyaHourIds.contains(h.id);
                          return _bigPrayerTile(
                            p: p,
                            label: h.label,
                            hint: h.hint,
                            done: done,
                            onTap: () {
                              final wasDone = done;
                              trackerProv.toggleAgpeyaHourForDate(
                                _selectedDateIso,
                                h.id,
                              );
                              if (!wasDone) {
                                final updatedLog =
                                    trackerProv.logForDate(_selectedDateIso);
                                final updatedScore = trackerProv
                                    .progressScoreForLog(updatedLog);
                                final isFullRule = updatedScore >= 1.0;
                                SacredCelebrationOverlay.show(
                                  context,
                                  title: isFullRule
                                      ? 'أتممت قانونك اليوم! 👑'
                                      : 'الرب يتقبل صلاتك ☦️',
                                  subtitle: 'صلاة ${h.label}',
                                  badgeIcon: isFullRule
                                      ? Icons.emoji_events_rounded
                                      : Icons.church_rounded,
                                  isGrandMilestone: isFullRule,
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

                    if (rule.trackBible) ...[
                      _simpleHabitCard(
                        p: p,
                        icon: Icons.menu_book_rounded,
                        title: 'قراءة من الإنجيل',
                        subtitle: activeLog.bibleChaptersRead > 0
                            ? 'قرأت ${toArabicDigits('${activeLog.bibleChaptersRead}')} ${activeLog.bibleChaptersRead == 1 ? "أصحاح" : "أصحاحات"} ✓'
                            : 'اضغط ضغطة واحدة لما تقرأ حتى لو آيات بسيطة',
                        done: activeLog.bibleChaptersRead > 0,
                        onTap: () {
                          final wasDone = activeLog.bibleChaptersRead > 0;
                          trackerProv.toggleBibleForDate(_selectedDateIso);
                          if (!wasDone) {
                            SacredCelebrationOverlay.show(
                              context,
                              title: 'بارك الرب قراءتك اليوم ☦️',
                              subtitle: 'ورد الكتاب المقدس',
                              verse: '«سِرَاجٌ لِرِجْلِي كَلاَمُكَ وَنُورٌ لِسَبِيلِي»',
                              badgeIcon: Icons.menu_book_rounded,
                            );
                          } else {
                            HapticFeedback.selectionClick();
                          }
                        },
                        trailing: activeLog.bibleChaptersRead > 0
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _miniStepBtn(
                                    p: p,
                                    icon: Icons.remove_rounded,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      trackerProv.decrementBibleChaptersForDate(
                                        _selectedDateIso,
                                      );
                                    },
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                    ),
                                    child: Text(
                                      toArabicDigits(
                                        '${activeLog.bibleChaptersRead}',
                                      ),
                                      style: AppTypography.ui(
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
                                      trackerProv.incrementBibleChaptersForDate(
                                        _selectedDateIso,
                                      );
                                    },
                                  ),
                                ],
                              )
                            : null,
                      ),
                      const SizedBox(height: 10),
                    ],

                    if (rule.trackHeartPrayer) ...[
                      _simpleHabitCard(
                        p: p,
                        icon: Icons.self_improvement_rounded,
                        title: 'وقفة صلاة خاصة / خلوة',
                        subtitle: activeLog.personalPrayerMinutes > 0
                            ? 'وقفت قدام ربنا (${toArabicDigits('${activeLog.personalPrayerMinutes}')} دقايق) ✓'
                            : 'دقايق هادية من قلبك مع ربنا',
                        done: activeLog.personalPrayerMinutes > 0,
                        onTap: () {
                          final wasDone = activeLog.personalPrayerMinutes > 0;
                          trackerProv.toggleHeartPrayerForDate(_selectedDateIso);
                          if (!wasDone) {
                            SacredCelebrationOverlay.show(
                              context,
                              title: 'أجمل وقت هو وقتك مع ربنا 🕊️',
                              subtitle: 'خلوة وصلاة خاصة',
                              verse: '«أَبُوكَ الَّذِي يَرَى فِي الْخَفَاءِ يُجَازِيكَ عَلاَنِيَةً»',
                              badgeIcon: Icons.self_improvement_rounded,
                            );
                          } else {
                            HapticFeedback.lightImpact();
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                    ],

                    if (rule.trackMetanoias) ...[
                      _simpleHabitCard(
                        p: p,
                        icon: Icons.spa_rounded,
                        title: 'صلاة يسوع / مطانيات',
                        subtitle: activeLog.metanoiasCount > 0
                            ? 'تمت بسلام ✓'
                            : 'يا ربي يسوع المسيح ارحمني',
                        done: activeLog.metanoiasCount > 0,
                        onTap: () {
                          final wasDone = activeLog.metanoiasCount > 0;
                          trackerProv.toggleMetanoiasForDate(_selectedDateIso);
                          if (!wasDone) {
                            SacredCelebrationOverlay.show(
                              context,
                              title: 'الرب يقبل اتضاعك وصلاتك ☦️',
                              subtitle: 'صلاة يسوع والمطانيات',
                              verse: '«يَا رَبِّي يَسُوعَ الْمَسِيحِ ابْنَ اللهِ، ارْحَمْنِي أَنَا الْخَاطِئَ»',
                              badgeIcon: Icons.spa_rounded,
                            );
                          } else {
                            HapticFeedback.lightImpact();
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                    ],

                    if (rule.trackFasting) ...[
                      _simpleHabitCard(
                        p: p,
                        icon: Icons.restaurant_outlined,
                        title: 'الصوم والضبط',
                        subtitle:
                            activeLog.keptFasting ? 'تم بسلام ✓' : 'حسب طقس اليوم',
                        done: activeLog.keptFasting,
                        onTap: () {
                          final wasDone = activeLog.keptFasting;
                          trackerProv.toggleFastingForDate(_selectedDateIso);
                          if (!wasDone) {
                            SacredCelebrationOverlay.show(
                              context,
                              title: 'صوم مقبول بنعمة ربنا ✨',
                              subtitle: 'الصوم وضبط النفس',
                              verse: '«لَيْسَ بِالْخُبْزِ وَحْدَهُ يَحْيَا الإِنْسَانُ، بَلْ بِكُلِّ كَلِمَةٍ تَخْرُجُ مِنْ فَمِ اللهِ»',
                              badgeIcon: Icons.restaurant_rounded,
                            );
                          } else {
                            HapticFeedback.lightImpact();
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                    ],

                    if (rule.trackCommunion) ...[
                      _simpleHabitCard(
                        p: p,
                        icon: Icons.church_rounded,
                        title: 'التناول المقدس',
                        subtitle: activeLog.tookCommunion
                            ? 'اتناولت — بركة ونعمة ✓'
                            : 'اضغط لو حضرت قداس وتناولت',
                        done: activeLog.tookCommunion,
                        onTap: () {
                          final wasDone = activeLog.tookCommunion;
                          trackerProv.toggleCommunionForDate(_selectedDateIso);
                          if (!wasDone) {
                            SacredCelebrationOverlay.show(
                              context,
                              title: 'مبروك نعمة التناول المقدس 👑',
                              subtitle: 'الأسرار الإلهية المقدسة',
                              verse: '«مَنْ يَأْكُلُ جَسَدِي وَيَشْرَبُ دَمِي يَثْبُتُ فِيَّ وَأَنَا فِيهِ»',
                              badgeIcon: Icons.church_rounded,
                              isGrandMilestone: true,
                            );
                          } else {
                            HapticFeedback.lightImpact();
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                    ],

                    if (rule.trackCharity) ...[
                      _simpleHabitCard(
                        p: p,
                        icon: Icons.volunteer_activism_rounded,
                        title: 'عمل محبة النهاردة',
                        subtitle: activeLog.actsOfCharity
                            ? 'فرحت قلب حد ✓'
                            : 'كلمة طيبة أو مساعدة بسيطة',
                        done: activeLog.actsOfCharity,
                        onTap: () {
                          final wasDone = activeLog.actsOfCharity;
                          trackerProv.toggleCharityForDate(_selectedDateIso);
                          if (!wasDone) {
                            SacredCelebrationOverlay.show(
                              context,
                              title: 'فرّحت قلب المسيح النهاردة ❤️',
                              subtitle: 'عمل محبة وخير',
                              verse: '«بِمَا أَنَّكُمْ فَعَلْتُمُوهُ بِأَحَدِ إِخْوَتِي هؤُلاَءِ الأَصَاغِرِ، فَبِي فَعَلْتُمْ»',
                              badgeIcon: Icons.volunteer_activism_rounded,
                            );
                          } else {
                            HapticFeedback.lightImpact();
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                    ],

                    // Quick shortcuts: Open Agpeya / Open Prayer Rope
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
                              side: BorderSide(color: p.goldBorder),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: Icon(Icons.auto_stories_rounded,
                                size: 16, color: p.gold),
                            label: Text(
                              'صلّي الأجبية',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.ui(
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
                              side: BorderSide(color: p.goldBorder),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: Icon(Icons.spa_rounded, size: 16, color: p.gold),
                            label: Text(
                              'صلاة يسوع',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.ui(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Optional Extras Collapsible
                    _buildOptionalExtrasCard(
                      p: p,
                      rule: rule,
                      activeLog: activeLog,
                      extraHours: extraHours,
                      trackerProv: trackerProv,
                    ),

                    const SizedBox(height: 18),

                    // 5. ILLUMINATED ENCRYPTED DAILY JOURNAL («كلمة لربنا النهاردة»)
                    _buildEncryptedJournalCard(
                      p: p,
                      isViewingToday: isViewingToday,
                      trackerProv: trackerProv,
                    ),

                    if (pastNotes.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _buildPastMemoriesSection(p, pastNotes),
                    ],

                    const SizedBox(height: 18),

                    // 6. PERSONAL PRAYER REQUESTS & ANSWERED PRAYERS VAULT («طلبات واستجابات ربنا»)
                    _buildPrayerRequestsVault(
                      p: p,
                      activeRequests: activeRequests,
                      answeredRequests: answeredRequests,
                      trackerProv: trackerProv,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSanctuaryHeroCard({
    required AppPalette p,
    required String firstName,
    required String copticFormatted,
    required DailyEncouragementMessage dailyMsg,
    required double progress,
    required int doneCount,
    required int totalCount,
    required int streak,
    required bool ruleCompleted,
    required SpiritualTrackerProvider trackerProv,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFEAC774).withValues(alpha: ruleCompleted ? 0.72 : 0.45),
          width: ruleCompleted ? 1.4 : 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF050A18).withValues(alpha: p.isDark ? 0.50 : 0.18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Stack(
          children: [
            Positioned.fill(
              child: SafeAssetImage(
                'assets/images/home_spiritual_notebook.jpg',
                fit: BoxFit.cover,
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    stops: const [0.0, 0.55, 1.0],
                    colors: [
                      const Color(0xFF0B142B).withValues(alpha: 0.92),
                      const Color(0xFF101D3D).withValues(alpha: 0.84),
                      const Color(0xFF091124).withValues(alpha: 0.92),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SanctuaryLampWidget(brightness: progress, size: 58),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              firstName.isNotEmpty
                                  ? 'رسالة تشجيع ليك النهاردة يا $firstName ✨'
                                  : 'رسالة تشجيع لقلبك النهاردة ✨',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.ui(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFFF3D891),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              dailyMsg.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.sacred(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFFFAF6EE),
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              copticFormatted,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.ui(
                                fontSize: 11,
                                color: const Color(0xFFAEC0E0),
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
                        icon: const Icon(
                          Icons.refresh_rounded,
                          color: Color(0xFFEAC774),
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    dailyMsg.body,
                    style: AppTypography.ui(
                      fontSize: 12.5,
                      color: const Color(0xFFDCE5F5),
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Progress Ring + Streak & Sanctuary Quick Actions
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A1328).withValues(alpha: 0.56),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFFEAC774).withValues(alpha: 0.28),
                      ),
                    ),
                    child: Row(
                      children: [
                        AnimatedProgressRing(
                          completed: doneCount,
                          total: totalCount,
                          size: 68,
                          label: 'قانوني',
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ruleCompleted
                                    ? 'قنديلك منوّر بسلام اليوم ☦'
                                    : (streak > 0
                                        ? 'مواظبتك: ${toArabicDigits('$streak')} ${streak == 1 ? "يوم" : "أيام"} بنعمة ربنا'
                                        : 'ابدأ بخطوة واحدة هادية مع ربنا'),
                                style: AppTypography.ui(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: ruleCompleted
                                      ? const Color(0xFF7BE0A8)
                                      : const Color(0xFFFAF6EE),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'أنجزت ${toArabicDigits('$doneCount من $totalCount')} (${toArabicDigits('${(progress * 100).round()}')}٪)',
                                style: AppTypography.ui(
                                  fontSize: 11.5,
                                  color: const Color(0xFFC5D3EC),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 7,
                                runSpacing: 6,
                                children: [
                                  _heroMiniAction(
                                    icon: Icons.air_rounded,
                                    label: 'خلوة دقيقتين',
                                    onTap: () => QuietJesusPrayerSheet.show(
                                      context,
                                      onCompletedMinutes: (mins) {
                                        trackerProv
                                            .addPersonalPrayerMinutesForDate(
                                          _selectedDateIso,
                                          mins,
                                        );
                                        SacredCelebrationOverlay.show(
                                          context,
                                          title: 'الرب يتقبل خلوتك ☦',
                                          subtitle:
                                              'تم تسجيل ${toArabicDigits('$mins')} دقايق هدوء وصلاة',
                                        );
                                      },
                                    ),
                                  ),
                                  _heroMiniAction(
                                    icon: Icons.insights_rounded,
                                    label: 'ملخص الشهر',
                                    onTap: () => PreConfessionMirrorSheet.show(
                                      context,
                                      summary:
                                          trackerProv.getLast30DaysSummary(),
                                      onOpenConscienceExam: () =>
                                          Navigator.push(
                                        context,
                                        luxeRoute(const ConscienceExamView()),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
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

  Widget _heroMiniAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFEAC774).withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFFEAC774).withValues(alpha: 0.48),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.5, color: const Color(0xFFF6DF9E)),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTypography.ui(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: const Color(0xFFF6DF9E),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInteractiveCalendarCard({
    required AppPalette p,
    required List<SpiritualLog> weekLogs,
    required List<SpiritualLog> monthLogs,
    required String todayIso,
    required bool isViewingToday,
    required SpiritualTrackerProvider trackerProv,
  }) {
    final activeMonthDays = monthLogs.where((l) => l.hasAnyActivity).length;

    return Container(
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
              Icon(Icons.calendar_month_rounded, size: 17, color: p.gold),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  _showMonthlyGrid
                      ? 'شهرك مع ربنا (${toArabicDigits('$activeMonthDays')} يوم مضيء)'
                      : 'أسبوعك مع ربنا (اضغط أي يوم للتسجيل)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.ui(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _showMonthlyGrid = !_showMonthlyGrid);
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: p.goldSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: p.goldBorder),
                  ),
                  child: Text(
                    _showMonthlyGrid ? 'الأسبوع' : 'الشهر كامل',
                    style: AppTypography.ui(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: p.gold,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (!isViewingToday) ...[
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => _selectDate(todayIso, trackerProv),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: p.goldSoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.gold.withValues(alpha: 0.45)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.history_rounded, size: 15, color: p.gold),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'أنت تعرض يوم ${_friendlyArabicDate(_selectedDateIso)} — اضغط هنا للرجوع لليوم',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.ui(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: p.gold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (!_showMonthlyGrid)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(weekLogs.length, (i) {
                final log = weekLogs[i];
                final active = log.hasAnyActivity;
                final isToday = log.date == todayIso;
                final isSelected = log.date == _selectedDateIso;
                final parsed = DateTime.tryParse(log.date) ?? DateTime.now();
                final dayLabel =
                    isToday ? 'اليوم' : _arabicWeekdaysShort[parsed.weekday - 1];
                return GestureDetector(
                  onTap: () => _selectDate(log.date, trackerProv),
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: active
                              ? p.gold
                              : (isSelected ? p.goldSoft : p.surfaceSubtle),
                          border: Border.all(
                            color: isSelected
                                ? p.gold
                                : (active ? p.gold : p.border),
                            width: isSelected ? 2.2 : 1,
                          ),
                          boxShadow: active
                              ? [
                                  BoxShadow(
                                    color: p.gold.withValues(alpha: 0.28),
                                    blurRadius: 8,
                                  ),
                                ]
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          toArabicDigits('${parsed.day}'),
                          style: AppTypography.ui(
                            fontSize: 12,
                            color: active
                                ? const Color(0xFF0A1224)
                                : (isSelected ? p.gold : p.inkMuted),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        dayLabel,
                        style: AppTypography.ui(
                          fontSize: 10.5,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w600,
                          color: isSelected ? p.gold : p.inkMuted,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            )
          else
            _buildFullMonthCalendar(
              p: p,
              monthLogs: monthLogs,
              todayIso: todayIso,
              trackerProv: trackerProv,
            ),
        ],
      ),
    );
  }

  Widget _buildFullMonthCalendar({
    required AppPalette p,
    required List<SpiritualLog> monthLogs,
    required String todayIso,
    required SpiritualTrackerProvider trackerProv,
  }) {
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month);
    final canGoNext = _focusedMonth.isBefore(currentMonth);
    final first = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    // Columns start on Saturday (Egyptian calendar convention).
    final leadingBlanks = (first.weekday + 1) % 7;
    final copticStart = CopticCalendarService.todayCivil(first);
    final copticEnd = CopticCalendarService.todayCivil(
      DateTime(_focusedMonth.year, _focusedMonth.month, monthLogs.length),
    );
    final copticRange = copticStart.monthName == copticEnd.monthName
        ? '${copticStart.monthName} ${toArabicDigits('${copticStart.year}')} ش'
        : '${copticStart.monthName} – ${copticEnd.monthName} ${toArabicDigits('${copticEnd.year}')} ش';

    void shiftMonth(int delta) {
      HapticFeedback.selectionClick();
      setState(() {
        _focusedMonth =
            DateTime(_focusedMonth.year, _focusedMonth.month + delta);
      });
    }

    Future<void> pickDate() async {
      HapticFeedback.selectionClick();
      final selected = DateTime.tryParse(_selectedDateIso) ?? now;
      final picked = await showDatePicker(
        context: context,
        initialDate: selected.isAfter(now) ? now : selected,
        firstDate: DateTime(now.year - 5),
        lastDate: now,
        helpText: 'اختر أي يوم من نوتتك',
        cancelText: 'إلغاء',
        confirmText: 'افتح اليوم',
      );
      if (picked == null || !mounted) return;
      setState(() => _focusedMonth = DateTime(picked.year, picked.month));
      _selectDate(DateFormat('yyyy-MM-dd').format(picked), trackerProv);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Month navigator: ‹ previous | month & year (+ Coptic) | next ›
        Row(
          children: [
            IconButton(
              tooltip: 'الشهر السابق',
              visualDensity: VisualDensity.compact,
              onPressed: () => shiftMonth(-1),
              icon: Icon(Icons.chevron_right_rounded, color: p.gold),
            ),
            Expanded(
              child: GestureDetector(
                onTap: pickDate,
                child: Column(
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            '${_arabicMonths[_focusedMonth.month - 1]} ${toArabicDigits('${_focusedMonth.year}')}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.ui(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.event_rounded, size: 15, color: p.gold),
                      ],
                    ),
                    Text(
                      copticRange,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.ui(
                        fontSize: 10.5,
                        color: p.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: 'الشهر التالي',
              visualDensity: VisualDensity.compact,
              onPressed: canGoNext ? () => shiftMonth(1) : null,
              icon: Icon(
                Icons.chevron_left_rounded,
                color: canGoNext ? p.gold : p.border,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        // Weekday headers
        Row(
          children: _arabicCalendarColumns
              .map(
                (d) => Expanded(
                  child: Text(
                    d,
                    textAlign: TextAlign.center,
                    style: AppTypography.ui(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: p.inkMuted,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 6),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 1.0,
          ),
          itemCount: leadingBlanks + monthLogs.length,
          itemBuilder: (_, idx) {
            if (idx < leadingBlanks) return const SizedBox.shrink();
            final log = monthLogs[idx - leadingBlanks];
            final parsed = DateTime.tryParse(log.date) ?? now;
            final isFuture = log.date.compareTo(todayIso) > 0;
            final isToday = log.date == todayIso;
            final active = log.hasAnyActivity;
            final isSelected = log.date == _selectedDateIso;
            final score = trackerProv.progressScoreForLog(log);
            final strong = active && score >= 1.0;
            return GestureDetector(
              onTap: isFuture ? null : () => _selectDate(log.date, trackerProv),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: active
                      ? p.gold.withValues(alpha: strong ? 0.92 : 0.45)
                      : p.surfaceSubtle
                          .withValues(alpha: isFuture ? 0.4 : 1.0),
                  border: Border.all(
                    color: isSelected
                        ? p.gold
                        : (isToday
                            ? p.gold.withValues(alpha: 0.7)
                            : (active ? p.goldBorder : p.border)),
                    width: isSelected ? 1.8 : (isToday ? 1.4 : 0.9),
                  ),
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      toArabicDigits('${parsed.day}'),
                      style: AppTypography.ui(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: strong
                            ? const Color(0xFF0A1224)
                            : (isFuture ? p.inkMuted : p.ink),
                      ),
                    ),
                    if (active)
                      Icon(
                        Icons.check_rounded,
                        size: 10,
                        color: strong ? const Color(0xFF0A1224) : p.gold,
                      )
                    else if (isToday)
                      Container(
                        width: 4,
                        height: 4,
                        margin: const EdgeInsets.only(top: 2),
                        decoration: BoxDecoration(
                          color: p.gold,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Text(
          'اليوم المختار: ${_fullDualDate(DateTime.tryParse(_selectedDateIso) ?? now)}',
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.ui(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: p.gold,
          ),
        ),
      ],
    );
  }

  Widget _buildHeartMoodSection({
    required AppPalette p,
    required SpiritualLog activeLog,
    required HeartMoodItem? selectedMood,
    required SpiritualTrackerProvider trackerProv,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selectedMood != null
              ? selectedMood.accent.withValues(alpha: 0.50)
              : p.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.favorite_outline_rounded, size: 18, color: p.gold),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'حالة قلبي النهاردة إيه؟',
                  style: AppTypography.ui(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                  ),
                ),
              ),
              Text(
                'كلمة تعزية فورية',
                style: AppTypography.ui(fontSize: 11, color: p.inkMuted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: kSpiritualHeartMoods.map((m) {
              final sel = activeLog.heartMood == m.id;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  trackerProv.setHeartMoodForDate(_selectedDateIso, m.id);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  decoration: BoxDecoration(
                    color: sel
                        ? m.accent.withValues(alpha: p.isDark ? 0.26 : 0.20)
                        : p.surfaceSubtle,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: sel ? m.accent : p.border,
                      width: sel ? 1.3 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(m.icon, size: 15, color: sel ? m.accent : p.inkMuted),
                      const SizedBox(width: 5),
                      Text(
                        m.label,
                        style: AppTypography.ui(
                          fontSize: 12,
                          fontWeight: sel ? FontWeight.w700 : FontWeight.w600,
                          color: sel ? p.ink : p.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          if (selectedMood != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: selectedMood.accent
                    .withValues(alpha: p.isDark ? 0.11 : 0.09),
                borderRadius: BorderRadius.circular(14),
                border: Border(
                  right: BorderSide(color: selectedMood.accent, width: 3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    selectedMood.verse,
                    style: AppTypography.sacred(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '«${selectedMood.patristicWord}»',
                    style: AppTypography.ui(
                      fontSize: 12.2,
                      color: p.inkSecondary,
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '— ${selectedMood.fatherName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.ui(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: selectedMood.accent,
                          ),
                        ),
                      ),
                      if (selectedMood.id == 'anxious' ||
                          selectedMood.id == 'tired')
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          onPressed: () => QuietJesusPrayerSheet.show(
                            context,
                            onCompletedMinutes: (mins) {
                              trackerProv.addPersonalPrayerMinutesForDate(
                                _selectedDateIso,
                                mins,
                              );
                            },
                          ),
                          icon: Icon(
                            Icons.air_rounded,
                            size: 14,
                            color: selectedMood.accent,
                          ),
                          label: Text(
                            'دقيقتين هدوء',
                            style: AppTypography.ui(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: selectedMood.accent,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOptionalExtrasCard({
    required AppPalette p,
    required SpiritualRule rule,
    required SpiritualLog activeLog,
    required List<({String id, String label, String hint})> extraHours,
    required SpiritualTrackerProvider trackerProv,
  }) {
    return Container(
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
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                      style: AppTypography.ui(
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
                      style: AppTypography.ui(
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
                        final done =
                            activeLog.completedAgpeyaHourIds.contains(h.id);
                        return FilterChip(
                          selected: done,
                          showCheckmark: true,
                          checkmarkColor: p.onAccent,
                          selectedColor: p.accent,
                          backgroundColor: p.surfaceSubtle,
                          side: BorderSide(color: done ? p.accent : p.border),
                          label: Text(
                            h.label,
                            style: AppTypography.ui(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: done ? p.onAccent : p.ink,
                            ),
                          ),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            trackerProv.toggleAgpeyaHourForDate(
                              _selectedDateIso,
                              h.id,
                            );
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
                          done: activeLog.bibleChaptersRead > 0,
                          onTap: () =>
                              trackerProv.toggleBibleForDate(_selectedDateIso),
                        ),
                      if (!rule.trackHeartPrayer)
                        _extraToggleChip(
                          p: p,
                          label: 'خلوة / صلاة خاصة',
                          done: activeLog.personalPrayerMinutes > 0,
                          onTap: () => trackerProv
                              .toggleHeartPrayerForDate(_selectedDateIso),
                        ),
                      if (!rule.trackMetanoias)
                        _extraToggleChip(
                          p: p,
                          label: 'صلاة يسوع / مطانيات',
                          done: activeLog.metanoiasCount > 0,
                          onTap: () => trackerProv
                              .toggleMetanoiasForDate(_selectedDateIso),
                        ),
                      if (!rule.trackCommunion)
                        _extraToggleChip(
                          p: p,
                          label: 'التناول المقدس',
                          done: activeLog.tookCommunion,
                          onTap: () => trackerProv
                              .toggleCommunionForDate(_selectedDateIso),
                        ),
                      if (!rule.trackFasting)
                        _extraToggleChip(
                          p: p,
                          label: 'الصوم',
                          done: activeLog.keptFasting,
                          onTap: () => trackerProv
                              .toggleFastingForDate(_selectedDateIso),
                        ),
                      if (!rule.trackCharity)
                        _extraToggleChip(
                          p: p,
                          label: 'عمل محبة',
                          done: activeLog.actsOfCharity,
                          onTap: () => trackerProv
                              .toggleCharityForDate(_selectedDateIso),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEncryptedJournalCard({
    required AppPalette p,
    required bool isViewingToday,
    required SpiritualTrackerProvider trackerProv,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.goldBorder),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              right: BorderSide(color: p.gold, width: 4.5),
            ),
          ),
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CopticCross(size: 16, color: p.gold),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isViewingToday
                          ? 'كلمة لربنا النهاردة'
                          : 'كلمة لربنا يوم ${_friendlyArabicDate(_selectedDateIso)}',
                      style: AppTypography.sacred(
                        fontSize: 20,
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
                        Icon(Icons.lock_rounded, size: 11, color: p.gold),
                        const SizedBox(width: 3),
                        Text(
                          'مشفّرة محلياً',
                          style: AppTypography.ui(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: p.gold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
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
                          style: AppTypography.ui(
                            fontSize: 10.8,
                            color: p.inkSecondary,
                          ),
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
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
                maxLines: 4,
                style: AppTypography.sacred(
                  fontSize: 17.5,
                  color: p.ink,
                  height: 1.65,
                ),
                decoration: InputDecoration(
                  hintText: 'اكتب شكر بسيط، أو طلبة، أو كلام من قلبك لربنا...',
                  hintStyle: AppTypography.ui(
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
                            style: AppTypography.ui(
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
                      trackerProv.updateReflectionNoteForDate(
                        _selectedDateIso,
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
                      minimumSize: const Size(0, 42),
                      backgroundColor: p.gold,
                      foregroundColor: const Color(0xFF0A1224),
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
                      style: AppTypography.ui(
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
      ),
    );
  }

  Widget _buildPastMemoriesSection(AppPalette p, List<SpiritualLog> pastNotes) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'ذكرياتي الروحية السابقة',
          style: AppTypography.ui(
            fontSize: 13.5,
            fontWeight: FontWeight.bold,
            color: p.gold,
          ),
        ),
        const SizedBox(height: 8),
        ...pastNotes.take(4).map((entry) {
          final moodObj = findHeartMoodById(entry.heartMood);
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: p.surfaceSubtle,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _friendlyArabicDate(entry.date),
                      style: AppTypography.ui(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: p.gold,
                      ),
                    ),
                    if (moodObj != null) ...[
                      const SizedBox(width: 8),
                      Icon(moodObj.icon, size: 13, color: moodObj.accent),
                      const SizedBox(width: 3),
                      Text(
                        moodObj.label,
                        style: AppTypography.ui(
                          fontSize: 10.5,
                          color: moodObj.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  entry.reflectionNote,
                  style: AppTypography.sacred(
                    fontSize: 16.5,
                    color: p.ink,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildPrayerRequestsVault({
    required AppPalette p,
    required List<PersonalPrayerRequest> activeRequests,
    required List<PersonalPrayerRequest> answeredRequests,
    required SpiritualTrackerProvider trackerProv,
  }) {
    final visibleList =
        _showAnsweredPrayers ? answeredRequests : activeRequests;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.goldBorder.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: p.goldSoft,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: p.goldBorder),
                ),
                child: Icon(Icons.auto_awesome_rounded, color: p.gold, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'طلبات واستجابات ربنا',
                      style: AppTypography.sacred(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                    Text(
                      'سجّل طلباتك الخاصة وافتكر استجابات ربنا معاك بالشكر',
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
              const SizedBox(width: 6),
              IconButton.filledTonal(
                tooltip: 'أضف طلبة جديدة',
                style: IconButton.styleFrom(
                  backgroundColor: p.goldSoft,
                  foregroundColor: p.gold,
                ),
                onPressed: () =>
                    _openAddPrayerRequestSheet(context, trackerProv),
                icon: const Icon(Icons.add_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Active vs Answered Toggle
          Row(
            children: [
              Expanded(
                child: _vaultTabPill(
                  p: p,
                  label:
                      'طلبات مرفوعة (${toArabicDigits('${activeRequests.length}')})',
                  selected: !_showAnsweredPrayers,
                  onTap: () => setState(() => _showAnsweredPrayers = false),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _vaultTabPill(
                  p: p,
                  label:
                      'استجابات وشكر (${toArabicDigits('${answeredRequests.length}')})',
                  selected: _showAnsweredPrayers,
                  onTap: () => setState(() => _showAnsweredPrayers = true),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          if (visibleList.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              decoration: BoxDecoration(
                color: p.surfaceSubtle,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.border),
              ),
              child: Column(
                children: [
                  Text(
                    _showAnsweredPrayers
                        ? 'لما ربنا يستجيب لأي طلبة وتضغط «ربنا استجاب ✓» هتتحفظ هنا كشهادة شكر تفرح قلبك دايماً.'
                        : 'اكتب أي طلبة في قلبك لربنا — مشفّرة ومحفوظة على موبايلك بس.',
                    textAlign: TextAlign.center,
                    style: AppTypography.ui(
                      fontSize: 12,
                      color: p.inkSecondary,
                      height: 1.55,
                    ),
                  ),
                  if (!_showAnsweredPrayers) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () =>
                          _openAddPrayerRequestSheet(context, trackerProv),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: p.goldBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: Icon(Icons.add_rounded, size: 17, color: p.gold),
                      label: Text(
                        'أضف طلبة لربنا',
                        style: AppTypography.ui(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: p.gold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            )
          else
            for (final req in visibleList)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: req.isAnswered
                      ? p.sage.withValues(alpha: p.isDark ? 0.14 : 0.10)
                      : p.surfaceSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: req.isAnswered
                        ? p.sage.withValues(alpha: 0.45)
                        : p.border,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          req.isAnswered
                              ? Icons.verified_rounded
                              : Icons.favorite_outline_rounded,
                          size: 17,
                          color: req.isAnswered ? p.sage : p.gold,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            req.text,
                            style: AppTypography.ui(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: p.ink,
                              height: 1.45,
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 17,
                            color: p.inkMuted,
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            trackerProv.deletePrayerRequest(req.id);
                          },
                        ),
                      ],
                    ),
                    if (req.isAnswered &&
                        req.thanksgivingNote.trim().isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        'شكر: «${req.thanksgivingNote}»',
                        style: AppTypography.sacred(
                          fontSize: 15.5,
                          color: p.sage,
                          height: 1.4,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          req.isAnswered
                              ? 'استجابة بتاريخ ${req.answeredDate ?? req.createdDate}'
                              : 'مرفوعة منذ ${req.createdDate}',
                          style: AppTypography.ui(
                            fontSize: 10.5,
                            color: p.inkMuted,
                          ),
                        ),
                        const Spacer(),
                        if (!req.isAnswered)
                          GestureDetector(
                            onTap: () => _openMarkAnsweredDialog(
                              context,
                              trackerProv,
                              req,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: p.goldSoft,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: p.goldBorder),
                              ),
                              child: Text(
                                'ربنا استجاب ✓',
                                style: AppTypography.ui(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: p.gold,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _vaultTabPill({
    required AppPalette p,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? p.gold : p.surfaceSubtle,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? p.gold : p.border),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.ui(
            fontSize: 11.5,
            fontWeight: FontWeight.bold,
            color: selected ? const Color(0xFF0A1224) : p.inkSecondary,
          ),
        ),
      ),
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
        duration: const Duration(milliseconds: 220),
        constraints: const BoxConstraints(minWidth: 144),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: done ? p.goldSoft : p.surfaceElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: done ? p.gold : p.border,
            width: done ? 1.4 : 1,
          ),
          boxShadow: done
              ? [
                  BoxShadow(
                    color: p.gold.withValues(alpha: 0.16),
                    blurRadius: 12,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              done
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: done ? p.gold : p.inkMuted,
              size: 22,
            ),
            const SizedBox(width: 9),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.ui(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                  ),
                ),
                Text(
                  done ? 'تمت ✓' : hint,
                  style: AppTypography.ui(
                    fontSize: 10.5,
                    color: done ? p.gold : p.inkMuted,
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
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: done ? p.goldSoft : p.surfaceElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: done ? p.gold : p.border,
            width: done ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              done
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: done ? p.gold : p.inkMuted,
              size: 23,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 15, color: p.gold),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.ui(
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
                    style: AppTypography.ui(
                      fontSize: 11.2,
                      color: done ? p.gold : p.inkMuted,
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
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: p.border),
        ),
        child: Icon(icon, size: 16, color: p.gold),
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
        style: AppTypography.ui(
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
        style: AppTypography.ui(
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
      activeThumbColor: p.gold,
      title: Text(
        label,
        style: AppTypography.ui(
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
