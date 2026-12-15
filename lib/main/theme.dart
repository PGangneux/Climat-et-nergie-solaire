import 'package:flutter/material.dart';

/// Palette et thème Material 3 d'ÉcoClimat.
class ClimatEnergieTheme {
  ClimatEnergieTheme._();

  static const Color primary = Color(0xFF0F5238);
  static const Color primaryContainer = Color(0xFF2D6A4F);
  static const Color secondary = Color(0xFF4C6357);
  static const Color secondaryContainer = Color(0xFFCFE9D8);
  static const Color tertiary = Color(0xFF713638);
  static const Color tertiaryContainer = Color(0xFF8D4D4E);
  static const Color surface = Color(0xFFF8FAF6);
  static const Color surfaceContainer = Color(0xFFECEEEA);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color outline = Color(0xFF707973);
  static const Color outlineVariant = Color(0xFFD2D7D2);
  static const Color error = Color(0xFFBA1A1A);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color coolAnomaly = Color(0xFF468366);
  static const Color inversePrimary = Color(0xFF95D4B3);
  static const Color inverseSurface = Color(0xFF2E312F);
  static const Color textPrimary = Color(0xFF191C1A);

  static const ClimatEnergieColors defaultColors = ClimatEnergieColors(
    coolAnomaly: coolAnomaly,
    warmAnomaly: tertiaryContainer,
    surfaceContainer: surfaceContainer,
  );

  static const ColorScheme colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: primary,
    onPrimary: Colors.white,
    primaryContainer: primaryContainer,
    onPrimaryContainer: Colors.white,
    secondary: secondary,
    onSecondary: Colors.white,
    secondaryContainer: secondaryContainer,
    onSecondaryContainer: primary,
    tertiary: tertiary,
    onTertiary: Colors.white,
    tertiaryContainer: tertiaryContainer,
    onTertiaryContainer: Colors.white,
    error: error,
    onError: Colors.white,
    errorContainer: errorContainer,
    onErrorContainer: Color(0xFF410002),
    surface: surface,
    onSurface: textPrimary,
    surfaceContainerLowest: surfaceCard,
    surfaceContainer: surfaceContainer,
    surfaceContainerHighest: surfaceContainer,
    onSurfaceVariant: secondary,
    outline: outline,
    outlineVariant: outlineVariant,
    inversePrimary: inversePrimary,
    inverseSurface: inverseSurface,
    onInverseSurface: surface,
  );

  static ThemeData get themeData {
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surface,
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        foregroundColor: textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: secondaryContainer,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? primary : secondary,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? primary : secondary,
          );
        }),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w700,
          color: textPrimary,
          letterSpacing: -0.5,
        ),
        titleLarge: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: textPrimary,
          letterSpacing: -0.2,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: textPrimary,
          height: 1.45,
        ),
        bodySmall: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w400,
          color: secondary,
          height: 1.4,
        ),
        labelMedium: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: secondary,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: secondaryContainer,
          foregroundColor: primary,
          elevation: 0,
          shape: const StadiumBorder(),
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: outlineVariant, width: 1),
        ),
      ),
      extensions: const [defaultColors],
    );
  }
}

/// Couleurs sémantiques supplémentaires propres à ÉcoClimat.
class ClimatEnergieColors extends ThemeExtension<ClimatEnergieColors> {
  final Color coolAnomaly;
  final Color warmAnomaly;
  final Color surfaceContainer;

  const ClimatEnergieColors({
    required this.coolAnomaly,
    required this.warmAnomaly,
    required this.surfaceContainer,
  });

  @override
  ClimatEnergieColors copyWith({
    Color? coolAnomaly,
    Color? warmAnomaly,
    Color? surfaceContainer,
  }) {
    return ClimatEnergieColors(
      coolAnomaly: coolAnomaly ?? this.coolAnomaly,
      warmAnomaly: warmAnomaly ?? this.warmAnomaly,
      surfaceContainer: surfaceContainer ?? this.surfaceContainer,
    );
  }

  @override
  ClimatEnergieColors lerp(ThemeExtension<ClimatEnergieColors>? other, double t) {
    if (other is! ClimatEnergieColors) return this;
    return ClimatEnergieColors(
      coolAnomaly: Color.lerp(coolAnomaly, other.coolAnomaly, t)!,
      warmAnomaly: Color.lerp(warmAnomaly, other.warmAnomaly, t)!,
      surfaceContainer:
          Color.lerp(surfaceContainer, other.surfaceContainer, t)!,
    );
  }
}
