import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/recipe.dart';
import '../../../core/data/recipes_database.dart';

final recipesProvider = StateNotifierProvider<RecipesNotifier, List<Recipe>>((ref) {
  return RecipesNotifier();
});

class RecipesNotifier extends StateNotifier<List<Recipe>> {
  RecipesNotifier() : super(RecipesDatabase.getAllRecipes());

  void filterByCategory(String? category) {
    if (category == null || category.isEmpty) {
      state = RecipesDatabase.getAllRecipes();
    } else {
      state = RecipesDatabase.getByCategory(category);
    }
  }

  void searchRecipes(String query) {
    if (query.isEmpty) {
      state = RecipesDatabase.getAllRecipes();
    } else {
      state = RecipesDatabase.searchRecipes(query);
    }
  }

  void toggleFavorite(String recipeId) {
    state = [
      for (final recipe in state)
        if (recipe.id == recipeId)
          recipe.copyWith(isFavorite: !recipe.isFavorite)
        else
          recipe,
    ];
  }
}

final selectedCategoryProvider = StateProvider<String?>((ref) => null);
final searchQueryProvider = StateProvider<String>((ref) => '');



