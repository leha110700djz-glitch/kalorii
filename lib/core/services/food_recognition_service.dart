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
  String? _lastError;

  /// Последняя ошибка распознавания (показывается на сканере).
  String? get lastError => _lastError;

  Future<void> loadModel() async {
    if (_isModelLoaded) return;
    await Future.delayed(const Duration(milliseconds: 800));
    _isModelLoaded = true;
  }

  /// Распознавание еды по байтам изображения.
  /// Порядок: backend → прямой Gemini API (если есть ключ в настройках) → пусто.
  Future<List<Map<String, dynamic>>> recognizeFood(Uint8List imageBytes, {String? cacheKey}) async {
    if (!_isModelLoaded) {
      await loadModel();
    }

    _lastError = null;
    final key = cacheKey ?? imageBytes.hashCode.toString();
    if (_cache.containsKey(key)) {
      return _cache[key]!;
    }

    // 1. Try backend AI
    try {
      final results = await _recognizeWithBackendAI(imageBytes);
      if (results != null && results.isNotEmpty) {
        _cache[key] = results;
        return results;
      }
    } catch (e) {
      if (kDebugMode) print('Backend AI unavailable: $e');
    }

    // 2. Fallback: direct Gemini Vision API (user-provided key)
    try {
      final results = await _recognizeWithGemini(imageBytes);
      if (results != null && results.isNotEmpty) {
        _cache[key] = results;
        return results;
      }
    } catch (e) {
      if (kDebugMode) print('Gemini Vision unavailable: $e');
    }

    return [];
  }

  /// Direct Vision API. Поддерживает OpenRouter (работает из РФ) и Gemini.
  /// Провайдер выбирается по настройке 'ai_vision_provider': 'openrouter' | 'gemini'.
  Future<List<Map<String, dynamic>>?> _recognizeWithGemini(Uint8List imageBytes) async {
    final provider = LocalStorage.getSetting('ai_vision_provider', defaultValue: 'openrouter') as String;
    final base64Image = base64Encode(imageBytes);

    const systemPrompt =
        'Ты — эксперт-нутрициолог. Проанализируй фото еды.\n'
        'Шаги:\n'
        '1) Определи блюдо (название на русском)\n'
        '2) Оцени ВИДИМУЮ массу порции на фото в граммах по размеру относительно тарелки/приборов/упаковки. '
        'Если видишь несколько штук (сырники, котлеты, пельмени) — посчитай их и умножь на типичный вес одной штуки. '
        'Если есть гарнир/соус — включи их в общую массу. Будь реалистом: не ставь всегда 100г.\n'
        '3) Верни КБЖУ на 100г (стандартные справочные значения).\n\n'
        'Верни СТРОГО валидный JSON без markdown, без комментариев. Формат:\n'
        '{"predictions":[{"food_name":"название","calories":кал_на_100г,'
        '"proteins":белки_на_100г,"fats":жиры_на_100г,"carbs":углеводы_на_100г,'
        '"portion":видимая_масса_порции_в_граммах,"portion_note":"краткое объяснение оценки массы",'
        '"confidence":0_до_100,"emoji":"🍽️",'
        '"category":"meat|fish|vegetables|fruits|grains|dairy|sweets|drinks|fastfood|other"}]}\n'
        'Возвращай 1-3 наиболее вероятных варианта.';

    Map<String, dynamic>? parsed;

    if (provider == 'openrouter') {
      parsed = await _callOpenRouterVision(base64Image, systemPrompt);
    } else if (provider == 'groq') {
      parsed = await _callGroqVision(base64Image, systemPrompt);
    } else {
      parsed = await _callGeminiVision(base64Image, systemPrompt);
    }

    if (parsed == null) return null;

    final List<dynamic> preds = parsed['predictions'] as List? ?? [];
    return preds.map((p) {
      final pm = p as Map<String, dynamic>;
      final cat = (pm['category'] ?? 'other').toString();
      return {
        'name': pm['food_name'] ?? 'Неизвестно',
        'calories': (pm['calories'] as num?)?.toDouble() ?? 150.0,
        'proteins': (pm['proteins'] as num?)?.toDouble() ?? 8.0,
        'fats': (pm['fats'] as num?)?.toDouble() ?? 5.0,
        'carbs': (pm['carbs'] as num?)?.toDouble() ?? 15.0,
        'portion': (pm['portion'] as num?)?.toInt() ?? 100,
        'portion_note': (pm['portion_note'] ?? '').toString(),
        'confidence': ((pm['confidence'] as num?)?.toInt() ?? 75).clamp(0, 100),
        'emoji': pm['emoji'] ?? '🍽️',
        'category': cat,
        'icon': FoodIcon.assetForCategory(cat),
        'ai_source': provider,
      };
    }).toList();
  }

  /// OpenRouter — доступен из РФ, единый API ко всем моделям.
  /// https://openrouter.ai/keys (бесплатный кредит)
  Future<Map<String, dynamic>?> _callOpenRouterVision(String base64Image, String prompt) async {
    final apiKey = LocalStorage.getSetting('openrouter_api_key', defaultValue: '') as String;
    if (apiKey.isEmpty) {
      _lastError = 'OpenRouter ключ не задан. Настройки → AI-сканер → OpenRouter.';
      return null;
    }

    final model = LocalStorage.getSetting(
      'openrouter_model',
      defaultValue: 'google/gemini-2.0-flash-exp:free',
    ) as String;

    try {
      final response = await http.post(
        Uri.parse('https://openrouter.ai/api/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
          'HTTP-Referer': 'https://kalorii.app',
          'X-Title': 'Kalorii',
        },
        body: jsonEncode({
          'model': model,
          'messages': [
            {
              'role': 'user',
              'content': [
                {'type': 'text', 'text': prompt},
                {
                  'type': 'image_url',
                  'image_url': {'url': 'data:image/jpeg;base64,$base64Image'},
                },
              ],
            },
          ],
          'response_format': {'type': 'json_object'},
          'max_tokens': 800,
          'temperature': 0.2,
        }),
      ).timeout(const Duration(seconds: 45));

      if (response.statusCode != 200) {
        final body = utf8.decode(response.bodyBytes);
        _lastError = 'OpenRouter ${response.statusCode}: ${_shortError(body)}';
        if (kDebugMode) print(_lastError);
        return null;
      }

      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final text = data['choices']?[0]?['message']?['content'] as String?;
      if (text == null || text.isEmpty) {
        _lastError = 'OpenRouter: пустой ответ';
        return null;
      }
      final parsed = _parseJsonFromText(text);
      if (parsed == null) {
        _lastError = 'OpenRouter вернул не-JSON';
      }
      return parsed;
    } catch (e) {
      _lastError = 'OpenRouter error: $e';
      if (kDebugMode) print(_lastError);
      return null;
    }
  }

  /// Groq — бесплатно, очень быстро. Llama 4 Scout Vision.
  /// https://console.groq.com/keys
  /// Note: Groq vision models не поддерживают response_format=json_object,
  /// поэтому парсим JSON из текста.
  Future<Map<String, dynamic>?> _callGroqVision(String base64Image, String prompt) async {
    final apiKey = LocalStorage.getSetting('groq_api_key', defaultValue: '') as String;
    if (apiKey.isEmpty) {
      _lastError = 'Groq API ключ не задан. Откройте Настройки → AI-сканер → Groq.';
      return null;
    }

    final model = LocalStorage.getSetting(
      'groq_model',
      defaultValue: 'meta-llama/llama-4-scout-17b-16e-instruct',
    ) as String;

    try {
      final response = await http.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode({
          'model': model,
          'messages': [
            {
              'role': 'user',
              'content': [
                {
                  'type': 'text',
                  'text': '$prompt\n\nОтветь ТОЛЬКО валидным JSON без markdown.',
                },
                {
                  'type': 'image_url',
                  'image_url': {'url': 'data:image/jpeg;base64,$base64Image'},
                },
              ],
            },
          ],
          'max_tokens': 800,
          'temperature': 0.2,
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode != 200) {
        final body = utf8.decode(response.bodyBytes);
        _lastError = 'Groq ${response.statusCode}: ${_shortError(body)}';
        if (kDebugMode) print(_lastError);
        return null;
      }

      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final text = data['choices']?[0]?['message']?['content'] as String?;
      if (text == null) {
        _lastError = 'Groq: пустой ответ';
        return null;
      }
      final parsed = _parseJsonFromText(text);
      if (parsed == null) {
        _lastError = 'Groq вернул не-JSON: ${text.substring(0, text.length.clamp(0, 100))}';
      }
      return parsed;
    } catch (e) {
      _lastError = 'Groq error: $e';
      if (kDebugMode) print(_lastError);
      return null;
    }
  }

  String _shortError(String body) {
    try {
      final j = jsonDecode(body);
      final msg = j['error']?['message'] ?? j['message'] ?? body;
      return msg.toString().substring(0, msg.toString().length.clamp(0, 200));
    } catch (_) {
      return body.substring(0, body.length.clamp(0, 200));
    }
  }

  /// Прямой Gemini (не работает из РФ без VPN).
  Future<Map<String, dynamic>?> _callGeminiVision(String base64Image, String prompt) async {
    final apiKey = LocalStorage.getSetting('gemini_api_key', defaultValue: '') as String;
    if (apiKey.isEmpty) return null;

    try {
      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$apiKey',
      );
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt},
                {
                  'inline_data': {'mime_type': 'image/jpeg', 'data': base64Image},
                },
              ],
            }
          ],
          'generationConfig': {
            'temperature': 0.2,
            'maxOutputTokens': 800,
            'responseMimeType': 'application/json',
          },
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode != 200) return null;
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final text = data['candidates']?[0]?['content']?['parts']?[0]?['text'] as String?;
      if (text == null) return null;
      return _parseJsonFromText(text);
    } catch (e) {
      if (kDebugMode) print('Gemini error: $e');
      return null;
    }
  }

  Map<String, dynamic>? _parseJsonFromText(String text) {
    var t = text.trim();
    // Strip markdown code fences
    t = t.replaceAll(RegExp(r'^```(?:json)?\s*', multiLine: false), '');
    t = t.replaceAll(RegExp(r'\s*```$', multiLine: false), '');
    try {
      return jsonDecode(t) as Map<String, dynamic>;
    } catch (_) {}
    // Try to find first {...} block
    final match = RegExp(r'\{.*\}', dotAll: true).firstMatch(text);
    if (match != null) {
      try {
        return jsonDecode(match.group(0)!) as Map<String, dynamic>;
      } catch (_) {}
    }
    return null;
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
      ).timeout(const Duration(seconds: 20));

      if (response.statusCode == 402) {
        _lastError = 'Backend: лимит запросов исчерпан (402)';
        return [];
      }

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
      if (response.statusCode != 200) {
        _lastError = 'Backend: ошибка ${response.statusCode}';
        if (kDebugMode) print('Backend AI status: ${response.statusCode}');
      }
    } catch (e) {
      _lastError = 'Backend AI: $e';
      if (kDebugMode) {
        print('Backend AI error: $e');
      }
    }

    return null;
  }

  /// Сканирование этикетки (backend OCR + Gemini fallback)
  Future<Map<String, dynamic>?> scanNutritionLabel(Uint8List imageBytes) async {
    // 1. Backend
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
      ).timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if ((data['confidence'] as num?)?.toInt() != 0) return data;
      }
    } catch (e) {
      _lastError = 'Label scan backend: $e';
      if (kDebugMode) print('Label scan backend error: $e');
    }

    // 2. Direct Vision API fallback (OpenRouter / Groq / Gemini)
    final provider = LocalStorage.getSetting('ai_vision_provider', defaultValue: 'openrouter') as String;
    final base64Image = base64Encode(imageBytes);
    const systemPrompt =
        'Проанализируй фото этикетки продукта. Найди КБЖУ на 100г. '
        'Верни СТРОГО валидный JSON без markdown: '
        '{"name":"название","calories":X,"proteins":X,"fats":X,"carbs":X,'
        '"portion":100,"confidence":0_до_100,"category":"other","emoji":"🏷️"}. '
        'Если данные не читаются — confidence=0.';

    Map<String, dynamic>? parsed;
    if (provider == 'openrouter') {
      parsed = await _callOpenRouterVision(base64Image, systemPrompt);
    } else if (provider == 'groq') {
      parsed = await _callGroqVision(base64Image, systemPrompt);
    } else {
      parsed = await _callGeminiVision(base64Image, systemPrompt);
    }
    if (parsed == null) return null;

    final cat = (parsed['category'] ?? 'other').toString();
    return {
      'name': parsed['name'] ?? 'Продукт с этикетки',
      'calories': (parsed['calories'] as num?)?.toDouble() ?? 0.0,
      'proteins': (parsed['proteins'] as num?)?.toDouble() ?? 0.0,
      'fats': (parsed['fats'] as num?)?.toDouble() ?? 0.0,
      'carbs': (parsed['carbs'] as num?)?.toDouble() ?? 0.0,
      'portion': (parsed['portion'] as num?)?.toInt() ?? 100,
      'confidence': ((parsed['confidence'] as num?)?.toInt() ?? 70).clamp(0, 100),
      'category': cat,
      'icon': FoodIcon.assetForCategory(cat),
      'emoji': parsed['emoji'] ?? '🏷️',
    };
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
