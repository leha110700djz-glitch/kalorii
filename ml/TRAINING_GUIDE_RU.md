## Дообучение распознавания еды (YOLOv8) — РФ/СНГ фокус

Цель: получить `api/models/food_yolov8.pt`, чтобы backend **детектировал блюда/продукты стабильно** (сыр/огурец/и т.д.), без рандома.

### 1) Принцип (как сейчас работает NutriScanPro)

- Backend сначала пытается YOLO (`api/models/food_yolov8.pt`)
- Если веса отсутствуют — падает на CLIP (временная заглушка для dev)
- Лимиты сканов считаются на сервере (free/premium)

### 2) Какие датасеты брать (готовые)

Рекомендованный стек под РФ/СНГ:
- **GGCD** (COCO) + **AlfaFood** (YOLO) — основа
- Дополнительно: **FPB** (вес/порции) для улучшения оценки калорий

### 2.1) Автогенерация списка классов (максимум под РФ рынок)

В проект добавлен генератор `names.txt` прямо из вашей базы `api/food_database.py` (там ~500 позиций):

```bash
python ml/generate_rf_names.py --out ml/rf_names_ru.txt
```

Если хочешь “латиницей” (иногда удобнее для датасетов/инструментов):

```bash
python ml/generate_rf_names.py --out ml/rf_names_slug.txt --slug
```

### 3) Самая важная часть: классы (names) должны совпасть с вашей базой

В `api/food_database.py` у вас список продуктов/блюд, по нему делается матчинг нутриентов.

**Правило**: имена классов YOLO должны быть такими, чтобы их можно было однозначно сопоставить в `FOODS`:
- либо одинаковые названия (`borsch`, `plov`, `syrniki`)
- либо через словарь синонимов (можно расширять)

Минимальный подход (быстрый):
- делаете `names.txt` (1 строка = 1 класс)
- конвертируете датасеты в YOLO с этими names
- обучаете YOLOv8 на объединённом датасете

### 4) Конвертация COCO → YOLO (для GGCD / FooDD)

В проект добавлен конвертер:

```bash
python ml/coco_to_yolo.py --coco path/to/annotations.json --images path/to/images --out data_yolo --names names.txt --copy-images
```

### 4.1) Сборка единого датасета (GGCD + AlfaFood) одной командой

В проект добавлен сборщик merged YOLO датасета:

```bash
python ml/build_rf_dataset.py ^
  --alfa-images D:/datasets/alfafood/images ^
  --alfa-labels D:/datasets/alfafood/labels ^
  --ggcd-images D:/datasets/ggcd/images ^
  --ggcd-labels D:/datasets/ggcd/labels ^
  --names ml/rf_names_ru.txt ^
  --out datasets/rf_yolo
```

На выходе будет:
- `datasets/rf_yolo/dataset.yaml`
- `datasets/rf_yolo/images/train|val`
- `datasets/rf_yolo/labels/train|val`

Дальше делаете структуру:

```
data_yolo/
  images/
  labels/
```

И готовите `dataset.yaml`:

```yaml
path: data_yolo
train: images
val: images   # для простоты, лучше выделить val отдельно
names:
  0: borsch
  1: syrniki
  2: pilaf
  ...
```

### 5) Обучение (Ultralytics)

Базовая команда:

```bash
python -m ultralytics train model=yolov8n.pt data=dataset.yaml imgsz=640 epochs=80 batch=16 device=0
```

Рекомендуемый “топ” пресет под качество (если GPU позволяет):

```bash
python -m ultralytics train model=yolov8s.pt data=datasets/rf_yolo/dataset.yaml imgsz=768 epochs=120 batch=16 device=0
```

Рекомендации для качества:
- `model=yolov8s.pt` вместо `yolov8n.pt` (лучше качество, тяжелее)
- `epochs=100-150` если датасет большой
- `imgsz=640` (можно 768/960 если хватает GPU)

### 6) Деплой весов в NutriScanPro

Скопируйте:

`runs/detect/train/weights/best.pt` → `NutriScanPro/api/models/food_yolov8.pt`

И перезапустите backend.

### 7) Быстрый чек качества (на ваших фото)

---

## Colab “MAX качество” (AlfaFood + GGCD + FPB) — готовый пайплайн

Ты сейчас накатил только AlfaFood — это хорошо для РФ‑блюд, но мало для “всего подряд” из камеры. Максимум качества обычно получается так:

1) **GGCD** даёт широкий базис (241 класс, много условий съёмки)  
2) **AlfaFood** добивает РФ/СНГ блюда  
3) **FPB** (если подключать) помогает “видеть порцию/подачу” и косвенно улучшает стабильность

Ниже — рецепт, который можно **копировать в Google Colab** (с сохранением всего в Google Drive, чтобы не терялось после рестарта).

### 1) Colab: подготовка окружения

```bash
!nvidia-smi
!pip -q install -U ultralytics datasets huggingface_hub kaggle pillow
```

Подключи Google Drive:

```python
from google.colab import drive
drive.mount('/content/drive')
```

Папки:

```bash
!mkdir -p /content/drive/MyDrive/nutriscan_datasets
!mkdir -p /content/drive/MyDrive/nutriscan_runs
```

### 2) Скопируй `ml/` из проекта в Colab

Самый простой вариант — zip проекта и распаковать:

```bash
# загрузить NutriScanPro.zip через Colab UI, затем:
!unzip -q NutriScanPro.zip -d /content/NutriScanPro
%cd /content/NutriScanPro
```

### 3) Сгенерируй `names.txt` из вашей базы еды

```bash
!python ml/generate_rf_names.py --out ml/rf_names_ru.txt
```

### 4) Скачивание GGCD (Hugging Face) и конвертация COCO→YOLO

GGCD на HF обычно хранится в формате датасета; если у тебя уже скачан zip/папка — пропусти download и подставь пути.

```python
from datasets import load_dataset

# Вариант: скачать “как есть” в cache HF (может занять время/место)
ds = load_dataset("issai/Global_Gastronomic_Culinary_Dataset", split="train")
print(ds)
```

Практичнее (и стабильнее) — взять **zip GGCD** (если у тебя есть ссылка/файл) и распаковать в Drive, чтобы были `images/` и `annotations.json`, а затем конвертировать:

```bash
# пример структуры после распаковки:
# /content/drive/MyDrive/nutriscan_datasets/ggcd/images
# /content/drive/MyDrive/nutriscan_datasets/ggcd/annotations.json

!python ml/coco_to_yolo.py \
  --coco /content/drive/MyDrive/nutriscan_datasets/ggcd/annotations.json \
  --images /content/drive/MyDrive/nutriscan_datasets/ggcd/images \
  --out /content/drive/MyDrive/nutriscan_datasets/ggcd_yolo \
  --names ml/rf_names_ru.txt \
  --copy-images
```

### 5) AlfaFood (YOLO) + Merge (GGCD YOLO + AlfaFood YOLO)

Если AlfaFood уже есть, просто укажи пути:

```bash
!python ml/build_rf_dataset.py \
  --alfa-images /content/drive/MyDrive/nutriscan_datasets/alfafood/images \
  --alfa-labels /content/drive/MyDrive/nutriscan_datasets/alfafood/labels \
  --ggcd-images /content/drive/MyDrive/nutriscan_datasets/ggcd_yolo/images \
  --ggcd-labels /content/drive/MyDrive/nutriscan_datasets/ggcd_yolo/labels \
  --names ml/rf_names_ru.txt \
  --out /content/drive/MyDrive/nutriscan_datasets/rf_yolo
```

Проверка:

```bash
!cat /content/drive/MyDrive/nutriscan_datasets/rf_yolo/dataset.yaml
!ls -lah /content/drive/MyDrive/nutriscan_datasets/rf_yolo/images/train | head
!ls -lah /content/drive/MyDrive/nutriscan_datasets/rf_yolo/labels/train | head
```

### 6) Train YOLOv8 (рекомендую стартовать с `yolov8s`)

```bash
!python -m ultralytics train \
  model=yolov8s.pt \
  data=/content/drive/MyDrive/nutriscan_datasets/rf_yolo/dataset.yaml \
  imgsz=768 epochs=120 batch=16 device=0 \
  project=/content/drive/MyDrive/nutriscan_runs name=rf_yolo_yolov8s
```

Если GPU слабый — снизь:
- `imgsz=640`
- `batch=8`
- `model=yolov8n.pt`

### 7) Выгрузка весов в NutriScanPro

После обучения:

```bash
!ls -lah /content/drive/MyDrive/nutriscan_runs/rf_yolo_yolov8s/weights/
```

Скачай:
- `best.pt`

И положи в проект:
- `NutriScanPro/api/models/food_yolov8.pt`

### 8) Что даёт максимум качества “в камере”

- **yolov8s или yolov8m** (n часто слабоват)
- **GGCD + AlfaFood** (must-have)
- **Active learning**: собирать ошибки из реального приложения (плохой свет, упаковка, рука/вилка)
- **Hard negatives** (пустая тарелка/стол/упаковка без еды) — резко снижает ложные срабатывания

Сделайте 20–50 фото:
- сыр (пачка/ломтик/тертый)
- огурец (солёный/свежий)
- гречка/рис/плов
- борщ/супы
- котлеты/курица

И гоняйте через `/api/recognize-food` — смотрите top-1 и confidence.

### 7.1) Как реально поднять качество “чтобы определял корректно всё” (практика)

YOLO не станет “универсальным” без вашего доменного датасета. Самый быстрый рабочий путь:

- **Соберите свой мини-датасет (500–2000 фото)**: снимайте на те же телефоны, что у пользователей (кухня/кафе, разные тарелки, освещение, ракурсы).
- **Active learning цикл**:
  - прогоняете текущие `best.pt` по вашим фото,
  - сохраняете ошибки (неправильный класс, пропуски, путает похожие: огурец/кабачок, рис/гречка),
  - размечаете ТОЛЬКО ошибки и добавляете в train,
  - дообучаете ещё 20–40 эпох.
- **Баланс классов**: если “борщ” 2000 bbox, а “сырники” 80 bbox — модель будет “видеть борщ везде”. Доведите редкие классы хотя бы до 300–500 bbox (а лучше 1000).
- **Hard negatives**: добавьте фото “не еды” и сложных фонов (стол, упаковки, меню) и помечайте фон как background (без bbox). Это сильно уменьшает ложные срабатывания.
- **Валидация**: делайте отдельный `val` (и лучше `test`) по другим людям/местам/телефонам, иначе метрика будет “обманывать”.
- **Имена классов**: если в YOLO остаются `class_XX`, backend будет чаще включать CLIP‑fallback. Цель — уйти от `class_XX` к вашим нормальным названиям из `rf_names_ru.txt`.

Полезная диагностика:
- `GET /api/recognize-food/health` — проверяет, что веса YOLO реально доступны.
- `POST /api/recognize-food` — теперь в ответе есть `engine` и по каждому предсказанию `ai_engine / yolo_label / used_clip_fallback`, чтобы видеть где модель “плывёт”.

### 8) Что я не могу сделать автоматически здесь

Из-за объёма датасетов (гигабайты) и необходимости GPU:
- скачать GGCD/AlfaFood/FPB
- реально обучить модель

Но всё остальное в проекте готово: тренинг-скрипты, пайплайн inference, место для весов, серверные лимиты, paywall.

---

## Colab (без Pro) — что скачивать и как (только готовые размеченные датасеты)

### Что скачивать “по максимуму под РФ/СНГ”, но реально потянет Free Colab

- **1) AlfaFood (YOLO, ~2GB)** — лучший старт: русские блюда, готовые txt labels.
- **2) GGCD (COCO, ~15GB)** — основной прирост качества по СНГ/центральноазиатским блюдам (плов/манты/шашлык/и т.д.).
- **3) FPB (YOLO, ~5GB)** — если хочешь улучшить оценку порций/калорий (у них есть вес/grams).

Что НЕ рекомендую как “первый шаг” в free Colab:
- **MM-Food-100K**: форматы parquet + экспорт в YOLO потребуют доп. конвертации и времени (не 1‑клик).
- **Food-101**: это больше про classification (без bbox), не основной для YOLO‑детекции.
- **FooDD**: ок как добавка, но требует регистрации и даёт меньше охват классов.

### Базовый шаблон Colab (ячейки)

#### 0) Включить GPU
Runtime → Change runtime type → **GPU**

#### 1) Установка пакетов

```bash
pip -q install ultralytics==8.* pillow numpy opencv-python-headless huggingface_hub datasets
```

#### 2) Google Drive (рекомендуется, чтобы не потерять загрузки при разрыве сессии)

```python
from google.colab import drive
drive.mount('/content/drive')
```

Дальше работаем в папке Drive:

```bash
mkdir -p /content/drive/MyDrive/nutriscan_datasets
cd /content/drive/MyDrive/nutriscan_datasets
```

### Скачивание с Hugging Face (GGCD / FPB / AlfaFood если берёшь оттуда)

Самый стабильный способ — `snapshot_download`:

```python
from huggingface_hub import snapshot_download

# GGCD
snapshot_download(
  repo_id="issai/Global_Gastronomic_Culinary_Dataset",
  repo_type="dataset",
  local_dir="/content/drive/MyDrive/nutriscan_datasets/ggcd",
  local_dir_use_symlinks=False,
)

# FPB
snapshot_download(
  repo_id="issai/Food_Portion_Benchmark",
  repo_type="dataset",
  local_dir="/content/drive/MyDrive/nutriscan_datasets/fpb",
  local_dir_use_symlinks=False,
)

# AlfaFood (если берёшь из HF, иначе лучше Kaggle ZIP)
snapshot_download(
  repo_id="mllab/alfafood",
  repo_type="dataset",
  local_dir="/content/drive/MyDrive/nutriscan_datasets/alfafood",
  local_dir_use_symlinks=False,
)
```

Если HuggingFace попросит токен (иногда): создай access token и добавь в Colab secret `HF_TOKEN`, затем:

```python
import os
os.environ["HF_TOKEN"] = "PASTE_TOKEN"
```

### Скачивание с Kaggle (AlfaFood / Food-101 / Calories CSV)

1) В Kaggle → Account → **Create New API Token** → получишь `kaggle.json`
2) Загрузить `kaggle.json` в Colab (Files → Upload)

```bash
pip -q install kaggle
mkdir -p ~/.kaggle
cp kaggle.json ~/.kaggle/kaggle.json
chmod 600 ~/.kaggle/kaggle.json
```

Дальше скачивание (пример):

```bash
mkdir -p /content/drive/MyDrive/nutriscan_datasets/kaggle
cd /content/drive/MyDrive/nutriscan_datasets/kaggle

# AlfaFood (Kaggle)
kaggle datasets download -d mfclabber/alfafood -p ./alfafood --unzip
```

### Дальше: сборка под наш пайплайн NutriScanPro

1) Скопируй папку `ml/` из NutriScanPro в Colab (или запушь repo / загрузка zip).
2) Сгенерируй список классов под РФ:

```bash
python ml/generate_rf_names.py --out ml/rf_names_ru.txt
```

3) Если GGCD в COCO — конвертируй в YOLO (пути подставь по факту):

```bash
python ml/coco_to_yolo.py --coco /content/drive/MyDrive/nutriscan_datasets/ggcd/annotations.json --images /content/drive/MyDrive/nutriscan_datasets/ggcd/images --out /content/drive/MyDrive/nutriscan_datasets/ggcd_yolo --names ml/rf_names_ru.txt --copy-images
```

4) Собери merged датасет (GGCD YOLO + AlfaFood YOLO):

```bash
python ml/build_rf_dataset.py \
  --alfa-images /content/drive/MyDrive/nutriscan_datasets/alfafood/images \
  --alfa-labels /content/drive/MyDrive/nutriscan_datasets/alfafood/labels \
  --ggcd-images /content/drive/MyDrive/nutriscan_datasets/ggcd_yolo/images \
  --ggcd-labels /content/drive/MyDrive/nutriscan_datasets/ggcd_yolo/labels \
  --names ml/rf_names_ru.txt \
  --out datasets/rf_yolo
```

5) Train (начни с `yolov8n` если free GPU слабый, потом `yolov8s`):

```bash
python -m ultralytics train model=yolov8n.pt data=datasets/rf_yolo/dataset.yaml imgsz=640 epochs=80 batch=16 device=0
```

6) Скачать веса и раскатить:
- `runs/detect/train/weights/best.pt` → `NutriScanPro/api/models/food_yolov8.pt`
- перезапусти backend


## 7) Как прокачать распознавание через камеру (pipeline в приложении)

Ниже — конкретные изменения, которые дают прирост качества **в реальной камере** (дом/кафе/плохой свет), а не только “на красивых картинках”.

### 7.1 Захват кадра

- **Размер**: 1024px по большей стороне (выше — сильнее лаги, прирост небольшой)
- **JPEG quality**: 80–90
- **Ориентация**: всегда исправляй EXIF rotate
- **Кроп**:
  - если есть YOLO bbox → сначала **детект**, затем **crop bbox** и уже crop отдавай в CLIP/матчинг
  - если bbox нет → center‑crop 0.85 (убирает края/стол/руки)

### 7.2 Предобработка под “плохой свет”

- CLAHE по яркости (Y в YCrCb) — помогает на тёмных кадрах
- лёгкий denoise (median/bilateral) — без “замыливания”
- если много тёплого света (кафе) — добавь коррекцию баланса белого

### 7.3 Датасет под реальные кадры (самое важное)

- **Собирай hard cases**: размытие, рука/вилка, тени, отражения, частичная еда, упаковка, “смешанное блюдо”
- **Hard negatives** (обязательно): пустая тарелка, стол, салфетки, упаковка без еды, меню, холодильник
- **Баланс классов**:
  - 20–30 ключевых классов доведи до 500–2000 примеров на класс
  - редкие классы лучше объединять в “прочее”, чем держать сотни классов без данных
- **Иерархия**: лучше 30–80 сильных классов (включая РФ/СНГ), чем 241 слабый класс

### 7.4 Обучение YOLO (детект)

- стартуй с `yolov8s` (если GPU позволяет), `yolov8n` часто слабоват на камере
- базовые параметры:
  - `imgsz=640` (или 768)
  - `epochs=80..150`
  - `cos_lr=True`
  - усили аугментации по свету (HSV/brightness)
- **names.txt критичен**:
  - если YOLO возвращает `class_XX`, дальнейшее сопоставление к базе еды хуже
  - генерируй names из базы (`ml/generate_rf_names.py`) и используй при тренировке

### 7.5 CLIP fallback (как делать правильно)

- CLIP включай только когда:
  - YOLO label “генерик” (`class_XX`) или нет матча в базе
- ограничивай кандидаты: сравнение только с top‑N (200–500) продуктов/блюд из базы
- вводи порог: если уверенность CLIP низкая → не подменяй YOLO

### 7.6 7‑дневный план улучшения качества

1) Собрать 500–1500 фото с телефона (дом/кафе), разметить 10–15 классов  
2) Добавить 200–300 hard negatives  
3) Train YOLOv8s ~50 эпох, проверить на реальных фото  
4) Добить дисбаланс (ещё 500–1000 фото именно слабых классов)  
5) Train 100 эпох, усилить аугментации света  
6) Active learning: собрать 200–500 ошибок модели и добавить в train  
7) Финальный train + выкатить `best.pt` в backend  




