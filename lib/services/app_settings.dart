import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
