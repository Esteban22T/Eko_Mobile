import 'package:flutter/material.dart';

/// Paleta oficial de EKO+ extraída del proyecto web (src/index.css, ui.tsx, feedback.tsx).
/// Mantiene contraste WCAG AA para textos, botones, campos y estados semánticos.
abstract final class EkoColors {
  // ─── Marca / Acento principal ──────────────────────────────────────────────
  /// Frambuesa principal (#B8405E): botones primarios, enlaces, foco e íconos activos.
  static const Color primary = Color(0xFFB8405E);

  /// Variante oscura para estado hover/pressed (#A33652).
  static const Color primaryDark = Color(0xFFA33652);

  /// Rosa pastel suave (#FCE8EE): fondos de badges activos, chips y hero de marca.
  static const Color primarySoft = Color(0xFFFCE8EE);

  /// Rosa medio (#E88099): acentos de avatar, toggles, bordes de pills activos y sombras.
  static const Color primaryAccent = Color(0xFFE88099);

  /// Sombra suave de botones primarios: rgba(232, 128, 153, 0.25).
  static const Color primaryShadow = Color(0x40E88099);

  // ─── Superficies y Neutros (Modo Claro) ────────────────────────────────────
  static const Color background = Color(0xFFFFFFFF);
  static const Color surfaceSecondary = Color(0xFFF9F9FB);
  static const Color surfaceMuted = Color(0xFFF2F2F4);
  static const Color surfaceInactive = Color(0xFFF4F4F5);

  static const Color textPrimary = Color(0xFF221F20);
  static const Color textSecondary = Color(0xFF71717A);
  static const Color textBodyMuted = Color(0xFF52525B);

  static const Color border = Color(0xFFE4E4E7);
  static const Color inputBorder = Color(0xFF8A8A93);
  static const Color cardShadow = Color(0x0D000000); // rgba(0, 0, 0, 0.05)

  // ─── Superficies y Neutros (Modo Oscuro) ───────────────────────────────────
  static const Color darkBackground = Color(0xFF17151A);
  static const Color darkSurface = Color(0xFF242129);
  static const Color darkSurfaceSecondary = Color(0xFF1D1A20);
  static const Color darkSidebar = Color(0xFF211E24);
  static const Color darkTextPrimary = Color(0xFFF4F1F4);
  static const Color darkTextSecondary = Color(0xFFB5AFBA);
  static const Color darkBorder = Color(0xFF3A3540);
  static const Color darkPrimarySoft = Color(0xFF402832);
  static const Color darkPrimaryText = Color(0xFFF098AE);

  // ─── Estados Semánticos (Contraste AA validado) ───────────────────────────
  static const Color successBg = Color(0xFFDCFCE7);
  static const Color successFg = Color(0xFF15803D);
  static const Color successBorder = Color(0xFF86C99C);

  static const Color errorBg = Color(0xFFFCEBE9);
  static const Color errorFg = Color(0xFF9B4541);
  static const Color errorBorder = Color(0xFFD8A19D);

  static const Color warningBg = Color(0xFFFEF3C7);
  static const Color warningFg = Color(0xFFB45309);
  static const Color warningBorder = Color(0xFFE3B96B);

  static const Color infoBg = Color(0xFFE0F2FE);
  static const Color infoFg = Color(0xFF0369A1);
  static const Color infoBorder = Color(0xFF86BEE0);
}
