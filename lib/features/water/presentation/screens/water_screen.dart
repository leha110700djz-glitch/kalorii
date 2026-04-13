import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../home/providers/nutrition_provider.dart';
import '../../providers/water_reminder_provider.dart';

const Color _waterBlue = Color(0xFF3B82F6);

class WaterScreen extends ConsumerStatefulWidget {
  const WaterScreen({super.key});

  @override
  ConsumerState<WaterScreen> createState() => _WaterScreenState();
}

class _WaterScreenState extends ConsumerState<WaterScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _waveAnim;

  /// Local history of water additions for today (amount, time).
  final List<_WaterEntry> _history = [];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _waveAnim = Tween<double>(begin: 0, end: 2 * pi).animate(_animController);
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _addWater(int ml) {
    ref.read(waterReminderProvider.notifier).addWaterIntake(ml);
    ref.read(nutritionProvider.notifier).addWater(ml);
    setState(() {
      _history.insert(0, _WaterEntry(ml: ml, time: DateTime.now()));
    });
  }

  void _showCustomAmountDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.getCardColor(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        ),
        title: const Text('Свой объём'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            hintText: 'мл',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Отмена',
                style: TextStyle(color: AppTheme.getTextMuted(context))),
          ),
          TextButton(
            onPressed: () {
              final ml = int.tryParse(controller.text);
              if (ml != null && ml > 0) {
                _addWater(ml);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Добавить',
                style: TextStyle(color: _waterBlue, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _showGoalDialog() {
    final ws = ref.read(waterReminderProvider);
    double goal = ws.dailyGoal.toDouble();
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.getCardColor(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          ),
          title: const Text('Цель на день'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${goal.round()} мл',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: _waterBlue,
                ),
              ),
              const SizedBox(height: 12),
              Slider(
                value: goal,
                min: 500,
                max: 5000,
                divisions: 45,
                activeColor: _waterBlue,
                inactiveColor: _waterBlue.withValues(alpha: 0.2),
                onChanged: (v) => setDialogState(() => goal = v),
              ),
              Text(
                'Рекомендуется 1500–3000 мл',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.getTextMuted(context),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Отмена',
                  style: TextStyle(color: AppTheme.getTextMuted(context))),
            ),
            TextButton(
              onPressed: () {
                ref
                    .read(waterReminderProvider.notifier)
                    .updateSettings(dailyGoal: goal.round());
                Navigator.pop(ctx);
              },
              child: const Text('Сохранить',
                  style: TextStyle(
                      color: _waterBlue, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  void _showResetConfirmation() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.getCardColor(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        ),
        title: const Text('Сбросить день?'),
        content:
            const Text('Данные о выпитой воде за сегодня будут обнулены.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Отмена',
                style: TextStyle(color: AppTheme.getTextMuted(context))),
          ),
          TextButton(
            onPressed: () {
              ref.read(waterReminderProvider.notifier).resetDailyIntake();
              setState(() => _history.clear());
              Navigator.pop(ctx);
            },
            child: const Text('Сбросить',
                style: TextStyle(
                    color: AppTheme.error, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(waterReminderProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final progress = (ws.currentIntake / ws.dailyGoal).clamp(0.0, 1.0);
    final remaining = (ws.dailyGoal - ws.currentIntake).clamp(0, ws.dailyGoal);
    final pct = (progress * 100).round();

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text('Вода'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.flag_rounded, color: _waterBlue),
            tooltip: 'Установить цель',
            onPressed: _showGoalDialog,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        children: [
          // --- Circular progress ---
          _buildProgressCard(isDark, ws, progress, pct),

          const SizedBox(height: 16),

          // --- Quick-add buttons ---
          _buildQuickAddCard(isDark),

          const SizedBox(height: 16),

          // --- Stats ---
          _buildStatsCard(isDark, ws, remaining, pct),

          const SizedBox(height: 16),

          // --- Reminder settings ---
          _buildReminderCard(isDark, ws),

          const SizedBox(height: 16),

          // --- History ---
          if (_history.isNotEmpty) _buildHistoryCard(isDark),

          const SizedBox(height: 16),

          // --- Reset ---
          Center(
            child: TextButton.icon(
              onPressed: _showResetConfirmation,
              icon: const Icon(Icons.refresh_rounded,
                  size: 18, color: AppTheme.error),
              label: const Text('Сбросить день',
                  style: TextStyle(color: AppTheme.error)),
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Circular progress
  // ---------------------------------------------------------------------------
  Widget _buildProgressCard(
      bool isDark, WaterReminderState ws, double progress, int pct) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 32),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : AppTheme.cardColorLight,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.getBorderColor(context)),
        boxShadow: AppTheme.shadowSm,
      ),
      child: Column(
        children: [
          SizedBox(
            width: 200,
            height: 200,
            child: AnimatedBuilder(
              animation: _waveAnim,
              builder: (context, child) {
                return CustomPaint(
                  painter: _WaterProgressPainter(
                    progress: progress,
                    wavePhase: _waveAnim.value,
                    color: _waterBlue,
                  ),
                  child: child,
                );
              },
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${ws.currentIntake}',
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                        color: _waterBlue,
                      ),
                    ),
                    Text(
                      'из ${ws.dailyGoal} мл',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppTheme.getTextMuted(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            progress >= 1.0 ? 'Цель достигнута!' : '$pct% выполнено',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: progress >= 1.0 ? AppTheme.success : _waterBlue,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Quick-add buttons
  // ---------------------------------------------------------------------------
  Widget _buildQuickAddCard(bool isDark) {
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
          const Text(
            'Добавить воду',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _QuickBtn(label: '+100 мл', icon: Icons.local_drink_rounded, onTap: () => _addWater(100)),
              _QuickBtn(label: '+200 мл', icon: Icons.coffee_rounded, onTap: () => _addWater(200)),
              _QuickBtn(label: '+250 мл', subtitle: 'стакан', icon: Icons.local_cafe_rounded, onTap: () => _addWater(250)),
              _QuickBtn(label: '+500 мл', subtitle: 'бутылка', icon: Icons.water_drop_rounded, onTap: () => _addWater(500)),
              _QuickBtn(label: '+1000 мл', subtitle: 'большая', icon: Icons.water_rounded, onTap: () => _addWater(1000)),
              _QuickBtn(label: 'Своё', icon: Icons.edit_rounded, onTap: _showCustomAmountDialog),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Stats card
  // ---------------------------------------------------------------------------
  Widget _buildStatsCard(
      bool isDark, WaterReminderState ws, int remaining, int pct) {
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
          const Text('Статистика',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                  child: _StatTile(
                      label: 'Выпито сегодня',
                      value: '${ws.currentIntake} мл',
                      icon: Icons.check_circle_rounded)),
              const SizedBox(width: 10),
              Expanded(
                  child: _StatTile(
                      label: 'Осталось до цели',
                      value: '$remaining мл',
                      icon: Icons.flag_rounded)),
              const SizedBox(width: 10),
              Expanded(
                  child: _StatTile(
                      label: '% выполнено',
                      value: '$pct%',
                      icon: Icons.pie_chart_rounded)),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Reminder settings
  // ---------------------------------------------------------------------------
  Widget _buildReminderCard(bool isDark, WaterReminderState ws) {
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Напоминания',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              Switch.adaptive(
                value: ws.isEnabled,
                activeColor: _waterBlue,
                onChanged: (v) =>
                    ref.read(waterReminderProvider.notifier).toggleReminders(v),
              ),
            ],
          ),
          if (ws.isEnabled) ...[
            const SizedBox(height: 12),
            Text('Интервал',
                style: TextStyle(
                    fontSize: 13, color: AppTheme.getTextMuted(context))),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: intervals.map((m) {
                final selected = ws.intervalMinutes == m;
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
                          ? _waterBlue
                          : _waterBlue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      border: Border.all(
                        color: selected
                            ? _waterBlue
                            : _waterBlue.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      '$m мин',
                      style: TextStyle(
                        color: selected ? Colors.white : _waterBlue,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Text(
              'С ${ws.startHour}:00 до ${ws.endHour}:00',
              style: TextStyle(
                  fontSize: 12, color: AppTheme.getTextMuted(context)),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // History
  // ---------------------------------------------------------------------------
  Widget _buildHistoryCard(bool isDark) {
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
          const Text('Сегодня',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 12),
          ...List.generate(_history.length, (i) {
            final e = _history[i];
            final time =
                '${e.time.hour.toString().padLeft(2, '0')}:${e.time.minute.toString().padLeft(2, '0')}';
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: _waterBlue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.water_drop_rounded,
                        size: 18, color: _waterBlue),
                  ),
                  const SizedBox(width: 12),
                  Text('+${e.ml} мл',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15)),
                  const Spacer(),
                  Text(time,
                      style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.getTextMuted(context))),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// =============================================================================
// Small helper widgets
// =============================================================================

class _QuickBtn extends StatelessWidget {
  final String label;
  final String? subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickBtn({
    required this.label,
    this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 100,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: _waterBlue.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: _waterBlue.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 22, color: _waterBlue),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(
                    color: _waterBlue,
                    fontWeight: FontWeight.w700,
                    fontSize: 13)),
            if (subtitle != null)
              Text(subtitle!,
                  style: TextStyle(
                      color: _waterBlue.withValues(alpha: 0.7), fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _waterBlue.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: _waterBlue),
          const SizedBox(height: 6),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: _waterBlue)),
          const SizedBox(height: 2),
          Text(label,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 11, color: AppTheme.getTextMuted(context))),
        ],
      ),
    );
  }
}

class _WaterEntry {
  final int ml;
  final DateTime time;
  const _WaterEntry({required this.ml, required this.time});
}

// =============================================================================
// Custom painter for circular water progress with wave effect
// =============================================================================

class _WaterProgressPainter extends CustomPainter {
  final double progress;
  final double wavePhase;
  final Color color;

  _WaterProgressPainter({
    required this.progress,
    required this.wavePhase,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;

    // Background circle
    final bgPaint = Paint()
      ..color = color.withValues(alpha: 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8;
    canvas.drawCircle(center, radius, bgPaint);

    // Progress arc
    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      2 * pi * progress,
      false,
      arcPaint,
    );

    // Clip to circle and draw water fill
    canvas.save();
    final clipPath = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius - 5));
    canvas.clipPath(clipPath);

    final waterLevel = size.height - (size.height * progress * 0.85) - 15;
    final wavePath = Path();
    wavePath.moveTo(0, size.height);

    for (double x = 0; x <= size.width; x++) {
      final y = waterLevel + 4 * sin((x / size.width * 2 * pi) + wavePhase);
      wavePath.lineTo(x, y);
    }
    wavePath.lineTo(size.width, size.height);
    wavePath.close();

    final waterPaint = Paint()
      ..color = color.withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;
    canvas.drawPath(wavePath, waterPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WaterProgressPainter old) =>
      old.progress != progress || old.wavePhase != wavePhase;
}

