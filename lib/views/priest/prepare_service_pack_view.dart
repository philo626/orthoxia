import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/services/audio_player_service.dart';
import '../../core/services/coptic_calendar_service.dart';
import '../../core/services/service_prep_pack_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../models/coptic_churches_catalog.dart';

/// «جهّزلي خدمة بكرة» — Offline Service Pack Builder for Priests & Deacons:
/// - Choose Church + Date (defaults to tomorrow!) + Service Type
/// - Assembles authentic readings, Synaxarium, prayers, and hymns from the project calendar & library
/// - Displays full item list, download size before starting, and status:
///   «جاهز بدون نت» | «محتاج تنزيل» | «غير متاح»
/// - Retry for failed items, strict deduplication (never downloads the same file twice)
/// - Partial pack remains usable if any item is missing/unavailable
/// - «ابدأ الخدمة» opens the first part (or resumes saved last position) cleanly even in Airplane Mode!
class PrepareServicePackView extends StatefulWidget {
  final PreparedServicePack? overridePack;

  const PrepareServicePackView({
    super.key,
    this.overridePack,
  });

  @override
  State<PrepareServicePackView> createState() => _PrepareServicePackViewState();
}

class _PrepareServicePackViewState extends State<PrepareServicePackView> {
  final ServicePrepPackService _packService = ServicePrepPackService();
  final StorageService _storage = StorageService();

  late String _selectedDiocese;
  late String _selectedChurch;
  late DateTime _selectedDate;
  String _selectedServiceType = 'liturgy_basil';

  PreparedServicePack? _activePack;
  List<PreparedServicePack> _savedPacks = [];
  bool _isAssembling = false;
  bool _isDownloading = false;

  @override
  void initState() {
    super.initState();
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _selectedDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);

    final savedDiocese = _storage.isPriestRole()
        ? _storage.getPriestDiocese()
        : _storage.getConfessionFatherDiocese();
    final savedChurch = _storage.isPriestRole()
        ? _storage.getPriestChurch()
        : _storage.getConfessionFatherChurch();

    _selectedDiocese = CopticDiocesesCatalog.dioceses.contains(savedDiocese)
        ? savedDiocese
        : CopticDiocesesCatalog.dioceses.first;
    final churches = CopticDiocesesCatalog.churchesFor(_selectedDiocese);
    _selectedChurch = churches.contains(savedChurch) ? savedChurch : churches.first;

    _activePack = widget.overridePack;
    if (widget.overridePack == null) {
      _loadSavedPacks();
    }
  }

  Future<void> _loadSavedPacks() async {
    final packs = await _packService.loadSavedPacks();
    if (mounted) {
      setState(() {
        _savedPacks = packs;
        if (_activePack == null && packs.isNotEmpty) {
          _activePack = packs.first;
        }
      });
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: now.subtract(const Duration(days: 7)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = DateTime(picked.year, picked.month, picked.day));
    }
  }

  Future<void> _assemblePack() async {
    setState(() => _isAssembling = true);
    try {
      final pack = await _packService.assemblePack(
        diocese: _selectedDiocese,
        churchName: _selectedChurch,
        date: _selectedDate,
        serviceType: _selectedServiceType,
      );
      final allSaved = await _packService.loadSavedPacks(verifyFiles: false);
      if (mounted) {
        setState(() {
          _activePack = pack;
          _savedPacks = allSaved;
        });
      }
    } finally {
      if (mounted) setState(() => _isAssembling = false);
    }
  }

  Future<void> _downloadAllPending() async {
    final pack = _activePack;
    if (pack == null || _isDownloading) return;
    setState(() => _isDownloading = true);
    try {
      final updated = await _packService.downloadPendingItems(
        pack,
        onProgress: (prog) {
          if (mounted) setState(() => _activePack = prog);
        },
      );
      final allSaved = await _packService.loadSavedPacks(verifyFiles: false);
      if (mounted) {
        setState(() {
          _activePack = updated;
          _savedPacks = allSaved;
        });
      }
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  Future<void> _retrySingleItem(int index) async {
    final pack = _activePack;
    if (pack == null || _isDownloading || index < 0 || index >= pack.items.length) return;
    setState(() => _isDownloading = true);
    try {
      final working = List<ServicePackItem>.from(pack.items);
      working[index] = working[index].copyWith(availability: PackItemAvailability.downloading);
      setState(() => _activePack = pack.copyWith(items: List.unmodifiable(working)));

      final result = await _packService.downloadItem(pack.items[index]);
      working[index] = result;
      final updated = pack.copyWith(
        items: List.unmodifiable(working),
        updatedAtIso: DateTime.now().toIso8601String(),
      );
      await _packService.savePack(updated);
      if (mounted) setState(() => _activePack = updated);
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  Future<void> _openServiceReader(PreparedServicePack pack, {bool restartFromFirst = false}) async {
    final usable = pack.usableItems;
    if (usable.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('لا توجد عناصر جاهزة حالياً لفتح الخدمة.', style: GoogleFonts.cairo(fontSize: 12.5))),
      );
      return;
    }
    final startIdx = restartFromFirst
        ? 0
        : pack.lastPartIndex.clamp(0, usable.length - 1);
    await Navigator.push(
      context,
      luxeRoute(
        PreparedPackReaderView(
          pack: pack,
          initialPartIndex: startIdx,
        ),
      ),
    );
    if (widget.overridePack == null) {
      await _loadSavedPacks();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final churches = CopticDiocesesCatalog.churchesFor(_selectedDiocese);
    final safeChurch = churches.contains(_selectedChurch) ? _selectedChurch : churches.first;
    final selectedCoptic = CopticCalendarService.fromGregorian(
      DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day, 8),
    );
    final dateLabel =
        '${_selectedDate.day.toString().padLeft(2, '0')}/${_selectedDate.month.toString().padLeft(2, '0')}/${_selectedDate.year}';

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        elevation: 0,
        title: Text(
          'جهّزلي خدمة بكرة',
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
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
              children: [
                // 1. Setup Card (Church + Date + Service Type)
                Container(
                  padding: const EdgeInsets.all(15),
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
                          Icon(Icons.offline_pin_rounded, color: p.gold, size: 21),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'تجهيز باقة الخدمة كاملة لوضع الطيران',
                              style: GoogleFonts.amiri(
                                fontSize: 20,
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
                        onChanged: (v) {
                          if (v == null) return;
                          final list = CopticDiocesesCatalog.churchesFor(v);
                          setState(() {
                            _selectedDiocese = v;
                            _selectedChurch = list.first;
                          });
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: safeChurch,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'الكنيسة',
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
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedChurch = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: _pickDate,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                          decoration: BoxDecoration(
                            color: p.surfaceElevated,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: p.border),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.calendar_month_rounded, color: p.gold, size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'تاريخ الخدمة: $dateLabel',
                                      style: GoogleFonts.cairo(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: p.ink,
                                      ),
                                    ),
                                    Text(
                                      'التقويم القبطي: ${selectedCoptic.formatted} • ${selectedCoptic.seasonName}',
                                      style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.edit_calendar_rounded, color: p.accent, size: 18),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'نوع الخدمة:',
                        style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.bold, color: p.ink),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final st in ServicePrepPackService.serviceTypes)
                            ChoiceChip(
                              selected: _selectedServiceType == st.id,
                              onSelected: (_) => setState(() => _selectedServiceType = st.id),
                              label: Text(
                                st.label,
                                style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: _selectedServiceType == st.id ? p.onAccent : p.ink,
                                ),
                              ),
                              selectedColor: p.accent,
                              backgroundColor: p.surfaceElevated,
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        onPressed: _isAssembling ? null : _assemblePack,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: p.accent,
                          foregroundColor: p.onAccent,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: _isAssembling
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: p.onAccent),
                              )
                            : const Icon(Icons.inventory_2_outlined),
                        label: Text(
                          'تجميع عناصر الخدمة وحساب حجم التنزيل',
                          style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),

                // 2. Previously Saved Offline Packs (instant access after restart in Airplane Mode!)
                if (_savedPacks.length > 1) ...[
                  const SizedBox(height: 14),
                  Text(
                    'الباقات المحفوظة على جهازك (تعمل في وضع الطيران):',
                    style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.bold, color: p.ink),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _savedPacks.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, idx) {
                        final sp = _savedPacks[idx];
                        final isSel = _activePack?.packId == sp.packId;
                        return ChoiceChip(
                          selected: isSel,
                          onSelected: (_) => setState(() => _activePack = sp),
                          label: Text(
                            '${sp.serviceTypeLabel} • ${sp.dateIso}',
                            style: GoogleFonts.cairo(
                              fontSize: 11.5,
                              color: isSel ? p.onAccent : p.ink,
                            ),
                          ),
                          selectedColor: p.accent,
                          backgroundColor: p.surface,
                        );
                      },
                    ),
                  ),
                ],

                // 3. Active Pack Manifest, Pre-Download Size, Item Statuses, Download & Start Service!
                if (_activePack != null) ...[
                  const SizedBox(height: 16),
                  _buildPackManifestSection(p, _activePack!),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPackManifestSection(AppPalette p, PreparedServicePack pack) {
    final pendingBytes = pack.totalPendingDownloadBytes;
    final hasDownloadable = pack.pendingCount > 0 || pack.failedCount > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Summary + Pre-Download Size + Start Service CTA
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.goldBorder, width: 1.3),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CopticCross(size: 18, color: p.gold),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${pack.serviceTypeLabel} — ${pack.copticDateLabel}',
                          style: GoogleFonts.amiri(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                          ),
                        ),
                        Text(
                          '${pack.churchName} • ${pack.dateIso} • ${pack.copticSeasonName}',
                          style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _statPill(p, 'جاهز بدون نت: ${pack.readyCount}', p.sage),
                  if (pack.pendingCount > 0)
                    _statPill(p, 'محتاج تنزيل: ${pack.pendingCount}', p.gold),
                  if (pack.failedCount > 0)
                    _statPill(p, 'فشل: ${pack.failedCount}', p.crimson),
                  if (pack.unavailableCount > 0)
                    _statPill(p, 'غير متاح: ${pack.unavailableCount}', p.inkMuted),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: p.goldSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.goldBorder),
                ),
                child: Text(
                  hasDownloadable
                      ? 'حجم التنزيل المطلوب قبل البدء: ${ServicePrepPackService.formatBytesAr(pendingBytes, isEstimate: pack.hasAnyEstimatedSize)} (الملفات المحفوظة سابقاً لا يُعاد تنزيلها).'
                      : 'كل العناصر المتاحة جاهزة بالفعل بدون نت ✓ (حجم التنزيل المطلوب: 0 ك.ب).',
                  style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: p.ink),
                ),
              ),
              const SizedBox(height: 12),
              if (hasDownloadable) ...[
                OutlinedButton.icon(
                  onPressed: _isDownloading ? null : _downloadAllPending,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: p.ink,
                    side: BorderSide(color: p.goldBorder),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: _isDownloading
                      ? SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(strokeWidth: 2, color: p.gold),
                        )
                      : const Icon(Icons.download_for_offline_rounded),
                  label: Text(
                    _isDownloading
                        ? 'جاري تنزيل العناصر المطلوبة...'
                        : 'تنزيل العناصر المحتاجة تنزيل (${pack.pendingCount + pack.failedCount})',
                    style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              ElevatedButton.icon(
                onPressed: pack.usableItems.isEmpty
                    ? null
                    : () => _openServiceReader(pack, restartFromFirst: pack.lastPartIndex == 0),
                style: ElevatedButton.styleFrom(
                  backgroundColor: p.sage,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(
                  pack.lastPartIndex > 0
                      ? 'ابدأ الخدمة (متابعة من الجزء ${pack.lastPartIndex + 1})'
                      : 'ابدأ الخدمة (تعمل بدون نت)',
                  style: GoogleFonts.cairo(fontSize: 13.5, fontWeight: FontWeight.bold),
                ),
              ),
              if (pack.unavailableCount > 0 || pack.failedCount > 0) ...[
                const SizedBox(height: 6),
                Text(
                  'ملاحظة: العناصر الجاهزة (${pack.readyCount}) قابلة للاستخدام بالكامل حتى لو يوجد عنصر ناقص أو فشل تنزيله.',
                  style: GoogleFonts.cairo(fontSize: 11, color: p.inkSecondary),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 14),
        Text(
          'قائمة عناصر الخدمة (${pack.items.length} عنصر):',
          style: GoogleFonts.cairo(fontSize: 13.5, fontWeight: FontWeight.bold, color: p.ink),
        ),
        const SizedBox(height: 8),

        // Per-Item List with Exact Status Badges + Retry Button for Failed Items
        for (int i = 0; i < pack.items.length; i++)
          _buildItemCard(p, pack.items[i], i),
      ],
    );
  }

  Widget _statPill(AppPalette p, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: GoogleFonts.cairo(fontSize: 11.5, fontWeight: FontWeight.bold, color: p.ink),
      ),
    );
  }

  Widget _buildItemCard(AppPalette p, ServicePackItem item, int index) {
    final badgeColor = switch (item.availability) {
      PackItemAvailability.readyOffline => p.sage,
      PackItemAvailability.needsDownload => p.gold,
      PackItemAvailability.downloading => p.accent,
      PackItemAvailability.failed => p.crimson,
      PackItemAvailability.unavailable => p.inkMuted,
    };

    final icon = switch (item.kind) {
      PackItemKind.reading => Icons.auto_stories_rounded,
      PackItemKind.synaxarium => Icons.history_edu_rounded,
      PackItemKind.prayer => Icons.menu_book_rounded,
      PackItemKind.hymnAudio => Icons.music_note_rounded,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 19, color: badgeColor),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                    if (item.subtitle.isNotEmpty)
                      Text(
                        item.subtitle,
                        style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
                      ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        item.statusLabelAr,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: badgeColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (item.kind == PackItemKind.hymnAudio &&
              item.availability != PackItemAvailability.unavailable) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'الحجم: ${ServicePrepPackService.formatBytesAr(item.sizeBytes, isEstimate: item.sizeIsEstimate)}',
                  style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted),
                ),
                if (item.availability == PackItemAvailability.failed)
                  TextButton.icon(
                    onPressed: _isDownloading ? null : () => _retrySingleItem(index),
                    icon: Icon(Icons.refresh_rounded, size: 16, color: p.crimson),
                    label: Text(
                      'إعادة المحاولة',
                      style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: p.crimson,
                      ),
                    ),
                  ),
              ],
            ),
            if (item.errorMessage.isNotEmpty)
              Text(
                item.errorMessage,
                style: GoogleFonts.cairo(fontSize: 11, color: p.crimson),
              ),
          ],
        ],
      ),
    );
  }
}

/// Offline Service Reader launched by «ابدأ الخدمة»:
/// - Opens directly to part 0 (or saved `lastPartIndex`)
/// - Saves last position locally on every step (survives app kill & Airplane Mode!)
/// - Plays cached local audio files completely offline via `AudioPlayerService.playLocalFile`!
class PreparedPackReaderView extends StatefulWidget {
  final PreparedServicePack pack;
  final int initialPartIndex;

  const PreparedPackReaderView({
    super.key,
    required this.pack,
    this.initialPartIndex = 0,
  });

  @override
  State<PreparedPackReaderView> createState() => _PreparedPackReaderViewState();
}

class _PreparedPackReaderViewState extends State<PreparedPackReaderView> {
  final ServicePrepPackService _packService = ServicePrepPackService();
  late final List<ServicePackItem> _items;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _items = widget.pack.usableItems;
    _currentIndex = _items.isEmpty
        ? 0
        : widget.initialPartIndex.clamp(0, _items.length - 1);
    _persistPosition(_currentIndex);
  }

  Future<void> _persistPosition(int idx) async {
    await _packService.saveLastPartIndex(widget.pack.packId, idx);
  }

  void _goTo(int idx) {
    if (_items.isEmpty) return;
    final clamped = idx.clamp(0, _items.length - 1);
    HapticFeedback.selectionClick();
    setState(() => _currentIndex = clamped);
    _persistPosition(clamped);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final item = _items.isNotEmpty ? _items[_currentIndex] : null;

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        elevation: 0,
        title: Text(
          '${widget.pack.serviceTypeLabel} (بدون نت)',
          style: GoogleFonts.amiri(fontSize: 21, fontWeight: FontWeight.bold, color: p.ink),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: item == null
                ? Center(
                    child: Text(
                      'لا توجد أجزاء متاحة في هذه الباقة.',
                      style: GoogleFonts.cairo(fontSize: 14, color: p.inkSecondary),
                    ),
                  )
                : Column(
                    children: [
                      // Position header
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          decoration: BoxDecoration(
                            color: p.goldSoft,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: p.goldBorder),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.bookmark_added_rounded, color: p.gold, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'الجزء ${_currentIndex + 1} من ${_items.length} • يتم حفظ الموضع تلقائياً',
                                  style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: p.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Quick jump strip
                      SizedBox(
                        height: 38,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          itemCount: _items.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 6),
                          itemBuilder: (_, idx) => ChoiceChip(
                            selected: idx == _currentIndex,
                            onSelected: (_) => _goTo(idx),
                            label: Text(
                              '${idx + 1}. ${_items[idx].title}',
                              style: GoogleFonts.cairo(
                                fontSize: 11.5,
                                color: idx == _currentIndex ? p.onAccent : p.ink,
                              ),
                            ),
                            selectedColor: p.accent,
                            backgroundColor: p.surface,
                          ),
                        ),
                      ),

                      const SizedBox(height: 8),

                      // Content Reader
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: p.surface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: p.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    item.title,
                                    style: GoogleFonts.amiri(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: p.isDark ? p.gold : p.crimson,
                                    ),
                                  ),
                                  if (item.subtitle.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      item.subtitle,
                                      style: GoogleFonts.cairo(fontSize: 12, color: p.inkSecondary),
                                    ),
                                  ],
                                  if (item.kind == PackItemKind.hymnAudio &&
                                      item.localFilePath.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    ElevatedButton.icon(
                                      onPressed: () async {
                                        final ok = await AudioPlayerService().playLocalFile(
                                          item.localFilePath,
                                          title: item.title,
                                        );
                                        if (!context.mounted) return;
                                        if (!ok) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'تعذر تشغيل الملف الصوتي المحفوظ.',
                                                style: GoogleFonts.cairo(fontSize: 12.5),
                                              ),
                                            ),
                                          );
                                        }
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: p.accent,
                                        foregroundColor: p.onAccent,
                                      ),
                                      icon: const Icon(Icons.play_arrow_rounded),
                                      label: Text(
                                        'تشغيل التسجيل المحفوظ بدون نت',
                                        style: GoogleFonts.cairo(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                  const Divider(height: 22),
                                  if (item.contentText.isNotEmpty)
                                    Text(
                                      item.contentText,
                                      style: GoogleFonts.amiri(
                                        fontSize: 19,
                                        height: 1.85,
                                        color: p.ink,
                                      ),
                                    ),
                                  if (item.arabizedText.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    Text(
                                      item.arabizedText,
                                      style: GoogleFonts.cairo(
                                        fontSize: 13.5,
                                        height: 1.65,
                                        color: p.gold,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                  if (item.copticText.isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Text(
                                      item.copticText,
                                      style: TextStyle(
                                        fontFamily: 'Coptic',
                                        fontSize: 14.5,
                                        height: 1.6,
                                        color: p.inkSecondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Bottom Next / Prev Bar
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _currentIndex > 0 ? () => _goTo(_currentIndex - 1) : null,
                                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                                label: Text('السابق', style: GoogleFonts.cairo(fontSize: 13)),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: ElevatedButton.icon(
                                onPressed: _currentIndex < _items.length - 1
                                    ? () => _goTo(_currentIndex + 1)
                                    : null,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: p.accent,
                                  foregroundColor: p.onAccent,
                                ),
                                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                                label: Text(
                                  'الجزء التالي',
                                  style: GoogleFonts.cairo(fontSize: 13.5, fontWeight: FontWeight.bold),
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
}
