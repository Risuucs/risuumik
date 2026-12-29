import 'package:flutter/material.dart';

/// Sama dengan `web/tailwind.config.js`.
abstract final class AppColors {
  static const background = Color(0xFF0B0F17);
  static const card = Color(0xFF111827);
  static const cardRaised = Color(0xFF1A2332);
  static const primary = Color(0xFF2563EB);
  static const accent = Color(0xFF38BDF8);
  static const text = Color(0xFFF8FAFC);
  static const textMuted = Color(0xFF94A3B8);
  static const textDim = Color(0xFF64748B);
  static const star = Color(0xFFFACC15);
  static const border = Color.fromRGBO(148, 163, 184, 0.14);
}

const kFontFamily = 'AppFont';
const kCardRadius = 16.0;
const kControlRadius = 12.0;

const _controlShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(kControlRadius)),
);
const _sheetShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.vertical(top: Radius.circular(kCardRadius)),
);

OutlineInputBorder _inputBorder(Color color, [double width = 1]) =>
    OutlineInputBorder(
      borderRadius: const BorderRadius.all(Radius.circular(kControlRadius)),
      borderSide: BorderSide(color: color, width: width),
    );

ThemeData buildTheme() {
  const scheme = ColorScheme.dark(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    secondary: AppColors.accent,
    onSecondary: AppColors.background,
    surface: AppColors.background,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.textMuted,
    surfaceContainer: AppColors.card,
    surfaceContainerHigh: AppColors.cardRaised,
    outline: AppColors.border,
    outlineVariant: AppColors.border,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: kFontFamily,
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.text,
      scrolledUnderElevation: 0,
    ),
    cardTheme: const CardThemeData(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(kCardRadius)),
        side: BorderSide(color: AppColors.border),
      ),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: AppColors.accent,
      unselectedLabelColor: AppColors.textMuted,
      indicatorColor: AppColors.accent,
      dividerColor: AppColors.border,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(shape: _controlShape),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: _controlShape,
        foregroundColor: AppColors.text,
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: _controlShape,
        foregroundColor: AppColors.accent,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: AppColors.cardRaised,
      border: _inputBorder(AppColors.border),
      enabledBorder: _inputBorder(AppColors.border),
      focusedBorder: _inputBorder(AppColors.accent, 2),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(kCardRadius)),
        side: BorderSide(color: AppColors.border),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.card,
      shape: _sheetShape,
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.cardRaised,
      contentTextStyle:
          TextStyle(color: AppColors.text, fontFamily: kFontFamily),
      shape: _controlShape,
    ),
  );
}
