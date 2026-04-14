import 'package:flutter/material.dart';

/// Красивая карточка-картинка еды.
/// Показывает эмодзи блюда на цветном градиенте по категории.
/// Работает мгновенно, без сети, на всех платформах.
class NetworkFoodImage extends StatelessWidget {
  final String name;
  final String? category;
  final String? emoji;
  final double size;
  final double borderRadius;
  final BoxFit fit;
  final String? overrideUrl;

  const NetworkFoodImage({
    super.key,
    required this.name,
    this.category,
    this.emoji,
    this.size = 80,
    this.borderRadius = 12,
    this.fit = BoxFit.cover,
    this.overrideUrl,
  });

  @override
  Widget build(BuildContext context) {
    final em = emoji ?? _emojiForName(name, category ?? 'other');
    final colors = _gradientForCategory(category ?? 'other');

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Center(
        child: Text(
          em,
          style: TextStyle(fontSize: size * 0.45),
        ),
      ),
    );
  }

  static List<Color> _gradientForCategory(String cat) {
    switch (cat.toLowerCase()) {
      case 'meat':
        return [const Color(0xFFFFE0B2), const Color(0xFFFFCC80)]; // warm orange
      case 'fish':
        return [const Color(0xFFB3E5FC), const Color(0xFF81D4FA)]; // ocean blue
      case 'vegetables':
        return [const Color(0xFFC8E6C9), const Color(0xFFA5D6A7)]; // fresh green
      case 'fruits':
        return [const Color(0xFFFFF9C4), const Color(0xFFFFF176)]; // sunny yellow
      case 'grains':
        return [const Color(0xFFD7CCC8), const Color(0xFFBCAAA4)]; // warm brown
      case 'dairy':
        return [const Color(0xFFF3E5F5), const Color(0xFFE1BEE7)]; // soft purple
      case 'sweets':
        return [const Color(0xFFFCE4EC), const Color(0xFFF8BBD0)]; // pink
      case 'drinks':
        return [const Color(0xFFE0F7FA), const Color(0xFF80DEEA)]; // teal
      case 'fastfood':
        return [const Color(0xFFFFECB3), const Color(0xFFFFD54F)]; // golden
      case 'breakfast':
        return [const Color(0xFFFFF8E1), const Color(0xFFFFE082)]; // morning
      case 'lunch':
        return [const Color(0xFFE8F5E9), const Color(0xFFA5D6A7)]; // midday
      case 'dinner':
        return [const Color(0xFFEDE7F6), const Color(0xFFB39DDB)]; // evening
      case 'snack':
        return [const Color(0xFFFFF3E0), const Color(0xFFFFCC80)]; // snack
      default:
        return [const Color(0xFFE8F5E9), const Color(0xFFC8E6C9)]; // default green
    }
  }

  static String _emojiForName(String name, String category) {
    final n = name.toLowerCase();
    // Конкретные блюда
    const map = <String, String>{
      'сырники': '🧀',
      'блины': '🥞',
      'оладьи': '🥞',
      'борщ': '🍲',
      'щи': '🥣',
      'солянка': '🍲',
      'окрошка': '🥣',
      'плов': '🍚',
      'пельмени': '🥟',
      'вареники': '🥟',
      'котлет': '🍖',
      'тефтел': '🍖',
      'голубц': '🥬',
      'строганов': '🥩',
      'цезарь': '🥗',
      'оливье': '🥗',
      'салат': '🥗',
      'суп': '🍲',
      'каша': '🥣',
      'овсян': '🥣',
      'гречк': '🥣',
      'рис': '🍚',
      'макарон': '🍝',
      'паста': '🍝',
      'пицц': '🍕',
      'бургер': '🍔',
      'сэндвич': '🥪',
      'бутерброд': '🥪',
      'яичниц': '🍳',
      'омлет': '🍳',
      'яйц': '🥚',
      'курин': '🍗',
      'курица': '🍗',
      'говядин': '🥩',
      'свинин': '🥓',
      'рыб': '🐟',
      'лосось': '🐟',
      'семг': '🐟',
      'креветк': '🦐',
      'творог': '🧀',
      'йогурт': '🥛',
      'молок': '🥛',
      'сыр': '🧀',
      'хлеб': '🍞',
      'тост': '🍞',
      'хумус': '🫘',
      'шакшук': '🍳',
      'смузи': '🥤',
      'коктейль': '🥤',
      'фрукт': '🍎',
      'ягод': '🫐',
      'яблок': '🍎',
      'банан': '🍌',
      'апельсин': '🍊',
      'орех': '🥜',
      'протеинов': '💪',
      'овощ': '🥦',
      'тыкв': '🎃',
      'шоколад': '🍫',
      'торт': '🎂',
      'печенье': '🍪',
      'мороженое': '🍦',
      'тирамису': '🍰',
      'чизкейк': '🍰',
      'лапша': '🍜',
      'рамен': '🍜',
      'суши': '🍣',
      'ролл': '🍣',
      'шашлык': '🍢',
      'стейк': '🥩',
      'кофе': '☕',
      'чай': '🍵',
      'вод': '💧',
      'сок': '🧃',
      'компот': '🍹',
      'кефир': '🥛',
    };

    for (final entry in map.entries) {
      if (n.contains(entry.key)) return entry.value;
    }

    // По категории
    switch (category.toLowerCase()) {
      case 'meat': return '🍖';
      case 'fish': return '🐟';
      case 'vegetables': return '🥦';
      case 'fruits': return '🍎';
      case 'grains': return '🌾';
      case 'dairy': return '🥛';
      case 'sweets': return '🍰';
      case 'drinks': return '🥤';
      case 'fastfood': return '🍔';
      case 'breakfast': return '☕';
      case 'lunch': return '🍽️';
      case 'dinner': return '🍽️';
      case 'snack': return '🍎';
      default: return '🍽️';
    }
  }
}
