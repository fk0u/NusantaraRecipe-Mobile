import 'package:flutter/material.dart';

/// Unified image loader that can render both local asset references (assets:)
/// and remote network URLs with graceful fallbacks.
class RecipeImage extends StatelessWidget {
  final String imageUrl;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget? placeholder;

  const RecipeImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.placeholder,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = imageUrl.trim();
    if (trimmed.startsWith('assets:')) {
      final assetName = trimmed.substring('assets:'.length);
      return Image.asset(
        'images/$assetName.jpg',
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (context, error, stackTrace) =>
            placeholder ?? _defaultPlaceholder(),
      );
    }

    if (trimmed.isEmpty) {
      return placeholder ?? _defaultPlaceholder();
    }

    return Image.network(
      trimmed,
      fit: fit,
      width: width,
      height: height,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            value: progress.expectedTotalBytes != null
                ? progress.cumulativeBytesLoaded /
                    (progress.expectedTotalBytes ?? 1)
                : null,
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) =>
          placeholder ?? _defaultPlaceholder(),
    );
  }

  Widget _defaultPlaceholder() {
    return Container(
      color: Colors.grey.shade200,
      child: const Center(
        child: Icon(Icons.image_not_supported_outlined, size: 28),
      ),
    );
  }
}

ImageProvider<Object> recipeImageProvider(String imageUrl) {
  final trimmed = imageUrl.trim();
  if (trimmed.startsWith('assets:')) {
    final assetName = trimmed.substring('assets:'.length);
    return AssetImage('images/$assetName.jpg');
  }
  if (trimmed.isEmpty) {
    return const AssetImage('images/placeholder_recipe.jpg');
  }
  return NetworkImage(trimmed);
}
