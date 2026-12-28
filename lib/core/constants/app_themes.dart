import 'package:flutter/material.dart';

class KidThemeData {
  final String id;
  final String nameSk;
  final String nameEn;
  final String emoji;
  final int costPoints;
  final Color primaryColor;
  final Color secondaryColor;
  final Gradient bgGradient;
  final Color cardBg;
  final Color textColor;
  final Color textLightColor;
  final String streakTheme;

  const KidThemeData({
    required this.id,
    required this.nameSk,
    required this.nameEn,
    required this.emoji,
    required this.costPoints,
    required this.primaryColor,
    required this.secondaryColor,
    required this.bgGradient,
    required this.cardBg,
    required this.textColor,
    required this.textLightColor,
    required this.streakTheme,
  });
}

class AppThemes {
  static const KidThemeData defaultTheme = KidThemeData(
    id: 'default',
    nameSk: 'Klasická',
    nameEn: 'Default',
    emoji: '🎈',
    costPoints: 0,
    primaryColor: Color(0xFFFF8A65),
    secondaryColor: Color(0xFFFFB74D),
    bgGradient: LinearGradient(
      colors: [Color(0xFFF8F9FD), Color(0xFFFFF3E0)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ),
    cardBg: Colors.white,
    textColor: Color(0xFF2D3142),
    textLightColor: Color(0xFF9094A6),
    streakTheme: 'flame',
  );

  static const List<KidThemeData> availableThemes = [
    defaultTheme,
    KidThemeData(
      id: 'space',
      nameSk: 'Vesmírna Odyssea',
      nameEn: 'Space Odyssey',
      emoji: '🚀',
      costPoints: 50,
      primaryColor: Color(0xFF7C4DFF),
      secondaryColor: Color(0xFF00E5FF),
      bgGradient: LinearGradient(
        colors: [Color(0xFF0D1B2A), Color(0xFF1B263B), Color(0xFF415A77)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      cardBg: Color(0xFF1E293B),
      textColor: Colors.white,
      textLightColor: Color(0xFF94A3B8),
      streakTheme: 'flame',
    ),
    KidThemeData(
      id: 'minecraft',
      nameSk: 'Pixel World (Minecraft)',
      nameEn: 'Pixel World',
      emoji: '⛏️',
      costPoints: 80,
      primaryColor: Color(0xFF4CAF50),
      secondaryColor: Color(0xFF8BC34A),
      bgGradient: LinearGradient(
        colors: [Color(0xFF1B4332), Color(0xFF2D6A4F), Color(0xFF52B788)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      cardBg: Color(0xFF132A13),
      textColor: Colors.white,
      textLightColor: Color(0xFF95D5B2),
      streakTheme: 'minecraft',
    ),
    KidThemeData(
      id: 'fairytale',
      nameSk: 'Rozprávkový Svet',
      nameEn: 'Fairytale World',
      emoji: '🦄',
      costPoints: 100,
      primaryColor: Color(0xFFEC407A),
      secondaryColor: Color(0xFFAB47BC),
      bgGradient: LinearGradient(
        colors: [Color(0xFFFFF0F5), Color(0xFFF3E5F5), Color(0xFFE1BEE7)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      cardBg: Colors.white,
      textColor: Color(0xFF4A148C),
      textLightColor: Color(0xFF8E24AA),
      streakTheme: 'stitch',
    ),
    KidThemeData(
      id: 'dragon',
      nameSk: 'Dračia Ríša',
      nameEn: 'Dragon Realm',
      emoji: '🐉',
      costPoints: 120,
      primaryColor: Color(0xFFFF3D00),
      secondaryColor: Color(0xFFFF9100),
      bgGradient: LinearGradient(
        colors: [Color(0xFF210C06), Color(0xFF3E1A0F), Color(0xFF6B2D19)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      cardBg: Color(0xFF2B130B),
      textColor: Colors.white,
      textLightColor: Color(0xFFFFB74D),
      streakTheme: 'dragon',
    ),
    KidThemeData(
      id: 'superhero',
      nameSk: 'Superhrdina',
      nameEn: 'Superhero',
      emoji: '⚡',
      costPoints: 150,
      primaryColor: Color(0xFFFFD600),
      secondaryColor: Color(0xFF2979FF),
      bgGradient: LinearGradient(
        colors: [Color(0xFF0A192F), Color(0xFF1E3A8A), Color(0xFF3B82F6)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      cardBg: Color(0xFF112240),
      textColor: Colors.white,
      textLightColor: Color(0xFF93C5FD),
      streakTheme: 'lightning',
    ),
  ];

  static KidThemeData getThemeById(String? id) {
    if (id == null || id.isEmpty) return defaultTheme;
    return availableThemes.firstWhere(
      (theme) => theme.id == id,
      orElse: () => defaultTheme,
    );
  }
}
