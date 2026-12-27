import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Base layer behind every screen: cream gradient with two soft colour glows.
/// Drawn once per size and not repainted on scroll.
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: _BackdropPainter(isDark: isDark),
          ),
        ),
        child,
      ],
    );
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final base = isDark ? AppColors.nightPaper : AppColors.paper;
    canvas.drawRect(Offset.zero & size, Paint()..color = base);
    final r = size.shortestSide * 0.85;
    canvas.drawCircle(
      Offset(size.width * 0.95, size.height * 0.06),
      r,
      Paint()..color = AppColors.amber.withValues(alpha: isDark ? 0.12 : 0.14),
    );
    canvas.drawCircle(
      Offset(size.width * 0.02, size.height * 0.92),
      r,
      Paint()..color = AppColors.aqua.withValues(alpha: isDark ? 0.10 : 0.12),
    );
    canvas.drawCircle(
      Offset(size.width * 0.9, size.height * 0.85),
      r * 0.7,
      Paint()..color = AppColors.rose.withValues(alpha: isDark ? 0.08 : 0.07),
    );
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter old) => old.isDark != isDark;
}
