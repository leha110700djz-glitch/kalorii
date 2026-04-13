# Заливка Колории в TestFlight

Пошаговая инструкция для выкладки в TestFlight и дальнейшей публикации в App Store.

## Требования

- [MAC_SETUP.md](MAC_SETUP.md) пройден — приложение запускается на симуляторе
- Apple Developer Program ($99/год) — https://developer.apple.com/programs/enroll/
- Доступ к App Store Connect — https://appstoreconnect.apple.com/

## 1. Подготовка приложения в App Store Connect

### 1.1. Создать App ID

1. https://developer.apple.com/account/resources/identifiers/list
2. **+ → App IDs → Continue**
3. **Bundle ID**: `com.kalorii.kalorii` (Explicit)
4. **Description**: `Kalorii Calorie Counter`
5. Включить **Capabilities**:
   - Push Notifications
   - In-App Purchase
6. **Continue → Register**

### 1.2. Создать приложение в App Store Connect

1. https://appstoreconnect.apple.com/apps
2. **+ → New App**
3. **Platforms**: iOS
4. **Name**: `Колории` (видимое имя до 30 символов)
5. **Primary Language**: Russian
6. **Bundle ID**: выбрать `com.kalorii.kalorii`
7. **SKU**: `kalorii-ios-2026` (уникальный внутренний id)
8. **User Access**: Full Access
9. **Create**

### 1.3. Создать In-App Purchase продукты (для подписки)

1. В приложении → **Features → In-App Purchases → +**
2. Type: **Auto-Renewable Subscription**
3. Создать группу подписок: `Kalorii Premium`
4. Продукты:

   **Monthly**
   - Reference Name: `Kalorii Monthly`
   - Product ID: `kalorii_monthly`
   - Subscription Duration: 1 Month
   - Price: 449 ₽ (Tier 45 или ближайший)
   - Free Trial: 1 Month
   - Localization (Russian): "Месячная подписка", описание

   **Yearly**
   - Reference Name: `Kalorii Yearly`
   - Product ID: `kalorii_yearly`
   - Subscription Duration: 1 Year
   - Price: 1 990 ₽
   - Free Trial: 1 Month
   - Localization (Russian): "Годовая подписка", описание

5. Загрузить скриншот оплаты (1024×1024 или 640×920)
6. Review Notes: объяснить бизнес-модель

## 2. Метаданные приложения

### 2.1. App Information

- **Subtitle**: `Счётчик калорий с AI`
- **Primary Category**: Health & Fitness
- **Secondary Category**: Lifestyle (опционально)

### 2.2. Pricing and Availability

- **Price**: Free
- **Availability**: Россия (+ другие СНГ если нужно)

### 2.3. App Privacy (обязательно!)

Нужно задекларировать какие данные собираются:

- **Email Address** — linked to user, для аккаунта
- **Name** — linked, для аккаунта
- **Health & Fitness** (Weight, Diet) — linked, для работы приложения
- **User Content** (Photos) — для сканирования еды, не хранится после анализа
- **Usage Data** (Product Interaction) — Analytics через Firebase
- **Diagnostics** (Crash Data) — Crashlytics

### 2.4. App Review Information

- Sign-in required: Нет (можно без аккаунта)
- Demo account: `demo@kalorii.app` / `Demo12345` (создать заранее на бэкенде)
- Contact info: email + телефон разработчика
- Notes: "Приложение для российского рынка. Оплата через YooKassa (для Android/Web) и StoreKit (iOS)."

### 2.5. Скриншоты (обязательно!)

Нужны для **6.7" iPhone (1290×2796)** и **6.5" iPhone (1242×2688)**, минимум 3 штуки:

1. Главный экран с прогрессом калорий
2. AI-сканер еды
3. Дневник питания
4. План питания
5. Paywall / пробный период

Можно сгенерировать из симулятора:
```bash
# Запустить на симуляторе iPhone 15 Pro Max (6.7")
flutter run -d "iPhone 15 Pro Max"
# В симуляторе: Cmd+S сохраняет скриншот
```

Или воспользоваться сервисом https://app-mockup.com/ / Figma templates.

### 2.6. App Description

```
Колории — это умный счётчик калорий для русского рынка. Считайте КБЖУ легко: AI-распознавание еды по фото, сканер этикеток, голосовой ввод на русском, база 500+ продуктов русской кухни.

Что внутри:
• AI-сканер еды — сфотографируйте и получите калории
• Сканер этикеток продуктов
• Голосовой ввод ("оцени 200г гречки")
• Планы питания под ваши цели: похудение, набор, поддержание
• Рецепты, дневник, графики веса, трекер воды
• AI-нутрициолог отвечает на вопросы о питании
• Напоминания о приёмах пищи и воде
• Мониторинг сна

30 дней бесплатно. Затем подписка: 449 ₽/мес или 1 990 ₽/год.
Отмена в любой момент в настройках.

Поддержка: support@kalorii.app
```

Keywords: `калории,кбжу,похудение,диета,питание,трекер,нутрициолог,бжу,вес,здоровье`

## 3. Сборка iOS-архива

### 3.1. Обновить версию и билд

В `pubspec.yaml`:
```yaml
version: 1.0.0+1     # major.minor.patch+build_number
```

Каждая заливка в TestFlight требует увеличения `build_number` (`+1 → +2 → +3`).

### 3.2. Настроить release signing в Xcode

```bash
cd ~/work/kalorii
open ios/Runner.xcworkspace
```

1. Runner → Signing & Capabilities → **Release** конфигурация
2. Team — выбрать
3. Provisioning Profile — Xcode Managed (Automatic)

### 3.3. Собрать release

```bash
cd ~/work/kalorii
flutter clean
flutter pub get
cd ios && pod install && cd ..

# Собрать архив
flutter build ipa --release
```

Архив появится в `build/ios/archive/Runner.xcarchive` и `build/ios/ipa/`.

Если `flutter build ipa` ругается на signing — собрать через Xcode:

```bash
open ios/Runner.xcworkspace
```

1. Выбрать target **Runner**
2. Выбрать scheme **Runner** (не Debug)
3. Выбрать destination **Any iOS Device (arm64)**
4. **Product → Archive**
5. Ждать (5-15 минут)
6. Откроется **Organizer**

### 3.4. Заливка в App Store Connect

В Organizer:

1. Выбрать свежий архив
2. **Distribute App → App Store Connect → Upload**
3. **Automatically manage signing → Next**
4. Проверить Summary → **Upload**
5. Ждать завершения (5-20 минут)

Если через CLI:
```bash
xcrun altool --upload-app -f build/ios/ipa/Колории.ipa \
  -t ios -u your-apple-id@email.com -p @keychain:AC_PASSWORD
```

## 4. Обработка в TestFlight

1. https://appstoreconnect.apple.com/apps → ваше приложение → **TestFlight**
2. Сборка появится как **Processing** (10-30 минут)
3. После обработки — **Missing Compliance**: кликнуть → "No" (если не используется нестандартная криптография) → Save
4. Билд готов к тестированию

### 4.1. Добавить тестеров

**Internal Testing** (до 100 человек из команды):
1. TestFlight → **Internal Testing → +**
2. Добавить тестеров по Apple ID email
3. Выбрать билд → Save

**External Testing** (до 10 000 человек, требует одобрения Apple):
1. TestFlight → **External Testing → + Create New Group**
2. Добавить тестеров или публичную ссылку
3. Отправить билд на **Beta App Review** (обычно 24ч)

### 4.2. Установка у тестера

1. Скачать **TestFlight** из App Store на iPhone
2. Принять приглашение (email ссылка)
3. Установить Колории
4. Тестировать 90 дней

## 5. Публикация в App Store (после тестов)

1. TestFlight → выбранный билд → **Prepare for Submission**
2. Или: App Store tab → **+ Version → 1.0.0 → Build → выбрать**
3. Заполнить всё что требуется (скриншоты, описание, Privacy)
4. **Submit for Review**
5. Ждать ревью (1-7 дней)
6. При одобрении — **Release** (авто или вручную)

## 6. Важное для Apple Review

### Частые причины отклонения:

- **Guideline 3.1.1** — оплата: iOS должна использовать StoreKit для цифровых подписок (YooKassa запрещён для subscriptions на iOS). **Решение**: для iOS-билда paywall использует StoreKit (in_app_purchase), для Web/Android — YooKassa. Проверьте что условие `Platform.isIOS` корректно.
- **Guideline 5.1.1** — privacy: все privacy descriptions в Info.plist должны быть на понятном языке и объяснять зачем (уже настроено).
- **Guideline 4.0** — минимальная функциональность: убедиться что без аккаунта приложение всё равно работает (гостевой режим уже есть).
- **Health permissions**: если заявлены HealthKit capabilities, описать `NSHealthShareUsageDescription` / `NSHealthUpdateUsageDescription`.

### Demo-аккаунт для ревью

Создать на бэкенде:
```bash
# На сервере
python -c "
from models import User
from db import SessionLocal
from auth import hash_password
db = SessionLocal()
u = User(email='demo@kalorii.app', name='Demo', hashed_password=hash_password('Demo12345'))
db.add(u); db.commit()
"
```

И укажите в App Store Connect → App Review Information.

## 7. Обновление после запуска

```bash
# 1. Увеличить версию в pubspec.yaml: 1.0.0+1 → 1.0.1+2
# 2. Собрать
flutter clean && flutter pub get
cd ios && pod install && cd ..
flutter build ipa --release

# 3. Залить через Xcode Organizer или altool

# 4. В App Store Connect — создать новую версию → Submit
```

## Полезные ссылки

- [Flutter iOS deployment](https://docs.flutter.dev/deployment/ios)
- [App Store Connect Help](https://developer.apple.com/help/app-store-connect/)
- [TestFlight documentation](https://developer.apple.com/testflight/)
- [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
