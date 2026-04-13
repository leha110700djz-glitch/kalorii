import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/storage/local_storage.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/widgets/app_icon_badge.dart';
import '../../../../core/widgets/food_icon.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  
  String? _gender;
  final _ageController = TextEditingController();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  final _targetWeightController = TextEditingController();
  String _goal = 'maintain';
  String _activity = 'moderate';
  int _weeksToGoal = 12;

  @override
  void initState() {
    super.initState();
    // Prefill from saved draft (guest) or from backend user (if already logged in)
    final draft = LocalStorage.getProfileDraft();
    final user = ref.read(authStateProvider).user;
    final src = user ?? draft ?? <String, dynamic>{};

    _gender = (src['gender'] as String?) ?? _gender;
    _ageController.text = src['age']?.toString() ?? '';
    _weightController.text = src['weight']?.toString() ?? '';
    _heightController.text = src['height']?.toString() ?? '';
    _targetWeightController.text = src['target_weight']?.toString() ?? '';
    _goal = (src['goal'] as String?) ?? _goal;
    _activity = (src['activity_level'] as String?) ?? _activity;
    _weeksToGoal = (src['weeks_to_goal'] as int?) ?? _weeksToGoal;
  }

  @override
  void dispose() {
    _pageController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _targetWeightController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < 4) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      _finishOnboarding();
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _finishOnboarding() async {
    if (_gender == null || 
        _ageController.text.isEmpty ||
        _weightController.text.isEmpty ||
        _heightController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Заполните все обязательные поля'),
          backgroundColor: AppTheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    await LocalStorage.setOnboardingComplete(true);
    
    final profile = _calculateTargets();

    // Always save profile locally (guest mode) so weight/height/etc are remembered.
    await LocalStorage.setProfileDraft(profile);

    // If user is authenticated, also sync to backend profile.
    final token = await LocalStorage.getToken();
    if (token != null) {
      await ref.read(authStateProvider.notifier).updateProfile(profile);
    }
    
    if (mounted) {
      // Показываем paywall для премиум функций
      context.go('/paywall');
    }
  }

  Map<String, dynamic> _calculateTargets() {
    final weight = double.parse(_weightController.text);
    final height = int.parse(_heightController.text);
    final age = int.parse(_ageController.text);
    final targetWeight = _targetWeightController.text.isNotEmpty 
        ? double.parse(_targetWeightController.text)
        : weight;
    
    double bmr;
    if (_gender == 'male') {
      bmr = 10 * weight + 6.25 * height - 5 * age + 5;
    } else {
      bmr = 10 * weight + 6.25 * height - 5 * age - 161;
    }
    
    final multipliers = {
      'sedentary': 1.2,
      'light': 1.375,
      'moderate': 1.55,
      'active': 1.725,
      'very_active': 1.9,
    };
    
    final tdee = bmr * (multipliers[_activity] ?? 1.55);
    
    // Calculate deficit/surplus based on weight goal
    final weightDiff = weight - targetWeight;
    final dailyDeficit = weightDiff > 0 
        ? (weightDiff * 7700 / (_weeksToGoal * 7)).clamp(0.0, 1000.0)
        : (weightDiff.abs() * 7700 / (_weeksToGoal * 7)).clamp(0.0, 500.0) * -1;
    
    var calories = (tdee - dailyDeficit).round();
    calories = calories.clamp(1200, 4000);
    
    final proteins = (weight * (_goal == 'gain' ? 2.2 : 1.8)).round();
    final fats = (calories * 0.25 / 9).round();
    final carbs = ((calories - proteins * 4 - fats * 9) / 4).round();
    final water = (weight * 35).round();
    
    return {
      'gender': _gender,
      'age': age,
      'weight': weight,
      'height': height,
      'target_weight': targetWeight,
      'goal': _goal,
      'activity_level': _activity,
      'weeks_to_goal': _weeksToGoal,
      'target_calories': calories,
      'target_proteins': proteins,
      'target_fats': fats,
      'target_carbs': carbs,
      'target_water': water,
      'name': 'Пользователь',
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      body: SafeArea(
        child: Column(
          children: [
            // Progress bar
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  if (_currentPage > 0)
                    GestureDetector(
                      onTap: _previousPage,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.getBorderColor(context),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.arrow_back,
                          size: 20,
                          color: AppTheme.getTextSecondary(context),
                        ),
                      ),
                    )
                  else
                    const SizedBox(width: 36),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Row(
                      children: List.generate(5, (index) {
                        return Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            height: 4,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              color: index <= _currentPage
                                  ? AppTheme.primaryColor
                                  : AppTheme.getBorderColor(context),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    '${_currentPage + 1}/5',
                    style: TextStyle(
                      color: AppTheme.getTextMuted(context),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            
            // Pages
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (page) => setState(() => _currentPage = page),
                children: [
                  _buildWelcomePage(isDark),
                  _buildGenderPage(isDark),
                  _buildProfilePage(isDark),
                  _buildGoalPage(isDark),
                  _buildTimelinePage(isDark),
                ],
              ),
            ),
            
            // Continue button
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: AppTheme.premiumLinearGradient,
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        boxShadow: AppTheme.shadowPrimary,
                      ),
                      child: ElevatedButton(
                        onPressed: _nextPage,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _currentPage == 4 ? 'Создать план' : 'Продолжить',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              _currentPage == 4 ? Icons.check : Icons.arrow_forward,
                              color: Colors.white,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (_currentPage == 0) ...[
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () {
                        // Skip onboarding with defaults
                        LocalStorage.setOnboardingComplete(true);
                        LocalStorage.setProfileDraft({
                          'name': 'Пользователь',
                          'gender': 'male',
                          'age': 25,
                          'weight': 70.0,
                          'height': 175,
                          'target_weight': 70.0,
                          'goal': 'maintain',
                          'activity_level': 'moderate',
                          'weeks_to_goal': 12,
                          'target_calories': 2000,
                          'target_proteins': 150,
                          'target_fats': 65,
                          'target_carbs': 250,
                          'target_water': 2000,
                        });
                        context.go('/');
                      },
                      child: Text(
                        'Пропустить настройку',
                        style: TextStyle(
                          color: AppTheme.getTextMuted(context),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomePage(bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // App icon
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              gradient: AppTheme.premiumLinearGradient,
              borderRadius: BorderRadius.circular(30),
              boxShadow: AppTheme.shadowPrimary,
            ),
            child: const Center(
              child: FoodIcon(category: 'salad', size: 64, withBackground: false),
            ),
          ),
          const SizedBox(height: 32),
          ShaderMask(
            shaderCallback: (bounds) =>
                AppTheme.premiumLinearGradient.createShader(bounds),
            child: const Text(
              'Колории',
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: -1,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Умный счетчик калорий\nс AI-распознаванием еды по фото',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              color: AppTheme.getTextSecondary(context),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 48),
          
          // Features
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _FeatureChip(icon: Icons.camera_alt_rounded, label: 'AI-сканер', isDark: isDark),
              const SizedBox(width: 10),
              _FeatureChip(icon: Icons.bar_chart_rounded, label: 'Аналитика', isDark: isDark),
              const SizedBox(width: 10),
              _FeatureChip(icon: Icons.track_changes_rounded, label: 'Цели', isDark: isDark),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _FeatureChip(icon: Icons.water_drop_rounded, label: 'Вода', isDark: isDark),
              const SizedBox(width: 10),
              _FeatureChip(icon: Icons.show_chart_rounded, label: 'Прогресс', isDark: isDark),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGenderPage(bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconBadge(icon: Icons.person_rounded, size: 56, iconSize: 28, gradient: AppTheme.premiumLinearGradient),
          const SizedBox(height: 16),
          Text(
            'Укажите ваш пол',
            style: Theme.of(context).textTheme.displaySmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Это нужно для точного расчёта калорий и нутриентов',
            style: TextStyle(
              color: AppTheme.getTextSecondary(context),
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 40),
          Row(
            children: [
              Expanded(
                child: _GenderCard(
                  icon: Icons.male_rounded,
                  label: 'Мужской',
                  isSelected: _gender == 'male',
                  onTap: () => setState(() => _gender = 'male'),
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _GenderCard(
                  icon: Icons.female_rounded,
                  label: 'Женский',
                  isSelected: _gender == 'female',
                  onTap: () => setState(() => _gender = 'female'),
                  isDark: isDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProfilePage(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconBadge(icon: Icons.insights_rounded, size: 56, iconSize: 28, gradient: AppTheme.premiumLinearGradient),
          const SizedBox(height: 16),
          Text(
            'Ваши параметры',
            style: Theme.of(context).textTheme.displaySmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Заполните для персонального расчёта КБЖУ',
            style: TextStyle(
              color: AppTheme.getTextSecondary(context),
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 32),
          
          // Age
          TextField(
            controller: _ageController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Возраст',
              hintText: '25',
              suffixText: 'лет',
              prefixIcon: Container(
                margin: const EdgeInsets.all(12),
                child: const Icon(Icons.cake_rounded, size: 20),
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          // Weight and Height
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _weightController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Текущий вес',
                    hintText: '70',
                    suffixText: 'кг',
                    prefixIcon: Container(
                      margin: const EdgeInsets.all(12),
                      child: const Icon(Icons.monitor_weight_rounded, size: 20),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _heightController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Рост',
                    hintText: '175',
                    suffixText: 'см',
                    prefixIcon: Container(
                      margin: const EdgeInsets.all(12),
                      child: const Icon(Icons.height_rounded, size: 20),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          // Activity level
          Text(
            'Уровень активности',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppTheme.getTextSecondary(context),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ActivityChip(
                icon: Icons.chair_rounded, label: 'Сидячий', value: 'sedentary',
                isSelected: _activity == 'sedentary',
                onTap: () => setState(() => _activity = 'sedentary'),
              ),
              _ActivityChip(
                icon: Icons.directions_walk_rounded, label: 'Лёгкий', value: 'light',
                isSelected: _activity == 'light',
                onTap: () => setState(() => _activity = 'light'),
              ),
              _ActivityChip(
                icon: Icons.directions_run_rounded, label: 'Умеренный', value: 'moderate',
                isSelected: _activity == 'moderate',
                onTap: () => setState(() => _activity = 'moderate'),
              ),
              _ActivityChip(
                icon: Icons.fitness_center_rounded, label: 'Активный', value: 'active',
                isSelected: _activity == 'active',
                onTap: () => setState(() => _activity = 'active'),
              ),
              _ActivityChip(
                icon: Icons.sports_gymnastics_rounded, label: 'Очень активный', value: 'very_active',
                isSelected: _activity == 'very_active',
                onTap: () => setState(() => _activity = 'very_active'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGoalPage(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconBadge(icon: Icons.track_changes_rounded, size: 56, iconSize: 28, gradient: AppTheme.premiumLinearGradient),
          const SizedBox(height: 16),
          Text(
            'Ваша цель',
            style: Theme.of(context).textTheme.displaySmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Выберите что хотите достичь',
            style: TextStyle(
              color: AppTheme.getTextSecondary(context),
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 32),
          
          _GoalCard(
            icon: Icons.local_fire_department_rounded,
            title: 'Похудеть', 
            subtitle: 'Безопасный дефицит калорий',
            isSelected: _goal == 'lose', 
            onTap: () => setState(() => _goal = 'lose'),
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _GoalCard(
            icon: Icons.balance_rounded,
            title: 'Поддерживать вес', 
            subtitle: 'Сбалансированное питание',
            isSelected: _goal == 'maintain', 
            onTap: () => setState(() => _goal = 'maintain'),
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _GoalCard(
            icon: Icons.fitness_center_rounded,
            title: 'Набрать массу', 
            subtitle: 'Умеренный профицит калорий',
            isSelected: _goal == 'gain', 
            onTap: () => setState(() => _goal = 'gain'),
            isDark: isDark,
          ),
          
          if (_goal == 'lose' || _goal == 'gain') ...[
            const SizedBox(height: 24),
            TextField(
              controller: _targetWeightController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Желаемый вес',
                hintText: _goal == 'lose' ? '65' : '80',
                suffixText: 'кг',
                prefixIcon: Container(
                  margin: const EdgeInsets.all(12),
                  child: const Icon(Icons.flag_rounded, size: 20),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTimelinePage(bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconBadge(icon: Icons.calendar_month_rounded, size: 56, iconSize: 28, gradient: AppTheme.premiumLinearGradient),
          const SizedBox(height: 16),
          Text(
            'Срок достижения',
            style: Theme.of(context).textTheme.displaySmall,
          ),
          const SizedBox(height: 8),
          Text(
            'За какое время хотите достичь цели?',
            style: TextStyle(
              color: AppTheme.getTextSecondary(context),
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 40),
          
          // Timeline display
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.primaryColor.withValues(alpha: 0.1),
                  AppTheme.secondaryColor.withValues(alpha: 0.05),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppTheme.radiusXl),
              border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.2)),
            ),
            child: Column(
              children: [
                Text(
                  '$_weeksToGoal',
                  style: const TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.primaryColor,
                    height: 1,
                  ),
                ),
                const Text(
                  'недель',
                  style: TextStyle(
                    fontSize: 18,
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '≈ ${(_weeksToGoal / 4).ceil()} месяцев',
                  style: TextStyle(
                    color: AppTheme.getTextMuted(context),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 32),
          
          // Slider
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppTheme.primaryColor,
              inactiveTrackColor: AppTheme.primaryColor.withValues(alpha: 0.2),
              thumbColor: AppTheme.primaryColor,
              overlayColor: AppTheme.primaryColor.withValues(alpha: 0.1),
              trackHeight: 8,
            ),
            child: Slider(
              value: _weeksToGoal.toDouble(),
              min: 4,
              max: 52,
              divisions: 48,
              onChanged: (value) {
                setState(() => _weeksToGoal = value.round());
              },
            ),
          ),
          
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('4 недели', style: TextStyle(color: AppTheme.getTextMuted(context), fontSize: 12)),
              Text('1 год', style: TextStyle(color: AppTheme.getTextMuted(context), fontSize: 12)),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // Quick select
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              {'weeks': 4, 'label': '1 мес'},
              {'weeks': 8, 'label': '2 мес'},
              {'weeks': 12, 'label': '3 мес'},
              {'weeks': 24, 'label': '6 мес'},
              {'weeks': 52, 'label': '1 год'},
            ].map((item) {
              final isSelected = _weeksToGoal == item['weeks'];
              return GestureDetector(
                onTap: () => setState(() => _weeksToGoal = item['weeks'] as int),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected 
                        ? AppTheme.primaryColor 
                        : (isDark ? AppTheme.cardColorDark : AppTheme.cardColor),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected 
                          ? AppTheme.primaryColor 
                          : AppTheme.getBorderColor(context),
                    ),
                  ),
                  child: Text(
                    item['label'] as String,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : AppTheme.getTextSecondary(context),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isDark;

  const _FeatureChip({
    required this.icon,
    required this.label,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.getBorderColor(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: AppTheme.primaryColor),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _GenderCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final bool isDark;

  const _GenderCard({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 40),
        decoration: BoxDecoration(
          color: isSelected 
              ? AppTheme.primaryColor.withValues(alpha: 0.1)
              : (isDark ? AppTheme.cardColorDark : AppTheme.cardColor),
          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : AppTheme.getBorderColor(context),
            width: 2,
          ),
          boxShadow: isSelected ? AppTheme.shadowSm : null,
        ),
        child: Column(
          children: [
            Icon(icon, size: 56, color: isSelected ? AppTheme.primaryColor : AppTheme.getTextSecondary(context)),
            const SizedBox(height: 12),
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: isSelected ? AppTheme.primaryColor : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isSelected;
  final VoidCallback onTap;

  const _ActivityChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected 
              ? AppTheme.primaryColor.withValues(alpha: 0.1)
              : AppTheme.getBorderColor(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: isSelected ? AppTheme.primaryColor : AppTheme.getTextSecondary(context)),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? AppTheme.primaryColor : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;
  final bool isDark;

  const _GoalCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected 
              ? AppTheme.primaryColor.withValues(alpha: 0.1)
              : (isDark ? AppTheme.cardColorDark : AppTheme.cardColor),
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : AppTheme.getBorderColor(context),
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: isSelected 
                    ? AppTheme.primaryColor.withValues(alpha: 0.15)
                    : (isDark ? AppTheme.elevatedColorDark : AppTheme.elevatedColor),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Icon(icon, size: 28, color: isSelected ? AppTheme.primaryColor : AppTheme.getTextSecondary(context)),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? AppTheme.primaryColor : null,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.getTextMuted(context),
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  gradient: AppTheme.premiumLinearGradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, size: 16, color: Colors.white),
              ),
          ],
        ),
      ),
    );
  }
}
