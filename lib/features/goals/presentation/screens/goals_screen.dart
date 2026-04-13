import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/widgets/app_icon_badge.dart';
import '../../../../core/storage/local_storage.dart';

/// Экран настройки целей по весу и расчёта плана
class GoalsScreen extends ConsumerStatefulWidget {
  const GoalsScreen({super.key});

  @override
  ConsumerState<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends ConsumerState<GoalsScreen> {
  late TextEditingController _currentWeightController;
  late TextEditingController _targetWeightController;
  late TextEditingController _heightController;
  late TextEditingController _ageController;
  late TextEditingController _bodyFatController;

  String _gender = 'male';
  String _activityLevel = 'moderate';
  String _formulaType = 'mifflin';
  int _weeksToGoal = 12;
  
  bool _isCalculated = false;
  Map<String, dynamic> _calculatedPlan = {};

  @override
  void initState() {
    super.initState();
    final user = ref.read(authStateProvider).user;
    final draft = LocalStorage.getProfileDraft();
    final src = user ?? draft ?? <String, dynamic>{};
    
    _currentWeightController = TextEditingController(
      text: src['weight']?.toString() ?? ''
    );
    _targetWeightController = TextEditingController(
      text: src['target_weight']?.toString() ?? ''
    );
    _heightController = TextEditingController(
      text: src['height']?.toString() ?? ''
    );
    _ageController = TextEditingController(
      text: src['age']?.toString() ?? ''
    );
    _bodyFatController = TextEditingController(
      text: src['body_fat_percentage']?.toString() ?? ''
    );

    _gender = src['gender'] ?? 'male';
    _activityLevel = src['activity_level'] ?? 'moderate';
    _formulaType = src['formula_type'] ?? 'mifflin';
    _weeksToGoal = src['weeks_to_goal'] ?? 12;
    
    // If we have data, auto-calculate
    if (_currentWeightController.text.isNotEmpty &&
        _targetWeightController.text.isNotEmpty) {
      Future.microtask(() => _calculatePlan());
    }
  }

  @override
  void dispose() {
    _currentWeightController.dispose();
    _targetWeightController.dispose();
    _heightController.dispose();
    _ageController.dispose();
    _bodyFatController.dispose();
    super.dispose();
  }

  void _calculatePlan() {
    final currentWeight = double.tryParse(_currentWeightController.text);
    final targetWeight = double.tryParse(_targetWeightController.text);
    final height = int.tryParse(_heightController.text);
    final age = int.tryParse(_ageController.text);
    
    if (currentWeight == null || targetWeight == null || 
        height == null || age == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заполните все поля корректно')),
      );
      return;
    }
    
    // Расчёт BMR
    double bmr;
    final bodyFat = double.tryParse(_bodyFatController.text);
    if (_formulaType == 'katch' && bodyFat != null && bodyFat > 0) {
      // Katch-McArdle
      final leanMass = currentWeight * (1 - bodyFat / 100);
      bmr = 370 + 21.6 * leanMass;
    } else {
      // Mifflin-St Jeor (default / fallback)
      if (_gender == 'male') {
        bmr = 10 * currentWeight + 6.25 * height - 5 * age + 5;
      } else {
        bmr = 10 * currentWeight + 6.25 * height - 5 * age - 161;
      }
    }
    
    // Множители активности
    final activityMultipliers = {
      'sedentary': 1.2,
      'light': 1.375,
      'moderate': 1.55,
      'active': 1.725,
      'very_active': 1.9,
    };
    
    final tdee = bmr * (activityMultipliers[_activityLevel] ?? 1.55);
    
    // Расчёт калорийного дефицита/профицита
    final weightDiff = currentWeight - targetWeight;
    final totalKcalChange = weightDiff * 7700; // 1 кг = 7700 ккал
    final dailyDeficit = totalKcalChange / (_weeksToGoal * 7);
    
    // Ограничение дефицита для безопасности
    final safeDeficit = dailyDeficit.clamp(-500.0, 1000.0);
    final targetCalories = (tdee - safeDeficit).round();
    
    // Расчёт макронутриентов
    final isLosing = targetWeight < currentWeight;
    final proteinMultiplier = isLosing ? 2.2 : 1.8; // Больше белка при похудении
    final proteins = (currentWeight * proteinMultiplier).round();
    final fats = (targetCalories * 0.25 / 9).round();
    final carbs = ((targetCalories - proteins * 4 - fats * 9) / 4).round();
    
    // Расчёт воды
    final water = (currentWeight * 35).round(); // 35 мл на кг
    
    // Прогноз потери веса
    final weeklyWeightChange = safeDeficit * 7 / 7700;
    final estimatedWeeks = weightDiff.abs() / weeklyWeightChange.abs();
    
    setState(() {
      _isCalculated = true;
      _calculatedPlan = {
        'bmr': bmr.round(),
        'tdee': tdee.round(),
        'daily_deficit': safeDeficit.round(),
        'target_calories': targetCalories,
        'target_proteins': proteins,
        'target_fats': fats,
        'target_carbs': carbs,
        'target_water': water,
        'weekly_change': weeklyWeightChange.abs(),
        'estimated_weeks': estimatedWeeks.round(),
        'goal_type': isLosing ? 'lose' : (targetWeight > currentWeight ? 'gain' : 'maintain'),
      };
    });
  }

  Future<void> _savePlan() async {
    if (!_isCalculated) {
      _calculatePlan();
      if (!_isCalculated) return;
    }
    
    final payload = {
      'weight': double.parse(_currentWeightController.text),
      'target_weight': double.parse(_targetWeightController.text),
      'height': int.parse(_heightController.text),
      'age': int.parse(_ageController.text),
      'gender': _gender,
      'activity_level': _activityLevel,
      'weeks_to_goal': _weeksToGoal,
      'body_fat_percentage': double.tryParse(_bodyFatController.text),
      'formula_type': _formulaType,
      ..._calculatedPlan,
    };

    // Always store locally (guest)
    await LocalStorage.setProfileDraft(payload);

    // If logged in, also sync to backend
    final token = await LocalStorage.getToken();
    if (token != null) {
      await ref.read(authStateProvider.notifier).updateProfile(payload);
    }
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text('План сохранён! ${_calculatedPlan['target_calories']} ккал/день'),
            ],
          ),
          backgroundColor: AppTheme.success,
        ),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text('Мои цели'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header card
            _buildHeaderCard(isDark),
            
            const SizedBox(height: 24),
            
            // Personal data section
            _buildSectionHeader(Icons.insights_rounded, 'Ваши данные'),
            const SizedBox(height: 12),
            _buildPersonalDataCard(isDark),
            
            const SizedBox(height: 24),
            
            // Weight goals section
            _buildSectionHeader(Icons.track_changes_rounded, 'Цель по весу'),
            const SizedBox(height: 12),
            _buildWeightGoalsCard(isDark),
            
            const SizedBox(height: 24),
            
            // Timeline section
            _buildSectionHeader(Icons.calendar_month_rounded, 'Срок достижения'),
            const SizedBox(height: 12),
            _buildTimelineCard(isDark),
            
            const SizedBox(height: 24),
            
            // Calculate button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _calculatePlan,
                icon: const Icon(Icons.calculate),
                label: const Text('Рассчитать план'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.secondaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            
            // Results section
            if (_isCalculated) ...[
              const SizedBox(height: 32),
              _buildSectionHeader(Icons.auto_awesome_rounded, 'Ваш персональный план'),
              const SizedBox(height: 12),
              _buildResultsCard(isDark),
              
              const SizedBox(height: 24),
              
              // Nutrition targets
              _buildNutritionCard(isDark),
            ],
            
            const SizedBox(height: 32),
            
            // Save button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _savePlan,
                icon: const Icon(Icons.save),
                label: const Text('Сохранить план'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                ),
              ),
            ),
            
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.premiumLinearGradient,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        boxShadow: AppTheme.shadowPrimary,
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: const Center(
              child: Icon(Icons.bolt_rounded, size: 28, color: Colors.white),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Персональный план',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Расчёт калорий и БЖУ на основе ваших целей',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppTheme.primaryColor),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildPersonalDataCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.getBorderColor(context)),
        boxShadow: AppTheme.shadowSm,
      ),
      child: Column(
        children: [
          // Gender selection
          Row(
            children: [
              Expanded(
                child: _GenderButton(
                  icon: Icons.male_rounded,
                  label: 'Мужской',
                  isSelected: _gender == 'male',
                  onTap: () => setState(() => _gender = 'male'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _GenderButton(
                  icon: Icons.female_rounded,
                  label: 'Женский',
                  isSelected: _gender == 'female',
                  onTap: () => setState(() => _gender = 'female'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          // Age and height
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ageController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Возраст',
                    suffixText: 'лет',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _heightController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Рост',
                    suffixText: 'см',
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),

          // Body fat percentage (optional)
          TextField(
            controller: _bodyFatController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
            ],
            decoration: const InputDecoration(
              labelText: 'Процент жира',
              suffixText: '%',
              hintText: 'Необязательно',
            ),
          ),

          const SizedBox(height: 16),

          // Formula toggle
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Формула расчёта BMR',
                style: TextStyle(
                  color: AppTheme.getTextSecondary(context),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _FormulaButton(
                      label: 'Mifflin-St Jeor',
                      isSelected: _formulaType == 'mifflin',
                      onTap: () => setState(() => _formulaType = 'mifflin'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _FormulaButton(
                      label: 'Katch-McArdle',
                      isSelected: _formulaType == 'katch',
                      onTap: () => setState(() => _formulaType = 'katch'),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Activity level
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Уровень активности',
                style: TextStyle(
                  color: AppTheme.getTextSecondary(context),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _ActivityChip(
                    icon: Icons.chair_rounded,
                    label: 'Сидячий',
                    value: 'sedentary',
                    isSelected: _activityLevel == 'sedentary',
                    onTap: () => setState(() => _activityLevel = 'sedentary'),
                  ),
                  _ActivityChip(
                    icon: Icons.directions_walk_rounded,
                    label: 'Лёгкий',
                    value: 'light',
                    isSelected: _activityLevel == 'light',
                    onTap: () => setState(() => _activityLevel = 'light'),
                  ),
                  _ActivityChip(
                    icon: Icons.directions_run_rounded,
                    label: 'Умеренный',
                    value: 'moderate',
                    isSelected: _activityLevel == 'moderate',
                    onTap: () => setState(() => _activityLevel = 'moderate'),
                  ),
                  _ActivityChip(
                    icon: Icons.fitness_center_rounded,
                    label: 'Активный',
                    value: 'active',
                    isSelected: _activityLevel == 'active',
                    onTap: () => setState(() => _activityLevel = 'active'),
                  ),
                  _ActivityChip(
                    icon: Icons.sports_gymnastics_rounded,
                    label: 'Очень активный',
                    value: 'very_active',
                    isSelected: _activityLevel == 'very_active',
                    onTap: () => setState(() => _activityLevel = 'very_active'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWeightGoalsCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.getBorderColor(context)),
        boxShadow: AppTheme.shadowSm,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                      const Icon(Icons.monitor_weight_rounded, size: 18, color: AppTheme.primaryColor),
                        const SizedBox(width: 6),
                        const Text(
                          'Текущий вес',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _currentWeightController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        hintText: '70.5',
                        suffixText: 'кг',
                      ),
                    ),
                  ],
                ),
              ),
              
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    const SizedBox(height: 24),
                    Icon(
                      Icons.arrow_forward,
                      color: AppTheme.primaryColor,
                      size: 24,
                    ),
                  ],
                ),
              ),
              
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                      const Icon(Icons.flag_rounded, size: 18, color: AppTheme.primaryColor),
                        const SizedBox(width: 6),
                        const Text(
                          'Желаемый вес',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _targetWeightController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        hintText: '65.0',
                        suffixText: 'кг',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          if (_currentWeightController.text.isNotEmpty && 
              _targetWeightController.text.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildWeightDiffIndicator(),
          ],
        ],
      ),
    );
  }

  Widget _buildWeightDiffIndicator() {
    final current = double.tryParse(_currentWeightController.text) ?? 0;
    final target = double.tryParse(_targetWeightController.text) ?? 0;
    final diff = current - target;
    
    if (diff == 0) return const SizedBox.shrink();
    
    final isLosing = diff > 0;
    final icon = isLosing ? Icons.trending_down_rounded : Icons.trending_up_rounded;
    final action = isLosing ? 'Похудеть на' : 'Набрать';
    final color = isLosing ? AppTheme.success : AppTheme.info;
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Text(
            '$action ${diff.abs().toStringAsFixed(1)} кг',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.getBorderColor(context)),
        boxShadow: AppTheme.shadowSm,
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Срок достижения цели',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Text(
                  '$_weeksToGoal нед.',
                  style: const TextStyle(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppTheme.primaryColor,
              inactiveTrackColor: AppTheme.primaryColor.withValues(alpha: 0.2),
              thumbColor: AppTheme.primaryColor,
              overlayColor: AppTheme.primaryColor.withValues(alpha: 0.1),
              valueIndicatorColor: AppTheme.primaryColor,
              valueIndicatorTextStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: Slider(
              value: _weeksToGoal.toDouble(),
              min: 4,
              max: 52,
              divisions: 48,
              label: '$_weeksToGoal недель',
              onChanged: (value) {
                setState(() => _weeksToGoal = value.round());
              },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '1 месяц',
                style: TextStyle(
                  color: AppTheme.getTextMuted(context),
                  fontSize: 12,
                ),
              ),
              Text(
                '1 год',
                style: TextStyle(
                  color: AppTheme.getTextMuted(context),
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          
          // Quick select chips
          Wrap(
            spacing: 8,
            children: [4, 8, 12, 24, 36].map((weeks) {
              final isSelected = _weeksToGoal == weeks;
              final label = weeks == 4 ? '1 мес' 
                  : weeks == 8 ? '2 мес'
                  : weeks == 12 ? '3 мес'
                  : weeks == 24 ? '6 мес'
                  : '9 мес';
              return GestureDetector(
                onTap: () => setState(() => _weeksToGoal = weeks),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected 
                        ? AppTheme.primaryColor 
                        : AppTheme.getBorderColor(context),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: isSelected ? Colors.white : AppTheme.getTextSecondary(context),
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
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

  Widget _buildResultsCard(bool isDark) {
    final goalType = _calculatedPlan['goal_type'] as String?;
    final icon = goalType == 'lose'
        ? Icons.local_fire_department_rounded
        : goalType == 'gain'
            ? Icons.fitness_center_rounded
            : Icons.balance_rounded;
    final goalText = goalType == 'lose' ? 'Похудение' 
        : goalType == 'gain' ? 'Набор массы' 
        : 'Поддержание веса';
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryColor.withValues(alpha: 0.05),
            AppTheme.secondaryColor.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          // Goal type badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: AppTheme.primaryColor),
                const SizedBox(width: 6),
                Text(
                  goalText,
                  style: const TextStyle(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 20),
          
          // Main calories display
          Text(
            '${_calculatedPlan['target_calories']}',
            style: const TextStyle(
              fontSize: 56,
              fontWeight: FontWeight.w900,
              color: AppTheme.primaryColor,
              height: 1,
            ),
          ),
          const Text(
            'ккал/день',
            style: TextStyle(
              fontSize: 16,
              color: AppTheme.textSecondary,
            ),
          ),
          
          const SizedBox(height: 20),
          
          // Stats row
          Row(
            children: [
              Expanded(
                child: _StatItem(
                  label: 'BMR',
                  value: '${_calculatedPlan['bmr']}',
                  unit: 'ккал',
                ),
              ),
              Container(
                width: 1,
                height: 40,
                color: AppTheme.getBorderColor(context),
              ),
              Expanded(
                child: _StatItem(
                  label: 'TDEE',
                  value: '${_calculatedPlan['tdee']}',
                  unit: 'ккал',
                ),
              ),
              Container(
                width: 1,
                height: 40,
                color: AppTheme.getBorderColor(context),
              ),
              Expanded(
                child: _StatItem(
                  label: goalType == 'lose' ? 'Дефицит' : 'Профицит',
                  value: '${(_calculatedPlan['daily_deficit'] as int).abs()}',
                  unit: 'ккал',
                  isHighlight: true,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Weekly change
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.trending_down, color: AppTheme.success, size: 20),
                const SizedBox(width: 8),
                Text(
                  '≈ ${(_calculatedPlan['weekly_change'] as double).toStringAsFixed(2)} кг/неделю',
                  style: const TextStyle(
                    color: AppTheme.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionCard(bool isDark) {
    return Container(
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
          const Text(
            'Дневные нормы БЖУ',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _NutrientBox(
                  emoji: '🥩',
                  label: 'Белки',
                  value: _calculatedPlan['target_proteins'],
                  color: AppTheme.proteinColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _NutrientBox(
                  emoji: '🥑',
                  label: 'Жиры',
                  value: _calculatedPlan['target_fats'],
                  color: AppTheme.fatColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _NutrientBox(
                  emoji: '🍞',
                  label: 'Углеводы',
                  value: _calculatedPlan['target_carbs'],
                  color: AppTheme.carbsColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          // Water
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.waterColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: Row(
              children: [
                const Icon(Icons.water_drop_rounded, size: 24, color: AppTheme.waterColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Норма воды',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '${_calculatedPlan['target_water']} мл / ${(_calculatedPlan['target_water'] / 1000).toStringAsFixed(1)} л',
                        style: const TextStyle(color: AppTheme.waterColor),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GenderButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _GenderButton({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected 
              ? AppTheme.primaryColor.withValues(alpha: 0.1)
              : AppTheme.getBorderColor(context),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 24, color: isSelected ? AppTheme.primaryColor : AppTheme.getTextSecondary(context)),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: isSelected 
                    ? AppTheme.primaryColor 
                    : AppTheme.getTextSecondary(context),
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected 
              ? AppTheme.primaryColor.withValues(alpha: 0.1)
              : AppTheme.getBorderColor(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: isSelected ? AppTheme.primaryColor : AppTheme.getTextSecondary(context)),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected 
                    ? AppTheme.primaryColor 
                    : AppTheme.getTextSecondary(context),
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final bool isHighlight;

  const _StatItem({
    required this.label,
    required this.value,
    required this.unit,
    this.isHighlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppTheme.getTextMuted(context),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: isHighlight ? AppTheme.success : null,
          ),
        ),
        Text(
          unit,
          style: TextStyle(
            color: AppTheme.getTextMuted(context),
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _NutrientBox extends StatelessWidget {
  final String emoji;
  final String label;
  final int? value;
  final Color color;

  const _NutrientBox({
    required this.emoji,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 4),
          Text(
            '${value ?? 0}г',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 18,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: AppTheme.getTextMuted(context),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _FormulaButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FormulaButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryColor.withValues(alpha: 0.1)
              : AppTheme.getBorderColor(context),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : Colors.transparent,
            width: 2,
          ),
        ),
        child: Center(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: isSelected
                  ? AppTheme.primaryColor
                  : AppTheme.getTextSecondary(context),
            ),
          ),
        ),
      ),
    );
  }
}

