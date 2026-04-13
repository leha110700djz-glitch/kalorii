import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/storage/local_storage.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_icon_badge.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late List<String> _order;
  late Map<String, bool> _enabled;
  final TextEditingController _openrouterKeyController = TextEditingController();
  final TextEditingController _groqKeyController = TextEditingController();
  final TextEditingController _geminiKeyController = TextEditingController();
  String _visionProvider = 'openrouter';
  bool _obscureKey = true;

  static const _allMetrics = <String, _MetricMeta>{
    'calories': _MetricMeta('Калории', Icons.local_fire_department_rounded, AppTheme.calorieColor),
    'proteins': _MetricMeta('Белки', Icons.egg_alt_rounded, AppTheme.proteinColor),
    'fats': _MetricMeta('Жиры', Icons.opacity_rounded, AppTheme.fatColor),
    'carbs': _MetricMeta('Углеводы', Icons.grain_rounded, AppTheme.carbsColor),
    'water': _MetricMeta('Вода', Icons.water_drop_rounded, AppTheme.waterColor),
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final savedOrder = (LocalStorage.getSetting('metrics_order', defaultValue: const <dynamic>[]) as List)
        .map((e) => e.toString())
        .toList();
    final order = savedOrder.where(_allMetrics.containsKey).toList();
    for (final k in _allMetrics.keys) {
      if (!order.contains(k)) order.add(k);
    }
    _order = order;

    final rawEnabled = (LocalStorage.getSetting('metrics_enabled', defaultValue: const <String, dynamic>{}) as Map).cast<String, dynamic>();
    _enabled = {
      for (final k in _allMetrics.keys) k: (rawEnabled[k] as bool?) ?? true,
    };

    _openrouterKeyController.text = LocalStorage.getSetting('openrouter_api_key', defaultValue: '') as String;
    _groqKeyController.text = LocalStorage.getSetting('groq_api_key', defaultValue: '') as String;
    _geminiKeyController.text = LocalStorage.getSetting('gemini_api_key', defaultValue: '') as String;
    _visionProvider = LocalStorage.getSetting('ai_vision_provider', defaultValue: 'openrouter') as String;
  }

  @override
  void dispose() {
    _openrouterKeyController.dispose();
    _groqKeyController.dispose();
    _geminiKeyController.dispose();
    super.dispose();
  }

  Future<void> _persist() async {
    await LocalStorage.setSetting('metrics_order', _order);
    await LocalStorage.setSetting('metrics_enabled', _enabled);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text('Настройки'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _sectionHeader('Показ метрик', 'Выберите метрики, которые видеть в приложении, и порядок отображения.'),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.getCardColor(context),
              borderRadius: BorderRadius.circular(AppTheme.radiusXl),
              border: Border.all(color: AppTheme.getBorderColor(context)),
              boxShadow: AppTheme.shadowSm,
            ),
            child: ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: _order.length,
              onReorder: (oldIndex, newIndex) async {
                setState(() {
                  if (newIndex > oldIndex) newIndex -= 1;
                  final item = _order.removeAt(oldIndex);
                  _order.insert(newIndex, item);
                });
                await _persist();
              },
              itemBuilder: (context, index) {
                final key = _order[index];
                final meta = _allMetrics[key]!;
                final enabled = _enabled[key] ?? true;
                return Container(
                  key: ValueKey(key),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    border: index == 0
                        ? null
                        : Border(top: BorderSide(color: AppTheme.getBorderColor(context))),
                  ),
                  child: Row(
                    children: [
                      AppIconBadge(icon: meta.icon, size: 34, iconSize: 16, color: meta.color),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(meta.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      Switch.adaptive(
                        value: enabled,
                        onChanged: (v) async {
                          setState(() => _enabled[key] = v);
                          await _persist();
                        },
                      ),
                      const SizedBox(width: 6),
                      ReorderableDragStartListener(
                        index: index,
                        child: Icon(Icons.drag_handle_rounded, color: AppTheme.getTextMuted(context)),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
          _sectionHeader('Приватность', 'Настройки взаимодействий (как на Pinterest).'),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.getCardColor(context),
              borderRadius: BorderRadius.circular(AppTheme.radiusXl),
              border: Border.all(color: AppTheme.getBorderColor(context)),
              boxShadow: AppTheme.shadowSm,
            ),
            child: ListTile(
              leading: const AppIconBadge(icon: Icons.verified_user_rounded, size: 34, iconSize: 16, color: AppTheme.primaryColor),
              title: const Text('Разрешения для сообщества', style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('Упоминания и сообщения', style: TextStyle(color: AppTheme.getTextMuted(context), fontSize: 12)),
              trailing: Icon(Icons.chevron_right_rounded, color: AppTheme.getTextMuted(context)),
              onTap: () => context.push('/settings/permissions'),
            ),
          ),
          const SizedBox(height: 18),
          _sectionHeader(
              'AI-сканер',
              'Выберите провайдер и введите API ключ. OpenRouter и Groq работают из РФ без VPN.'),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.getCardColor(context),
              borderRadius: BorderRadius.circular(AppTheme.radiusXl),
              border: Border.all(color: AppTheme.getBorderColor(context)),
              boxShadow: AppTheme.shadowSm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Провайдер', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('OpenRouter 🇷🇺'),
                      selected: _visionProvider == 'openrouter',
                      onSelected: (_) async {
                        setState(() => _visionProvider = 'openrouter');
                        await LocalStorage.setSetting('ai_vision_provider', 'openrouter');
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Groq 🇷🇺'),
                      selected: _visionProvider == 'groq',
                      onSelected: (_) async {
                        setState(() => _visionProvider = 'groq');
                        await LocalStorage.setSetting('ai_vision_provider', 'groq');
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Gemini (VPN)'),
                      selected: _visionProvider == 'gemini',
                      onSelected: (_) async {
                        setState(() => _visionProvider = 'gemini');
                        await LocalStorage.setSetting('ai_vision_provider', 'gemini');
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_visionProvider == 'openrouter') ...[
                  _helpLink(
                    'Получить ключ OpenRouter (бесплатно): openrouter.ai/keys',
                    'https://openrouter.ai/keys',
                  ),
                  const SizedBox(height: 8),
                  _keyField(
                    controller: _openrouterKeyController,
                    label: 'OpenRouter API ключ',
                    hint: 'sk-or-v1-...',
                    storageKey: 'openrouter_api_key',
                  ),
                ] else if (_visionProvider == 'groq') ...[
                  _helpLink(
                    'Получить ключ Groq (бесплатно): console.groq.com/keys',
                    'https://console.groq.com/keys',
                  ),
                  const SizedBox(height: 8),
                  _keyField(
                    controller: _groqKeyController,
                    label: 'Groq API ключ',
                    hint: 'gsk_...',
                    storageKey: 'groq_api_key',
                  ),
                ] else ...[
                  _helpLink(
                    'Требует VPN. Получить: aistudio.google.com/apikey',
                    'https://aistudio.google.com/apikey',
                  ),
                  const SizedBox(height: 8),
                  _keyField(
                    controller: _geminiKeyController,
                    label: 'Gemini API ключ',
                    hint: 'AIzaSy...',
                    storageKey: 'gemini_api_key',
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          _sectionHeader('Подписка', 'Оплата подписки открывается во внешнем браузере (карта/СБП через YooKassa).'),
        ],
      ),
    );
  }

  Widget _helpLink(String text, String url) {
    return InkWell(
      onTap: () async {
        await Clipboard.setData(ClipboardData(text: url));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Ссылка скопирована: $url')),
          );
        }
      },
      child: Row(
        children: [
          Icon(Icons.link_rounded, size: 16, color: AppTheme.primaryColor),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: AppTheme.primaryColor,
                fontSize: 12,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _keyField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required String storageKey,
  }) {
    return Column(
      children: [
        TextField(
          controller: controller,
          obscureText: _obscureKey,
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            prefixIcon: const Icon(Icons.vpn_key_rounded, size: 20),
            suffixIcon: IconButton(
              icon: Icon(_obscureKey ? Icons.visibility : Icons.visibility_off, size: 18),
              onPressed: () => setState(() => _obscureKey = !_obscureKey),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () async {
                  await LocalStorage.setSetting(storageKey, controller.text.trim());
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Ключ сохранён. Сканер готов к работе.')),
                    );
                  }
                },
                icon: const Icon(Icons.save_rounded, size: 18),
                label: const Text('Сохранить'),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () async {
                controller.clear();
                await LocalStorage.setSetting(storageKey, '');
                if (mounted) setState(() {});
              },
              child: const Text('Очистить'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _sectionHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        const SizedBox(height: 6),
        Text(subtitle, style: TextStyle(color: AppTheme.getTextMuted(context), fontSize: 13, height: 1.25)),
      ],
    );
  }
}

class _MetricMeta {
  final String label;
  final IconData icon;
  final Color color;
  const _MetricMeta(this.label, this.icon, this.color);
}




