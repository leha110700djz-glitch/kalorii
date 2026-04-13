import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../home/providers/nutrition_provider.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final nutritionState = ref.watch(nutritionProvider);
    final user = authState.user;

    final targetCal = user?['target_calories'] ?? 2000;
    final currentCal = nutritionState.totalCalories;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Аналитика'),
        actions: [
          TextButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.calendar_today, size: 16),
            label: const Text('Неделя'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.getCardColor(context),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Калории за неделю', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: AppTheme.success.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                        child: const Text('В норме', style: TextStyle(color: AppTheme.success, fontWeight: FontWeight.w600, fontSize: 12)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 200,
                    child: BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: targetCal.toDouble() * 1.2,
                        barTouchData: BarTouchData(enabled: true),
                        titlesData: FlTitlesData(
                          show: true,
                          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (value, meta) => Text(['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'][value.toInt() % 7], style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)))),
                          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        ),
                        gridData: FlGridData(show: true, drawVerticalLine: false, horizontalInterval: targetCal / 4, getDrawingHorizontalLine: (value) => FlLine(color: Colors.white.withValues(alpha: 0.05), strokeWidth: 1)),
                        borderData: FlBorderData(show: false),
                        barGroups: List.generate(7, (i) {
                          final value = i == 6 ? currentCal.toDouble() : (targetCal * (0.7 + (i * 0.05))).toDouble();
                          return BarChartGroupData(
                            x: i,
                            barRods: [BarChartRodData(toY: value, color: i == 6 ? AppTheme.primaryColor : AppTheme.primaryColor.withValues(alpha: 0.5), width: 24, borderRadius: const BorderRadius.vertical(top: Radius.circular(6)))],
                          );
                        }),
                        extraLinesData: ExtraLinesData(horizontalLines: [HorizontalLine(y: targetCal.toDouble(), color: AppTheme.success, strokeWidth: 2, dashArray: [5, 5])]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(width: 12, height: 12, decoration: BoxDecoration(color: AppTheme.primaryColor, borderRadius: BorderRadius.circular(3))),
                      const SizedBox(width: 8),
                      const Text('Калории', style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                      const SizedBox(width: 24),
                      Container(width: 12, height: 3, color: AppTheme.success),
                      const SizedBox(width: 8),
                      const Text('Цель', style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 16),
            
            Row(
              children: [
                Expanded(child: _StatCard(icon: Icons.local_fire_department_rounded, label: 'Среднее', value: '${(targetCal * 0.92).round()}', unit: 'ккал/день')),
                const SizedBox(width: 12),
                Expanded(child: _StatCard(icon: Icons.show_chart_rounded, label: 'Макс.', value: '$currentCal', unit: 'ккал')),
              ],
            ),
            
            const SizedBox(height: 16),
            
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: AppTheme.cardColor, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withValues(alpha: 0.05))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Макронутриенты', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 180,
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 50,
                        sections: [
                          PieChartSectionData(value: nutritionState.totalProteins.toDouble() * 4, color: const Color(0xFF3B82F6), title: '${(nutritionState.totalProteins * 4 / (nutritionState.totalCalories == 0 ? 1 : nutritionState.totalCalories) * 100).round()}%', titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                          PieChartSectionData(value: nutritionState.totalFats.toDouble() * 9, color: const Color(0xFF22C55E), title: '${(nutritionState.totalFats * 9 / (nutritionState.totalCalories == 0 ? 1 : nutritionState.totalCalories) * 100).round()}%', titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                          PieChartSectionData(value: nutritionState.totalCarbs.toDouble() * 4, color: const Color(0xFFF59E0B), title: '${(nutritionState.totalCarbs * 4 / (nutritionState.totalCalories == 0 ? 1 : nutritionState.totalCalories) * 100).round()}%', titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _MacroLegend(color: const Color(0xFF3B82F6), label: 'Белки', value: '${nutritionState.totalProteins}г'),
                      _MacroLegend(color: const Color(0xFF22C55E), label: 'Жиры', value: '${nutritionState.totalFats}г'),
                      _MacroLegend(color: const Color(0xFFF59E0B), label: 'Углеводы', value: '${nutritionState.totalCarbs}г'),
                    ],
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 16),
            
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: AppTheme.cardColor, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withValues(alpha: 0.05))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Достижения', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  const SizedBox(height: 16),
                  const _AchievementItem(icon: Icons.local_fire_department_rounded, title: '7 дней подряд', subtitle: 'Отслеживаете питание каждый день', unlocked: true),
                  const _AchievementItem(icon: Icons.restaurant_rounded, title: '100 блюд', subtitle: 'Отсканировано 100 блюд', unlocked: true),
                  const _AchievementItem(icon: Icons.water_drop_rounded, title: 'Водный баланс', subtitle: 'Неделя с нормой воды', unlocked: false),
                ],
              ),
            ),
            
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label, value, unit;
  const _StatCard({required this.icon, required this.label, required this.value, required this.unit});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppTheme.cardColor, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withValues(alpha: 0.05))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [Icon(icon, size: 20, color: AppTheme.primaryColor), const SizedBox(width: 8), Text(label, style: const TextStyle(color: AppTheme.textMuted))]),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
          Text(unit, style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
        ],
      ),
    );
  }
}

class _MacroLegend extends StatelessWidget {
  final Color color;
  final String label, value;
  const _MacroLegend({required this.color, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
      ],
    );
  }
}

class _AchievementItem extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final bool unlocked;
  const _AchievementItem({required this.icon, required this.title, required this.subtitle, required this.unlocked});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(color: unlocked ? AppTheme.primaryColor.withValues(alpha: 0.1) : Colors.white.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(12)),
            child: Center(child: Icon(icon, size: 24, color: unlocked ? AppTheme.primaryColor : Colors.grey)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: unlocked ? AppTheme.textPrimary : AppTheme.textMuted)),
              Text(subtitle, style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
            ]),
          ),
          if (unlocked) const Icon(Icons.check_circle, color: AppTheme.success) else Icon(Icons.lock_outline, color: AppTheme.textMuted),
        ],
      ),
    );
  }
}
