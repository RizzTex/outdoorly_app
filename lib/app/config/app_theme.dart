import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Central neumorphic design tokens + [ThemeData].
class AppTheme {
  const AppTheme._();

  /// Big soft card shadow: `Offset(6, 6)` + `Offset(-6, -6)` dual shadow.
  static const double cardRadius = 24;
  static const double controlRadius = 16;
  static const double sheetRadius = 32;

  /// Pre-baked alpha values keep these lists `const` (no getter defaults).
  static const List<BoxShadow> outerShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x598FA5C4), // neumorphShadow @ 35%
      offset: Offset(6, 6),
      blurRadius: 16,
      spreadRadius: 0,
    ),
    BoxShadow(
      color: Color(0xF2FFFFFF), // neumorphHighlight @ 95%
      offset: Offset(-6, -6),
      blurRadius: 16,
      spreadRadius: 0,
    ),
  ];

  static const List<BoxShadow> smallShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x4D8FA5C4), // neumorphShadow @ 30%
      offset: Offset(4, 4),
      blurRadius: 9,
      spreadRadius: 0,
    ),
    BoxShadow(
      color: Color(0xF2FFFFFF), // neumorphHighlight @ 95%
      offset: Offset(-4, -4),
      blurRadius: 9,
      spreadRadius: 0,
    ),
  ];

  static BoxDecoration neumorphicDecoration({
    double radius = cardRadius,
    Color color = AppColors.surface,
    EdgeInsetsGeometry? padding,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: outerShadow,
    );
  }

  /// Flutter has no native `inset` box shadow, so pressed/inset surfaces are
  /// faked with a soft top-left gradient plus a hairline highlight border.
  static BoxDecoration insetDecoration({
    double radius = controlRadius,
    EdgeInsetsGeometry? padding,
  }) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: AppColors.neumorphHighlight.withValues(alpha: 0.7),
        width: 1,
      ),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          const Color(0xFFDEE7F2),
          AppColors.background,
        ],
      ),
      boxShadow: <BoxShadow>[
        BoxShadow(
          color: AppColors.neumorphShadow.withValues(alpha: 0.22),
          offset: const Offset(2, 2),
          blurRadius: 4,
        ),
      ],
    );
  }

  static ThemeData get light {
    const ColorScheme scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primaryTeal,
      onPrimary: Colors.white,
      secondary: AppColors.accentAmber,
      onSecondary: AppColors.ink,
      error: Color(0xFFD6455D),
      onError: Colors.white,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
    );

    final TextTheme textTheme = const TextTheme(
      displayLarge: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w800,
        color: AppColors.ink,
        letterSpacing: -0.6,
        height: 1.15,
      ),
      displayMedium: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w800,
        color: AppColors.ink,
        letterSpacing: -0.5,
        height: 1.2,
      ),
      displaySmall: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: AppColors.ink,
        letterSpacing: -0.4,
        height: 1.2,
      ),
      headlineMedium: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
        letterSpacing: -0.3,
      ),
      titleLarge: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
      titleMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      bodyLarge: TextStyle(fontSize: 14, height: 1.45, color: AppColors.ink),
      bodyMedium: TextStyle(fontSize: 13, height: 1.45, color: AppColors.ink),
      bodySmall: TextStyle(fontSize: 12, height: 1.4, color: AppColors.mute),
      labelLarge: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: AppColors.mute,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      dividerColor: AppColors.line,
      iconTheme: const IconThemeData(color: AppColors.mute, size: 20),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(99),
        ),
        insetPadding: const EdgeInsets.fromLTRB(24, 0, 24, 96),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        modalBarrierColor: Color(0x660B2B2E),
        showDragHandle: false,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        headerBackgroundColor: AppColors.primaryTeal,
        headerForegroundColor: Colors.white,
      ),
    );
  }
}
