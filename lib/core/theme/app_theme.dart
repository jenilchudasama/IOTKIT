import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../motion/motion.dart';
import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(
        brightness: Brightness.light,
        background: AppColors.paper,
        text: AppColors.ink,
        surface: AppColors.surface,
        divider: AppColors.divider,
        primary: AppColors.coral,
        secondary: AppColors.teal,
      );

  static ThemeData dark() => _build(
        brightness: Brightness.dark,
        background: AppColors.nightPaper,
        text: AppColors.nightInk,
        surface: AppColors.nightSurface,
        divider: AppColors.nightDivider,
        primary: AppColors.amber,
        secondary: AppColors.aqua,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color background,
    required Color text,
    required Color surface,
    required Color divider,
    required Color primary,
    required Color secondary,
  }) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: Colors.white,
      secondary: secondary,
      onSecondary: Colors.white,
      tertiary: AppColors.amber,
      error: AppColors.error,
      onError: Colors.white,
      surface: surface,
      onSurface: text,
      outline: divider,
      outlineVariant: divider,
    );

    // Bricolage Grotesque for display, Instrument Sans for reading text.
    TextStyle body(double size, FontWeight weight, {double height = 1.45}) =>
        GoogleFonts.instrumentSans(fontSize: size, fontWeight: weight, color: text, height: height);
    TextStyle heading(double size, FontWeight weight) =>
        GoogleFonts.bricolageGrotesque(fontSize: size, fontWeight: weight, color: text, height: 1.15, letterSpacing: -0.3);

    final textTheme = TextTheme(
      headlineMedium: heading(26, FontWeight.w700),
      titleLarge: heading(20, FontWeight.w700),
      titleMedium: heading(16, FontWeight.w600),
      bodyLarge: body(16, FontWeight.w400),
      bodyMedium: body(14, FontWeight.w400),
      bodySmall: body(12, FontWeight.w400, height: 1.4),
      labelLarge: body(15, FontWeight.w700),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      dividerColor: divider,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: divider.withValues(alpha: 0.7)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          side: BorderSide(color: divider),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        height: 68,
        indicatorColor: primary.withValues(alpha: 0.14),
        labelTextStyle: WidgetStatePropertyAll(textTheme.labelLarge?.copyWith(fontSize: 12)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: QuietFadeTransitionsBuilder(),
          TargetPlatform.iOS: QuietFadeTransitionsBuilder(),
        },
      ),
    );
  }
}
