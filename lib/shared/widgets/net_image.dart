import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Cached network image. decodeWidth is the logical width shown on screen, so
/// the image is decoded at display size instead of full resolution.
class NetImage extends StatelessWidget {
  const NetImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.decodeWidth,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final int? decodeWidth;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fallbackColor = isDark ? AppColors.nightDivider : AppColors.divider;
    final placeholder = ColoredBox(color: fallbackColor.withValues(alpha: 0.5));

    if (url.isEmpty) {
      return SizedBox(
        width: width,
        height: height,
        child: ColoredBox(
          color: fallbackColor.withValues(alpha: 0.5),
          child: Icon(Icons.image_outlined, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4)),
        ),
      );
    }

    return CachedNetworkImage(
      imageUrl: url,
      width: width,
      height: height,
      fit: fit,
      memCacheWidth: decodeWidth,
      fadeInDuration: const Duration(milliseconds: 180),
      placeholder: (context, _) => SizedBox(width: width, height: height, child: placeholder),
      errorWidget: (context, _, _) => SizedBox(
        width: width,
        height: height,
        child: placeholder,
      ),
    );
  }
}
