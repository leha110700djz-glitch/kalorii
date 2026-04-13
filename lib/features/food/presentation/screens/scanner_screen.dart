import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/food_recognition_service.dart';
import '../../../../core/widgets/food_icon.dart';
import '../../../../core/widgets/network_food_image.dart';
import '../../../../core/widgets/app_icon_badge.dart';
import '../../../home/providers/nutrition_provider.dart';
import '../../../subscription/providers/subscription_provider.dart';
import '../../../../core/storage/local_storage.dart';

class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen>
    with SingleTickerProviderStateMixin {
  Uint8List? _imageBytes;
  bool _isAnalyzing = false;
  List<Map<String, dynamic>>? _results;
  late AnimationController _pulseController;
  String _scanMode = 'food'; // 'food' or 'label'

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _loadModel();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadModel() async {
    await ref.read(foodRecognitionServiceProvider).loadModel();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );

    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _imageBytes = bytes;
        _isAnalyzing = true;
        _results = null;
      });

      _pulseController.repeat();

      final canScan = await ref.read(subscriptionProvider.notifier).tryConsumeScan();
      if (!canScan) {
        if (mounted) {
          _pulseController.stop();
          setState(() => _isAnalyzing = false);
          if (context.mounted) context.push('/paywall');
        }
        return;
      }

      final foodRecognitionService = ref.read(foodRecognitionServiceProvider);

      if (_scanMode == 'label') {
        // Label scanning mode
        final labelResult = await foodRecognitionService.scanNutritionLabel(bytes);
        if (mounted) {
          _pulseController.stop();
          setState(() {
            _isAnalyzing = false;
            if (labelResult != null) {
              _results = [labelResult];
            } else {
              _results = [];
            }
          });
        }
      } else {
        // Food photo recognition
        final recognizedFoods = await foodRecognitionService.recognizeFood(bytes);
        if (mounted) {
          _pulseController.stop();
          setState(() {
            _isAnalyzing = false;
            _results = recognizedFoods.isEmpty ? [] : recognizedFoods;
          });
        }
      }
    }
  }

  Future<void> _addFood(Map<String, dynamic> food) async {
    // Открываем редактор порции (чтобы пользователь мог поправить массу)
    final confirmed = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppTheme.getSurfaceColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _PortionEditorSheet(food: food),
    );

    if (confirmed == null) return; // отменили

    final pendingMealType = LocalStorage.getSetting('pending_meal_type', defaultValue: null) as String?;
    final merged = {
      ...food,
      if (pendingMealType != null) 'meal_type': pendingMealType,
    };
    if (pendingMealType != null) {
      LocalStorage.setSetting('pending_meal_type', null);
    }
    ref.read(nutritionProvider.notifier).addFood(merged, confirmed);

    if (!mounted) return;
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
            const SizedBox(width: 8),
            Expanded(child: Text('${food['name']} · ${confirmed}г добавлено', overflow: TextOverflow.ellipsis)),
          ],
        ),
        backgroundColor: AppTheme.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.psychology_rounded, size: 18, color: AppTheme.primaryColor),
            ),
            const SizedBox(width: 10),
            const Text('AI-сканер'),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Scan mode toggle
            _buildScanModeToggle(),
            const SizedBox(height: 16),

            // Preview area
            _buildPreviewArea(isDark),

            const SizedBox(height: 24),

            // Camera buttons
            if (_results == null) _buildCameraButtons(),

            // Results
            if (_results != null) _buildResults(isDark),

            const SizedBox(height: 24),

            // Info card
            _buildInfoCard(isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildScanModeToggle() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.getBorderColor(context),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _scanMode = 'food'),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _scanMode == 'food' ? AppTheme.primaryColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    'Фото еды',
                    style: TextStyle(
                      color: _scanMode == 'food' ? Colors.white : AppTheme.getTextSecondary(context),
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _scanMode = 'label'),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _scanMode == 'label' ? AppTheme.primaryColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    'Этикетка',
                    style: TextStyle(
                      color: _scanMode == 'label' ? Colors.white : AppTheme.getTextSecondary(context),
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewArea(bool isDark) {
    return Container(
      height: 320,
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(color: AppTheme.getBorderColor(context)),
        boxShadow: AppTheme.shadowMd,
      ),
      child: _imageBytes != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.radiusXl),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.memory(_imageBytes!, fit: BoxFit.cover),
                  if (_isAnalyzing)
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.3),
                            Colors.black.withValues(alpha: 0.7),
                          ],
                        ),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedBuilder(
                              animation: _pulseController,
                              builder: (context, child) {
                                return Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppTheme.primaryColor.withValues(
                                      alpha: 0.3 + 0.3 * _pulseController.value,
                                    ),
                                  ),
                                  child: Center(
                                    child: Container(
                                      width: 60,
                                      height: 60,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: AppTheme.premiumLinearGradient,
                                      ),
                                      child: const Center(child: Icon(Icons.psychology_rounded, size: 28, color: Colors.white)),
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 20),
                            Text(
                              _scanMode == 'label' ? 'Читаем этикетку...' : 'AI анализирует фото...',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _scanMode == 'label' ? 'Распознаём КБЖУ с этикетки' : 'Определяем блюдо и калории',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            )
          : Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        _scanMode == 'label' ? Icons.document_scanner_rounded : Icons.camera_alt_rounded,
                        size: 48,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    _scanMode == 'label' ? 'Сфотографируйте этикетку' : 'Сфотографируйте еду',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _scanMode == 'label'
                        ? 'AI считает КБЖУ с этикетки продукта'
                        : 'AI определит блюдо и посчитает калории',
                    style: TextStyle(color: AppTheme.getTextMuted(context), fontSize: 14),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildCameraButtons() {
    return Row(
      children: [
        // On web, camera source may not work; gallery always works
        if (!kIsWeb)
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                gradient: AppTheme.premiumLinearGradient,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                boxShadow: AppTheme.shadowPrimary,
              ),
              child: ElevatedButton.icon(
                onPressed: _isAnalyzing ? null : () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt, color: Colors.white),
                label: const Text('Камера', style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ),
        if (!kIsWeb) const SizedBox(width: 12),
        Expanded(
          child: kIsWeb
              ? Container(
                  decoration: BoxDecoration(
                    gradient: AppTheme.premiumLinearGradient,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    boxShadow: AppTheme.shadowPrimary,
                  ),
                  child: ElevatedButton.icon(
                    onPressed: _isAnalyzing ? null : () => _pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library, color: Colors.white),
                    label: const Text('Выбрать фото', style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                )
              : OutlinedButton.icon(
                  onPressed: _isAnalyzing ? null : () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Галерея'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: BorderSide(color: AppTheme.primaryColor),
                    foregroundColor: AppTheme.primaryColor,
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildResults(bool isDark) {
    if (_results != null && _results!.isEmpty) {
      final hasKey =
          (LocalStorage.getSetting('openrouter_api_key', defaultValue: '') as String).isNotEmpty ||
              (LocalStorage.getSetting('groq_api_key', defaultValue: '') as String).isNotEmpty ||
              (LocalStorage.getSetting('gemini_api_key', defaultValue: '') as String).isNotEmpty;
      final lastError = ref.read(foodRecognitionServiceProvider).lastError;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.warning.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.info_outline, color: AppTheme.warning, size: 16),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  hasKey ? 'Не удалось определить блюдо' : 'Сканер не настроен',
                  style: const TextStyle(color: AppTheme.warning, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            hasKey
                ? 'Попробуйте перефотографировать (лучше свет, ближе к продукту) или добавьте продукт вручную.'
                : 'Добавьте API ключ в Настройках — рекомендуем OpenRouter (openrouter.ai/keys) или Groq (console.groq.com/keys). Оба бесплатные и работают из РФ без VPN.',
            style: TextStyle(color: AppTheme.getTextMuted(context), fontSize: 13),
          ),
          if (lastError != null && lastError.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.error.withValues(alpha: 0.3)),
              ),
              child: SelectableText(
                lastError,
                style: const TextStyle(fontSize: 11, color: AppTheme.error, fontFamily: 'monospace'),
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (!hasKey)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => context.push('/settings'),
                icon: const Icon(Icons.settings_rounded),
                label: const Text('Открыть настройки'),
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              ),
            ),
          if (!hasKey) const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _imageBytes = null;
                      _results = null;
                    });
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Повторить'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryColor,
                    side: BorderSide(color: AppTheme.primaryColor),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => context.push('/add-food'),
                  icon: const Icon(Icons.edit),
                  label: const Text('Вручную'),
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppTheme.success.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check, color: AppTheme.success, size: 16),
                ),
                const SizedBox(width: 10),
                Text(
                  'Найдено ${_results!.length} совпадения',
                  style: const TextStyle(color: AppTheme.success, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _imageBytes = null;
                  _results = null;
                });
              },
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Повторить'),
              style: TextButton.styleFrom(foregroundColor: AppTheme.primaryColor),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...(_results!.asMap().entries.map((entry) {
          final index = entry.key;
          final food = entry.value;
          return _ResultCard(
            food: food,
            index: index,
            onTap: () => _addFood(food),
          );
        })),
      ],
    );
  }

  Widget _buildInfoCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? AppTheme.primaryColor.withValues(alpha: 0.08)
            : AppTheme.primaryColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.lightbulb_rounded, size: 20, color: AppTheme.primaryColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Умный AI', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                Text(
                  'Анализирует фото и определяет блюдо из базы 500+ продуктов русской и мировой кухни',
                  style: TextStyle(color: AppTheme.getTextMuted(context), fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final Map<String, dynamic> food;
  final int index;
  final VoidCallback onTap;

  const _ResultCard({
    required this.food,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final portion = food['portion'] ?? 100;
    final calories = ((food['calories'] as num) * portion / 100).round();
    final confidence = food['confidence'] as int? ?? 0;
    final isTop = index == 0;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: Duration(milliseconds: 200 + index * 100),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isTop
              ? AppTheme.primaryColor.withValues(alpha: 0.08)
              : (isDark ? AppTheme.cardColorDark : AppTheme.cardColor),
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          border: Border.all(
            color: isTop
                ? AppTheme.primaryColor.withValues(alpha: 0.3)
                : AppTheme.getBorderColor(context),
            width: isTop ? 2 : 1,
          ),
          boxShadow: isTop ? AppTheme.shadowSm : null,
        ),
        child: Row(
          children: [
            NetworkFoodImage(
              name: food['name']?.toString() ?? 'Продукт',
              category: food['category']?.toString(),
              size: 48,
              borderRadius: 10,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          food['name'] ?? 'Продукт',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: isTop ? AppTheme.primaryColor : null,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isTop) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            gradient: AppTheme.premiumLinearGradient,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'ЛУЧШЕЕ',
                            style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _ConfidenceBadge(confidence: confidence),
                      const SizedBox(width: 10),
                      Text('${portion}г', style: TextStyle(color: AppTheme.getTextMuted(context), fontSize: 13)),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$calories',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 22,
                    color: isTop ? AppTheme.primaryColor : AppTheme.getTextPrimary(context),
                  ),
                ),
                Text('ккал', style: TextStyle(color: AppTheme.getTextMuted(context), fontSize: 12)),
              ],
            ),
            const SizedBox(width: 10),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isTop ? AppTheme.primaryColor : AppTheme.primaryColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.add, color: isTop ? Colors.white : AppTheme.primaryColor, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfidenceBadge extends StatelessWidget {
  final int confidence;
  const _ConfidenceBadge({required this.confidence});

  @override
  Widget build(BuildContext context) {
    Color color;
    if (confidence >= 85) {
      color = AppTheme.success;
    } else if (confidence >= 70) {
      color = AppTheme.primaryColor;
    } else if (confidence >= 55) {
      color = AppTheme.warning;
    } else {
      color = AppTheme.textMuted;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text('$confidence%', style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Нижний лист для подтверждения/редактирования массы порции перед добавлением.
class _PortionEditorSheet extends StatefulWidget {
  final Map<String, dynamic> food;
  const _PortionEditorSheet({required this.food});

  @override
  State<_PortionEditorSheet> createState() => _PortionEditorSheetState();
}

class _PortionEditorSheetState extends State<_PortionEditorSheet> {
  late int _portion;
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _portion = (widget.food['portion'] as num?)?.toInt() ?? 100;
    _controller = TextEditingController(text: _portion.toString());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setPortion(int v) {
    final clamped = v.clamp(1, 5000);
    setState(() {
      _portion = clamped;
      _controller.text = clamped.toString();
    });
  }

  int _calcFromBase(String key) {
    final per100 = (widget.food[key] as num?)?.toDouble() ?? 0;
    return (per100 * _portion / 100).round();
  }

  @override
  Widget build(BuildContext context) {
    final portionNote = (widget.food['portion_note'] ?? '').toString();
    final calories = _calcFromBase('calories');
    final proteins = _calcFromBase('proteins');
    final fats = _calcFromBase('fats');
    final carbs = _calcFromBase('carbs');
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.food['name']?.toString() ?? 'Продукт',
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
          ),
          if (portionNote.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.auto_awesome_rounded, size: 14, color: AppTheme.getTextMuted(context)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'AI оценил: $portionNote',
                    style: TextStyle(fontSize: 12, color: AppTheme.getTextMuted(context)),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          const Text('Масса порции', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton.filledTonal(
                onPressed: () => _setPortion(_portion - 10),
                icon: const Icon(Icons.remove_rounded),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _controller,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                  decoration: const InputDecoration(
                    suffixText: 'г',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) {
                    final n = int.tryParse(v);
                    if (n != null) setState(() => _portion = n.clamp(1, 5000));
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: () => _setPortion(_portion + 10),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            children: [50, 100, 150, 200, 250, 300, 500]
                .map((v) => ChoiceChip(
                      label: Text('${v}г'),
                      selected: _portion == v,
                      onSelected: (_) => _setPortion(v),
                    ))
                .toList(),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _macro('Ккал', '$calories', AppTheme.primaryColor),
                _macro('Б', '${proteins}г', AppTheme.proteinColor),
                _macro('Ж', '${fats}г', AppTheme.fatColor),
                _macro('У', '${carbs}г', AppTheme.carbsColor),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                  child: const Text('Отмена'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context, _portion),
                  icon: const Icon(Icons.check_rounded),
                  label: Text('Добавить $_portion г'),
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _macro(String label, String value, Color color) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 11, color: AppTheme.getTextMuted(context))),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: color)),
      ],
    );
  }
}
