"""
YOLOv8 food recognition (detection) + optional portion/calorie estimation hooks.

This is designed to be trained ONLY on prepared, labeled datasets (YOLO/COCO exported),
then deployed by dropping weights into the repo root as:
  food_yolov8.pt

Inference returns top predictions for the image + (optional) bounding boxes.
"""

from __future__ import annotations

import os
from dataclasses import dataclass
from functools import lru_cache
from pathlib import Path
from typing import List, Optional, Tuple

from PIL import Image, ImageOps

try:
    from ultralytics import YOLO
except Exception:  # pragma: no cover
    YOLO = None  # type: ignore


_DEFAULT_RELATIVE_WEIGHTS = "food_yolov8.pt"
_LEGACY_RELATIVE_WEIGHTS = "api/models/food_yolov8.pt"  # legacy docs path (conflicts with api/models.py in this repo)


def resolve_yolo_weights_path() -> str:
    """
    Resolve YOLO weights path in a way that works in local dev, Docker, and "drop file in repo root".

    Priority:
      1) YOLO_FOOD_WEIGHTS env var (absolute or relative)
      2) food_yolov8.pt (repo root)
      3) legacy paths (if present in some deployments)
    """

    env = os.getenv("YOLO_FOOD_WEIGHTS")
    candidates: List[Path] = []

    here = Path(__file__).resolve()
    # .../api/services/yolo_food_recognizer.py -> repo root is 3 parents up
    repo_root = here.parents[3] if len(here.parents) >= 4 else Path.cwd()

    if env:
        p = Path(env)
        candidates.append(p if p.is_absolute() else (repo_root / p))

    candidates.extend(
        [
            repo_root / _DEFAULT_RELATIVE_WEIGHTS,
            repo_root / _LEGACY_RELATIVE_WEIGHTS,
            repo_root / "api" / "models" / "best.pt",
            repo_root / "api" / "models" / "last.pt",
        ]
    )

    for p in candidates:
        try:
            if p.exists():
                return str(p)
        except Exception:
            continue

    # Fall back to the default (even if missing) to preserve error message elsewhere.
    return str(repo_root / _DEFAULT_RELATIVE_WEIGHTS)


DEFAULT_WEIGHTS_PATH = resolve_yolo_weights_path()


@dataclass(frozen=True)
class Detection:
    class_name: str
    confidence: float  # 0..100
    bbox_xyxy: Optional[Tuple[float, float, float, float]] = None


def _prepare_image(image: Image.Image) -> Image.Image:
    # Fix rotation from EXIF and convert to RGB
    image = ImageOps.exif_transpose(image)
    return image.convert("RGB")


class YoloFoodRecognizer:
    def __init__(self, weights_path: str = DEFAULT_WEIGHTS_PATH):
        if YOLO is None:
            raise RuntimeError("ultralytics is not installed. Install ultralytics.")
        if not os.path.exists(weights_path):
            raise FileNotFoundError(
                f"YOLO weights not found: {weights_path}. "
                f"Set YOLO_FOOD_WEIGHTS or place weights in repo root as food_yolov8.pt"
            )

        self.weights_path = weights_path
        self.model = YOLO(weights_path)

    def predict(self, image: Image.Image, top_k: int = 3) -> List[Detection]:
        if top_k <= 0:
            return []

        image = _prepare_image(image)
        results = self.model.predict(source=image, verbose=False)
        if not results:
            return []

        r0 = results[0]
        if r0.boxes is None or len(r0.boxes) == 0:
            return []

        names = getattr(r0, "names", None) or getattr(self.model, "names", {})

        detections: List[Detection] = []
        for b in r0.boxes:
            cls_id = int(b.cls.item()) if hasattr(b, "cls") else -1
            conf = float(b.conf.item()) if hasattr(b, "conf") else 0.0
            xyxy = None
            if hasattr(b, "xyxy") and b.xyxy is not None and len(b.xyxy) > 0:
                x1, y1, x2, y2 = [float(v) for v in b.xyxy[0].tolist()]
                xyxy = (x1, y1, x2, y2)

            class_name = str(names.get(cls_id, f"class_{cls_id}"))
            detections.append(
                Detection(
                    class_name=class_name,
                    confidence=round(conf * 100.0, 2),
                    bbox_xyxy=xyxy,
                )
            )

        detections.sort(key=lambda d: d.confidence, reverse=True)
        return detections[: min(top_k, len(detections))]


def yolo_weights_available(path: str = DEFAULT_WEIGHTS_PATH) -> bool:
    try:
        return os.path.exists(path)
    except Exception:
        return False


@lru_cache(maxsize=1)
def get_yolo_recognizer() -> YoloFoodRecognizer:
    # Resolve lazily to support "drop file and restart backend" workflows
    return YoloFoodRecognizer(resolve_yolo_weights_path())


