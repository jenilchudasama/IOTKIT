import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Page background with a soft copper light from the top right.
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: isDark ? AppColors.nightPaper : AppColors.paper,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(1.1, -1.1),
            radius: 1.1,
            colors: [
              AppColors.coral.withValues(alpha: isDark ? 0.16 : 0.10),
              AppColors.coral.withValues(alpha: 0),
            ],
          ),
        ),
        child: child,
      ),
    );
  }
}
