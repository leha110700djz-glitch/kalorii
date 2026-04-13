import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../home/providers/nutrition_provider.dart';

class EditFoodEntryScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> entry;

  const EditFoodEntryScreen({super.key, required this.entry});

  @override
  ConsumerState<EditFoodEntryScreen> createState() =>
      _EditFoodEntryScreenState();
}

class _EditFoodEntryScreenState extends ConsumerState<EditFoodEntryScreen> {
  late final TextEditingController _portionController;
  late String _mealType;
  late TimeOfDay _time;

  // Base per-100g values for recalculation
  late final double _baseCal;
  late final double _baseProt;
  late final double _baseFat;
  late final double _baseCarb;

  @override
  void initState() {
    super.initState();

    final e = widget.entry;
    _portionController =
        TextEditingController(text: (e['portion'] ?? 100).toString());
    _mealType = (e['meal_type']?.toString() ?? 'snack');

    // Parse time
    final timeParts = (e['time']?.toString() ?? '12:00').split(':');
    _time = TimeOfDay(
      hour: int.tryParse(timeParts.first) ?? 12,
      minute: int.tryParse(timeParts.length > 1 ? timeParts[1] : '0') ?? 0,
    );

    // Base values per 100g
    final base = (e['base'] as Map?)?.cast<String, dynamic>();
    if (base != null) {
      _baseCal = (base['calories'] as num?)?.toDouble() ?? 0;
      _baseProt = (base['proteins'] as num?)?.toDouble() ?? 0;
      _baseFat = (base['fats'] as num?)?.toDouble() ?? 0;
      _baseCarb = (base['carbs'] as num?)?.toDouble() ?? 0;
    } else {
      // Derive from current values
      final portion = (e['portion'] as num?)?.toDouble() ?? 100;
      _baseCal = portion > 0
          ? ((e['calories'] as num?)?.toDouble() ?? 0) * 100 / portion
          : 0;
      _baseProt = portion > 0
          ? ((e['proteins'] as num?)?.toDouble() ?? 0) * 100 / portion
          : 0;
      _baseFat = portion > 0
          ? ((e['fats'] as num?)?.toDouble() ?? 0) * 100 / portion
          : 0;
      _baseCarb = portion > 0
          ? ((e['carbs'] as num?)?.toDouble() ?? 0) * 100 / portion
          : 0;
    }
  }

  @override
  void dispose() {
    _portionController.dispose();
    super.dispose();
  }

  int get _currentPortion =>
      int.tryParse(_portionController.text.trim()) ?? 0;

  int get _calcCalories => (_baseCal * _currentPortion / 100).round();
  int get _calcProteins => (_baseProt * _currentPortion / 100).round();
  int get _calcFats => (_baseFat * _currentPortion / 100).round();
  int get _calcCarbs => (_baseCarb * _currentPortion / 100).round();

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

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
    );
    if (picked != null) {
      setState(() => _time = picked);
    }
  }

  void _save() {
    final id = (widget.entry['id'] as num?)?.toInt();
    if (id == null) return;

    final timeStr =
        '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';

    ref.read(nutritionProvider.notifier).updateEntry(
          id: id,
          portionGrams: _currentPortion,
          time: timeStr,
          mealType: _mealType,
        );

    if (mounted) context.pop();
  }

  Future<void> _delete() async {
    final id = (widget.entry['id'] as num?)?.toInt();
    if (id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить запись?'),
        content: const Text('Это действие нельзя отменить.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.error),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      ref.read(nutritionProvider.notifier).removeEntry(id);
      if (mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    final name = e['name']?.toString() ?? 'Еда';

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text('Редактировать'),
        actions: [
          IconButton(
            onPressed: _delete,
            icon: const Icon(Icons.delete_outline_rounded),
            color: AppTheme.error,
            tooltip: 'Удалить',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Name (read-only display)
            Text(
              name,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 20),

            // Portion field
            TextField(
              controller: _portionController,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Порция (г)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Live recalculated macros
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.getCardColor(context),
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                border: Border.all(color: AppTheme.getBorderColor(context)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _MacroChip(
                      label: 'Ккал',
                      value: '$_calcCalories',
                      color: AppTheme.calorieColor),
                  _MacroChip(
                      label: 'Б',
                      value: '${_calcProteins}г',
                      color: AppTheme.proteinColor),
                  _MacroChip(
                      label: 'Ж',
                      value: '${_calcFats}г',
                      color: AppTheme.fatColor),
                  _MacroChip(
                      label: 'У',
                      value: '${_calcCarbs}г',
                      color: AppTheme.carbsColor),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Time picker
            GestureDetector(
              onTap: _pickTime,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  border: Border.all(color: AppTheme.getBorderColor(context)),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.access_time_rounded, size: 20),
                    const SizedBox(width: 12),
                    Text(
                      'Время: ${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 16),
                    ),
                    const Spacer(),
                    Icon(Icons.edit_rounded,
                        size: 18, color: AppTheme.getTextMuted(context)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Meal type chips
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
              children:
                  ['breakfast', 'lunch', 'dinner', 'snack'].map((type) {
                final selected = _mealType == type;
                return ChoiceChip(
                  label: Text(_mealLabel(type)),
                  selected: selected,
                  selectedColor:
                      AppTheme.primaryColor.withValues(alpha: 0.2),
                  checkmarkColor: AppTheme.primaryColor,
                  onSelected: (_) => setState(() => _mealType = type),
                );
              }).toList(),
            ),
            const SizedBox(height: 32),

            // Save button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                ),
                child: const Text(
                  'Сохранить',
                  style:
                      TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Delete button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _delete,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.error,
                  side: const BorderSide(color: AppTheme.error),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                ),
                child: const Text(
                  'Удалить',
                  style:
                      TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MacroChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MacroChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: AppTheme.getTextMuted(context),
          ),
        ),
      ],
    );
  }
}
