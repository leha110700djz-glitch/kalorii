import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

import '../../../home/providers/nutrition_provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/food_icon.dart';
import '../../../../core/widgets/network_food_image.dart';
import '../../../../core/storage/local_storage.dart';

class DiaryScreen extends ConsumerStatefulWidget {
  const DiaryScreen({super.key});

  @override
  ConsumerState<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends ConsumerState<DiaryScreen> {
  DateTime _selected = DateTime.now();

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selected,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      locale: const Locale('ru'),
    );
    if (picked == null) return;

    setState(() => _selected = picked);
    await ref.read(nutritionProvider.notifier).loadDate(picked);
  }

  @override
  void initState() {
    super.initState();
    // Ensure selected date is loaded (if user opened history)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(nutritionProvider.notifier).loadDate(_selected);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(nutritionProvider);
    final entries = state.entries;

    final grouped = <String, List<Map<String, dynamic>>>{
      'breakfast': [],
      'lunch': [],
      'dinner': [],
      'snack': [],
    };
    for (final e in entries) {
      final mt = (e['meal_type']?.toString() ?? _inferMealFromTime(e['time']?.toString())) ?? 'snack';
      (grouped[mt] ?? grouped['snack']!).add(e);
    }

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text('Дневник'),
        actions: [
          IconButton(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_month),
            tooltip: 'Выбрать дату',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  DateFormat('d MMMM yyyy', 'ru').format(_selected),
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                const Spacer(),
                Text(
                  '${state.totalCalories} ккал',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _TotalsRow(
              p: state.totalProteins,
              f: state.totalFats,
              c: state.totalCarbs,
              w: state.totalWater,
            ),
            const SizedBox(height: 16),
            Expanded(
              child: entries.isEmpty
                  ? Center(
                      child: Text(
                        'Записей нет',
                        style: TextStyle(color: AppTheme.getTextMuted(context)),
                      ),
                    )
                  : ListView(
                      children: [
                        _MealSection(
                          title: 'Завтрак',
                          subtitle: 'Утренний приём пищи',
                          icon: Icons.free_breakfast_rounded,
                          entries: grouped['breakfast']!,
                          onAdd: () => _addToMeal('breakfast'),
                          onEdit: _editEntry,
                          onDelete: _deleteEntry,
                        ),
                        const SizedBox(height: 12),
                        _MealSection(
                          title: 'Обед',
                          subtitle: 'Основной приём пищи',
                          icon: Icons.lunch_dining_rounded,
                          entries: grouped['lunch']!,
                          onAdd: () => _addToMeal('lunch'),
                          onEdit: _editEntry,
                          onDelete: _deleteEntry,
                        ),
                        const SizedBox(height: 12),
                        _MealSection(
                          title: 'Ужин',
                          subtitle: 'Вечерний приём пищи',
                          icon: Icons.dinner_dining_rounded,
                          entries: grouped['dinner']!,
                          onAdd: () => _addToMeal('dinner'),
                          onEdit: _editEntry,
                          onDelete: _deleteEntry,
                        ),
                        const SizedBox(height: 12),
                        _MealSection(
                          title: 'Перекусы',
                          subtitle: 'Между приёмами пищи',
                          icon: Icons.emoji_food_beverage_rounded,
                          entries: grouped['snack']!,
                          onAdd: () => _addToMeal('snack'),
                          onEdit: _editEntry,
                          onDelete: _deleteEntry,
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _addToMeal(String mealType) {
    LocalStorage.setSetting('pending_meal_type', mealType);
    // Let user choose: scanner or manual search
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: AppTheme.getSurfaceColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusXl)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Добавить в ${_mealLabel(mealType)}',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      context.push('/scanner');
                    },
                    icon: const Icon(Icons.camera_alt_rounded),
                    label: const Text('Сканер'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      context.push('/add-food');
                    },
                    icon: const Icon(Icons.search_rounded),
                    label: const Text('Поиск'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  context.push('/text-food');
                },
                icon: const Icon(Icons.edit_note_rounded),
                label: const Text('Ввести вручную'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _deleteEntry(Map<String, dynamic> e) {
    final id = (e['id'] as num?)?.toInt();
    if (id == null) return;
    ref.read(nutritionProvider.notifier).removeEntry(id);
  }

  void _editEntry(Map<String, dynamic> e) {
    final id = (e['id'] as num?)?.toInt();
    if (id == null) return;

    final nameC = TextEditingController(text: e['name']?.toString() ?? '');
    final portionC = TextEditingController(text: (e['portion'] ?? 0).toString());
    final timeC = TextEditingController(text: e['time']?.toString() ?? DateFormat('HH:mm').format(DateTime.now()));
    String mealType = (e['meal_type']?.toString() ?? 'snack');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppTheme.getSurfaceColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusXl)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 8,
          bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: StatefulBuilder(
          builder: (context, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Редактировать', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
              const SizedBox(height: 12),
              TextField(
                controller: nameC,
                decoration: const InputDecoration(labelText: 'Название'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: portionC,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Порция (г)'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: timeC,
                      decoration: const InputDecoration(labelText: 'Время (HH:mm)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: mealType,
                decoration: const InputDecoration(labelText: 'Приём пищи'),
                items: const [
                  DropdownMenuItem(value: 'breakfast', child: Text('Завтрак')),
                  DropdownMenuItem(value: 'lunch', child: Text('Обед')),
                  DropdownMenuItem(value: 'dinner', child: Text('Ужин')),
                  DropdownMenuItem(value: 'snack', child: Text('Перекус')),
                ],
                onChanged: (v) => setState(() => mealType = v ?? 'snack'),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Отмена'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        final grams = int.tryParse(portionC.text.trim());
                        ref.read(nutritionProvider.notifier).updateEntry(
                              id: id,
                              name: nameC.text.trim().isEmpty ? null : nameC.text.trim(),
                              portionGrams: grams,
                              time: timeC.text.trim().isEmpty ? null : timeC.text.trim(),
                              mealType: mealType,
                            );
                        Navigator.pop(context);
                      },
                      child: const Text('Сохранить'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _mealLabel(String mealType) {
    switch (mealType) {
      case 'breakfast':
        return 'завтрак';
      case 'lunch':
        return 'обед';
      case 'dinner':
        return 'ужин';
      default:
        return 'перекус';
    }
  }

  String? _inferMealFromTime(String? hhmm) {
    if (hhmm == null || !hhmm.contains(':')) return null;
    final hour = int.tryParse(hhmm.split(':').first);
    if (hour == null) return null;
    if (hour >= 5 && hour < 11) return 'breakfast';
    if (hour >= 11 && hour < 16) return 'lunch';
    if (hour >= 16 && hour < 21) return 'dinner';
    return 'snack';
  }
}

class _MealSection extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Map<String, dynamic>> entries;
  final VoidCallback onAdd;
  final void Function(Map<String, dynamic>) onEdit;
  final void Function(Map<String, dynamic>) onDelete;

  const _MealSection({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.entries,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.getCardColor(context),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.getBorderColor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppTheme.primaryColor),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text(subtitle, style: TextStyle(color: AppTheme.getTextMuted(context), fontSize: 12)),
                  ],
                ),
              ),
              IconButton(
                onPressed: onAdd,
                icon: const Icon(Icons.add_circle_outline_rounded),
                tooltip: 'Добавить',
              ),
            ],
          ),
          if (entries.isEmpty) ...[
            const SizedBox(height: 10),
            Text('Пока пусто', style: TextStyle(color: AppTheme.getTextMuted(context))),
          ] else ...[
            const SizedBox(height: 10),
            ...entries.map((e) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _DiaryEntryRow(entry: e, onEdit: onEdit, onDelete: onDelete),
                )),
          ],
        ],
      ),
    );
  }
}

class _DiaryEntryRow extends StatelessWidget {
  final Map<String, dynamic> entry;
  final void Function(Map<String, dynamic>) onEdit;
  final void Function(Map<String, dynamic>) onDelete;

  const _DiaryEntryRow({required this.entry, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/edit-food-entry', extra: entry),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.10)),
        ),
        child: Row(
          children: [
            NetworkFoodImage(
              name: entry['name']?.toString() ?? 'Еда',
              category: entry['category']?.toString(),
              size: 44,
              borderRadius: 10,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry['name']?.toString() ?? 'Еда',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${entry['portion'] ?? 0} г • ${entry['time'] ?? ''}',
                    style: TextStyle(color: AppTheme.getTextMuted(context), fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${entry['calories'] ?? 0}', style: const TextStyle(fontWeight: FontWeight.w800)),
                Text('ккал', style: TextStyle(color: AppTheme.getTextMuted(context), fontSize: 11)),
              ],
            ),
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'edit') onEdit(entry);
                if (v == 'delete') onDelete(entry);
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Редактировать')),
                PopupMenuItem(value: 'delete', child: Text('Удалить')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TotalsRow extends StatelessWidget {
  final int p;
  final int f;
  final int c;
  final int w;

  const _TotalsRow({required this.p, required this.f, required this.c, required this.w});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Chip(label: 'Б', value: '$pг'),
        const SizedBox(width: 8),
        _Chip(label: 'Ж', value: '$fг'),
        const SizedBox(width: 8),
        _Chip(label: 'У', value: '$cг'),
        const Spacer(),
        _Chip(icon: Icons.water_drop_rounded, value: '$wмл'),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final String? label;
  final IconData? icon;
  final String value;

  const _Chip({this.label, this.icon, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null)
            Icon(icon, size: 14, color: AppTheme.primaryColor)
          else
            Text(label ?? '', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
          const SizedBox(width: 6),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
        ],
      ),
    );
  }
}


