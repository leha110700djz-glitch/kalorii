import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/local_storage.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

class MealReminderState {
  final bool breakfastEnabled;
  final String breakfastTime;
  final bool lunchEnabled;
  final String lunchTime;
  final bool dinnerEnabled;
  final String dinnerTime;
  final bool snackEnabled;
  final String snackTime;

  const MealReminderState({
    this.breakfastEnabled = false,
    this.breakfastTime = '08:00',
    this.lunchEnabled = false,
    this.lunchTime = '13:00',
    this.dinnerEnabled = false,
    this.dinnerTime = '19:00',
    this.snackEnabled = false,
    this.snackTime = '16:00',
  });

  MealReminderState copyWith({
    bool? breakfastEnabled,
    String? breakfastTime,
    bool? lunchEnabled,
    String? lunchTime,
    bool? dinnerEnabled,
    String? dinnerTime,
    bool? snackEnabled,
    String? snackTime,
  }) {
    return MealReminderState(
      breakfastEnabled: breakfastEnabled ?? this.breakfastEnabled,
      breakfastTime: breakfastTime ?? this.breakfastTime,
      lunchEnabled: lunchEnabled ?? this.lunchEnabled,
      lunchTime: lunchTime ?? this.lunchTime,
      dinnerEnabled: dinnerEnabled ?? this.dinnerEnabled,
      dinnerTime: dinnerTime ?? this.dinnerTime,
      snackEnabled: snackEnabled ?? this.snackEnabled,
      snackTime: snackTime ?? this.snackTime,
    );
  }
}

class MealReminderNotifier extends StateNotifier<MealReminderState> {
  final FlutterLocalNotificationsPlugin? _notifications;

  MealReminderNotifier(this._notifications) : super(const MealReminderState()) {
    _init();
  }

  static const _notificationIds = {
    'breakfast': 3000,
    'lunch': 3001,
    'dinner': 3002,
    'snack': 3003,
  };

  static const _messages = {
    'breakfast': 'Время завтрака! Начните день с правильного питания',
    'lunch': 'Пора обедать! Не забудьте записать приём пищи',
    'dinner': 'Время ужина! Запишите калории',
    'snack': 'Перекус поможет не переедать',
  };

  static const _titles = {
    'breakfast': 'Завтрак',
    'lunch': 'Обед',
    'dinner': 'Ужин',
    'snack': 'Перекус',
  };

  Future<void> _init() async {
    final settings = await LocalStorage.getMealReminderSettings();
    if (settings != null) {
      state = MealReminderState(
        breakfastEnabled: settings['breakfastEnabled'] as bool? ?? false,
        breakfastTime: settings['breakfastTime'] as String? ?? '08:00',
        lunchEnabled: settings['lunchEnabled'] as bool? ?? false,
        lunchTime: settings['lunchTime'] as String? ?? '13:00',
        dinnerEnabled: settings['dinnerEnabled'] as bool? ?? false,
        dinnerTime: settings['dinnerTime'] as String? ?? '19:00',
        snackEnabled: settings['snackEnabled'] as bool? ?? false,
        snackTime: settings['snackTime'] as String? ?? '16:00',
      );

      if (_notifications != null) {
        await scheduleAll();
      }
    }
  }

  Future<void> toggleMeal(String mealType, bool enabled) async {
    switch (mealType) {
      case 'breakfast':
        state = state.copyWith(breakfastEnabled: enabled);
        break;
      case 'lunch':
        state = state.copyWith(lunchEnabled: enabled);
        break;
      case 'dinner':
        state = state.copyWith(dinnerEnabled: enabled);
        break;
      case 'snack':
        state = state.copyWith(snackEnabled: enabled);
        break;
    }
    await _saveSettings();

    if (_notifications == null) return;
    if (enabled) {
      await _scheduleMeal(mealType);
    } else {
      await _notifications!.cancel(_notificationIds[mealType]!);
    }
  }

  Future<void> updateMealTime(String mealType, String time) async {
    switch (mealType) {
      case 'breakfast':
        state = state.copyWith(breakfastTime: time);
        break;
      case 'lunch':
        state = state.copyWith(lunchTime: time);
        break;
      case 'dinner':
        state = state.copyWith(dinnerTime: time);
        break;
      case 'snack':
        state = state.copyWith(snackTime: time);
        break;
    }
    await _saveSettings();

    if (_notifications == null) return;
    if (_isMealEnabled(mealType)) {
      await _scheduleMeal(mealType);
    }
  }

  Future<void> scheduleAll() async {
    if (_notifications == null) return;
    await cancelAll();

    for (final mealType in _notificationIds.keys) {
      if (_isMealEnabled(mealType)) {
        await _scheduleMeal(mealType);
      }
    }
  }

  Future<void> cancelAll() async {
    if (_notifications == null) return;
    for (final id in _notificationIds.values) {
      await _notifications!.cancel(id);
    }
  }

  bool _isMealEnabled(String mealType) {
    switch (mealType) {
      case 'breakfast':
        return state.breakfastEnabled;
      case 'lunch':
        return state.lunchEnabled;
      case 'dinner':
        return state.dinnerEnabled;
      case 'snack':
        return state.snackEnabled;
      default:
        return false;
    }
  }

  String _getMealTime(String mealType) {
    switch (mealType) {
      case 'breakfast':
        return state.breakfastTime;
      case 'lunch':
        return state.lunchTime;
      case 'dinner':
        return state.dinnerTime;
      case 'snack':
        return state.snackTime;
      default:
        return '12:00';
    }
  }

  Future<void> _scheduleMeal(String mealType) async {
    if (_notifications == null) return;

    final id = _notificationIds[mealType]!;
    final title = _titles[mealType]!;
    final body = _messages[mealType]!;
    final timeStr = _getMealTime(mealType);
    final parts = timeStr.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);

    await _notifications!.cancel(id);

    final now = DateTime.now();
    var scheduledDate = DateTime(now.year, now.month, now.day, hour, minute);
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    final tzDate = _convertToTZDateTime(scheduledDate);

    await _notifications!.zonedSchedule(
      id,
      title,
      body,
      tzDate,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'meal_reminders',
          'Напоминания о приёмах пищи',
          channelDescription: 'Напоминания о времени приёма пищи',
          importance: Importance.high,
          priority: Priority.high,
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
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  tz.TZDateTime _convertToTZDateTime(DateTime dt) {
    final location = tz.local;
    return tz.TZDateTime(
        location, dt.year, dt.month, dt.day, dt.hour, dt.minute);
  }

  Future<void> _saveSettings() async {
    await LocalStorage.saveMealReminderSettings({
      'breakfastEnabled': state.breakfastEnabled,
      'breakfastTime': state.breakfastTime,
      'lunchEnabled': state.lunchEnabled,
      'lunchTime': state.lunchTime,
      'dinnerEnabled': state.dinnerEnabled,
      'dinnerTime': state.dinnerTime,
      'snackEnabled': state.snackEnabled,
      'snackTime': state.snackTime,
    });
  }
}

final mealReminderProvider =
    StateNotifierProvider<MealReminderNotifier, MealReminderState>((ref) {
  if (kIsWeb) {
    return MealReminderNotifier(null);
  }

  final notifications = FlutterLocalNotificationsPlugin();

  const androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');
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

  return MealReminderNotifier(notifications);
});
