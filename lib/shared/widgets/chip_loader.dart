import 'package:flutter/material.dart';

/// A microcontroller whose pins light up one after another, going clockwise.
/// Holds still when reduced motion is on.
class ChipLoader extends StatefulWidget {
  const ChipLoader({super.key, this.size = 72});

  final double size;

  @override
  State<ChipLoader> createState() => _ChipLoaderState();
}

class _ChipLoaderState extends State<ChipLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _turn.stop();
    } else if (!_turn.isAnimating) {
      _turn.repeat();
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Loading',
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: _ChipPainter(_turn, colors.primary, colors.onSurface),
      ),
    );
  }
}

class _ChipPainter extends CustomPainter {
  _ChipPainter(this.turn, this.lit, this.body) : super(repaint: turn);

  final Animation<double> turn;
  final Color lit;
  final Color body;

  static const _pinsPerSide = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final center = Offset(s / 2, s / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCircle(center: center, radius: s * 0.28), Radius.circular(s * 0.08)),
      Paint()..color = body.withValues(alpha: 0.9),
    );
    // Core of the chip breathes once per turn.
    final breath = 1 - (turn.value * 2 - 1).abs();
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCircle(center: center, radius: s * 0.10), Radius.circular(s * 0.03)),
      Paint()..color = lit.withValues(alpha: 0.4 + 0.6 * breath),
    );

    const total = _pinsPerSide * 4;
    final head = turn.value * total;
    final pin = RRect.fromRectAndRadius(
      Rect.fromLTWH(-s * 0.025, -s * 0.47, s * 0.05, s * 0.14),
      Radius.circular(s * 0.025),
    );
    for (var side = 0; side < 4; side++) {
      for (var i = 0; i < _pinsPerSide; i++) {
        // 1 at the lit pin, fading out over the pins behind it.
        final behind = (head - (side * _pinsPerSide + i)) % total;
        final glow = (1 - behind / 6).clamp(0.0, 1.0);
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(side * 1.5707963267948966);
        canvas.translate((i - (_pinsPerSide - 1) / 2) * s * 0.12, 0);
        canvas.drawRRect(pin, Paint()..color = Color.lerp(body.withValues(alpha: 0.18), lit, glow)!);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_ChipPainter old) => old.lit != lit || old.body != body;
}
