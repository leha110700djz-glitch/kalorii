import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'dart:async';

import '../../../core/storage/local_storage.dart';
import '../../../core/widgets/food_icon.dart';

class NutritionState {
  final List<Map<String, dynamic>> entries;
  final int totalCalories;
  final int totalProteins;
  final int totalFats;
  final int totalCarbs;
  final int totalWater;
  final bool isLoading;

  const NutritionState({
    this.entries = const [],
    this.totalCalories = 0,
    this.totalProteins = 0,
    this.totalFats = 0,
    this.totalCarbs = 0,
    this.totalWater = 0,
    this.isLoading = false,
  });

  NutritionState copyWith({
    List<Map<String, dynamic>>? entries,
    int? totalCalories,
    int? totalProteins,
    int? totalFats,
    int? totalCarbs,
    int? totalWater,
    bool? isLoading,
  }) {
    return NutritionState(
      entries: entries ?? this.entries,
      totalCalories: totalCalories ?? this.totalCalories,
      totalProteins: totalProteins ?? this.totalProteins,
      totalFats: totalFats ?? this.totalFats,
      totalCarbs: totalCarbs ?? this.totalCarbs,
      totalWater: totalWater ?? this.totalWater,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class NutritionNotifier extends StateNotifier<NutritionState> {
  NutritionNotifier() : super(const NutritionState()) {
    // Load today's cached data (if any)
    Future.microtask(() => loadDate(DateTime.now()));
  }

  DateTime _currentDate = DateTime.now();

  String _dateKey(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  Future<void> loadDate(DateTime date) async {
    _currentDate = DateTime(date.year, date.month, date.day);

    final cached = LocalStorage.getDailyData(_dateKey(_currentDate));
    if (cached == null) {
      state = const NutritionState();
      return;
    }

    final entries = (cached['entries'] as List?)?.cast<Map>() ?? const [];
    state = state.copyWith(
      entries: entries.map((e) => e.cast<String, dynamic>()).toList(),
      totalCalories: (cached['totalCalories'] as int?) ?? 0,
      totalProteins: (cached['totalProteins'] as int?) ?? 0,
      totalFats: (cached['totalFats'] as int?) ?? 0,
      totalCarbs: (cached['totalCarbs'] as int?) ?? 0,
      totalWater: (cached['totalWater'] as int?) ?? 0,
    );
  }

  Future<void> _persist() async {
    await LocalStorage.setDailyData(_dateKey(_currentDate), {
      'entries': state.entries,
      'totalCalories': state.totalCalories,
      'totalProteins': state.totalProteins,
      'totalFats': state.totalFats,
      'totalCarbs': state.totalCarbs,
      'totalWater': state.totalWater,
    });
  }

  void addFood(Map<String, dynamic> food, int grams) {
    final calories = ((food['calories'] as num) * grams / 100).round();
    final proteins = ((food['proteins'] as num) * grams / 100).round();
    final fats = ((food['fats'] as num) * grams / 100).round();
    final carbs = ((food['carbs'] as num) * grams / 100).round();

    final entry = {
      'id': DateTime.now().millisecondsSinceEpoch,
      'name': food['name'],
      // Keep emoji for backward compatibility, but prefer icon assets in UI.
      'emoji': food['emoji'] ?? '🍽️',
      'category': food['category'] ?? 'other',
      'icon': food['icon'] ?? FoodIcon.assetForCategory(food['category']?.toString()),
      'calories': calories,
      'proteins': proteins,
      'fats': fats,
      'carbs': carbs,
      'portion': grams,
      'time': DateFormat('HH:mm').format(DateTime.now()),
      'meal_type': (food['meal_type'] ?? _inferMealType()) as String,
      // Store per-100g base so we can edit grams later and recalc correctly
      'base': {
        'calories': (food['calories'] as num).toDouble(),
        'proteins': (food['proteins'] as num).toDouble(),
        'fats': (food['fats'] as num).toDouble(),
        'carbs': (food['carbs'] as num).toDouble(),
      },
    };

    state = state.copyWith(
      entries: [...state.entries, entry],
      totalCalories: state.totalCalories + calories,
      totalProteins: state.totalProteins + proteins,
      totalFats: state.totalFats + fats,
      totalCarbs: state.totalCarbs + carbs,
    );

    Future.microtask(_persist);
  }

  void addCustomEntry({
    required String name,
    String emoji = '🍽️',
    String? category,
    String? icon,
    required int calories,
    required int proteins,
    required int fats,
    required int carbs,
    int portionGrams = 1,
    String? mealType,
    String? time,
  }) {
    final entry = {
      'id': DateTime.now().millisecondsSinceEpoch,
      'name': name,
      'emoji': emoji,
      'category': category ?? 'other',
      'icon': icon ?? FoodIcon.assetForCategory(category),
      'calories': calories,
      'proteins': proteins,
      'fats': fats,
      'carbs': carbs,
      'portion': portionGrams,
      'time': time ?? DateFormat('HH:mm').format(DateTime.now()),
      'entry_type': 'plan',
      'meal_type': mealType ?? _inferMealType(),
    };

    state = state.copyWith(
      entries: [...state.entries, entry],
      totalCalories: state.totalCalories + calories,
      totalProteins: state.totalProteins + proteins,
      totalFats: state.totalFats + fats,
      totalCarbs: state.totalCarbs + carbs,
    );

    Future.microtask(_persist);
  }

  void removeEntry(int id) {
    final entry = state.entries.firstWhere((e) => e['id'] == id);
    
    state = state.copyWith(
      entries: state.entries.where((e) => e['id'] != id).toList(),
      totalCalories: state.totalCalories - (entry['calories'] as int),
      totalProteins: state.totalProteins - (entry['proteins'] as int),
      totalFats: state.totalFats - (entry['fats'] as int),
      totalCarbs: state.totalCarbs - (entry['carbs'] as int),
    );

    Future.microtask(_persist);
  }

  void addWater(int ml) {
    state = state.copyWith(
      totalWater: state.totalWater + ml,
    );

    Future.microtask(_persist);
  }

  void reset() {
    state = const NutritionState();
    Future.microtask(_persist);
  }

  void updateEntry({
    required int id,
    String? name,
    int? portionGrams,
    String? time,
    String? mealType,
  }) {
    final idx = state.entries.indexWhere((e) => e['id'] == id);
    if (idx < 0) return;

    final old = state.entries[idx];
    final oldC = (old['calories'] as int?) ?? 0;
    final oldP = (old['proteins'] as int?) ?? 0;
    final oldF = (old['fats'] as int?) ?? 0;
    final oldCarbs = (old['carbs'] as int?) ?? 0;

    var next = {...old};
    if (name != null) next['name'] = name;
    if (time != null) next['time'] = time;
    if (mealType != null) next['meal_type'] = mealType;

    if (portionGrams != null) {
      next['portion'] = portionGrams;
      final base = (old['base'] as Map?)?.cast<String, dynamic>();
      if (base != null) {
        final bC = (base['calories'] as num?)?.toDouble() ?? 0.0;
        final bP = (base['proteins'] as num?)?.toDouble() ?? 0.0;
        final bF = (base['fats'] as num?)?.toDouble() ?? 0.0;
        final bCarbs = (base['carbs'] as num?)?.toDouble() ?? 0.0;
        next['calories'] = (bC * portionGrams / 100).round();
        next['proteins'] = (bP * portionGrams / 100).round();
        next['fats'] = (bF * portionGrams / 100).round();
        next['carbs'] = (bCarbs * portionGrams / 100).round();
      }
    }

    final newC = (next['calories'] as int?) ?? 0;
    final newP = (next['proteins'] as int?) ?? 0;
    final newF = (next['fats'] as int?) ?? 0;
    final newCarbs = (next['carbs'] as int?) ?? 0;

    final entries = [...state.entries];
    entries[idx] = next;

    state = state.copyWith(
      entries: entries,
      totalCalories: state.totalCalories - oldC + newC,
      totalProteins: state.totalProteins - oldP + newP,
      totalFats: state.totalFats - oldF + newF,
      totalCarbs: state.totalCarbs - oldCarbs + newCarbs,
    );
    Future.microtask(_persist);
  }

  String _inferMealType() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 11) return 'breakfast';
    if (hour >= 11 && hour < 16) return 'lunch';
    if (hour >= 16 && hour < 21) return 'dinner';
    return 'snack';
  }
}

final nutritionProvider = StateNotifierProvider<NutritionNotifier, NutritionState>((ref) {
  return NutritionNotifier();
});

