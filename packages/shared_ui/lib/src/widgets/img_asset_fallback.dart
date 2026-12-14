import 'package:flutter/material.dart';

class ImgBbAssetFallback extends StatelessWidget {
  final String? imageUrl;
  final String assetFallbackPath;
  final double? width;
  final double? height;
  final BoxFit fit;

  const ImgBbAssetFallback({
    super.key,
    required this.imageUrl,
    this.assetFallbackPath = 'assets/images/default_avatar.png',
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  Widget _buildAssetFallback() {
    return Image.asset(
      assetFallbackPath,
      width: width,
      height: height,
      fit: fit,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cleanedUrl = imageUrl?.trim() ?? '';
    if (cleanedUrl.isEmpty) {
      return _buildAssetFallback();
    }

    return Image.network(
      cleanedUrl,
      width: width,
      height: height,
      fit: fit,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return SizedBox(
          width: width,
          height: height,
          child: const Center(
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) {
        return _buildAssetFallback();
      },
    );
  }
}