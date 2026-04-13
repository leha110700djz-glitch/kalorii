import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../home/providers/nutrition_provider.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/storage/local_storage.dart';
import '../../providers/meal_plan_provider.dart';
import '../../models/meal_plan.dart';
import '../../services/meal_plan_from_recipes.dart';
import '../../../../core/widgets/food_icon.dart';
import '../../../../core/widgets/generated_food_image.dart';

// ── Plan type enum for the chip selector ──
enum PlanType {
  balanced,
  lowCarb,
  highProtein,
  vegetarian,
  mediterranean,
}

extension PlanTypeExt on PlanType {
  String get label {
    switch (this) {
      case PlanType.balanced:
        return 'Сбалансированный';
      case PlanType.lowCarb:
        return 'Низкоуглеводный';
      case PlanType.highProtein:
        return 'Высокобелковый';
      case PlanType.vegetarian:
        return 'Вегетарианский';
      case PlanType.mediterranean:
        return 'Средиземноморский';
    }
  }

  String get planId {
    switch (this) {
      case PlanType.balanced:
        return 'balanced';
      case PlanType.lowCarb:
        return 'low_carb';
      case PlanType.highProtein:
        return 'high_protein';
      case PlanType.vegetarian:
        return 'vegetarian';
      case PlanType.mediterranean:
        return 'mediterranean';
    }
  }

  String get emoji {
    switch (this) {
      case PlanType.balanced:
        return '\u2696\uFE0F';
      case PlanType.lowCarb:
        return '\u{1F96C}';
      case PlanType.highProtein:
        return '\u{1F4AA}';
      case PlanType.vegetarian:
        return '\u{1F331}';
      case PlanType.mediterranean:
        return '\u{1F3D6}\uFE0F';
    }
  }
}

class MealPlanScreen extends ConsumerStatefulWidget {
  const MealPlanScreen({super.key});

  @override
  ConsumerState<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends ConsumerState<MealPlanScreen> {
  int targetCalories = 2000;
  MealPlanPreferences preferences = const MealPlanPreferences();
  PlanType _selectedPlanType = PlanType.balanced;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = ref.read(authStateProvider).user;
      final draft = LocalStorage.getProfileDraft();
      final src = user ?? draft ?? <String, dynamic>{};
      final userTarget = (src['target_calories'] as int?) ?? 2000;
      final goal = (src['goal']?.toString()) ?? 'maintain';
      setState(() => targetCalories = userTarget);
      ref.read(mealPlansProvider.notifier).generatePlans(
            userTarget,
            goal: goal,
            preferences: preferences,
          );
    });
  }

  MealPlan? get _currentPlan {
    final plans = ref.watch(mealPlansProvider);
    if (plans.isEmpty) return null;
    // Find a plan whose id contains the selected plan type's planId
    final match = plans.where(
      (p) => p.id.contains(_selectedPlanType.planId),
    );
    return match.isNotEmpty ? match.first : plans.first;
  }

  @override
  Widget build(BuildContext context) {
    final mealPlans = ref.watch(mealPlansProvider);
    final plan = _currentPlan;

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(
        title: Text(
          'Рацион на день',
          style: TextStyle(
            color: AppTheme.getTextPrimary(context),
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppTheme.getSurfaceColor(context),
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _showPreferences,
            icon: const Icon(Icons.tune),
            tooltip: 'Предпочтения',
          ),
        ],
      ),
      body: mealPlans.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                // ── Generate new plan button ──
                _buildGenerateButton(),
                const SizedBox(height: 16),

                // ── Plan type chips ──
                _buildPlanTypeChips(),
                const SizedBox(height: 16),

                // ── Daily summary card ──
                if (plan != null) _buildDailySummaryCard(plan),
                const SizedBox(height: 20),

                // ── Meals header ──
                Row(
                  children: [
                    Icon(Icons.restaurant_menu,
                        size: 20, color: AppTheme.primaryColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        plan?.name ?? 'Рацион',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.getTextPrimary(context),
                        ),
                      ),
                    ),
                    if (plan != null)
                      IconButton(
                        icon: Icon(
                          plan.isFavorite
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color:
                              plan.isFavorite ? Colors.red : AppTheme.textSecondary,
                          size: 22,
                        ),
                        onPressed: () {
                          ref
                              .read(mealPlansProvider.notifier)
                              .toggleFavorite(plan.id);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                // ── Individual meal cards ──
                if (plan != null)
                  ...plan.meals.map((meal) => _buildMealCard(meal, plan)),

                const SizedBox(height: 16),

                // ── Add all to diary ──
                if (plan != null) _buildAddAllButton(plan),
              ],
            ),
    );
  }

  // ──────────────────────────────────────────────────────────────────
  // Generate new plan button
  // ──────────────────────────────────────────────────────────────────
  Widget _buildGenerateButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          final user = ref.read(authStateProvider).user;
          final goal = (user?['goal']?.toString()) ?? 'maintain';
          ref.read(mealPlansProvider.notifier).regenerateWithNewSeed(
                targetCalories,
                goal: goal,
                preferences: preferences,
              );
        },
        icon: const Icon(Icons.refresh_rounded, size: 20),
        label: const Text(
          'Сгенерировать новый рацион',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
          elevation: 0,
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────
  // Plan type horizontal chips
  // ──────────────────────────────────────────────────────────────────
  Widget _buildPlanTypeChips() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: PlanType.values.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final type = PlanType.values[index];
          final selected = type == _selectedPlanType;
          return ChoiceChip(
            label: Text(type.label),
            selected: selected,
            onSelected: (_) => setState(() => _selectedPlanType = type),
            selectedColor: AppTheme.primaryColor,
            backgroundColor: AppTheme.getCardColor(context),
            labelStyle: TextStyle(
              color: selected ? Colors.white : AppTheme.getTextSecondary(context),
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 13,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: selected
                    ? AppTheme.primaryColor
                    : AppTheme.getTextSecondary(context).withValues(alpha: 0.2),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
          );
        },
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────
  // Daily summary card (total calories + macros)
  // ──────────────────────────────────────────────────────────────────
  Widget _buildDailySummaryCard(MealPlan plan) {
    final totalCal = plan.meals.fold(0, (s, m) => s + m.calories);
    final totalP =
        plan.meals.fold(0.0, (s, m) => s + m.protein);
    final totalF =
        plan.meals.fold(0.0, (s, m) => s + m.fat);
    final totalC =
        plan.meals.fold(0.0, (s, m) => s + m.carbs);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppTheme.premiumLinearGradient,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        boxShadow: AppTheme.shadowCard,
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Итого за день',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$totalCal ккал',
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Цель',
                    style: TextStyle(fontSize: 12, color: Colors.white54),
                  ),
                  const SizedBox(height: 2),
                  GestureDetector(
                    onTap: _showCaloriesDialog,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$targetCalories ккал',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.edit, size: 14, color: Colors.white70),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Macro badges row
          Row(
            children: [
              _buildSummaryMacroBadge(
                'Б',
                '${totalP.round()}г',
                AppTheme.proteinColor,
              ),
              const SizedBox(width: 8),
              _buildSummaryMacroBadge(
                'Ж',
                '${totalF.round()}г',
                AppTheme.fatColor,
              ),
              const SizedBox(width: 8),
              _buildSummaryMacroBadge(
                'У',
                '${totalC.round()}г',
                AppTheme.carbsColor,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryMacroBadge(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────
  // Meal card — visual, with emoji, description, macros, add button
  // ──────────────────────────────────────────────────────────────────
  Widget _buildMealCard(MealPlanItem meal, MealPlan plan) {
    final emoji = _getMealTypeEmoji(meal.mealType);
    final typeLabel = _getMealTypeLabel(meal.mealType);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppTheme.getCardColor(context),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        boxShadow: AppTheme.shadowSm,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header row: emoji + type + calories ──
            Row(
              children: [
                // Meal type badge with emoji
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _getMealTypeColor(meal.mealType).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(emoji, style: const TextStyle(fontSize: 16)),
                      const SizedBox(width: 6),
                      Text(
                        typeLabel,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _getMealTypeColor(meal.mealType),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                // Calorie count prominent
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.calorieColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${meal.calories} ккал',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.calorieColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // ── Food image + name ──
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 56,
                  height: 56,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    child: GeneratedFoodImage(
                      title: meal.recipeName,
                      category: meal.mealType,
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meal.recipeName,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.getTextPrimary(context),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        meal.ingredients.take(3).join(', '),
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.getTextSecondary(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // ── Colored macro badges ──
            Row(
              children: [
                _buildNutrientBadge(
                    'Б ${meal.protein.toStringAsFixed(0)}г', AppTheme.proteinColor),
                const SizedBox(width: 6),
                _buildNutrientBadge(
                    'Ж ${meal.fat.toStringAsFixed(0)}г', AppTheme.fatColor),
                const SizedBox(width: 6),
                _buildNutrientBadge(
                    'У ${meal.carbs.toStringAsFixed(0)}г', AppTheme.carbsColor),
                const Spacer(),
                // "Добавить" button
                SizedBox(
                  height: 32,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      ref.read(nutritionProvider.notifier).addCustomEntry(
                            name: meal.recipeName,
                            category: meal.mealType,
                            icon: FoodIcon.assetForCategory(meal.mealType),
                            calories: meal.calories,
                            proteins: meal.protein.round(),
                            fats: meal.fat.round(),
                            carbs: meal.carbs.round(),
                            mealType: meal.mealType,
                          );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Добавлено: ${meal.recipeName}'),
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text('Добавить',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────
  // Add all meals to diary
  // ──────────────────────────────────────────────────────────────────
  Widget _buildAddAllButton(MealPlan plan) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border:
            Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          const Icon(Icons.receipt_long, size: 20, color: AppTheme.primaryColor),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Добавить весь рацион в дневник',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              for (final m in plan.meals) {
                ref.read(nutritionProvider.notifier).addCustomEntry(
                      name: m.recipeName,
                      category: m.mealType,
                      icon: FoodIcon.assetForCategory(m.mealType),
                      calories: m.calories,
                      proteins: m.protein.round(),
                      fats: m.fat.round(),
                      carbs: m.carbs.round(),
                      mealType: m.mealType,
                    );
              }
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Весь рацион добавлен в дневник'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              elevation: 0,
            ),
            child: const Text('Добавить всё'),
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────
  // Helpers
  // ──────────────────────────────────────────────────────────────────

  Widget _buildNutrientBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  String _getMealTypeLabel(String type) {
    switch (type) {
      case 'breakfast':
        return 'Завтрак';
      case 'lunch':
        return 'Обед';
      case 'dinner':
        return 'Ужин';
      case 'snack':
        return 'Перекус';
      default:
        return type;
    }
  }

  String _getMealTypeEmoji(String type) {
    switch (type) {
      case 'breakfast':
        return '\u2615'; // coffee
      case 'lunch':
        return '\u{1F372}'; // pot of food
      case 'dinner':
        return '\u{1F37D}\uFE0F'; // plate
      case 'snack':
        return '\u{1F34E}'; // apple
      default:
        return '\u{1F37D}\uFE0F';
    }
  }

  Color _getMealTypeColor(String type) {
    switch (type) {
      case 'breakfast':
        return const Color(0xFFF59E0B); // amber
      case 'lunch':
        return AppTheme.primaryColor;
      case 'dinner':
        return const Color(0xFF8B5CF6); // purple
      case 'snack':
        return const Color(0xFF06B6D4); // cyan
      default:
        return AppTheme.primaryColor;
    }
  }

  // ──────────────────────────────────────────────────────────────────
  // Dialogs
  // ──────────────────────────────────────────────────────────────────

  void _showCaloriesDialog() {
    final controller = TextEditingController(text: targetCalories.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Целевая калорийность'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Калории (ккал)',
            hintText: '2000',
          ),
          autofocus: true,
          onSubmitted: (value) => _applyCalories(ctx, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () => _applyCalories(ctx, controller.text),
            child: const Text('Применить'),
          ),
        ],
      ),
    );
  }

  void _applyCalories(BuildContext ctx, String value) {
    final calories = int.tryParse(value);
    if (calories != null && calories > 0) {
      setState(() => targetCalories = calories);
      final user = ref.read(authStateProvider).user;
      final goal = (user?['goal']?.toString()) ?? 'maintain';
      ref.read(mealPlansProvider.notifier).generatePlans(
            calories,
            goal: goal,
            preferences: preferences,
          );
      Navigator.pop(ctx);
    }
  }

  void _showPreferences() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (context) {
        var local = preferences;
        return StatefulBuilder(
          builder: (context, setLocal) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Предпочтения',
                      style:
                          TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    value: local.vegetarian,
                    onChanged: (v) => setLocal(() => local = MealPlanPreferences(
                          vegetarian: v,
                          lowCarb: local.lowCarb,
                          highProtein: local.highProtein,
                        )),
                    title: const Text('Вегетарианский'),
                  ),
                  SwitchListTile(
                    value: local.lowCarb,
                    onChanged: (v) => setLocal(() => local = MealPlanPreferences(
                          vegetarian: local.vegetarian,
                          lowCarb: v,
                          highProtein: local.highProtein,
                        )),
                    title: const Text('Низкоуглеводный'),
                  ),
                  SwitchListTile(
                    value: local.highProtein,
                    onChanged: (v) => setLocal(() => local = MealPlanPreferences(
                          vegetarian: local.vegetarian,
                          lowCarb: local.lowCarb,
                          highProtein: v,
                        )),
                    title: const Text('Высокобелковый'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Отмена'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            setState(() => preferences = local);
                            final user = ref.read(authStateProvider).user;
                            final goal =
                                (user?['goal']?.toString()) ?? 'maintain';
                            ref
                                .read(mealPlansProvider.notifier)
                                .generatePlans(
                                  targetCalories,
                                  goal: goal,
                                  preferences: preferences,
                                );
                            Navigator.pop(context);
                          },
                          child: const Text('Применить'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
