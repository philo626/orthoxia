import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/services/priest_ministry_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/coptic_cross.dart';
import '../../core/widgets/luxe_widgets.dart';
import '../../core/widgets/sacred_section_banner.dart';
import '../liturgies/widgets/kholagy_style_preferences.dart';

/// «حقيبة صلوات أبونا السريعة — جيب الكاهن»:
/// Instant 1-tap offline liturgical prayers for pastoral visits (Hospital/Sick, Home Blessing,
/// Newborn/Hameem, Matrimony/Engagement, Funeral Comfort, and Secret Altar Preparation Prayers),
/// with full Kholagy Font & Color Theme customization + large reading scale!
class PriestPocketPrayersView extends StatelessWidget {
  final String? initialPrayerId;

  const PriestPocketPrayersView({super.key, this.initialPrayerId});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    if (initialPrayerId != null) {
      final found = PriestMinistryService.pocketPrayers.where(
        (e) => e.id == initialPrayerId,
      );
      if (found.isNotEmpty) {
        return PriestPocketPrayerReaderView(prayer: found.first);
      }
    }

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
              'حقيبة صلوات قدس أبونا',
              style: GoogleFonts.amiri(
                fontWeight: FontWeight.bold,
                fontSize: 23,
                color: p.ink,
                height: 1.15,
              ),
            ),
            Text(
              'جيب الكاهن — صلوات فورية أوفلاين ١٠٠٪ للبيت والمستشفى والمذبح',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.cairo(fontSize: 10.5, color: p.inkMuted),
            ),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 740),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            children: [
              const SacredSectionBanner(
                imageAsset: 'assets/images/banner_priest_altar.jpg',
                title: 'صلوات سريعة بضغطة واحدة',
                subtitle: 'مرتبة وواضحة بخط كبير مريح مع اختيار الخط واللون لخدمة قدسك في أي مكان',
                badge: 'جيب الكاهن',
                height: 132,
                margin: EdgeInsets.only(bottom: 14),
              ),
              ...PriestMinistryService.pocketPrayers.map(
                (prayer) => _buildPrayerCard(context, p, prayer),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPrayerCard(
    BuildContext context,
    AppPalette p,
    PriestPocketPrayer prayer,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PressScale(
        scale: 0.985,
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(
            context,
            luxeRoute(PriestPocketPrayerReaderView(prayer: prayer)),
          );
        },
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: p.goldBorder.withValues(alpha: 0.75)),
            boxShadow: p.isDark
                ? null
                : [
                    BoxShadow(
                      color: p.shadow,
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Row(
            children: [
              SizedBox(
                width: 92,
                height: 98,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      prayer.imageAsset,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          Container(color: const Color(0xFF132245)),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            const Color(0xFF0A142C).withValues(alpha: 0.35),
                            const Color(0xFF070E20).withValues(alpha: 0.72),
                          ],
                        ),
                      ),
                    ),
                    const Center(
                      child: CopticCross(size: 24, color: Color(0xFFEAC774)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: p.goldSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          prayer.badge,
                          style: GoogleFonts.cairo(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: p.gold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        prayer.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.amiri(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: p.ink,
                        ),
                      ),
                      Text(
                        prayer.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: p.inkSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 10),
                child: Icon(Icons.chevron_left_rounded, color: p.gold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-Screen Calm Priestly Reader for Pocket Prayers with Kholagy Font & Color Customization.
class PriestPocketPrayerReaderView extends StatefulWidget {
  final PriestPocketPrayer prayer;

  const PriestPocketPrayerReaderView({super.key, required this.prayer});

  @override
  State<PriestPocketPrayerReaderView> createState() =>
      _PriestPocketPrayerReaderViewState();
}

class _PriestPocketPrayerReaderViewState
    extends State<PriestPocketPrayerReaderView> {
  double _fontSize = 22.0;
  KholagyFontChoice _fontChoice = KholagyFontChoice.amiri;
  KholagyColorPreset _colorPreset = KholagyColorPreset.appDefault;

  @override
  void initState() {
    super.initState();
    _loadStyle();
  }

  Future<void> _loadStyle() async {
    final loaded = await KholagyStyleStore.load();
    if (!mounted) return;
    setState(() {
      _fontChoice = loaded.font;
      _colorPreset = loaded.color;
    });
  }

  void _openStylePicker() {
    KholagyStyleStore.showStylePickerSheet(
      context: context,
      currentFont: _fontChoice,
      currentColor: _colorPreset,
      onChanged: (font, color) {
        setState(() {
          _fontChoice = font;
          _colorPreset = color;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _colorPreset.resolvePalette(context.palette);

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        elevation: 0,
        title: Text(
          widget.prayer.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.amiri(
            fontWeight: FontWeight.bold,
            fontSize: 21,
            color: p.ink,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'تصغير الخط',
            icon: Icon(Icons.text_decrease_rounded, color: p.inkMuted, size: 20),
            onPressed: () =>
                setState(() => _fontSize = (_fontSize - 2).clamp(16, 34)),
          ),
          IconButton(
            tooltip: 'تكبير الخط',
            icon: Icon(Icons.text_increase_rounded, color: p.ink, size: 20),
            onPressed: () =>
                setState(() => _fontSize = (_fontSize + 2).clamp(16, 34)),
          ),
          IconButton(
            tooltip: 'الخط ولون القراءة',
            icon: Icon(Icons.palette_outlined, color: p.gold, size: 21),
            onPressed: _openStylePicker,
          ),
          IconButton(
            tooltip: 'مشاركة الصلاة',
            icon: Icon(Icons.share_rounded, color: p.inkMuted, size: 20),
            onPressed: () {
              final text = widget.prayer.sections
                  .map((s) => '${s.heading}\n${s.body}')
                  .join('\n\n');
              SharePlus.instance.share(
                ShareParams(
                  text: '${widget.prayer.title}\n\n$text\n\nمن تطبيق أرثوذكسيا ✝',
                ),
              );
            },
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 740),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 44),
            children: [
              SacredSectionBanner(
                imageAsset: widget.prayer.imageAsset,
                title: widget.prayer.title,
                subtitle: widget.prayer.subtitle,
                badge: widget.prayer.badge,
                height: 112,
                margin: const EdgeInsets.only(bottom: 14),
              ),
              ...widget.prayer.sections.map((sec) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.goldBorder.withValues(alpha: 0.7)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          CopticCross(size: 14, color: p.gold),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              sec.heading,
                              style: GoogleFonts.cairo(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: p.gold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (sec.rubricNote != null &&
                          sec.rubricNote!.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: p.goldSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            sec.rubricNote!,
                            style: GoogleFonts.cairo(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: p.inkSecondary,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      SelectableText(
                        sec.body,
                        style: _fontChoice.buildArabicStyle(
                          fontSize: _fontSize,
                          height: 1.9,
                          color: p.ink,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
