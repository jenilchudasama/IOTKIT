import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';

/// IOT KIT mark: a K drawn as copper PCB traces, with solder pads at the joints.
/// Ink-green tile, flat colour, no gradient. Readable at 48 px.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 64});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.22),
      child: Image.asset(
        'assets/brand/logo.jpeg',
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
        cacheWidth: (size * 3).round(),
      ),
    );
  }
}

/// Mark next to the wordmark and tagline. Used on splash and sign-in.
class IotKitLockup extends StatelessWidget {
  const IotKitLockup({super.key, this.markSize = 56});

  final double markSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BrandMark(size: markSize),
        SizedBox(width: markSize * 0.3),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'IOT KIT',
              style: GoogleFonts.bricolageGrotesque(
                fontSize: markSize * 0.42,
                fontWeight: FontWeight.w800,
                letterSpacing: markSize * 0.02,
                height: 1,
                color: theme.colorScheme.onSurface,
              ),
            ),
            SizedBox(height: markSize * 0.12),
            Text(
              'Learn. Build. Innovate.',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
            ),
          ],
        ),
      ],
    );
  }
}

/// Faint dot grid behind auth screens. Drawn once; costs nothing per frame.
class DotGrid extends StatelessWidget {
  const DotGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return RepaintBoundary(
      child: CustomPaint(
        painter: _DotGridPainter(color: (isDark ? AppColors.nightInk : AppColors.coral).withValues(alpha: 0.08)),
        size: Size.infinite,
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  _DotGridPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const step = 22.0;
    for (var x = step / 2; x < size.width; x += step) {
      for (var y = step / 2; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1.4, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter old) => old.color != color;
}

/// Google "G" drawn from its four brand colours. For store builds, swap in the
/// official asset from Google's brand kit if you want the exact artwork.
class GoogleG extends StatelessWidget {
  const GoogleG({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _GPainter());
}

class _GPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final rect = Rect.fromLTWH(s * 0.06, s * 0.06, s * 0.88, s * 0.88);
    const stroke = 0.22;
    Paint arc(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * stroke;
    const deg = math.pi / 180;
    canvas.drawArc(rect, -45 * deg, -90 * deg, false, arc(const Color(0xFFEA4335)));
    canvas.drawArc(rect, -135 * deg, -90 * deg, false, arc(const Color(0xFFFBBC05)));
    canvas.drawArc(rect, 135 * deg, 90 * deg, false, arc(const Color(0xFF34A853)));
    canvas.drawArc(rect, 45 * deg, 90 * deg, false, arc(const Color(0xFF4285F4)));
    canvas.drawRect(
      Rect.fromLTWH(s * 0.5, s * 0.42, s * 0.44, s * 0.16),
      Paint()..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Brand wordmark for headers.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      'IOT KIT',
      style: GoogleFonts.bricolageGrotesque(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 2.4, color: theme.colorScheme.onSurface),
    );
  }
}
