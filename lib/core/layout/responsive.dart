import 'package:flutter/material.dart';

/// Keeps content readable on tablets and wide windows. Phones use full width.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child, this.maxWidth = 720});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Column count for product and metric grids by available width.
int gridColumns(double width) {
  if (width < 600) return 2;
  if (width < 900) return 3;
  return 4;
}
