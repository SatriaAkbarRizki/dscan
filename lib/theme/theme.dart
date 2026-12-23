import 'package:flutter/material.dart';

class MyTheme {
  static ThemeData get light => _build(_lightScheme);
  static ThemeData get dark => _build(_darkScheme);

  static ColorScheme get _lightScheme =>
      ColorScheme.light(
        primary: const Color(0xFF458CC8),
        onPrimary: Colors.white,
        secondary: const Color(0xFF3B6379),
        onSecondary: Colors.white,
        tertiary: const Color(0xFF855300),
        onTertiary: Colors.white,
        error: const Color(0xFFBA1A1A),
        onError: Colors.white,
        surface: const Color(0xFFF5FAFF),
        onSurface: const Color(0xFF171C20),
        onSurfaceVariant: const Color(0xFF3E484F),
        outline: const Color(0xFF6E7980),
        outlineVariant: const Color(0xFFBDC8D1),
      ).copyWith(
        primaryContainer: const Color(0xFF38BDF8),
        onPrimaryContainer: const Color(0xFF004965),
        secondaryContainer: const Color(0xFFBDE5FF),
        onSecondaryContainer: const Color(0xFF40677E),
        errorContainer: const Color(0xFFFFDAD6),
        onErrorContainer: const Color(0xFF93000A),
        surfaceContainerLowest: const Color(0xFFFFFFFF),
        surfaceContainerLow: const Color(0xFFEFF4F9),
        surfaceContainer: const Color(0xFFEAEEF3),
        surfaceContainerHigh: const Color(0xFFE4E9EE),
        surfaceContainerHighest: const Color(0xFFDEE3E8),
        surfaceTint: Colors.transparent,
      );

  static ColorScheme get _darkScheme =>
      ColorScheme.dark(
        primary: const Color(0xFF458CC8),
        onPrimary: const Color(0xFF00354A),
        secondary: const Color(0xFFA4CCE6),
        onSecondary: const Color(0xFF023449),
        tertiary: const Color(0xFFFFC176),
        onTertiary: const Color(0xFF472A00),
        error: const Color(0xFFFFB4AB),
        onError: const Color(0xFF690005),
        surface: const Color(0xFF000000),
        onSurface: const Color(0xFFEDEDED),
        onSurfaceVariant: const Color(0xFFC7C7C7),
        outline: const Color(0xFF9A9A9A),
        outlineVariant: const Color(0xFF5A5A5A),
      ).copyWith(
        primaryContainer: const Color(0xFF38BDF8),
        onPrimaryContainer: const Color(0xFF004965),
        secondaryContainer: const Color(0xFF214B61),
        onSecondaryContainer: const Color(0xFF92BAD4),
        errorContainer: const Color(0xFF93000A),
        onErrorContainer: const Color(0xFFFFDAD6),
        surfaceContainerLowest: const Color(0xFF2B2B2B),
        surfaceContainerLow: const Color(0xFF333333),
        surfaceContainer: const Color(0xFF333333),
        surfaceContainerHigh: const Color(0xFF3D3D3D),
        surfaceContainerHighest: const Color(0xFF474747),
        surfaceTint: Colors.transparent,
      );

  static ThemeData _build(ColorScheme scheme) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      primaryColor: scheme.primary,
      fontFamily: 'Poppins',
    );

    final textTheme = base.textTheme
        .apply(
          fontFamily: 'Poppins',
          bodyColor: scheme.onSurface,
          displayColor: scheme.onSurface,
        )
        .copyWith(
          displayLarge: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 28,
            height: 1.21,
            letterSpacing: -0.25,
            fontWeight: FontWeight.w700,
          ),
          displayMedium: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 36,
            height: 1.17,
            letterSpacing: -0.5,
            fontWeight: FontWeight.w700,
          ),
          headlineLarge: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 24,
            height: 1.25,
            letterSpacing: -0.2,
            fontWeight: FontWeight.w600,
          ),
          headlineMedium: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 20,
            height: 1.3,
            letterSpacing: -0.1,
            fontWeight: FontWeight.w600,
          ),
          titleLarge: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 20,
            height: 1.3,
            fontWeight: FontWeight.w600,
          ),
          titleMedium: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 16,
            height: 1.375,
            fontWeight: FontWeight.w600,
          ),
          titleSmall: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 14,
            height: 1.4,
            fontWeight: FontWeight.w600,
          ),
          bodyLarge: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 16,
            height: 1.5,
            fontWeight: FontWeight.w400,
          ),
          bodyMedium: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 14,
            height: 1.43,
            fontWeight: FontWeight.w400,
          ),
          bodySmall: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            height: 1.5,
            fontWeight: FontWeight.w400,
          ),
          labelLarge: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 14,
            height: 1.43,
            letterSpacing: 0.1,
            fontWeight: FontWeight.w600,
          ),
          labelMedium: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            height: 1.33,
            letterSpacing: 0.2,
            fontWeight: FontWeight.w500,
          ),
          labelSmall: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 10,
            height: 1.4,
            letterSpacing: 0.3,
            fontWeight: FontWeight.w500,
          ),
        )
        .apply(
          fontFamily: 'Poppins',
          bodyColor: scheme.onSurface,
          displayColor: scheme.onSurface,
        );

    return base.copyWith(
      textTheme: textTheme,
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return scheme.onPrimary;
          }
          return scheme.onSurfaceVariant;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return scheme.primary;
          }
          return scheme.surfaceContainerHigh;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return scheme.outlineVariant;
        }),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll(scheme.primary),
          overlayColor: WidgetStatePropertyAll(
            scheme.primary.withValues(alpha: 0.08),
          ),
          textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
