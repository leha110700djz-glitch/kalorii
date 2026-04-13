class MealPlan {
  final String id;
  final String name;
  final int targetCalories;
  final List<MealPlanItem> meals;
  final List<String> shoppingList;
  final bool isFavorite;

  const MealPlan({
    required this.id,
    required this.name,
    required this.targetCalories,
    required this.meals,
    required this.shoppingList,
    this.isFavorite = false,
  });

  MealPlan copyWith({
    String? id,
    String? name,
    int? targetCalories,
    List<MealPlanItem>? meals,
    List<String>? shoppingList,
    bool? isFavorite,
  }) {
    return MealPlan(
      id: id ?? this.id,
      name: name ?? this.name,
      targetCalories: targetCalories ?? this.targetCalories,
      meals: meals ?? this.meals,
      shoppingList: shoppingList ?? this.shoppingList,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}

class MealPlanItem {
  final String id;
  final String mealType;
  final String recipeName;
  final String? recipeId;
  final String? imageUrl;
  final List<String>? steps;
  final String? emoji;
  final int calories;
  final double protein;
  final double fat;
  final double carbs;
  final List<String> ingredients;

  const MealPlanItem({
    required this.id,
    required this.mealType,
    required this.recipeName,
    this.recipeId,
    this.imageUrl,
    this.steps,
    this.emoji,
    required this.calories,
    required this.protein,
    required this.fat,
    required this.carbs,
    required this.ingredients,
  });
}
