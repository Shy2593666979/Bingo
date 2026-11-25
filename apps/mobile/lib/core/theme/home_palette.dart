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
  static const heroTop = Color(0xFFFFF8F2);
  static const heroMiddle = Color(0xFFFCE1D1);
  static const heroBottom = Color(0xFFF5C1A7);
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

  /// Warm-harmonized editorial tints; index 0 is the signature Concept 1 peach.
  static const heroTints = <(Color left, Color right, Color hill)>[
    (Color(0xFFFFF8F2), Color(0xFFF5C2A8), Color(0xFFF3B89B)), // Signature peach
    (Color(0xFFFFFAF0), Color(0xFFF4D6A8), Color(0xFFEEC88E)), // Warm honey
    (Color(0xFFFCF6F4), Color(0xFFEFCEBF), Color(0xFFE8BCA9)), // Soft rosewood
    (Color(0xFFF7FAF3), Color(0xFFDCE8D6), Color(0xFFC9DBBF)), // Warm sage
    (Color(0xFFF9F6FC), Color(0xFFE2D6F1), Color(0xFFD3C3E8)), // Soft lilac
  ];

  static (Color left, Color right, Color hill) tintForIndex(int index) =>
      heroTints[index % heroTints.length];
}
