import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/services/confession_queue_engine.dart';
import '../../core/services/confession_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/diocese_church_picker.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/priest_qr_poster_sheet.dart';
import '../../core/widgets/sacred_section_banner.dart';
import '../../models/confession_models.dart';
import '../onboarding/auth_view.dart';

/// Priest Confessions & Private Code Center («إدارة الاعترافات والكود الخاص»):
/// Private-Code & QR-Only Model (ZERO admin wait, ZERO public directory!):
///   1) Fixed Private Confession Code (`AB-XXXX`) + Printable QR Card -> works IMMEDIATELY!
///   2) Open-Start-Time Confession Session Publisher + Live Attendee Lists + Privacy-First Inbox
///   3) Abouna's Private Confessors Table («جدول معترفين قدس أبونا»)
class PriestDashboardView extends StatefulWidget {
  final bool embeddedInShell;
  const PriestDashboardView({super.key, this.embeddedInShell = false});

  @override
  State<PriestDashboardView> createState() => _PriestDashboardViewState();
}

class _PriestDashboardViewState extends State<PriestDashboardView> {
  final ConfessionService _service = ConfessionService();
  final StorageService _storage = StorageService();

  final TextEditingController _nameCtrl = TextEditingController();

  String _titlePrefix = 'القس';
  String _selectedDiocese = CopticDiocesesCatalog.dioceses.first;
  String _selectedChurch =
      CopticDiocesesCatalog.churchesFor(CopticDiocesesCatalog.dioceses.first).first;
  bool _submittingForm = false;
  bool _editingProfile = false;
  bool _prefilledFromProfile = false;
  bool _syncedPrivateCode = false;
  String? _advancingSessionId;
  String _localCode = '';
  String _confessorsQuery = '';
  String _confessorsFilter = 'all'; // 'all' | 'due' | 'done'

  static const List<String> _arWeekdays = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];
  static const List<String> _arMonths = [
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

  @override
  void initState() {
    super.initState();
    _initLocalCode();
    _service.startPriestRealtimeAlertListener();
  }

  Future<void> _initLocalCode() async {
    final code = await _service.ensureLocalPrivateCode();
    if (mounted) setState(() => _localCode = code);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  String _formatArDate(DateTime d) {
    final wd = _arWeekdays[(d.weekday - 1).clamp(0, 6)];
    final mo = _arMonths[(d.month - 1).clamp(0, 11)];
    return '$wd ${d.day} $mo';
  }

  String _formatArTime(TimeOfDay t) {
    final isPm = t.hour >= 12;
    final h12 = t.hour == 0 ? 12 : (t.hour > 12 ? t.hour - 12 : t.hour);
    final minStr = t.minute.toString().padLeft(2, '0');
    return '$h12:$minStr ${isPm ? 'مساءً' : 'صباحاً'}';
  }

  void _prefillForm(PriestProfile? profile) {
    if (_prefilledFromProfile) return;
    _prefilledFromProfile = true;
    if (profile != null) {
      _titlePrefix = profile.titlePrefix == 'القمص' ? 'القمص' : 'القس';
      _nameCtrl.text = profile.displayName;
      if (CopticDiocesesCatalog.dioceses.contains(profile.diocese)) {
        _selectedDiocese = profile.diocese;
      }
      _selectedChurch = profile.church.isNotEmpty
          ? profile.church
          : CopticDiocesesCatalog.churchesFor(_selectedDiocese).first;
    } else {
      _titlePrefix = _storage.getPriestTitlePrefix();
      if (_storage.hasCustomUserName()) _nameCtrl.text = _storage.getUserName();
      final d = _storage.getPriestDiocese();
      if (CopticDiocesesCatalog.dioceses.contains(d)) _selectedDiocese = d;
      final savedC = _storage.getPriestChurch();
      _selectedChurch = savedC.isNotEmpty
          ? savedC
          : CopticDiocesesCatalog.churchesFor(_selectedDiocese).first;
    }
  }

  Future<void> _submitProfile() async {
    HapticFeedback.lightImpact();
    setState(() => _submittingForm = true);
    final (ok, msg) = await _service.submitOrUpdatePriestVerification(
      titlePrefix: _titlePrefix,
      displayName: _nameCtrl.text,
      diocese: _selectedDiocese,
      church: _selectedChurch,
    );
    final refreshedCode = await _service.ensureLocalPrivateCode();
    if (!mounted) return;
    setState(() {
      _submittingForm = false;
      _localCode = refreshedCode;
      if (ok) _editingProfile = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg, style: GoogleFonts.cairo())),
    );
  }

  void _showCodesExplainerSheet() {
    final p = context.palette;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: p.border)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: p.border, borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'كيف يعمل الكود الخاص والـ QR ببساطة؟',
              style: GoogleFonts.amiri(fontSize: 23, fontWeight: FontWeight.bold, color: p.ink),
            ),
            const SizedBox(height: 12),
            _explainerRow(
              p,
              '١',
              'كود أولاد الاعتراف (مثال: AB-4829) — خاص ويعمل فوراً',
              'بمجرد حفظ اسم قدسك وكنيستك يتفعّل الكود وكارت الـ QR فوراً. ابعته لأولادك على جروب واتساب أو اطبع كارت الـ QR على باب المكتب.',
            ),
            const SizedBox(height: 10),
            _explainerRow(
              p,
              '٢',
              'خصوصية ١٠٠٪ بدون دليل عام أو أدمن',
              'حساب قدسك مخفي تماماً عن أي غريب ولا يظهر في أي بحث عام — محدش بيوصل لمواعيد قدسك غير أولادك اللي معاهم الكود بتاعك بس.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _explainerRow(AppPalette p, String num, String title, String body) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surfaceSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(color: p.gold, shape: BoxShape.circle),
            child: Center(
              child: Text(
                num,
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF19130A),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.bold, color: p.ink),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: GoogleFonts.cairo(fontSize: 11.8, color: p.inkSecondary, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openPublishSessionSheet(PriestProfile priest) {
    final p = context.palette;
    DateTime pickedDate = DateTime.now().add(const Duration(days: 1));
    TimeOfDay pickedTime = const TimeOfDay(hour: 16, minute: 0);
    bool hasEndTime = true;
    TimeOfDay pickedEndTime = const TimeOfDay(hour: 18, minute: 0); // لغاية الساعة ٦:٠٠ مساءً
    bool repeatWeekly = false; // جدول أسبوعي ثابت (ينشر ٤ أسابيع جاية تلقائياً)
    String audienceGroup = 'عام للكل';
    bool unlimited = true;
    final capCtrl = TextEditingController(text: '15');
    final locationCtrl = TextEditingController();
    bool publishing = false;

    const audienceOptions = [
      'عام للكل',
      'الشباب',
      'الأسر والمتزوجين',
      'كبار السن والمرضى',
      'إعدادي وثانوي',
    ];

    const endPresets = <(String, TimeOfDay)>[
      ('٦:٠٠ م', TimeOfDay(hour: 18, minute: 0)),
      ('٧:٠٠ م', TimeOfDay(hour: 19, minute: 0)),
      ('٨:٠٠ م', TimeOfDay(hour: 20, minute: 0)),
      ('٩:٠٠ م', TimeOfDay(hour: 21, minute: 0)),
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(top: BorderSide(color: p.border)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: p.border, borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'فتح ميعاد اعترافات جديد',
                    style: GoogleFonts.amiri(fontSize: 23, fontWeight: FontWeight.bold, color: p.ink),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'قدسك تختار اليوم وساعة البداية، وتقدر تحدد «لغاية الساعة كام» (زي لغاية ٦ مساءً) أو تخليه مفتوح.',
                    style: GoogleFonts.cairo(fontSize: 12.5, color: p.inkSecondary, height: 1.5),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final d = await showDatePicker(
                              context: ctx,
                              initialDate: pickedDate,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(const Duration(days: 90)),
                            );
                            if (d != null) setSheet(() => pickedDate = d);
                          },
                          icon: Icon(Icons.calendar_today_rounded, size: 17, color: p.accent),
                          label: Text(
                            _formatArDate(pickedDate),
                            style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: p.ink),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final t = await showTimePicker(context: ctx, initialTime: pickedTime);
                            if (t != null) setSheet(() => pickedTime = t);
                          },
                          icon: Icon(Icons.schedule_rounded, size: 17, color: p.accent),
                          label: Text(
                            'من ${_formatArTime(pickedTime)}',
                            style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: p.ink),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // End-Time Toggle & Quick Presets (e.g. لغاية 6:00 مساءً)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.surfaceSubtle,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: hasEndTime ? p.goldBorder : p.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    hasEndTime
                                        ? 'لغاية الساعة: ${_formatArTime(pickedEndTime)}'
                                        : 'وقت الانتهاء: مفتوح (بدون ساعة محددة)',
                                    style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.bold, color: p.ink),
                                  ),
                                  Text(
                                    hasEndTime
                                        ? 'هيظهر لأولادك «من ${_formatArTime(pickedTime)} لغاية ${_formatArTime(pickedEndTime)}»'
                                        : 'هيظهر لأولادك «ابتداءً من ${_formatArTime(pickedTime)}»',
                                    style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: hasEndTime,
                              activeThumbColor: p.gold,
                              onChanged: (v) => setSheet(() => hasEndTime = v),
                            ),
                          ],
                        ),
                        if (hasEndTime) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              ...endPresets.map((preset) {
                                final isSel = pickedEndTime.hour == preset.$2.hour &&
                                    pickedEndTime.minute == preset.$2.minute;
                                return ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  selected: isSel,
                                  selectedColor: p.gold,
                                  backgroundColor: p.surface,
                                  label: Text(
                                    'لغاية ${preset.$1}',
                                    style: GoogleFonts.cairo(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: isSel ? const Color(0xFF19130A) : p.ink,
                                    ),
                                  ),
                                  onSelected: (_) => setSheet(() => pickedEndTime = preset.$2),
                                );
                              }),
                              ActionChip(
                                visualDensity: VisualDensity.compact,
                                backgroundColor: p.surface,
                                side: BorderSide(color: p.goldBorder),
                                avatar: Icon(Icons.access_time_rounded, size: 15, color: p.accent),
                                label: Text(
                                  'ساعة تانية',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: p.accent,
                                  ),
                                ),
                                onPressed: () async {
                                  final t = await showTimePicker(context: ctx, initialTime: pickedEndTime);
                                  if (t != null) setSheet(() => pickedEndTime = t);
                                },
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.surfaceSubtle,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'عدد الحاضرين: ${unlimited ? 'عدد مفتوح' : 'حد أقصى اختياري'}',
                                    style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: p.ink),
                                  ),
                                  Text(
                                    unlimited
                                        ? 'مفتوح للجميع وقدسك تقدر تقفل التسجيل في أي لحظة.'
                                        : 'لما العدد يكمل بيتفتح باب قائمة الانتظار لوحده.',
                                    style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: unlimited,
                              activeThumbColor: p.accent,
                              onChanged: (v) => setSheet(() => unlimited = v),
                            ),
                          ],
                        ),
                        if (!unlimited) ...[
                          const SizedBox(height: 8),
                          TextField(
                            controller: capCtrl,
                            keyboardType: TextInputType.number,
                            style: GoogleFonts.cairo(color: p.ink, fontSize: 14),
                            decoration: const InputDecoration(
                              hintText: 'الحد الأقصى لليوم (مثلاً ١٥ أو ٢٠)',
                              prefixIcon: Icon(Icons.people_outline_rounded, size: 19),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Weekly Fixed Schedule Toggle («جدول أسبوعي ثابت»)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: repeatWeekly ? p.goldSoft : p.surfaceSubtle,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: repeatWeekly ? p.goldBorder : p.border),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.repeat_rounded, size: 19, color: repeatWeekly ? p.gold : p.inkMuted),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'جدول أسبوعي ثابت (٤ أسابيع)',
                                style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.bold, color: p.ink),
                              ),
                              Text(
                                'ينشر نفس اليوم والساعة للـ ٤ أسابيع الجاية تلقائياً وقدسك تقدر تلغي أي يوم لو مسافر.',
                                style: GoogleFonts.cairo(fontSize: 10.8, color: p.inkMuted),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: repeatWeekly,
                          activeThumbColor: p.gold,
                          onChanged: (v) => setSheet(() => repeatWeekly = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Audience Group Selector (Optional)
                  Text(
                    'الفئة المخصصة (اختياري):',
                    style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: p.ink),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: audienceOptions.map((grp) {
                      final sel = audienceGroup == grp;
                      return ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        selected: sel,
                        selectedColor: p.gold,
                        backgroundColor: p.surfaceSubtle,
                        label: Text(
                          grp,
                          style: GoogleFonts.cairo(
                            fontSize: 11.2,
                            fontWeight: FontWeight.bold,
                            color: sel ? const Color(0xFF19130A) : p.ink,
                          ),
                        ),
                        onSelected: (_) => setSheet(() => audienceGroup = grp),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: locationCtrl,
                    style: GoogleFonts.cairo(color: p.ink, fontSize: 13.5),
                    decoration: const InputDecoration(
                      hintText: 'مكان الاستقبال أو ملاحظة (اختياري — مثلاً: مكتب الكنيسة)',
                      prefixIcon: Icon(Icons.place_outlined, size: 19),
                    ),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: publishing
                        ? null
                        : () async {
                            setSheet(() => publishing = true);
                            final messenger = ScaffoldMessenger.of(context);
                            final maxCap = unlimited ? null : int.tryParse(capCtrl.text.trim());
                            final (ok, msg) = await _service.publishConfessionSession(
                              priest: priest,
                              date: pickedDate,
                              dayLabelAr: _formatArDate(pickedDate),
                              startTimeAr: _formatArTime(pickedTime),
                              endTimeAr: hasEndTime ? _formatArTime(pickedEndTime) : '',
                              audienceGroup: audienceGroup == 'عام للكل' ? '' : audienceGroup,
                              repeatWeeks: repeatWeekly ? 4 : 1,
                              maxAttendees: maxCap,
                              locationNote: locationCtrl.text.trim(),
                            );
                            if (!ctx.mounted) return;
                            setSheet(() => publishing = false);
                            if (ok) Navigator.pop(ctx);
                            messenger.showSnackBar(
                              SnackBar(content: Text(msg, style: GoogleFonts.cairo())),
                            );
                          },
                    icon: publishing
                        ? SizedBox(
                            width: 17,
                            height: 17,
                            child: CircularProgressIndicator(strokeWidth: 2, color: p.onAccent),
                          )
                        : const Icon(Icons.campaign_outlined, size: 19),
                    label: Text(
                      'نشر الميعاد دلوقتي',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 14.5),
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

  void _openNotificationsSheet(List<PriestNotificationItem> items) {
    final p = context.palette;
    _service.markAllNotificationsRead();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.7,
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: p.border)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: p.border, borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'إشعارات الحضور لقدسك',
              style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.bold, color: p.ink),
            ),
            Text(
              'تظهر الأسماء هنا داخل حساب قدسك فقط، بينما إشعار شاشة القفل عام لحفظ الخصوصية.',
              style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkMuted, height: 1.45),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Text(
                        'لا توجد إشعارات حضور جديدة حالياً.',
                        style: GoogleFonts.cairo(color: p.inkMuted),
                      ),
                    )
                  : ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final n = items[idx];
                        final isCancel = n.type == 'cancelled';
                        return Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: n.read ? p.surfaceSubtle : p.goldSoft,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: n.read ? p.border : p.goldBorder),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                isCancel ? Icons.person_remove_outlined : Icons.how_to_reg_rounded,
                                size: 20,
                                color: isCancel ? p.danger : p.sage,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  n.indoorDetailedMessage,
                                  style: GoogleFonts.cairo(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: p.ink,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    if (_service.currentUid == null) {
      return Scaffold(
        backgroundColor: p.canvas,
        appBar: AppBar(
          backgroundColor: p.canvas,
          foregroundColor: p.ink,
          elevation: 0,
          automaticallyImplyLeading: !widget.embeddedInShell,
          title: Text(
            'خدمة الاعترافات والأكواد',
            style: GoogleFonts.amiri(fontWeight: FontWeight.bold, fontSize: 23, color: p.ink),
          ),
          actions: [
            IconButton(
              tooltip: 'شرح نظام الأكواد',
              icon: Icon(Icons.help_outline_rounded, color: p.gold),
              onPressed: _showCodesExplainerSheet,
            ),
          ],
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SacredSectionBanner(
                    imageAsset: 'assets/images/banner_priest_confession.jpg',
                    title: 'مكتب قدس أبونا للاعترافات',
                    subtitle: 'كود خاص لأولادك • جدول مواعيد حي • متابعة التدريبات الروحية',
                    badge: 'سر التوبة والأبوة الروحية',
                    height: 152,
                    margin: EdgeInsets.only(bottom: 14),
                  ),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: p.goldBorder),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CopticCross(size: 36, color: p.gold),
                        const SizedBox(height: 12),
                        Text(
                          'تفعيل مواعيد الاعتراف السحابية',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.amiri(fontSize: 25, fontWeight: FontWeight.bold, color: p.ink),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'أنت تتصفح حالياً كزائر. بتسجيل الدخول بحساب قدسك، سيُفعّل كود أولاد الاعتراف الخاص بك فوراً وتستقبل تسجيلات حضور أبنائك لحظة بلحظة بسرية كاملة.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(fontSize: 13, color: p.inkSecondary, height: 1.6),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => Navigator.push(context, luxeRoute(const AuthView())),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: p.gold,
                              foregroundColor: const Color(0xFF19130A),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            icon: const Icon(Icons.login_rounded, size: 19),
                            label: Text(
                              'تسجيل الدخول كأب كاهن',
                              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                            ),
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
      );
    }

    return StreamBuilder<PriestProfile?>(
      stream: _service.watchMyPriestProfile(),
      builder: (context, profSnap) {
        final profile = profSnap.data;
        if (profSnap.connectionState != ConnectionState.waiting) {
          _prefillForm(profile);
        }

        if (profile != null && !_syncedPrivateCode) {
          _syncedPrivateCode = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _service.syncApprovedPrivateCode(profile);
          });
        }

        return Scaffold(
          backgroundColor: p.canvas,
          appBar: AppBar(
            backgroundColor: p.canvas,
            foregroundColor: p.ink,
            elevation: 0,
            automaticallyImplyLeading: !widget.embeddedInShell,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'الاعترافات والأكواد',
                  style: GoogleFonts.amiri(fontWeight: FontWeight.bold, fontSize: 23, color: p.ink, height: 1.15),
                ),
                if (profile != null)
                  Text(
                    '${profile.fullDisplayName} • ${profile.church}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted),
                  ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'كيف يعمل نظام الأكواد؟',
                icon: Icon(Icons.help_outline_rounded, color: p.gold),
                onPressed: _showCodesExplainerSheet,
              ),
              if (profile != null)
                StreamBuilder<List<PriestNotificationItem>>(
                  stream: _service.watchPriestNotifications(),
                  builder: (_, nSnap) {
                    final list = nSnap.data ?? [];
                    final unreadCount = list.where((x) => !x.read).length;
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        IconButton(
                          tooltip: 'إشعارات الحضور',
                          icon: Icon(Icons.notifications_outlined, color: p.ink),
                          onPressed: () => _openNotificationsSheet(list),
                        ),
                        if (unreadCount > 0)
                          Positioned(
                            top: 8,
                            left: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: p.crimson,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '$unreadCount',
                                style: GoogleFonts.cairo(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              const SizedBox(width: 4),
            ],
          ),
          body: profSnap.connectionState == ConnectionState.waiting
              ? Center(child: CircularProgressIndicator(color: p.gold, strokeWidth: 2))
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 740),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                      children: [
                        // 0. Dignified Pastoral Sanctuary Hero Banner
                        SacredSectionBanner(
                          imageAsset: 'assets/images/banner_priest_confession.jpg',
                          title: profile != null
                              ? profile.fullDisplayName
                              : 'مكتب قدس أبونا للاعترافات',
                          subtitle: profile != null
                              ? '${profile.church} • إدارة الاعترافات والأبوة الروحية بسرية كاملة'
                              : 'جهّز كود قدسك الخاص وابدأ تنظيم مواعيد الاعتراف فوراً',
                          badge: profile != null && profile.diocese.isNotEmpty
                              ? 'إيبارشية ${profile.diocese}'
                              : 'الأبوة الروحية',
                          height: 148,
                          margin: const EdgeInsets.only(bottom: 14),
                        ),

                        // 1. Setup/Edit Priest Profile Card (shown first time or when editing)
                        if (profile == null || _editingProfile) ...[
                          _buildProfileFormCard(p, profile),
                          const SizedBox(height: 16),
                        ],

                        if (profile != null) ...[
                          // 1b. Live Pastoral Overview Ribbon (Open Sessions / Confessors / Due Follow-Ups)
                          _buildPastoralOverviewRibbon(p, profile),
                          const SizedBox(height: 14),

                          // 2. CARD A: ROYAL SEAL PRIVATE CODE & QR CARD (WORKS IMMEDIATELY!)
                          _buildPrivateCodeCard(p, profile),
                          const SizedBox(height: 16),

                          // 3. CARD B: CONFESSION SESSIONS PUBLISHER & LIVE ATTENDEE LISTS
                          _buildConfessionsManager(p, profile),
                          const SizedBox(height: 18),

                          // 3b. CARD B2: ABOUNA'S CONFESSORS TABLE («جدول معترفين قدس أبونا»)
                          _buildConfessorsTableCard(p),
                          const SizedBox(height: 18),

                          // 4. CARD C: PRIVACY ASSURANCE, EDIT PROFILE & SHARE APP WITH PRIESTS
                          _buildPrivacyAndProfileCard(p, profile),
                        ],
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }

  Widget _buildPastoralOverviewRibbon(AppPalette p, PriestProfile profile) {
    return StreamBuilder<List<ConfessionSession>>(
      stream: _service.watchPriestSessions(profile.priestUid),
      builder: (context, sessSnap) {
        final openSessionsCount =
            (sessSnap.data ?? const <ConfessionSession>[]).where((s) => s.isOpen).length;
        return StreamBuilder<List<PriestConfessorRecord>>(
          stream: _service.watchMyConfessorsTable(),
          builder: (context, confSnap) {
            final all = confSnap.data ?? const <PriestConfessorRecord>[];
            final overdueCount = all.where((r) => r.isOverdue30Days).length;

            return Row(
              children: [
                _pastoralKpiCard(
                  p: p,
                  icon: Icons.event_available_rounded,
                  value: '$openSessionsCount',
                  label: 'مواعيد مفتوحة',
                  accentColor: p.accent,
                  onTap: () => _openPublishSessionSheet(profile),
                ),
                const SizedBox(width: 8),
                _pastoralKpiCard(
                  p: p,
                  icon: Icons.people_alt_rounded,
                  value: '${all.length}',
                  label: 'أولادي المعترفين',
                  accentColor: p.gold,
                  onTap: () => setState(() => _confessorsFilter = 'all'),
                ),
                const SizedBox(width: 8),
                _pastoralKpiCard(
                  p: p,
                  icon: Icons.notifications_active_rounded,
                  value: '$overdueCount',
                  label: 'افتقاد (+٣٠ يوم)',
                  accentColor: overdueCount > 0 ? p.danger : p.sage,
                  onTap: () => setState(() => _confessorsFilter = 'due'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _pastoralKpiCard({
    required AppPalette p,
    required IconData icon,
    required String value,
    required String label,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: PressScale(
        scale: 0.96,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: accentColor.withValues(alpha: 0.35)),
            boxShadow: p.isDark
                ? null
                : [
                    BoxShadow(
                      color: p.shadow,
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 17, color: accentColor),
                  const SizedBox(width: 5),
                  Text(
                    value,
                    style: GoogleFonts.cairo(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: p.ink,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: p.inkSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPrivateCodeCard(AppPalette p, PriestProfile profile) {
    final code = profile.privateCode.isNotEmpty ? profile.privateCode : _localCode;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF132245), Color(0xFF0C152B)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFEAC774).withValues(alpha: 0.65), width: 1.3),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0C152B).withValues(alpha: 0.35),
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
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAC774).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: const Color(0xFFEAC774).withValues(alpha: 0.55)),
                ),
                child: const Center(child: CopticCross(size: 20, color: Color(0xFFEAC774))),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'كود أولاد اعتراف قدسك (ثابت ويعمل فوراً ✓)',
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFFFFFAF0),
                      ),
                    ),
                    Text(
                      'ابعته لأولادك على جروب واتساب — يدخلوا به على مواعيد قدسك مباشرة',
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        color: const Color(0xFFCBD5E8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0xFFEAC774).withValues(alpha: 0.45)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    code.isNotEmpty ? code : 'جاري التوليد...',
                    style: GoogleFonts.cairo(
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFFEAC774),
                      letterSpacing: 2.2,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'نسخ الكود',
                  icon: const Icon(Icons.copy_rounded, color: Color(0xFFEAC774), size: 20),
                  onPressed: code.isEmpty
                      ? null
                      : () {
                          Clipboard.setData(ClipboardData(text: code));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('تم نسخ كود قدسك: $code', style: GoogleFonts.cairo())),
                          );
                        },
                ),
                ElevatedButton.icon(
                  onPressed: code.isEmpty
                      ? null
                      : () {
                          HapticFeedback.lightImpact();
                          SharePlus.instance.share(
                            ShareParams(
                              text: ConfessionService.buildConfessionChildrenShareText(
                                priestFullName: profile.fullDisplayName,
                                church: profile.church,
                                privateCode: code,
                              ),
                            ),
                          );
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEAC774),
                    foregroundColor: const Color(0xFF141008),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                  ),
                  icon: const Icon(Icons.share_rounded, size: 17),
                  label: Text('مشاركة', style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: code.isEmpty
                ? null
                : () => PriestQrPosterSheet.show(
                      context,
                      priestFullName: profile.fullDisplayName,
                      church: profile.church,
                      diocese: profile.diocese,
                      privateCode: code,
                    ),
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.06),
              foregroundColor: const Color(0xFFFFFAF0),
              side: BorderSide(color: const Color(0xFFEAC774).withValues(alpha: 0.5)),
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
            ),
            icon: const Icon(Icons.qr_code_2_rounded, size: 19, color: Color(0xFFEAC774)),
            label: Text(
              'كارت QR Code جاهز للطباعة على باب المكتب',
              style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfessionsManager(AppPalette p, PriestProfile profile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'مواعيد الاعتراف وقائمة الحضور',
                style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.bold, color: p.ink),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => _openPublishSessionSheet(profile),
              style: ElevatedButton.styleFrom(
                backgroundColor: p.accent,
                foregroundColor: p.onAccent,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
              label: Text('فتح موعد جديد', style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        StreamBuilder<List<ConfessionSession>>(
          stream: _service.watchPriestSessions(profile.priestUid),
          builder: (context, snap) {
            final sessions = snap.data ?? [];
            if (sessions.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  children: [
                    Icon(Icons.event_available_outlined, size: 34, color: p.inkMuted),
                    const SizedBox(height: 8),
                    Text(
                      'لم ينشر قدسك مواعيد اعتراف بعد',
                      style: GoogleFonts.amiri(fontSize: 19, fontWeight: FontWeight.bold, color: p.ink),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'اضغط «فتح موعد جديد» بالأعلى واختر اليوم وساعة البداية ليظهر فوراً لأبنائك المرتبطين بكود قدسك.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(fontSize: 12, color: p.inkMuted, height: 1.5),
                    ),
                  ],
                ),
              );
            }
            return Column(
              children: sessions.map((s) => _buildPriestSessionCard(p, s)).toList(),
            );
          },
        ),
      ],
    );
  }

  void _openMarkConfessedSheet({
    ConfessionSession? session,
    ConfessionAttendee? attendee,
    PriestConfessorRecord? existingRecord,
  }) {
    final p = context.palette;
    final isManualNew = session == null && existingRecord == null;
    final nameCtrl = TextEditingController(
      text: attendee?.attendeeName ?? existingRecord?.fullName ?? '',
    );
    final noteCtrl = TextEditingController(
      text: attendee?.followUpNote ?? existingRecord?.followUpNote ?? '',
    );
    int selectedDays = (attendee?.nextIntervalDays ?? existingRecord?.nextIntervalDays ?? 30);
    if (selectedDays < 0) selectedDays = 30;
    bool saving = false;

    const intervals = <(int, String)>[
      (14, 'أسبوعين (١٤ يوم)'),
      (21, '٣ أسابيع (٢١ يوم)'),
      (30, 'شهر (٣٠ يوم)'),
      (40, '٤٠ يوم'),
      (60, 'شهرين (٦٠ يوم)'),
      (0, 'بدون مدة محددة'),
    ];

    const quickExercises = <String>[
      'صلاة باكر والنوم بانتظام',
      'إصحاح من الإنجيل يومياً',
      'صلاة يسوع ٥ دقايق يومياً',
      'مزمور ٥٠ قبل النوم',
      'ضبط الغضب واللسان في البيت',
      'المواظبة على التناول الأسبوعي',
    ];

    final prevExercise = existingRecord?.followUpNote.trim() ?? '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(top: BorderSide(color: p.border)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: p.border, borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    isManualNew
                        ? 'إضافة معترف جديد لقائمة قدسك ✓'
                        : 'تسجيل اعتراف «${nameCtrl.text}» ✓',
                    style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.bold, color: p.ink),
                  ),
                  if (existingRecord != null && !existingRecord.hasNeverConfessed) ...[
                    const SizedBox(height: 4),
                    Text(
                      'آخر اعتراف: ${PriestConfessorRecord.formatArabicDateShort(existingRecord.lastConfessionDateIso)} (${existingRecord.daysSinceLabelForPriest})',
                      style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w700, color: p.accent),
                    ),
                  ],
                  if (prevExercise.isNotEmpty) ...[
                    const SizedBox(height: 8),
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
                          Icon(Icons.history_edu_rounded, size: 17, color: p.gold),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              'آخر تدريب قدسك ادّيتهوله: «$prevExercise»',
                              style: GoogleFonts.cairo(
                                fontSize: 11.8,
                                fontWeight: FontWeight.w700,
                                color: p.ink,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    'اختار ميعاد الرجوع الجاي والتدريب الروحي الجديد — هيظهروا في قائمة قدسك وعند المعترف:',
                    style: GoogleFonts.cairo(fontSize: 11.8, color: p.inkSecondary, height: 1.5),
                  ),
                  if (isManualNew) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameCtrl,
                      autofocus: true,
                      style: GoogleFonts.cairo(color: p.ink, fontSize: 14.5),
                      decoration: const InputDecoration(
                        hintText: 'اسم المعترف الثنائي (مثال: مينا جرجس)',
                        prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    'يجيلي تاني بعد قد إيه؟',
                    style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.bold, color: p.ink),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: intervals.map((item) {
                      final sel = selectedDays == item.$1;
                      return ChoiceChip(
                        selected: sel,
                        selectedColor: p.gold,
                        backgroundColor: p.surfaceSubtle,
                        label: Text(
                          item.$2,
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: sel ? const Color(0xFF19130A) : p.ink,
                          ),
                        ),
                        onSelected: (_) => setSheet(() => selectedDays = item.$1),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'التدريب الروحي للمرة دي (اختيار سريع أو اكتب بإيدك):',
                    style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.bold, color: p.ink),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: quickExercises.map((ex) {
                      final picked = noteCtrl.text.trim() == ex;
                      return ActionChip(
                        backgroundColor: picked ? p.goldSoft : p.surfaceSubtle,
                        side: BorderSide(color: picked ? p.gold : p.border),
                        label: Text(
                          ex,
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: picked ? p.gold : p.inkSecondary,
                          ),
                        ),
                        onPressed: () => setSheet(() {
                          noteCtrl.text = ex;
                        }),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: noteCtrl,
                    style: GoogleFonts.cairo(color: p.ink, fontSize: 13.5),
                    decoration: const InputDecoration(
                      hintText: 'اكتب التدريب الروحي للمعترف (عشان تفتكر ماشي معاه منين)',
                      prefixIcon: Icon(Icons.auto_stories_rounded, size: 19),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: saving
                        ? null
                        : () async {
                            setSheet(() => saving = true);
                            final messenger = ScaffoldMessenger.of(context);
                            bool ok = false;
                            String msg = '';
                            if (session != null && attendee != null) {
                              final res = await _service.markAttendeeConfessed(
                                session: session,
                                attendee: attendee,
                                nextIntervalDays: selectedDays,
                                followUpNote: noteCtrl.text.trim(),
                              );
                              ok = res.$1;
                              msg = res.$2;
                            } else {
                              final res = await _service.upsertConfessorRecord(
                                fullName: nameCtrl.text,
                                nextIntervalDays: selectedDays,
                                followUpNote: noteCtrl.text.trim(),
                                existingId: existingRecord?.id,
                                attendeeUid: existingRecord?.attendeeUid ?? '',
                                prevCount: existingRecord?.confessedCount ?? 0,
                              );
                              ok = res.$1;
                              msg = res.$2;
                            }
                            if (!ctx.mounted) return;
                            setSheet(() => saving = false);
                            if (ok) Navigator.pop(ctx);
                            messenger.showSnackBar(
                              SnackBar(content: Text(msg, style: GoogleFonts.cairo())),
                            );
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: p.sage,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.check_circle_rounded, size: 20),
                    label: Text(
                      'تأكيد علامة الصح وحفظ المدة ✓',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13.5),
                    ),
                  ),
                  if (session != null && attendee != null && attendee.confessed) ...[
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: () async {
                        await _service.unmarkAttendeeConfessed(session.id, attendee.attendeeUid);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: Text(
                        'إلغاء علامة الصح',
                        style: GoogleFonts.cairo(color: p.danger, fontSize: 12),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openConfessorJourneySheet(AppPalette p, PriestConfessorRecord rec) {
    final since = rec.daysSinceLastConfession;
    final history = rec.exerciseHistory.isNotEmpty
        ? rec.exerciseHistory
        : (rec.followUpNote.trim().isNotEmpty
            ? [
                {
                  'dateIso': rec.lastConfessionDateIso,
                  'exercise': rec.followUpNote.trim(),
                },
              ]
            : const <Map<String, String>>[]);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: p.border)),
        ),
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
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: p.goldSoft,
                    child: Text(
                      rec.fullName.isNotEmpty ? rec.fullName[0] : '؟',
                      style: GoogleFonts.amiri(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: p.gold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rec.fullName,
                          style: GoogleFonts.amiri(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                          ),
                        ),
                        Text(
                          since == null
                              ? 'رابط بحساب قدسك — لسه مسجّلش أول اعتراف'
                              : '${rec.daysSinceLabelForPriest} • آخر اعتراف: ${PriestConfessorRecord.formatArabicDateShort(rec.lastConfessionDateIso)}',
                          style: GoogleFonts.cairo(
                            fontSize: 11.8,
                            fontWeight: FontWeight.w700,
                            color: (since != null && since >= 45)
                                ? p.danger
                                : (since != null && since >= 30 ? p.gold : p.sage),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'حذف من القائمة',
                    icon: Icon(Icons.delete_outline_rounded, size: 19, color: p.inkMuted),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _service.deleteConfessorRecord(rec.id);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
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
                        Icon(Icons.history_edu_rounded, size: 17, color: p.gold),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'رحلة التدريبات الروحية (ماشي معاه من أنهي حتة)',
                            style: GoogleFonts.cairo(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (history.isEmpty)
                      Text(
                        'مفيش تدريبات متسجلة لسه — اضغط «تسجيل اعتراف اليوم» تحت واكتب التدريب الروحي.',
                        style: GoogleFonts.cairo(fontSize: 11.8, color: p.inkMuted),
                      )
                    else
                      ...List.generate(history.length, (i) {
                        final h = history[i];
                        final isLatest = i == 0;
                        final dIso = h['dateIso'] ?? '';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                margin: const EdgeInsets.only(top: 5),
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isLatest ? p.gold : p.inkMuted,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isLatest
                                          ? 'آخر تدريب: «${h['exercise']}»'
                                          : '«${h['exercise']}»',
                                      style: GoogleFonts.cairo(
                                        fontSize: 12.3,
                                        fontWeight:
                                            isLatest ? FontWeight.w800 : FontWeight.w600,
                                        color: isLatest ? p.ink : p.inkSecondary,
                                      ),
                                    ),
                                    if (dIso.isNotEmpty)
                                      Text(
                                        PriestConfessorRecord.formatArabicDateShort(dIso),
                                        style: GoogleFonts.cairo(
                                          fontSize: 10.5,
                                          color: p.inkMuted,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  _openMarkConfessedSheet(existingRecord: rec);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: p.sage,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.check_circle_rounded, size: 19),
                label: Text(
                  'تسجيل اعتراف اليوم + تدريب جديد ✓',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        SharePlus.instance.share(
                          ShareParams(
                            text:
                                'سلام ونعمة يا ${rec.fullName}، وحشتنا جداً في الكنيسة وحبيت أطمن عليك! لما تفضى مستنيك في الاعتراف وربنا معاك 🙏',
                          ),
                        );
                      },
                      icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                      label: Text('رسالة سلام', style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _addOverdueToVisitation(rec);
                      },
                      icon: const Icon(Icons.home_work_outlined, size: 16),
                      label: Text('لدفتر الافتقاد', style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold)),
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

  Widget _buildConfessorsTableCard(AppPalette p) {
    return StreamBuilder<List<PriestConfessorRecord>>(
      stream: _service.watchMyConfessorsTable(),
      builder: (context, snap) {
        final all = snap.data ?? [];
        final overdueCount = all.where((r) => r.isOverdue30Days).length;
        final neverCount = all.where((r) => r.hasNeverConfessed).length;
        final regularCount = all.where((r) => !r.hasNeverConfessed && !r.isOverdue30Days).length;
        final q = _confessorsQuery.trim();
        final filtered = all.where((r) {
          if (_confessorsFilter == 'due' && !r.isOverdue30Days) return false;
          if (_confessorsFilter == 'never' && !r.hasNeverConfessed) return false;
          if (_confessorsFilter == 'done' && (r.hasNeverConfessed || r.isOverdue30Days)) return false;
          if (q.isNotEmpty &&
              !r.fullName.contains(q) &&
              !r.followUpNote.contains(q)) {
            return false;
          }
          return true;
        }).toList();

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: p.goldBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.people_alt_rounded, color: p.gold, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'أولادي المعترفين (${all.length})',
                          style: GoogleFonts.amiri(fontSize: 21, fontWeight: FontWeight.bold, color: p.ink),
                        ),
                        Text(
                          'كل اللي رابطين بحساب قدسك + بقالهم قد إيه معترفوش + آخر تدريب',
                          style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => _openMarkConfessedSheet(),
                    style: FilledButton.styleFrom(
                      backgroundColor: p.goldSoft,
                      foregroundColor: p.gold,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                    label: Text('إضافة', style: GoogleFonts.cairo(fontSize: 11.5, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Smart Scrollable Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _tableFilterChip(p, 'الكل (${all.length})', 'all'),
                    const SizedBox(width: 6),
                    _tableFilterChip(p, 'متأخرين +٣٠ يوم ($overdueCount)', 'due'),
                    const SizedBox(width: 6),
                    _tableFilterChip(p, 'لسه معترفوش ($neverCount)', 'never'),
                    const SizedBox(width: 6),
                    _tableFilterChip(p, 'منتظمين ($regularCount)', 'done'),
                  ],
                ),
              ),
              if (all.isNotEmpty) ...[
                const SizedBox(height: 8),
                TextField(
                  onChanged: (v) => setState(() => _confessorsQuery = v),
                  style: GoogleFonts.cairo(color: p.ink, fontSize: 13),
                  decoration: const InputDecoration(
                    hintText: 'ابحث باسم المعترف أو آخر تدريب...',
                    isDense: true,
                    prefixIcon: Icon(Icons.search_rounded, size: 18),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              if (filtered.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: p.surfaceSubtle,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    all.isEmpty
                        ? 'أول ما أي مخدوم يربط حسابه بكود قدسك الخاص (أو قدسك تضغط «إضافة» فوق)، هيظهر هنا فوراً مع عدّاد «بقاله قد إيه معترفش» وآخر تدريب روحي.'
                        : 'مفيش معترفين مطابقين للفلتر ده دلوقتي.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(fontSize: 12, color: p.inkMuted, height: 1.5),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 430),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final rec = filtered[i];
                      final since = rec.daysSinceLastConfession;
                      final Color badgeColor;
                      if (since == null) {
                        badgeColor = p.inkMuted;
                      } else if (since >= 45 || rec.isDueNow) {
                        badgeColor = p.danger;
                      } else if (since >= 30) {
                        badgeColor = p.gold;
                      } else {
                        badgeColor = p.sage;
                      }

                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _openConfessorJourneySheet(p, rec),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: p.surfaceSubtle.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: (since != null && since >= 45)
                                  ? p.danger.withValues(alpha: 0.45)
                                  : p.border,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      rec.fullName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.cairo(
                                        fontSize: 13.8,
                                        fontWeight: FontWeight.w800,
                                        color: p.ink,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: badgeColor.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: badgeColor.withValues(alpha: 0.45),
                                      ),
                                    ),
                                    child: Text(
                                      rec.daysSinceLabelForPriest,
                                      style: GoogleFonts.cairo(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: badgeColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Row(
                                children: [
                                  Icon(
                                    Icons.auto_stories_rounded,
                                    size: 14,
                                    color: rec.followUpNote.isNotEmpty ? p.gold : p.inkMuted,
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      rec.followUpNote.isNotEmpty
                                          ? 'آخر تدريب: ${rec.followUpNote}'
                                          : 'لم يُحدد تدريب بعد — اضغط للتسجيل',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.cairo(
                                        fontSize: 11.5,
                                        fontWeight: rec.followUpNote.isNotEmpty
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                        color: rec.followUpNote.isNotEmpty
                                            ? p.inkSecondary
                                            : p.inkMuted,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(9),
                                    onTap: () => _openMarkConfessedSheet(existingRecord: rec),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: p.sage.withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(9),
                                      ),
                                      child: Text(
                                        'اعترف ✓',
                                        style: GoogleFonts.cairo(
                                          fontSize: 10.8,
                                          fontWeight: FontWeight.bold,
                                          color: p.sage,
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
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _tableFilterChip(AppPalette p, String label, String key) {
    final sel = _confessorsFilter == key;
    return GestureDetector(
      onTap: () => setState(() => _confessorsFilter = key),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: sel ? p.gold : p.surfaceSubtle,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: sel ? p.gold : p.border),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: sel ? const Color(0xFF19130A) : p.inkSecondary,
            ),
          ),
        ),
      );
  }

  void _openPostponeSessionSheet(ConfessionSession s) {
    final p = context.palette;
    final noticeCtrl = TextEditingController(
      text: 'عذراً يا أولادي، جالي ظرف طارئ ومش هقدر أنزل اعترافات يوم ${s.dayLabelAr} — هنعوّضها في الميعاد الجاي 🙏',
    );
    bool sending = false;

    const quickReasons = [
      'عذراً يا أولادي، جالي ظرف طارئ ومش هقدر أنزل النهاردة — هنعوّضها في الميعاد الجاي 🙏',
      'سلام ونعمة يا أولادي، عندي خدمة قداس/جناز طارئ النهاردة فهنأجّل الاعترافات للميعاد الجاي.',
      'عذراً يا أولادي، مسافر النهاردة وهنرجع نفتح الاعترافات الأسبوع الجاي بنعمة ربنا.',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(top: BorderSide(color: p.border)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: p.border, borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'اعتذار وتأجيل طارئ (${s.dayLabelAr})',
                    style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.bold, color: p.danger),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'هيظهر إشعار الاعتذار ده فوراً لكل اللي سجّلوا في اليوم ده عشان ميتعبوش ويروحوا الكنيسة:',
                    style: GoogleFonts.cairo(fontSize: 12, color: p.inkSecondary, height: 1.5),
                  ),
                  const SizedBox(height: 10),
                  ...quickReasons.map((r) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(11),
                          onTap: () => setSheet(() => noticeCtrl.text = r),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                            decoration: BoxDecoration(
                              color: p.surfaceSubtle,
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(color: p.border),
                            ),
                            child: Text(
                              r,
                              style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
                            ),
                          ),
                        ),
                      )),
                  const SizedBox(height: 8),
                  TextField(
                    controller: noticeCtrl,
                    maxLines: 2,
                    style: GoogleFonts.cairo(color: p.ink, fontSize: 13),
                    decoration: const InputDecoration(hintText: 'رسالة الاعتذار لأولاد قدسك...'),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: sending
                        ? null
                        : () async {
                            setSheet(() => sending = true);
                            final messenger = ScaffoldMessenger.of(context);
                            final ok = await _service.postponeSessionWithNotice(s.id, noticeCtrl.text);
                            if (!ctx.mounted) return;
                            setSheet(() => sending = false);
                            if (ok) {
                              Navigator.pop(ctx);
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'اتنشر إشعار التأجيل لأولاد قدسك فوراً ✓',
                                    style: GoogleFonts.cairo(),
                                  ),
                                ),
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: p.danger,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.event_busy_rounded, size: 19),
                    label: Text(
                      'تأكيد التأجيل وإبلاغ المسجّلين',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: () {
                      SharePlus.instance.share(
                        ShareParams(
                          text: '${noticeCtrl.text.trim()}\n— ${s.priestName}',
                        ),
                      );
                    },
                    icon: Icon(Icons.share_rounded, size: 16, color: p.accent),
                    label: Text(
                      'مشاركة رسالة الاعتذار على جروب واتساب كمان',
                      style: GoogleFonts.cairo(fontSize: 12, color: p.accent, fontWeight: FontWeight.bold),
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

  Future<void> _addOverdueToVisitation(PriestConfessorRecord rec) async {
    HapticFeedback.lightImpact();
    try {
      final raw = _storage.getEncryptedVisitationJson();
      final list = (raw != null && raw.isNotEmpty)
          ? (jsonDecode(raw) as List)
              .map((e) => VisitationEntry.fromJson(e as Map<String, dynamic>))
              .toList()
          : <VisitationEntry>[];
      final already = list.any((v) => v.personName.trim() == rec.fullName.trim() && !v.visited);
      if (!already) {
        list.insert(
          0,
          VisitationEntry(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            personName: rec.fullName,
            tag: 'أسرة',
            note: 'متأخر عن الاعتراف (آخر اعتراف: ${PriestConfessorRecord.formatArabicDateShort(rec.lastConfessionDateIso)})',
            visited: false,
            plannedByMe: true,
            updatedAtIso: DateTime.now().toIso8601String(),
          ),
        );
        await _storage.saveEncryptedVisitationJson(
          jsonEncode(list.map((e) => e.toJson()).toList()),
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'اتضاف «${rec.fullName}» في دفتر الافتقاد (تبويب أنا أفتقد) ✓',
              style: GoogleFonts.cairo(),
            ),
          ),
        );
      }
    } catch (_) {}
  }

  Widget _buildPriestSessionCard(AppPalette p, ConfessionSession s) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: s.isOpen ? p.goldBorder : p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.event_note_rounded, size: 19, color: p.gold),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${s.dayLabelAr} • ${s.timeRangeLabelAr}',
                      style: GoogleFonts.cairo(fontSize: 13.5, fontWeight: FontWeight.bold, color: p.ink),
                    ),
                    if (s.audienceGroup.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2, bottom: 2),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                          decoration: BoxDecoration(
                            color: p.goldSoft,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            'فئة: ${s.audienceGroup}',
                            style: GoogleFonts.cairo(fontSize: 10.5, fontWeight: FontWeight.bold, color: p.gold),
                          ),
                        ),
                      ),
                    Text(
                      s.isCancelled
                          ? 'مُؤجّل (تم إبلاغ المسجّلين)'
                          : (s.isUnlimited
                              ? 'عدد مفتوح • المسجّلون: ${s.confirmedCount}'
                              : 'الحد الأقصى: ${s.maxAttendees} • المسجّلون: ${s.confirmedCount}${s.waitlistCount > 0 ? ' (انتظار: ${s.waitlistCount})' : ''}'),
                      style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        color: s.isCancelled ? p.danger : p.inkSecondary,
                        fontWeight: s.isCancelled ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'حذف الموعد',
                icon: Icon(Icons.delete_outline_rounded, size: 19, color: p.inkMuted),
                onPressed: () => _service.deleteSession(s.id),
              ),
            ],
          ),
          if (s.isCancelled && s.cancelNotice.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: p.danger.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: p.danger.withValues(alpha: 0.35)),
              ),
              child: Text(
                'إشعار التأجيل: ${s.cancelNotice}',
                style: GoogleFonts.cairo(fontSize: 11.5, color: p.danger, fontWeight: FontWeight.w600),
              ),
            ),
          ],
          const SizedBox(height: 10),
          // Live Queue Serving Counter («الدور المباشر»)
          if (!s.isCancelled && s.confirmedCount > 0) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: p.goldSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.goldBorder),
              ),
              child: Row(
                children: [
                  Icon(Icons.confirmation_number_outlined, size: 17, color: p.gold),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      s.currentServingNumber == 0
                          ? 'الدور المباشر: لسه مبدأناش (الجاي رقم ١)'
                          : 'الدور المباشر: خلّصنا لحد رقم ${s.currentServingNumber} (الجاي #${s.currentServingNumber + 1})',
                      style: GoogleFonts.cairo(fontSize: 11.5, fontWeight: FontWeight.bold, color: p.ink),
                    ),
                  ),
                  IconButton(
                    tooltip: 'السابق',
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(4),
                    icon: Icon(Icons.remove_circle_outline_rounded, size: 20, color: p.inkMuted),
                    onPressed: s.currentServingNumber > 0
                        ? () => _service.updateCurrentServingNumber(s.id, s.currentServingNumber - 1)
                        : null,
                  ),
                  IconButton(
                    tooltip: 'الدور اللي بعده',
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(4),
                    icon: Icon(Icons.add_circle_rounded, size: 22, color: p.sage),
                    onPressed: () =>
                        _service.updateCurrentServingNumber(s.id, s.currentServingNumber + 1),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: (s.isCancelled || s.isEnded)
                      ? null
                      : () => _service.toggleSessionOpen(s.id, !s.isOpen),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: s.isOpen ? p.accent : p.sage,
                    side: BorderSide(color: s.isOpen ? p.goldBorder : p.sage),
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                  ),
                  icon: Icon(s.isOpen ? Icons.lock_outline_rounded : Icons.lock_open_rounded, size: 16),
                  label: Text(
                    s.isEnded
                        ? 'الجلسة منتهية'
                        : (s.isOpen ? 'قفل التسجيل' : 'فتح التسجيل'),
                    style: GoogleFonts.cairo(fontSize: 11.5, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              if (!s.isCancelled && !s.isEnded) ...[
                const SizedBox(width: 6),
                OutlinedButton.icon(
                  onPressed: () async {
                    HapticFeedback.mediumImpact();
                    final ok = await _service.endConfessionSession(s.id);
                    if (ok && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'تم إنهاء الجلسة ✓ ولن تُرسل أي تنبيهات دور بعدها.',
                            style: GoogleFonts.cairo(),
                          ),
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: p.inkSecondary,
                    side: BorderSide(color: p.border),
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 9),
                  ),
                  icon: const Icon(Icons.stop_circle_outlined, size: 16),
                  label: Text(
                    'إنهاء الجلسة',
                    style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 6),
                OutlinedButton.icon(
                  onPressed: () => _openPostponeSessionSheet(s),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: p.danger,
                    side: BorderSide(color: p.danger.withValues(alpha: 0.6)),
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 9),
                  ),
                  icon: const Icon(Icons.event_busy_rounded, size: 16),
                  label: Text(
                    'تأجيل',
                    style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          StreamBuilder<List<ConfessionAttendee>>(
            stream: _service.watchSessionAttendeesForPriest(s.id),
            builder: (_, aSnap) {
              final attendees = aSnap.data ?? [];
              if (attendees.isEmpty) {
                return Text(
                  'لا يوجد حضور مسجّل لهذا اليوم بعد.',
                  style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkMuted),
                );
              }
              final arrivedWaiting = ConfessionQueueEngine.orderedArrivedWaiting(attendees);
              final isAdvancing = _advancingSessionId == s.id;
              return Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: p.surfaceSubtle,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'قائمة الحضور (${attendees.length}) • وصلوا فعلاً: ${arrivedWaiting.length}',
                            style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: p.accent),
                          ),
                        ),
                      ],
                    ),
                    if (!s.isCancelled && !s.isEnded && arrivedWaiting.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: isAdvancing
                              ? null
                              : () async {
                                  HapticFeedback.mediumImpact();
                                  setState(() => _advancingSessionId = s.id);
                                  final (_, msg) =
                                      await _service.advanceConfessionQueue(s, attendees);
                                  if (!mounted) return;
                                  setState(() => _advancingSessionId = null);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(msg, style: GoogleFonts.cairo())),
                                  );
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: p.sage,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                          ),
                          icon: isAdvancing
                              ? const SizedBox(
                                  width: 15,
                                  height: 15,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.skip_next_rounded, size: 19),
                          label: Text(
                            'تقديم الدور التالي (إنهاء: ${arrivedWaiting.first.attendeeName})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(fontSize: 11.8, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    ...List.generate(attendees.length, (i) {
                      final att = attendees[i];
                      final isWait = att.status == 'waitlist';
                      final isDone = att.confessed;
                      final hasArrived = att.hasArrived;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            // 1-Tap Checkmark ✓ Button for Abouna!
                            InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                _openMarkConfessedSheet(session: s, attendee: att);
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: Icon(
                                  isDone
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  size: 23,
                                  color: isDone ? p.sage : p.gold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${i + 1}.',
                              style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: p.inkMuted),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    att.attendeeName,
                                    style: GoogleFonts.cairo(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: p.ink,
                                    ),
                                  ),
                                  if (!isDone && !isWait)
                                    Text(
                                      hasArrived
                                          ? 'وصل الكنيسة ✓ (ترتيب #${att.arrivalNumber})${att.notifyNearTurn ? ' • مفعّل التنبيه' : ''}'
                                          : 'سجّل «هحضر» (لم يصل بعد)',
                                      style: GoogleFonts.cairo(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: hasArrived ? p.sage : p.inkMuted,
                                      ),
                                    ),
                                  if (isDone && att.nextDateIso.isNotEmpty)
                                    Text(
                                      'اعترف ✓ • يرجع بعد ${PriestConfessorRecord.formatIntervalLabel(att.nextIntervalDays)} (${PriestConfessorRecord.formatArabicDateShort(att.nextDateIso)})',
                                      style: GoogleFonts.cairo(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: p.sage,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (!isDone && !isWait && !hasArrived && !s.isEnded && !s.isCancelled)
                              Padding(
                                padding: const EdgeInsets.only(left: 5),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: () => _service.markAttendeeArrivedByPriest(s, att),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: p.goldSoft,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: p.goldBorder),
                                    ),
                                    child: Text(
                                      'وصل ✓',
                                      style: GoogleFonts.cairo(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.bold,
                                        color: p.ink,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () => _openMarkConfessedSheet(session: s, attendee: att),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: isDone
                                      ? p.sage.withValues(alpha: 0.18)
                                      : (isWait ? p.gold : p.accent).withValues(alpha: 0.13),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  isDone
                                      ? 'اعترف ✓'
                                      : (isWait ? 'قائمة انتظار' : 'تأكيد صح ✓'),
                                  style: GoogleFonts.cairo(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    color: isDone ? p.sage : (isWait ? p.gold : p.accent),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Card C: Privacy Guarantee, Profile Edit & Share App with Fellow Priests
  Widget _buildPrivacyAndProfileCard(AppPalette p, PriestProfile profile) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.sage.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.shield_outlined, color: p.sage, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'حساب قدسك خاص بأولادك فقط ✓',
                  style: GoogleFonts.amiri(fontSize: 19, fontWeight: FontWeight.bold, color: p.ink),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _editingProfile = !_editingProfile),
                child: Text(
                  'تعديل بياناتي',
                  style: GoogleFonts.cairo(fontSize: 11.5, fontWeight: FontWeight.bold, color: p.accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'حساب قدسك مخفي تماماً عن البحث العام والغرباء — لا يرى مواعيدك ولا يسجّل فيها إلا أولادك اللي بعتلهم الكود الخاص (${profile.privateCode}) أو صوّروا كارت الـ QR في الكنيسة. وكل ابن يشوف حضوره هو بس، ومذكرة الاعتراف بتفضل محلية ومشفّرة على موبايله.',
            style: GoogleFonts.cairo(fontSize: 12, color: p.inkSecondary, height: 1.55),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              HapticFeedback.lightImpact();
              SharePlus.instance.share(
                ShareParams(
                  text: ConfessionService.buildPriestAppRecommendationText(
                    senderPriestName: profile.fullDisplayName,
                    church: profile.church,
                  ),
                ),
              );
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: p.accent,
              side: BorderSide(color: p.goldBorder),
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.send_rounded, size: 17),
            label: Text(
              'ابعت التطبيق لآباء الكنيسة (جروب الآباء)',
              style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileFormCard(AppPalette p, PriestProfile? existing) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.goldBorder, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CopticCross(size: 20, color: p.gold),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      existing == null
                          ? 'تجهيز بطاقة قدسك وكود الاعتراف'
                          : 'تعديل بيانات قدسك',
                      style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.bold, color: p.ink),
                    ),
                    Text(
                      'بمجرد الحفظ يتجهّز كود أولاد الاعتراف وكارت الـ QR فوراً بدون أي انتظار.',
                      style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: ['القس', 'القمص'].map((prefix) {
              final sel = _titlePrefix == prefix;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(left: prefix == 'القس' ? 8 : 0),
                  child: ChoiceChip(
                    showCheckmark: false,
                    selected: sel,
                    selectedColor: p.gold,
                    backgroundColor: p.surfaceSubtle,
                    label: Center(
                      child: Text(
                        prefix,
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          color: sel ? const Color(0xFF19130A) : p.ink,
                        ),
                      ),
                    ),
                    onSelected: (_) => setState(() => _titlePrefix = prefix),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 11),
          TextField(
            controller: _nameCtrl,
            style: GoogleFonts.cairo(color: p.ink, fontSize: 14),
            decoration: const InputDecoration(
              hintText: 'اسم قدسك الكامل (مثال: بولس جرجس)',
              prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
            ),
          ),
          const SizedBox(height: 11),
          DioceseChurchSelector(
            selectedDiocese: _selectedDiocese,
            selectedChurch: _selectedChurch,
            onDioceseChanged: (d) => setState(() => _selectedDiocese = d),
            onChurchChanged: (c) => setState(() => _selectedChurch = c),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: _submittingForm ? null : _submitProfile,
            style: ElevatedButton.styleFrom(
              backgroundColor: p.gold,
              foregroundColor: const Color(0xFF19130A),
            ),
            icon: _submittingForm
                ? const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF19130A)),
                  )
                : const Icon(Icons.check_circle_outline_rounded, size: 19),
            label: Text(
              existing == null ? 'حفظ وتجهيز كود أولاد الاعتراف فوراً' : 'حفظ التعديلات',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
