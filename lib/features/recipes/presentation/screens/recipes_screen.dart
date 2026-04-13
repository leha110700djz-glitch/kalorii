import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/generated_food_image.dart';
import '../../../../core/widgets/network_food_image.dart';
import '../../../../core/data/recipe_image_map.dart';
import '../../providers/recipes_provider.dart';
import '../../models/recipe.dart';

class RecipesScreen extends ConsumerStatefulWidget {
  const RecipesScreen({super.key});

  @override
  ConsumerState<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends ConsumerState<RecipesScreen> {
  final TextEditingController _searchController = TextEditingController();

  final Map<String, String> categories = {
    'all': 'Все',
    'breakfast': 'Завтраки',
    'lunch': 'Обеды',
    'dinner': 'Ужины',
    'snack': 'Перекусы',
    'dessert': 'Десерты',
    'salad': 'Салаты',
  };

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recipes = ref.watch(recipesProvider);
    final selectedCategory = ref.watch(selectedCategoryProvider);

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(
        title: Text(
          'Рецепты',
          style: TextStyle(
            color: AppTheme.getTextPrimary(context),
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppTheme.getSurfaceColor(context),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Поиск
          Padding(
            padding: EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              style: TextStyle(color: AppTheme.getTextPrimary(context)),
              decoration: InputDecoration(
                hintText: 'Поиск рецептов...',
                hintStyle: TextStyle(color: AppTheme.getTextSecondary(context)),
                prefixIcon: Icon(Icons.search, color: AppTheme.getTextSecondary(context)),
                filled: true,
                fillColor: AppTheme.getCardColor(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onChanged: (query) {
                ref.read(recipesProvider.notifier).searchRecipes(query);
              },
            ),
          ),

          // Категории
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 16),
              children: categories.entries.map((entry) {
                final isSelected = selectedCategory == entry.key || 
                                 (selectedCategory == null && entry.key == 'all');
                return Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(entry.value),
                    selected: isSelected,
                    onSelected: (selected) {
                      final category = entry.key == 'all' ? null : entry.key;
                      ref.read(selectedCategoryProvider.notifier).state = category;
                      ref.read(recipesProvider.notifier).filterByCategory(category);
                    },
                    selectedColor: AppTheme.primaryColor,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : AppTheme.getTextPrimary(context),
                      fontWeight: FontWeight.w600,
                    ),
                    backgroundColor: AppTheme.getCardColor(context),
                  ),
                );
              }).toList(),
            ),
          ),

          SizedBox(height: 12),

          // Список рецептов
          Expanded(
            child: recipes.isEmpty
                ? Center(
                    child: Text(
                      'Рецепты не найдены',
                      style: TextStyle(
                        color: AppTheme.getTextSecondary(context),
                        fontSize: 16,
                      ),
                    ),
                  )
                : GridView.builder(
                    padding: EdgeInsets.all(16),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.75,
                    ),
                    itemCount: recipes.length,
                    itemBuilder: (context, index) {
                      final recipe = recipes[index];
                      return _buildRecipeCard(recipe);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecipeCard(Recipe recipe) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.getCardColor(context),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        boxShadow: AppTheme.shadowCard,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          onTap: () => _showRecipeDetails(recipe),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Изображение
              Container(
                height: 120,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(AppTheme.radiusMd),
                  ),
                ),
                child: Center(
                  child: _RecipeCover(
                    id: recipe.id,
                    title: recipe.name,
                    category: recipe.category,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(AppTheme.radiusMd)),
                  ),
                ),
              ),

              // Информация
              Expanded(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recipe.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.getTextPrimary(context),
                        ),
                      ),
                      SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.access_time, size: 14, color: AppTheme.getTextSecondary(context)),
                          SizedBox(width: 4),
                          Text(
                            '${recipe.cookingTime} мин',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.getTextSecondary(context),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 4),
                      Text(
                        '${recipe.calories} ккал',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.calorieColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Spacer(),
                      _buildDifficultyBadge(recipe.difficulty),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // No longer used (we render a generated, legal, offline cover image instead)
  String _placeholderForCategory(String category) => '';

  Widget _buildDifficultyBadge(String difficulty) {
    Color color;
    String text;
    switch (difficulty) {
      case 'easy':
        color = Colors.green;
        text = 'Легко';
        break;
      case 'medium':
        color = Colors.orange;
        text = 'Средне';
        break;
      case 'hard':
        color = Colors.red;
        text = 'Сложно';
        break;
      default:
        color = Colors.grey;
        text = difficulty;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  void _showRecipeDetails(Recipe recipe) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        builder: (context, scrollController) => Container(
          decoration: BoxDecoration(
            color: AppTheme.backgroundColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: ListView(
            controller: scrollController,
            padding: EdgeInsets.all(20),
            children: [
              _RecipeCover(
                id: recipe.id,
                title: recipe.name,
                category: recipe.category,
                height: 180,
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              ),
              const SizedBox(height: 14),
              // Заголовок
              Row(
                children: [
                  Expanded(
                    child: Text(
                      recipe.name,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      recipe.isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: recipe.isFavorite ? Colors.red : AppTheme.textSecondary,
                    ),
                    onPressed: () {
                      ref.read(recipesProvider.notifier).toggleFavorite(recipe.id);
                    },
                  ),
                  IconButton(
                    icon: Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),

              SizedBox(height: 12),

              // КБЖУ
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNutrientInfo('${recipe.calories}', 'ккал', AppTheme.calorieColor),
                  _buildNutrientInfo('${recipe.protein.toInt()}г', 'Белки', AppTheme.proteinColor),
                  _buildNutrientInfo('${recipe.fat.toInt()}г', 'Жиры', AppTheme.fatColor),
                  _buildNutrientInfo('${recipe.carbs.toInt()}г', 'Углеводы', AppTheme.carbsColor),
                ],
              ),

              SizedBox(height: 20),

              // Время и сложность
              Row(
                children: [
                  Icon(Icons.access_time, color: AppTheme.textSecondary),
                  SizedBox(width: 8),
                  Text(
                    '${recipe.cookingTime} минут',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                  SizedBox(width: 20),
                  _buildDifficultyBadge(recipe.difficulty),
                ],
              ),

              SizedBox(height: 20),

              // Ингредиенты
              Row(
                children: [
                  const Icon(Icons.list_alt_rounded, color: AppTheme.primaryColor),
                  const SizedBox(width: 8),
                  Text(
                    'Ингредиенты',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              ...recipe.ingredients.map((ingredient) => Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Icon(Icons.check_circle_outline, size: 20, color: AppTheme.primaryColor),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            ingredient,
                            style: TextStyle(
                              fontSize: 14,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )),

              SizedBox(height: 20),

              // Шаги приготовления
              Row(
                children: [
                  const Icon(Icons.restaurant_rounded, color: AppTheme.primaryColor),
                  const SizedBox(width: 8),
                  Text(
                    'Приготовление',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              ...recipe.steps.asMap().entries.map((entry) {
                final index = entry.key;
                final step = entry.value;
                return Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          step,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppTheme.textPrimary,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),

              SizedBox(height: 20),

              // Кнопка "Добавить в дневник"
              ElevatedButton.icon(
                onPressed: () {
                  // TODO: Добавить рецепт в дневник питания
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Рецепт добавлен в дневник!')),
                  );
                },
                icon: Icon(Icons.add),
                label: Text('Добавить в дневник питания'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNutrientInfo(String value, String label, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _RecipeCover extends StatelessWidget {
  final String id;
  final String title;
  final String category;
  final double? height;
  final BorderRadius borderRadius;

  const _RecipeCover({
    required this.id,
    required this.title,
    required this.category,
    required this.borderRadius,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final asset = recipeImageAssets[id];
    if (asset != null) {
      return ClipRRect(
        borderRadius: borderRadius,
        child: SizedBox(
          width: double.infinity,
          height: height,
          child: Image.asset(
            asset,
            fit: BoxFit.cover,
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: NetworkFoodImage(
          name: title,
          category: category,
          size: height ?? 120,
          borderRadius: 0,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}