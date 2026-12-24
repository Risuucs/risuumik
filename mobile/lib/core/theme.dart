import 'package:flutter/material.dart';

abstract final class AppColors {
  static const background = Color(0xFF060A13);
  static const card = Color(0xFF0D1526);
  static const cardRaised = Color(0xFF131E36);
  static const primary = Color(0xFF2563EB);
  static const accent = Color(0xFF38BDF8);
  static const text = Color(0xFFF1F5F9);
  static const textMuted = Color(0xFF94A3B8);
  static const border = Color.fromRGBO(56, 189, 248, 0.16);
}

ThemeData buildTheme() {
  const scheme = ColorScheme.dark(
    primary: AppColors.primary,
    onPrimary: AppColors.text,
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
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.text,
      scrolledUnderElevation: 0,
    ),
    cardTheme: const CardThemeData(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        side: BorderSide(color: AppColors.border),
      ),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: AppColors.accent,
      unselectedLabelColor: AppColors.textMuted,
      indicatorColor: AppColors.accent,
      dividerColor: AppColors.border,
    ),
  );
}
