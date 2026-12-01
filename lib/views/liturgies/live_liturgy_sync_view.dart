import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/services/coptic_calendar_service.dart';
import '../../core/services/live_liturgy_service.dart';
import '../../core/services/sign_language_liturgy_catalog.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../models/coptic_churches_catalog.dart';
import '../../models/liturgy_model.dart';
import '../../providers/liturgy_provider.dart';
import 'liturgy_reader_view.dart';

enum LiveLiturgyViewMode { memberFollow, priestStart, deaconControl }

/// «القداس للجميع» — 4 Inclusive Family Display Profiles synced to the same Deacon live part!
enum LiturgyForAllProfile {
  copticMeaning,
  largeSenior,
  englishBilingual,
  signLanguage,
}

/// «إحنا فين في القداس؟» — Church-Isolated Live Liturgy Sync Screen:
/// - Priest mode («ابدأ الخدمة»): pick Church + Liturgy, open live tracking,
///   manage parts directly OR delegate ONE single service to a Deacon (`DM-XXXX`)
///   with ZERO access to confession/attendance data.
/// - Deacon mode («تفويض شماس»): claim `DM-XXXX` for that ONE service, control
///   Next («التالي»), Prev («السابق»), and direct section jump to fix mis-taps.
/// - Member mode («تابع القداس»): follow own church's active live part with real
///   Liturgy text & daily readings, browse freely + «ارجع للجزء الحالي»,
///   keep cached text open offline with «آخر جزء وصلك», and clear reconnect/ended states.
class LiveLiturgySyncView extends StatefulWidget {
  final LiveLiturgyViewMode initialMode;
  final String? initialDiocese;
  final String? initialChurch;

  /// Optional test/preview overrides so automated tests verify live/offline/ended states cleanly.
  final Stream<LiveLiturgySession?>? overrideSessionStream;
  final LiveLiturgySession? overrideOfflineSnapshot;
  final Liturgy? overrideLiturgy;

  const LiveLiturgySyncView({
    super.key,
    this.initialMode = LiveLiturgyViewMode.memberFollow,
    this.initialDiocese,
    this.initialChurch,
    this.overrideSessionStream,
    this.overrideOfflineSnapshot,
    this.overrideLiturgy,
  });

  @override
  State<LiveLiturgySyncView> createState() => _LiveLiturgySyncViewState();
}

class _LiveLiturgySyncViewState extends State<LiveLiturgySyncView> {
  final LiveLiturgyService _service = LiveLiturgyService();
  final StorageService _storage = StorageService();
  final TextEditingController _deaconCodeCtrl = TextEditingController();
  final TextEditingController _deaconNameCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  late LiveLiturgyViewMode _mode;
  late String _selectedDiocese;
  late String _selectedChurch;
  String _selectedLiturgyId = 'liturgy_basil';

  // Active controlled session (for Priest or delegated Deacon)
  String? _controlledSessionId;
  LiveLiturgySession? _controlledFallback;
  bool _isBusy = false;

  // Member view state + «القداس للجميع» 4-Mode Accessibility Profile
  static const String _kProfilePrefsKey = 'liturgy_for_all_profile_v1';
  final SignLanguageLiturgyCatalog _signCatalog = SignLanguageLiturgyCatalog();
  LiveLiturgySession? _cachedOfflineSnapshot;
  bool _isFollowingLive = true;
  int _manualSectionIndex = 0;
  bool _wasOfflinePreviously = false;
  bool _showReconnectedBanner = false;
  bool _showCoptic = true;
  bool _showArabized = true;
  LiturgyForAllProfile _displayProfile = LiturgyForAllProfile.copticMeaning;
  int? _lastLiveSectionNotified;
  bool _visualTransitionFlash = false;
  Timer? _flashTimer;

  // Daily readings & Coptic date for reading slots (Pauline, Catholic, Acts, Synaxarium, Gospel)
  Map<String, Map<String, String>> _dailyReadings = {};
  late CopticDate _copticToday;

  static const List<({String id, String title, String subtitle})> _liturgyOptions = [
    (id: 'liturgy_basil', title: 'القداس الباسيلي', subtitle: 'الأكثر استخداماً على مدار السنة'),
    (id: 'liturgy_gregory', title: 'القداس الغريغوري', subtitle: 'للأعياد السيدية الكبرى'),
    (id: 'liturgy_cyril', title: 'القداس الكيرلسي', subtitle: 'للأصوام وشهر كيهك والصوم الكبير'),
  ];

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _copticToday = CopticCalendarService.todayLiturgical();

    final savedDiocese = widget.initialDiocese?.trim().isNotEmpty == true
        ? widget.initialDiocese!.trim()
        : (_mode == LiveLiturgyViewMode.priestStart
            ? _storage.getPriestDiocese()
            : _storage.getConfessionFatherDiocese());
    final savedChurch = widget.initialChurch?.trim().isNotEmpty == true
        ? widget.initialChurch!.trim()
        : (_mode == LiveLiturgyViewMode.priestStart
            ? _storage.getPriestChurch()
            : _storage.getConfessionFatherChurch());

    _selectedDiocese = CopticDiocesesCatalog.dioceses.contains(savedDiocese)
        ? savedDiocese
        : CopticDiocesesCatalog.dioceses.first;
    final churches = CopticDiocesesCatalog.churchesFor(_selectedDiocese);
    _selectedChurch = churches.contains(savedChurch) ? savedChurch : churches.first;

    _deaconNameCtrl.text = _storage.hasCustomUserName() ? _storage.getUserName() : '';
    _cachedOfflineSnapshot = widget.overrideOfflineSnapshot;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _bootstrapData();
      _loadDisplayProfileAndSignCatalog();
    });
  }

  Future<void> _loadDisplayProfileAndSignCatalog() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_kProfilePrefsKey);
      await _signCatalog.ensureLoaded();
      if (!mounted) return;
      if (saved != null) {
        final match = LiturgyForAllProfile.values.where((e) => e.name == saved);
        if (match.isNotEmpty) {
          setState(() => _displayProfile = match.first);
        } else {
          setState(() {});
        }
      } else {
        setState(() {});
      }
    } catch (_) {}
  }

  Future<void> _setDisplayProfile(LiturgyForAllProfile profile) async {
    HapticFeedback.selectionClick();
    setState(() => _displayProfile = profile);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kProfilePrefsKey, profile.name);
    } catch (_) {}
  }

  void _handleLiveSectionAdvance(int liveIdx, bool isLive, bool reduceMotion) {
    if (!isLive) return;
    if (_lastLiveSectionNotified != null && _lastLiveSectionNotified != liveIdx) {
      if (_displayProfile == LiturgyForAllProfile.signLanguage) {
        HapticFeedback.heavyImpact();
        if (!reduceMotion) {
          _flashTimer?.cancel();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            setState(() => _visualTransitionFlash = true);
            _flashTimer = Timer(const Duration(seconds: 3), () {
              if (mounted) setState(() => _visualTransitionFlash = false);
            });
          });
        }
      } else {
        HapticFeedback.lightImpact();
      }
    }
    _lastLiveSectionNotified = liveIdx;
  }

  bool _offlinePreviewMode = false;

  Future<void> _bootstrapData() async {
    if (widget.overrideLiturgy != null) {
      return;
    }
    if (mounted) {
      await context.read<LiturgyProvider>().loadLiturgies();
    }
    try {
      final readings = await CopticCalendarService.getResolvedLiturgyReadings();
      if (mounted) {
        setState(() => _dailyReadings = readings);
      }
    } catch (_) {}
    if (widget.overrideOfflineSnapshot == null) {
      await _loadOfflineCacheForSelectedChurch();
    }
  }

  Future<void> _loadOfflineCacheForSelectedChurch() async {
    final key = LiveLiturgyService.buildChurchKey(_selectedDiocese, _selectedChurch);
    final cached = await _service.loadOfflineSnapshot(key);
    if (mounted) {
      setState(() => _cachedOfflineSnapshot = cached);
    }
  }

  @override
  void dispose() {
    _flashTimer?.cancel();
    _deaconCodeCtrl.dispose();
    _deaconNameCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Liturgy? _resolveLiturgy(String liturgyId) {
    if (widget.overrideLiturgy != null) return widget.overrideLiturgy;
    final prov = context.read<LiturgyProvider>();
    if (prov.liturgies.isEmpty) return null;
    return prov.liturgies.firstWhere(
      (l) => l.id == liturgyId,
      orElse: () => prov.liturgies.first,
    );
  }

  String _priestDisplayName() {
    final raw = _storage.hasCustomUserName() ? _storage.getUserName() : '';
    final prefix = _storage.getPriestTitlePrefix();
    if (raw.isEmpty) return 'قدس أبونا';
    if (raw.startsWith('أبونا') || raw.startsWith('القس') || raw.startsWith('القمص')) {
      return raw;
    }
    return '$prefix $raw';
  }

  Future<void> _startPriestLiveService() async {
    final liturgy = _resolveLiturgy(_selectedLiturgyId);
    final firstTitle = (liturgy != null && liturgy.sections.isNotEmpty)
        ? liturgy.sections.first.title
        : 'بداية القداس الإلهي';
    final opt = _liturgyOptions.firstWhere(
      (o) => o.id == _selectedLiturgyId,
      orElse: () => _liturgyOptions.first,
    );

    setState(() => _isBusy = true);
    final (created, msg) = await _service.startLiveService(
      diocese: _selectedDiocese,
      churchName: _selectedChurch,
      priestName: _priestDisplayName(),
      liturgyId: _selectedLiturgyId,
      serviceTitleAr: opt.title,
      initialSectionTitle: firstTitle,
    );
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      if (created != null) {
        _controlledSessionId = created.sessionId;
        _controlledFallback = created;
      }
    });
    _toast(msg);
  }

  Future<void> _claimDeaconCode() async {
    setState(() => _isBusy = true);
    final (session, msg) = await _service.claimDeaconDelegation(
      rawCode: _deaconCodeCtrl.text,
      deaconName: _deaconNameCtrl.text,
    );
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      if (session != null) {
        _controlledSessionId = session.sessionId;
        _controlledFallback = session;
      }
    });
    _toast(msg);
  }

  Future<void> _moveToSection(LiveLiturgySession session, Liturgy liturgy, int targetIdx) async {
    if (liturgy.sections.isEmpty) return;
    final clamped = targetIdx.clamp(0, liturgy.sections.length - 1);
    final title = liturgy.sections[clamped].title;
    HapticFeedback.selectionClick();
    final ok = await _service.updateCurrentPart(
      sessionId: session.sessionId,
      sectionIndex: clamped,
      sectionTitle: title,
    );
    if (!mounted) return;
    if (!ok) {
      _toast('تعذر تحديث الجزء الآن. تأكد من الاتصال بالإنترنت أو أن الخدمة ما زالت نشطة.');
    }
  }

  Future<void> _endPriestSession(LiveLiturgySession session) async {
    final ok = await _service.endLiveService(session.sessionId);
    if (!mounted) return;
    if (ok) {
      _toast('تم إنهاء المتابعة المباشرة وإغلاق تفويض الشماس لهذه الخدمة ✓');
    } else {
      _toast('تعذر إنهاء الخدمة حالياً.');
    }
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text, style: GoogleFonts.cairo(fontSize: 12.5))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    // Watch LiturgyProvider only when not overridden in tests
    if (widget.overrideLiturgy == null) {
      context.watch<LiturgyProvider>();
    }

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'القداس للجميع',
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.amiri(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: p.ink,
                height: 1.15,
              ),
            ),
            Text(
              'متابعة حية • خط كبير • English • لغة إشارة',
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.cairo(
                fontSize: 10.5,
                color: p.inkSecondary,
              ),
            ),
          ],
        ),
        actions: [
          if (_mode == LiveLiturgyViewMode.memberFollow)
            IconButton(
              tooltip: _showCoptic ? 'إخفاء القبطي' : 'إظهار القبطي',
              icon: Icon(
                _showCoptic ? Icons.translate_rounded : Icons.translate_outlined,
                color: p.gold,
              ),
              onPressed: () => setState(() => _showCoptic = !_showCoptic),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                // Role / View Mode Switcher (Compact, Wrap-safe for 320px & 1.6x font scale)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      _modeChip(
                        p: p,
                        selected: _mode == LiveLiturgyViewMode.memberFollow,
                        icon: Icons.menu_book_rounded,
                        label: 'تابع القداس',
                        onTap: () => setState(() => _mode = LiveLiturgyViewMode.memberFollow),
                      ),
                      _modeChip(
                        p: p,
                        selected: _mode == LiveLiturgyViewMode.deaconControl,
                        icon: Icons.verified_user_outlined,
                        label: 'تحكّم الشماس',
                        onTap: () => setState(() => _mode = LiveLiturgyViewMode.deaconControl),
                      ),
                      if (_storage.isPriestRole() || widget.initialMode == LiveLiturgyViewMode.priestStart)
                        _modeChip(
                          p: p,
                          selected: _mode == LiveLiturgyViewMode.priestStart,
                          icon: Icons.church_rounded,
                          label: 'ابدأ الخدمة (أبونا)',
                          onTap: () => setState(() => _mode = LiveLiturgyViewMode.priestStart),
                        ),
                    ],
                  ),
                ),

                Expanded(
                  child: AnimatedSwitcher(
                    duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
                    child: switch (_mode) {
                      LiveLiturgyViewMode.priestStart => _buildPriestMode(p),
                      LiveLiturgyViewMode.deaconControl => _buildDeaconMode(p),
                      LiveLiturgyViewMode.memberFollow => _buildMemberMode(p),
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeChip({
    required AppPalette p,
    required bool selected,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ChoiceChip(
      selected: selected,
      onSelected: (_) => onTap(),
      avatar: Icon(
        icon,
        size: 16,
        color: selected ? p.onAccent : p.gold,
      ),
      label: Text(
        label,
        style: GoogleFonts.cairo(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: selected ? p.onAccent : p.ink,
        ),
      ),
      selectedColor: p.accent,
      backgroundColor: p.surface,
      side: BorderSide(color: selected ? p.accent : p.goldBorder),
    );
  }

  // ===========================================================================
  // SHARED CHURCH SELECTOR CARD (ISOLATES EVERY CHURCH BY DETERMINISTIC KEY)
  // ===========================================================================
  Widget _buildChurchSelectorCard(AppPalette p, {required String heading}) {
    final churches = CopticDiocesesCatalog.churchesFor(_selectedDiocese);
    final safeChurch = churches.contains(_selectedChurch) ? _selectedChurch : churches.first;

    return Container(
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
              Icon(Icons.church_rounded, color: p.gold, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  heading,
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
              labelText: 'الإيبارشية / المنطقة',
              labelStyle: GoogleFonts.cairo(fontSize: 12, color: p.inkSecondary),
              filled: true,
              fillColor: p.surfaceElevated,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: p.border),
              ),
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
                _isFollowingLive = true;
              });
              _loadOfflineCacheForSelectedChurch();
            },
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: safeChurch,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'الكنيسة',
              labelStyle: GoogleFonts.cairo(fontSize: 12, color: p.inkSecondary),
              filled: true,
              fillColor: p.surfaceElevated,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: p.border),
              ),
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
              setState(() {
                _selectedChurch = val;
                _isFollowingLive = true;
              });
              _loadOfflineCacheForSelectedChurch();
            },
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 1. PRIEST MODE («ابدأ الخدمة» + SINGLE-SERVICE DEACON DELEGATION)
  // ===========================================================================
  Widget _buildPriestMode(AppPalette p) {
    if (_controlledSessionId != null) {
      return StreamBuilder<LiveLiturgySession?>(
        stream: widget.overrideSessionStream ?? _service.watchSessionById(_controlledSessionId!),
        initialData: _controlledFallback,
        builder: (context, snap) {
          final session = snap.data ?? _controlledFallback;
          if (session == null) {
            return _buildPriestStartForm(p);
          }
          return _buildLiveControllerPanel(p, session: session, isPriestOwner: true);
        },
      );
    }
    return _buildPriestStartForm(p);
  }

  Widget _buildPriestStartForm(AppPalette p) {
    return ListView(
      key: const ValueKey('priest_start_form'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.goldSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.goldBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.podcasts_rounded, color: p.gold, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'اختر الكنيسة ونوع القداس لفتح المتابعة المباشرة للشعب. يمكنك إدارتها بنفسك أو إعطاء كود التفويض لشماس محدد لهذه الخدمة فقط — بدون أي وصول لبيانات الاعتراف أو الحضور.',
                  style: GoogleFonts.cairo(fontSize: 12, color: p.ink, height: 1.55),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _buildChurchSelectorCard(p, heading: '١. اختر الكنيسة (جلسة منفصلة لكل كنيسة)'),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '٢. اختر الخدمة الحالية',
                style: GoogleFonts.cairo(fontSize: 13.5, fontWeight: FontWeight.bold, color: p.ink),
              ),
              const SizedBox(height: 8),
              for (final opt in _liturgyOptions) ...[
                const SizedBox(height: 6),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _selectedLiturgyId = opt.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: _selectedLiturgyId == opt.id ? p.goldSoft : p.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _selectedLiturgyId == opt.id ? p.gold : p.border,
                        width: _selectedLiturgyId == opt.id ? 1.3 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _selectedLiturgyId == opt.id
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          color: _selectedLiturgyId == opt.id ? p.accent : p.inkMuted,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                opt.title,
                                style: GoogleFonts.cairo(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: p.ink,
                                ),
                              ),
                              Text(
                                opt.subtitle,
                                style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _isBusy ? null : _startPriestLiveService,
          style: ElevatedButton.styleFrom(
            backgroundColor: p.accent,
            foregroundColor: p.onAccent,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          icon: _isBusy
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: p.onAccent),
                )
              : const Icon(Icons.play_arrow_rounded),
          label: Text(
            'ابدأ الخدمة وافتح المتابعة المباشرة',
            style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // 2. DEACON MODE (CLAIM SINGLE-SERVICE CODE + NEXT / PREV / DIRECT JUMP)
  // ===========================================================================
  Widget _buildDeaconMode(AppPalette p) {
    if (_controlledSessionId != null) {
      return StreamBuilder<LiveLiturgySession?>(
        stream: widget.overrideSessionStream ?? _service.watchSessionById(_controlledSessionId!),
        initialData: _controlledFallback,
        builder: (context, snap) {
          final session = snap.data ?? _controlledFallback;
          if (session == null) {
            return _buildDeaconClaimForm(p);
          }
          return _buildLiveControllerPanel(p, session: session, isPriestOwner: false);
        },
      );
    }
    return _buildDeaconClaimForm(p);
  }

  Widget _buildDeaconClaimForm(AppPalette p) {
    return ListView(
      key: const ValueKey('deacon_claim_form'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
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
                  Icon(Icons.verified_user_outlined, color: p.gold, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'تفويض شماس لخدمة واحدة فقط',
                      style: GoogleFonts.amiri(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'أدخل كود التفويض الذي أعطاه لك قدس أبونا لهذه الخدمة (مثل DM-4821). الصلاحية مقتصرة على تحريك الجزء الحالي للقداس فقط — ولا تمنح أي وصول لبيانات الاعتراف أو كشف الحضور.',
                style: GoogleFonts.cairo(fontSize: 12, color: p.inkSecondary, height: 1.55),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _deaconCodeCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: 'كود تفويض الخدمة (DM-XXXX)',
                  hintText: 'DM-4821',
                  prefixIcon: Icon(Icons.key_rounded, color: p.gold),
                  filled: true,
                  fillColor: p.surfaceElevated,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _deaconNameCtrl,
                decoration: InputDecoration(
                  labelText: 'اسم الشماس (اختياري — يظهر لأبونا)',
                  prefixIcon: Icon(Icons.person_outline_rounded, color: p.gold),
                  filled: true,
                  fillColor: p.surfaceElevated,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: _isBusy ? null : _claimDeaconCode,
                style: ElevatedButton.styleFrom(
                  backgroundColor: p.accent,
                  foregroundColor: p.onAccent,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: _isBusy
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: p.onAccent),
                      )
                    : const Icon(Icons.login_rounded),
                label: Text(
                  'تفعيل تحكّم الشماس لهذه الخدمة',
                  style: GoogleFonts.cairo(fontSize: 13.5, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Shared Live Controller used by Priest (full controls + delegation + end service)
  /// and Delegated Deacon (Next / Prev / Direct jump ONLY while service is live).
  Widget _buildLiveControllerPanel(
    AppPalette p, {
    required LiveLiturgySession session,
    required bool isPriestOwner,
  }) {
    final liturgy = _resolveLiturgy(session.liturgyId);
    final sections = liturgy?.sections ?? const <LiturgySection>[];
    final safeIdx = sections.isEmpty
        ? 0
        : session.currentSectionIndex.clamp(0, sections.length - 1);
    final currentTitle = sections.isNotEmpty
        ? sections[safeIdx].title
        : (session.currentSectionTitle.isNotEmpty ? session.currentSectionTitle : 'الجزء الحالي');

    return ListView(
      key: ValueKey('ctrl_${session.sessionId}'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
      children: [
        // Live Status Header
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: session.isLive ? p.surface : p.surfaceElevated,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: session.isLive ? p.gold : p.border,
              width: session.isLive ? 1.4 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: session.isLive
                          ? p.sage.withValues(alpha: 0.16)
                          : p.crimson.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      session.isLive ? 'مباشر الآن ●' : 'انتهت الخدمة',
                      style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: session.isLive ? p.sage : p.crimson,
                      ),
                    ),
                  ),
                  Text(
                    session.serviceTitleAr,
                    style: GoogleFonts.amiri(fontSize: 19, fontWeight: FontWeight.bold, color: p.ink),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${session.churchName} • ${session.diocese}',
                style: GoogleFonts.cairo(fontSize: 12, color: p.inkSecondary),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.goldSoft,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: p.goldBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الجزء المعروض الآن للشعب (${safeIdx + 1} من ${sections.length}):',
                      style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      currentTitle,
                      style: GoogleFonts.amiri(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Big Next / Previous Controls
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: (!session.isLive || liturgy == null || safeIdx <= 0)
                          ? null
                          : () => _moveToSection(session, liturgy, safeIdx - 1),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: p.ink,
                        side: BorderSide(color: p.goldBorder),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: Text(
                        'السابق',
                        style: GoogleFonts.cairo(fontSize: 13.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: (!session.isLive || liturgy == null || safeIdx >= sections.length - 1)
                          ? null
                          : () => _moveToSection(session, liturgy, safeIdx + 1),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: p.accent,
                        foregroundColor: p.onAccent,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: Text(
                        'الجزء التالي',
                        style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Single-Service Deacon Delegation Box (Priest only)
        if (isPriestOwner) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.shield_outlined, color: p.gold, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'تفويض شماس لهذه الخدمة فقط',
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: p.goldSoft,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: p.goldBorder),
                      ),
                      child: Text(
                        session.deaconInviteCode,
                        style: GoogleFonts.cairo(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: p.ink,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  session.hasDelegatedDeacon
                      ? 'الشماس المفوّض حالياً: ${session.delegatedDeaconName.isNotEmpty ? session.delegatedDeaconName : 'شماس الخدمة'} (يغيّر الجزء الحالي فقط — بدون أي وصول للاعتراف أو الحضور).'
                      : 'أعطِ الكود أعلاه لشماس الخدمة ليدير الانتقال بين الأجزاء فقط، بدون أي وصول لبيانات الاعتراف أو الحضور.',
                  style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary, height: 1.5),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: session.deaconInviteCode));
                        _toast('تم نسخ كود تفويض الشماس: ${session.deaconInviteCode}');
                      },
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: Text('نسخ الكود', style: GoogleFonts.cairo(fontSize: 12)),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        SharePlus.instance.share(
                          ShareParams(
                            text: 'كود تفويض الشماس لخدمة ${session.serviceTitleAr} في ${session.churchName} (لهذه الخدمة فقط): ${session.deaconInviteCode}',
                          ),
                        );
                      },
                      icon: const Icon(Icons.share_rounded, size: 16),
                      label: Text('إرسال للشماس', style: GoogleFonts.cairo(fontSize: 12)),
                    ),
                    if (session.hasDelegatedDeacon && session.isLive)
                      OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await _service.revokeDeaconDelegation(session.sessionId);
                          if (mounted && ok) _toast('تم إلغاء تفويض الشماس وإصدار كود جديد ✓');
                        },
                        icon: Icon(Icons.person_off_outlined, size: 16, color: p.crimson),
                        label: Text(
                          'إلغاء التفويض',
                          style: GoogleFonts.cairo(fontSize: 12, color: p.crimson),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (session.isLive)
                  ElevatedButton.icon(
                    onPressed: () => _endPriestSession(session),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: p.crimson,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.stop_circle_outlined, size: 18),
                    label: Text(
                      'إنهاء الخدمة وإغلاق المتابعة',
                      style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: () => setState(() {
                      _controlledSessionId = null;
                      _controlledFallback = null;
                    }),
                    icon: const Icon(Icons.restart_alt_rounded, size: 18),
                    label: Text('بدء خدمة جديدة', style: GoogleFonts.cairo(fontSize: 13)),
                  ),
              ],
            ),
          ),
        ] else ...[
          // Deacon privacy & leave footer
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: p.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                Icon(Icons.lock_outline_rounded, size: 16, color: p.sage),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'صلاحيتك مقتصرة على تغيير جزء القداس لهذه الخدمة فقط.',
                    style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _controlledSessionId = null;
                    _controlledFallback = null;
                  }),
                  child: Text('خروج', style: GoogleFonts.cairo(fontSize: 12, color: p.crimson)),
                ),
              ],
            ),
          ),
        ],

        // Direct-Jump List of ALL Real Sections (Fixes Mis-taps Instantly!)
        const SizedBox(height: 16),
        Text(
          'اختيار جزء مباشر (لتصحيح أي ضغطة غلط فوراً):',
          style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: p.ink),
        ),
        const SizedBox(height: 8),
        for (int i = 0; i < sections.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: (!session.isLive || liturgy == null)
                  ? null
                  : () => _moveToSection(session, liturgy, i),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: i == safeIdx ? p.goldSoft : p.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: i == safeIdx ? p.gold : p.border,
                    width: i == safeIdx ? 1.4 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 13,
                      backgroundColor: i == safeIdx ? p.accent : p.surfaceElevated,
                      child: Text(
                        '${i + 1}',
                        style: GoogleFonts.cairo(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: i == safeIdx ? p.onAccent : p.inkSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        sections[i].title,
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: i == safeIdx ? FontWeight.bold : FontWeight.w600,
                          color: p.ink,
                        ),
                      ),
                    ),
                    if (i == safeIdx)
                      Icon(Icons.podcasts_rounded, size: 18, color: p.accent),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ===========================================================================
  // 3. MEMBER MODE («القداس للجميع» — LIVE + 4 INCLUSIVE MODES + OFFLINE FALLBACK)
  // ===========================================================================
  Widget _buildMemberMode(AppPalette p) {
    final churchKey = LiveLiturgyService.buildChurchKey(_selectedDiocese, _selectedChurch);
    final stream = widget.overrideSessionStream ?? _service.watchChurchActiveSession(churchKey);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return StreamBuilder<LiveLiturgySession?>(
      stream: stream,
      builder: (context, snap) {
        final hasError = snap.hasError;
        final liveData = snap.data;

        // Keep locally saved snapshot open if network drops or waiting offline
        final effectiveSession = liveData ?? _cachedOfflineSnapshot;
        final isOfflineView = hasError ||
            (liveData == null && _cachedOfflineSnapshot != null) ||
            (liveData?.isFromOfflineCache ?? false);

        if (isOfflineView) {
          _wasOfflinePreviously = true;
        } else if (liveData != null && !liveData.isFromOfflineCache && _wasOfflinePreviously) {
          _wasOfflinePreviously = false;
          _showReconnectedBanner = true;
        }

        final activeLiturgyId = effectiveSession?.liturgyId ?? 'liturgy_basil';
        final liturgy = _resolveLiturgy(activeLiturgyId);
        final sections = liturgy?.sections ?? const <LiturgySection>[];
        final liveIndex = (effectiveSession != null && sections.isNotEmpty)
            ? effectiveSession.currentSectionIndex.clamp(0, sections.length - 1)
            : 0;

        _handleLiveSectionAdvance(
          liveIndex,
          effectiveSession != null && effectiveSession.isLive && !isOfflineView,
          reduceMotion,
        );

        final displayIndex = (effectiveSession != null && _isFollowingLive)
            ? liveIndex
            : _manualSectionIndex.clamp(0, (sections.length - 1).clamp(0, 999));

        final activeSection = sections.isNotEmpty ? sections[displayIndex] : null;
        final showSectionBody = (effectiveSession != null || _offlinePreviewMode) && activeSection != null;

        return Column(
          key: const ValueKey('member_follow_view'),
          children: [
            // Sticky «ارجع للجزء الحالي» pill whenever user browses freely away from live part
            if (effectiveSession != null && !_isFollowingLive && effectiveSession.isLive)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Material(
                  color: p.accent,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _isFollowingLive = true);
                      if (_scrollCtrl.hasClients) _scrollCtrl.jumpTo(0);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Row(
                        children: [
                          Icon(Icons.my_location_rounded, color: p.onAccent, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'ارجع للجزء الحالي: ${sections.isNotEmpty ? sections[liveIndex].title : effectiveSession.currentSectionTitle}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.cairo(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: p.onAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            Expanded(
              child: ListView(
                controller: _scrollCtrl,
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 36),
                children: [
                  _buildChurchSelectorCard(p, heading: 'اختر كنيستك لمتابعة القداس'),
                  const SizedBox(height: 12),

                  // Connection / Service Lifecycle Status Banner
                  _buildMemberStatusBanner(
                    p: p,
                    session: effectiveSession,
                    isOffline: isOfflineView,
                    reconnected: _showReconnectedBanner,
                  ),

                  const SizedBox(height: 12),

                  // «القداس للجميع» — 4 Inclusive Family Display Profiles synced to same Deacon part!
                  _buildLiturgyForAllProfileBar(p),
                  const SizedBox(height: 12),

                  if (effectiveSession == null && !_offlinePreviewMode) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: p.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'لا توجد متابعة مباشرة نشطة حالياً في $_selectedChurch',
                            style: GoogleFonts.amiri(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'فور ما يبدأ قدس أبونا أو الشماس المفوّض المتابعة المباشرة في هذه الكنيسة، سيظهر الجزء الحالي هنا تلقائياً — بالطريقة التي اخترتها أعلاه لكل فرد في الأسرة.',
                            style: GoogleFonts.cairo(fontSize: 12, color: p.inkSecondary, height: 1.55),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _offlinePreviewMode = true;
                                _isFollowingLive = false;
                                _manualSectionIndex = 0;
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: p.accent,
                              foregroundColor: p.onAccent,
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.accessibility_new_rounded, size: 18),
                            label: Text(
                              'معاينة القداس الباسيلي بالأوضاع الأربعة الآن (بدون نت)',
                              style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.push(context, luxeRoute(const LiturgyReaderView()));
                            },
                            icon: const Icon(Icons.menu_book_rounded, size: 18),
                            label: Text(
                              'فتح الخولاجي الكامل بدون نت',
                              style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else if (showSectionBody) ...[
                    if (effectiveSession == null && _offlinePreviewMode) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          color: p.goldSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: p.goldBorder),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.auto_stories_rounded, size: 17, color: p.gold),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'وضع المتابعة الذاتية (القداس الباسيلي كامل بدون نت) — تنقّل بين الأجزاء بحرية.',
                                style: GoogleFonts.cairo(fontSize: 11.5, fontWeight: FontWeight.w600, color: p.ink),
                              ),
                            ),
                            TextButton(
                              onPressed: () => setState(() => _offlinePreviewMode = false),
                              child: Text('إغلاق', style: GoogleFonts.cairo(fontSize: 11.5, color: p.crimson)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],

                    // Quick Free-Browse Strip so congregation can read freely at their own pace
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: sections.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, idx) {
                          final isShown = idx == displayIndex;
                          final isLiveNow = effectiveSession != null && idx == liveIndex && effectiveSession.isLive;
                          return ChoiceChip(
                            selected: isShown,
                            onSelected: (_) {
                              setState(() {
                                if (effectiveSession != null && idx == liveIndex) {
                                  _isFollowingLive = true;
                                } else {
                                  _isFollowingLive = false;
                                  _manualSectionIndex = idx;
                                }
                              });
                            },
                            label: Text(
                              isLiveNow ? '● ${sections[idx].title}' : sections[idx].title,
                              style: GoogleFonts.cairo(
                                fontSize: 11.5,
                                fontWeight: isShown ? FontWeight.bold : FontWeight.w500,
                                color: isShown ? p.onAccent : p.ink,
                              ),
                            ),
                            selectedColor: p.accent,
                            backgroundColor: p.surface,
                            side: BorderSide(color: isLiveNow ? p.gold : p.border),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Synchronized Sign-Language Stage & Visual Altar Cue (Deaf-friendly mode)
                    if (_displayProfile == LiturgyForAllProfile.signLanguage) ...[
                      _buildSignLanguageStageCard(
                        p,
                        liturgyId: activeLiturgyId,
                        sectionIndex: displayIndex,
                        sectionTitle: activeSection.title,
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Current Section Card adapted cleanly to selected «القداس للجميع» display profile
                    AnimatedContainer(
                      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 280),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: _visualTransitionFlash ? p.gold : p.goldBorder,
                          width: _visualTransitionFlash ? 2.4 : 1.0,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              CopticCross(size: 16, color: p.gold),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _displayProfile == LiturgyForAllProfile.englishBilingual &&
                                        activeSection.titleEn.trim().isNotEmpty
                                    ? Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          Directionality(
                                            textDirection: TextDirection.ltr,
                                            child: Text(
                                              activeSection.titleEn,
                                              style: GoogleFonts.crimsonPro(
                                                fontSize: 22,
                                                fontWeight: FontWeight.bold,
                                                color: p.isDark ? p.gold : p.crimson,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            activeSection.title,
                                            style: GoogleFonts.amiri(
                                              fontSize: 16.5,
                                              fontWeight: FontWeight.w600,
                                              color: p.inkSecondary,
                                            ),
                                          ),
                                        ],
                                      )
                                    : Text(
                                        activeSection.title,
                                        style: GoogleFonts.amiri(
                                          fontSize: _displayProfile == LiturgyForAllProfile.largeSenior
                                              ? 26
                                              : (_displayProfile == LiturgyForAllProfile.signLanguage ? 23 : 21),
                                          fontWeight: FontWeight.bold,
                                          color: p.isDark ? p.gold : p.crimson,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              Text(
                                effectiveSession != null
                                    ? '${effectiveSession.serviceTitleAr} • ${effectiveSession.churchName}'
                                    : 'القداس الباسيلي • وضع المتابعة الذاتية',
                                style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
                              ),
                              if (_displayProfile == LiturgyForAllProfile.copticMeaning)
                                InkWell(
                                  onTap: () => setState(() => _showArabized = !_showArabized),
                                  child: Text(
                                    _showArabized ? 'إخفاء المعرّب' : 'إظهار المعرّب',
                                    style: GoogleFonts.cairo(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: p.accent,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          if (_displayProfile == LiturgyForAllProfile.copticMeaning &&
                              activeSection.tafseer.trim().isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(11),
                              decoration: BoxDecoration(
                                color: p.goldSoft,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: p.goldBorder),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(Icons.lightbulb_outline_rounded, size: 17, color: p.gold),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'المعنى الروحي: ${activeSection.tafseer}',
                                      style: GoogleFonts.cairo(
                                        fontSize: 12,
                                        height: 1.55,
                                        color: p.ink,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const Divider(height: 22),
                          for (final verse in activeSection.verses) ...[
                            if (verse.role == 'reading_slot')
                              _buildResolvedSlotWidget(p, verse.arabic)
                            else if (_displayProfile == LiturgyForAllProfile.signLanguage &&
                                verse.role == 'priest_silent')
                              const SizedBox.shrink()
                            else
                              _buildVerseCard(p, verse),
                          ],
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () async {
                              if (widget.overrideLiturgy == null) {
                                final prov = context.read<LiturgyProvider>();
                                await prov.loadLiturgies();
                                prov.selectLiturgyById(activeLiturgyId);
                              }
                              if (!context.mounted) return;
                              Navigator.push(
                                context,
                                luxeRoute(LiturgyReaderView(initialSectionIndex: displayIndex)),
                              );
                            },
                            icon: const Icon(Icons.open_in_new_rounded, size: 17),
                            label: Text(
                              'فتح هذا الجزء في الخولاجي الكامل',
                              style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildLiturgyForAllProfileBar(AppPalette p) {
    final profiles = [
      (
        profile: LiturgyForAllProfile.copticMeaning,
        label: 'قبطي + المعنى',
        icon: Icons.translate_rounded,
      ),
      (
        profile: LiturgyForAllProfile.largeSenior,
        label: 'خط كبير',
        icon: Icons.format_size_rounded,
      ),
      (
        profile: LiturgyForAllProfile.englishBilingual,
        label: 'English',
        icon: Icons.language_rounded,
      ),
      (
        profile: LiturgyForAllProfile.signLanguage,
        label: 'لغة الإشارة',
        icon: Icons.sign_language_rounded,
      ),
    ];

    final subtitle = switch (_displayProfile) {
      LiturgyForAllProfile.copticMeaning => 'عربي + معرّب + قبطي + المعنى الروحي للجزء الحالي.',
      LiturgyForAllProfile.largeSenior => 'خط عربي كبير واضح ومريح للعين بدون ازدحام — مناسب لكبار السن.',
      LiturgyForAllProfile.englishBilingual => 'Church-standard English liturgical text synced live with Coptic.',
      LiturgyForAllProfile.signLanguage => 'تنبيه بصري واهتزاز عند تغيّر الجزء + إرشاد المذبح + مقاطع لغة الإشارة المُراجعة.',
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.goldBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.diversity_3_rounded, color: p.gold, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'القداس للجميع — اختر طريقتك في المتابعة:',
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
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final item in profiles)
                ChoiceChip(
                  selected: _displayProfile == item.profile,
                  onSelected: (_) => _setDisplayProfile(item.profile),
                  avatar: Icon(
                    item.icon,
                    size: 16,
                    color: _displayProfile == item.profile ? p.onAccent : p.gold,
                  ),
                  label: Text(
                    item.label,
                    style: GoogleFonts.cairo(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: _displayProfile == item.profile ? p.onAccent : p.ink,
                    ),
                  ),
                  selectedColor: p.accent,
                  backgroundColor: p.surfaceElevated,
                  side: BorderSide(
                    color: _displayProfile == item.profile ? p.accent : p.border,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: GoogleFonts.cairo(fontSize: 11, color: p.inkSecondary, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _buildSignLanguageStageCard(
    AppPalette p, {
    required String liturgyId,
    required int sectionIndex,
    required String sectionTitle,
  }) {
    final meta = _signCatalog.getSectionMeta(liturgyId, sectionIndex);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _visualTransitionFlash
            ? p.gold.withValues(alpha: 0.16)
            : p.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _visualTransitionFlash ? p.gold : p.accent.withValues(alpha: 0.55),
          width: _visualTransitionFlash ? 2.4 : 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Icon(Icons.sign_language_rounded, color: p.accent, size: 22),
              Text(
                'وضع لغة الإشارة والتنبيه البصري',
                style: GoogleFonts.cairo(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: p.ink,
                ),
              ),
              if (_visualTransitionFlash)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: p.gold,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'انتقل الشماس الآن ●',
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          // High-contrast Visual Altar Cue
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: p.goldBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ما يحدث الآن على المذبح: ${meta.visualCueAr}',
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: p.isDark ? p.gold : p.crimson,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  meta.altarActionAr,
                  style: GoogleFonts.cairo(
                    fontSize: 12.5,
                    height: 1.6,
                    color: p.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (meta.hasReviewedVideo) ...[
            ElevatedButton.icon(
              onPressed: () async {
                final uri = Uri.parse('https://www.youtube.com/watch?v=${meta.reviewedYoutubeId}');
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: p.accent,
                foregroundColor: p.onAccent,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.play_circle_filled_rounded, size: 22),
              label: Text(
                'تشغيل مقطع لغة الإشارة المُراجَع لهذا الجزء',
                style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(Icons.verified_rounded, size: 16, color: p.sage),
                Text(
                  'مراجعة: ${meta.reviewerNote ?? 'خدمة الصم وضعاف السمع'}',
                  style: GoogleFonts.cairo(fontSize: 11.5, color: p.sage, fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: () => _openAttachSignClipDialog(p, liturgyId, sectionIndex, sectionTitle),
                  child: Text('تعديل الرابط', style: GoogleFonts.cairo(fontSize: 11.5, color: p.accent)),
                ),
                TextButton(
                  onPressed: () async {
                    await _signCatalog.clearReviewedClip(liturgyId, sectionIndex);
                    if (mounted) {
                      setState(() {});
                      _toast('تم إزالة رابط المقطع لهذا الجزء');
                    }
                  },
                  child: Text('إزالة', style: GoogleFonts.cairo(fontSize: 11.5, color: p.crimson)),
                ),
              ],
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: p.goldSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.goldBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'مقطع فيديو لغة الإشارة لهذا الجزء قيد التسجيل والمراجعة',
                    style: GoogleFonts.cairo(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'التزاماً بالدقة الكنسية، لا نستخدم ترجمة إشارة آلية. يتم إعداد ومراجعة المقاطع بمشاركة أشخاص صم ومترجمي لغة إشارة معتمدين — ويمكن لخدمة الصم بكنيستك ربط مقطع مُراجَع لهذا الجزء الآن.',
                    style: GoogleFonts.cairo(fontSize: 11.5, height: 1.55, color: p.inkSecondary),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => _openAttachSignClipDialog(p, liturgyId, sectionIndex, sectionTitle),
                    icon: const Icon(Icons.video_call_rounded, size: 18),
                    label: Text(
                      'ربط مقطع إشارة مُراجَع (لمنسقي خدمة الصم)',
                      style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openAttachSignClipDialog(
    AppPalette p,
    String liturgyId,
    int sectionIndex,
    String sectionTitle,
  ) async {
    final existing = _signCatalog.getSectionMeta(liturgyId, sectionIndex);
    final urlCtrl = TextEditingController(
      text: existing.hasReviewedVideo
          ? 'https://youtu.be/${existing.reviewedYoutubeId}'
          : '',
    );
    final reviewerCtrl = TextEditingController(
      text: existing.reviewerNote ?? '',
    );
    String? errorMsg;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: p.surface,
          title: Text(
            'ربط مقطع لغة إشارة مُراجَع',
            style: GoogleFonts.amiri(fontSize: 21, fontWeight: FontWeight.bold, color: p.ink),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'الجزء: $sectionTitle',
                  style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.bold, color: p.gold),
                ),
                const SizedBox(height: 8),
                Text(
                  'يُرجى إضافة رابط يوتيوب لمقطع تم تسجيله ومراجعته مع أشخاص صم ومترجم لغة إشارة فقط.',
                  style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary, height: 1.45),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: urlCtrl,
                  decoration: InputDecoration(
                    labelText: 'رابط YouTube أو معرّف الفيديو',
                    hintText: 'https://youtu.be/...',
                    filled: true,
                    fillColor: p.surfaceElevated,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: reviewerCtrl,
                  decoration: InputDecoration(
                    labelText: 'جهة المراجعة (مثل: خدمة الصم بكاتدرائية...)',
                    filled: true,
                    fillColor: p.surfaceElevated,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                if (errorMsg != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    errorMsg!,
                    style: GoogleFonts.cairo(fontSize: 11.5, color: p.crimson, fontWeight: FontWeight.bold),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('إلغاء', style: GoogleFonts.cairo(color: p.inkSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: p.accent, foregroundColor: p.onAccent),
              onPressed: () async {
                final res = await _signCatalog.saveReviewedClipWithSyncStatus(
                  liturgyId: liturgyId,
                  sectionIndex: sectionIndex,
                  rawYoutubeUrlOrId: urlCtrl.text,
                  reviewerName: reviewerCtrl.text,
                );
                if (!res.ok) {
                  setDialogState(() {
                    errorMsg = 'رابط YouTube غير صالح. الصق رابطاً مثل https://youtu.be/XXXXXXXXXXX';
                  });
                  return;
                }
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  setState(() {});
                  _toast(
                    res.syncedToCloud
                        ? 'تم نشر مقطع لغة الإشارة المُراجَع لجميع المستخدمين ✓'
                        : 'تم حفظ المقطع محلياً على جهازك ✓ (النشر العام لكل الكنائس يتم من حساب قدس أبونا)',
                  );
                }
              },
              child: Text('حفظ المقطع', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
    urlCtrl.dispose();
    reviewerCtrl.dispose();
  }

  Widget _buildMemberStatusBanner({
    required AppPalette p,
    required LiveLiturgySession? session,
    required bool isOffline,
    required bool reconnected,
  }) {
    if (session == null) return const SizedBox.shrink();

    if (session.isEnded) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.crimson.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.crimson.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(Icons.check_circle_outline_rounded, color: p.crimson, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'انتهت الخدمة في ${session.churchName} — النص ما زال مفتوحاً للقراءة على راحتك.',
                style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: p.ink),
              ),
            ),
          ],
        ),
      );
    }

    if (isOffline) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.goldSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.gold),
        ),
        child: Row(
          children: [
            Icon(Icons.wifi_off_rounded, color: p.gold, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'آخر جزء وصلك (بدون اتصال بالإنترنت — النص المحفوظ مفتوح وسيتم التحديث تلقائياً عند عودة الاتصال)',
                style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: p.ink),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.sage.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.sage.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(Icons.podcasts_rounded, color: p.sage, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              reconnected
                  ? 'عاد الاتصال وتم تحديث الجزء الحالي مباشرة ✓'
                  : 'متابعة مباشرة نشطة الآن • ${session.priestName}',
              style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: p.ink),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerseCard(AppPalette p, LiturgyVerse verse) {
    final isEnglish = _displayProfile == LiturgyForAllProfile.englishBilingual;
    final isSenior = _displayProfile == LiturgyForAllProfile.largeSenior;
    final isSign = _displayProfile == LiturgyForAllProfile.signLanguage;

    final roleLabel = isEnglish
        ? switch (verse.role) {
            'priest' => 'Priest',
            'priest_silent' => 'Priest (Inaudible)',
            'deacon' => 'Deacon',
            'people' => 'Congregation',
            'rubric' => 'Rubric',
            _ => 'Prayer',
          }
        : (verse.roleArabic.isNotEmpty
            ? verse.roleArabic
            : switch (verse.role) {
                'priest' => 'الكاهن',
                'priest_silent' => 'الكاهن (سراً)',
                'deacon' => 'الشماس',
                'people' => 'الشعب',
                'rubric' => 'ملاحظة طقسية',
                _ => 'صلاة',
              });

    final roleColor = switch (verse.role) {
      'priest' || 'priest_silent' => p.crimson,
      'deacon' => p.accent,
      'people' => p.gold,
      _ => p.inkSecondary,
    };

    if (isSenior) {
      final isRubric = verse.role == 'rubric';
      return Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 3),
                decoration: BoxDecoration(
                  color: verse.role == 'people' ? p.goldSoft : p.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: roleColor.withValues(alpha: 0.45)),
                ),
                child: Text(
                  roleLabel,
                  style: GoogleFonts.cairo(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: roleColor,
                  ),
                ),
              ),
            ),
            if (verse.arabic.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                verse.arabic,
                style: GoogleFonts.amiri(
                  fontSize: isRubric ? 19 : 25.5,
                  height: 1.85,
                  fontWeight: isRubric ? FontWeight.w500 : FontWeight.w600,
                  color: isRubric ? p.inkSecondary : p.ink,
                ),
              ),
            ],
          ],
        ),
      );
    }

    if (isEnglish) {
      final hasEn = verse.english.trim().isNotEmpty;
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                decoration: BoxDecoration(
                  color: verse.role == 'people' ? p.goldSoft : p.surfaceElevated,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: p.border),
                ),
                child: Text(
                  roleLabel,
                  style: GoogleFonts.cairo(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: roleColor,
                  ),
                ),
              ),
            ),
            if (hasEn) ...[
              const SizedBox(height: 6),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  verse.english,
                  style: GoogleFonts.crimsonPro(
                    fontSize: 18.5,
                    height: 1.6,
                    fontWeight: FontWeight.w500,
                    color: p.ink,
                  ),
                ),
              ),
            ],
            if (verse.arabic.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                verse.arabic,
                style: GoogleFonts.amiri(
                  fontSize: hasEn ? 15.5 : 18.5,
                  height: 1.7,
                  color: hasEn ? p.inkSecondary : p.ink,
                ),
              ),
            ],
            if (_showCoptic && verse.coptic.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                verse.coptic,
                style: TextStyle(
                  fontFamily: 'Coptic',
                  fontSize: 13.5,
                  height: 1.5,
                  color: p.gold,
                ),
              ),
            ],
          ],
        ),
      );
    }

    if (isSign) {
      return Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: verse.role == 'people' ? p.goldSoft : p.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: roleColor.withValues(alpha: 0.45), width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: roleColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  roleLabel,
                  style: GoogleFonts.cairo(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: roleColor,
                  ),
                ),
              ),
            ),
            if (verse.arabic.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                verse.arabic,
                style: GoogleFonts.amiri(
                  fontSize: 20.5,
                  height: 1.85,
                  fontWeight: FontWeight.w600,
                  color: p.ink,
                ),
              ),
            ],
          ],
        ),
      );
    }

    // Default: copticMeaning (Arabic + Arabized + Coptic)
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
              decoration: BoxDecoration(
                color: verse.role == 'people'
                    ? p.goldSoft
                    : p.surfaceElevated,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: p.border),
              ),
              child: Text(
                roleLabel,
                style: GoogleFonts.cairo(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: verse.role == 'priest' ? p.crimson : p.gold,
                ),
              ),
            ),
          ),
          if (verse.arabic.trim().isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              verse.arabic,
              style: GoogleFonts.amiri(
                fontSize: 18.5,
                height: 1.8,
                color: p.ink,
              ),
            ),
          ],
          if (_showArabized && verse.arabized.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              verse.arabized,
              style: GoogleFonts.cairo(
                fontSize: 13.5,
                height: 1.65,
                color: p.gold,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (_showCoptic && verse.coptic.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              verse.coptic,
              style: TextStyle(
                fontFamily: 'Coptic',
                fontSize: 14,
                height: 1.55,
                color: p.inkSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResolvedSlotWidget(AppPalette p, String slotKey) {
    final readingFontSize = switch (_displayProfile) {
      LiturgyForAllProfile.largeSenior => 24.0,
      LiturgyForAllProfile.signLanguage => 20.0,
      _ => 18.0,
    };

    Widget readingBox(String title, Map<String, String>? r) {
      final ref = r?['ref'] ?? 'قراءة اليوم (${_copticToday.formatted})';
      final body = r?['text'] ?? '';
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.goldBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: GoogleFonts.cairo(fontSize: 13.5, fontWeight: FontWeight.bold, color: p.crimson)),
            Text(ref, style: GoogleFonts.cairo(fontSize: 11.5, color: p.accent, fontWeight: FontWeight.w600)),
            if (body.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(body, style: GoogleFonts.amiri(fontSize: readingFontSize, height: 1.85, color: p.ink)),
            ],
          ],
        ),
      );
    }

    switch (slotKey) {
      case 'LITURGY_PAULINE_SLOT':
        return readingBox('قراءة البولس', _dailyReadings['pauline']);
      case 'LITURGY_CATHOLIC_SLOT':
        return readingBox('قراءة الكاثوليكون', _dailyReadings['catholic']);
      case 'LITURGY_ACTS_SLOT':
        return readingBox('قراءة الإبركسيس', _dailyReadings['acts']);
      case 'LITURGY_GOSPEL_SLOT':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            readingBox('مزمور القداس', _dailyReadings['psalm']),
            readingBox('الإنجيل المقدس لليوم', _dailyReadings['gospel']),
          ],
        );
      case 'LITURGY_SYNAXARIUM_SLOT':
        final syn = CopticCalendarService.getSynaxariumForDate(_copticToday.month, _copticToday.day);
        return readingBox(
          'سنكسار اليوم (${_copticToday.formatted})',
          {'ref': _copticToday.formatted, 'text': syn},
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
