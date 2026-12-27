import 'package:flutter/material.dart';

/// Bench palette: ink-green and copper on bench paper, solder-yellow as the spark.
/// Names are kept from the earlier palette so every screen keeps working.
class AppColors {
  AppColors._();

  static const paper = Color(0xFFF2EDE3);
  static const ink = Color(0xFF13302A);
  static const muted = Color(0xFF6B6A62);

  static const coral = Color(0xFFFF5F1F); // copper: primary accent
  static const amber = Color(0xFFFFC83D); // solder yellow: highlight
  static const teal = Color(0xFF13302A); // ink green
  static const aqua = Color(0xFF2F7D66); // green-teal support
  static const emerald = Color(0xFF2F9E6B);
  static const rose = Color(0xFFD9483B);

  static const surface = Color(0xFFFFFDF8);
  static const divider = Color(0xFFE4DDD0);
  static const error = Color(0xFFB3261E);
  static const success = emerald;

  static const nightPaper = Color(0xFF0C1714);
  static const nightSurface = Color(0xFF14231F);
  static const nightInk = Color(0xFFEFEBE1);
  static const nightDivider = Color(0xFF25382F);
}

class AppGradients {
  AppGradients._();

  static const sunrise = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF5F1F), Color(0xFFFFC83D)],
  );

  static const lagoon = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF13302A), Color(0xFF2F7D66)],
  );

  static const blush = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFD9483B), Color(0xFFFF5F1F)],
  );

  static const meadow = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2F9E6B), Color(0xFFB7D95B)],
  );

  static const all = [sunrise, lagoon, blush, meadow];
}
