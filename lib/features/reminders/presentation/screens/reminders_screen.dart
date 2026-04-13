import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../water/providers/water_reminder_provider.dart';
import '../../providers/meal_reminder_provider.dart';

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  @override
  Widget build(BuildContext context) {
    final mealState = ref.watch(mealReminderProvider);
    final waterState = ref.watch(waterReminderProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text('Напоминания'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        children: [
          if (kIsWeb) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.info.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                border: Border.all(color: AppTheme.info.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded,
                      color: AppTheme.info, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Уведомления доступны только в мобильном приложении',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.getTextSecondary(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Section title
          Text(
            'Приёмы пищи',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.getTextPrimary(context),
            ),
          ),
          const SizedBox(height: 12),

          // Meal cards
          _MealReminderCard(
            isDark: isDark,
            icon: Icons.wb_sunny_rounded,
            iconColor: const Color(0xFFFBBF24),
            name: 'Завтрак',
            mealType: 'breakfast',
            enabled: mealState.breakfastEnabled,
            time: mealState.breakfastTime,
            onToggle: (v) =>
                ref.read(mealReminderProvider.notifier).toggleMeal('breakfast', v),
            onTimeTap: () => _pickTime(context, 'breakfast', mealState.breakfastTime),
          ),
          const SizedBox(height: 10),

          _MealReminderCard(
            isDark: isDark,
            icon: Icons.restaurant_rounded,
            iconColor: AppTheme.primaryColor,
            name: 'Обед',
            mealType: 'lunch',
            enabled: mealState.lunchEnabled,
            time: mealState.lunchTime,
            onToggle: (v) =>
                ref.read(mealReminderProvider.notifier).toggleMeal('lunch', v),
            onTimeTap: () => _pickTime(context, 'lunch', mealState.lunchTime),
          ),
          const SizedBox(height: 10),

          _MealReminderCard(
            isDark: isDark,
            icon: Icons.dinner_dining_rounded,
            iconColor: const Color(0xFF8B5CF6),
            name: 'Ужин',
            mealType: 'dinner',
            enabled: mealState.dinnerEnabled,
            time: mealState.dinnerTime,
            onToggle: (v) =>
                ref.read(mealReminderProvider.notifier).toggleMeal('dinner', v),
            onTimeTap: () => _pickTime(context, 'dinner', mealState.dinnerTime),
          ),
          const SizedBox(height: 10),

          _MealReminderCard(
            isDark: isDark,
            icon: Icons.apple_rounded,
            iconColor: const Color(0xFFEF4444),
            name: 'Перекус',
            mealType: 'snack',
            enabled: mealState.snackEnabled,
            time: mealState.snackTime,
            onToggle: (v) =>
                ref.read(mealReminderProvider.notifier).toggleMeal('snack', v),
            onTimeTap: () => _pickTime(context, 'snack', mealState.snackTime),
          ),

          const SizedBox(height: 24),

          // Water reminders section
          Text(
            'Вода',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.getTextPrimary(context),
            ),
          ),
          const SizedBox(height: 12),

          _buildWaterReminderCard(isDark, waterState),

          const SizedBox(height: 24),

          // Save button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                await ref.read(mealReminderProvider.notifier).scheduleAll();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Напоминания сохранены'),
                      backgroundColor: AppTheme.primaryColor,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      ),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                ),
              ),
              child: const Text(
                'Сохранить',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Future<void> _pickTime(
      BuildContext context, String mealType, String currentTime) async {
    final parts = currentTime.split(':');
    final initialTime = TimeOfDay(
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    );

    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppTheme.primaryColor,
                ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final timeStr =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      ref.read(mealReminderProvider.notifier).updateMealTime(mealType, timeStr);
    }
  }

  Widget _buildWaterReminderCard(bool isDark, WaterReminderState waterState) {
    const waterBlue = Color(0xFF3B82F6);
    const intervals = [15, 30, 45, 60, 90, 120];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : AppTheme.cardColorLight,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.getBorderColor(context)),
        boxShadow: AppTheme.shadowSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: waterBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: const Icon(Icons.water_drop_rounded,
                    color: waterBlue, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Напоминания о воде',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.getTextPrimary(context),
                  ),
                ),
              ),
              Switch.adaptive(
                value: waterState.isEnabled,
                activeColor: waterBlue,
                onChanged: (v) =>
                    ref.read(waterReminderProvider.notifier).toggleReminders(v),
              ),
            ],
          ),
          if (waterState.isEnabled) ...[
            const SizedBox(height: 14),
            Text(
              'Интервал',
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.getTextMuted(context),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: intervals.map((m) {
                final selected = waterState.intervalMinutes == m;
                return GestureDetector(
                  onTap: () => ref
                      .read(waterReminderProvider.notifier)
                      .updateSettings(intervalMinutes: m),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: selected
                          ? waterBlue
                          : waterBlue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      border: Border.all(
                        color: selected
                            ? waterBlue
                            : waterBlue.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      '$m мин',
                      style: TextStyle(
                        color: selected ? Colors.white : waterBlue,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            Text(
              'С ${waterState.startHour}:00 до ${waterState.endHour}:00',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.getTextMuted(context),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MealReminderCard extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final Color iconColor;
  final String name;
  final String mealType;
  final bool enabled;
  final String time;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTimeTap;

  const _MealReminderCard({
    required this.isDark,
    required this.icon,
    required this.iconColor,
    required this.name,
    required this.mealType,
    required this.enabled,
    required this.time,
    required this.onToggle,
    required this.onTimeTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : AppTheme.cardColorLight,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.getBorderColor(context)),
        boxShadow: AppTheme.shadowSm,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.getTextPrimary(context),
                  ),
                ),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: onTimeTap,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 15,
                        color: enabled
                            ? AppTheme.primaryColor
                            : AppTheme.getTextMuted(context),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        time,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: enabled
                              ? AppTheme.primaryColor
                              : AppTheme.getTextMuted(context),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.edit_rounded,
                        size: 13,
                        color: AppTheme.getTextMuted(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: enabled,
            activeColor: AppTheme.primaryColor,
            onChanged: onToggle,
          ),
        ],
      ),
    );
  }
}
