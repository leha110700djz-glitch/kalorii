import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/storage/local_storage.dart';
import '../../../../core/theme/app_theme.dart';

class SleepScreen extends ConsumerStatefulWidget {
  const SleepScreen({super.key});

  @override
  ConsumerState<SleepScreen> createState() => _SleepScreenState();
}

class _SleepScreenState extends ConsumerState<SleepScreen> {
  List<Map<String, dynamic>> _logs = const [];

  @override
  void initState() {
    super.initState();
    _logs = LocalStorage.getSleepLogs();
  }

  Future<void> _addLog() async {
    TimeOfDay? bed = const TimeOfDay(hour: 23, minute: 0);
    TimeOfDay? wake = const TimeOfDay(hour: 7, minute: 0);

    final bedPicked = await showTimePicker(context: context, initialTime: bed);
    if (bedPicked == null) return;
    bed = bedPicked;

    final wakePicked = await showTimePicker(context: context, initialTime: wake);
    if (wakePicked == null) return;
    wake = wakePicked;

    final now = DateTime.now();
    final bedDt = DateTime(now.year, now.month, now.day, bed.hour, bed.minute);
    var wakeDt = DateTime(now.year, now.month, now.day, wake.hour, wake.minute);
    if (wakeDt.isBefore(bedDt)) {
      wakeDt = wakeDt.add(const Duration(days: 1));
    }

    final minutes = wakeDt.difference(bedDt).inMinutes;
    final log = {
      'date': DateFormat('yyyy-MM-dd').format(now),
      'bed': '${bed.hour.toString().padLeft(2, '0')}:${bed.minute.toString().padLeft(2, '0')}',
      'wake': '${wakeDt.hour.toString().padLeft(2, '0')}:${wakeDt.minute.toString().padLeft(2, '0')}',
      'minutes': minutes,
    };

    final next = [log, ..._logs];
    await LocalStorage.setSleepLogs(next);
    setState(() => _logs = next);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text('Сон'),
        actions: [
          IconButton(onPressed: _addLog, icon: const Icon(Icons.add)),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: _logs.isEmpty
            ? Center(
                child: Text(
                  'Добавьте первую запись сна',
                  style: TextStyle(color: AppTheme.getTextMuted(context)),
                ),
              )
            : ListView.separated(
                itemCount: _logs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final l = _logs[i];
                  final minutes = (l['minutes'] as int?) ?? 0;
                  final h = minutes ~/ 60;
                  final m = minutes % 60;
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
                      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                      border: Border.all(color: AppTheme.getBorderColor(context)),
                    ),
                    child: Row(
                      children: [
                        const Text('😴', style: TextStyle(fontSize: 22)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l['date'] ?? '',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Сон: ${l['bed']} → ${l['wake']}',
                                style: TextStyle(
                                  color: AppTheme.getTextMuted(context),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${h}ч ${m}м',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}


