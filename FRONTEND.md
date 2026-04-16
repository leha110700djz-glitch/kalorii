# Фронтенд-разработчику — всё что нужно для доработки UI/UX

Этот документ заточен под разработчика, который будет дорабатывать **фронтенд Flutter** приложения Колории. Если тебе нужен деплой бэкенда или iOS — см. [DEPLOY.md](DEPLOY.md) и [TESTFLIGHT.md](TESTFLIGHT.md).

---

## 1. Быстрый старт (5 минут)

```bash
# Получить код
git clone <url-репо> kalorii
cd kalorii

# Установить Flutter (один раз)
# macOS:    brew install --cask flutter
# Windows:  https://docs.flutter.dev/get-started/install/windows
# Linux:    snap install flutter --classic

# Зависимости
flutter pub get

# Запуск в браузере (самое быстрое для UI-работы)
flutter run -d chrome

# Или на iOS-симуляторе (Mac)
cd ios && pod install && cd ..
flutter run -d iphone

# Или на Android-эмуляторе
flutter run -d android
```

**Hot reload**: `r` (перезагрузка за 0.5с), `R` (полный рестарт), `q` (выход).

---

## 2. Стек

| Что | Чем |
|---|---|
| Язык | Dart 3.8+ |
| UI | Flutter 3.8+ (Material 3) |
| State management | **Riverpod** (`flutter_riverpod`, `StateNotifierProvider`) |
| Роутинг | **Go Router** (`go_router`) |
| Хранилище | **Hive** (NoSQL, JSON-based) + `FlutterSecureStorage` (iOS/Android) |
| Network | `http` (простые запросы), `dio` (расширенные) |
| Графики | `fl_chart` |
| Иконки | `flutter_svg`, Material Icons |
| Camera/Photos | `image_picker`, `camera` |
| Notifications | `flutter_local_notifications` (только iOS/Android) |
| Voice input | `speech_to_text` |
| IAP | `in_app_purchase` (iOS StoreKit) |

---

## 3. Архитектура папок

```
lib/
├── main.dart                      — точка входа
├── app/
│   ├── app.dart                   — MaterialApp.router + constraints для веба
│   └── router.dart                — все маршруты (GoRouter)
├── core/                          — переиспользуемое
│   ├── config/
│   │   └── app_config.dart        — ⚠ apiBaseUrl (меняй здесь для production)
│   ├── storage/
│   │   └── local_storage.dart     — Hive + FlutterSecureStorage
│   ├── services/
│   │   ├── api_client.dart        — HTTP клиент с JWT
│   │   └── food_recognition_service.dart — AI сканер (Groq/OpenRouter/Gemini)
│   ├── providers/
│   │   └── auth_provider.dart     — AuthState + authStateProvider
│   ├── theme/
│   │   └── app_theme.dart         — ⚠ вся цветовая схема, радиусы, тени
│   └── widgets/
│       ├── app_icon_badge.dart
│       ├── food_icon.dart
│       └── network_food_image.dart — ⚠ фото еды (loremflickr + emoji fallback)
│
└── features/                      — модули приложения
    ├── auth/                      — онбординг, логин
    ├── home/                      — главный экран с калориями
    ├── food/                      — сканер, поиск, ручной ввод, редактирование
    ├── diary/                     — история питания
    ├── analytics/                 — графики калорий и макросов
    ├── progress/                  — вес, BMI, тренды (fl_chart)
    ├── goals/                     — Mifflin-St Jeor / Katch-McArdle
    ├── water/                     — трекер воды (круговой прогресс)
    ├── sleep/                     — мониторинг сна
    ├── meal_plan/                 — 5 типов планов
    ├── recipes/                   — рецепты
    ├── nutritionist/              — AI чат
    ├── reminders/                 — push-уведомления о приёмах пищи
    ├── articles/                  — 20 обучающих статей
    ├── profile/                   — профиль, настройки
    └── subscription/              — paywall, YooKassa, StoreKit
```

### Паттерн внутри каждого feature

```
features/XXX/
├── data/                   — модели, база (если есть статические данные)
├── providers/              — Riverpod StateNotifier
├── services/               — бизнес-логика, API-вызовы
└── presentation/
    ├── screens/            — экраны
    └── widgets/            — вспомогательные виджеты
```

---

## 4. Как добавить новый экран

### 4.1. Создай файл экрана

`lib/features/example/presentation/screens/example_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';

class ExampleScreen extends ConsumerWidget {
  const ExampleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(title: const Text('Пример')),
      body: const Center(child: Text('Hello')),
    );
  }
}
```

### 4.2. Зарегистрируй маршрут

В `lib/app/router.dart` в список `routes`:

```dart
GoRoute(
  path: '/example',
  builder: (context, state) => const ExampleScreen(),
),
```

### 4.3. Переходи на него

```dart
context.push('/example');         // положит в стек
context.go('/example');           // заменит текущий
context.push('/example', extra: {'foo': 'bar'});  // с параметрами
```

---

## 5. Работа со стейтом (Riverpod)

Паттерн `StateNotifierProvider` используется везде.

### 5.1. Создай провайдер

```dart
// lib/features/example/providers/example_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ExampleState {
  final int counter;
  const ExampleState({this.counter = 0});

  ExampleState copyWith({int? counter}) =>
      ExampleState(counter: counter ?? this.counter);
}

class ExampleNotifier extends StateNotifier<ExampleState> {
  ExampleNotifier() : super(const ExampleState());

  void increment() => state = state.copyWith(counter: state.counter + 1);
}

final exampleProvider =
    StateNotifierProvider<ExampleNotifier, ExampleState>((ref) {
  return ExampleNotifier();
});
```

### 5.2. Используй

```dart
// Читаем реактивно (виджет перерисовывается при изменении)
final counter = ref.watch(exampleProvider).counter;

// Вызываем методы
ref.read(exampleProvider.notifier).increment();

// Слушаем без перерисовки (только эффекты)
ref.listen(exampleProvider, (prev, next) { /* ... */ });
```

---

## 6. Стили и тема

**Всегда** бери цвета/радиусы/тени из `AppTheme`, не хардкодь:

```dart
import '../../../core/theme/app_theme.dart';

Container(
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: AppTheme.getCardColor(context),            // правильный для light/dark
    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
    border: Border.all(color: AppTheme.getBorderColor(context)),
    boxShadow: AppTheme.shadowSm,
  ),
  child: Text(
    'Привет',
    style: TextStyle(
      color: AppTheme.getTextPrimary(context),
      fontWeight: FontWeight.w700,
    ),
  ),
)
```

### Ключевые константы `AppTheme`

| Категория | Примеры |
|---|---|
| Цвета | `primaryColor` (зелёный), `secondaryColor`, `accentColor`, `success`, `warning`, `error`, `calorieColor`, `proteinColor`, `fatColor`, `carbsColor`, `waterColor` |
| Функции для темы | `getBackgroundColor(ctx)`, `getCardColor(ctx)`, `getSurfaceColor(ctx)`, `getBorderColor(ctx)`, `getTextPrimary(ctx)`, `getTextSecondary(ctx)`, `getTextMuted(ctx)` |
| Радиусы | `radiusSm` (8), `radiusMd` (12), `radiusLg` (16), `radiusXl` (24) |
| Тени | `shadowSm`, `shadowMd`, `shadowLg`, `shadowPrimary` |
| Градиенты | `premiumLinearGradient` |

---

## 7. Хранилище (`LocalStorage`)

Hive под капотом, работает на web/iOS/Android одинаково.

```dart
// Настройки (любой ключ)
await LocalStorage.setSetting('my_key', 'value');
final v = LocalStorage.getSetting('my_key', defaultValue: 'default');

// Токен авторизации (secure storage на мобилках, Hive на web)
await LocalStorage.setToken('jwt-token');
final token = await LocalStorage.getToken();

// Профиль (черновик без аккаунта)
await LocalStorage.setProfileDraft({'weight': 75, 'height': 180});
final draft = LocalStorage.getProfileDraft();

// Дневной дневник питания
await LocalStorage.setDailyData('2026-04-17', {'totalCalories': 1500, ...});
final today = LocalStorage.getDailyData('2026-04-17');

// Логи веса
await LocalStorage.setWeightLogs([{'date': '2026-04-17', 'weight': 74.5}]);
final logs = LocalStorage.getWeightLogs();

// Premium / trial
await LocalStorage.setTrialStartDate(DateTime.now());
final trialStart = LocalStorage.getTrialStartDate();
```

Список всех методов — в `lib/core/storage/local_storage.dart`.

---

## 8. HTTP к бэкенду

```dart
import '../../../core/services/api_client.dart';

// GET
final data = await ApiClient.getJson('/user/profile');

// POST
final resp = await ApiClient.postJson('/food/log', {
  'name': 'Сырники',
  'calories': 174,
  'portion': 100,
});

// ApiClient автоматически добавляет JWT из LocalStorage
```

Базовый URL — в `lib/core/config/app_config.dart`. Для production его правит бэкенд-разраб (на `https://api.kalorii.app/api`).

---

## 9. Фото еды

Используй `NetworkFoodImage` — он сам подберёт фото по названию через loremflickr, с эмодзи-фоллбэком пока грузится / если не загрузилось:

```dart
import '../../../core/widgets/network_food_image.dart';

NetworkFoodImage(
  name: 'Сырники',                    // обязательно, русское название
  category: 'dairy',                  // опционально, для градиента
  emoji: '🧀',                        // опционально, переопределить эмодзи
  size: 80,
  borderRadius: 14,
  overrideUrl: recipe['image'],       // опционально, свой URL
)
```

100+ русских блюд замаплены на английские keywords для поиска (сырники → syrniki, борщ → borscht и т.д.). Если блюда нет в маппинге — fallback на `food` keyword + эмодзи.

---

## 10. Соглашения по коду

- **Русский UI** — все строки на русском, без локализации (пока). Если понадобится, добавь `intl` + arb-файлы.
- **Комментарии** — на русском ok, если код встанет в контекст российского рынка.
- **Файлы** — `snake_case.dart`. Классы — `PascalCase`. Переменные — `camelCase`.
- **Приватные члены** — с подчёркиванием: `_controller`, `_buildHeader()`.
- **const где можно** — для оптимизации.
- **ListView.builder вместо ListView с children** если элементов >10.
- **SafeArea** — для экранов с edge-to-edge контентом.
- **Без `print()`** в проде — используй `if (kDebugMode) print(...)`.
- **Material 3** — все виджеты из новых API.

---

## 11. Что уже готово

- ✅ Онбординг (4 экрана)
- ✅ Аутентификация (email/пароль + гостевой режим)
- ✅ Главный экран с прогрессом калорий, БЖУ, воды
- ✅ AI-сканер еды (Groq/OpenRouter/Gemini, определяет массу порции)
- ✅ Сканер этикеток
- ✅ Голосовой ввод (ru-RU)
- ✅ Текстовый ввод вручную + AI-анализ КБЖУ
- ✅ Поиск продуктов в базе 500+ блюд
- ✅ Редактор порции (пересчёт КБЖУ в реальном времени)
- ✅ Дневник питания с редактированием/удалением
- ✅ Аналитика с графиками (fl_chart)
- ✅ Графики веса с 7-дневным скользящим средним + BMI
- ✅ Цели (Mifflin-St Jeor + Katch-McArdle)
- ✅ Трекер воды (круговой прогресс, быстрые кнопки)
- ✅ Мониторинг сна
- ✅ Планы питания (5 типов, регенерация)
- ✅ Рецепты с фото
- ✅ AI-нутрициолог (чат через бэкенд)
- ✅ Напоминания о приёмах пищи
- ✅ 20 обучающих статей
- ✅ Профиль + настройки
- ✅ Paywall с 30-дневным trial
- ✅ YooKassa recurring (Android/Web)
- ⚠ StoreKit IAP (iOS) — код есть, надо настроить в App Store Connect
- ✅ Фото еды через loremflickr + emoji fallback
- ✅ Web билд (работает на localhost:8080)

---

## 12. TODO / Possible improvements

Приоритизировано по важности:

### Критично перед релизом
- [ ] **Удаление аккаунта** в Настройках (App Store требует!). Эндпоинт `DELETE /user/account` уже есть.
- [ ] **Privacy Policy экран** в Настройках (или ссылка на внешний URL).
- [ ] **Terms of Service** — ссылка.
- [ ] **Экран "О приложении"** с версией и контактами.

### Полировка UX
- [ ] Анимации переходов между экранами (Hero-виджеты для фото еды)
- [ ] Pull-to-refresh на главном и в дневнике
- [ ] Skeleton-лоадеры вместо `CircularProgressIndicator`
- [ ] Empty states с иллюстрациями (когда дневник пуст, нет записей веса и т.д.)
- [ ] Улучшенный dark mode (сейчас работает, но не везде идеально)
- [ ] Haptic feedback на важных действиях (добавление еды, достижение цели)

### Новые фичи
- [ ] Интеграция с Apple Health / Google Fit (чтение веса, шагов)
- [ ] Widgets для iOS (круговой прогресс калорий на home screen)
- [ ] Shortcut actions (Siri / Google Assistant): "Сколько калорий я съел сегодня?"
- [ ] Совместные рационы (семейный аккаунт)
- [ ] Трекер шагов и тренировок
- [ ] Импорт/экспорт данных (JSON/CSV)
- [ ] Социальные фичи: челленджи, друзья, лидерборд
- [ ] Сканер штрихкодов продуктов

### Технический долг
- [ ] Добавить unit-тесты для провайдеров (`test/` пустой)
- [ ] Виджет-тесты для ключевых экранов
- [ ] E2E тесты через `integration_test`
- [ ] Локализация через `intl` (сейчас хардкод на русском)
- [ ] Code coverage >70%
- [ ] `dart analyze` должен быть 0 warnings

---

## 13. Как разрабатывать быстро

### 13.1. Работай в Chrome — самый быстрый loop

```bash
flutter run -d chrome
# Меняешь код → жмёшь r (hot reload) → через 500мс видишь изменение
```

Для iOS-специфичных фич переключайся на симулятор.

### 13.2. Claude Preview (если установлен)

В `.claude/launch.json` уже настроен `kalorii-web`. В Claude Code:

```
/preview start kalorii-web
```

Получишь preview-сервер на :8080 + инспектор элементов.

### 13.3. DevTools

```bash
flutter run -d chrome --web-port=5000
# Открой https://devtools.flutter.dev → укажи ws://localhost:5000
```

Даёт: widget inspector, performance profiler, memory monitor, network.

### 13.4. Горячий ре-билд для релиза

```bash
flutter build web --release --no-tree-shake-icons --no-wasm-dry-run \
  --output ~/kalorii_web
```

⚠ Если путь к проекту содержит кириллицу (`колории`), **ОБЯЗАТЕЛЬНО** указывай `--output` с ASCII-путём. Иначе шейдер-компилятор падает.

---

## 14. Работа с Git

Принятый стиль коммитов (Conventional Commits):

```bash
feat: добавлен экран статей
fix: сканер теперь определяет массу порции
docs: обновлён HANDOFF.md
refactor: вынес NetworkFoodImage в core/widgets
style: форматирование в paywall_screen.dart
test: тесты для nutrition_provider
chore: обновлены зависимости
```

Ветки:

```bash
git checkout -b feature/weight-chart
# работа
git add -A
git commit -m "feat: добавил график веса с 7-дневной скользящей"
git push origin feature/weight-chart
# создай PR в main
```

---

## 15. Куда смотреть при проблемах

| Проблема | Решение |
|---|---|
| "Unable to load asset" | Проверь что файл в `pubspec.yaml` в `assets:` |
| "Target of URI doesn't exist" | `flutter pub get` |
| "No such pod" на iOS | `cd ios && pod install --repo-update` |
| Шейдер падает на web-билде | Пересобери с `--output` в ASCII-путь |
| Hot reload не работает | `R` (полный рестарт). Если и это не помогло — `q` и перезапусти. |
| Riverpod "provider was disposed" | Проверь что `ProviderScope` в `main.dart` оборачивает `runApp`. |
| Navigation "Could not find a generator" | Маршрут не зарегистрирован в `router.dart`. |
| Web: CORS ошибка на API | Бэкенд должен иметь `CORS_ORIGINS=http://localhost:*` в .env |

---

## 16. Контакты и помощь

- Первый разработчик (Windows): <email> — может подсказать по архитектуре
- Backend / DevOps: см. [DEPLOY.md](DEPLOY.md)
- iOS/TestFlight: см. [TESTFLIGHT.md](TESTFLIGHT.md)
- Apple Developer: у владельца

---

## 17. Полезные ссылки

- Flutter docs: https://docs.flutter.dev
- Riverpod: https://riverpod.dev
- Go Router: https://pub.dev/packages/go_router
- fl_chart examples: https://github.com/imaNNeo/fl_chart/tree/main/example
- Material 3 Design: https://m3.material.io
- Unsplash (для скриншотов App Store): https://unsplash.com

Удачи 🚀
