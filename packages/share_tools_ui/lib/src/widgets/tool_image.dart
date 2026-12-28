import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class ToolImage extends StatelessWidget {
  const ToolImage({
    super.key,
    required this.imageUrl,
    this.height = 160,
    this.width,
    this.borderRadius,
    this.fit = BoxFit.cover,
  });

  final String? imageUrl;
  final double height;
  final double? width;
  final BorderRadius? borderRadius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final child = (imageUrl == null || imageUrl!.trim().isEmpty)
        ? _placeholder()
        : Image.network(
            imageUrl!,
            height: height,
            width: width ?? double.infinity,
            fit: fit,
            loadingBuilder: (context, image, progress) {
              if (progress == null) return image;
              return Container(
                height: height,
                width: width ?? double.infinity,
                color: AppColors.neutralLight,
                child: const Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  ),
                ),
              );
            },
            errorBuilder: (_, _, _) => _placeholder(),
          );

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: child);
    }
    return child;
  }

  Widget _placeholder() {
    return Container(
      height: height,
      width: width ?? double.infinity,
      color: AppColors.primaryLight,
      child: const Center(
        child: Icon(
          Icons.handyman_rounded,
          size: 42,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
