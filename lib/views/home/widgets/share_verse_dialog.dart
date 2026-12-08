import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/coptic_cross.dart';

/// Luxury 9:16 Orthodox Story Card Generator («كارت ستوري أرثوذكسيا الفخم»):
/// Renders a crisp high-res PNG story image with 4 selectable Neo-Coptic themes
/// ready to share directly to WhatsApp Status, Instagram Stories, or Facebook!
class ShareVerseDialog extends StatefulWidget {
  final String verseText;
  final String reference;
  final String copticText;
  final String headerBadge;

  const ShareVerseDialog({
    super.key,
    required this.verseText,
    required this.reference,
    this.copticText = '',
    this.headerBadge = 'آية اليوم من أرثوذكسيا',
  });

  static Future<void> show(
    BuildContext context, {
    required String verseText,
    required String reference,
    String copticText = '',
    String headerBadge = 'آية اليوم من أرثوذكسيا',
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: const Color(0xFF030712).withValues(alpha: 0.84),
      builder: (_) => ShareVerseDialog(
        verseText: verseText,
        reference: reference,
        copticText: copticText,
        headerBadge: headerBadge,
      ),
    );
  }

  @override
  State<ShareVerseDialog> createState() => _ShareVerseDialogState();
}

class _ShareVerseDialogState extends State<ShareVerseDialog> {
  final GlobalKey _cardKey = GlobalKey();
  int _themeIdx = 0;
  bool _exporting = false;

  static const _themes = <({
    String label,
    String bgAsset,
    Color topTint,
    Color bottomTint,
    Color gold,
    Color textColor,
  })>[
    (
      label: 'ليالي السماء',
      bgAsset: 'assets/images/home_cathedral_dome.jpg',
      topTint: Color(0xCC09142C),
      bottomTint: Color(0xEE060D1E),
      gold: Color(0xFFEAC774),
      textColor: Color(0xFFFFFAF0),
    ),
    (
      label: 'بستان الرهبان',
      bgAsset: 'assets/images/home_bustan_rohban.jpg',
      topTint: Color(0xCC1E150C),
      bottomTint: Color(0xEE120C06),
      gold: Color(0xFFF0CB7B),
      textColor: Color(0xFFFFFAF0),
    ),
    (
      label: 'المذبح الملكي',
      bgAsset: 'assets/images/home_liturgies_sanctuary.jpg',
      topTint: Color(0xCC2C0B14),
      bottomTint: Color(0xEE14060B),
      gold: Color(0xFFF3D487),
      textColor: Color(0xFFFFFAF0),
    ),
    (
      label: 'المخطوطة',
      bgAsset: 'assets/images/home_treasures_manuscript.jpg',
      topTint: Color(0xCC161B26),
      bottomTint: Color(0xEE0C1018),
      gold: Color(0xFFE8C46D),
      textColor: Color(0xFFFBF7EC),
    ),
  ];

  Future<void> _shareAsStoryImage() async {
    if (_exporting) return;
    HapticFeedback.mediumImpact();
    setState(() => _exporting = true);
    try {
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('RepaintBoundary not ready');
      }
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw StateError('PNG encoding failed');
      }
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/orthodoxia_story_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(byteData.buffer.asUint8List(), flush: true);

      if (mounted) Navigator.pop(context);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text:
              '«${widget.verseText}»\n— ${widget.reference}\nمن تطبيق أرثوذكسيا ☦️',
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _exporting = false);
        // Graceful fallback to text share
        await SharePlus.instance.share(
          ShareParams(
            text:
                '«${widget.verseText}» (${widget.reference})\nمن تطبيق أرثوذكسيا ☦️',
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = _themes[_themeIdx];

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: p.goldBorder, width: 1.3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.52),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CopticCross(size: 16, color: p.gold),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'صمّم ستوري أرثوذكسيا ✨',
                      style: GoogleFonts.amiri(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.close_rounded, color: p.inkMuted, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // 4 Luxury Theme Selector Pills
              SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _themes.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, i) {
                    final sel = _themeIdx == i;
                    return ChoiceChip(
                      showCheckmark: false,
                      selected: sel,
                      selectedColor: p.gold,
                      backgroundColor: p.surfaceSubtle,
                      side: BorderSide(color: sel ? p.gold : p.border),
                      visualDensity: VisualDensity.compact,
                      label: Text(
                        _themes[i].label,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: sel ? const Color(0xFF0A1224) : p.ink,
                        ),
                      ),
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() => _themeIdx = i);
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),

              // 9:16 Luxury Story Card Preview (Captured at 3x HD!)
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 310),
                  child: AspectRatio(
                    aspectRatio: 9 / 14.5,
                    child: RepaintBoundary(
                      key: _cardKey,
                      child: Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          color: const Color(0xFF081024),
                          border: Border.all(
                            color: theme.gold.withValues(alpha: 0.72),
                            width: 1.6,
                          ),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            // Neo-Coptic Sacred Artwork Backdrop
                            Image.asset(
                              theme.bgAsset,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const SizedBox.shrink(),
                            ),
                            // Royal Velvet Gradient Overlay
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    theme.topTint,
                                    theme.bottomTint,
                                  ],
                                ),
                              ),
                            ),
                            // Inner Ornate Gold Double Arch Frame
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: theme.gold.withValues(alpha: 0.55),
                                    width: 1.1,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    // Top Sacred Crest & Badge
                                    Column(
                                      children: [
                                        CopticCross(size: 24, color: theme.gold),
                                        const SizedBox(height: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: theme.gold.withValues(alpha: 0.16),
                                            borderRadius: BorderRadius.circular(20),
                                            border: Border.all(
                                              color: theme.gold.withValues(alpha: 0.45),
                                            ),
                                          ),
                                          child: Text(
                                            widget.headerBadge,
                                            style: GoogleFonts.cairo(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: theme.gold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),

                                    // Center Illuminated Verse / Patristic Quote
                                    Flexible(
                                      child: SingleChildScrollView(
                                        physics: const NeverScrollableScrollPhysics(),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (widget.copticText.trim().isNotEmpty) ...[
                                              Text(
                                                widget.copticText,
                                                textAlign: TextAlign.center,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.cairo(
                                                  fontSize: 11.5,
                                                  color: theme.gold,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                            ],
                                            Text(
                                              '«${widget.verseText}»',
                                              textAlign: TextAlign.center,
                                              maxLines: 8,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.amiri(
                                                fontSize: widget.verseText.length > 130
                                                    ? 18.5
                                                    : 22.5,
                                                fontWeight: FontWeight.bold,
                                                color: theme.textColor,
                                                height: 1.55,
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            Container(
                                              width: 48,
                                              height: 1.5,
                                              color: theme.gold.withValues(alpha: 0.65),
                                            ),
                                            const SizedBox(height: 10),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: theme.gold.withValues(alpha: 0.16),
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                widget.reference,
                                                textAlign: TextAlign.center,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.cairo(
                                                  fontSize: 11.5,
                                                  color: theme.gold,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),

                                    // Bottom Orthodoxia Brand Watermark
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        ClipOval(
                                          child: Image.asset(
                                            'assets/images/app_launcher_icon.png',
                                            width: 24,
                                            height: 24,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, _, _) => CopticCross(
                                              size: 16,
                                              color: theme.gold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 7),
                                        Text(
                                          'أرثوذكسيا • Orthodoxia',
                                          style: GoogleFonts.cairo(
                                            fontSize: 10.8,
                                            fontWeight: FontWeight.w700,
                                            color: theme.textColor.withValues(alpha: 0.85),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Primary Story Image Share CTA + Text Fallback
              ElevatedButton.icon(
                onPressed: _exporting ? null : _shareAsStoryImage,
                style: ElevatedButton.styleFrom(
                  backgroundColor: p.gold,
                  foregroundColor: const Color(0xFF0A1224),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: _exporting
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF0A1224),
                        ),
                      )
                    : const Icon(Icons.auto_awesome_rounded, size: 19),
                label: Text(
                  _exporting
                      ? 'جاري تجهيز صورة الستوري...'
                      : 'مشاركة كصورة ستوري (واتساب / إنستجرام) ✨',
                  style: GoogleFonts.cairo(
                    fontSize: 12.8,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0A1224),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  SharePlus.instance.share(
                    ShareParams(
                      text:
                          '«${widget.verseText}» (${widget.reference})\nمن تطبيق أرثوذكسيا ☦️',
                    ),
                  );
                },
                icon: Icon(Icons.text_fields_rounded, size: 16, color: p.inkMuted),
                label: Text(
                  'مشاركة كنص عادي',
                  style: GoogleFonts.cairo(fontSize: 12, color: p.inkMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
