# 📱 Быстрая сборка APK для NutriScan Pro

## Для разработчика - моментальная инструкция

### ✅ Предварительные требования
- Flutter SDK 3.8.0+
- Android Studio / VS Code
- JDK 17+
- Android SDK (API 21+)

**⚠️ Важно:** Проект использует **core library desugaring** (уже настроено в `android/app/build.gradle.kts`)

### 🚀 Быстрая сборка (5 минут)

#### 1. Склонируйте проект

⚠️ **ВАЖНО:** Клонируйте в путь БЕЗ кириллицы! См. `CRITICAL_PATH_ISSUE.md`

```bash
cd C:\Projects
git clone https://github.com/gahshsfshsh/NutriScanPro.git
cd NutriScanPro
```

#### 2. Установите зависимости
```bash
flutter pub get
```

#### 3. Соберите APK
```bash
# Debug версия (для тестирования)
flutter build apk --debug

# Release версия (для продакшена)
flutter build apk --release

# Если нужно собрать для конкретной архитектуры
flutter build apk --release --target-platform android-arm64
```

#### 4. Найдите готовый APK
После сборки APK будет находиться в:
```
build/app/outputs/flutter-apk/app-release.apk
```

### 📦 Сборка разных версий

#### Debug APK (для разработки)
```bash
flutter build apk --debug
# Файл: build/app/outputs/flutter-apk/app-debug.apk
```

#### Release APK (оптимизированный)
```bash
flutter build apk --release
# Файл: build/app/outputs/flutter-apk/app-release.apk
```

#### Split APK (по архитектурам, меньший размер)
```bash
flutter build apk --release --split-per-abi
# Файлы:
# - build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk
# - build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
# - build/app/outputs/flutter-apk/app-x86_64-release.apk
```

### 🔧 Возможные проблемы и решения

#### Проблема: "SDK not found"
```bash
# Установите Flutter SDK
# https://docs.flutter.dev/get-started/install
flutter doctor
```

#### Проблема: "Gradle build failed"
```bash
# Очистите кеш и пересоберите
flutter clean
flutter pub get
flutter build apk --release
```

#### Проблема: "License not accepted"
```bash
# Примите лицензии Android SDK
flutter doctor --android-licenses
```

### 📲 Установка на устройство

#### Через adb
```bash
# Подключите телефон по USB (включите отладку по USB)
adb install build/app/outputs/flutter-apk/app-release.apk
```

#### Напрямую
Просто отправьте файл `app-release.apk` на телефон и откройте его для установки **системным установщиком пакетов**.

> Важно: **SAI (Split APK Installer) не нужен** для обычного `app-release.apk`.
> SAI нужен только если вы собираете **split APK** (`--split-per-abi`) или архивы `.apks/.xapk`.

#### Если на Infinix / XOS SAI падает с ошибкой `DISPLAY_NAME column is null`
Это **не проблема APK**. Это баг/ограничение источника файла (проводник/мессенджер/облако), который отдаёт `content://...` без имени файла (`DISPLAY_NAME`).

Что сделать (самые надёжные варианты):

- **Вариант A (рекомендуется)**: установите **НЕ через SAI**
  - Скопируйте APK в **`Download/`** (Загрузки)
  - Откройте его через **встроенное “Файлы”** или **Files by Google**
  - Разрешите “Установка неизвестных приложений” для вашего проводника (если спросит)

- **Вариант B (если у вас split APK и нужен SAI)**:
  - Положите APK/файлы в **`Download/`**
  - В SAI выбирайте файл **через файловый пикер**, а не через “Поделиться” из мессенджера/облака
  - Если используете `--split-per-abi`, ставьте **только APK под вашу архитектуру** (обычно `arm64-v8a`)

### 🎯 Быстрый чеклист

- [ ] `git clone` проекта
- [ ] `flutter pub get` - установка зависимостей
- [ ] `flutter build apk --release` - сборка APK
- [ ] Найти APK в `build/app/outputs/flutter-apk/`
- [ ] Установить на устройство

### ⚡ Одной командой
```bash
flutter clean && flutter pub get && flutter build apk --release && echo "✅ APK готов: build/app/outputs/flutter-apk/app-release.apk"
```

### 📊 Информация о проекте

- **Название**: NutriScan Pro
- **Версия**: 1.0.0+1
- **Min SDK**: API 21 (Android 5.0)
- **Target SDK**: API 34 (Android 14)
- **Особенности**: 
  - Сканирование продуктов с помощью камеры
  - AI-нутрициолог
  - Трекинг калорий, воды, сна
  - Подписки (YooKassa)
  - Firebase интеграция

### 🔐 Подписание APK (для продакшена)

Для публикации в Google Play нужен подписанный APK:

1. Создайте keystore (если нет):
```bash
keytool -genkey -v -keystore nutriscan-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias nutriscan
```

2. Создайте файл `android/key.properties`:
```properties
storePassword=<password>
keyPassword=<password>
keyAlias=nutriscan
storeFile=../nutriscan-key.jks
```

3. Соберите подписанный APK:
```bash
flutter build apk --release
```

### 🚀 Деплой

#### TestFlight (iOS) - см. TESTFLIGHT_GUIDE.md
#### Google Play (Android):
```bash
# Соберите AAB (Android App Bundle) для Play Store
flutter build appbundle --release

# Файл будет в:
# build/app/outputs/bundle/release/app-release.aab
```

### 📞 Поддержка

Если возникли проблемы:
1. Проверьте `flutter doctor`
2. Очистите проект: `flutter clean`
3. Обновите зависимости: `flutter pub get`
4. Пересоберите: `flutter build apk --release`

---

**Готово! 🎉** APK собран и готов к установке.



