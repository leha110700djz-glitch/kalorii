# Установка и запуск на Mac

Инструкция для разработчика, который будет собирать iOS-версию и заливать в TestFlight.

## Требования

- macOS 13+ (Ventura или новее)
- Xcode 15+ (из App Store)
- Apple ID с аккаунтом разработчика (Apple Developer Program — $99/год)
- Node.js 18+ (для некоторых Flutter-инструментов)
- Python 3.10+ (для бэкенда)
- Git

## 1. Установка Flutter

```bash
# Через Homebrew (рекомендуется)
brew install --cask flutter

# Или скачать zip с https://docs.flutter.dev/get-started/install/macos
# и распаковать в ~/development/flutter

# Добавить в PATH (если вручную):
echo 'export PATH="$PATH:$HOME/development/flutter/bin"' >> ~/.zshrc
source ~/.zshrc

# Проверить
flutter --version
flutter doctor
```

`flutter doctor` должен показать зелёные галочки для:
- Flutter (Channel stable)
- Xcode
- Android toolchain (если планируется Android)
- VS Code или Android Studio

## 2. Установка Xcode и инструментов

```bash
# Xcode — из App Store
# После установки — запустить хотя бы один раз чтобы принять лицензию

# Command line tools
xcode-select --install

# CocoaPods
sudo gem install cocoapods
# Или: brew install cocoapods

pod --version   # должен быть 1.14+
```

## 3. Клонировать проект

```bash
mkdir -p ~/work
cd ~/work
git clone <url-репозитория> kalorii
cd kalorii

# Установить зависимости
flutter pub get
```

## 4. Настроить iOS-проект

```bash
cd ios

# Установить CocoaPods зависимости
pod install --repo-update

cd ..
```

Открыть проект в Xcode:

```bash
open ios/Runner.xcworkspace    # ВАЖНО: именно .xcworkspace, не .xcodeproj
```

В Xcode:

1. Выбрать **Runner** в левой панели
2. Target **Runner** → вкладка **Signing & Capabilities**
3. **Team** — выбрать свою команду (нужен Apple Developer аккаунт)
4. **Bundle Identifier**: `com.kalorii.kalorii` (или сменить если занят)
5. **Automatically manage signing** — включить
6. Должна появиться Provisioning Profile зелёная

Capabilities (добавить через "+ Capability"):
- **Push Notifications** (если будут push-уведомления через FCM)
- **In-App Purchase** (для подписки)

## 5. Запуск на симуляторе

```bash
# Посмотреть доступные устройства
flutter devices

# Запуск на iPhone симуляторе
open -a Simulator
flutter run -d iphone

# Или выбрать конкретное
flutter run -d "iPhone 15 Pro"
```

## 6. Запуск на реальном устройстве

1. Подключить iPhone по USB
2. На iPhone: **Настройки → Конфиденциальность → Developer Mode → включить**
3. Доверять компьютеру (при первом подключении)
4. `flutter run -d <device-id>`

## 7. Бэкенд (опционально для разработки UI)

```bash
cd api
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt

# Создать .env файл с ключами (см. README.md)
cp .env.example .env
nano .env

# Запустить
uvicorn index:app --port 5000 --reload
```

В мобильном приложении URL бэкенда прописан в `lib/core/config/app_config.dart`. Для локальной разработки:

- iOS симулятор: `http://localhost:5000/api`
- Реальный iPhone: заменить на IP компа в локалке: `http://192.168.x.x:5000/api`

## 8. Сборка релиза

См. [TESTFLIGHT.md](TESTFLIGHT.md) для пошаговой инструкции заливки в TestFlight.

## Частые проблемы

### `pod install` ругается на версии

```bash
cd ios
rm Podfile.lock
rm -rf Pods/
pod install --repo-update
```

### Xcode: "No provisioning profile"

- Убедиться что выбрана Team в Signing & Capabilities
- Попробовать сменить Bundle ID на уникальный (например `com.yourname.kalorii`)
- Войти в Xcode → Settings → Accounts → добавить Apple ID

### Flutter doctor ругается на CocoaPods

```bash
sudo gem install cocoapods
# Или если ошибка с Ruby:
brew install cocoapods
```

### Симулятор не запускается

```bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
xcrun simctl shutdown all
xcrun simctl erase all
```

### Нет доступа к камере на iOS

Всё уже настроено в `ios/Runner/Info.plist`. Если понадобится менять тексты разрешений:

```xml
<key>NSCameraUsageDescription</key>
<string>Для сканирования продуктов и этикеток</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>Для выбора фото продуктов из галереи</string>
<key>NSMicrophoneUsageDescription</key>
<string>Для голосового ввода продуктов</string>
<key>NSSpeechRecognitionUsageDescription</key>
<string>Для распознавания речи при поиске продуктов</string>
```

## Ветки и рабочий процесс

```bash
git checkout -b feature/моя-фича
# ... изменения ...
git add .
git commit -m "feat: описание"
git push origin feature/моя-фича
# → Pull Request в main
```

Основная ветка: `main`. Dev: `dev`.
