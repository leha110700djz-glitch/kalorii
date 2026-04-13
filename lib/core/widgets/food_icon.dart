import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_theme.dart';

/// Small dish icon used instead of emoji to keep UI consistent across devices.
class FoodIcon extends StatelessWidget {
  final String? category;
  final String? assetPath;
  final double size;
  final bool withBackground;

  const FoodIcon({
    super.key,
    this.category,
    this.assetPath,
    this.size = 28,
    this.withBackground = true,
  });

  static String assetForCategory(String? category) {
    switch ((category ?? '').toLowerCase()) {
      case 'breakfast':
        return 'assets/recipes/placeholder_breakfast.svg';
      case 'lunch':
      case 'soups':
        return 'assets/recipes/placeholder_lunch.svg';
      case 'dinner':
        return 'assets/recipes/placeholder_dinner.svg';
      case 'snack':
      case 'snacks':
        return 'assets/recipes/placeholder_snack.svg';
      case 'dessert':
      case 'sweets':
        return 'assets/recipes/placeholder_dessert.svg';
      case 'salad':
      case 'salads':
      case 'vegetables':
      case 'fruits':
        return 'assets/recipes/placeholder_salad.svg';
      default:
        return 'assets/recipes/placeholder_dinner.svg';
    }
  }

  @override
  Widget build(BuildContext context) {
    final path = assetPath ?? assetForCategory(category);

    final icon = SvgPicture.asset(
      path,
      width: size,
      height: size,
      fit: BoxFit.contain,
    );

    if (!withBackground) return icon;

    return Container(
      width: size + 18,
      height: size + 18,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.12)),
      ),
      child: Center(child: icon),
    );
  }
}


