import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary
  static const Color primary = Color(0xFF5B2C8A);
  static const Color primaryLight = Color(0xFF7B4FA2);
  static const Color primaryDark = Color(0xFF3D1D5C);

  // Accent / Orange
  static const Color accent = Color(0xFFF57C00);
  static const Color accentLight = Color(0xFFFF9800);
  static const Color accentDark = Color(0xFFE65100);

  // Background
  static const Color background = Color(0xFFFFFFFF);
  static const Color backgroundLight = Color(0xFFFDFDFD);
  static const Color surface = Color(0xFFFFFFFF);

  // Text
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color textOnAccent = Color(0xFFFFFFFF);

  // Input
  static const Color inputBorder = Color(0xFFE5E7EB);
  static const Color inputBorderFocus = Color(0xFF5B2C8A);
  static const Color inputBackground = Color(0xFFFFFFFF);
  static const Color inputIcon = Color(0xFF9CA3AF);

  // Tabs
  static const Color tabInactiveBg = Color(0xFFF3F4F6);
  static const Color tabActiveBg = Color(0xFF5B2C8A);
  static const Color tabInactiveText = Color(0xFF6B7280);
  static const Color tabActiveText = Color(0xFFFFFFFF);

  // Banner
  static const Color bannerBackground = Color(0xFFFFF8F0);
  static const Color bannerBorder = Color(0xFFFFE0B2);
  static const Color bannerText = Color(0xFFF57C00);

  // Auth screen only. The auth design calls for a near-black primary action and
  // an active tab, while the rest of the app keeps its orange. These are kept
  // separate from buttonPrimary / tabActiveBg so nothing else shifts.
  static const Color authButtonPrimary = Color(0xFF111111);
  static const Color authTabActiveBg = Color(0xFF111111);
  static const Color authCardDark = Color(0xFF1A1A18);
  static const Color authCardDarkText = Color(0xFFFFFFFF);
  static const Color authCardDarkSub = Color(0xFFB4B4A7);
  static const Color authNoteBg = Color(0xFFFFF6C6);
  static const Color authNoteText = Color(0xFF4A4A3C);
  static const Color authRegisterCardBg = Color(0xFFFFF6C6);
  static const Color authRegisterCardText = Color(0xFF171714);
  static const Color authRegisterCardSub = Color(0xFF5C5C50);
  static const Color authPageBg = Color(0xFFF4F4F1);
  static const Color authFormCardBg = Color(0xFFFFFFFF);
  static const Color authFormCardBorder = Color(0xFFEFEFE9);
  static const Color authFieldBg = Color(0xFFF7F7F5);
  static const Color authFieldBorder = Color(0xFFEDEDEA);

  // Links
  static const Color link = Color(0xFFF57C00);

  // Divider
  static const Color divider = Color(0xFFE5E7EB);
  static const Color dividerText = Color(0xFF9CA3AF);

  // Section background (light gray band)
  static const Color sectionGray = Color(0xFFEAECF0);

  // Buttons
  static const Color buttonPrimary = Color(0xFFF57C00);
  static const Color buttonPrimaryHover = Color(0xFFFF9800);
  static const Color buttonGoogleBorder = Color(0xFFE5E7EB);
  static const Color buttonGoogleBg = Color(0xFFFFFFFF);

  // Shadow
  static const Color shadow = Color(0x1A000000);

  // Success / Error
  static const Color success = Color(0xFF10B981);
  static const Color error = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);

  // Base
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color white70 = Color(0xB3FFFFFF);
  static const Color white54 = Color(0x8AFFFFFF);
  static const Color black87 = Color(0xDD000000);
  static const Color black54 = Color(0x8A000000);
  static const Color black12 = Color(0x1F000000);

  // Greys
  static const Color grey = Color(0xFF9E9E9E);
  static const Color grey50 = Color(0xFFFAFAFA);
  static const Color grey100 = Color(0xFFF5F5F5);
  static const Color grey200 = Color(0xFFEEEEEE);
  static const Color grey300 = Color(0xFFE0E0E0);
  static const Color grey400 = Color(0xFFBDBDBD);
  static const Color grey500 = Color(0xFF9E9E9E);
  static const Color grey600 = Color(0xFF757575);
  static const Color grey700 = Color(0xFF616161);
  static const Color grey800 = Color(0xFF424242);

  // Info / Blue
  static const Color info = Color(0xFF2196F3);
  static const Color infoLight = Color(0xFF64B5F6);
  static const Color infoMedium = Color(0xFF1E88E5);
  static const Color infoDark = Color(0xFF1976D2);
  static const Color infoDeep = Color(0xFF1565C0);
  static const Color blueAccent = Color(0xFF2979FF);
  static const Color indigo = Color(0xFF3F51B5);
  static const Color indigoDark = Color(0xFF1A237E);

  // Green
  static const Color successGreen = Color(0xFF4CAF50);
  static const Color successDark = Color(0xFF388E3C);
  static const Color successLight = Color(0xFFE8F5E9);

  // Orange extras
  static const Color orangeSoft = Color(0xFFFFB74D);
  static const Color orangeDeep = Color(0xFFEF6C00);
  static const Color orangeLight = Color(0xFFFFF3E0);

  // Red
  static const Color red = Color(0xFFF44336);
  static const Color redDark = Color(0xFFE53935);
  static const Color redAccent = Color(0xFFFF5252);

  // Palette extras
  static const Color amber = Color(0xFFFFC107);
  static const Color amberDark = Color(0xFFFFA000);
  static const Color purple = Color(0xFF9C27B0);
  static const Color purpleLight = Color(0xFFF3E5F5);
  static const Color deepPurple = Color(0xFF673AB7);
  static const Color pink = Color(0xFFE91E63);
  static const Color pinkLight = Color(0xFFFCE4EC);
  static const Color teal = Color(0xFF009688);
  static const Color tealSoft = Color(0xFF26A69A);
  static const Color tealLight = Color(0xFFE0F2F1);
}

/// Soft off-white page background shared by the home, orders and discover
/// screens.
const Color kPageBackground = Color(0xFFF8F8F5);

class AppTheme {
  AppTheme._();

  static ThemeData light({bool isAr = false}) {
    final font = isAr ? 'Vazirmatn' : 'Poppins';
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.accent,
        surface: AppColors.surface,
        error: AppColors.error,
        onPrimary: AppColors.textOnPrimary,
        onSecondary: AppColors.textOnAccent,
        onSurface: AppColors.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        titleTextStyle: TextStyle(
          fontFamily: font,
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.inputBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppColors.inputBorderFocus,
            width: 1.5,
          ),
        ),
        hintStyle: const TextStyle(color: AppColors.textHint),
        labelStyle: const TextStyle(color: AppColors.textHint),
        floatingLabelStyle: const TextStyle(color: AppColors.textSecondary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.buttonPrimary,
          foregroundColor: AppColors.textOnAccent,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: TextStyle(
            fontFamily: font,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textTheme: TextTheme(
        headlineLarge: TextStyle(
          fontFamily: font,
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
        headlineMedium: TextStyle(
          fontFamily: font,
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        titleLarge: TextStyle(
          fontFamily: font,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        titleMedium: TextStyle(
          fontFamily: font,
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
        bodyLarge: TextStyle(
          fontFamily: font,
          fontSize: 16,
          color: AppColors.textPrimary,
        ),
        bodyMedium: TextStyle(
          fontFamily: font,
          fontSize: 14,
          color: AppColors.textSecondary,
        ),
        bodySmall: TextStyle(
          fontFamily: font,
          fontSize: 12,
          color: AppColors.textHint,
        ),
        labelLarge: TextStyle(
          fontFamily: font,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.textOnAccent,
        ),
        labelMedium: TextStyle(
          fontFamily: font,
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}
