import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';

class RecipeImage extends StatelessWidget {
  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;

  const RecipeImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  Widget _placeholder() => Container(
        width: width,
        height: height,
        color: AppColors.mintSoft,
        child: const Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primaryGreen,
            ),
          ),
        ),
      );

  Widget _errorWidget() => Container(
        width: width,
        height: height,
        color: AppColors.mintSoft,
        child: const Center(
          child: Icon(
            Icons.restaurant_rounded,
            size: 36,
            color: AppColors.primaryGreen,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final clean = url.trim();
    if (clean.isEmpty) return _errorWidget();

    if (clean.startsWith('assets/')) {
      return Image.asset(
        clean,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _errorWidget(),
      );
    }

    if (kIsWeb) {
      return Image.network(
        clean,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return _placeholder();
        },
        errorBuilder: (_, __, ___) => _errorWidget(),
      );
    }

    return CachedNetworkImage(
      imageUrl: clean,
      width: width,
      height: height,
      fit: fit,
      placeholder: (_, __) => _placeholder(),
      errorWidget: (_, __, ___) => _errorWidget(),
    );
  }
}
