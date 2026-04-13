#!/bin/bash
# Колории — запуск окружения разработки на Mac
# Поднимает бэкенд и запускает Flutter-приложение на iOS симуляторе

set -e

echo "🚀 Колории Dev (Mac)"
echo "==================="

# Backend
if [ ! -d "api/venv" ]; then
  echo "📦 Создаю Python venv..."
  cd api && python3 -m venv venv && cd ..
fi

echo "📦 Установка Python зависимостей..."
source api/venv/bin/activate
pip install -q -r api/requirements.txt

# Проверить .env
if [ ! -f "api/.env" ]; then
  echo "⚠️  api/.env не найден. Копирую из .env.example..."
  cp api/.env.example api/.env
  echo "✏️  Отредактируйте api/.env и заполните ключи, затем запустите снова."
  exit 1
fi

# Запустить бэкенд в фоне
echo "🔧 Запуск бэкенда на :5000..."
cd api
uvicorn index:app --port 5000 --reload &
BACKEND_PID=$!
cd ..

# Поймать Ctrl+C чтобы убить бэкенд
trap "kill $BACKEND_PID 2>/dev/null; exit" INT TERM

# Flutter
echo "📦 Flutter pub get..."
flutter pub get

# iOS pods
cd ios && pod install && cd ..

# Запустить симулятор
open -a Simulator

echo ""
echo "📱 Запуск на симуляторе iPhone..."
flutter run -d iphone
