import 'package:flutter/material.dart';

/// Unified adaptive design tokens for Orthodoxia across
/// Warm Parchment (daylight), Warm Charcoal & Antique Gold (night),
/// and Pure Black Sanctuary (AMOLED church mode).
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  final Color canvas;
  final Color surface;
  final Color surfaceSubtle;
  final Color surfaceMuted;
  final Color border;
  final Color ink;
  final Color inkSecondary;
  final Color inkMuted;
  final Color accent;
  final Color onAccent;
  final Color gold;
  final Color goldSoft;
  final Color goldBorder;
  final Color crimson;
  final Color sage;
  final Color danger;
  final Color shadow;
  final bool isDark;

  // Convenient semantic aliases used across editorial views
  Color get background => canvas;
  Color get surfaceElevated => surface;
  Color get accentSoft => goldSoft;
  Color get crimsonSoft => crimson.withValues(alpha: isDark ? 0.22 : 0.11);
  Color get inkSubtle => inkMuted;
  Color get borderStrong => goldBorder;
  Color get success => sage;

  const AppPalette({
    required this.canvas,
    required this.surface,
    required this.surfaceSubtle,
    required this.surfaceMuted,
    required this.border,
    required this.ink,
    required this.inkSecondary,
    required this.inkMuted,
    required this.accent,
    required this.onAccent,
    required this.gold,
    required this.goldSoft,
    required this.goldBorder,
    required this.crimson,
    required this.sage,
    required this.danger,
    required this.shadow,
    required this.isDark,
  });

  /// 1. Calm Alabaster & Royal Sapphire (Daylight Sanctuary)
  static const AppPalette lightParchment = AppPalette(
    canvas: Color(0xFFF7F5F0),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFEEF1F7),
    surfaceMuted: Color(0xFFE3E8F2),
    border: Color(0xFFDCE2EE),
    ink: Color(0xFF10192D),
    inkSecondary: Color(0xFF4D5B78),
    inkMuted: Color(0xFF7B87A0),
    accent: Color(0xFFB68934), // Burnished sanctuary gold
    onAccent: Color(0xFFFFFDF9),
    gold: Color(0xFFC4943A),
    goldSoft: Color(0xFFF6EFE0),
    goldBorder: Color(0xFFDFCAA0),
    crimson: Color(0xFF8C2D3B),
    sage: Color(0xFF2E7D5B),
    danger: Color(0xFFC23B43),
    shadow: Color(0x140E1A36),
    isDark: false,
  );

  /// 2. Midnight Royal Sapphire & Soft Champagne Gold («ليالي السماء» — Default Signature Theme)
  static const AppPalette darkCharcoal = AppPalette(
    canvas: Color(0xFF0A1020), // Deep celestial midnight sapphire
    surface: Color(0xFF131D34), // Calm slate-sapphire glass card
    surfaceSubtle: Color(0xFF1A2643), // Elevated royal sapphire surface
    surfaceMuted: Color(0xFF223154),
    border: Color(0xFF26365A), // Delicate starry sapphire hairline
    ink: Color(0xFFF7F3EB), // Luminous moonlit ivory
    inkSecondary: Color(0xFFB4C0D8), // Soft silver-blue
    inkMuted: Color(0xFF7E8CAA), // Quiet horizon slate
    accent: Color(0xFFEAC774), // Soft luminous champagne gold
    onAccent: Color(0xFF0B1224), // Deep sapphire ink on golden CTAs
    gold: Color(0xFFEAC774), // Signature soft gold
    goldSoft: Color(0xFF1B253D), // Subtle golden-tinted night pill
    goldBorder: Color(0xFF5D5037), // Refined antique champagne rim
    crimson: Color(0xFFC95A66), // Velvet liturgical rose-crimson
    sage: Color(0xFF5EC295), // Serene olive-emerald
    danger: Color(0xFFE56B6F),
    shadow: Color(0x66040814),
    isDark: true,
  );

  /// 3. Pure Black AMOLED Church Mode (Dim Sanctuary)
  static const AppPalette amoledChurch = AppPalette(
    canvas: Color(0xFF000000),
    surface: Color(0xFF090D16),
    surfaceSubtle: Color(0xFF111827),
    surfaceMuted: Color(0xFF182238),
    border: Color(0xFF1E2942),
    ink: Color(0xFFEAE5DC),
    inkSecondary: Color(0xFF99A5BC),
    inkMuted: Color(0xFF667289),
    accent: Color(0xFFC5A358),
    onAccent: Color(0xFF080D19),
    gold: Color(0xFFC8A65C),
    goldSoft: Color(0xFF141B2B),
    goldBorder: Color(0xFF3E3524),
    crimson: Color(0xFF9C3E4A),
    sage: Color(0xFF4D8A6D),
    danger: Color(0xFFD45E5E),
    shadow: Colors.transparent,
    isDark: true,
  );

  @override
  AppPalette copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceSubtle,
    Color? surfaceMuted,
    Color? border,
    Color? ink,
    Color? inkSecondary,
    Color? inkMuted,
    Color? accent,
    Color? onAccent,
    Color? gold,
    Color? goldSoft,
    Color? goldBorder,
    Color? crimson,
    Color? sage,
    Color? danger,
    Color? shadow,
    bool? isDark,
  }) {
    return AppPalette(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      border: border ?? this.border,
      ink: ink ?? this.ink,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkMuted: inkMuted ?? this.inkMuted,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      gold: gold ?? this.gold,
      goldSoft: goldSoft ?? this.goldSoft,
      goldBorder: goldBorder ?? this.goldBorder,
      crimson: crimson ?? this.crimson,
      sage: sage ?? this.sage,
      danger: danger ?? this.danger,
      shadow: shadow ?? this.shadow,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      goldSoft: Color.lerp(goldSoft, other.goldSoft, t)!,
      goldBorder: Color.lerp(goldBorder, other.goldBorder, t)!,
      crimson: Color.lerp(crimson, other.crimson, t)!,
      sage: Color.lerp(sage, other.sage, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette {
    final ext = Theme.of(this).extension<AppPalette>();
    if (ext != null) return ext;
    return Theme.of(this).brightness == Brightness.dark
        ? AppPalette.darkCharcoal
        : AppPalette.lightParchment;
  }
}
