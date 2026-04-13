import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/meal_plan.dart';
import '../services/meal_plan_generator.dart';
import '../services/meal_plan_from_recipes.dart';

final mealPlansProvider = StateNotifierProvider<MealPlansNotifier, List<MealPlan>>((ref) {
  return MealPlansNotifier();
});

class MealPlansNotifier extends StateNotifier<List<MealPlan>> {
  MealPlansNotifier() : super([]);

  int _seed = DateTime.now().year * 10000 + DateTime.now().month * 100 + DateTime.now().day;

  void regenerateWithNewSeed(
    int targetCalories, {
    String goal = 'maintain',
    MealPlanPreferences preferences = const MealPlanPreferences(),
  }) {
    _seed = DateTime.now().millisecondsSinceEpoch;
    generatePlans(targetCalories, goal: goal, preferences: preferences);
  }

  void generatePlans(
    int targetCalories, {
    String goal = 'maintain',
    MealPlanPreferences preferences = const MealPlanPreferences(),
  }) {
    final todaySeed = _seed;

    // 1) План из реальных рецептов (связка с Recipes/Diary) — несколько вариантов
    final recipePlans = <MealPlan>[
      ...MealPlanFromRecipes.generate(
        targetCalories: targetCalories,
        goal: goal,
        preferences: preferences,
        seed: todaySeed,
        planIdOverride: 'recipes_${goal}_${targetCalories}_base',
        planNameOverride: '${_goalLabel(goal)} • Сбалансированный',
      ),
    ];

    // Add extra variants for better content out of the box
    recipePlans.addAll(
      MealPlanFromRecipes.generate(
        targetCalories: targetCalories,
        goal: goal,
        preferences: MealPlanPreferences(
          vegetarian: preferences.vegetarian,
          lowCarb: preferences.lowCarb,
          highProtein: true,
        ),
        seed: todaySeed + 7,
        planIdOverride: 'recipes_${goal}_${targetCalories}_high_protein',
        planNameOverride: '${_goalLabel(goal)} • Высокобелковый',
      ),
    );

    recipePlans.addAll(
      MealPlanFromRecipes.generate(
        targetCalories: targetCalories,
        goal: goal,
        preferences: MealPlanPreferences(
          vegetarian: preferences.vegetarian,
          lowCarb: true,
          highProtein: preferences.highProtein,
        ),
        seed: todaySeed + 13,
        planIdOverride: 'recipes_${goal}_${targetCalories}_low_carb',
        planNameOverride: '${_goalLabel(goal)} • Низкоуглеводный',
      ),
    );

    if (!preferences.vegetarian) {
      recipePlans.addAll(
        MealPlanFromRecipes.generate(
          targetCalories: targetCalories,
          goal: goal,
          preferences: MealPlanPreferences(
            vegetarian: true,
            lowCarb: preferences.lowCarb,
            highProtein: preferences.highProtein,
          ),
          seed: todaySeed + 19,
          planIdOverride: 'recipes_${goal}_${targetCalories}_veggie',
          planNameOverride: '${_goalLabel(goal)} • Вегетарианский',
        ),
      );
    }

    // 2) Шаблонные планы с вариативностью
    final templates = MealPlanGenerator.generateMealPlans(targetCalories, seed: todaySeed);

    state = [...recipePlans, ...templates];
  }

  void toggleFavorite(String planId) {
    state = [
      for (final plan in state)
        if (plan.id == planId)
          plan.copyWith(isFavorite: !plan.isFavorite)
        else
          plan,
    ];
  }
}

final selectedMealPlanProvider = StateProvider<MealPlan?>((ref) => null);

String _goalLabel(String goal) {
  switch (goal) {
    case 'lose':
      return 'Дефицит';
    case 'gain':
      return 'Набор';
    default:
      return 'Поддержание';
  }
}



