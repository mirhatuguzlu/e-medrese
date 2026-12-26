import 'package:flutter/material.dart';

/// Uygulamanın renkleri: simgedeki yeşil ve altın, yanında İznik çinisinin
/// firuze, lacivert ve mercanı.
abstract final class Cini {
  /// Simgenin zemini.
  static const yesil = Color(0xFF0B3D2E);

  /// Kandil altını.
  static const altin = Color(0xFFD9A441);

  /// Kandil alevi.
  static const alev = Color(0xFFFFD77A);

  /// Zümrüt; koyu zeminde de seçilir.
  static const zumrut = Color(0xFF1C7A5A);

  /// Firuze.
  static const firuze = Color(0xFF16808A);

  /// Lacivert.
  static const lacivert = Color(0xFF2B4A8B);

  /// Mercan kırmızısı.
  static const mercan = Color(0xFFBF4630);

  /// Erguvan.
  static const erguvan = Color(0xFF8A3F7C);

  /// Zeytin.
  static const zeytin = Color(0xFF5E7A2E);
}

/// Köşe yuvarlaklıkları.
abstract final class AppRadius {
  /// Panel ve kart.
  static const double panel = 22;

  /// Girdi alanı, küçük kutu.
  static const double field = 14;
}

const _light = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF0F5C45),
  onPrimary: Colors.white,
  primaryContainer: Color(0xFFCFE9DC),
  onPrimaryContainer: Color(0xFF06291E),
  secondary: Color(0xFF13707A),
  onSecondary: Colors.white,
  secondaryContainer: Color(0xFFCDE9EC),
  onSecondaryContainer: Color(0xFF05282C),
  tertiary: Color(0xFF875C0C),
  onTertiary: Colors.white,
  tertiaryContainer: Color(0xFFFBE4B0),
  onTertiaryContainer: Color(0xFF3A2600),
  error: Color(0xFFB03A26),
  onError: Colors.white,
  errorContainer: Color(0xFFFADAD3),
  onErrorContainer: Color(0xFF410D04),
  surface: Color(0xFFEFF5F2),
  onSurface: Color(0xFF13241D),
  onSurfaceVariant: Color(0xFF4A5C54),
  surfaceContainerLowest: Colors.white,
  surfaceContainerLow: Colors.white,
  surfaceContainer: Color(0xFFF7FBF9),
  surfaceContainerHigh: Color(0xFFE3ECE7),
  surfaceContainerHighest: Color(0xFFD8E4DE),
  outline: Color(0xFF74877E),
  outlineVariant: Color(0xFFD3DFD9),
);

const _dark = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFF85D6B4),
  onPrimary: Color(0xFF00382A),
  primaryContainer: Color(0xFF14523F),
  onPrimaryContainer: Color(0xFFC9F0DE),
  secondary: Color(0xFF7CCBD3),
  onSecondary: Color(0xFF00363B),
  secondaryContainer: Color(0xFF0F4D54),
  onSecondaryContainer: Color(0xFFCBEDF0),
  tertiary: Color(0xFFEBC06A),
  onTertiary: Color(0xFF402B00),
  tertiaryContainer: Color(0xFF5A3F08),
  onTertiaryContainer: Color(0xFFFFE6B3),
  error: Color(0xFFF2A593),
  onError: Color(0xFF5A1508),
  errorContainer: Color(0xFF7A2716),
  onErrorContainer: Color(0xFFFFDAD2),
  surface: Color(0xFF081A14),
  onSurface: Color(0xFFE3EEE8),
  onSurfaceVariant: Color(0xFFAABDB4),
  surfaceContainerLowest: Color(0xFF05130E),
  surfaceContainerLow: Color(0xFF10291F),
  surfaceContainer: Color(0xFF143025),
  surfaceContainerHigh: Color(0xFF1B3B2E),
  surfaceContainerHighest: Color(0xFF254738),
  outline: Color(0xFF82978D),
  outlineVariant: Color(0xFF28483B),
);

/// Açık ya da koyu tema.
ThemeData appTheme(Brightness brightness) {
  final c = brightness == Brightness.light ? _light : _dark;
  // Bileşen stillerinde boyut açıkça yazılır: temel yazı temasının boyutları
  // ancak yerelleştirmede eklenir.
  final base = ThemeData(colorScheme: c, brightness: brightness);
  final t = base.textTheme;
  TextStyle? heavy(TextStyle? s, [double spacing = -0.3]) =>
      s?.copyWith(fontWeight: FontWeight.w800, letterSpacing: spacing);
  final text = t.copyWith(
    displaySmall: heavy(t.displaySmall, -1),
    headlineLarge: heavy(t.headlineLarge, -0.8),
    headlineMedium: heavy(t.headlineMedium, -0.6),
    headlineSmall: heavy(t.headlineSmall, -0.4),
    titleLarge: heavy(t.titleLarge),
    titleMedium: t.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: -0.1,
    ),
    titleSmall: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
    bodyLarge: t.bodyLarge?.copyWith(height: 1.45, letterSpacing: 0),
    bodyMedium: t.bodyMedium?.copyWith(height: 1.4, letterSpacing: 0),
  );
  final field = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.field),
    borderSide: BorderSide(color: c.outlineVariant),
  );
  const buttonSize = Size(64, 50);
  final buttonText = text.titleSmall?.copyWith(fontSize: 15);
  return base.copyWith(
    textTheme: text,
    scaffoldBackgroundColor: c.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: c.surface,
      foregroundColor: c.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge?.copyWith(
        color: c.onSurface,
        fontSize: 22,
      ),
    ),
    cardTheme: CardThemeData(
      color: c.surfaceContainerLow,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.panel),
        side: BorderSide(color: c.outlineVariant),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: c.primary,
      titleTextStyle: text.titleMedium?.copyWith(
        color: c.onSurface,
        fontSize: 16,
      ),
      subtitleTextStyle: text.bodyMedium?.copyWith(
        color: c.onSurfaceVariant,
        fontSize: 14,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    ),
    dividerTheme: DividerThemeData(color: c.outlineVariant, space: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        shape: const StadiumBorder(),
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        shape: const StadiumBorder(),
        side: BorderSide(color: c.outline),
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(textStyle: buttonText),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surfaceContainerLow,
      border: field,
      enabledBorder: field,
      disabledBorder: field,
      focusedBorder: field.copyWith(
        borderSide: BorderSide(color: c.primary, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: c.surfaceContainerLow,
      selectedColor: c.primaryContainer,
      side: BorderSide(color: c.outlineVariant),
      shape: const StadiumBorder(),
      labelStyle: text.titleSmall?.copyWith(color: c.onSurface, fontSize: 14),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: c.primary,
      foregroundColor: c.onPrimary,
      elevation: 2,
      shape: const StadiumBorder(),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.inverseSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.field),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.panel),
      ),
    ),
  );
}
