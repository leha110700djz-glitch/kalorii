# Деплой Колории для второго разработчика

Полная инструкция: от "получил код" до "приложение в App Store + бэкенд на проде".

---

## Архитектура

```
┌─────────────┐    HTTPS    ┌─────────────────────────┐
│  iPhone/Web │ ──────────> │  api.kalorii.app        │
│  Flutter    │             │  (gunicorn + nginx)     │
└─────────────┘             │                         │
                            │  ┌──────┐  ┌────────┐   │
                            │  │ PG   │  │ Redis  │   │
                            │  └──────┘  └────────┘   │
                            └──────────┬──────────────┘
                                       │
                          ┌────────────┴────────────┐
                          │  Groq / Gemini / YooKassa │
                          │  (внешние сервисы)       │
                          └─────────────────────────┘
```

---

## Часть 1: Сервер для бэкенда (чтобы сканер работал у всех)

### 1.1. Арендовать VPS

Рекомендую (2 ГБ RAM минимум):
- **Timeweb Cloud** (РФ): от 250₽/мес — https://timeweb.cloud
- **Selectel** (РФ): от 300₽/мес — https://selectel.ru
- **Hetzner CX21** (EU): €4.5/мес — https://www.hetzner.com/cloud
- **DigitalOcean** (US/EU): $6/мес — https://www.digitalocean.com

Выбери Ubuntu 22.04 LTS.

### 1.2. Купить домен

- **REG.RU** — ~200₽/год для `.ru` домена
- **Namecheap** — $8-12/год для `.app` или `.com`

Направь A-запись `api.kalorii.app` на IP сервера.

### 1.3. Получить API ключи (5 минут, бесплатно)

**Groq** (для сканера, работает из РФ):
1. https://console.groq.com/keys → Sign in через Google
2. **Create API Key** → скопируй `gsk_...`

**YooKassa** (для подписки):
1. https://yookassa.ru → зарегистрируй магазин (Самозанятый/ИП/ООО)
2. Настройки → API ключи → скопируй Shop ID и Secret Key

### 1.4. Установить на сервере

```bash
# Зайти по SSH
ssh root@<IP-сервера>

# Обновить систему
apt update && apt upgrade -y
apt install -y docker.io docker-compose-v2 git nginx certbot python3-certbot-nginx

# Клонировать репо
cd /opt
git clone <url-репозитория> kalorii
cd kalorii

# Создать .env (НЕ в git!)
cp .env.production.example .env
nano .env
```

Заполнить в `.env`:
```
DB_PASSWORD=случайная_строка_32_символа
SECRET_KEY=$(python3 -c "import secrets; print(secrets.token_urlsafe(64))")
YUKASSA_SHOP_ID=твой_shop_id
YUKASSA_SECRET_KEY=live_твой_ключ
GROQ_API_KEY=gsk_твой_ключ_groq
CORS_ORIGINS=https://kalorii.app,capacitor://localhost
```

### 1.5. Запустить

```bash
docker compose -f docker-compose.prod.yml up -d
docker compose -f docker-compose.prod.yml logs -f web   # проверить что поднялось
```

### 1.6. SSL сертификат

```bash
certbot --nginx -d api.kalorii.app
# Ответь y на все вопросы, введи email
```

Проверка: `curl https://api.kalorii.app/api/health` → должен вернуть `{"status":"ok"}`

### 1.7. Прописать URL в клиенте

В `lib/core/config/app_config.dart` заменить `apiBaseUrl` на `https://api.kalorii.app/api`

---

## Часть 2: iOS приложение в App Store

### 2.1. Получить код и окружение

```bash
# На Mac
cd ~/work
git clone <url-репозитория> kalorii
cd kalorii

# Установить Flutter
brew install --cask flutter
flutter doctor   # все галочки должны быть зелёные

# Xcode из App Store
xcode-select --install
sudo xcodebuild -license accept

# CocoaPods
sudo gem install cocoapods

# Зависимости проекта
flutter pub get
cd ios && pod install --repo-update && cd ..
```

### 2.2. Настроить подпись

```bash
open ios/Runner.xcworkspace
```

В Xcode:
1. **Runner → TARGETS: Runner → Signing & Capabilities**
2. **Team** — выбрать свой Apple Developer аккаунт ($99/год)
3. **Bundle Identifier**: `com.kalorii.kalorii` (или смени если занят)
4. **+ Capability**: Push Notifications, In-App Purchase

### 2.3. Создать приложение в App Store Connect

https://appstoreconnect.apple.com/apps → **+ → New App**

- Platform: iOS
- Name: `Колории`
- Primary Language: Russian
- Bundle ID: `com.kalorii.kalorii`
- SKU: `kalorii-ios-2026`

### 2.4. Создать IAP продукты

App Store Connect → **Features → In-App Purchases → +**

**Monthly:**
- Type: Auto-Renewable Subscription
- Reference Name: `Kalorii Monthly`
- Product ID: `kalorii_monthly`
- Duration: 1 Month
- Price: 449 ₽
- Free Trial: 1 Month
- Russian localization: "Месячная подписка"

**Yearly:**
- Same but 1 Year, 1 990 ₽
- Product ID: `kalorii_yearly`

### 2.5. Запустить на симуляторе

```bash
open -a Simulator
flutter run -d iphone
```

### 2.6. Собрать для TestFlight

```bash
flutter clean
flutter pub get
cd ios && pod install && cd ..
flutter build ipa --release
```

Потом через Xcode:
1. `open ios/Runner.xcworkspace`
2. **Product → Archive** (destination: Any iOS Device arm64)
3. В Organizer: **Distribute App → App Store Connect → Upload**
4. Ждать обработки в TestFlight (~20 минут)
5. TestFlight → Internal Testing → добавить тестеров

### 2.7. Метаданные для App Store

- **Скриншоты 6.7" (1290×2796)** и **6.5" (1242×2688)** — минимум 3 шт
- **Description**: (см. TESTFLIGHT.md)
- **Keywords**: калории,кбжу,похудение,диета,питание,трекер,нутрициолог
- **Privacy Policy URL**: создай страницу (обязательно)
- **Support URL**: создай страницу
- **App Review Information**: demo-аккаунт, заметка о YooKassa/StoreKit

### 2.8. Submit for Review

App Store tab → **+ Version → 1.0.0** → выбрать build → **Submit for Review**

Ревью 1-7 дней. После одобрения — **Release**.

---

## Часть 3: Android (опционально)

```bash
# Сборка APK для тестирования
flutter build apk --release
# Результат: build/app/outputs/flutter-apk/app-release.apk

# Сборка AAB для Google Play
flutter build appbundle --release
# Результат: build/app/outputs/bundle/release/app-release.aab
```

---

## Часть 4: Web (опционально)

```bash
flutter build web --release

# Залить на любой статический хостинг:
# - Cloudflare Pages (бесплатно)
# - Netlify (бесплатно)
# - GitHub Pages (бесплатно)
# - Vercel (бесплатно)

# Пример для Cloudflare Pages:
npx wrangler pages deploy build/web --project-name kalorii
```

---

## Часть 5: Мониторинг и обслуживание

### Логи бэкенда
```bash
ssh root@api.kalorii.app
cd /opt/kalorii
docker compose -f docker-compose.prod.yml logs -f web
```

### Обновление бэкенда
```bash
cd /opt/kalorii
git pull
docker compose -f docker-compose.prod.yml up -d --build
```

### Бэкап БД (ежедневно через cron)
```bash
# Добавить в crontab -e:
0 3 * * * docker compose -f /opt/kalorii/docker-compose.prod.yml exec -T db pg_dump -U kalorii kalorii > /opt/backups/kalorii-$(date +\%F).sql
```

### Firebase Analytics + Crashlytics
1. https://console.firebase.google.com → новый проект "Kalorii"
2. Add iOS app → bundle ID `com.kalorii.kalorii`
3. Скачать `GoogleService-Info.plist` → положить в `ios/Runner/`
4. Add Android app → скачать `google-services.json` → `android/app/`

---

## Часть 6: Обновления приложения

```bash
# 1. Увеличить версию в pubspec.yaml: 1.0.0+1 → 1.0.1+2
# 2. Коммит + push
git add -A
git commit -m "v1.0.1: описание изменений"
git push

# 3. Собрать новый IPA
flutter clean && flutter pub get
cd ios && pod install && cd ..
flutter build ipa --release

# 4. Залить через Xcode Organizer → Upload
# 5. В App Store Connect — создать новую версию → Submit
```

---

## Частые проблемы

### Сканер не работает
Проверь:
1. `curl https://api.kalorii.app/api/recognize-food/health` → должен вернуть JSON
2. `docker compose logs web | grep -i error`
3. `GROQ_API_KEY` в `.env` корректный и не истёк

### IPA не собирается
```bash
cd ios
rm Podfile.lock && rm -rf Pods/
pod install --repo-update
cd ..
flutter clean
flutter build ipa --release
```

### Apple отклонил из-за Guideline 3.1.1
Убедись что для iOS используется **StoreKit** (in_app_purchase), а YooKassa только для Android/Web. Проверь в paywall_screen.dart условие `Platform.isIOS`.

### Большая нагрузка на бэкенд
```bash
# Увеличить workers
# В docker-compose.prod.yml: -w 4 → -w 8
docker compose -f docker-compose.prod.yml up -d --build
```

При >1000 RPS — добавить load balancer (nginx upstream с несколькими контейнерами) и шардировать PostgreSQL.

---

## Контакты

- Owner: <email владельца>
- Первый разраб (Windows): <email>
- Второй разраб (Mac): ты
- Apple Developer аккаунт: у владельца

---

## Checklist перед отправкой в App Store

- [ ] `flutter analyze` без ошибок
- [ ] `flutter test` проходит
- [ ] Сканер работает на симуляторе и реальном устройстве
- [ ] Оплата через StoreKit работает (sandbox тестовая карта)
- [ ] Удаление аккаунта работает (Apple требует!)
- [ ] Privacy Policy и Support URL доступны
- [ ] Скриншоты загружены (минимум 3 на 6.7" и 6.5")
- [ ] App Privacy задекларировано
- [ ] Demo-аккаунт для ревью создан
- [ ] Бэкенд на api.kalorii.app работает с SSL
- [ ] Firebase Crashlytics настроен
- [ ] Версия и build number увеличены
