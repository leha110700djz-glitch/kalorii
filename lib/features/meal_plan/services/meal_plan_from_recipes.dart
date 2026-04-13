import '../../recipes/models/recipe.dart';
import '../../../core/data/recipes_database.dart';
import '../models/meal_plan.dart';
import 'dart:math';

class MealPlanPreferences {
  final bool vegetarian;
  final bool lowCarb;
  final bool highProtein;

  const MealPlanPreferences({
    this.vegetarian = false,
    this.lowCarb = false,
    this.highProtein = false,
  });
}

class MealPlanFromRecipes {
  static List<MealPlan> generate({
    required int targetCalories,
    required String goal, // lose/maintain/gain
    MealPlanPreferences preferences = const MealPlanPreferences(),
    int seed = 1,
    String? planIdOverride,
    String? planNameOverride,
  }) {
    final dist = _distribution(goal);
    final breakfastTarget = (targetCalories * dist.$1).round();
    final lunchTarget = (targetCalories * dist.$2).round();
    final dinnerTarget = (targetCalories * dist.$3).round();
    final snackTarget = targetCalories - breakfastTarget - lunchTarget - dinnerTarget;

    final recipes = RecipesDatabase.getAllRecipes();

    // Filter recipes by preferences (simple heuristics via tags)
    final filtered = recipes.where((r) {
      final tags = r.tags.map((t) => t.toLowerCase()).toList();
      if (preferences.vegetarian && !tags.contains('веган') && !tags.contains('вегетарианский')) {
        // allow salads/desserts/breakfast without meat tags
        if (tags.contains('мясо') || tags.contains('курица') || tags.contains('рыба')) return false;
      }
      if (preferences.lowCarb && !(tags.contains('кето') || tags.contains('низкоуглеводный') || tags.contains('белковый'))) {
        // still allow if carbs <= 20g
        if (r.carbs > 20) return false;
      }
      if (preferences.highProtein && r.protein < 18) return false;
      return true;
    }).toList();

    final b = _pickClosest(filtered, category: 'breakfast', target: breakfastTarget, rng: Random(seed + 11));
    final l = _pickClosest(filtered, category: 'lunch', target: lunchTarget, rng: Random(seed + 22));
    final d = _pickClosest(filtered, category: 'dinner', target: dinnerTarget, rng: Random(seed + 33));
    final s = _pickClosest(filtered, category: 'snack', target: snackTarget, rng: Random(seed + 44));

    final meals = <MealPlanItem>[
      _toItem('b', 'breakfast', b),
      _toItem('l', 'lunch', l),
      _toItem('d', 'dinner', d),
      _toItem('s', 'snack', s),
    ];

    final shopping = <String>{
      ...b.ingredients,
      ...l.ingredients,
      ...d.ingredients,
      ...s.ingredients,
    }.toList();

    return [
      MealPlan(
        id: planIdOverride ?? 'recipes_${goal}_${targetCalories}_$seed',
        name: planNameOverride ?? _planName(goal, preferences),
        targetCalories: targetCalories,
        meals: meals,
        shoppingList: shopping,
      ),
    ];
  }

  static MealPlanItem _toItem(String idPrefix, String mealType, Recipe r) {
    return MealPlanItem(
      id: '${idPrefix}_${r.id}',
      mealType: mealType,
      recipeName: r.name,
      recipeId: r.id,
      imageUrl: r.imageUrl,
      steps: r.steps,
      emoji: _emojiForCategory(r.category),
      calories: r.calories,
      protein: r.protein,
      fat: r.fat,
      carbs: r.carbs,
      ingredients: r.ingredients,
    );
  }

  static Recipe _pickClosest(
    List<Recipe> recipes, {
    required String category,
    required int target,
    required Random rng,
  }) {
    final pool = recipes.where((r) => r.category == category).toList();
    final list = pool.isNotEmpty ? pool : recipes;
    list.sort((a, b) => (a.calories - target).abs().compareTo((b.calories - target).abs()));
    // Pick from top-N closest to create variety while staying on target.
    final topN = min(6, list.length);
    return list[rng.nextInt(topN)];
  }

  static (double, double, double) _distribution(String goal) {
    switch (goal) {
      case 'lose':
        return (0.30, 0.35, 0.25);
      case 'gain':
        return (0.25, 0.35, 0.30);
      default:
        return (0.25, 0.35, 0.30);
    }
  }

  static String _planName(String goal, MealPlanPreferences p) {
    final goalName = goal == 'lose' ? 'Дефицит' : (goal == 'gain' ? 'Набор' : 'Поддержание');
    final prefs = <String>[];
    if (p.vegetarian) prefs.add('вегетарианский');
    if (p.lowCarb) prefs.add('низкоуглеводный');
    if (p.highProtein) prefs.add('высокобелковый');
    final suffix = prefs.isEmpty ? '' : ' • ${prefs.join(', ')}';
    return 'Рацион из рецептов • $goalName$suffix';
  }

  static String _emojiForCategory(String category) {
    switch (category) {
      case 'breakfast':
        return '🍳';
      case 'lunch':
        return '🍜';
      case 'dinner':
        return '🍽️';
      case 'snack':
        return '🍎';
      default:
        return '🥗';
    }
  }
}


