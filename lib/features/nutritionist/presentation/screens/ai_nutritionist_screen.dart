import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/api_client.dart';
import '../../../../core/storage/local_storage.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_icon_badge.dart';

class AINutritionistScreen extends ConsumerStatefulWidget {
  const AINutritionistScreen({super.key});

  @override
  ConsumerState<AINutritionistScreen> createState() => _AINutritionistScreenState();
}

class _AINutritionistScreenState extends ConsumerState<AINutritionistScreen> {
  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  bool _isLoading = false;
  String _selectedProvider = 'gigachat';

  static const Map<String, String> _providerLabels = {
    'gigachat': 'GigaChat',
    'gpt-4': 'GPT-4',
    'gemini': 'Gemini',
    'claude': 'Claude',
  };

  @override
  void initState() {
    super.initState();
    final saved = LocalStorage.getSetting('ai_provider', defaultValue: 'gigachat') as String;
    if (_providerLabels.containsKey(saved)) {
      _selectedProvider = saved;
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final userMessage = _messageController.text.trim();
    setState(() {
      _messages.add({'role': 'user', 'content': userMessage});
      _isLoading = true;
    });
    _messageController.clear();

    try {
      final response = await ApiClient.postJson('/ai/chat', {
        'messages': _messages,
        'provider': _selectedProvider,
      });

      final content = response['content'] ?? response['message'] ?? '';

      setState(() {
        _messages.add({
          'role': 'assistant',
          'content': content,
        });
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _messages.add({
          'role': 'assistant',
          'content': 'Сервис временно недоступен. Попробуйте позже.',
        });
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: AppTheme.premiumLinearGradient,
                shape: BoxShape.circle,
              ),
              child: const Center(child: Icon(Icons.smart_toy_rounded, size: 18, color: Colors.white)),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('AI Нутрициолог', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                Text('Персональный помощник', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400)),
              ],
            ),
          ],
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            icon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _providerLabels[_selectedProvider] ?? _selectedProvider,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.getTextSecondary(context),
                  ),
                ),
                Icon(Icons.arrow_drop_down, size: 18, color: AppTheme.getTextSecondary(context)),
              ],
            ),
            onSelected: (value) {
              setState(() {
                _selectedProvider = value;
              });
              LocalStorage.setSetting('ai_provider', value);
            },
            itemBuilder: (context) => _providerLabels.entries
                .map((e) => PopupMenuItem<String>(
                      value: e.key,
                      child: Row(
                        children: [
                          if (e.key == _selectedProvider)
                            const Icon(Icons.check, size: 18)
                          else
                            const SizedBox(width: 18),
                          const SizedBox(width: 8),
                          Text(e.value),
                        ],
                      ),
                    ))
                .toList(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Messages list
          Expanded(
            child: _messages.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              gradient: AppTheme.premiumLinearGradient,
                              shape: BoxShape.circle,
                            ),
                          child: const Center(child: Icon(Icons.smart_toy_rounded, size: 48, color: Colors.white)),
                          ),
                          const SizedBox(height: 24),
                          ShaderMask(
                            shaderCallback: (bounds) =>
                                AppTheme.premiumLinearGradient.createShader(bounds),
                            child: const Text(
                              'AI Нутрициолог',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Задайте любой вопрос о питании,\nкалориях или здоровье',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              color: AppTheme.getTextSecondary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      final isUser = message['role'] == 'user';

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
                          children: [
                            if (!isUser) ...[
                              AppIconBadge(
                                icon: Icons.smart_toy_rounded,
                                size: 32,
                                iconSize: 16,
                                gradient: AppTheme.premiumLinearGradient,
                              ),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: isUser
                                      ? AppTheme.primaryColor
                                      : (isDark ? AppTheme.cardColorDark : AppTheme.cardColor),
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: AppTheme.shadowSm,
                                ),
                                child: Text(
                                  message['content'],
                                  style: TextStyle(
                                    color: isUser ? Colors.white : AppTheme.getTextPrimary(context),
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),

          // Loading indicator
          if (_isLoading)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  AppIconBadge(
                    icon: Icons.smart_toy_rounded,
                    size: 32,
                    iconSize: 16,
                    gradient: AppTheme.premiumLinearGradient,
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const SizedBox(
                      width: 50,
                      child: Row(
                        children: [
                          SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 8),
                          Text('...'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Input field
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.elevatedColorDark : Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  offset: const Offset(0, -2),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Напишите ваш вопрос...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: isDark ? AppTheme.cardColorDark : AppTheme.backgroundColor,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                    maxLines: null,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    gradient: AppTheme.premiumLinearGradient,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    onPressed: _sendMessage,
                    icon: const Icon(Icons.send_rounded, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


