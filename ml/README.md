## ML (обучение распознавания по фото)

Цель: **обучать модель только на готовых, размеченных и preprocessed датасетах** (YOLO/COCO/CSV), затем деплоить веса в backend.

### Как это работает в приложении

- Backend в первую очередь использует **YOLOv8 веса** `api/models/food_yolov8.pt`.
- Если весов нет — временно падает на CLIP (для разработки). В проде можно отключить CLIP и требовать только YOLO.

### Куда положить веса

- `api/models/food_yolov8.pt`

Путь можно переопределить переменной окружения:
- `YOLO_FOOD_WEIGHTS=api/models/food_yolov8.pt`

### Обучение YOLOv8 (Ultralytics)

1) Установите зависимости backend (`api/requirements.txt`) в отдельное окружение.

2) Подготовьте датасет в формате YOLO:

- `dataset.yaml`
- `images/train`, `images/val`
- `labels/train`, `labels/val`

3) Запуск обучения:

```bash
python -m ultralytics train model=yolov8n.pt data=dataset.yaml imgsz=640 epochs=50 batch=16 device=0
```

4) Скопируйте лучший вес:

`runs/detect/train/weights/best.pt` → `api/models/food_yolov8.pt`

### Рекомендуемые датасеты (готовые, plug-and-play)

Используйте те, что вы перечислили (MM-Food-100K, FPB, GGCD, AlfaFood и т.д.).  
Для РФ/СНГ обычно лучше всего работает комбинация **GGCD + AlfaFood** + дообучение на вашем фидбэке.

### Подробная инструкция (РФ/СНГ)

См. `ml/TRAINING_GUIDE_RU.md` — там:
- конвертация COCO→YOLO (скрипт `ml/coco_to_yolo.py`)
- требования к именам классов под вашу `api/food_database.py`
- команды обучения и деплой весов в `api/models/food_yolov8.pt`


