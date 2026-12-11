import 'package:material_ui/material_ui.dart';

/// Paleta de marca Romie.
abstract final class RomieColors {
  static const primary = Color(0xFF6C4CF1); // violeta Romie
  static const accent = Color(0xFFFF7A59); // coral (acciones "Me interesa")
  static const match = Color(0xFF19C39C); // menta (compatibilidad alta)
  static const warning = Color(0xFFFFB020); // compatibilidad media
  static const ink = Color(0xFF1C1B29);
  static const surfaceSoft = Color(0xFFF6F4FF);
}

abstract final class RomieTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: RomieColors.primary,
      primary: RomieColors.primary,
      secondary: RomieColors.accent,
      tertiary: RomieColors.match,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.white,
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.white,
        foregroundColor: RomieColors.ink,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: RomieColors.ink,
          fontSize: 24,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: RomieColors.primary.withValues(alpha: 0.12),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: const ChipThemeData(
        backgroundColor: RomieColors.surfaceSoft,
        side: BorderSide.none,
        shape: StadiumBorder(),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: RomieColors.surfaceSoft,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
