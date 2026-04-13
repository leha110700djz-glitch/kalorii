# Команды для второго разработчика (Mac → TestFlight)

Краткий пошаговый гайд: от `git clone` до билда в TestFlight.

## 0. Что уже готово

- Приложение работает end-to-end: главный экран, AI-сканер еды, сканер этикеток, голосовой ввод, текстовый ввод, дневник, план питания, рецепты, AI-нутрициолог, графики веса, BMI, трекер воды, сон, напоминания, статьи, paywall с ЮMoney, 30 дней trial.
- Web-версия собрана в `C:/Users/A/Desktop/kalorii_web` (или запускается `flutter run -d chrome`).
- iOS настроен: Bundle ID `com.kalorii.kalorii`, все privacy usage descriptions в Info.plist.
- Git репо с одним коммитом, готово к push.

## 1. Получить код

```bash
# Вариант А — скопировать папку на флешку/через облако
# Вариант Б — запушить в GitHub и клонировать
cd ~/work
git clone https://github.com/YOUR_USER/kalorii.git
cd kalorii
```

Если у первого разраба нет GitHub, просто скопируй папку `колории` на Mac в `~/work/kalorii`.

## 2. Установить окружение (один раз)

```bash
# Flutter
brew install --cask flutter
flutter doctor          # все галочки должны быть зелёные

# Xcode — из App Store, потом:
xcode-select --install
sudo xcodebuild -license accept

# CocoaPods
sudo gem install cocoapods
# или: brew install cocoapods

# Python (для бэкенда, опционально)
brew install python@3.11
```

## 3. Подготовить проект

```bash
cd ~/work/kalorii
flutter pub get

cd ios
pod install --repo-update
cd ..
```

## 4. Получить API ключ для AI-сканера (бесплатно, работает из РФ)

Рекомендуемые провайдеры, доступные из РФ без VPN:

### Вариант А: OpenRouter (рекомендуется)
1. https://openrouter.ai/keys
2. Sign in (Google/GitHub) → **Create Key** → скопируй (начинается с `sk-or-v1-...`)
3. В приложении: **Профиль → Настройки → AI-сканер → OpenRouter** → вставить ключ
4. Модель по умолчанию: `google/gemini-2.0-flash-exp:free` (бесплатно)

### Вариант Б: Groq (самый быстрый)
1. https://console.groq.com/keys
2. Sign in → **Create API Key** → скопируй (начинается с `gsk_...`)
3. В приложении: **Профиль → Настройки → AI-сканер → Groq** → вставить ключ
4. Модель: Llama 4 Scout (бесплатно, очень быстро)

### Вариант В: Gemini напрямую (нужен VPN для РФ)
1. https://aistudio.google.com/apikey
2. **Create API key** → скопируй (`AIzaSy...`)
3. В приложении: **Профиль → Настройки → AI-сканер → Gemini** → вставить ключ

Без ключа сканер будет пустой, но все остальные функции работают.

## 5. Запустить на симуляторе

```bash
# iPhone симулятор
open -a Simulator
flutter run -d iphone

# Или на реальном устройстве:
flutter devices
flutter run -d <id-устройства>
```

Горячая перезагрузка: `r` (hot reload), `R` (full restart), `q` (quit).

## 6. Настроить signing для TestFlight

```bash
open ios/Runner.xcworkspace
```

В Xcode:
1. **Runner** (левая панель) → **TARGETS → Runner**
2. **Signing & Capabilities**:
   - **Team**: выбрать свой Apple Developer аккаунт
   - **Bundle Identifier**: `com.kalorii.kalorii` (или смени если занят)
   - **Automatically manage signing**: ✓
3. **+ Capability**: добавить **Push Notifications** и **In-App Purchase**

## 7. В App Store Connect (первый раз)

https://appstoreconnect.apple.com/apps → **+ → New App**

- Platform: iOS
- Name: `Колории`
- Language: Russian
- Bundle ID: `com.kalorii.kalorii`
- SKU: `kalorii-ios-2026`

Потом: **Features → In-App Purchases**:
- `kalorii_monthly` — Auto-Renewable Subscription, 449 ₽, trial 1 месяц
- `kalorii_yearly` — Auto-Renewable Subscription, 1 990 ₽, trial 1 месяц

Подробности — в [TESTFLIGHT.md](TESTFLIGHT.md).

## 8. Собрать и залить в TestFlight

```bash
# Собрать IPA
flutter clean
flutter pub get
cd ios && pod install && cd ..
flutter build ipa --release

# Или одной командой через скрипт:
chmod +x scripts/*.sh
./scripts/deploy_ios.sh
```

Если `flutter build ipa` ругается на signing — через Xcode:

```bash
open ios/Runner.xcworkspace
```

1. Product → **Archive** (destination: Any iOS Device arm64)
2. Ждать 5–15 минут
3. Откроется Organizer → выбрать архив → **Distribute App → App Store Connect → Upload**
4. Ждать обработки в TestFlight (10–30 минут)
5. На вкладке TestFlight добавить тестеров (Internal до 100 без ревью Apple)

## 9. Обновления (каждый раз)

```bash
# Увеличить build number в pubspec.yaml: 1.0.0+1 → 1.0.0+2
vim pubspec.yaml

# Собрать и залить
./scripts/deploy_ios.sh
```

## 10. Бэкенд (опционально для разработки)

```bash
cd api
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
# отредактировать .env: YUKASSA_SHOP_ID, YUKASSA_SECRET_KEY, GEMINI_API_KEY
uvicorn index:app --port 5000 --reload
```

В `lib/core/config/app_config.dart` прописан URL бэкенда. Для симулятора подойдёт `http://localhost:5000/api`. Для реального iPhone — IP компа в локалке.

## Полезное

| Задача | Команда |
|---|---|
| Запуск на web | `flutter run -d chrome` |
| Запуск на iOS симуляторе | `flutter run -d iphone` |
| Запуск на Android | `flutter run -d android` |
| Сборка APK | `flutter build apk --release` |
| Сборка IPA | `flutter build ipa --release` |
| Очистка | `flutter clean && flutter pub get` |
| Проверка env | `flutter doctor -v` |
| Обновить поды | `cd ios && pod install --repo-update && cd ..` |
| Git status | `git status` |
| Новая ветка | `git checkout -b feature/xxx` |
| Коммит | `git add -A && git commit -m "feat: ..."` |
| Push | `git push origin feature/xxx` |

## Архитектура — быстрая справка

```
Flutter (lib/)
  ├── app/              — MaterialApp, роутер
  ├── core/             — storage (Hive), services (API client, Vision), theme
  └── features/
       ├── auth/        — login, onboarding, registration
       ├── food/        — scanner, add-food, text-food, edit-entry
       ├── home/        — главный экран с калориями и быстрыми действиями
       ├── diary/       — история питания
       ├── analytics/   — графики
       ├── progress/    — вес, BMI, тренды
       ├── goals/       — цели, Mifflin/Katch-McArdle
       ├── water/       — трекер воды
       ├── sleep/       — сон
       ├── meal_plan/   — 5 типов планов
       ├── recipes/     — рецепты
       ├── nutritionist/— AI чат
       ├── reminders/   — напоминания
       ├── articles/    — статьи
       ├── profile/     — профиль, настройки (+ Gemini API key)
       └── subscription/— paywall, trial, YooKassa recurring

Backend (api/)
  ├── index.py          — FastAPI entry
  ├── routes/           — auth, food, water, analytics, subscription,
  │                       ai_chat, recognize_food, label_scan, apple_receipt
  ├── services/         — yookassa_client, vision_recognizer,
  │                       food_matcher, (опц.) yolo/clip
  └── models.py, db.py, schemas.py
```

## Поддержка

- Первый разработчик (Windows) — контакт
- Второй разработчик (Mac) — ты
- Apple Developer аккаунт — у владельца приложения
