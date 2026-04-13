# 🚀 Инструкция по развертыванию бэкенда

## Текущий статус
❌ **Бэкенд не развернут** - API недоступен на `188.68.223.230:1000`

## Быстрое развертывание

### Вариант 1: Автоматический деплой (рекомендуется)

**Windows (PowerShell):**
```powershell
.\deploy.ps1 188.68.223.230 root
```

**Linux/Mac:**
```bash
chmod +x deploy.sh
./deploy.sh 188.68.223.230
```

### Вариант 2: Ручное развертывание

#### Шаг 1: Подключение к серверу
```bash
ssh root@188.68.223.230
```

#### Шаг 2: Проверка/установка Docker
```bash
# Проверить Docker
docker --version
docker-compose --version

# Если не установлен:
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh
apt install docker-compose -y
```

#### Шаг 3: Создание директории проекта
```bash
mkdir -p /opt/nutriscan-pro
cd /opt/nutriscan-pro
```

#### Шаг 4: Загрузка файлов проекта

**С локальной машины (Windows PowerShell):**
```powershell
# Используя WSL или Git Bash
wsl rsync -avz --exclude 'node_modules' --exclude '__pycache__' --exclude '.git' --exclude 'build' --exclude '.dart_tool' --exclude '*.db' ./ root@188.68.223.230:/opt/nutriscan-pro/
```

**Или через SCP:**
```powershell
scp -r api docker-compose.yml Dockerfile nginx.conf landing root@188.68.223.230:/opt/nutriscan-pro/
```

#### Шаг 5: Настройка переменных окружения
```bash
# На сервере
cd /opt/nutriscan-pro
cp .env.example .env
nano .env
```

Заполните следующие переменные:
```env
POSTGRES_PASSWORD=ваш_надежный_пароль_минимум_16_символов
JWT_SECRET=ваш_секретный_ключ_минимум_32_символа_для_jwt
YUKASSA_SHOP_ID=ваш_shop_id_если_используете
YUKASSA_SECRET_KEY=ваш_секретный_ключ_если_используете
```

#### Шаг 6: Запуск приложения
```bash
cd /opt/nutriscan-pro

# Остановить старые контейнеры (если есть)
docker-compose down

# Собрать и запустить
docker-compose build --no-cache
docker-compose up -d

# Проверить статус
docker-compose ps

# Просмотреть логи
docker-compose logs -f api
```

#### Шаг 7: Инициализация базы данных
```bash
docker-compose exec api python -c "from api.db import init_db; init_db()"
```

## Проверка работы

После развертывания проверьте доступность:

```bash
# Health check
curl http://188.68.223.230:1000/api/health

# API root
curl http://188.68.223.230:1000/api

# API документация
# Откройте в браузере: http://188.68.223.230:1000/api/docs
```

**Ожидаемый ответ от `/api/health`:**
```json
{"status": "ok"}
```

## Структура сервисов

После развертывания должны быть запущены следующие контейнеры:

1. **postgres** - База данных PostgreSQL
2. **api** - FastAPI приложение (порт 8000 внутри Docker)
3. **nginx** - Веб-сервер и прокси (порт 1000 снаружи)

## Полезные команды

### Просмотр логов
```bash
# Все сервисы
docker-compose logs -f

# Только API
docker-compose logs -f api

# Последние 100 строк API
docker-compose logs --tail=100 api
```

### Перезапуск сервисов
```bash
# Перезапуск API
docker-compose restart api

# Перезапуск всех
docker-compose restart
```

### Остановка
```bash
# Остановка без удаления данных
docker-compose down

# Остановка с удалением volumes (ОСТОРОЖНО - удалит БД!)
docker-compose down -v
```

### Обновление приложения
```bash
cd /opt/nutriscan-pro
git pull  # если используете git
docker-compose down
docker-compose build --no-cache
docker-compose up -d
docker-compose exec api python -c "from api.db import init_db; init_db()"
```

## Troubleshooting

### Порт 1000 занят
```bash
# Проверить, что использует порт
netstat -tulpn | grep 1000

# Изменить порт в docker-compose.yml
# Измените строку: "1000:80" на "1001:80" (или другой свободный порт)
```

### API не отвечает
```bash
# Проверить логи
docker-compose logs api

# Проверить статус контейнеров
docker-compose ps

# Проверить переменные окружения
docker-compose exec api env | grep POSTGRES
```

### База данных не подключается
```bash
# Проверить статус PostgreSQL
docker-compose ps postgres

# Проверить логи PostgreSQL
docker-compose logs postgres

# Проверить подключение изнутри контейнера API
docker-compose exec api python -c "from api.db import DATABASE_URL; print(DATABASE_URL)"
```

### Ошибки при сборке
```bash
# Очистить кэш Docker
docker system prune -a

# Пересобрать без кэша
docker-compose build --no-cache
```

## Мониторинг

```bash
# Использование ресурсов
docker stats

# Дисковое пространство
df -h
docker system df
```

## Безопасность

### Настройка Firewall
```bash
apt install ufw -y
ufw allow 22/tcp    # SSH
ufw allow 1000/tcp  # Приложение
ufw enable
```

---

**После успешного развертывания бэкенд будет доступен по адресу:**
- 🌐 **API**: http://188.68.223.230:1000/api
- 📚 **API Docs**: http://188.68.223.230:1000/api/docs
- 🏠 **Landing**: http://188.68.223.230:1000


