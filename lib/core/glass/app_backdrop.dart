import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Base layer behind every screen: bench-mat dot grid with one copper glow.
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
          child: CustomPaint(painter: _BackdropPainter(isDark: isDark)),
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

    // One copper glow, top right: the only colour on the mat.
    final glowRadius = size.shortestSide * 0.9;
    final glow = Rect.fromCircle(center: Offset(size.width * 1.02, -size.height * 0.02), radius: glowRadius);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.coral.withValues(alpha: isDark ? 0.22 : 0.16),
            AppColors.coral.withValues(alpha: 0),
          ],
        ).createShader(glow),
    );

    // Bench-mat dots, every 26 px.
    const step = 26.0;
    final dot = Paint()..color = (isDark ? AppColors.nightInk : AppColors.ink).withValues(alpha: isDark ? 0.07 : 0.09);
    for (double y = step / 2; y < size.height; y += step) {
      for (double x = step / 2; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.1, dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter old) => old.isDark != isDark;
}
