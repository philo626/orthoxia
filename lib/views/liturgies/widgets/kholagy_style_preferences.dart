import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/theme/app_palette.dart';

/// Supported Arabic liturgical font families for Kholagy & Raising of Incense readers.
enum KholagyFontChoice {
  amiri('amiri', 'أميري (الخولاجي المطبوع)', 'باسم الآب والابن والروح القدس'),
  notoNaskh('noto_naskh', 'نسخ واضح وهادئ', 'فلنشكر صانع الخيرات الرحوم'),
  scheherazade('scheherazade', 'مخطوط كلاسيكي', 'قدوس الله قدوس القوي'),
  cairo('cairo', 'كايرو عصري', 'ارحمنا يا الله ثم ارحمنا'),
  tajawal('tajawal', 'تجوّل خفيف', 'المجد لله في الأعالي');

  final String id;
  final String label;
  final String sample;
  const KholagyFontChoice(this.id, this.label, this.sample);

  static KholagyFontChoice fromId(String? id) {
    return KholagyFontChoice.values.firstWhere(
      (e) => e.id == id,
      orElse: () => KholagyFontChoice.amiri,
    );
  }

  TextStyle buildArabicStyle({
    required double fontSize,
    required double height,
    required Color color,
    FontWeight fontWeight = FontWeight.normal,
  }) {
    switch (this) {
      case KholagyFontChoice.amiri:
        return GoogleFonts.amiri(
          fontSize: fontSize,
          height: height,
          color: color,
          fontWeight: fontWeight,
        );
      case KholagyFontChoice.notoNaskh:
        return GoogleFonts.notoNaskhArabic(
          fontSize: fontSize - 0.8,
          height: height,
          color: color,
          fontWeight: fontWeight,
        );
      case KholagyFontChoice.scheherazade:
        return GoogleFonts.scheherazadeNew(
          fontSize: fontSize + 1.4,
          height: height - 0.1,
          color: color,
          fontWeight: fontWeight,
        );
      case KholagyFontChoice.cairo:
        return GoogleFonts.cairo(
          fontSize: fontSize - 2.0,
          height: height - 0.08,
          color: color,
          fontWeight: fontWeight,
        );
      case KholagyFontChoice.tajawal:
        return GoogleFonts.tajawal(
          fontSize: fontSize - 1.2,
          height: height - 0.05,
          color: color,
          fontWeight: fontWeight,
        );
    }
  }
}

/// Curated eye-comfortable reading paper & accent color schemes for the Kholagy.
enum KholagyColorPreset {
  appDefault('app', 'لون التطبيق', Color(0xFF1F315D), Color(0xFFEAC774), Color(0xFFF4EFE6)),
  ivoryParchment('ivory', 'رقّ عاجي (كتاب مطبوع)', Color(0xFFF7F0E0), Color(0xFF8C232C), Color(0xFF231911)),
  royalSapphire('sapphire', 'ياقوت وذهب', Color(0xFF0E172E), Color(0xFFEAC774), Color(0xFFF5EFE3)),
  amoledChurch('amoled', 'ليلي كنيسة (AMOLED)', Color(0xFF000000), Color(0xFFE2BE68), Color(0xFFEAE3D5)),
  cathedralCrimson('crimson', 'خمري كنسي', Color(0xFF1C0E14), Color(0xFFECC574), Color(0xFFFAF0E4)),
  crispDaylight('daylight', 'أبيض نهاري نقي', Color(0xFFFFFFFF), Color(0xFF1C4E80), Color(0xFF151C28));

  final String id;
  final String label;
  final Color swatchBg;
  final Color swatchAccent;
  final Color swatchInk;
  const KholagyColorPreset(
    this.id,
    this.label,
    this.swatchBg,
    this.swatchAccent,
    this.swatchInk,
  );

  static KholagyColorPreset fromId(String? id) {
    return KholagyColorPreset.values.firstWhere(
      (e) => e.id == id,
      orElse: () => KholagyColorPreset.appDefault,
    );
  }

  /// Resolves an [AppPalette] matching this Kholagy reading preset cleanly.
  AppPalette resolvePalette(AppPalette base) {
    switch (this) {
      case KholagyColorPreset.appDefault:
        return base;
      case KholagyColorPreset.ivoryParchment:
        return const AppPalette(
          isDark: false,
          canvas: Color(0xFFF7F0E0),
          surface: Color(0xFFFFFBF2),
          surfaceSubtle: Color(0xFFEDE3CE),
          surfaceMuted: Color(0xFFE3D5BA),
          border: Color(0xFFD8CBB3),
          ink: Color(0xFF231911),
          inkSecondary: Color(0xFF564435),
          inkMuted: Color(0xFF7D6B5A),
          accent: Color(0xFF8C232C),
          onAccent: Color(0xFFFFFFFF),
          gold: Color(0xFF9C7222),
          goldSoft: Color(0x1F9C7222),
          goldBorder: Color(0x4D9C7222),
          crimson: Color(0xFF9B1F2A),
          sage: Color(0xFF2E6F56),
          danger: Color(0xFFB3261E),
          shadow: Color(0x14231911),
        );
      case KholagyColorPreset.royalSapphire:
        return const AppPalette(
          isDark: true,
          canvas: Color(0xFF0E172E),
          surface: Color(0xFF152242),
          surfaceSubtle: Color(0xFF1C2C54),
          surfaceMuted: Color(0xFF223564),
          border: Color(0xFF273966),
          ink: Color(0xFFF6F0E4),
          inkSecondary: Color(0xFFD0D9EC),
          inkMuted: Color(0xFF98A7C7),
          accent: Color(0xFFEAC774),
          onAccent: Color(0xFF0E172E),
          gold: Color(0xFFEAC774),
          goldSoft: Color(0x1FEAC774),
          goldBorder: Color(0x52EAC774),
          crimson: Color(0xFFE87A82),
          sage: Color(0xFF6BC49D),
          danger: Color(0xFFEF6A6A),
          shadow: Color(0x33000000),
        );
      case KholagyColorPreset.amoledChurch:
        return const AppPalette(
          isDark: true,
          canvas: Color(0xFF000000),
          surface: Color(0xFF0D0E12),
          surfaceSubtle: Color(0xFF15171E),
          surfaceMuted: Color(0xFF1D202A),
          border: Color(0xFF242730),
          ink: Color(0xFFEBE4D6),
          inkSecondary: Color(0xFFC5BEB0),
          inkMuted: Color(0xFF8C867B),
          accent: Color(0xFFE2BE68),
          onAccent: Color(0xFF0E0B05),
          gold: Color(0xFFE2BE68),
          goldSoft: Color(0x1CE2BE68),
          goldBorder: Color(0x4DE2BE68),
          crimson: Color(0xFFE0747C),
          sage: Color(0xFF66B995),
          danger: Color(0xFFEB6A6A),
          shadow: Color(0x40000000),
        );
      case KholagyColorPreset.cathedralCrimson:
        return const AppPalette(
          isDark: true,
          canvas: Color(0xFF1C0E14),
          surface: Color(0xFF27151D),
          surfaceSubtle: Color(0xFF331C26),
          surfaceMuted: Color(0xFF402330),
          border: Color(0xFF472836),
          ink: Color(0xFFFAF0E4),
          inkSecondary: Color(0xFFE1C9CC),
          inkMuted: Color(0xFFB5969B),
          accent: Color(0xFFECC574),
          onAccent: Color(0xFF1C0E14),
          gold: Color(0xFFECC574),
          goldSoft: Color(0x20ECC574),
          goldBorder: Color(0x52ECC574),
          crimson: Color(0xFFF08A92),
          sage: Color(0xFF77C6A2),
          danger: Color(0xFFFF7A7A),
          shadow: Color(0x38000000),
        );
      case KholagyColorPreset.crispDaylight:
        return const AppPalette(
          isDark: false,
          canvas: Color(0xFFFFFFFF),
          surface: Color(0xFFF6F8FC),
          surfaceSubtle: Color(0xFFEAEEF6),
          surfaceMuted: Color(0xFFDDE5F2),
          border: Color(0xFFD6DFED),
          ink: Color(0xFF141B27),
          inkSecondary: Color(0xFF42506B),
          inkMuted: Color(0xFF6F7E99),
          accent: Color(0xFF1C4E80),
          onAccent: Color(0xFFFFFFFF),
          gold: Color(0xFF9C7222),
          goldSoft: Color(0x1C9C7222),
          goldBorder: Color(0x479C7222),
          crimson: Color(0xFFA3202B),
          sage: Color(0xFF266F54),
          danger: Color(0xFFB3261E),
          shadow: Color(0x14141B27),
        );
    }
  }
}

class KholagyStyleStore {
  static const String _kFontKey = 'kholagy_reader_font_v1';
  static const String _kColorKey = 'kholagy_reader_color_v1';

  static Future<({KholagyFontChoice font, KholagyColorPreset color})> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (
        font: KholagyFontChoice.fromId(prefs.getString(_kFontKey)),
        color: KholagyColorPreset.fromId(prefs.getString(_kColorKey)),
      );
    } catch (_) {
      return (
        font: KholagyFontChoice.amiri,
        color: KholagyColorPreset.appDefault,
      );
    }
  }

  static Future<void> save(KholagyFontChoice font, KholagyColorPreset color) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kFontKey, font.id);
      await prefs.setString(_kColorKey, color.id);
    } catch (_) {}
  }

  /// Opens a crisp bottom sheet allowing instant Font Family & Reading Color customization
  /// with live preview card for both Liturgies and Raising of Incense.
  static Future<void> showStylePickerSheet({
    required BuildContext context,
    required KholagyFontChoice currentFont,
    required KholagyColorPreset currentColor,
    required void Function(KholagyFontChoice font, KholagyColorPreset color) onChanged,
  }) async {
    HapticFeedback.selectionClick();
    var pickedFont = currentFont;
    var pickedColor = currentColor;
    final basePalette = context.palette;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final previewP = pickedColor.resolvePalette(basePalette);
          return Container(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
            decoration: BoxDecoration(
              color: basePalette.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
              border: Border(top: BorderSide(color: basePalette.goldBorder)),
            ),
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
                        color: basePalette.borderStrong,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Icon(Icons.palette_outlined, color: basePalette.gold, size: 21),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'اختيار خط ولون الخولاجي',
                          style: GoogleFonts.amiri(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: basePalette.ink,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close_rounded, color: basePalette.inkMuted),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Live Preview Card showing exact selected font + reading paper color
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: previewP.canvas,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: previewP.goldBorder, width: 1.3),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: previewP.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: previewP.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'معاينة فورية — الكاهن',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: previewP.crimson,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'فَلْنَشْكُرْ صَانِعَ الْخَيْرَاتِ الرَّحُومَ، اللهَ أَبَا رَبِّنَا وَإِلَهِنَا وَمُخَلِّصِنَا يَسُوعَ الْمَسِيحِ.',
                            style: pickedFont.buildArabicStyle(
                              fontSize: 18.5,
                              height: 1.75,
                              color: previewP.ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),
                  Text(
                    'لون صفحة القراءة والخلفية:',
                    style: GoogleFonts.cairo(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: basePalette.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: KholagyColorPreset.values.map((preset) {
                      final active = pickedColor == preset;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setSheet(() => pickedColor = preset);
                          onChanged(pickedFont, pickedColor);
                          save(pickedFont, pickedColor);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: active ? basePalette.goldSoft : basePalette.surfaceSubtle,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: active ? basePalette.gold : basePalette.border,
                              width: active ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  color: preset.swatchBg,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: preset.swatchAccent, width: 2),
                                ),
                                child: Center(
                                  child: Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: preset.swatchInk,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Text(
                                preset.label,
                                style: GoogleFonts.cairo(
                                  fontSize: 11.5,
                                  fontWeight: active ? FontWeight.bold : FontWeight.w600,
                                  color: basePalette.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 16),
                  Text(
                    'نوع الخط العربي في الخولاجي:',
                    style: GoogleFonts.cairo(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: basePalette.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...KholagyFontChoice.values.map((font) {
                    final active = pickedFont == font;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(13),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setSheet(() => pickedFont = font);
                          onChanged(pickedFont, pickedColor);
                          save(pickedFont, pickedColor);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          decoration: BoxDecoration(
                            color: active ? basePalette.goldSoft : basePalette.surfaceSubtle,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: active ? basePalette.gold : basePalette.border,
                              width: active ? 1.4 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                active
                                    ? Icons.radio_button_checked_rounded
                                    : Icons.radio_button_off_rounded,
                                size: 18,
                                color: active ? basePalette.gold : basePalette.inkMuted,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      font.label,
                                      style: GoogleFonts.cairo(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.bold,
                                        color: active ? basePalette.gold : basePalette.inkSecondary,
                                      ),
                                    ),
                                    Text(
                                      font.sample,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: font.buildArabicStyle(
                                        fontSize: 16,
                                        height: 1.45,
                                        color: basePalette.ink,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
