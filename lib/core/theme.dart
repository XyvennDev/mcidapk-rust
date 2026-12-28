import 'package:material_ui/material_ui.dart';

class AppTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final isDark = b == Brightness.dark;
    final cs = ColorScheme.fromSeed(
      seedColor: const Color(0xFF10D9A0),
      brightness: b,
    ).copyWith(
      surface: isDark ? const Color(0xFF05060D) : const Color(0xFFF7F8FC),
      primary: isDark ? const Color(0xFF2CFFB8) : const Color(0xFF00875F),
      onPrimary: isDark ? const Color(0xFF00150D) : Colors.white,
      secondary: isDark ? const Color(0xFF9B6CFF) : const Color(0xFF6B3FE0),
      tertiaryContainer: isDark ? const Color(0xFF2A2260) : const Color(0xFFE4DFFF),
    );
    final card = isDark ? const Color(0xFF10121F) : Colors.white;
    final pill = RoundedRectangleBorder(borderRadius: BorderRadius.circular(18));
    OutlineInputBorder input(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: c, width: 1.4),
        );
    return ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      scaffoldBackgroundColor: cs.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: cs.surface,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.6,
          color: cs.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.3)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        border: input(Colors.transparent),
        enabledBorder: input(cs.outlineVariant.withValues(alpha: 0.3)),
        focusedBorder: input(cs.primary),
      ),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: pill)),
      outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(shape: pill)),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.35)),
        selectedColor: cs.primaryContainer,
        showCheckmark: false,
      ),
      tabBarTheme: TabBarThemeData(
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(color: cs.surface, borderRadius: BorderRadius.circular(16)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, shape: pill),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: cs.surface, showDragHandle: false),
    );
  }
}
