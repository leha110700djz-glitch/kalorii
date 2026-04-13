class Recipe {
  final String id;
  final String name;
  final String category;
  final int calories;
  final double protein;
  final double fat;
  final double carbs;
  final int cookingTime;
  final String difficulty;
  final List<String> ingredients;
  final List<String> steps;
  final String imageUrl;
  final bool isFavorite;
  final List<String> tags;

  const Recipe({
    required this.id,
    required this.name,
    required this.category,
    required this.calories,
    required this.protein,
    required this.fat,
    required this.carbs,
    required this.cookingTime,
    required this.difficulty,
    required this.ingredients,
    required this.steps,
    required this.imageUrl,
    this.isFavorite = false,
    this.tags = const [],
  });

  Recipe copyWith({
    String? id,
    String? name,
    String? category,
    int? calories,
    double? protein,
    double? fat,
    double? carbs,
    int? cookingTime,
    String? difficulty,
    List<String>? ingredients,
    List<String>? steps,
    String? imageUrl,
    bool? isFavorite,
    List<String>? tags,
  }) {
    return Recipe(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      fat: fat ?? this.fat,
      carbs: carbs ?? this.carbs,
      cookingTime: cookingTime ?? this.cookingTime,
      difficulty: difficulty ?? this.difficulty,
      ingredients: ingredients ?? this.ingredients,
      steps: steps ?? this.steps,
      imageUrl: imageUrl ?? this.imageUrl,
      isFavorite: isFavorite ?? this.isFavorite,
      tags: tags ?? this.tags,
    );
  }
}
