import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/services/speech_pronunciation_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../models/church_time_travel_model.dart';

/// «الكنيسة عبر الزمن» — Interactive Historical Coptic Churches Explorer:
/// 1) Time-Travel Compare Mode: Drag finger directly across the church OR pull the
///    chronological timeline slider (Split-Curtain Wipe OR Smooth Crossfade) to watch
///    real 1905–1931 archival photographs transform into the same church today!
/// 2) 360° Interactive Pan & Hotspots Tour: Smooth horizontal panoramic pan + zoom
///    with compass angle indicator and glowing clickable hotspots on ancient icons,
///    doors, domes, and columns + Arabic voice storytelling!
class ChurchTimeTravelView extends StatefulWidget {
  const ChurchTimeTravelView({super.key});

  @override
  State<ChurchTimeTravelView> createState() => _ChurchTimeTravelViewState();
}

class _ChurchTimeTravelViewState extends State<ChurchTimeTravelView> {
  List<ChurchTimeTravelSite> _sites = const [];
  bool _loading = true;
  int _selectedSiteIdx = 0;

  // 0 = Time-Travel Compare (Split Wipe / Crossfade), 1 = 360° Interactive Tour + Hotspots
  int _viewMode = 0;
  bool _crossfadeStyle = false; // false = vertical Split Curtain Wipe, true = Smooth Crossfade
  double _timeProgress = 0.5; // 0.0 = Archival Era, 1.0 = Today

  // 360° Pan Controller
  final ScrollController _panScrollCtrl = ScrollController();
  double _panDegrees = 180.0;
  String? _activeHotspotId;

  @override
  void initState() {
    super.initState();
    _loadSites();
    _panScrollCtrl.addListener(_updateCompassAngle);
  }

  void _updateCompassAngle() {
    if (!_panScrollCtrl.hasClients) return;
    final maxExtent = _panScrollCtrl.position.maxScrollExtent;
    if (maxExtent <= 0) return;
    final ratio = (_panScrollCtrl.offset / maxExtent).clamp(0.0, 1.0);
    final deg = (ratio * 360.0);
    if ((deg - _panDegrees).abs() >= 2.0) {
      setState(() => _panDegrees = deg);
    }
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
    SpeechPronunciationService().stop();
    _panScrollCtrl.removeListener(_updateCompassAngle);
    _panScrollCtrl.dispose();
    super.dispose();
  }

  void _selectSite(int idx) {
    HapticFeedback.selectionClick();
    SpeechPronunciationService().stop();
    setState(() {
      _selectedSiteIdx = idx;
      _timeProgress = 0.5;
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

    final site = _sites[_selectedSiteIdx.clamp(0, _sites.length - 1)];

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
              'ادخل نفس الكنيسة الأثرية في عصرين مختلفين',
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
          // 1. Historic Church Selector Ribbon
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _sites.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final s = _sites[idx];
                final sel = idx == _selectedSiteIdx;
                return ChoiceChip(
                  showCheckmark: false,
                  selected: sel,
                  selectedColor: p.accent,
                  backgroundColor: p.surface,
                  side: BorderSide(color: sel ? p.accent : p.border),
                  label: Text(
                    s.name.split('(').first.trim(),
                    style: GoogleFonts.cairo(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: sel ? p.onAccent : p.ink,
                    ),
                  ),
                  onSelected: (_) => _selectSite(idx),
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
              height: 310,
              child: Stack(
                children: [
                  // Smooth Horizontal 360° Panoramic Exploration Canvas with Interactive Hotspots!
                  SingleChildScrollView(
                    controller: _panScrollCtrl,
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: SizedBox(
                      width: 820,
                      height: 310,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            site.panoramaImage,
                            fit: BoxFit.cover,
                          ),
                          // Floating Glowing Interactive Hotspots
                          for (final hs in site.hotspots)
                            Positioned(
                              left: (820 * hs.x - 22).clamp(8.0, 770.0),
                              top: (310 * hs.y - 22).clamp(8.0, 260.0),
                              child: GestureDetector(
                                onTap: () => _openHotspotSheet(hs, site),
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
                            ),
                        ],
                      ),
                    ),
                  ),

                  // 360° Compass Angle Pill
                  Positioned(
                    top: 10,
                    right: 10,
                    child: _eraPill(
                      '🧭 زاوية ${_panDegrees.round()}° • لفّ داخل الكنيسة',
                      Colors.black.withValues(alpha: 0.75),
                      const Color(0xFFF3CA6A),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Icon(Icons.touch_app_rounded, size: 17, color: p.gold),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'لفّ يمين وشمال لاستكشاف المكان، واضغط على أي علامة ذهبية لقراءة وسماع حكايتها.',
                    style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkSecondary),
                  ),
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
