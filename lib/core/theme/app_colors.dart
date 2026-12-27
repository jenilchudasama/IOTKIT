import 'package:flutter/material.dart';

/// Warm, bright palette: coral, amber, teal and emerald on a cream base.
class AppColors {
  AppColors._();

  static const paper = Color(0xFFFAF8F5);
  static const ink = Color(0xFF151319);
  static const muted = Color(0xFF6B6670);

  static const coral = Color(0xFFE24E3B);
  static const amber = Color(0xFFF5A623);
  static const teal = Color(0xFF0B7A7A);
  static const aqua = Color(0xFF2BB3A0);
  static const emerald = Color(0xFF17A673);
  static const rose = Color(0xFFE0457B);

  static const surface = Color(0xFFFFFFFF);
  static const divider = Color(0xFFECE7E1);
  static const error = Color(0xFFC62828);
  static const success = emerald;

  static const nightPaper = Color(0xFF111A1C);
  static const nightSurface = Color(0xFF1A2629);
  static const nightInk = Color(0xFFF2F5F4);
  static const nightDivider = Color(0xFF2A3A3D);
}

class AppGradients {
  AppGradients._();

  static const sunrise = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF7A59), Color(0xFFF5A623)],
  );

  static const lagoon = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0B7A7A), Color(0xFF2BB3A0)],
  );

  static const blush = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE0457B), Color(0xFFFF8A65)],
  );

  static const meadow = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF17A673), Color(0xFF9ADB5B)],
  );

  static const all = [sunrise, lagoon, blush, meadow];
}
