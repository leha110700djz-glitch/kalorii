import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_theme.dart';
import '../../providers/subscription_provider.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/services/api_client.dart';
import '../../../../core/storage/local_storage.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/widgets/app_icon_badge.dart';

class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({super.key});

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen>
    with SingleTickerProviderStateMixin {
  String _selectedPlan = 'monthly';
  String? _lastPaymentId;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  String get _selectedPlanPrice {
    switch (_selectedPlan) {
      case 'yearly':
        return '1 990₽/год';
      case 'monthly':
        return '449₽/мес';
      default:
        return '449₽/мес';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sub = ref.watch(subscriptionProvider);

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // Trial active banner
                  if (sub.isTrialActive)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: AppTheme.success.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        border: Border.all(color: AppTheme.success.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle, color: AppTheme.success, size: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Пробный период активен: ${sub.trialDaysRemaining} дней осталось',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.success,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Close button
                  Align(
                    alignment: Alignment.topRight,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppTheme.getBorderColor(context),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => context.go('/'),
                        color: AppTheme.getTextSecondary(context),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Premium badge
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: AppTheme.premiumLinearGradient,
                      shape: BoxShape.circle,
                      boxShadow: AppTheme.shadowPrimary,
                    ),
                    child: const Icon(
                      Icons.star_rounded,
                      size: 48,
                      color: Colors.white,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Title with gradient
                  ShaderMask(
                    shaderCallback: (bounds) =>
                        AppTheme.premiumLinearGradient.createShader(bounds),
                    child: const Text(
                      'Колории PRO',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Разблокируйте полный потенциал\nвашего здорового питания',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.getTextSecondary(context),
                      fontSize: 16,
                      height: 1.4,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Hero: 30 days free
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.success.withValues(alpha: 0.15),
                          AppTheme.primaryColor.withValues(alpha: 0.10),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                      border: Border.all(color: AppTheme.success.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          '30 дней БЕСПЛАТНО',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Затем $_selectedPlanPrice автоматически. Отмена в любой момент.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppTheme.getTextSecondary(context),
                            fontSize: 15,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Features grid
                  _buildFeaturesGrid(isDark),

                  const SizedBox(height: 32),

                  // Plans section
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
                      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                      border: Border.all(color: AppTheme.getBorderColor(context)),
                      boxShadow: AppTheme.shadowMd,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.local_offer,
                                color: AppTheme.accentColor, size: 20),
                            const SizedBox(width: 8),
                            const Text(
                              'Выберите план',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 18,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        _PlanCard(
                          title: 'Месячный',
                          price: '449₽',
                          period: 'в месяц',
                          description: 'Автопродление ежемесячно',
                          isSelected: _selectedPlan == 'monthly',
                          onTap: () => setState(() => _selectedPlan = 'monthly'),
                        ),
                        const SizedBox(height: 12),
                        _PlanCard(
                          title: 'Годовой',
                          price: '1 990₽',
                          period: 'в год',
                          pricePerMonth: '166₽/мес',
                          savings: 'ЭКОНОМИЯ 63%',
                          description: 'Автопродление ежегодно',
                          isSelected: _selectedPlan == 'yearly',
                          isBestValue: true,
                          onTap: () => setState(() => _selectedPlan = 'yearly'),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Subscribe button
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: AppTheme.premiumLinearGradient,
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      boxShadow: AppTheme.shadowPrimary,
                    ),
                    child: ElevatedButton(
                      onPressed: _subscribe,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.lock_open, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            _getButtonText(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // How it works section
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppTheme.cardColorDark
                          : AppTheme.cardColor,
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      border: Border.all(color: AppTheme.getBorderColor(context)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.info_outline,
                                color: AppTheme.getTextSecondary(context), size: 18),
                            const SizedBox(width: 8),
                            Text(
                              'Как это работает',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: AppTheme.getTextSecondary(context),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildHowItWorksItem(
                          context,
                          'Сегодня: 0 \u20BD \u2014 месяц бесплатного доступа',
                        ),
                        const SizedBox(height: 8),
                        _buildHowItWorksItem(
                          context,
                          'Через 30 дней: автоматическое списание через ЮMoney',
                        ),
                        const SizedBox(height: 8),
                        _buildHowItWorksItem(
                          context,
                          'Отмена в любой момент в настройках',
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Legal text
                  Text(
                    'Отмена в любой момент \u2022 Автопродление через ЮMoney (YooKassa)',
                    style: TextStyle(
                      color: AppTheme.getTextMuted(context),
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 8),

                  // Links
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton(
                        onPressed: () {},
                        child: Text(
                          'Условия',
                          style: TextStyle(
                            color: AppTheme.getTextMuted(context),
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Text(
                        '•',
                        style: TextStyle(color: AppTheme.getTextMuted(context)),
                      ),
                      TextButton(
                        onPressed: () {},
                        child: Text(
                          'Конфиденциальность',
                          style: TextStyle(
                            color: AppTheme.getTextMuted(context),
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Text(
                        '•',
                        style: TextStyle(color: AppTheme.getTextMuted(context)),
                      ),
                      TextButton(
                        onPressed: () {},
                        child: Text(
                          'Восстановить',
                          style: TextStyle(
                            color: AppTheme.getTextMuted(context),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeaturesGrid(bool isDark) {
    final features = [
      _FeatureData(Icons.camera_alt_rounded, 'AI-сканер', 'Безлимитные\nфото-сканы', true),
      _FeatureData(Icons.track_changes_rounded, 'Умные цели', 'Персональный\nплан питания', true),
      _FeatureData(Icons.bar_chart_rounded, 'Аналитика', 'Детальные\nграфики и тренды', true),
      _FeatureData(Icons.water_drop_rounded, 'Трекер воды', 'Умные\nнапоминания', true),
      _FeatureData(Icons.show_chart_rounded, 'Прогресс', 'Отслеживание\nвеса и целей', true),
      _FeatureData(Icons.download_rounded, 'Экспорт', 'PDF и CSV\nотчёты', true),
      _FeatureData(Icons.notifications_active_rounded, 'Напоминания', 'Уведомления\nо приёмах пищи', true),
      _FeatureData(Icons.block_rounded, 'Без рекламы', 'Чистый\nинтерфейс', true),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.6,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: features.length,
      itemBuilder: (context, index) {
        final feature = features[index];
        return _FeatureCard(
          icon: feature.icon,
          title: feature.title,
          subtitle: feature.subtitle,
          isPro: feature.isPro,
          isDark: isDark,
        );
      },
    );
  }

  String _getButtonText() {
    switch (_selectedPlan) {
      case 'yearly':
        return 'Начать 30 дней бесплатно';
      case 'monthly':
        return 'Начать 30 дней бесплатно';
      default:
        return 'Начать 30 дней бесплатно';
    }
  }

  Widget _buildHowItWorksItem(BuildContext context, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '\u2022 ',
          style: TextStyle(
            color: AppTheme.getTextSecondary(context),
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: AppTheme.getTextSecondary(context),
              fontSize: 13,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _subscribe() async {
    final token = await LocalStorage.getToken();
    if (token == null) {
      final ok = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        backgroundColor: AppTheme.getSurfaceColor(context),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusXl)),
        ),
        builder: (context) => _AuthBeforePaySheet(onAuthed: () async {
          // If we have a local draft, sync it into the account right after auth.
          final draft = LocalStorage.getProfileDraft();
          if (draft != null) {
            await ref.read(authStateProvider.notifier).updateProfile(draft);
          }
        }),
      );
      if (ok != true) return;
    }

    try {
      final root = AppConfig.apiBaseUrl.replaceFirst(RegExp(r'/api/?$'), '');
      final resp = await ApiClient.postJson('/subscription/create-recurring', {
        'plan': _selectedPlan,
        'return_url': '$root/api/subscription/return',
      });

      final confirmationUrl = resp['confirmation_url']?.toString();
      final paymentId = resp['payment_id']?.toString();
      if (confirmationUrl == null || paymentId == null) throw Exception('Некорректный ответ оплаты');

      _lastPaymentId = paymentId;

      final uri = Uri.parse(confirmationUrl);
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) throw Exception('Не удалось открыть страницу оплаты');

      if (!mounted) return;
      await showModalBottomSheet(
        context: context,
        showDragHandle: true,
        builder: (context) {
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Оплата открыта', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 8),
                Text(
                  'Оплатите картой или через СБП, затем вернитесь и нажмите “Проверить оплату”.',
                  style: TextStyle(color: AppTheme.getTextMuted(context), fontSize: 13),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Позже'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          Navigator.pop(context);
                          await _checkPaymentAndActivate();
                        },
                        child: const Text('Проверить оплату'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка оплаты: $e'), backgroundColor: AppTheme.error),
      );
    }
  }

  Future<void> _checkPaymentAndActivate() async {
    try {
      if (_lastPaymentId == null) throw Exception('Нет payment_id');

      final ps = await ApiClient.getJson('/subscription/payment-status?payment_id=$_lastPaymentId');
      final isActive = ps['is_active'] == true;
      if (!mounted) return;

      if (isActive) {
        await ref.read(subscriptionProvider.notifier).activatePremium();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Premium активирован!'), backgroundColor: AppTheme.success),
        );
        context.go('/');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Платёж ещё не подтверждён. Подождите и проверьте снова.'),
            backgroundColor: AppTheme.warning,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось проверить оплату: $e'), backgroundColor: AppTheme.error),
      );
    }
  }
}

class _AuthBeforePaySheet extends ConsumerStatefulWidget {
  final Future<void> Function() onAuthed;
  const _AuthBeforePaySheet({required this.onAuthed});

  @override
  ConsumerState<_AuthBeforePaySheet> createState() => _AuthBeforePaySheetState();
}

class _AuthBeforePaySheetState extends ConsumerState<_AuthBeforePaySheet> {
  bool _isLogin = true;
  bool _loading = false;
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  String? _generatedCreds;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заполните email и пароль')),
      );
      return;
    }
    if (!_isLogin && _name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите имя')),
      );
      return;
    }

    setState(() => _loading = true);
    final auth = ref.read(authStateProvider.notifier);
    final ok = _isLogin
        ? await auth.login(_email.text.trim(), _password.text)
        : await auth.register(_email.text.trim(), _name.text.trim(), _password.text);
    setState(() => _loading = false);

    if (!ok) {
      final err = ref.read(authStateProvider).error;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err ?? 'Не удалось авторизоваться'), backgroundColor: AppTheme.error),
      );
      return;
    }

    await widget.onAuthed();
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  Future<void> _quickCreateAccount() async {
    setState(() => _loading = true);
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      final email = 'user_$now@kalorii.app';
      final password = 'ns$now';
      final name = 'Пользователь';

      final ok = await ref.read(authStateProvider.notifier).register(email, name, password);
      if (!ok) throw Exception(ref.read(authStateProvider).error ?? 'Не удалось создать аккаунт');

      _generatedCreds = 'Email: $email\nПароль: $password';
      await widget.onAuthed();
      if (!mounted) return;

      // Let user copy credentials if they want
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Аккаунт создан. Сохраните данные для входа.')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e'), backgroundColor: AppTheme.error),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = LocalStorage.getProfileDraft() ?? {};
    final hasParams = (draft['weight'] != null || draft['height'] != null || draft['target_calories'] != null);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 8,
          bottom: 20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Перед оплатой нужен аккаунт', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            const SizedBox(height: 6),
            Text(
              hasParams
                  ? 'Мы сохраним ваши параметры и активируем подписку после оплаты (карта/СБП через YooKassa).'
                  : 'Создайте аккаунт, чтобы активировать подписку после оплаты (карта/СБП через YooKassa).',
              style: TextStyle(color: AppTheme.getTextMuted(context), fontSize: 13, height: 1.3),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: true, label: Text('Вход')),
                      ButtonSegment(value: false, label: Text('Регистрация')),
                    ],
                    selected: {_isLogin},
                    onSelectionChanged: _loading
                        ? null
                        : (s) => setState(() => _isLogin = s.first),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (!_isLogin) ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _loading ? null : _quickCreateAccount,
                  icon: const Icon(Icons.flash_on_rounded),
                  label: const Text('Создать аккаунт за 1 клик (без подтверждений)'),
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (!_isLogin) ...[
              TextField(
                controller: _name,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Имя',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              obscureText: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _loading ? null : _submit(),
              decoration: const InputDecoration(
                labelText: 'Пароль',
                prefixIcon: Icon(Icons.lock_outline),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(_isLogin ? 'Войти и оплатить' : 'Создать аккаунт и оплатить'),
              ),
            ),
            if (_generatedCreds != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  border: Border.all(color: AppTheme.getBorderColor(context)),
                ),
                child: Text(
                  _generatedCreds!,
                  style: TextStyle(color: AppTheme.getTextSecondary(context), fontSize: 12, height: 1.3),
                ),
              ),
            ],
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _loading ? null : () => Navigator.pop(context, false),
                child: const Text('Не сейчас'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureData {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isPro;

  _FeatureData(this.icon, this.title, this.subtitle, this.isPro);
}

class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isPro;
  final bool isDark;

  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isPro,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : AppTheme.cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.getBorderColor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              AppIconBadge(
                icon: icon,
                size: 34,
                iconSize: 18,
                color: AppTheme.primaryColor,
              ),
              const Spacer(),
              if (isPro)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'PRO',
                    style: TextStyle(
                      color: AppTheme.primaryColor,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(
              color: AppTheme.getTextMuted(context),
              fontSize: 11,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final String title;
  final String price;
  final String period;
  final String? pricePerMonth;
  final String? savings;
  final String? description;
  final bool isSelected;
  final bool isBestValue;
  final VoidCallback onTap;

  const _PlanCard({
    required this.title,
    required this.price,
    required this.period,
    this.pricePerMonth,
    this.savings,
    this.description,
    required this.isSelected,
    this.isBestValue = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryColor.withValues(alpha: 0.08)
              : (isDark ? AppTheme.elevatedColorDark : AppTheme.elevatedColor),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            // Radio button
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppTheme.primaryColor : AppTheme.textMuted,
                  width: 2,
                ),
                color: isSelected ? AppTheme.primaryColor : Colors.transparent,
              ),
              child: isSelected
                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 16),

            // Plan info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      if (isBestValue) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            gradient: AppTheme.premiumLinearGradient,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'ЛУЧШЕЕ',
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
                  if (savings != null)
                    Text(
                      savings!,
                      style: const TextStyle(
                        color: AppTheme.success,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (description != null)
                    Text(
                      description!,
                      style: TextStyle(
                        color: AppTheme.getTextMuted(context),
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),

            // Price
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  price,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                    color: isSelected ? AppTheme.primaryColor : null,
                  ),
                ),
                Text(
                  pricePerMonth ?? period,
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
    );
  }
}





