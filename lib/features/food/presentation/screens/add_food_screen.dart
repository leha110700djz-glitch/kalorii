import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/food_icon.dart';
import '../../../../core/widgets/app_icon_badge.dart';
import '../../../home/providers/nutrition_provider.dart';
import '../../data/food_database.dart';
import '../../../../core/storage/local_storage.dart';

class AddFoodScreen extends ConsumerStatefulWidget {
  const AddFoodScreen({super.key});

  @override
  ConsumerState<AddFoodScreen> createState() => _AddFoodScreenState();
}

class _AddFoodScreenState extends ConsumerState<AddFoodScreen> {
  final _searchController = TextEditingController();
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  bool _speechAvailable = false;
  String _selectedCategory = 'all';
  List<Map<String, dynamic>> _filteredFoods = [];
  bool _showPopular = true;

  @override
  void initState() {
    super.initState();
    _filteredFoods = FoodDatabase.getPopular();
    _speech.initialize(
      onStatus: (status) {
        if (status == 'notListening' || status == 'done') {
          setState(() => _isListening = false);
        }
      },
      onError: (error) {
        setState(() => _isListening = false);
      },
    ).then((available) {
      setState(() => _speechAvailable = available);
    });
  }

  @override
  void dispose() {
    _speech.stop();
    _searchController.dispose();
    super.dispose();
  }

  void _toggleListening() {
    if (_isListening) {
      _speech.stop();
      setState(() => _isListening = false);
      return;
    }
    _speech.listen(
      localeId: 'ru_RU',
      onResult: (result) {
        setState(() {
          _searchController.text = result.recognizedWords;
          _searchController.selection = TextSelection.fromPosition(
            TextPosition(offset: _searchController.text.length),
          );
        });
        _filterFoods(result.recognizedWords);
      },
    );
    setState(() => _isListening = true);
  }

  void _filterFoods(String query) {
    setState(() {
      _showPopular = query.isEmpty && _selectedCategory == 'all';
      
      if (query.isEmpty && _selectedCategory == 'all') {
        _filteredFoods = FoodDatabase.getPopular();
      } else if (query.isEmpty) {
        _filteredFoods = FoodDatabase.getByCategory(_selectedCategory);
      } else {
        var results = FoodDatabase.search(query);
        if (_selectedCategory != 'all') {
          results = results.where((f) => f['category'] == _selectedCategory).toList();
        }
        _filteredFoods = results;
      }
    });
  }

  void _selectCategory(String category) {
    setState(() {
      _selectedCategory = category;
      _filterFoods(_searchController.text);
    });
  }

  void _addFood(Map<String, dynamic> food) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _PortionSheet(
        food: food,
        onConfirm: (grams) {
          final pendingMealType = LocalStorage.getSetting('pending_meal_type', defaultValue: null) as String?;
          final merged = {
            ...food,
            if (pendingMealType != null) 'meal_type': pendingMealType,
          };
          // Clear preset after use
          if (pendingMealType != null) {
            LocalStorage.setSetting('pending_meal_type', null);
          }
          ref.read(nutritionProvider.notifier).addFood(merged, grams);
          Navigator.pop(ctx);
          context.pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  FoodIcon(
                    category: food['category']?.toString(),
                    assetPath: food['icon']?.toString(),
                    size: 18,
                    withBackground: false,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${food['name']} добавлено',
                      style: const TextStyle(fontWeight: FontWeight.w500),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              backgroundColor: AppTheme.success,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text('Добавить еду'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.pop(),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.restaurant_menu, 
                    size: 16, color: AppTheme.primaryColor),
                const SizedBox(width: 4),
                Text(
                  '${FoodDatabase.count}',
                  style: const TextStyle(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              decoration: BoxDecoration(
                boxShadow: AppTheme.shadowSm,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: _filterFoods,
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  hintText: 'Поиск продуктов...',
                  hintStyle: TextStyle(
                    color: isDark ? Colors.white54 : Colors.black45,
                  ),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_searchController.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _filterFoods('');
                          },
                        ),
                      if (_speechAvailable || kIsWeb)
                        IconButton(
                          icon: Icon(
                            _isListening ? Icons.mic : Icons.mic_off,
                            color: _isListening ? Colors.red : null,
                          ),
                          onPressed: _toggleListening,
                        ),
                    ],
                  ),
                  filled: true,
                  fillColor: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
                ),
              ),
            ),
          ),

          // Categories
          SizedBox(
            height: 48,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: FoodDatabase.categories.length,
              itemBuilder: (context, index) {
                final category = FoodDatabase.categories[index];
                final isSelected = _selectedCategory == category['id'];

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => _selectCategory(category['id']),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.primaryColor
                            : (isDark ? AppTheme.cardColorDark : AppTheme.cardColor),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.primaryColor
                              : AppTheme.getBorderColor(context),
                        ),
                        boxShadow: isSelected ? AppTheme.shadowSm : null,
                      ),
                      child: Row(
                        children: [
                          FoodIcon(
                            category: category['id']?.toString(),
                            size: 18,
                            withBackground: false,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            category['name'],
                            style: TextStyle(
                              fontWeight:
                                  isSelected ? FontWeight.w700 : FontWeight.w500,
                              color: isSelected
                                  ? Colors.white
                                  : AppTheme.getTextSecondary(context),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 16),

          // Section header
          if (_showPopular)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppTheme.accentColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.star_rounded, size: 14, color: AppTheme.accentColor),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Популярные продукты',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),

          if (_showPopular) const SizedBox(height: 12),

          // Food list
          Expanded(
            child: _filteredFoods.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _filteredFoods.length,
                    itemBuilder: (context, index) {
                      final food = _filteredFoods[index];
                      return _FoodCard(
                        food: food,
                        onTap: () => _addFood(food),
                        isDark: isDark,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Center(child: Icon(Icons.search_rounded, size: 36, color: AppTheme.primaryColor)),
          ),
          const SizedBox(height: 16),
          const Text(
            'Ничего не найдено',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Попробуйте изменить запрос',
            style: TextStyle(color: AppTheme.getTextMuted(context)),
          ),
        ],
      ),
    );
  }
}

class _FoodCard extends StatelessWidget {
  final Map<String, dynamic> food;
  final VoidCallback onTap;
  final bool isDark;

  const _FoodCard({
    required this.food,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final portion = food['portion'] ?? 100;
    final calories = ((food['calories'] as num) * portion / 100).round();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: AppTheme.getBorderColor(context)),
        ),
        child: Row(
          children: [
            // Emoji container
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: isDark ? AppTheme.elevatedColorDark : AppTheme.elevatedColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: FoodIcon(
                  category: food['category']?.toString(),
                  size: 26,
                  withBackground: false,
                ),
              ),
            ),
            const SizedBox(width: 14),
            
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    food['name'],
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      _MacroBadge(
                        label: 'Б',
                        value: '${food['proteins']}',
                        color: AppTheme.proteinColor,
                      ),
                      const SizedBox(width: 6),
                      _MacroBadge(
                        label: 'Ж',
                        value: '${food['fats']}',
                        color: AppTheme.fatColor,
                      ),
                      const SizedBox(width: 6),
                      _MacroBadge(
                        label: 'У',
                        value: '${food['carbs']}',
                        color: AppTheme.carbsColor,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '${portion}г',
                        style: TextStyle(
                          color: AppTheme.getTextMuted(context),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            // Calories
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$calories',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: AppTheme.primaryColor,
                  ),
                ),
                Text(
                  'ккал',
                  style: TextStyle(
                    color: AppTheme.getTextMuted(context),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            
            // Add icon
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.add,
                color: AppTheme.primaryColor,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MacroBadge extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MacroBadge({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        '$label$value',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _PortionSheet extends StatefulWidget {
  final Map<String, dynamic> food;
  final Function(int) onConfirm;

  const _PortionSheet({required this.food, required this.onConfirm});

  @override
  State<_PortionSheet> createState() => _PortionSheetState();
}

class _PortionSheetState extends State<_PortionSheet> {
  late int _grams;

  @override
  void initState() {
    super.initState();
    _grams = widget.food['portion'] ?? 100;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final calories = ((widget.food['calories'] as num) * _grams / 100).round();
    final proteins = ((widget.food['proteins'] as num) * _grams / 100).round();
    final fats = ((widget.food['fats'] as num) * _grams / 100).round();
    final carbs = ((widget.food['carbs'] as num) * _grams / 100).round();

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceColorDark : AppTheme.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.getTextMuted(context).withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),

          // Food info
          Row(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.elevatedColorDark : AppTheme.elevatedColor,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Center(
                  child: FoodIcon(
                    category: widget.food['category']?.toString(),
                    size: 36,
                    withBackground: false,
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.food['name'],
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          '$calories',
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'ккал',
                          style: TextStyle(
                            fontSize: 16,
                            color: AppTheme.getTextMuted(context),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Macros
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark 
                  ? Colors.white.withValues(alpha: 0.03)
                  : Colors.grey.shade50,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NutrientLabel(
                  label: 'Белки',
                  value: '${proteins}г',
                  color: AppTheme.proteinColor,
                ),
                Container(
                  width: 1,
                  height: 40,
                  color: AppTheme.getBorderColor(context),
                ),
                _NutrientLabel(
                  label: 'Жиры',
                  value: '${fats}г',
                  color: AppTheme.fatColor,
                ),
                Container(
                  width: 1,
                  height: 40,
                  color: AppTheme.getBorderColor(context),
                ),
                _NutrientLabel(
                  label: 'Углеводы',
                  value: '${carbs}г',
                  color: AppTheme.carbsColor,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Portion controls
          Text(
            'Порция',
            style: TextStyle(
              color: AppTheme.getTextMuted(context),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _PortionButton(
                icon: Icons.remove,
                onTap: _grams > 10 ? () => setState(() => _grams -= 10) : null,
              ),
              Container(
                width: 130,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.cardColorDark : AppTheme.elevatedColor,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  border: Border.all(color: AppTheme.getBorderColor(context)),
                ),
                child: Text(
                  '$_grams г',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _PortionButton(
                icon: Icons.add,
                onTap: _grams < 1000 ? () => setState(() => _grams += 10) : null,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Quick portion buttons
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [50, 100, 150, 200, 250, 300].map((g) {
              final isSelected = _grams == g;
              return GestureDetector(
                onTap: () => setState(() => _grams = g),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.primaryColor
                        : (isDark ? AppTheme.cardColorDark : AppTheme.elevatedColor),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? AppTheme.primaryColor
                          : AppTheme.getBorderColor(context),
                    ),
                  ),
                  child: Text(
                    '${g}г',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? Colors.white
                          : AppTheme.getTextSecondary(context),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),

          // Add button
          SizedBox(
            width: double.infinity,
            child: Container(
              decoration: BoxDecoration(
                gradient: AppTheme.premiumLinearGradient,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                boxShadow: AppTheme.shadowPrimary,
              ),
              child: ElevatedButton.icon(
                onPressed: () => widget.onConfirm(_grams),
                icon: const Icon(Icons.add, color: Colors.white),
                label: const Text(
                  'Добавить',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NutrientLabel extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _NutrientLabel({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: AppTheme.getTextMuted(context),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _PortionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _PortionButton({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: onTap != null
              ? AppTheme.primaryColor
              : AppTheme.primaryColor.withValues(alpha: 0.3),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: Colors.white,
          size: 24,
        ),
      ),
    );
  }
}
