import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../performance/device_tier.dart';
import '../theme/app_colors.dart';

/// A frosted panel for fixed regions only: bottom navigation, summary bars, sheets.
/// Falls back to a solid surface automatically on low-end phones.
class GlassPanel extends ConsumerWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.radius = 18,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effects = ref.watch(effectsEnabledProvider) && !MediaQuery.disableAnimationsOf(context);
    final borderRadius = BorderRadius.circular(radius);

    if (!effects) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: isDark ? AppColors.nightSurface : AppColors.surface,
          borderRadius: borderRadius,
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Padding(padding: padding, child: child),
      );
    }

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.6),
              borderRadius: borderRadius,
              border: Border.all(color: Colors.white.withValues(alpha: isDark ? 0.16 : 0.7)),
            ),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}
