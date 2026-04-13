import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/widgets/app_icon_badge.dart';
import '../../../../core/storage/local_storage.dart';
import '../../../../core/widgets/food_icon.dart';
import '../../../subscription/providers/subscription_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final isAuthed = authState.isAuthenticated;
    final user = authState.user;
    final draft = LocalStorage.getProfileDraft();
    final src = user ?? draft ?? <String, dynamic>{};
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isPremium = (user?['is_premium'] == true) || ref.watch(subscriptionProvider).isPremium;

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(
        title: const Text('Профиль'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Profile card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                border: Border.all(color: AppTheme.getBorderColor(context)),
                boxShadow: AppTheme.shadowMd,
              ),
              child: Column(
                children: [
                  // Avatar
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      gradient: AppTheme.premiumLinearGradient,
                      shape: BoxShape.circle,
                      boxShadow: AppTheme.shadowPrimary,
                    ),
                    child: Center(
                      child: Text(
                        user?['name']?.toString().substring(0, 1).toUpperCase() ?? '?',
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    src['name'] ?? 'Пользователь',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    src['email'] ?? (authState.isAuthenticated ? 'Не указан' : 'Гостевой режим'),
                    style: TextStyle(color: AppTheme.getTextMuted(context)),
                  ),
                  const SizedBox(height: 16),
                  
                  // Premium badge
                  GestureDetector(
                    onTap: () => context.push('/paywall'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                        gradient: AppTheme.premiumLinearGradient,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: AppTheme.shadowPrimary,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                          Icon(isPremium ? Icons.star : Icons.lock_outline, color: Colors.white, size: 18),
                          SizedBox(width: 6),
                          Text(
                            isPremium ? 'PREMIUM' : 'UPGRADE',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              letterSpacing: 1,
                            ),
                          ),
                      ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (isAuthed)
                    Text(
                      'Вы вошли',
                      style: TextStyle(color: AppTheme.getTextMuted(context), fontSize: 12),
                    ),
                ],
              ),
            ),
            
            const SizedBox(height: 20),
            
            // My parameters card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                border: Border.all(color: AppTheme.getBorderColor(context)),
                boxShadow: AppTheme.shadowSm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.insights_rounded, size: 18, color: AppTheme.primaryColor),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Мои параметры',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.push('/goals'),
                        child: const Text('Изменить'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _ParamItem(
                        icon: Icons.monitor_weight_rounded,
                        label: 'Вес',
                        value: src['weight'] != null
                            ? '${src['weight']} кг'
                            : '—',
                      ),
                      _ParamItem(
                        icon: Icons.height_rounded,
                        label: 'Рост',
                        value: src['height'] != null
                            ? '${src['height']} см'
                            : '—',
                      ),
                      _ParamItem(
                        icon: Icons.cake_rounded,
                        label: 'Возраст',
                        value: src['age'] != null ? '${src['age']} лет' : '—',
                      ),
                    ],
                  ),
                  
                  // Target weight progress
                  if (src['target_weight'] != null &&
                      src['weight'] != null &&
                      src['target_weight'] != src['weight']) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.track_changes_rounded, size: 20, color: AppTheme.primaryColor),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Цель по весу',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      '${src['weight']} кг',
                                      style: TextStyle(
                                        color: AppTheme.getTextSecondary(context),
                                        fontSize: 13,
                                      ),
                                    ),
                                    const Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 8),
                                      child: Icon(
                                        Icons.arrow_forward,
                                        size: 14,
                                        color: AppTheme.primaryColor,
                                      ),
                                    ),
                                    Text(
                                      '${src['target_weight']} кг',
                                      style: const TextStyle(
                                        color: AppTheme.primaryColor,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Daily goals card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                border: Border.all(color: AppTheme.getBorderColor(context)),
                boxShadow: AppTheme.shadowSm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.secondaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.flag_rounded, size: 18, color: AppTheme.secondaryColor),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Дневные цели',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.push('/goals'),
                        child: const Text('Изменить'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _TargetRow(
                    icon: Icons.local_fire_department_rounded,
                    label: 'Калории',
                    value: '${src['target_calories'] ?? 2000} ккал',
                    color: AppTheme.calorieColor,
                  ),
                  _TargetRow(
                    icon: Icons.egg_alt_rounded,
                    label: 'Белки',
                    value: '${src['target_proteins'] ?? 150} г',
                    color: AppTheme.proteinColor,
                  ),
                  _TargetRow(
                    icon: Icons.opacity_rounded,
                    label: 'Жиры',
                    value: '${src['target_fats'] ?? 65} г',
                    color: AppTheme.fatColor,
                  ),
                  _TargetRow(
                    icon: Icons.grain_rounded,
                    label: 'Углеводы',
                    value: '${src['target_carbs'] ?? 250} г',
                    color: AppTheme.carbsColor,
                  ),
                  _TargetRow(
                    icon: Icons.water_drop_rounded,
                    label: 'Вода',
                    value: '${src['target_water'] ?? 2000} мл',
                    color: AppTheme.waterColor,
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Menu items
            _MenuItem(
              icon: Icons.restaurant_menu_rounded,
              iconColor: AppTheme.secondaryColor,
              title: 'Рацион на день',
              subtitle: 'План питания под ваш калораж',
              onTap: () => context.push('/meal-plan'),
            ),
            _MenuItem(
              icon: Icons.flag_outlined,
              iconColor: AppTheme.primaryColor,
              title: 'Мои цели',
              subtitle: 'Настроить вес и питание',
              onTap: () => context.push('/goals'),
            ),
            _MenuItem(
              icon: Icons.notifications_outlined,
              iconColor: AppTheme.accentColor,
              title: 'Уведомления',
              subtitle: 'Напоминания о приёмах пищи',
              onTap: () {},
            ),
            _MenuItem(
              icon: Icons.download_outlined,
              iconColor: AppTheme.info,
              title: 'Экспорт данных',
              subtitle: 'PDF и CSV отчёты',
              onTap: () {},
              isPremium: true,
            ),
            _MenuItem(
              icon: Icons.help_outline,
              iconColor: AppTheme.secondaryColor,
              title: 'Помощь и FAQ',
              subtitle: 'Часто задаваемые вопросы',
              onTap: () {},
            ),
            _MenuItem(
              icon: Icons.info_outline,
              iconColor: AppTheme.textMuted,
              title: 'О приложении',
              subtitle: 'Версия 3.0.0',
              onTap: () {
                showAboutDialog(
                  context: context,
                  applicationName: 'Колории',
                  applicationVersion: '3.0.0',
                  applicationIcon: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      gradient: AppTheme.premiumLinearGradient,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Center(
                      child: FoodIcon(category: 'salad', size: 34, withBackground: false),
                    ),
                  ),
                );
              },
            ),
            
            const SizedBox(height: 16),
            
            // Auth action
            SizedBox(
              width: double.infinity,
              child: isAuthed
                  ? OutlinedButton.icon(
                      onPressed: () => _showLogoutDialog(context, ref),
                      icon: const Icon(Icons.logout, color: AppTheme.error),
                      label: const Text(
                        'Выйти из аккаунта',
                        style: TextStyle(color: AppTheme.error),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppTheme.error),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    )
                  : OutlinedButton.icon(
                      onPressed: () => context.push('/login'),
                      icon: const Icon(Icons.login_rounded),
                      label: const Text('Войти / создать аккаунт'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
            ),
            if (isAuthed) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _showDeleteAccountDialog(context, ref),
                  icon: const Icon(Icons.delete_forever_rounded, color: AppTheme.error),
                  label: const Text(
                    'Удалить аккаунт',
                    style: TextStyle(color: AppTheme.error),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppTheme.error),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ],
            
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Выйти?'),
        content: const Text('Вы уверены что хотите выйти из аккаунта?'),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await ref.read(authStateProvider.notifier).logout();
              if (context.mounted) context.go('/onboarding');
            },
            child: const Text('Выйти', style: TextStyle(color: AppTheme.error)),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить аккаунт?'),
        content: const Text('Это действие удалит профиль и данные. Отменить будет невозможно.'),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final ok = await ref.read(authStateProvider.notifier).deleteAccount();
              if (!context.mounted) return;
              if (ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Аккаунт удалён'), backgroundColor: AppTheme.success),
                );
                context.go('/onboarding');
              } else {
                final err = ref.read(authStateProvider).error;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(err ?? 'Не удалось удалить аккаунт'), backgroundColor: AppTheme.error),
                );
              }
            },
            child: const Text('Удалить', style: TextStyle(color: AppTheme.error)),
          ),
        ],
      ),
    );
  }
}

class _ParamItem extends StatelessWidget {
  final IconData icon;
  final String label, value;
  const _ParamItem({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 28, color: AppTheme.primaryColor),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          Text(
            label,
            style: TextStyle(
              color: AppTheme.getTextMuted(context),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _TargetRow extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color color;

  const _TargetRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          AppIconBadge(icon: icon, size: 32, iconSize: 16, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: AppTheme.getTextSecondary(context)),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isPremium;

  const _MenuItem({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isPremium = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: AppTheme.getBorderColor(context)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (isPremium) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            gradient: AppTheme.premiumLinearGradient,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'PRO',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: AppTheme.getTextMuted(context),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: AppTheme.getTextMuted(context),
            ),
          ],
        ),
      ),
    );
  }
}
