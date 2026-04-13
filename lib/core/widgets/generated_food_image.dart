import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'food_icon.dart';

/// A fully offline, legally-safe "cover image" for a dish/recipe.
/// Renders a white/green gradient, subtle pattern, category icon and title.
class GeneratedFoodImage extends StatelessWidget {
  final String title;
  final String? category;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  const GeneratedFoodImage({
    super.key,
    required this.title,
    this.category,
    this.width,
    this.height,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final br = borderRadius ?? BorderRadius.circular(AppTheme.radiusMd);
    final bg = AppTheme.primaryColor.withValues(alpha: 0.08);
    final border = AppTheme.primaryColor.withValues(alpha: 0.16);
    final text = AppTheme.getTextPrimary(context);
    final muted = AppTheme.getTextMuted(context);

    return ClipRRect(
      borderRadius: br,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.white,
              AppTheme.secondaryColor.withValues(alpha: 0.22),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: br,
          border: Border.all(color: border),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _DotsPainter(color: AppTheme.primaryColor.withValues(alpha: 0.10)),
              ),
            ),
            Positioned.fill(
              child: Container(color: bg),
            ),
            Positioned(
              left: 10,
              top: 10,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.15)),
                ),
                child: FoodIcon(category: category, size: 18, withBackground: false),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 10,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: text,
                      fontWeight: FontWeight.w900,
                      height: 1.05,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _categoryLabel(category),
                    style: TextStyle(color: muted, fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _categoryLabel(String? category) {
  switch (category) {
    case 'breakfast':
      return 'Завтрак';
    case 'lunch':
      return 'Обед';
    case 'dinner':
      return 'Ужин';
    case 'snack':
      return 'Перекус';
    case 'dessert':
      return 'Десерт';
    case 'salad':
      return 'Салат';
    default:
      return 'Блюдо';
  }
}

class _DotsPainter extends CustomPainter {
  final Color color;
  const _DotsPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    const step = 18.0;
    const r = 1.6;
    for (double y = 0; y <= size.height + step; y += step) {
      for (double x = 0; x <= size.width + step; x += step) {
        final dx = (y ~/ step).isEven ? x : x + step / 2;
        canvas.drawCircle(Offset(dx, y), r, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotsPainter oldDelegate) => oldDelegate.color != color;
}




