import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/local_storage.dart';

// Conditional import: only use notifications on non-web platforms
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

class WaterReminderState {
  final bool isEnabled;
  final int intervalMinutes;
  final int startHour;
  final int endHour;
  final int dailyGoal;
  final int currentIntake;
  final List<DateTime> reminderTimes;

  const WaterReminderState({
    this.isEnabled = false,
    this.intervalMinutes = 60,
    this.startHour = 8,
    this.endHour = 22,
    this.dailyGoal = 2000,
    this.currentIntake = 0,
    this.reminderTimes = const [],
  });

  WaterReminderState copyWith({
    bool? isEnabled,
    int? intervalMinutes,
    int? startHour,
    int? endHour,
    int? dailyGoal,
    int? currentIntake,
    List<DateTime>? reminderTimes,
  }) {
    return WaterReminderState(
      isEnabled: isEnabled ?? this.isEnabled,
      intervalMinutes: intervalMinutes ?? this.intervalMinutes,
      startHour: startHour ?? this.startHour,
      endHour: endHour ?? this.endHour,
      dailyGoal: dailyGoal ?? this.dailyGoal,
      currentIntake: currentIntake ?? this.currentIntake,
      reminderTimes: reminderTimes ?? this.reminderTimes,
    );
  }
}

class WaterReminderNotifier extends StateNotifier<WaterReminderState> {
  final FlutterLocalNotificationsPlugin? _notifications;

  WaterReminderNotifier(this._notifications) : super(const WaterReminderState()) {
    _init();
  }

  Future<void> _init() async {
    final settings = await LocalStorage.getWaterReminderSettings();
    if (settings != null) {
      state = state.copyWith(
        isEnabled: settings['isEnabled'] as bool,
        intervalMinutes: settings['intervalMinutes'] as int,
        startHour: settings['startHour'] as int,
        endHour: settings['endHour'] as int,
        dailyGoal: settings['dailyGoal'] as int,
      );

      if (state.isEnabled && _notifications != null) {
        await _scheduleReminders();
      }
    }
  }

  Future<void> toggleReminders(bool enabled) async {
    state = state.copyWith(isEnabled: enabled);
    await _saveSettings();

    if (_notifications == null) return; // Web — no notifications
    if (enabled) {
      await _scheduleReminders();
    } else {
      await _cancelReminders();
    }
  }

  Future<void> updateSettings({
    int? intervalMinutes,
    int? startHour,
    int? endHour,
    int? dailyGoal,
  }) async {
    state = state.copyWith(
      intervalMinutes: intervalMinutes,
      startHour: startHour,
      endHour: endHour,
      dailyGoal: dailyGoal,
    );

    await _saveSettings();

    if (state.isEnabled && _notifications != null) {
      await _scheduleReminders();
    }
  }

  Future<void> addWaterIntake(int ml) async {
    final newIntake = state.currentIntake + ml;
    state = state.copyWith(currentIntake: newIntake);

    if (newIntake >= state.dailyGoal && _notifications != null) {
      await _showGoalAchievedNotification();
    }
  }

  void resetDailyIntake() {
    state = state.copyWith(currentIntake: 0);
  }

  Future<void> _scheduleReminders() async {
    if (_notifications == null) return;
    await _cancelReminders();

    final now = DateTime.now();
    final reminderTimes = <DateTime>[];

    for (var hour = state.startHour; hour <= state.endHour; hour++) {
      for (var minute = 0; minute < 60; minute += state.intervalMinutes) {
        var reminderTime = DateTime(now.year, now.month, now.day, hour, minute);
        if (reminderTime.isBefore(now)) {
          reminderTime = reminderTime.add(const Duration(days: 1));
        }
        reminderTimes.add(reminderTime);
      }
    }

    state = state.copyWith(reminderTimes: reminderTimes);

    for (var i = 0; i < reminderTimes.length; i++) {
      await _notifications!.zonedSchedule(
        1000 + i,
        'Время выпить воды',
        _getRandomReminderMessage(),
        _convertToTZDateTime(reminderTimes[i]),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'water_reminders',
            'Напоминания о воде',
            channelDescription: 'Напоминания выпить воды для поддержания водного баланса',
            importance: Importance.high,
            priority: Priority.high,
            color: Color(0xFF3B82F6),
            playSound: true,
            enableVibration: true,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  Future<void> _cancelReminders() async {
    if (_notifications == null) return;
    for (var i = 0; i < 100; i++) {
      await _notifications!.cancel(1000 + i);
    }
    state = state.copyWith(reminderTimes: []);
  }

  Future<void> _showGoalAchievedNotification() async {
    if (_notifications == null) return;
    await _notifications!.show(
      2000,
      'Цель достигнута',
      'Вы выпили ${state.dailyGoal}мл воды сегодня!',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'water_achievements',
          'Достижения по воде',
          channelDescription: 'Уведомления о достижении целей по воде',
          importance: Importance.max,
          priority: Priority.max,
          color: Color(0xFF22C55E),
          playSound: true,
          enableVibration: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  String _getRandomReminderMessage() {
    final messages = [
      'Не забудьте выпить воды.',
      'Пора освежиться стаканом воды.',
      'Ваше тело нуждается в гидратации.',
      'Выпейте воды для здоровья.',
      'Время водного перерыва.',
      'Поддерживайте водный баланс.',
      'Глоток воды — глоток здоровья.',
    ];
    return messages[DateTime.now().millisecond % messages.length];
  }

  tz.TZDateTime _convertToTZDateTime(DateTime dt) {
    final location = tz.local;
    return tz.TZDateTime(location, dt.year, dt.month, dt.day, dt.hour, dt.minute);
  }

  Future<void> _saveSettings() async {
    await LocalStorage.saveWaterReminderSettings({
      'isEnabled': state.isEnabled,
      'intervalMinutes': state.intervalMinutes,
      'startHour': state.startHour,
      'endHour': state.endHour,
      'dailyGoal': state.dailyGoal,
    });
  }
}

final waterReminderProvider = StateNotifierProvider<WaterReminderNotifier, WaterReminderState>((ref) {
  // On web, skip notification initialization entirely
  if (kIsWeb) {
    return WaterReminderNotifier(null);
  }

  final notifications = FlutterLocalNotificationsPlugin();

  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const iosSettings = DarwinInitializationSettings(
    requestAlertPermission: true,
    requestBadgePermission: true,
    requestSoundPermission: true,
  );
  const initSettings = InitializationSettings(
    android: androidSettings,
    iOS: iosSettings,
  );

  notifications.initialize(initSettings);

  return WaterReminderNotifier(notifications);
});
