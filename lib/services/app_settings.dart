import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';


class SessionWallpaperOption {
  final String id;
  final String label;
  final List<Color> gradient;
  final bool isDark;

  const  SessionWallpaperOption ({
    required this.id,
    required this.label,
    required this.gradient,
    this.isDark = false,
});
}
const List<SessionWallpaperOption> kSessionWallpapers = [
  SessionWallpaperOption(
      id: 'calm_indigo',
      label: 'Calm Indigo',
      gradient: [Color(0xFFEEF2FF), Color(0xFFF8FAFC)],
  ),

  SessionWallpaperOption(
      id: 'sage_breeze',
      label: 'Sage Breeze',
      gradient: [Color(0xFFECFDF5), Color(0xFFF0FDF4)],
  ),

  SessionWallpaperOption(
      id: 'warm_sand',
      label: 'Warm Sand',
      gradient: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
  ),

  SessionWallpaperOption(
      id: 'lavender_mist',
      label: 'Lavender Mist',
      gradient: [Color(0xFFF5F3FF), Color(0xFFFAF5FF)],
  ),

  SessionWallpaperOption(
      id: 'twilight',
      label: 'Twilight Slate',
      gradient: [Color(0xFF1E293B), Color(0xFF0F172A)],
      isDark: true,
  ),
];

class AppSettings extends ChangeNotifier {
  static const String _keyThemeMode = 'anoncare_theme_mode';
  static const String _keyTextScale = 'anoncare_text_scale';
  static const String _keyFontFamily = 'anoncare_font_family';
  static const String _keyWallpaperId = 'anoncare_session_wallpaper_id';

  static const double minTextScale = 0.85;
  static const double maxTextScale = 1.35;
  static const String defaultWallpaperId = 'calm_indigo';

  SharedPreferences? _prefs;

  ThemeMode _themeMode = ThemeMode.light;
  double _textScale = 1.0;
  String _fontFamily = 'system';
  String _sessionWallpaperId = defaultWallpaperId;

  ThemeMode get themeMode => _themeMode;
  double get textScale => _textScale;
  String get fontFamily => _fontFamily;
  String get sessionWallpaperId => _sessionWallpaperId;

  SessionWallpaperOption get activeWallpaper => kSessionWallpapers.firstWhere(
      (w) => w.id == _sessionWallpaperId,
    orElse: () => kSessionWallpapers.first,
  );

  Future<void> load() async {
    _prefs ??= await SharedPreferences.getInstance();
    final prefs = _prefs!;

    final savedTheme = prefs.getString(_keyThemeMode);
    _themeMode = _parseThemeMode(savedTheme);

    final savedScale = prefs.getDouble(_keyTextScale) ?? 1.0;
    _textScale = savedScale.clamp(minTextScale, maxTextScale);

    final savedFont = prefs.getString(_keyFontFamily) ?? 'System';
    _fontFamily = savedFont.isEmpty ? 'System' : savedFont;

    final savedWallpaper =
        prefs.getString(_keyWallpaperId) ?? defaultWallpaperId;
    _sessionWallpaperId = kSessionWallpapers.any((w) => w.id == savedWallpaper)
        ? savedWallpaper
        : defaultWallpaperId;
    notifyListeners();
  }
  Future<void> setThemeMode(ThemeMode mode) async {
    if(_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    await _persistString(_keyThemeMode, mode.name);
  }
  Future<void> setTextScale(double scale) async {
    final clamped = scale.clamp(minTextScale, maxTextScale);
    if((_textScale - clamped).abs() < 0.001) return;
    _textScale = clamped;
    notifyListeners();
    await _persistDouble(_keyTextScale, clamped);

  }
  Future<void> setFontFamily(String font) async {
    final normalized = font.trim().isEmpty ? 'System' : font.trim();
    if(_fontFamily == normalized) return;
    _fontFamily = normalized;
    notifyListeners();
    await _persistString(_keyFontFamily, normalized);
  }
  Future<void> setSessionWallpaper(String id) async {
    final validId =
        kSessionWallpapers.any((w) => w.id == id) ? id : defaultWallpaperId;
    if (_sessionWallpaperId == validId) return;
    _sessionWallpaperId = validId;
    notifyListeners();
    await _persistString(_keyWallpaperId, validId);
  }

  Future<void> resetToDefaults() async {
    _themeMode = ThemeMode.light;
    _textScale = 1.0;
    _fontFamily = 'System';
    _sessionWallpaperId = defaultWallpaperId;
    notifyListeners();

    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await Future.wait([
      prefs.remove(_keyThemeMode),
      prefs.remove(_keyTextScale),
      prefs.remove(_keyFontFamily),
      prefs.remove(_keyWallpaperId),
    ]);
  }

  ThemeMode _parseThemeMode(String? value) {
    switch (value) {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      case 'light':
      default:
        return ThemeMode.light;
    }
  }

  Future<void> _persistString(String key, String value) async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  Future<void> _persistDouble(String key, double value) async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setDouble(key, value);
  }
}
