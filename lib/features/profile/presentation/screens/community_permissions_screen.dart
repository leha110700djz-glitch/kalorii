import 'package:flutter/material.dart';

import '../../../../core/storage/local_storage.dart';
import '../../../../core/theme/app_theme.dart';

enum MentionPermission { everyone, following, off }
enum MessagePermission { everyone, following, off }

class CommunityPermissionsScreen extends StatefulWidget {
  const CommunityPermissionsScreen({super.key});

  @override
  State<CommunityPermissionsScreen> createState() => _CommunityPermissionsScreenState();
}

class _CommunityPermissionsScreenState extends State<CommunityPermissionsScreen> {
  MentionPermission _mentions = MentionPermission.everyone;
  MessagePermission _messages = MessagePermission.everyone;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final m = (LocalStorage.getSetting('privacy_mentions', defaultValue: 'everyone') as String?) ?? 'everyone';
    final msg = (LocalStorage.getSetting('privacy_messages', defaultValue: 'everyone') as String?) ?? 'everyone';
    setState(() {
      _mentions = _parseMention(m);
      _messages = _parseMessage(msg);
    });
  }

  Future<void> _persist() async {
    await LocalStorage.setSetting('privacy_mentions', _mentions.name);
    await LocalStorage.setSetting('privacy_messages', _messages.name);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text('Разрешения для сообщества'),
      ),
      body: LayoutBuilder(
        builder: (context, c) {
          final isWide = c.maxWidth >= 900;
          if (!isWide) {
            return _RightPane(
              mentions: _mentions,
              messages: _messages,
              onMentions: (v) async {
                setState(() => _mentions = v);
                await _persist();
              },
              onMessages: (v) async {
                setState(() => _messages = v);
                await _persist();
              },
            );
          }

          return Row(
            children: [
              Container(
                width: 320,
                decoration: BoxDecoration(
                  color: AppTheme.getSurfaceColor(context),
                  border: Border(right: BorderSide(color: AppTheme.getBorderColor(context))),
                ),
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  children: const [
                    _LeftItem(title: 'Изменение профиля', selected: false),
                    _LeftItem(title: 'Управление аккаунтом', selected: false),
                    _LeftItem(title: 'Видимость профиля', selected: false),
                    _LeftItem(title: 'Настройка рекомендаций', selected: false),
                    _LeftItem(title: 'Связать', selected: false),
                    _LeftItem(title: 'Массовые действия', selected: false),
                    _LeftItem(title: 'Разрешения для сообщества', selected: true),
                  ],
                ),
              ),
              Expanded(
                child: _RightPane(
                  mentions: _mentions,
                  messages: _messages,
                  onMentions: (v) async {
                    setState(() => _mentions = v);
                    await _persist();
                  },
                  onMessages: (v) async {
                    setState(() => _messages = v);
                    await _persist();
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LeftItem extends StatelessWidget {
  final String title;
  final bool selected;
  const _LeftItem({required this.title, required this.selected});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: selected ? AppTheme.primaryColor.withValues(alpha: 0.10) : Colors.transparent,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: ListTile(
        dense: true,
        title: Text(
          title,
          style: TextStyle(
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: AppTheme.getTextPrimary(context),
          ),
        ),
        onTap: () {},
      ),
    );
  }
}

class _RightPane extends StatelessWidget {
  final MentionPermission mentions;
  final MessagePermission messages;
  final ValueChanged<MentionPermission> onMentions;
  final ValueChanged<MessagePermission> onMessages;

  const _RightPane({
    required this.mentions,
    required this.messages,
    required this.onMentions,
    required this.onMessages,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Разрешения для сообщества',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: AppTheme.getTextPrimary(context),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Выберите, как другие могут взаимодействовать с вами в приложении.',
          style: TextStyle(color: AppTheme.getTextMuted(context), height: 1.25),
        ),
        const SizedBox(height: 18),
        _sectionCard(
          context,
          title: '@Упоминания',
          subtitle: 'Выберите пользователей, которые могут вас упоминать',
          child: Column(
            children: [
              _radioTile<MentionPermission>(
                context,
                title: 'Все пользователи',
                subtitle: 'Любой может вас упоминать',
                value: MentionPermission.everyone,
                groupValue: mentions,
                onChanged: (v) => onMentions(v!),
              ),
              _radioTile<MentionPermission>(
                context,
                title: 'Только подписки',
                subtitle: 'Только пользователи, на которых вы подписались',
                value: MentionPermission.following,
                groupValue: mentions,
                onChanged: (v) => onMentions(v!),
              ),
              _radioTile<MentionPermission>(
                context,
                title: 'Отключить',
                subtitle: 'Никто не может вас упоминать',
                value: MentionPermission.off,
                groupValue: mentions,
                onChanged: (v) => onMentions(v!),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _sectionCard(
          context,
          title: 'Сообщения',
          subtitle: 'Кто может писать вам',
          child: Column(
            children: [
              _radioTile<MessagePermission>(
                context,
                title: 'Все пользователи',
                subtitle: 'Любой может написать',
                value: MessagePermission.everyone,
                groupValue: messages,
                onChanged: (v) => onMessages(v!),
              ),
              _radioTile<MessagePermission>(
                context,
                title: 'Только подписки',
                subtitle: 'Только пользователи, на которых вы подписались',
                value: MessagePermission.following,
                groupValue: messages,
                onChanged: (v) => onMessages(v!),
              ),
              _radioTile<MessagePermission>(
                context,
                title: 'Отключить',
                subtitle: 'Никто не может написать',
                value: MessagePermission.off,
                groupValue: messages,
                onChanged: (v) => onMessages(v!),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionCard(BuildContext context, {required String title, required String subtitle, required Widget child}) {
    return Container(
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
          Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 4),
          Text(subtitle, style: TextStyle(color: AppTheme.getTextMuted(context), fontSize: 13, height: 1.25)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _radioTile<T>(
    BuildContext context, {
    required String title,
    required String subtitle,
    required T value,
    required T groupValue,
    required ValueChanged<T?> onChanged,
  }) {
    return RadioListTile<T>(
      value: value,
      groupValue: groupValue,
      onChanged: onChanged,
      activeColor: AppTheme.primaryColor,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle, style: TextStyle(color: AppTheme.getTextMuted(context), fontSize: 12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 0),
    );
  }
}

MentionPermission _parseMention(String s) {
  switch (s) {
    case 'following':
      return MentionPermission.following;
    case 'off':
      return MentionPermission.off;
    default:
      return MentionPermission.everyone;
  }
}

MessagePermission _parseMessage(String s) {
  switch (s) {
    case 'following':
      return MessagePermission.following;
    case 'off':
      return MessagePermission.off;
    default:
      return MessagePermission.everyone;
  }
}




