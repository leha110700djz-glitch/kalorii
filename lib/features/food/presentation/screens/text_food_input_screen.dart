import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/api_client.dart';
import '../../../home/providers/nutrition_provider.dart';

class TextFoodInputScreen extends ConsumerStatefulWidget {
  const TextFoodInputScreen({super.key});

  @override
  ConsumerState<TextFoodInputScreen> createState() =>
      _TextFoodInputScreenState();
}

class _TextFoodInputScreenState extends ConsumerState<TextFoodInputScreen> {
  final _nameController = TextEditingController();
  final _portionController = TextEditingController(text: '100');
  final _caloriesController = TextEditingController();
  final _proteinsController = TextEditingController();
  final _fatsController = TextEditingController();
  final _carbsController = TextEditingController();

  late String _mealType;
  bool _aiLoading = false;

  @override
  void initState() {
    super.initState();
    _mealType = _inferMealType();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _portionController.dispose();
    _caloriesController.dispose();
    _proteinsController.dispose();
    _fatsController.dispose();
    _carbsController.dispose();
    super.dispose();
  }

  String _inferMealType() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 11) return 'breakfast';
    if (hour >= 11 && hour < 16) return 'lunch';
    if (hour >= 16 && hour < 21) return 'dinner';
    return 'snack';
  }

  String _mealLabel(String type) {
    switch (type) {
      case 'breakfast':
        return 'Завтрак';
      case 'lunch':
        return 'Обед';
      case 'dinner':
        return 'Ужин';
      default:
        return 'Перекус';
    }
  }

  Future<void> _askAI() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите название продукта')),
      );
      return;
    }

    setState(() => _aiLoading = true);

    try {
      final response = await ApiClient.postJson('/ai/chat', {
        'messages': [
          {'role': 'user', 'content': 'Оцени КБЖУ для: $name'}
        ],
      });

      final text = (response['reply'] ?? response['message'] ?? response['content'] ?? '').toString();

      // Parse numbers from AI response — look for patterns like:
      // Калории: 250, Белки: 12, Жиры: 8, Углеводы: 30
      final calMatch = RegExp(r'[Кк]алори[а-яё]*[:\s]+(\d+)').firstMatch(text);
      final protMatch = RegExp(r'[Бб]елк[а-яё]*[:\s]+(\d+)').firstMatch(text);
      final fatMatch = RegExp(r'[Жж]ир[а-яё]*[:\s]+(\d+)').firstMatch(text);
      final carbMatch = RegExp(r'[Уу]глевод[а-яё]*[:\s]+(\d+)').firstMatch(text);

      if (calMatch != null) _caloriesController.text = calMatch.group(1)!;
      if (protMatch != null) _proteinsController.text = protMatch.group(1)!;
      if (fatMatch != null) _fatsController.text = fatMatch.group(1)!;
      if (carbMatch != null) _carbsController.text = carbMatch.group(1)!;

      if (calMatch == null && protMatch == null) {
        // Fallback: try to find any 4 numbers in sequence
        final nums = RegExp(r'\d+').allMatches(text).map((m) => m.group(0)!).toList();
        if (nums.length >= 4) {
          _caloriesController.text = nums[0];
          _proteinsController.text = nums[1];
          _fatsController.text = nums[2];
          _carbsController.text = nums[3];
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка AI: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _aiLoading = false);
    }
  }

  void _addEntry() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите название продукта')),
      );
      return;
    }

    final portion = int.tryParse(_portionController.text.trim()) ?? 100;
    final calPer100 = double.tryParse(_caloriesController.text.trim()) ?? 0;
    final protPer100 = double.tryParse(_proteinsController.text.trim()) ?? 0;
    final fatPer100 = double.tryParse(_fatsController.text.trim()) ?? 0;
    final carbPer100 = double.tryParse(_carbsController.text.trim()) ?? 0;

    final cal = (calPer100 * portion / 100).round();
    final prot = (protPer100 * portion / 100).round();
    final fat = (fatPer100 * portion / 100).round();
    final carb = (carbPer100 * portion / 100).round();

    ref.read(nutritionProvider.notifier).addCustomEntry(
          name: name,
          calories: cal,
          proteins: prot,
          fats: fat,
          carbs: carb,
          portionGrams: portion,
          mealType: _mealType,
        );

    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(title: const Text('Добавить вручную')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Food name
            TextField(
              controller: _nameController,
              autofocus: true,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              decoration: InputDecoration(
                labelText: 'Название продукта',
                hintText: 'Например: Гречка с курицей',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Portion
            TextField(
              controller: _portionController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Порция (г)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Macros per 100g header
            Text(
              'КБЖУ на 100 г',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: AppTheme.getTextSecondary(context),
              ),
            ),
            const SizedBox(height: 10),

            // Macros row
            Row(
              children: [
                Expanded(
                  child: _MacroField(
                    controller: _caloriesController,
                    label: 'Калории',
                    color: AppTheme.calorieColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MacroField(
                    controller: _proteinsController,
                    label: 'Белки',
                    color: AppTheme.proteinColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MacroField(
                    controller: _fatsController,
                    label: 'Жиры',
                    color: AppTheme.fatColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MacroField(
                    controller: _carbsController,
                    label: 'Углеводы',
                    color: AppTheme.carbsColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // AI button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _aiLoading ? null : _askAI,
                icon: _aiLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_awesome_rounded),
                label: Text(
                  _aiLoading ? 'Анализирую...' : 'Отправить в AI для анализа',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primaryColor,
                  side: const BorderSide(color: AppTheme.primaryColor),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Meal type selector
            Text(
              'Приём пищи',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: AppTheme.getTextSecondary(context),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: ['breakfast', 'lunch', 'dinner', 'snack'].map((type) {
                final selected = _mealType == type;
                return ChoiceChip(
                  label: Text(_mealLabel(type)),
                  selected: selected,
                  selectedColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                  checkmarkColor: AppTheme.primaryColor,
                  onSelected: (_) => setState(() => _mealType = type),
                );
              }).toList(),
            ),
            const SizedBox(height: 32),

            // Add button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _addEntry,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                ),
                child: const Text(
                  'Добавить в дневник',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MacroField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final Color color;

  const _MacroField({
    required this.controller,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      style: const TextStyle(fontWeight: FontWeight.w700),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(fontSize: 11, color: color),
        contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          borderSide: BorderSide(color: color.withValues(alpha: 0.4)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          borderSide: BorderSide(color: color, width: 2),
        ),
      ),
    );
  }
}
