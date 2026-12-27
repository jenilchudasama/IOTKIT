import 'package:flutter/material.dart';

/// Stitch palette: light zinc surfaces, orange primary, navy for admin accents.
/// Names are kept from the earlier palette so every screen keeps working.
class AppColors {
  AppColors._();

  static const paper = Color(0xFFF9FAFB);
  static const ink = Color(0xFF18181B);
  static const muted = Color(0xFF71717A);

  static const coral = Color(0xFFF97316); // primary light orange, both modes
  static const amber = Color(0xFFFB923C); // light orange: dark-mode primary
  static const teal = Color(0xFF081B33); // navy: admin accent
  static const aqua = Color(0xFF334155); // slate: dark-mode secondary
  static const emerald = Color(0xFF15803D);
  static const rose = Color(0xFFDC2626);

  static const surface = Color(0xFFFFFFFF);
  static const divider = Color(0xFFE4E4E7);
  static const error = Color(0xFFDC2626);
  static const success = emerald;

  static const nightPaper = Color(0xFF09090B);
  static const nightSurface = Color(0xFF18181B);
  static const nightInk = Color(0xFFFAFAFA);
  static const nightDivider = Color(0xFF27272A);
}

/// Solid fills, one colour each: the Stitch design is flat.
/// shortcut: kept as LinearGradient so call sites stay unchanged, switch to Color when touching them.
class AppGradients {
  AppGradients._();

  static const sunrise = LinearGradient(colors: [Color(0xFFF97316), Color(0xFFF97316)]);
  static const lagoon = LinearGradient(colors: [Color(0xFF081B33), Color(0xFF081B33)]);
  static const blush = LinearGradient(colors: [Color(0xFFB45309), Color(0xFFB45309)]);
  static const meadow = LinearGradient(colors: [Color(0xFF15803D), Color(0xFF15803D)]);

  static const all = [sunrise, lagoon, blush, meadow];
}
