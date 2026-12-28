import 'package:flutter/material.dart';

class AppColors {
  // Brand Colors
  static const Color parentPrimary = Color(0xFF6C63FF); // Modern Indigo
  static const Color childPrimary = Color(0xFFFF8A65);  // Vibrant Coral/Orange for kids
  
  static const Color background = Color(0xFFF8F9FD);
  static const Color cardBg = Colors.white;
  static const Color textDark = Color(0xFF2D3142);
  static const Color textLight = Color(0xFF9094A6);
  
  // Status Colors
  static const Color pending = Color(0xFFFFB74D);   // Warm Yellow
  static const Color completed = Color(0xFF4DB6AC); // Mint Green
  static const Color approved = Color(0xFF81C784);  // Fresh Green
  
  // Kids Theme Accents
  static const Color kidsBlue = Color(0xFF4FC3F7);
  static const Color kidsPurple = Color(0xFFB39DDB);
  static const Color kidsPink = Color(0xFFF48FB1);
  static const Color kidsYellow = Color(0xFFFFF176);

  // Gradients
  static const Gradient parentGradient = LinearGradient(
    colors: [Color(0xFF6C63FF), Color(0xFF8F85FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const Gradient childGradient = LinearGradient(
    colors: [Color(0xFFFF8A65), Color(0xFFFFAB91)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const Gradient successGradient = LinearGradient(
    colors: [Color(0xFF4DB6AC), Color(0xFF81C784)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Profile Theme Palettes
  static const List<Map<String, dynamic>> themePalettes = [
    {
      'name': 'Emerald',
      'gradient': [Color(0xFF059669), Color(0xFF047857)],
      'swatchColor': Color(0xFF10B981),
    },
    {
      'name': 'Purple',
      'gradient': [Color(0xFF7E22CE), Color(0xFF6B21A8)],
      'swatchColor': Color(0xFFA855F7),
    },
    {
      'name': 'Amber',
      'gradient': [Color(0xFFD97706), Color(0xFFB45309)],
      'swatchColor': Color(0xFBF59E0B),
    },
    {
      'name': 'Cyan',
      'gradient': [Color(0xFF0284C7), Color(0xFF0369A1)],
      'swatchColor': Color(0xFF06B6D4),
    },
    {
      'name': 'Violet',
      'gradient': [Color(0xFFC026D3), Color(0xFFA21CAF)],
      'swatchColor': Color(0xFFEC4899),
    },
    {
      'name': 'Blue',
      'gradient': [Color(0xFF2563EB), Color(0xFF1D4ED8)],
      'swatchColor': Color(0xFF3B82F6),
    },
  ];

  static int getDefaultThemeIndexForName(String? displayName, String? avatarUrl) {
    final lower = "${displayName ?? ''} ${avatarUrl ?? ''}".toLowerCase();
    if (lower.contains('stefan')) return 5;
    if (lower.contains('mirka')) return 0;
    if (lower.contains('lili')) return 1;
    if (lower.contains('julka')) return 3;
    if (lower.contains('olivia')) return 4;
    return 5; // Default Blue
  }

  static Gradient getThemeGradientByIndex(int? themeIndex, {String? displayName, String? avatarUrl}) {
    final idx = themeIndex ?? getDefaultThemeIndexForName(displayName, avatarUrl);
    final validIdx = (idx >= 0 && idx < themePalettes.length) ? idx : 5;
    final colors = themePalettes[validIdx]['gradient'] as List<Color>;
    return LinearGradient(
      colors: colors,
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  static Color getThemeColorByIndex(int? themeIndex, {String? displayName, String? avatarUrl}) {
    final idx = themeIndex ?? getDefaultThemeIndexForName(displayName, avatarUrl);
    final validIdx = (idx >= 0 && idx < themePalettes.length) ? idx : 5;
    return themePalettes[validIdx]['swatchColor'] as Color;
  }
}
