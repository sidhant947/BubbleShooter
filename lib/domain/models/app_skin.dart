import 'package:flutter/material.dart';

class AppSkin {
  const AppSkin({
    required this.id,
    required this.name,
    required this.description,
    required this.previewColor,
    required this.bgGradient,
    required this.primaryColor,
    required this.accentColor,
    required this.surfaceColor,
    required this.headingColor,
    required this.subtextColor,
    required this.scaffoldBg,
    required this.glowColor,
  });

  final String id;
  final String name;
  final String description;
  final Color previewColor;
  final List<Color> bgGradient;
  final Color primaryColor;
  final Color accentColor;
  final Color surfaceColor;
  final Color headingColor;
  final Color subtextColor;
  final Color scaffoldBg;
  final Color glowColor;

  static const AppSkin classicArcade = AppSkin(
    id: 'classic_arcade',
    name: 'Classic Arcade',
    description: 'Deep graphite dark mode with crisp mint-teal highlights',
    previewColor: Color(0xFF2DD4BF),
    bgGradient: [
      Color(0xFF111C1B),
      Color(0xFF0A0F0F),
      Color(0xFF040606),
    ],
    primaryColor: Color(0xFF2DD4BF),
    accentColor: Color(0xFF14B8A6),
    surfaceColor: Color(0xFF141D1C),
    headingColor: Color(0xFFF4F7F7),
    subtextColor: Color(0xFF94A3A3),
    scaffoldBg: Color(0xFF0A0F0F),
    glowColor: Color(0xFF2DD4BF),
  );

  static const AppSkin midnightOled = AppSkin(
    id: 'midnight_oled',
    name: 'Midnight OLED',
    description: 'Pure obsidian dark mode with subtle slate borders and icy highlights',
    previewColor: Color(0xFF94A3B8),
    bgGradient: [
      Color(0xFF18181B),
      Color(0xFF09090B),
      Color(0xFF000000),
    ],
    primaryColor: Color(0xFFE2E8F0),
    accentColor: Color(0xFF64748B),
    surfaceColor: Color(0xFF18181B),
    headingColor: Color(0xFFFAFAFA),
    subtextColor: Color(0xFFA1A1AA),
    scaffoldBg: Color(0xFF09090B),
    glowColor: Color(0xFF94A3B8),
  );

  static const AppSkin synthwaveSunset = AppSkin(
    id: 'synthwave_sunset',
    name: 'Synthwave Sunset',
    description: 'Obsidian plum canvas with vibrant rose-pink and violet accents',
    previewColor: Color(0xFFF472B6),
    bgGradient: [
      Color(0xFF1A1025),
      Color(0xFF0D0812),
      Color(0xFF050308),
    ],
    primaryColor: Color(0xFFF472B6),
    accentColor: Color(0xFFC084FC),
    surfaceColor: Color(0xFF17121E),
    headingColor: Color(0xFFFAF5FF),
    subtextColor: Color(0xFFA89BB5),
    scaffoldBg: Color(0xFF0D0812),
    glowColor: Color(0xFFF472B6),
  );

  static const AppSkin deepOcean = AppSkin(
    id: 'deep_ocean',
    name: 'Deep Ocean',
    description: 'Abyssal ink-navy depths with luminous sky-blue accents',
    previewColor: Color(0xFF38BDF8),
    bgGradient: [
      Color(0xFF0E1A2B),
      Color(0xFF080D16),
      Color(0xFF03060A),
    ],
    primaryColor: Color(0xFF38BDF8),
    accentColor: Color(0xFF0EA5E9),
    surfaceColor: Color(0xFF121822),
    headingColor: Color(0xFFF0F9FF),
    subtextColor: Color(0xFF94A3B8),
    scaffoldBg: Color(0xFF080D16),
    glowColor: Color(0xFF38BDF8),
  );

  static const AppSkin cyberTokyo = AppSkin(
    id: 'cyber_tokyo',
    name: 'Cyber Tokyo',
    description: 'Carbon night slate with sharp electric cyan highlights',
    previewColor: Color(0xFF22D3EE),
    bgGradient: [
      Color(0xFF101A24),
      Color(0xFF090D14),
      Color(0xFF030508),
    ],
    primaryColor: Color(0xFF22D3EE),
    accentColor: Color(0xFF06B6D4),
    surfaceColor: Color(0xFF141923),
    headingColor: Color(0xFFF1F5F9),
    subtextColor: Color(0xFF94A3B8),
    scaffoldBg: Color(0xFF090D14),
    glowColor: Color(0xFF22D3EE),
  );

  static const AppSkin amberForge = AppSkin(
    id: 'amber_forge',
    name: 'Amber Forge',
    description: 'Smoked volcanic charcoal with warm molten gold accents',
    previewColor: Color(0xFFFBBF24),
    bgGradient: [
      Color(0xFF1C1510),
      Color(0xFF0E0B09),
      Color(0xFF050403),
    ],
    primaryColor: Color(0xFFFBBF24),
    accentColor: Color(0xFFF59E0B),
    surfaceColor: Color(0xFF1A1614),
    headingColor: Color(0xFFFAF7F2),
    subtextColor: Color(0xFFA89F96),
    scaffoldBg: Color(0xFF0E0B09),
    glowColor: Color(0xFFFBBF24),
  );

  static const AppSkin emeraldZen = AppSkin(
    id: 'emerald_zen',
    name: 'Emerald Zen',
    description: 'Dark botanical slate with calming mint-emerald accents',
    previewColor: Color(0xFF34D399),
    bgGradient: [
      Color(0xFF0F1C17),
      Color(0xFF080E0C),
      Color(0xFF030605),
    ],
    primaryColor: Color(0xFF34D399),
    accentColor: Color(0xFF10B981),
    surfaceColor: Color(0xFF131B18),
    headingColor: Color(0xFFF2FBF7),
    subtextColor: Color(0xFF8FA89E),
    scaffoldBg: Color(0xFF080E0C),
    glowColor: Color(0xFF34D399),
  );

  static const AppSkin royalAmethyst = AppSkin(
    id: 'royal_amethyst',
    name: 'Royal Amethyst',
    description: 'Velvet obsidian dark mode with soft lavender-violet accents',
    previewColor: Color(0xFFA78BFA),
    bgGradient: [
      Color(0xFF171226),
      Color(0xFF0C0914),
      Color(0xFF040308),
    ],
    primaryColor: Color(0xFFA78BFA),
    accentColor: Color(0xFF8B5CF6),
    surfaceColor: Color(0xFF161320),
    headingColor: Color(0xFFF5F3FF),
    subtextColor: Color(0xFF9E96B3),
    scaffoldBg: Color(0xFF0C0914),
    glowColor: Color(0xFFA78BFA),
  );

  static const List<AppSkin> allSkins = [
    classicArcade,
    midnightOled,
    synthwaveSunset,
    deepOcean,
    cyberTokyo,
    amberForge,
    emeraldZen,
    royalAmethyst,
  ];

  static AppSkin fromId(String? id) {
    return allSkins.firstWhere(
      (skin) => skin.id == id,
      orElse: () => classicArcade,
    );
  }
}
