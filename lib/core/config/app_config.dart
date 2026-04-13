import 'package:flutter/foundation.dart';

/// Central place for runtime configuration.
///
/// You can override via:
/// `flutter run --dart-define=API_BASE_URL=http://<host>:<port>/api`
class AppConfig {
  // Keep default aligned with backend deployment docs; can be overridden at build time.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://188.68.223.230:5000/api',
  );

  static void debugPrintConfig() {
    if (kDebugMode) {
      // ignore: avoid_print
      print('🔧 API_BASE_URL=$apiBaseUrl');
    }
  }
}


