import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../../features/food/data/food_database.dart';
import '../storage/local_storage.dart';
import '../widgets/food_icon.dart';

/// Сервис распознавания еды по фото (web-compatible, uses Uint8List)
class FoodRecognitionService {
  bool _isModelLoaded = false;
  final Map<String, List<Map<String, dynamic>>> _cache = {};

  Future<void> loadModel() async {
    if (_isModelLoaded) return;
    await Future.delayed(const Duration(milliseconds: 800));
    _isModelLoaded = true;
  }

  /// Распознавание еды по байтам изображения
  Future<List<Map<String, dynamic>>> recognizeFood(Uint8List imageBytes, {String? cacheKey}) async {
    if (!_isModelLoaded) {
      await loadModel();
    }

    final key = cacheKey ?? imageBytes.hashCode.toString();
    if (_cache.containsKey(key)) {
      return _cache[key]!;
    }

    try {
      final results = await _recognizeWithBackendAI(imageBytes);
      if (results != null && results.isNotEmpty) {
        _cache[key] = results;
        return results;
      }
    } catch (e) {
      if (kDebugMode) {
        print('Backend AI unavailable: $e');
      }
    }

    return [];
  }

  Future<List<Map<String, dynamic>>?> _recognizeWithBackendAI(Uint8List imageBytes) async {
    try {
      final base64Image = base64Encode(imageBytes);
      final token = await LocalStorage.getToken();

      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/recognize-food'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'image': base64Image,
          'max_results': 3,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 402) return [];

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> predictions = (data['predictions'] as List?) ?? [];

        return predictions.map((pred) {
          final foodName = (pred['food_name'] as String?) ?? 'Неизвестно';
          final confidence = ((pred['confidence'] as num?) ?? 0).round().clamp(0, 100);

          final existingFood = FoodDatabase.foods.firstWhere(
            (f) => f['name'].toString().toLowerCase() == foodName.toLowerCase(),
            orElse: () => {
              'name': foodName,
              'calories': pred['calories'] ?? 150,
              'proteins': pred['proteins'] ?? 10,
              'fats': pred['fats'] ?? 8,
              'carbs': pred['carbs'] ?? 15,
              'portion': 100,
              'emoji': pred['emoji'] ?? '',
              'category': pred['category'] ?? 'other',
            },
          );

          return {
            ...existingFood,
            'confidence': confidence,
            'portion': pred['portion'] ?? 100,
            'category': existingFood['category'] ?? pred['category'] ?? 'other',
            'icon': FoodIcon.assetForCategory((existingFood['category'] ?? pred['category']).toString()),
            'ai_source': 'backend',
          };
        }).toList();
      }
    } catch (e) {
      if (kDebugMode) {
        print('Backend AI error: $e');
      }
    }

    return null;
  }

  /// Сканирование этикетки (отправляет на OCR)
  Future<Map<String, dynamic>?> scanNutritionLabel(Uint8List imageBytes) async {
    try {
      final base64Image = base64Encode(imageBytes);
      final token = await LocalStorage.getToken();

      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/scan-label'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'image': base64Image}),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (e) {
      if (kDebugMode) {
        print('Label scan error: $e');
      }
    }
    return null;
  }

  void improveFromFeedback({
    required String imagePath,
    required String selectedFoodName,
    required bool wasCorrect,
  }) {
    if (kDebugMode) {
      print('Feedback recorded: $selectedFoodName (correct: $wasCorrect)');
    }
  }

  bool get isLoaded => _isModelLoaded;
  void clearCache() => _cache.clear();

  void dispose() {
    _isModelLoaded = false;
    _cache.clear();
  }
}

final foodRecognitionServiceProvider = Provider<FoodRecognitionService>((ref) {
  final service = FoodRecognitionService();
  ref.onDispose(() => service.dispose());
  return service;
});
