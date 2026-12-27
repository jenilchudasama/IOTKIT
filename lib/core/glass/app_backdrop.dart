import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Plain page background behind every screen.
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(color: isDark ? AppColors.nightPaper : AppColors.paper, child: child);
  }
}
