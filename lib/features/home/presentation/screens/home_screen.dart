import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/storage/local_storage.dart';
import '../../providers/nutrition_provider.dart';
import '../../../../core/widgets/app_icon_badge.dart';
import '../../../../core/widgets/food_icon.dart';
import '../../../../core/widgets/network_food_image.dart';
import '../../../subscription/providers/subscription_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final nutritionState = ref.watch(nutritionProvider);
    final user = authState.user;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Prefer backend user, fallback to locally saved draft (works before account creation)
    final draft = LocalStorage.getProfileDraft();
    final src = (user ?? draft ?? <String, dynamic>{});

    final targetCal = (src['target_calories'] ?? 2000) as int;
    final targetP = (src['target_proteins'] ?? 150) as int;
    final targetF = (src['target_fats'] ?? 65) as int;
    final targetC = (src['target_carbs'] ?? 250) as int;
    final targetWater = (src['target_water'] ?? 2000) as int;
    final currentWeight = (src['weight'] ?? 0.0) as double;
    final targetWeight = (src['target_weight'] ?? currentWeight) as double;
    
    final currentCal = nutritionState.totalCalories;
    final currentP = nutritionState.totalProteins;
    final currentF = nutritionState.totalFats;
    final currentC = nutritionState.totalCarbs;
    final currentWater = nutritionState.totalWater;
    
    final progress = (currentCal / targetCal).clamp(0.0, 1.0);
    final remaining = targetCal - currentCal;

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              _buildHeader(context, user),

              const SizedBox(height: 12),

              // Trial banner
              _buildTrialBanner(context, ref),

              const SizedBox(height: 16),
              
              // Weight progress card (if goal is set)
              if (targetWeight != currentWeight && targetWeight > 0)
                _buildWeightProgressCard(context, isDark, currentWeight, targetWeight),
              
              if (targetWeight != currentWeight && targetWeight > 0)
                const SizedBox(height: 16),
              
              // Main calorie progress card
              _buildCalorieCard(
                context,
                isDark,
                currentCal,
                targetCal,
                progress,
                remaining,
                currentP,
                targetP,
                currentF,
                targetF,
                currentC,
                targetC,
              ),
              
              const SizedBox(height: 16),
              
              // Water tracker
              _buildWaterCard(context, ref, isDark, currentWater, targetWater),
              
              const SizedBox(height: 24),
              
              // Quick actions
              _buildQuickActions(context, isDark, targetCal),
              
              const SizedBox(height: 24),
              
              // Today's meals header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Дневник питания',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  TextButton.icon(
                    onPressed: () => context.push('/diary'),
                    icon: const Icon(Icons.history, size: 18),
                    label: const Text('История'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.primaryColor,
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 12),
              
              // Meal groups
              if (nutritionState.entries.isEmpty)
                _buildEmptyDiary(context, isDark)
              else
                _buildMealsList(context, isDark, nutritionState.entries, ref),
              
              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
      floatingActionButton: _buildFAB(context, isDark),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildTrialBanner(BuildContext context, WidgetRef ref) {
    final sub = ref.watch(subscriptionProvider);
    if (sub.hasPaidSubscription) return const SizedBox.shrink();

    if (sub.isTrialActive) {
      final days = sub.trialDaysRemaining;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          gradient: AppTheme.premiumLinearGradient,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const Icon(Icons.star_rounded, color: Colors.white, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Бесплатный период: $days ${_daysWord(days)} осталось',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
              ),
            ),
          ],
        ),
      );
    }

    // Trial expired
    return GestureDetector(
      onTap: () => context.push('/paywall'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.warning.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.warning.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.lock_outline, color: AppTheme.warning, size: 22),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Пробный период закончился. Подпишитесь для полного доступа',
                style: TextStyle(color: AppTheme.warning, fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
            const Icon(Icons.chevron_right, color: AppTheme.warning),
          ],
        ),
      ),
    );
  }

  String _daysWord(int n) {
    final mod10 = n % 10;
    final mod100 = n % 100;
    if (mod100 >= 11 && mod100 <= 19) return 'дней';
    if (mod10 == 1) return 'день';
    if (mod10 >= 2 && mod10 <= 4) return 'дня';
    return 'дней';
  }

  Widget _buildHeader(BuildContext context, Map<String, dynamic>? user) {
    return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat('EEEE, d MMMM', 'ru').format(DateTime.now()),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppTheme.getTextMuted(context),
              ),
                      ),
                      const SizedBox(height: 4),
            Row(
              children: [
                      Text(
                  'Привет${user?['name'] != null ? ', ${user!['name']}' : ''}!',
                        style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(width: 8),
                const Text('👋', style: TextStyle(fontSize: 24)),
              ],
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () => context.push('/paywall'),
                    child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
              gradient: AppTheme.premiumLinearGradient,
                        borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryColor.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.star, size: 16, color: Colors.white),
                          SizedBox(width: 4),
                          Text(
                            'PRO',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                    letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
    );
  }

  Widget _buildWeightProgressCard(
    BuildContext context,
    bool isDark,
    double currentWeight,
    double targetWeight,
  ) {
    final diff = currentWeight - targetWeight;
    final isLosing = diff > 0;
    final progressPercent = isLosing
        ? (1 - (diff.abs() / (currentWeight * 0.2))).clamp(0.0, 1.0)
        : (1 - (diff.abs() / (targetWeight * 0.2))).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryColor.withValues(alpha: 0.1),
            AppTheme.secondaryColor.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          // Progress circle
          SizedBox(
            width: 50,
            height: 50,
            child: CircularPercentIndicator(
              radius: 25,
              lineWidth: 4,
              percent: progressPercent,
              center: Icon(
                isLosing ? Icons.trending_down_rounded : Icons.trending_up_rounded,
                size: 18,
                color: AppTheme.primaryColor,
              ),
              progressColor: AppTheme.primaryColor,
              backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
              circularStrokeCap: CircularStrokeCap.round,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Прогресс к цели',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      '${currentWeight.toStringAsFixed(1)} кг',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(Icons.arrow_forward, size: 14, color: AppTheme.primaryColor),
                    ),
                    Text(
                      '${targetWeight.toStringAsFixed(1)} кг',
                      style: const TextStyle(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => context.push('/goals'),
            child: const Text('Изменить'),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalorieCard(
    BuildContext context,
    bool isDark,
    int currentCal,
    int targetCal,
    double progress,
    int remaining,
    int currentP,
    int targetP,
    int currentF,
    int targetF,
    int currentC,
    int targetC,
  ) {
    return Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(color: AppTheme.getBorderColor(context)),
        boxShadow: AppTheme.shadowMd,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
              // Circular progress
                        CircularPercentIndicator(
                          radius: 70,
                lineWidth: 10,
                          percent: progress,
                animation: true,
                animationDuration: 800,
                          center: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '${(progress * 100).round()}%',
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                  color: AppTheme.primaryColor,
                                ),
                              ),
                    Text(
                                'цели',
                                style: TextStyle(
                                  fontSize: 12,
                        color: AppTheme.getTextMuted(context),
                                ),
                              ),
                            ],
                          ),
                          progressColor: AppTheme.primaryColor,
                backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
                          circularStrokeCap: CircularStrokeCap.round,
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '$currentCal',
                                style: const TextStyle(
                            fontSize: 42,
                                  fontWeight: FontWeight.w900,
                            height: 1,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6, left: 4),
                          child: Text(
                            'ккал',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppTheme.getTextMuted(context),
                            ),
                                ),
                              ),
                      ],
                    ),
                    const SizedBox(height: 4),
                              Text(
                                'из $targetCal ккал',
                      style: TextStyle(
                        color: AppTheme.getTextSecondary(context),
                        fontSize: 14,
                                ),
                              ),
                    const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12, 
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: remaining > 0 
                                    ? AppTheme.success.withValues(alpha: 0.1)
                                    : AppTheme.error.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            remaining > 0 ? Icons.check_circle : Icons.warning,
                            size: 14,
                            color: remaining > 0 ? AppTheme.success : AppTheme.error,
                          ),
                          const SizedBox(width: 4),
                          Text(
                                  remaining > 0 
                                    ? 'Осталось $remaining ккал'
                                    : 'Превышено на ${-remaining} ккал',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                              color: remaining > 0 ? AppTheme.success : AppTheme.error,
                                  ),
                          ),
                        ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // Macros
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark 
                  ? Colors.white.withValues(alpha: 0.03) 
                  : Colors.grey.shade50,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: Row(
                      children: [
                        _MacroItem(
                          emoji: '🥩',
                          label: 'Белки',
                          current: currentP,
                          target: targetP,
                          unit: 'г',
                  color: AppTheme.proteinColor,
                        ),
                        _MacroItem(
                          emoji: '🥑',
                          label: 'Жиры',
                          current: currentF,
                          target: targetF,
                          unit: 'г',
                  color: AppTheme.fatColor,
                        ),
                        _MacroItem(
                          emoji: '🍞',
                          label: 'Углев.',
                          current: currentC,
                          target: targetC,
                          unit: 'г',
                  color: AppTheme.carbsColor,
                        ),
                      ],
            ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildWaterCard(
    BuildContext context,
    WidgetRef ref,
    bool isDark,
    int currentWater,
    int targetWater,
  ) {
    final waterProgress = (currentWater / targetWater).clamp(0.0, 1.0);

    return GestureDetector(
      onTap: () => context.push('/water'),
      child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.getBorderColor(context)),
        boxShadow: AppTheme.shadowSm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.waterColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.water_drop_rounded, size: 20, color: AppTheme.waterColor),
                  ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Вода',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  '$currentWater / $targetWater мл',
                        style: TextStyle(
                          color: AppTheme.getTextMuted(context),
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            _WaterButton(
                              label: '+150',
                              onTap: () => ref.read(nutritionProvider.notifier).addWater(150),
                            ),
                            const SizedBox(width: 8),
                            _WaterButton(
                              label: '+250',
                              onTap: () => ref.read(nutritionProvider.notifier).addWater(250),
                            ),
                          ],
                        ),
                      ],
                    ),
          const SizedBox(height: 16),
          Stack(
            children: [
              Container(
                height: 10,
                decoration: BoxDecoration(
                  color: AppTheme.waterColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: 10,
                width: MediaQuery.of(context).size.width * 0.85 * waterProgress,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.waterColor,
                      AppTheme.waterColor.withValues(alpha: 0.7),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ],
                ),
          const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                '${(waterProgress * 100).round()}% выполнено',
                style: TextStyle(
                  color: AppTheme.getTextMuted(context),
                  fontSize: 12,
                ),
                  ),
              Text(
                '${((targetWater - currentWater) / 250).ceil()} стаканов осталось',
                style: TextStyle(
                  color: AppTheme.getTextMuted(context),
                  fontSize: 12,
                    ),
                  ),
                ],
              ),
        ],
      ),
    ),
    );
  }

  Widget _buildQuickActions(BuildContext context, bool isDark, int targetCal) {
    // "Form-like" rows to avoid layout shifts and feel like iOS settings / Pinterest UI.
    return Column(
      children: [
        _QuickActionRow(
          icon: Icons.camera_alt_rounded,
          title: 'AI Сканер',
          subtitle: 'Распознавание по фото',
          onTap: () => context.push('/scanner'),
        ),
        const SizedBox(height: 10),
        _QuickActionRow(
          icon: Icons.menu_book_rounded,
          title: 'Рецепты',
          subtitle: 'Под цели и калораж',
          onTap: () => context.push('/recipes'),
        ),
        const SizedBox(height: 10),
        _QuickActionRow(
          icon: Icons.track_changes_rounded,
          title: 'Цели',
          subtitle: 'Калории и параметры',
          onTap: () => context.push('/goals'),
        ),
        const SizedBox(height: 10),
        _QuickActionRow(
          icon: Icons.restaurant_menu_rounded,
          title: 'Рацион',
          subtitle: '$targetCal ккал/день',
          onTap: () => context.push('/meal-plan'),
        ),
        const SizedBox(height: 10),
        _QuickActionRow(
          icon: Icons.auto_stories_rounded,
          title: 'Полезные статьи',
          subtitle: 'Советы по питанию',
          onTap: () => context.push('/articles'),
        ),
      ],
    );
  }

  Widget _buildEmptyDiary(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(40),
                  decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(
          color: AppTheme.getBorderColor(context),
          style: BorderStyle.solid,
        ),
                  ),
                    child: Column(
                      children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Center(child: FoodIcon(category: 'dinner', size: 42, withBackground: false)),
          ),
          const SizedBox(height: 16),
                        const Text(
            'Дневник пуст',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
                        ),
          const SizedBox(height: 8),
                        Text(
            'Добавьте первый приём пищи,\nчтобы начать отслеживание',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.getTextMuted(context),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => context.push('/add-food'),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Добавить еду'),
                        ),
                      ],
                    ),
    );
  }

  Widget _buildMealsList(
    BuildContext context,
    bool isDark,
    List<Map<String, dynamic>> entries,
    WidgetRef ref,
  ) {
    // Group entries by meal type based on time
    final breakfast = <Map<String, dynamic>>[];
    final lunch = <Map<String, dynamic>>[];
    final dinner = <Map<String, dynamic>>[];
    final snacks = <Map<String, dynamic>>[];
    
    for (final entry in entries) {
      final time = entry['time'] as String? ?? '12:00';
      final hour = int.tryParse(time.split(':')[0]) ?? 12;
      
      if (hour >= 6 && hour < 11) {
        breakfast.add(entry);
      } else if (hour >= 11 && hour < 15) {
        lunch.add(entry);
      } else if (hour >= 15 && hour < 20) {
        dinner.add(entry);
      } else {
        snacks.add(entry);
      }
    }

    return Column(
      children: [
        if (breakfast.isNotEmpty)
          _MealGroup(
            icon: Icons.wb_twilight_rounded,
            title: 'Завтрак',
            entries: breakfast,
            isDark: isDark,
            onDelete: (id) => ref.read(nutritionProvider.notifier).removeEntry(id),
          ),
        if (lunch.isNotEmpty)
          _MealGroup(
            icon: Icons.wb_sunny_rounded,
            title: 'Обед',
            entries: lunch,
            isDark: isDark,
            onDelete: (id) => ref.read(nutritionProvider.notifier).removeEntry(id),
          ),
        if (dinner.isNotEmpty)
          _MealGroup(
            icon: Icons.nightlight_round,
            title: 'Ужин',
            entries: dinner,
            isDark: isDark,
            onDelete: (id) => ref.read(nutritionProvider.notifier).removeEntry(id),
      ),
        if (snacks.isNotEmpty)
          _MealGroup(
            icon: Icons.cookie_rounded,
            title: 'Перекусы',
            entries: snacks,
            isDark: isDark,
            onDelete: (id) => ref.read(nutritionProvider.notifier).removeEntry(id),
          ),
      ],
    );
  }

  Widget _buildFAB(BuildContext context, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        boxShadow: AppTheme.shadowPrimary,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
      ),
      child: FloatingActionButton.extended(
        onPressed: () => _showAddOptions(context),
        backgroundColor: AppTheme.primaryColor,
        elevation: 0,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Добавить еду',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  void _showAddOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.getSurfaceColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.getTextMuted(context).withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Добавить еду',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _AddOptionCard(
                    icon: Icons.camera_alt_rounded,
                    title: 'AI-сканер',
                    subtitle: 'Распознаем по фото',
                    isPrimary: true,
                    onTap: () {
                      Navigator.pop(context);
                      context.push('/scanner');
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _AddOptionCard(
                    icon: Icons.search_rounded,
                    title: 'Поиск',
                    subtitle: '1000+ продуктов',
                    onTap: () {
                      Navigator.pop(context);
                      context.push('/add-food');
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: _AddOptionCard(
                icon: Icons.edit_note_rounded,
                title: 'Ввести вручную',
                subtitle: 'Название и КБЖУ',
                onTap: () {
                  Navigator.pop(context);
                  context.push('/text-food');
                },
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _MacroItem extends StatelessWidget {
  final String emoji;
  final String label;
  final int current;
  final int target;
  final String unit;
  final Color color;

  const _MacroItem({
    required this.emoji,
    required this.label,
    required this.current,
    required this.target,
    required this.unit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (current / target).clamp(0.0, 1.0);
    
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: AppTheme.getTextMuted(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '$current$unit',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          Text(
            '/ $target$unit',
            style: TextStyle(
              color: AppTheme.getTextMuted(context),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 4,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(2),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress,
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WaterButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _WaterButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.waterColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.waterColor.withValues(alpha: 0.3)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: AppTheme.waterColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _QuickActionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusXl),
            border: Border.all(color: AppTheme.getBorderColor(context)),
            boxShadow: AppTheme.shadowSm,
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.18)),
                ),
                child: Icon(icon, color: AppTheme.primaryColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(color: AppTheme.getTextMuted(context), fontSize: 12),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: AppTheme.getTextMuted(context)),
            ],
          ),
        ),
      ),
    );
  }
}

class _MealGroup extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<Map<String, dynamic>> entries;
  final bool isDark;
  final Function(int) onDelete;

  const _MealGroup({
    required this.icon,
    required this.title,
    required this.entries,
    required this.isDark,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final totalCal = entries.fold<int>(0, (sum, e) => sum + (e['calories'] as int? ?? 0));
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.getBorderColor(context)),
        boxShadow: AppTheme.shadowSm,
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
        children: [
          AppIconBadge(icon: icon, size: 34, iconSize: 18, color: AppTheme.primaryColor),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$totalCal ккал',
                    style: const TextStyle(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
            ),
          ),
        ],
      ),
          ),
          Divider(height: 1, color: AppTheme.getBorderColor(context)),
          // Entries
          ...entries.map((entry) => Dismissible(
            key: Key(entry['id'].toString()),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 20),
              color: AppTheme.error,
              child: const Icon(Icons.delete, color: Colors.white),
        ),
            onDismissed: (_) => onDelete(entry['id']),
            child: _FoodEntryItem(entry: entry),
          )),
        ],
      ),
    );
  }
}

class _FoodEntryItem extends StatelessWidget {
  final Map<String, dynamic> entry;

  const _FoodEntryItem({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          NetworkFoodImage(
            name: entry['name']?.toString() ?? 'Еда',
            category: entry['category']?.toString(),
            size: 44,
            borderRadius: 10,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry['name'],
                  style: const TextStyle(fontWeight: FontWeight.w600),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${entry['portion']}г • ${entry['time']}',
                  style: TextStyle(
                    color: AppTheme.getTextMuted(context),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${entry['calories']}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryColor,
              ),
              ),
              Text(
                'ккал',
                style: TextStyle(
                  color: AppTheme.getTextMuted(context),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AddOptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isPrimary;
  final VoidCallback onTap;

  const _AddOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.isPrimary = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isPrimary
              ? AppTheme.primaryColor.withValues(alpha: 0.1)
              : (isDark ? AppTheme.cardColorDark : AppTheme.elevatedColor),
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          border: Border.all(
            color: isPrimary
                ? AppTheme.primaryColor.withValues(alpha: 0.3)
                : AppTheme.getBorderColor(context),
          ),
        ),
        child: Column(
          children: [
            AppIconBadge(icon: icon, size: 52, iconSize: 26, color: isPrimary ? AppTheme.primaryColor : AppTheme.getTextSecondary(context)),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: isPrimary ? AppTheme.primaryColor : null,
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(
                color: AppTheme.getTextMuted(context),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
