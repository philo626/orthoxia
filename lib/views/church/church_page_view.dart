import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/services/church_visitor_guide_service.dart';
import '../../core/services/live_liturgy_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../models/coptic_churches_catalog.dart';
import '../liturgies/live_liturgy_sync_view.dart';

/// «صفحة الكنيسة» — Features the «أول مرة أزور الكنيسة» verified visitor guide card:
/// - Entrance photo (written directions stay fully available even if image fails or is missing)
/// - Nearest landmark, arrival directions, wheelchair accessibility, meeting location, last updated date
/// - Missing fields STRICTLY display «المعلومة لسه ما اتأكدتش» (NEVER guesses address/accessibility)
/// - ZERO location / GPS permission requests
/// - Only authorized Church Steward or registered Priest for THIS church can add/review info
class ChurchPageView extends StatefulWidget {
  final String? initialDiocese;
  final String? initialChurch;

  /// Optional test overrides so widget tests can deterministically inspect all states.
  final ChurchVisitorGuide? overrideGuide;
  final bool? overrideCanEdit;

  const ChurchPageView({
    super.key,
    this.initialDiocese,
    this.initialChurch,
    this.overrideGuide,
    this.overrideCanEdit,
  });

  @override
  State<ChurchPageView> createState() => _ChurchPageViewState();
}

class _ChurchPageViewState extends State<ChurchPageView> {
  final ChurchVisitorGuideService _guideService = ChurchVisitorGuideService();
  final StorageService _storage = StorageService();

  late String _selectedDiocese;
  late String _selectedChurch;
  ChurchVisitorGuide? _cachedGuide;
  bool _canEdit = false;

  @override
  void initState() {
    super.initState();
    final savedDiocese = widget.initialDiocese?.trim().isNotEmpty == true
        ? widget.initialDiocese!.trim()
        : (_storage.isPriestRole()
            ? _storage.getPriestDiocese()
            : _storage.getConfessionFatherDiocese());
    final savedChurch = widget.initialChurch?.trim().isNotEmpty == true
        ? widget.initialChurch!.trim()
        : (_storage.isPriestRole()
            ? _storage.getPriestChurch()
            : _storage.getConfessionFatherChurch());

    _selectedDiocese = CopticDiocesesCatalog.dioceses.contains(savedDiocese)
        ? savedDiocese
        : CopticDiocesesCatalog.dioceses.first;
    final churches = CopticDiocesesCatalog.churchesFor(_selectedDiocese);
    _selectedChurch = churches.contains(savedChurch) ? savedChurch : churches.first;

    _canEdit = widget.overrideCanEdit ?? false;
    _refreshChurchState();
  }

  Future<void> _refreshChurchState() async {
    if (widget.overrideGuide != null) return;
    final key = LiveLiturgyService.buildChurchKey(_selectedDiocese, _selectedChurch);
    final cached = await _guideService.loadCached(key);
    final canEdit = widget.overrideCanEdit ??
        await _guideService.canCurrentUserEditChurch(
          diocese: _selectedDiocese,
          churchName: _selectedChurch,
        );
    if (mounted) {
      setState(() {
        _cachedGuide = cached;
        _canEdit = canEdit;
      });
    }
  }

  void _openStewardEditor(ChurchVisitorGuide current) {
    final p = context.palette;
    final photoCtrl = TextEditingController(text: current.entrancePhotoUrl);
    final landmarkCtrl = TextEditingController(text: current.nearestLandmark);
    final directionsCtrl = TextEditingController(text: current.arrivalDirections);
    final wheelNoteCtrl = TextEditingController(text: current.wheelchairNote);
    final meetingCtrl = TextEditingController(text: current.meetingLocation);
    String wheelStatus = current.wheelchairAccessStatus;
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            18,
            18,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'مراجعة وتحديث «أول مرة أزور الكنيسة»',
                  style: GoogleFonts.amiri(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$_selectedChurch — اترك أي معلومة غير متأكد منها فارغة لتظهر «${ChurchVisitorGuide.unconfirmedLabel}» بدون تخمين.',
                  style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary, height: 1.5),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: photoCtrl,
                  decoration: InputDecoration(
                    labelText: 'رابط صورة مدخل الكنيسة (https:// اختياري)',
                    filled: true,
                    fillColor: p.surfaceElevated,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: landmarkCtrl,
                  decoration: InputDecoration(
                    labelText: 'أقرب علامة معروفة',
                    filled: true,
                    fillColor: p.surfaceElevated,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: directionsCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'وصف الوصول للكنيسة (خطوات واضحة مكتوبة)',
                    filled: true,
                    fillColor: p.surfaceElevated,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'هل يوجد مدخل مناسب للكراسي المتحركة؟',
                  style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.bold, color: p.ink),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      selected: wheelStatus == 'yes',
                      onSelected: (_) => setSheet(() => wheelStatus = 'yes'),
                      label: Text('نعم متاح', style: GoogleFonts.cairo(fontSize: 12)),
                    ),
                    ChoiceChip(
                      selected: wheelStatus == 'no',
                      onSelected: (_) => setSheet(() => wheelStatus = 'no'),
                      label: Text('غير متاح حالياً', style: GoogleFonts.cairo(fontSize: 12)),
                    ),
                    ChoiceChip(
                      selected: wheelStatus == 'unknown',
                      onSelected: (_) => setSheet(() => wheelStatus = 'unknown'),
                      label: Text('لسه ما اتأكدتش', style: GoogleFonts.cairo(fontSize: 12)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: wheelNoteCtrl,
                  decoration: InputDecoration(
                    labelText: 'ملاحظة مدخل الكراسي المتحركة (اختياري)',
                    filled: true,
                    fillColor: p.surfaceElevated,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: meetingCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'مكان الاجتماع داخل الكنيسة',
                    filled: true,
                    fillColor: p.surfaceElevated,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: saving
                      ? null
                      : () async {
                          setSheet(() => saving = true);
                          final reviewer = _storage.hasCustomUserName()
                              ? _storage.getUserName()
                              : 'مسؤول الكنيسة المفوّض';
                          final (ok, msg) = await _guideService.saveChurchGuide(
                            diocese: _selectedDiocese,
                            churchName: _selectedChurch,
                            entrancePhotoUrl: photoCtrl.text,
                            nearestLandmark: landmarkCtrl.text,
                            arrivalDirections: directionsCtrl.text,
                            wheelchairAccessStatus: wheelStatus,
                            wheelchairNote: wheelNoteCtrl.text,
                            meetingLocation: meetingCtrl.text,
                            reviewerName: reviewer,
                          );
                          if (!ctx.mounted) return;
                          setSheet(() => saving = false);
                          if (ok) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(msg, style: GoogleFonts.cairo(fontSize: 12.5))),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.onAccent,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: saving
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: p.onAccent),
                        )
                      : const Icon(Icons.verified_rounded),
                  label: Text(
                    'حفظ ومراجعة المعلومات',
                    style: GoogleFonts.cairo(fontSize: 13.5, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final churches = CopticDiocesesCatalog.churchesFor(_selectedDiocese);
    final safeChurch = churches.contains(_selectedChurch) ? _selectedChurch : churches.first;

    final stream = widget.overrideGuide != null
        ? Stream<ChurchVisitorGuide>.value(widget.overrideGuide!)
        : _guideService.watchChurchGuide(
            diocese: _selectedDiocese,
            churchName: safeChurch,
          );

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        elevation: 0,
        title: Text(
          'صفحة الكنيسة',
          style: GoogleFonts.amiri(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: p.ink,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 36),
              children: [
                // 1. Church Picker (Zero GPS/Location permission ever requested!)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.goldBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.church_rounded, color: p.gold, size: 19),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'اختر الكنيسة',
                              style: GoogleFonts.cairo(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: p.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedDiocese,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'الإيبارشية',
                          filled: true,
                          fillColor: p.surfaceElevated,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        items: CopticDiocesesCatalog.dioceses
                            .map((d) => DropdownMenuItem(
                                  value: d,
                                  child: Text(
                                    d,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.cairo(fontSize: 12.5, color: p.ink),
                                  ),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val == null) return;
                          final list = CopticDiocesesCatalog.churchesFor(val);
                          setState(() {
                            _selectedDiocese = val;
                            _selectedChurch = list.first;
                          });
                          _refreshChurchState();
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: safeChurch,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'اسم الكنيسة',
                          filled: true,
                          fillColor: p.surfaceElevated,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        items: churches
                            .map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(
                                    c,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.cairo(fontSize: 12.5, color: p.ink),
                                  ),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val == null) return;
                          setState(() => _selectedChurch = val);
                          _refreshChurchState();
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // 2. «أول مرة أزور الكنيسة» Verified Visitor Card
                StreamBuilder<ChurchVisitorGuide>(
                  stream: stream,
                  initialData: widget.overrideGuide ??
                      _cachedGuide ??
                      ChurchVisitorGuide.empty(
                        diocese: _selectedDiocese,
                        churchName: safeChurch,
                      ),
                  builder: (context, snap) {
                    final guide = snap.data ??
                        _cachedGuide ??
                        ChurchVisitorGuide.empty(
                          diocese: _selectedDiocese,
                          churchName: safeChurch,
                        );
                    return _buildFirstTimeVisitCard(p, guide);
                  },
                ),

                const SizedBox(height: 14),

                // 3. Direct Live Liturgy shortcut for THIS exact church
                PressScale(
                  scale: 0.985,
                  onTap: () => Navigator.push(
                    context,
                    luxeRoute(
                      LiveLiturgySyncView(
                        initialMode: LiveLiturgyViewMode.memberFollow,
                        initialDiocese: _selectedDiocese,
                        initialChurch: safeChurch,
                      ),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.podcasts_rounded, color: p.gold, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'تابع القداس في هذه الكنيسة',
                                style: GoogleFonts.cairo(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: p.ink,
                                ),
                              ),
                              Text(
                                'اعرف إحنا فين في القداس دلوقتي مباشرة',
                                style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_left_rounded, color: p.gold),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFirstTimeVisitCard(AppPalette p, ChurchVisitorGuide guide) {
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.goldBorder, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 10),
            child: Row(
              children: [
                CopticCross(size: 18, color: p.gold),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'أول مرة أزور الكنيسة',
                        style: GoogleFonts.amiri(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                        ),
                      ),
                      Text(
                        guide.churchName,
                        style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
                      ),
                    ],
                  ),
                ),
                if (_canEdit)
                  OutlinedButton.icon(
                    onPressed: () => _openStewardEditor(guide),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.accent,
                      side: BorderSide(color: p.goldBorder),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 15),
                    label: Text(
                      'تحديث',
                      style: GoogleFonts.cairo(fontSize: 11.5, fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
          ),

          // Entrance Photo (graceful fallback: written directions ALWAYS remain visible!)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: guide.hasSafePhotoUrl
                  ? Image.network(
                      guide.entrancePhotoUrl.trim(),
                      height: 175,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _photoFallbackBox(
                        p,
                        'تعذر تحميل صورة المدخل الآن — الوصف المكتوب متاح كاملاً بالأسفل.',
                      ),
                    )
                  : _photoFallbackBox(
                      p,
                      'صورة المدخل: ${ChurchVisitorGuide.unconfirmedLabel}',
                    ),
            ),
          ),

          const SizedBox(height: 14),

          // Structured Verified Info Rows (NEVER guesses missing values!)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _infoRow(
                  p: p,
                  icon: Icons.place_outlined,
                  label: 'أقرب علامة معروفة',
                  value: guide.displayLandmark,
                  unconfirmed: guide.nearestLandmark.trim().isEmpty,
                ),
                _infoRow(
                  p: p,
                  icon: Icons.directions_walk_rounded,
                  label: 'وصف الوصول',
                  value: guide.displayDirections,
                  unconfirmed: guide.arrivalDirections.trim().isEmpty,
                ),
                _infoRow(
                  p: p,
                  icon: Icons.accessible_rounded,
                  label: 'مدخل مناسب للكراسي المتحركة',
                  value: guide.displayWheelchairStatus,
                  unconfirmed: guide.wheelchairAccessStatus == 'unknown',
                ),
                _infoRow(
                  p: p,
                  icon: Icons.meeting_room_outlined,
                  label: 'مكان الاجتماع',
                  value: guide.displayMeetingLocation,
                  unconfirmed: guide.meetingLocation.trim().isEmpty,
                ),
                const Divider(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Icon(Icons.verified_outlined, size: 15, color: p.gold),
                    Text(
                      'آخر تحديث: ${guide.displayLastUpdated}',
                      style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: p.inkSecondary,
                      ),
                    ),
                    if (guide.updatedByName.trim().isNotEmpty)
                      Text(
                        '• راجعها: ${guide.updatedByName}',
                        style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted),
                      ),
                  ],
                ),
                if (!_canEdit) ...[
                  const SizedBox(height: 6),
                  Text(
                    'يضيف هذه المعلومات ويراجعها مسؤول الكنيسة المفوّض فقط (بدون طلب موقعك).',
                    style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted, height: 1.45),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _photoFallbackBox(AppPalette p, String caption) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          Icon(Icons.photo_camera_outlined, color: p.inkMuted, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              caption,
              style: GoogleFonts.cairo(fontSize: 12, color: p.inkSecondary, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow({
    required AppPalette p,
    required IconData icon,
    required String label,
    required String value,
    required bool unconfirmed,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: unconfirmed ? p.surfaceElevated : p.goldSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: unconfirmed ? p.inkMuted : p.gold),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.cairo(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: p.inkSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: unconfirmed ? FontWeight.normal : FontWeight.w600,
                    fontStyle: unconfirmed ? FontStyle.italic : FontStyle.normal,
                    color: unconfirmed ? p.inkMuted : p.ink,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
