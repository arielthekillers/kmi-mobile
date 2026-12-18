import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppThemePreset {
  final String id;
  final String name;
  final Color seedColor;
  final Color accentColor;
  final Color darkHeaderStart;
  final Color darkHeaderEnd;

  const AppThemePreset({
    required this.id,
    required this.name,
    required this.seedColor,
    required this.accentColor,
    required this.darkHeaderStart,
    required this.darkHeaderEnd,
  });

  Color headerStart(bool isDark) => isDark ? darkHeaderStart : seedColor;

  Color headerEnd(bool isDark) => isDark
      ? darkHeaderEnd
      : (Color.lerp(seedColor, Colors.black, 0.20) ?? seedColor);
}

class ThemeController extends ChangeNotifier {
  static const List<AppThemePreset> presets = [
    AppThemePreset(
      id: 'emerald',
      name: 'Emerald Darussalam',
      seedColor: Color(0xFF059669),
      accentColor: Color(0xFF10B981),
      darkHeaderStart: Color(0xFF065F46),
      darkHeaderEnd: Color(0xFF022C22),
    ),
    AppThemePreset(
      id: 'indigo',
      name: 'Indigo Akademik',
      seedColor: Color(0xFF4F46E5),
      accentColor: Color(0xFF6366F1),
      darkHeaderStart: Color(0xFF3730A3),
      darkHeaderEnd: Color(0xFF1E1B4B),
    ),
    AppThemePreset(
      id: 'teal',
      name: 'Teal Samudra',
      seedColor: Color(0xFF0D9488),
      accentColor: Color(0xFF14B8A6),
      darkHeaderStart: Color(0xFF115E59),
      darkHeaderEnd: Color(0xFF042F2E),
    ),
    AppThemePreset(
      id: 'amber',
      name: 'Amber Senja',
      seedColor: Color(0xFFD97706),
      accentColor: Color(0xFFF59E0B),
      darkHeaderStart: Color(0xFF92400E),
      darkHeaderEnd: Color(0xFF451A03),
    ),
  ];

  String _presetId = 'emerald';
  ThemeMode _themeMode = ThemeMode.system;

  String get presetId => _presetId;
  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;

  AppThemePreset get currentPreset =>
      presets.firstWhere((p) => p.id == _presetId, orElse: () => presets.first);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _presetId = prefs.getString('theme_preset') ?? 'emerald';
    final savedMode = prefs.getString('theme_mode');
    if (savedMode == 'dark') {
      _themeMode = ThemeMode.dark;
    } else if (savedMode == 'light') {
      _themeMode = ThemeMode.light;
    } else {
      _themeMode = ThemeMode.system;
    }
    notifyListeners();
  }

  Future<void> setPreset(String id) async {
    _presetId = id;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_preset', id);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    final val = switch (mode) {
      ThemeMode.dark => 'dark',
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
    };
    await prefs.setString('theme_mode', val);
  }

  Future<void> toggleDark(bool dark) =>
      setThemeMode(dark ? ThemeMode.dark : ThemeMode.light);

  ThemeData buildTheme(Brightness brightness) {
    final preset = currentPreset;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: preset.seedColor,
      brightness: brightness,
    );
    final isLight = brightness == Brightness.light;
    final baseTheme = isLight ? ThemeData.light() : ThemeData.dark();
    final fontFamily = GoogleFonts.inter().fontFamily;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: fontFamily,
      textTheme: baseTheme.textTheme.apply(fontFamily: fontFamily).copyWith(
            headlineSmall: baseTheme.textTheme.headlineSmall?.copyWith(
              fontFamily: fontFamily,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
            titleMedium: baseTheme.textTheme.titleMedium?.copyWith(
              fontFamily: fontFamily,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
            titleSmall: baseTheme.textTheme.titleSmall?.copyWith(
              fontFamily: fontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
            bodyMedium: baseTheme.textTheme.bodyMedium?.copyWith(
              fontFamily: fontFamily,
              fontSize: 14,
              height: 1.45,
            ),
            bodySmall: baseTheme.textTheme.bodySmall?.copyWith(
              fontFamily: fontFamily,
              fontSize: 13,
              height: 1.4,
            ),
          ),
      scaffoldBackgroundColor:
          isLight ? const Color(0xFFF6F8FA) : const Color(0xFF0D1117),
      cardTheme: CardThemeData(
        elevation: 0,
        color: isLight ? Colors.white : const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isLight
                ? Colors.grey.shade200
                : Colors.white.withValues(alpha: 0.08),
          ),
        ),
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: isLight ? const Color(0xFF0F172A) : Colors.white,
        titleTextStyle: baseTheme.textTheme.titleLarge?.copyWith(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w800,
          fontSize: 20,
          letterSpacing: -0.3,
          color: isLight ? const Color(0xFF0F172A) : Colors.white,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 2,
        backgroundColor:
            isLight ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: isLight ? Colors.white : const Color(0xFF0F172A),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        insetPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        backgroundColor: isLight ? Colors.white : const Color(0xFF1E293B),
        indicatorColor: colorScheme.primary.withValues(alpha: 0.14),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return baseTheme.textTheme.labelMedium?.copyWith(
            fontFamily: fontFamily,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? colorScheme.primary
                : (isLight ? Colors.grey.shade600 : Colors.grey.shade400),
          );
        }),
      ),
    );
  }
}
