import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'food_icon.dart';

/// Сеть-изображение еды с fallback на категорийную иконку.
/// Использует Unsplash Source для фото (CC0).
class NetworkFoodImage extends StatelessWidget {
  final String name;
  final String? category;
  final double size;
  final double borderRadius;
  final BoxFit fit;
  final String? overrideUrl;

  const NetworkFoodImage({
    super.key,
    required this.name,
    this.category,
    this.size = 80,
    this.borderRadius = 12,
    this.fit = BoxFit.cover,
    this.overrideUrl,
  });

  /// Генерирует URL изображения Unsplash для блюда.
  /// Использует keyword из русского названия + категории.
  static String imageUrlFor(String name, {String? category}) {
    // Map русских названий на английские keywords для поиска
    final keyword = _nameToKeyword(name);
    final cat = (category ?? 'food').toLowerCase();
    final query = Uri.encodeComponent('$keyword,$cat,food');
    // Unsplash Source возвращает случайное подходящее фото (ждём 1-2 сек на первый запрос)
    // Используем deterministic seed из имени чтобы фото не менялось при перерисовке
    final seed = name.hashCode.abs();
    return 'https://source.unsplash.com/400x400/?$query&sig=$seed';
  }

  static String _nameToKeyword(String name) {
    final n = name.toLowerCase();
    // Частые блюда → точные keywords
    const map = {
      'сырники': 'syrniki,cheese pancakes',
      'блины': 'russian pancakes',
      'оладьи': 'russian pancakes',
      'борщ': 'borscht',
      'щи': 'cabbage soup',
      'солянка': 'solyanka soup',
      'окрошка': 'okroshka',
      'плов': 'pilaf',
      'пельмени': 'pelmeni dumplings',
      'вареники': 'vareniki',
      'котлеты': 'cutlets',
      'тефтели': 'meatballs',
      'голубцы': 'cabbage rolls',
      'бефстроганов': 'beef stroganoff',
      'салат цезарь': 'caesar salad',
      'салат оливье': 'olivier salad',
      'салат': 'salad',
      'суп': 'soup',
      'каша': 'porridge',
      'овсянка': 'oatmeal',
      'гречка': 'buckwheat',
      'рис': 'rice',
      'макароны': 'pasta',
      'паста': 'pasta',
      'пицца': 'pizza',
      'бургер': 'burger',
      'сэндвич': 'sandwich',
      'бутерброд': 'sandwich',
      'яичница': 'fried eggs',
      'омлет': 'omelette',
      'яйцо': 'eggs',
      'курица': 'chicken',
      'говядина': 'beef',
      'свинина': 'pork',
      'рыба': 'fish',
      'лосось': 'salmon',
      'креветки': 'shrimp',
      'творог': 'cottage cheese',
      'йогурт': 'yogurt',
      'молоко': 'milk',
      'сыр': 'cheese',
      'хлеб': 'bread',
      'тост': 'toast',
      'хумус': 'hummus',
      'шакшука': 'shakshuka',
      'смузи': 'smoothie',
      'коктейль': 'smoothie',
      'фрукты': 'fruits',
      'ягоды': 'berries',
      'яблоко': 'apple',
      'банан': 'banana',
      'апельсин': 'orange',
      'орехи': 'nuts',
      'шарики протеиновые': 'protein balls',
      'протеиновые шарики': 'protein balls',
      'овощи': 'vegetables',
      'тыква': 'pumpkin porridge',
      'шоколад': 'chocolate',
      'торт': 'cake',
      'печенье': 'cookies',
      'мороженое': 'ice cream',
      'тирамису': 'tiramisu',
      'чизкейк': 'cheesecake',
      'лапша': 'noodles',
      'рамен': 'ramen',
      'суши': 'sushi',
      'ролл': 'sushi roll',
      'шашлык': 'shashlik',
      'стейк': 'steak',
    };
    for (final entry in map.entries) {
      if (n.contains(entry.key)) return entry.value;
    }
    // Просто транслитерируем первое слово
    return _transliterate(name.split(' ').first);
  }

  static String _transliterate(String s) {
    const ru = 'абвгдеёжзийклмнопрстуфхцчшщъыьэюя';
    const en = ['a','b','v','g','d','e','yo','zh','z','i','y','k','l','m','n','o','p','r','s','t','u','f','h','ts','ch','sh','sch','','y','','e','yu','ya'];
    final buf = StringBuffer();
    for (final c in s.toLowerCase().runes) {
      final ch = String.fromCharCode(c);
      final idx = ru.indexOf(ch);
      if (idx >= 0) {
        buf.write(en[idx]);
      } else if (RegExp(r'[a-z0-9]').hasMatch(ch)) {
        buf.write(ch);
      }
    }
    return buf.toString().isEmpty ? 'food' : buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final url = overrideUrl ?? imageUrlFor(name, category: category);
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: fit,
        loadingBuilder: (ctx, child, progress) {
          if (progress == null) return child;
          return _fallback(showLoader: true);
        },
        errorBuilder: (_, __, ___) => _fallback(),
      ),
    );
  }

  Widget _fallback({bool showLoader = false}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: showLoader
          ? const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : Center(
              child: FoodIcon(
                category: category,
                size: size * 0.5,
                withBackground: false,
              ),
            ),
    );
  }
}
