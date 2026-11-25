import 'package:flutter/material.dart';

/// Warm cream & terracotta editorial palette for the Home space.
abstract final class HomePalette {
  static const canvas = Color(0xFFF7F4EE);
  static const ink = Color(0xFF1E1C1A);
  static const muted = Color(0xFF837A72);
  static const accent = Color(0xFFDF6B4B);
  static const accentSoft = Color(0xFFFAE6DC);
  static const action = Color(0xFF1E1C1A);
  static const heroInk = Color(0xFF1E1C1A);
  static const heroSubInk = Color(0xFF675C54);
  static const heroTop = Color(0xFFFFF4EC);
  static const heroMiddle = Color(0xFFFFEFE6);
  static const heroBottom = Color(0xFFFAD8C5);
  static const heroBorder = Color(0xFFF2DFD4);
  static const pillIdle = Color(0xFFFFFFFF);
  static const pillBorder = Color(0xFFEBE4DA);
  static const divider = Color(0xFFF2ECE4);
  static const partyStart = Color(0xFFFEECE3);
  static const partyEnd = Color(0xFFFDE1D4);
  static const communityStart = Color(0xFFFDF3DF);
  static const communityEnd = Color(0xFFFAEBCD);
  static const createSurface = Color(0xFFFAF6F0);
  static const communitySurface = Color(0xFFFDF3DF);
  static const entryBorder = Color(0xFFEDE5DB);
  static const entryIcon = Color(0xFFDF6B4B);
  static const navMuted = Color(0xFF989088);

  static const heroTints = <(Color top, Color bottom, Color hill)>[
    (Color(0xFFFFF4EC), Color(0xFFFCDAC7), Color(0xFFF9C9AF)), // Warm peach
    (Color(0xFFF5F8F3), Color(0xFFDFEDE4), Color(0xFFCDE1D4)), // Soft sage
    (Color(0xFFF2F6FC), Color(0xFFDFEAF8), Color(0xFFCCDCF3)), // Mist blue
    (Color(0xFFFCF5E8), Color(0xFFF8E6C6), Color(0xFFF2D7A8)), // Butter honey
    (Color(0xFFF6F3FC), Color(0xFFE7E0F6), Color(0xFFD9CEEE)), // Soft lilac
  ];

  static (Color top, Color bottom, Color hill) tintFor(String key) {
    var hash = 2166136261;
    for (final unit in key.codeUnits) {
      hash = ((hash ^ unit) * 16777619) & 0xFFFFFFFF;
    }
    return heroTints[hash % heroTints.length];
  }
}
