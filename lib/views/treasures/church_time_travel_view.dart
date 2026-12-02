import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/services/speech_pronunciation_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../models/church_time_travel_model.dart';

/// «الكنيسة عبر الزمن» — Interactive Historical Coptic Churches Explorer (12 Iconic Landmarks):
/// 1) Time-Travel Compare Mode: Drag finger directly across the church OR pull the
///    chronological timeline slider (Split-Curtain Wipe OR Smooth Crossfade) to compare
///    archival/exterior & modern/interior views across 12 iconic Coptic churches & monasteries!
/// 2) True Seamless 360° Continuous Panoramic Tour: Infinite horizontal 0°..360° rotation
///    with zero hard edges, vertical tilt, pinch/button zoom, Auto-Rotate 360°, directional
///    compass HUD, fullscreen immersive mode, glowing hotspots & Arabic voice storytelling!
class ChurchTimeTravelView extends StatefulWidget {
  const ChurchTimeTravelView({super.key});

  @override
  State<ChurchTimeTravelView> createState() => _ChurchTimeTravelViewState();
}

class _ChurchTimeTravelViewState extends State<ChurchTimeTravelView> {
  List<ChurchTimeTravelSite> _sites = const [];
  bool _loading = true;
  int _selectedSiteIdx = 0;
  String _selectedRegion = 'all'; // 'all' | 'cairo' | 'natrun' | 'redsea' | 'alex_upper'

  // 0 = Time-Travel Compare (Split Wipe / Crossfade), 1 = True 360° Interactive Tour + Hotspots
  int _viewMode = 0;
  bool _crossfadeStyle = false; // false = vertical Split Curtain Wipe, true = Smooth Crossfade
  double _timeProgress = 0.5; // 0.0 = Archival Era, 1.0 = Today

  // True Seamless 360° Continuous Camera State
  double _yawDegrees = 90.0; // Wraps seamlessly 0.0 .. 360.0 infinitely!
  double _pitchOffset = 0.0; // Vertical look tilt (-48..+48 px)
  double _zoom = 1.0; // 1.0 .. 2.2x
  double _scaleStartZoom = 1.0;
  bool _autoRotating = false;
  Timer? _autoRotateTimer;
  String? _activeHotspotId;

  static const List<({String key, String label})> _regions = [
    (key: 'all', label: 'الكل'),
    (key: 'cairo', label: 'القاهرة ومصر القديمة'),
    (key: 'natrun', label: 'وادي النطرون'),
    (key: 'redsea', label: 'البحر الأحمر'),
    (key: 'alex_upper', label: 'الإسكندرية والصعيد'),
  ];

  @override
  void initState() {
    super.initState();
    _loadSites();
  }

  static double _wrap360(double deg) {
    final m = deg % 360.0;
    return m < 0 ? m + 360.0 : m;
  }

  static String _cardinalAr(double deg) {
    final d = _wrap360(deg);
    if (d >= 315 || d < 45) return 'شمال';
    if (d < 135) return 'شرق';
    if (d < 225) return 'جنوب';
    return 'غرب';
  }

  void _toggleAutoRotate() {
    HapticFeedback.selectionClick();
    if (_autoRotating) {
      _stopAutoRotate();
      return;
    }
    setState(() => _autoRotating = true);
    _autoRotateTimer?.cancel();
    _autoRotateTimer = Timer.periodic(const Duration(milliseconds: 32), (_) {
      if (!mounted) {
        _autoRotateTimer?.cancel();
        return;
      }
      setState(() {
        _yawDegrees = _wrap360(_yawDegrees + 0.45);
      });
    });
  }

  void _stopAutoRotate({bool updateState = true}) {
    _autoRotateTimer?.cancel();
    _autoRotateTimer = null;
    if (updateState && mounted && _autoRotating) {
      setState(() => _autoRotating = false);
    } else {
      _autoRotating = false;
    }
  }

  void _reset360Camera() {
    HapticFeedback.selectionClick();
    _stopAutoRotate();
    setState(() {
      _yawDegrees = 90.0;
      _pitchOffset = 0.0;
      _zoom = 1.0;
    });
  }

  void _adjustZoom(double delta) {
    HapticFeedback.selectionClick();
    setState(() {
      _zoom = (_zoom + delta).clamp(1.0, 2.2);
    });
  }

  bool _matchesRegion(ChurchTimeTravelSite s, String key) {
    if (key == 'all') return true;
    final loc = s.location;
    if (key == 'cairo') return loc.contains('القاهرة') || loc.contains('مصر القديمة') || loc.contains('العباسية');
    if (key == 'natrun') return loc.contains('وادي النطرون');
    if (key == 'redsea') return loc.contains('البحر الأحمر');
    if (key == 'alex_upper') {
      return loc.contains('الإسكندرية') || loc.contains('أسيوط') || loc.contains('سوهاج');
    }
    return true;
  }

  Future<void> _loadSites() async {
    try {
      final raw =
          await rootBundle.loadString('assets/data/church_time_travel.json');
      final list = jsonDecode(raw) as List;
      final parsed = list
          .whereType<Map<String, dynamic>>()
          .map(ChurchTimeTravelSite.fromJson)
          .toList();
      if (mounted) {
        setState(() {
          _sites = parsed;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _stopAutoRotate(updateState: false);
    SpeechPronunciationService().stop();
    super.dispose();
  }

  void _selectSite(int idx) {
    HapticFeedback.selectionClick();
    SpeechPronunciationService().stop();
    _stopAutoRotate(updateState: false);
    setState(() {
      _selectedSiteIdx = idx;
      _timeProgress = 0.5;
      _yawDegrees = 90.0;
      _pitchOffset = 0.0;
      _zoom = 1.0;
      _activeHotspotId = null;
    });
  }

  IconData _hotspotIcon(String type) {
    switch (type) {
      case 'dome':
        return Icons.account_balance_rounded;
      case 'door':
        return Icons.door_front_door_outlined;
      case 'column':
        return Icons.view_column_rounded;
      default:
        return Icons.auto_awesome_rounded;
    }
  }

  void _openHotspotSheet(TimeTravelHotspot hs, ChurchTimeTravelSite site) {
    HapticFeedback.mediumImpact();
    setState(() => _activeHotspotId = hs.id);
    final p = context.palette;
    showModalBottomSheet(
      context: context,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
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
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: p.goldSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.goldBorder),
                  ),
                  child: Icon(_hotspotIcon(hs.iconType), color: p.gold, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hs.title,
                        style: GoogleFonts.amiri(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                        ),
                      ),
                      Text(
                        site.name,
                        style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              hs.details,
              style: GoogleFonts.cairo(
                fontSize: 13.5,
                color: p.inkSecondary,
                height: 1.7,
              ),
            ),
            const SizedBox(height: 14),
            SpeechPlayStopButton(
              textToSpeak: '${hs.title}. ${hs.details}',
              label: hs.title,
              playText: 'اسمع حكاية هذا الركن 🎙️',
              stopText: 'إيقاف الراوي',
            ),
          ],
        ),
      ),
    );
  }

  void _showSubmitChurchGuide(AppPalette p) {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: p.border, borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                CopticCross(size: 18, color: p.gold),
                const SizedBox(width: 8),
                Text(
                  'عايز تضيف ركن من كنيستكم؟',
                  style: GoogleFonts.amiri(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '١. صوّر نفس الركن أو الواجهة حديثاً (أو بانوراما ٣٦٠° بالموبايل).\n'
              '٢. جهّز صورة أرشيفية قديمة لنفس المكان بإذن صاحبها أو الكنيسة.\n'
              '٣. سجّل حكاية صوتية قصيرة (دقيقة واحدة) من أحد شيوخ أو خدام الكنيسة يحكي إيه اللي اتغيّر.\n\n'
              'المحرك جاهز تماماً لإضافة أي كنيسة أثرية جديدة بنفس التجربة التفاعلية ☦',
              style: GoogleFonts.cairo(
                fontSize: 13,
                color: p.inkSecondary,
                height: 1.7,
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

    if (_loading) {
      return Scaffold(
        backgroundColor: p.canvas,
        body: Center(child: CircularProgressIndicator(color: p.accent)),
      );
    }

    if (_sites.isEmpty) {
      return Scaffold(
        backgroundColor: p.canvas,
        appBar: AppBar(title: const Text('الكنيسة عبر الزمن')),
        body: Center(
          child: Text('تعذر تحميل أرشيف الكنائس التاريخية.',
              style: GoogleFonts.cairo(color: p.inkMuted)),
        ),
      );
    }

    final filteredIndices = <int>[];
    for (int i = 0; i < _sites.length; i++) {
      if (_matchesRegion(_sites[i], _selectedRegion)) {
        filteredIndices.add(i);
      }
    }
    if (filteredIndices.isEmpty) {
      for (int i = 0; i < _sites.length; i++) {
        filteredIndices.add(i);
      }
    }
    final activeIdx = filteredIndices.contains(_selectedSiteIdx)
        ? _selectedSiteIdx
        : filteredIndices.first;
    final site = _sites[activeIdx.clamp(0, _sites.length - 1)];

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'الكنيسة عبر الزمن',
              style: GoogleFonts.amiri(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: p.ink,
              ),
            ),
            Text(
              '${_sites.length} كنيسة ودير أثري • مقارنة زمنية وجولة ٣٦٠° كاملة',
              style: GoogleFonts.cairo(fontSize: 11, color: p.inkMuted),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'أضف ركن كنيستك',
            icon: Icon(Icons.add_a_photo_outlined, color: p.gold),
            onPressed: () => _showSubmitChurchGuide(p),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          // 1a. Region Filter Ribbon (Explore across Egypt)
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _regions.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, idx) {
                final r = _regions[idx];
                final sel = _selectedRegion == r.key;
                final count = _sites.where((s) => _matchesRegion(s, r.key)).length;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _selectedRegion = r.key;
                      final firstMatch = _sites.indexWhere((s) => _matchesRegion(s, r.key));
                      if (firstMatch != -1 && !_matchesRegion(site, r.key)) {
                        _selectedSiteIdx = firstMatch;
                        _timeProgress = 0.5;
                        _yawDegrees = 90.0;
                        _pitchOffset = 0.0;
                        _zoom = 1.0;
                        _activeHotspotId = null;
                      }
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                    decoration: BoxDecoration(
                      color: sel ? p.goldSoft : p.surfaceSubtle,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: sel ? p.gold : p.border,
                        width: sel ? 1.3 : 1,
                      ),
                    ),
                    child: Text(
                      '${r.label} ($count)',
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        fontWeight: sel ? FontWeight.bold : FontWeight.w600,
                        color: sel ? p.accent : p.inkSecondary,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 8),

          // 1b. Historic Church Visual Thumbnail Selector Ribbon
          SizedBox(
            height: 62,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: filteredIndices.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, listIdx) {
                final idx = filteredIndices[listIdx];
                final s = _sites[idx];
                final sel = idx == activeIdx;
                return GestureDetector(
                  onTap: () => _selectSite(idx),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
                    decoration: BoxDecoration(
                      color: sel ? p.accent : p.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: sel ? p.gold : p.border,
                        width: sel ? 1.6 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            s.modernImage,
                            width: 46,
                            height: 46,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.name.split('(').first.trim(),
                              style: GoogleFonts.cairo(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: sel ? p.onAccent : p.ink,
                              ),
                            ),
                            Text(
                              s.location.split('—').first.trim(),
                              style: GoogleFonts.cairo(
                                fontSize: 10,
                                color: sel
                                    ? p.onAccent.withValues(alpha: 0.85)
                                    : p.inkMuted,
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

          const SizedBox(height: 10),

          // 2. Mode Switcher: «شريط الزمن (قديم ↔ حديث)» vs «جولة ٣٦٠° ونقاط تفاعلية»
          Row(
            children: [
              Expanded(
                child: _modeTab(
                  p: p,
                  active: _viewMode == 0,
                  icon: Icons.compare_rounded,
                  label: 'شريط الزمن (${site.archiveYear} ↔ ${site.modernYear})',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _viewMode = 0);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _modeTab(
                  p: p,
                  active: _viewMode == 1,
                  icon: Icons.threesixty_rounded,
                  label: 'جولة ٣٦٠° ونقاط (${site.hotspots.length})',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _viewMode = 1);
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // 3. MAIN INTERACTIVE VIEWPORT
          if (_viewMode == 0)
            _buildTimeSliderViewport(p, site)
          else
            _buildPanorama360Viewport(p, site),

          const SizedBox(height: 14),

          // 4. Historic Identity + Audio Storytelling Card («اسمع حد بيحكي إيه اللي اتغيّر»)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.surfaceElevated,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.goldBorder),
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
                            site.name,
                            style: GoogleFonts.amiri(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              color: p.ink,
                            ),
                          ),
                          Text(
                            '${site.location} • ${site.foundedCentury}',
                            style: GoogleFonts.cairo(
                                fontSize: 11.5, color: p.accent, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.goldSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.goldBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'إيه اللي اتغيّر عبر السنين؟',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: p.accent,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        site.whatChanged,
                        style: GoogleFonts.cairo(
                          fontSize: 12.5,
                          color: p.ink,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  site.storyNarration,
                  style: GoogleFonts.amiri(
                    fontSize: 18,
                    color: p.ink,
                    height: 1.75,
                  ),
                ),
                const SizedBox(height: 12),
                SpeechPlayStopButton(
                  textToSpeak: '${site.name}. ${site.storyNarration}',
                  label: site.name,
                  playText: 'اسمع حكاية المكان بصوت الراوي 🎙️',
                  stopText: 'إيقاف الراوي',
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // 5. Clickable Landmarks List (Quick Jump into Any Hotspot)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'معالم ورموز داخل ${site.name.split('(').first.trim()}:',
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: site.hotspots.map((hs) {
                    return ActionChip(
                      avatar: Icon(_hotspotIcon(hs.iconType),
                          size: 16, color: p.gold),
                      backgroundColor: p.goldSoft,
                      side: BorderSide(color: p.goldBorder),
                      label: Text(
                        hs.title,
                        style: GoogleFonts.cairo(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                        ),
                      ),
                      onPressed: () => _openHotspotSheet(hs, site),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          // Optional Extra Modern Detail Photo (e.g., Holy Family Mosaic / Abu Serga Door)
          if (site.secondaryModernImage != null &&
              site.secondaryModernImage!.isNotEmpty) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.asset(
                site.secondaryModernImage!,
                height: 190,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ],

          const SizedBox(height: 12),

          // 6. Transparent Historical Source Attribution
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
                Text(
                  'توثيق ومصادر الصور الحقيقية:',
                  style: GoogleFonts.cairo(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '• الصورة الأرشيفية: ${site.archiveCredit}\n'
                  '• الصورة الحديثة: ${site.modernCredit}',
                  style: GoogleFonts.cairo(
                      fontSize: 10.8, color: p.inkMuted, height: 1.55),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeTab({
    required AppPalette p,
    required bool active,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: active ? p.accent : p.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: active ? p.accent : p.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: active ? p.onAccent : p.gold),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.cairo(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: active ? p.onAccent : p.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeSliderViewport(AppPalette p, ChurchTimeTravelSite site) {
    return Container(
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.goldBorder, width: 1.3),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(21)),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final h = (w * 0.72).clamp(240.0, 360.0);

                return GestureDetector(
                  onHorizontalDragUpdate: (details) {
                    final next = (_timeProgress + (details.delta.dx / w))
                        .clamp(0.0, 1.0);
                    setState(() => _timeProgress = next);
                  },
                  onTapDown: (details) {
                    final next =
                        (details.localPosition.dx / w).clamp(0.0, 1.0);
                    HapticFeedback.selectionClick();
                    setState(() => _timeProgress = next);
                  },
                  child: SizedBox(
                    width: w,
                    height: h,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Base layer: Real Archival Historical Photograph
                        Image.asset(
                          site.archiveImage,
                          fit: BoxFit.cover,
                        ),

                        // Overlay layer: Modern Photograph (either Split Curtain Wipe or Crossfade)
                        if (_crossfadeStyle)
                          Opacity(
                            opacity: _timeProgress,
                            child: Image.asset(
                              site.modernImage,
                              fit: BoxFit.cover,
                            ),
                          )
                        else
                          ClipRect(
                            clipper: _HorizontalSplitClipper(_timeProgress),
                            child: Image.asset(
                              site.modernImage,
                              fit: BoxFit.cover,
                            ),
                          ),

                        // Vertical Gold Divider Handle for Split Wipe Mode
                        if (!_crossfadeStyle)
                          Positioned(
                            left: (w * _timeProgress - 16).clamp(0.0, w - 32),
                            top: 0,
                            bottom: 0,
                            child: SizedBox(
                              width: 32,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    width: 2.5,
                                    color: p.gold,
                                  ),
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: p.gold,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.45),
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.compare_arrows_rounded,
                                      size: 18,
                                      color: Color(0xFF1A140A),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        // Era Corner Badges
                        Positioned(
                          top: 10,
                          right: 10,
                          child: _eraPill(
                            'أرشيف ${site.archiveYear}',
                            Colors.black.withValues(alpha: 0.72),
                            const Color(0xFFF3CA6A),
                          ),
                        ),
                        Positioned(
                          top: 10,
                          left: 10,
                          child: _eraPill(
                            site.modernYear,
                            const Color(0xFF1A140A).withValues(alpha: 0.8),
                            Colors.white,
                          ),
                        ),

                        // Bottom Gesture Hint
                        Positioned(
                          bottom: 10,
                          left: 14,
                          right: 14,
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.62),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                'اسحب إصبعك على الصورة لترى الكنيسة تتغيّر عبر السنين 👆',
                                style: GoogleFonts.cairo(
                                  fontSize: 10.8,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Chronological Timeline Slider & Wipe/Crossfade Toggle
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      site.archiveYear,
                      style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: p.gold,
                      ),
                    ),
                    Expanded(
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Slider(
                          value: _timeProgress,
                          activeColor: p.gold,
                          inactiveColor: p.border,
                          onChanged: (v) => setState(() => _timeProgress = v),
                        ),
                      ),
                    ),
                    Text(
                      site.modernYear,
                      style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: p.accent,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _timeProgress < 0.35
                          ? 'تشاهد الآن: الأرشيف التاريخي (${site.archiveYear})'
                          : (_timeProgress > 0.65
                              ? 'تشاهد الآن: الكنيسة اليوم'
                              : 'مقارنة مباشرة بين العصرين'),
                      style: GoogleFonts.cairo(fontSize: 11, color: p.inkSecondary),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() => _crossfadeStyle = !_crossfadeStyle);
                      },
                      icon: Icon(
                        _crossfadeStyle
                            ? Icons.view_column_outlined
                            : Icons.gradient_rounded,
                        size: 15,
                        color: p.accent,
                      ),
                      label: Text(
                        _crossfadeStyle ? 'وضع الستارة' : 'وضع الذوبان الزمني',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: p.accent,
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

  /// Opens an immersive full-screen 360° continuous rotation tour of the selected church.
  void _openFullscreen360(AppPalette p, ChurchTimeTravelSite site) {
    HapticFeedback.mediumImpact();
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'إغلاق',
      barrierColor: Colors.black,
      pageBuilder: (dialogCtx, _, _) {
        double fsYaw = _yawDegrees;
        double fsPitch = _pitchOffset;
        double fsZoom = _zoom;
        double fsScaleBase = fsZoom;
        bool fsAuto = _autoRotating;
        Timer? fsTimer;

        return StatefulBuilder(
          builder: (ctx, setFsState) {
            void stopFsTimer() {
              fsTimer?.cancel();
              fsTimer = null;
            }

            void toggleFsAuto() {
              HapticFeedback.selectionClick();
              if (fsAuto) {
                stopFsTimer();
                setFsState(() => fsAuto = false);
              } else {
                setFsState(() => fsAuto = true);
                stopFsTimer();
                fsTimer = Timer.periodic(const Duration(milliseconds: 30), (_) {
                  if (!ctx.mounted) {
                    stopFsTimer();
                    return;
                  }
                  setFsState(() => fsYaw = _wrap360(fsYaw + 0.45));
                });
              }
            }

            return PopScope(
              onPopInvokedWithResult: (_, _) {
                stopFsTimer();
                if (mounted) {
                  setState(() {
                    _yawDegrees = fsYaw;
                    _pitchOffset = fsPitch;
                    _zoom = fsZoom;
                  });
                }
              },
              child: Scaffold(
                backgroundColor: Colors.black,
                body: SafeArea(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildSeamless360Canvas(
                        p: p,
                        site: site,
                        yawDegrees: fsYaw,
                        pitchOffset: fsPitch,
                        zoom: fsZoom,
                        onScaleStart: (_) {
                          stopFsTimer();
                          fsAuto = false;
                          fsScaleBase = fsZoom;
                        },
                        onScaleUpdate: (d) {
                          setFsState(() {
                            fsYaw = _wrap360(fsYaw - d.focalPointDelta.dx * 0.28);
                            fsPitch = (fsPitch + d.focalPointDelta.dy * 0.45)
                                .clamp(-75.0, 75.0);
                            if (d.pointerCount >= 2) {
                              fsZoom = (fsScaleBase * d.scale).clamp(1.0, 2.4);
                            }
                          });
                        },
                        onHotspotTap: (hs) => _openHotspotSheet(hs, site),
                      ),
                      // Top Header + Close
                      Positioned(
                        top: 12,
                        right: 12,
                        left: 12,
                        child: Row(
                          children: [
                            _eraPill(
                              '🧭 ${fsYaw.round()}° ${_cardinalAr(fsYaw)} • ${site.name.split('(').first.trim()}',
                              Colors.black.withValues(alpha: 0.78),
                              const Color(0xFFF3CA6A),
                            ),
                            const Spacer(),
                            IconButton(
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.black.withValues(alpha: 0.75),
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                stopFsTimer();
                                Navigator.of(ctx).pop();
                              },
                            ),
                          ],
                        ),
                      ),
                      // Bottom Floating 360° Controls
                      Positioned(
                        bottom: 18,
                        left: 16,
                        right: 16,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.8),
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(
                                  color: const Color(0xFFF3CA6A)
                                      .withValues(alpha: 0.5)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _hudIconBtn(
                                  icon: fsAuto
                                      ? Icons.pause_circle_filled_rounded
                                      : Icons.threesixty_rounded,
                                  label: fsAuto ? 'إيقاف' : 'دوران ٣٦٠°',
                                  active: fsAuto,
                                  onTap: toggleFsAuto,
                                ),
                                _hudIconBtn(
                                  icon: Icons.zoom_in_rounded,
                                  label: 'تكبير',
                                  onTap: () => setFsState(
                                      () => fsZoom = (fsZoom + 0.25).clamp(1.0, 2.4)),
                                ),
                                _hudIconBtn(
                                  icon: Icons.zoom_out_rounded,
                                  label: 'تصغير',
                                  onTap: () => setFsState(
                                      () => fsZoom = (fsZoom - 0.25).clamp(1.0, 2.4)),
                                ),
                                _hudIconBtn(
                                  icon: Icons.restart_alt_rounded,
                                  label: 'ضبط',
                                  onTap: () {
                                    stopFsTimer();
                                    setFsState(() {
                                      fsAuto = false;
                                      fsYaw = 90.0;
                                      fsPitch = 0.0;
                                      fsZoom = 1.0;
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _hudIconBtn({
    required IconData icon,
    required String label,
    bool active = false,
    required VoidCallback onTap,
  }) {
    const gold = Color(0xFFF3CA6A);
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: active ? gold : Colors.white),
            const SizedBox(width: 4),
            Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: active ? gold : Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Seamless 360° Continuous Wrap-Around Panorama Canvas:
  /// Builds an infinite mirrored 360° cylindrical loop (0°..360° with ZERO hard edges!)
  /// supporting infinite horizontal drag, vertical tilt, pinch zoom, and wrapped hotspots!
  Widget _buildSeamless360Canvas({
    required AppPalette p,
    required ChurchTimeTravelSite site,
    required double yawDegrees,
    required double pitchOffset,
    required double zoom,
    required void Function(ScaleStartDetails) onScaleStart,
    required void Function(ScaleUpdateDetails) onScaleUpdate,
    required void Function(TimeTravelHotspot) onHotspotTap,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewW = constraints.maxWidth;
        final viewH = constraints.maxHeight;
        // Full 360° loop circumference = 2 mirrored halves (seamless at 0°, 180°, and 360°!)
        final halfW = (viewW * 2.15).clamp(760.0, 1150.0);
        final ringW = halfW * 2.0;
        final imgH = viewH + 130.0; // Vertical breathing room for tilt up/down

        final normYaw = _wrap360(yawDegrees);
        // Pixel coordinate on the 360° ring currently centered in the viewport
        final centerOnRing = (normYaw / 360.0) * ringW;
        // Position the ring so `centerOnRing` sits at `viewW / 2`
        final rawOffset = (viewW * 0.5) - centerOnRing;
        // Wrap offset into (-ringW, 0] so 2 adjacent ring copies cover the entire viewport seamlessly
        final wrappedStart = ((rawOffset % ringW) + ringW) % ringW - ringW;
        final topShift = (-65.0 + pitchOffset).clamp(-125.0, 0.0);

        Widget buildRingSegment(double leftX) {
          return Positioned(
            left: leftX,
            top: topShift,
            width: ringW,
            height: imgH,
            child: Stack(
              children: [
                // First 180° (0°..180°): Original full photograph
                Positioned(
                  left: 0,
                  top: 0,
                  width: halfW,
                  height: imgH,
                  child: Image.asset(
                    site.panoramaImage,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                  ),
                ),
                // Second 180° (180°..360°): Seamless mirrored continuation (ZERO visible seam!)
                Positioned(
                  left: halfW,
                  top: 0,
                  width: halfW,
                  height: imgH,
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.diagonal3Values(-1.0, 1.0, 1.0),
                    child: Image.asset(
                      site.panoramaImage,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                    ),
                  ),
                ),
                // Interactive Glowing Hotspots distributed smoothly around the full 360° ring
                for (int i = 0; i < site.hotspots.length; i++) ...[
                  () {
                    final hs = site.hotspots[i];
                    // Spread hotspots cleanly across full 360° (primary half + mirrored half)
                    final hsRingX = (i.isEven)
                        ? (halfW * hs.x)
                        : (halfW + halfW * (1.0 - hs.x));
                    return Positioned(
                      left: (hsRingX - 55).clamp(8.0, ringW - 140.0),
                      top: (imgH * hs.y - 18).clamp(48.0, imgH - 54.0),
                      child: GestureDetector(
                        onTap: () => onHotspotTap(hs),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: _activeHotspotId == hs.id
                                ? p.gold
                                : Colors.black.withValues(alpha: 0.78),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: const Color(0xFFF3CA6A),
                              width: 1.6,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFF3CA6A)
                                    .withValues(alpha: 0.45),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _hotspotIcon(hs.iconType),
                                size: 14,
                                color: _activeHotspotId == hs.id
                                    ? const Color(0xFF1A140A)
                                    : const Color(0xFFF3CA6A),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                hs.title,
                                style: GoogleFonts.cairo(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: _activeHotspotId == hs.id
                                      ? const Color(0xFF1A140A)
                                      : Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }(),
                ],
              ],
            ),
          );
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onScaleStart: onScaleStart,
          onScaleUpdate: onScaleUpdate,
          child: ClipRect(
            child: Transform.scale(
              scale: zoom,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  buildRingSegment(wrappedStart),
                  buildRingSegment(wrappedStart + ringW),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPanorama360Viewport(AppPalette p, ChurchTimeTravelSite site) {
    return Container(
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.goldBorder, width: 1.3),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(21)),
            child: SizedBox(
              height: 335,
              child: Stack(
                children: [
                  // True Seamless Infinite 360° Rotation + Tilt + Pinch Zoom Canvas!
                  _buildSeamless360Canvas(
                    p: p,
                    site: site,
                    yawDegrees: _yawDegrees,
                    pitchOffset: _pitchOffset,
                    zoom: _zoom,
                    onScaleStart: (_) {
                      _stopAutoRotate();
                      _scaleStartZoom = _zoom;
                    },
                    onScaleUpdate: (details) {
                      setState(() {
                        _yawDegrees =
                            _wrap360(_yawDegrees - details.focalPointDelta.dx * 0.32);
                        _pitchOffset = (_pitchOffset + details.focalPointDelta.dy * 0.4)
                            .clamp(-55.0, 55.0);
                        if (details.pointerCount >= 2) {
                          _zoom = (_scaleStartZoom * details.scale).clamp(1.0, 2.2);
                        }
                      });
                    },
                    onHotspotTap: (hs) => _openHotspotSheet(hs, site),
                  ),

                  // Live 360° Compass Pill + Cardinal Direction
                  Positioned(
                    top: 10,
                    right: 10,
                    child: _eraPill(
                      '🧭 ${_yawDegrees.round()}° ${_cardinalAr(_yawDegrees)} • ٣٦٠° كامل',
                      Colors.black.withValues(alpha: 0.78),
                      const Color(0xFFF3CA6A),
                    ),
                  ),

                  // Top-Left Fullscreen 360° Button
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Material(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _openFullscreen360(p, site),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 6),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.fullscreen_rounded,
                                  size: 16, color: Color(0xFFF3CA6A)),
                              const SizedBox(width: 4),
                              Text(
                                'ملء الشاشة',
                                style: GoogleFonts.cairo(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Bottom Floating 360° Control Strip (Auto-Spin, Zoom +/-, Reset)
                  Positioned(
                    bottom: 10,
                    left: 10,
                    right: 10,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.76),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: const Color(0xFFF3CA6A).withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _hudIconBtn(
                              icon: _autoRotating
                                  ? Icons.pause_circle_filled_rounded
                                  : Icons.threesixty_rounded,
                              label: _autoRotating ? 'إيقاف' : 'لفّ تلقائي',
                              active: _autoRotating,
                              onTap: _toggleAutoRotate,
                            ),
                            _hudIconBtn(
                              icon: Icons.zoom_in_rounded,
                              label: '+',
                              onTap: () => _adjustZoom(0.25),
                            ),
                            _hudIconBtn(
                              icon: Icons.zoom_out_rounded,
                              label: '−',
                              onTap: () => _adjustZoom(-0.25),
                            ),
                            _hudIconBtn(
                              icon: Icons.restart_alt_rounded,
                              label: 'ضبط',
                              onTap: _reset360Camera,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Quick 0°..360° Full-Circle Scrub Bar + Helper Hint
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      '٠°',
                      style: GoogleFonts.cairo(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: p.gold),
                    ),
                    Expanded(
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Slider(
                          value: _yawDegrees.clamp(0.0, 359.9),
                          min: 0.0,
                          max: 359.9,
                          activeColor: p.gold,
                          inactiveColor: p.border,
                          onChanged: (v) {
                            _stopAutoRotate();
                            setState(() => _yawDegrees = v);
                          },
                        ),
                      ),
                    ),
                    Text(
                      '٣٦٠°',
                      style: GoogleFonts.cairo(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: p.accent),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Icon(Icons.touch_app_rounded, size: 17, color: p.gold),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'لفّ يمين وشمال لاستكشاف المكان ٣٦٠° كاملة بلا توقف، أو اسحب فوق وتحت وكبّر الصورة واضغط على أي علامة ذهبية.',
                        style: GoogleFonts.cairo(
                            fontSize: 11.2, color: p.inkSecondary),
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

  Widget _eraPill(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: fg.withValues(alpha: 0.4)),
      ),
      child: Text(
        text,
        style: GoogleFonts.cairo(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: fg,
        ),
      ),
    );
  }
}

class _HorizontalSplitClipper extends CustomClipper<Rect> {
  final double progress;
  _HorizontalSplitClipper(this.progress);

  @override
  Rect getClip(Size size) {
    return Rect.fromLTRB(0, 0, size.width * progress, size.height);
  }

  @override
  bool shouldReclip(covariant _HorizontalSplitClipper oldClipper) =>
      oldClipper.progress != progress;
}
