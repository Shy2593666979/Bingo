import 'package:flutter/material.dart';

/// Cozy warm cream & terracotta editorial palette matching Concept 1.
abstract final class HomePalette {
  static const canvas = Color(0xFFF5EDE3);
  static const recentSurface = Color(0xFFFCF7F0);
  static const navBackground = Color(0xFFF5EDE3);
  static const navTopLine = Color(0xFFEAE0D5);
  static const ink = Color(0xFF1E1C1A);
  static const muted = Color(0xFF887E76);
  static const accent = Color(0xFFD96141);
  static const accentDeep = Color(0xFFD05535);
  static const accentSoft = Color(0xFFFAE6DC);
  static const action = Color(0xFF1E1C1A);
  static const heroInk = Color(0xFF1E1C1A);
  static const heroSubInk = Color(0xFF6A5C52);
  static const heroTop = Color(0xFFFDE5DA);
  static const heroMiddle = Color(0xFFFBD3C0);
  static const heroBottom = Color(0xFFF6C4AB);
  static const heroBorder = Color(0xFFF5DFD3);
  static const pillIdle = Color(0xFFEDE2D6);
  static const pillBorder = Color(0xFFE4D8CB);
  static const divider = Color(0xFFF0E7DC);
  static const partyStart = Color(0xFFFDE6D9);
  static const partyEnd = Color(0xFFF8CAB4);
  static const communityStart = Color(0xFFFDF2D7);
  static const communityEnd = Color(0xFFF8DFAF);
  static const createSurface = Color(0xFFFAF6F0);
  static const communitySurface = Color(0xFFFDF2DC);
  static const entryBorder = Color(0xFFEEE4D8);
  static const entryIcon = Color(0xFFD96141);
  static const navMuted = Color(0xFF989088);
  static const navInk = Color(0xFF211E1C);

  /// Lush airbrushed cloud tints sampled from Concept 1; index 0 is signature peach.
  static const heroTints = <(Color left, Color right, Color mid)>[
    (Color(0xFFFDE5DA), Color(0xFFF5C1A7), Color(0xFFFBD3C0)), // Concept 1 peach
    (Color(0xFFFDF0D8), Color(0xFFF4CF9A), Color(0xFFFAE0B8)), // Warm honey
    (Color(0xFFFBE6E0), Color(0xFFEEC2B3), Color(0xFFF5D4C9)), // Soft rosewood
    (Color(0xFFEBF2E6), Color(0xFFD3E4CC), Color(0xFFDFEBDA)), // Warm sage
    (Color(0xFFF1EBF8), Color(0xFFDDD0EE), Color(0xFFE7DEF3)), // Soft lilac
  ];

  static (Color left, Color right, Color mid) tintForIndex(int index) =>
      heroTints[index % heroTints.length];
}
