import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'eko_colors.dart';

/// Sistema tipográfico de EKO+:
/// - Títulos y encabezados: Montserrat
/// - Cuerpo, etiquetas, campos y tablas: Inter
abstract final class EkoTypography {
  static TextTheme textTheme({bool isDark = false}) {
    final primary = isDark ? EkoColors.darkTextPrimary : EkoColors.textPrimary;
    final secondary =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;

    final base = GoogleFonts.interTextTheme();

    return base.copyWith(
      headlineLarge: GoogleFonts.montserrat(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        color: primary,
        height: 1.2,
      ),
      headlineMedium: GoogleFonts.montserrat(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: primary,
        height: 1.25,
      ),
      titleLarge: GoogleFonts.montserrat(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: primary,
        height: 1.3,
      ),
      titleMedium: GoogleFonts.montserrat(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: primary,
        height: 1.35,
      ),
      titleSmall: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      bodyLarge: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: primary,
        height: 1.5,
      ),
      bodyMedium: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: secondary,
        height: 1.45,
      ),
      bodySmall: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: secondary,
        height: 1.45,
      ),
      labelLarge: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      labelMedium: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      labelSmall: GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        color: secondary,
      ),
    );
  }
}
