#!/bin/bash
# Колории iOS deploy script (запускать на Mac)
# Собирает release-билд и загружает в App Store Connect (TestFlight)

set -e

echo "🍎 Колории iOS deploy"
echo "====================="

# Проверки
command -v flutter >/dev/null 2>&1 || { echo "❌ Flutter не найден. Установите Flutter."; exit 1; }
command -v pod >/dev/null 2>&1 || { echo "❌ CocoaPods не найден. Установите: sudo gem install cocoapods"; exit 1; }

# Показать текущую версию
CURRENT_VERSION=$(grep "^version:" pubspec.yaml | awk '{print $2}')
echo "📦 Текущая версия: $CURRENT_VERSION"
read -p "Продолжить с этой версией? (y/N) " confirm
if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
  echo "Обновите version в pubspec.yaml и запустите снова"
  exit 0
fi

# Очистка
echo "🧹 Очистка..."
flutter clean

# Зависимости
echo "📦 Установка зависимостей..."
flutter pub get

cd ios
pod install --repo-update
cd ..

# Сборка
echo "🏗️  Сборка IPA..."
flutter build ipa --release

# Проверить результат
IPA_PATH="build/ios/ipa"
if [ -d "$IPA_PATH" ] && [ "$(ls -A $IPA_PATH/*.ipa 2>/dev/null)" ]; then
  IPA_FILE=$(ls $IPA_PATH/*.ipa | head -1)
  echo "✅ IPA собран: $IPA_FILE"
  echo ""
  echo "Размер: $(du -h "$IPA_FILE" | cut -f1)"
  echo ""
  echo "Дальше:"
  echo "  1. Откройте: open ios/Runner.xcworkspace"
  echo "  2. Product → Archive"
  echo "  3. Distribute App → App Store Connect → Upload"
  echo ""
  echo "Или залейте через CLI (если настроен altool):"
  echo "  xcrun altool --upload-app -f \"$IPA_FILE\" -t ios -u EMAIL -p @keychain:AC_PASSWORD"
else
  echo "❌ Сборка IPA не удалась. Соберите через Xcode:"
  echo "  open ios/Runner.xcworkspace"
  exit 1
fi
