import 'package:flutter/material.dart';

/// Карточка-фото еды.
/// Загружает реальное фото через loremflickr (CC, без API ключа, работает из РФ).
/// Если сеть не отвечает или платформа не поддерживает — fallback на emoji + градиент.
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

  /// Генерирует URL фото через loremflickr.
  /// Детерминированный (lock=seed) чтобы фото не менялось при перерисовке.
  static String imageUrlFor(String name, {String? category}) {
    final keyword = _nameToKeyword(name);
    final cat = (category ?? 'food').toLowerCase();
    final query = Uri.encodeComponent('$keyword,$cat,food');
    final seed = name.hashCode.abs() % 100000;
    return 'https://loremflickr.com/400/400/$query?lock=$seed';
  }

  @override
  Widget build(BuildContext context) {
    final url = overrideUrl ?? imageUrlFor(name, category: category);
    final em = emoji ?? _emojiForName(name, category ?? 'other');
    final colors = _gradientForCategory(category ?? 'other');

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: fit,
        // Пока грузится — показываем градиент + emoji (а не серый квадрат)
        loadingBuilder: (ctx, child, progress) {
          if (progress == null) return child;
          return _emojiFallback(em, colors);
        },
        errorBuilder: (_, __, ___) => _emojiFallback(em, colors),
      ),
    );
  }

  Widget _emojiFallback(String em, List<Color> colors) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Center(
        child: Text(em, style: TextStyle(fontSize: size * 0.45)),
      ),
    );
  }

  static String _nameToKeyword(String name) {
    final n = name.toLowerCase();
    const map = <String, String>{
      'сырник': 'syrniki',
      'блин': 'pancake',
      'оладь': 'pancake',
      'борщ': 'borscht',
      'щи': 'cabbagesoup',
      'солянк': 'solyanka',
      'окрошк': 'okroshka',
      'плов': 'pilaf',
      'пельмен': 'dumplings',
      'вареник': 'dumplings',
      'котлет': 'cutlet',
      'тефтел': 'meatball',
      'голубц': 'cabbageroll',
      'строганов': 'stroganoff',
      'цезарь': 'caesarsalad',
      'оливье': 'olivier',
      'винегрет': 'vinaigrette',
      'салат': 'salad',
      'суп': 'soup',
      'каша': 'porridge',
      'овсян': 'oatmeal',
      'гречк': 'buckwheat',
      'рис': 'rice',
      'макарон': 'pasta',
      'паста': 'pasta',
      'спагетти': 'spaghetti',
      'пицц': 'pizza',
      'бургер': 'burger',
      'сэндвич': 'sandwich',
      'бутерброд': 'sandwich',
      'яичниц': 'friedeggs',
      'омлет': 'omelette',
      'яйц': 'eggs',
      'курин': 'chicken',
      'курица': 'chicken',
      'говядин': 'beef',
      'свинин': 'pork',
      'рыб': 'fish',
      'лосось': 'salmon',
      'семг': 'salmon',
      'треск': 'cod',
      'тунец': 'tuna',
      'креветк': 'shrimp',
      'творог': 'cottagecheese',
      'йогурт': 'yogurt',
      'молок': 'milk',
      'кефир': 'kefir',
      'сыр': 'cheese',
      'хлеб': 'bread',
      'тост': 'toast',
      'хумус': 'hummus',
      'шакшук': 'shakshuka',
      'смузи': 'smoothie',
      'коктейль': 'smoothie',
      'фрукт': 'fruits',
      'ягод': 'berries',
      'яблок': 'apple',
      'банан': 'banana',
      'апельсин': 'orange',
      'мандарин': 'orange',
      'груш': 'pear',
      'виноград': 'grapes',
      'клубник': 'strawberry',
      'малин': 'raspberry',
      'черник': 'blueberry',
      'орех': 'nuts',
      'миндаль': 'almond',
      'овощ': 'vegetables',
      'помидор': 'tomato',
      'огурец': 'cucumber',
      'морковь': 'carrot',
      'картош': 'potato',
      'картофел': 'potato',
      'капуст': 'cabbage',
      'тыкв': 'pumpkin',
      'шоколад': 'chocolate',
      'конфет': 'candy',
      'торт': 'cake',
      'пирог': 'pie',
      'печенье': 'cookies',
      'мороженое': 'icecream',
      'тирамису': 'tiramisu',
      'чизкейк': 'cheesecake',
      'лапша': 'noodles',
      'рамен': 'ramen',
      'суши': 'sushi',
      'ролл': 'sushi',
      'шашлык': 'shashlik',
      'стейк': 'steak',
      'протеинов': 'proteinballs',
      'шарик': 'proteinballs',
      'кофе': 'coffee',
      'чай': 'tea',
      'сок': 'juice',
      'компот': 'juice',
      'вода': 'water',
      'пиво': 'beer',
      'вино': 'wine',
    };
    for (final entry in map.entries) {
      if (n.contains(entry.key)) return entry.value;
    }
    // Fallback keywords по категории (для loremflickr)
    return 'food';
  }

  static List<Color> _gradientForCategory(String cat) {
    switch (cat.toLowerCase()) {
      case 'meat':
        return [const Color(0xFFFFE0B2), const Color(0xFFFFCC80)];
      case 'fish':
        return [const Color(0xFFB3E5FC), const Color(0xFF81D4FA)];
      case 'vegetables':
        return [const Color(0xFFC8E6C9), const Color(0xFFA5D6A7)];
      case 'fruits':
        return [const Color(0xFFFFF9C4), const Color(0xFFFFF176)];
      case 'grains':
        return [const Color(0xFFD7CCC8), const Color(0xFFBCAAA4)];
      case 'dairy':
        return [const Color(0xFFF3E5F5), const Color(0xFFE1BEE7)];
      case 'sweets':
        return [const Color(0xFFFCE4EC), const Color(0xFFF8BBD0)];
      case 'drinks':
        return [const Color(0xFFE0F7FA), const Color(0xFF80DEEA)];
      case 'fastfood':
        return [const Color(0xFFFFECB3), const Color(0xFFFFD54F)];
      case 'breakfast':
        return [const Color(0xFFFFF8E1), const Color(0xFFFFE082)];
      case 'lunch':
        return [const Color(0xFFE8F5E9), const Color(0xFFA5D6A7)];
      case 'dinner':
        return [const Color(0xFFEDE7F6), const Color(0xFFB39DDB)];
      case 'snack':
        return [const Color(0xFFFFF3E0), const Color(0xFFFFCC80)];
      default:
        return [const Color(0xFFE8F5E9), const Color(0xFFC8E6C9)];
    }
  }

  static String _emojiForName(String name, String category) {
    final n = name.toLowerCase();
    const map = <String, String>{
      'сырник': '🧀', 'блин': '🥞', 'оладь': '🥞', 'борщ': '🍲',
      'щи': '🥣', 'солянк': '🍲', 'окрошк': '🥣', 'плов': '🍚',
      'пельмен': '🥟', 'вареник': '🥟', 'котлет': '🍖', 'тефтел': '🍖',
      'голубц': '🥬', 'строганов': '🥩', 'цезарь': '🥗', 'оливье': '🥗',
      'салат': '🥗', 'суп': '🍲', 'каша': '🥣', 'овсян': '🥣',
      'гречк': '🥣', 'рис': '🍚', 'макарон': '🍝', 'паста': '🍝',
      'пицц': '🍕', 'бургер': '🍔', 'сэндвич': '🥪', 'бутерброд': '🥪',
      'яичниц': '🍳', 'омлет': '🍳', 'яйц': '🥚', 'курин': '🍗',
      'курица': '🍗', 'говядин': '🥩', 'свинин': '🥓', 'рыб': '🐟',
      'лосось': '🐟', 'семг': '🐟', 'креветк': '🦐', 'творог': '🧀',
      'йогурт': '🥛', 'молок': '🥛', 'сыр': '🧀', 'хлеб': '🍞',
      'тост': '🍞', 'хумус': '🫘', 'шакшук': '🍳', 'смузи': '🥤',
      'коктейль': '🥤', 'фрукт': '🍎', 'ягод': '🫐', 'яблок': '🍎',
      'банан': '🍌', 'апельсин': '🍊', 'орех': '🥜', 'протеинов': '💪',
      'овощ': '🥦', 'тыкв': '🎃', 'шоколад': '🍫', 'торт': '🎂',
      'печенье': '🍪', 'мороженое': '🍦', 'тирамису': '🍰',
      'чизкейк': '🍰', 'лапша': '🍜', 'рамен': '🍜', 'суши': '🍣',
      'ролл': '🍣', 'шашлык': '🍢', 'стейк': '🥩', 'кофе': '☕',
      'чай': '🍵', 'вод': '💧', 'сок': '🧃', 'компот': '🍹',
      'кефир': '🥛',
    };
    for (final entry in map.entries) {
      if (n.contains(entry.key)) return entry.value;
    }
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
