import 'package:flutter/material.dart';
import 'eko_colors.dart';
import 'eko_typography.dart';

/// Tokens de espaciado y radios consistentes con el diseño web de EKO+.
abstract final class EkoRadius {
  static const double sm = 8;
  static const double md = 10;
  static const double card = 12;
  static const double modal = 16;
  static const double pill = 999;
}

abstract final class EkoSpacing {
  static const double xs = 6;
  static const double sm = 10;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

/// Configuración central de ThemeData para modo claro y modo oscuro.
abstract final class EkoTheme {
  static ThemeData get light {
    final textTheme = EkoTypography.textTheme(isDark: false);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: EkoColors.background,
      colorScheme: const ColorScheme.light(
        primary: EkoColors.primary,
        onPrimary: Colors.white,
        primaryContainer: EkoColors.primarySoft,
        onPrimaryContainer: EkoColors.primary,
        secondary: EkoColors.primaryAccent,
        onSecondary: EkoColors.textPrimary,
        surface: EkoColors.background,
        onSurface: EkoColors.textPrimary,
        surfaceContainerHighest: EkoColors.surfaceSecondary,
        outline: EkoColors.border,
        error: EkoColors.errorFg,
        onError: Colors.white,
      ),
      textTheme: textTheme,
      scrollbarTheme: ScrollbarThemeData(
        thumbVisibility: const WidgetStatePropertyAll<bool>(false),
        trackVisibility: const WidgetStatePropertyAll<bool>(false),
        thickness: const WidgetStatePropertyAll<double>(4),
        radius: const Radius.circular(8),
        thumbColor: WidgetStatePropertyAll<Color?>(
          EkoColors.primary.withValues(alpha: 0.62),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: EkoColors.background,
        foregroundColor: EkoColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        shape: const Border(
          bottom: BorderSide(color: EkoColors.border, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: EkoColors.border,
        thickness: 1,
        space: 1,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: EkoColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: EkoColors.primary.withValues(alpha: 0.65),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(46),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(EkoRadius.md),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: EkoColors.surfaceSecondary,
          foregroundColor: EkoColors.textSecondary,
          side: const BorderSide(color: EkoColors.border, width: 1),
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(EkoRadius.sm),
          ),
          textStyle:
              textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w500),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: EkoColors.background,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        hintStyle:
            textTheme.bodyMedium?.copyWith(color: EkoColors.textSecondary),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EkoRadius.sm),
          borderSide: const BorderSide(color: EkoColors.inputBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EkoRadius.sm),
          borderSide: const BorderSide(color: EkoColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EkoRadius.sm),
          borderSide: const BorderSide(color: EkoColors.errorFg, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EkoRadius.sm),
          borderSide: const BorderSide(color: EkoColors.errorFg, width: 1.5),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EkoRadius.sm),
          borderSide: const BorderSide(color: EkoColors.border, width: 1),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: EkoColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(EkoRadius.modal),
          ),
        ),
      ),
    );
  }

  static ThemeData get dark {
    final textTheme = EkoTypography.textTheme(isDark: true);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: EkoColors.darkBackground,
      colorScheme: const ColorScheme.dark(
        primary: EkoColors.primary,
        onPrimary: Colors.white,
        primaryContainer: EkoColors.darkPrimarySoft,
        onPrimaryContainer: EkoColors.darkPrimaryText,
        secondary: EkoColors.primaryAccent,
        onSecondary: EkoColors.darkTextPrimary,
        surface: EkoColors.darkSurface,
        onSurface: EkoColors.darkTextPrimary,
        surfaceContainerHighest: EkoColors.darkSurfaceSecondary,
        outline: EkoColors.darkBorder,
        error: EkoColors.errorFg,
        onError: Colors.white,
      ),
      textTheme: textTheme,
      scrollbarTheme: ScrollbarThemeData(
        thumbVisibility: const WidgetStatePropertyAll<bool>(false),
        trackVisibility: const WidgetStatePropertyAll<bool>(false),
        thickness: const WidgetStatePropertyAll<double>(4),
        radius: const Radius.circular(8),
        thumbColor: WidgetStatePropertyAll<Color?>(
          EkoColors.primary.withValues(alpha: 0.82),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: EkoColors.darkSurface,
        foregroundColor: EkoColors.darkTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        shape: const Border(
          bottom: BorderSide(color: EkoColors.darkBorder, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: EkoColors.darkBorder,
        thickness: 1,
        space: 1,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: EkoColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(46),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(EkoRadius.md),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: EkoColors.darkSurface,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        hintStyle:
            textTheme.bodyMedium?.copyWith(color: EkoColors.darkTextSecondary),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EkoRadius.sm),
          borderSide: const BorderSide(color: EkoColors.darkBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EkoRadius.sm),
          borderSide:
              const BorderSide(color: EkoColors.darkPrimaryText, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EkoRadius.sm),
          borderSide:
              const BorderSide(color: EkoColors.errorBorder, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EkoRadius.sm),
          borderSide:
              const BorderSide(color: EkoColors.errorBorder, width: 1.5),
        ),
      ),
    );
  }
}
