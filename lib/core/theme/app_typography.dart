import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Unified typography tokens for Orthodoxia:
/// - [ui] uses IBM Plex Sans Arabic for crisp, modern RTL interface elements.
/// - [sacred] uses Amiri for Bible verses, prayers, patristic quotes, and liturgical headings.
class AppTypography {
  const AppTypography._();

  static TextStyle ui({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
    TextDecoration? decoration,
    Color? decorationColor,
  }) {
    return GoogleFonts.ibmPlexSansArabic(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      decoration: decoration,
      decorationColor: decorationColor,
    );
  }

  static TextStyle sacred({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
    FontStyle? fontStyle,
  }) {
    return GoogleFonts.amiri(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      fontStyle: fontStyle,
    );
  }
}
