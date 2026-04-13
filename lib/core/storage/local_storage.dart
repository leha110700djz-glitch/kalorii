import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class LocalStorage {
  static late Box _box;
  static FlutterSecureStorage? _secureStorage;

  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'user_data';
  static const String _onboardingKey = 'onboarding_complete';
  static const String _dailyDataKey = 'daily_data';
  static const String _settingsKey = 'settings';
  static const String _profileDraftKey = 'profile_draft';
  static const String _premiumKey = 'is_premium';
  static const String _sleepLogsKey = 'sleep_logs';
  static const String _weightLogsKey = 'weight_logs';
  static const String _trialStartKey = 'trial_start_date';
  static const String _paidSubExpiresKey = 'paid_sub_expires';

  static Future<void> init() async {
    _box = await Hive.openBox('kalorii');
    // FlutterSecureStorage is not supported on web
    if (!kIsWeb) {
      _secureStorage = const FlutterSecureStorage();
    }
  }

  // Auth Token — secure storage on mobile, Hive on web
  static Future<void> setToken(String token) async {
    if (kIsWeb) {
      await _box.put(_tokenKey, token);
    } else {
      await _secureStorage!.write(key: _tokenKey, value: token);
    }
  }

  static Future<String?> getToken() async {
    if (kIsWeb) {
      return _box.get(_tokenKey) as String?;
    }
    return await _secureStorage!.read(key: _tokenKey);
  }

  static Future<void> deleteToken() async {
    if (kIsWeb) {
      await _box.delete(_tokenKey);
    } else {
      await _secureStorage!.delete(key: _tokenKey);
    }
  }

  // User Data
  static Future<void> setUser(Map<String, dynamic> user) async {
    await _box.put(_userKey, user);
  }

  static Map<String, dynamic>? getUser() {
    return _box.get(_userKey)?.cast<String, dynamic>();
  }

  static Future<void> deleteUser() async {
    await _box.delete(_userKey);
  }

  // Onboarding
  static Future<void> setOnboardingComplete(bool complete) async {
    await _box.put(_onboardingKey, complete);
  }

  static bool isOnboardingComplete() {
    return _box.get(_onboardingKey, defaultValue: false);
  }

  // Daily Data (cached for offline)
  static Future<void> setDailyData(String date, Map<String, dynamic> data) async {
    final dailyData = _box.get(_dailyDataKey, defaultValue: {}).cast<String, dynamic>();
    dailyData[date] = data;
    await _box.put(_dailyDataKey, dailyData);
  }

  static Map<String, dynamic>? getDailyData(String date) {
    final dailyData = _box.get(_dailyDataKey, defaultValue: {}).cast<String, dynamic>();
    return dailyData[date]?.cast<String, dynamic>();
  }

  // Settings
  static Future<void> setSetting(String key, dynamic value) async {
    final settings = _box.get(_settingsKey, defaultValue: {}).cast<String, dynamic>();
    settings[key] = value;
    await _box.put(_settingsKey, settings);
  }

  static dynamic getSetting(String key, {dynamic defaultValue}) {
    final settings = _box.get(_settingsKey, defaultValue: {}).cast<String, dynamic>();
    return settings[key] ?? defaultValue;
  }

  // Profile draft (guest mode)
  static Future<void> setProfileDraft(Map<String, dynamic> profile) async {
    await _box.put(_profileDraftKey, profile);
  }

  static Map<String, dynamic>? getProfileDraft() {
    return _box.get(_profileDraftKey)?.cast<String, dynamic>();
  }

  static Future<void> clearProfileDraft() async {
    await _box.delete(_profileDraftKey);
  }

  // Water Reminders
  static Future<void> saveWaterReminderSettings(Map<String, dynamic> settings) async {
    await _box.put('water_reminder_settings', settings);
  }

  static Future<Map<String, dynamic>?> getWaterReminderSettings() async {
    return _box.get('water_reminder_settings')?.cast<String, dynamic>();
  }

  // Meal Reminders
  static Future<void> saveMealReminderSettings(Map<String, dynamic> settings) async {
    await _box.put('meal_reminder_settings', settings);
  }

  static Future<Map<String, dynamic>?> getMealReminderSettings() async {
    return _box.get('meal_reminder_settings')?.cast<String, dynamic>();
  }

  // Premium
  static Future<void> setPremium(bool isPremium) async {
    await _box.put(_premiumKey, isPremium);
  }

  static bool isPremium() {
    return _box.get(_premiumKey, defaultValue: false) as bool;
  }

  // Sleep logs
  static Future<void> setSleepLogs(List<Map<String, dynamic>> logs) async {
    await _box.put(_sleepLogsKey, logs);
  }

  static List<Map<String, dynamic>> getSleepLogs() {
    final raw = _box.get(_sleepLogsKey, defaultValue: const []);
    if (raw is List) {
      return raw.map((e) => (e as Map).cast<String, dynamic>()).toList();
    }
    return [];
  }

  // Weight logs
  static Future<void> setWeightLogs(List<Map<String, dynamic>> logs) async {
    await _box.put(_weightLogsKey, logs);
  }

  static List<Map<String, dynamic>> getWeightLogs() {
    final raw = _box.get(_weightLogsKey, defaultValue: const []);
    if (raw is List) {
      return raw.map((e) => (e as Map).cast<String, dynamic>()).toList();
    }
    return [];
  }

  // Trial subscription
  static Future<void> setTrialStartDate(DateTime date) async {
    await _box.put(_trialStartKey, date.toIso8601String());
  }

  static DateTime? getTrialStartDate() {
    final raw = _box.get(_trialStartKey) as String?;
    return raw != null ? DateTime.tryParse(raw) : null;
  }

  static Future<void> setPaidSubExpires(DateTime date) async {
    await _box.put(_paidSubExpiresKey, date.toIso8601String());
  }

  static DateTime? getPaidSubExpires() {
    final raw = _box.get(_paidSubExpiresKey) as String?;
    return raw != null ? DateTime.tryParse(raw) : null;
  }

  // Clear all data
  static Future<void> clearAll() async {
    await _box.clear();
    if (!kIsWeb && _secureStorage != null) {
      await _secureStorage!.deleteAll();
    }
  }
}
