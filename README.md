# Колории — Счётчик калорий для РФ

Flutter приложение для подсчёта калорий и КБЖУ с AI-распознаванием еды, голосовым вводом, сканированием этикеток, напоминаниями и автоматической подпиской через ЮMoney (YooKassa).

## Стек

- **Frontend**: Flutter 3.8+ (iOS / Android / Web), Riverpod, Go Router
- **Backend**: FastAPI + SQLAlchemy + SQLite (или Postgres)
- **AI**: GigaChat (Sber), OpenAI, Gemini, Claude
- **ML**: YOLOv8 (food_yolov8.pt, 22 МБ — хранится отдельно)
- **Платежи**: YooKassa (ЮMoney) recurring
- **Аналитика**: Firebase Analytics + Crashlytics

## Фичи

- Сканер еды (AI backend), сканер этикеток, голосовой ввод (ru-RU)
- Текстовый ввод вручную + AI-анализ КБЖУ
- Редактирование записей, дневник, 500+ продуктов
- Трекер воды с круговым прогрессом и напоминаниями
- Мониторинг сна, графики веса, BMI, Mifflin-St Jeor / Katch-McArdle
- Напоминания о приёмах пищи
- 5 типов планов питания с регенерацией, рецепты
- AI-нутрициолог (4 провайдера)
- 20 обучающих статей
- 30 дней бесплатно → автоподписка ЮMoney
- Firebase Analytics + Crashlytics

## Документация

- [MAC_SETUP.md](MAC_SETUP.md) — установка на Mac для iOS
- [TESTFLIGHT.md](TESTFLIGHT.md) — заливка в TestFlight
- [DEPLOY_BACKEND.md](DEPLOY_BACKEND.md) — деплой бэкенда
- [BUILD_APK.md](BUILD_APK.md) — Android APK

## Быстрый старт

```bash
flutter pub get
flutter run -d chrome         # web
flutter run -d iphone         # iOS (Mac)
flutter run -d android        # Android

# Backend
cd api && pip install -r requirements.txt && uvicorn index:app --port 5000 --reload
```

## Env (api/.env)

```
YUKASSA_SHOP_ID=xxxxxx
YUKASSA_SECRET_KEY=live_xxxxxxxxxxxxxx
GIGACHAT_API_KEY=base64
OPENAI_API_KEY=sk-...
GEMINI_API_KEY=...
ANTHROPIC_API_KEY=...
DATABASE_URL=sqlite+aiosqlite:///./kalorii.db
SECRET_KEY=random_secret_for_jwt
```

## Бизнес-модель

- 30 дней бесплатно для всех новых
- Затем: Месячный 449 ₽ / Годовой 1 990 ₽ (-63%)
- Автосписание через YooKassa `save_payment_method`
- iOS: StoreKit IAP (требование App Store)
- Отмена в любой момент в настройках

## Bundle ID / App Store

- iOS Bundle ID: `com.kalorii.kalorii`
- Android Application ID: `com.kalorii.kalorii`
- App Store имя: `Колории — Счётчик калорий`
- Категория: Health & Fitness
