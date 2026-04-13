import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/storage/local_storage.dart';
import '../../../../core/theme/app_theme.dart';

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  List<Map<String, dynamic>> _logs = const [];

  @override
  void initState() {
    super.initState();
    _logs = LocalStorage.getWeightLogs();
  }

  Future<void> _addWeight() async {
    final controller = TextEditingController();
    final res = await showDialog<double?>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Добавить вес'),
          content: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(hintText: 'Например: 82.5'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
            ElevatedButton(
              onPressed: () {
                final v = double.tryParse(controller.text.replaceAll(',', '.'));
                Navigator.pop(context, v);
              },
              child: const Text('Сохранить'),
            ),
          ],
        );
      },
    );
    if (res == null) return;

    final now = DateTime.now();
    final log = {
      'date': DateFormat('yyyy-MM-dd').format(now),
      'weight': res,
    };

    final next = [log, ..._logs];
    await LocalStorage.setWeightLogs(next);
    setState(() => _logs = next);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text('Прогресс'),
        actions: [
          IconButton(onPressed: _addWeight, icon: const Icon(Icons.add)),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: _logs.isEmpty
            ? Center(
                child: Text(
                  'Добавьте первую запись веса',
                  style: TextStyle(color: AppTheme.getTextMuted(context)),
                ),
              )
            : ListView.builder(
                itemCount: _logs.length + (_logs.length >= 2 ? 1 : 0),
                itemBuilder: (context, i) {
                  // First item: chart + BMI card (only when >= 2 logs)
                  if (_logs.length >= 2 && i == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _buildChartSection(context, isDark),
                    );
                  }
                  final logIndex = _logs.length >= 2 ? i - 1 : i;
                  final l = _logs[logIndex];
                  return Padding(
                    padding: EdgeInsets.only(bottom: logIndex < _logs.length - 1 ? 10 : 0),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
                        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                        border: Border.all(color: AppTheme.getBorderColor(context)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.monitor_weight_rounded, size: 22, color: AppTheme.primaryColor),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              l['date'] ?? '',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Text(
                            '${(l['weight'] as num).toStringAsFixed(1)} кг',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }

  Widget _buildChartSection(BuildContext context, bool isDark) {
    final profile = LocalStorage.getProfileDraft();
    final goalWeight = (profile?['target_weight'] as num?)?.toDouble();
    final heightCm = (profile?['height'] as num?)?.toDouble();

    // Sort logs by date ascending
    final sorted = List<Map<String, dynamic>>.from(_logs)
      ..sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));

    // Parse dates and weights
    final dates = sorted.map((l) => DateTime.parse(l['date'] as String)).toList();
    final weights = sorted.map((l) => (l['weight'] as num).toDouble()).toList();

    // Raw weight spots
    final rawSpots = <FlSpot>[];
    for (var i = 0; i < sorted.length; i++) {
      rawSpots.add(FlSpot(i.toDouble(), weights[i]));
    }

    // 7-day simple moving average spots
    final smaSpots = <FlSpot>[];
    for (var i = 0; i < weights.length; i++) {
      final start = (i - 6) < 0 ? 0 : (i - 6);
      final window = weights.sublist(start, i + 1);
      final avg = window.reduce((a, b) => a + b) / window.length;
      smaSpots.add(FlSpot(i.toDouble(), avg));
    }

    // Y-axis bounds
    var allValues = [...weights];
    if (goalWeight != null) allValues.add(goalWeight);
    final minY = (allValues.reduce((a, b) => a < b ? a : b) - 2).floorToDouble();
    final maxY = (allValues.reduce((a, b) => a > b ? a : b) + 2).ceilToDouble();

    // BMI calculation
    double? bmi;
    if (heightCm != null && heightCm > 0 && weights.isNotEmpty) {
      final heightM = heightCm / 100;
      bmi = weights.last / (heightM * heightM);
    }

    return Column(
      children: [
        Container(
          height: 200,
          padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(color: AppTheme.getBorderColor(context)),
          ),
          child: LineChart(
            LineChartData(
              minY: minY,
              maxY: maxY,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: ((maxY - minY) / 4).clamp(1, 10),
                getDrawingHorizontalLine: (_) => FlLine(
                  color: AppTheme.getBorderColor(context),
                  strokeWidth: 0.5,
                ),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 40,
                    interval: ((maxY - minY) / 4).clamp(1, 10),
                    getTitlesWidget: (value, _) => Text(
                      value.toInt().toString(),
                      style: TextStyle(
                        fontSize: 10,
                        color: AppTheme.getTextMuted(context),
                      ),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    interval: (sorted.length / 5).clamp(1, sorted.length.toDouble()).ceilToDouble(),
                    getTitlesWidget: (value, _) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= dates.length) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          DateFormat('dd.MM').format(dates[idx]),
                          style: TextStyle(
                            fontSize: 9,
                            color: AppTheme.getTextMuted(context),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              borderData: FlBorderData(show: false),
              extraLinesData: goalWeight != null
                  ? ExtraLinesData(horizontalLines: [
                      HorizontalLine(
                        y: goalWeight,
                        color: Colors.grey,
                        strokeWidth: 1,
                        dashArray: [6, 4],
                        label: HorizontalLineLabel(
                          show: true,
                          alignment: Alignment.topRight,
                          style: TextStyle(
                            fontSize: 9,
                            color: AppTheme.getTextMuted(context),
                          ),
                          labelResolver: (_) => 'Цель: ${goalWeight.toStringAsFixed(1)}',
                        ),
                      ),
                    ])
                  : ExtraLinesData(horizontalLines: []),
              lineBarsData: [
                // Raw weight line (green, with dots)
                LineChartBarData(
                  spots: rawSpots,
                  isCurved: false,
                  color: Colors.green,
                  barWidth: 1.5,
                  dotData: FlDotData(
                    show: true,
                    getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                      radius: 3,
                      color: Colors.green,
                      strokeWidth: 0,
                    ),
                  ),
                  belowBarData: BarAreaData(show: false),
                ),
                // 7-day SMA line (blue, thicker, smooth)
                LineChartBarData(
                  spots: smaSpots,
                  isCurved: true,
                  curveSmoothness: 0.3,
                  color: Colors.blue,
                  barWidth: 3,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(show: false),
                ),
              ],
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipItems: (touchedSpots) {
                    return touchedSpots.map((spot) {
                      final isRaw = spot.barIndex == 0;
                      return LineTooltipItem(
                        '${spot.y.toStringAsFixed(1)} кг',
                        TextStyle(
                          color: isRaw ? Colors.green : Colors.blue,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      );
                    }).toList();
                  },
                ),
              ),
            ),
          ),
        ),
        if (bmi != null) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              border: Border.all(color: AppTheme.getBorderColor(context)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'ИМТ: ',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.getTextMuted(context),
                  ),
                ),
                Text(
                  bmi.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _bmiCategory(bmi),
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.getTextMuted(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  String _bmiCategory(double bmi) {
    if (bmi < 18.5) return '(недостаточный вес)';
    if (bmi < 25) return '(норма)';
    if (bmi < 30) return '(избыточный вес)';
    return '(ожирение)';
  }
}
