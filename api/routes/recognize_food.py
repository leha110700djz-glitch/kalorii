"""
Legacy-compatible AI food recognition endpoint used by the Flutter app.

Endpoint: POST /api/recognize-food
Request (JSON):
  - image: base64 string (preferred by current Flutter client)
  - image_base64: base64 string (alternate)
  - max_results: int (optional)

Response (JSON):
  { "predictions": [ ... ] }
Where each prediction includes macros and confidence in 0..100.
"""

from __future__ import annotations

import base64
from typing import Any, Dict, List, Optional

from fastapi import APIRouter, HTTPException, Request, Depends
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from pydantic import BaseModel, Field
from PIL import Image
from io import BytesIO

try:
    from services.clip_food_recognizer import get_recognizer
    _CLIP_AVAILABLE = True
except Exception:
    _CLIP_AVAILABLE = False
    def get_recognizer():  # type: ignore
        return None

try:
    from services.yolo_food_recognizer import get_yolo_recognizer, yolo_weights_available, resolve_yolo_weights_path
    _YOLO_AVAILABLE = True
except Exception:
    _YOLO_AVAILABLE = False
    def get_yolo_recognizer():  # type: ignore
        return None
    def yolo_weights_available(path=None):  # type: ignore
        return False
    def resolve_yolo_weights_path():  # type: ignore
        return None

from services.food_matcher import match_food
from services.vision_recognizer import recognize_food_via_vision, vision_available
from db import get_db
from auth import get_optional_user
from services.subscription_state import is_subscription_active, normalize_subscription_state
from models import Subscription

router = APIRouter()


@router.get("/recognize-food/health")
async def recognize_food_health():
    """
    Lightweight diagnostics endpoint.
    Does NOT load ML models (safe to call in production monitoring).
    """
    weights_path = resolve_yolo_weights_path()

    # Check CLIP deps presence without forcing model download/load
    try:
        from services import clip_food_recognizer as clip_mod  # local import

        clip_deps_ok = (
            getattr(clip_mod, "torch", None) is not None
            and getattr(clip_mod, "CLIPModel", None) is not None
            and getattr(clip_mod, "CLIPProcessor", None) is not None
        )
    except Exception:
        clip_deps_ok = False

    return {
        "yolo_weights_path": weights_path,
        "yolo_weights_available": bool(yolo_weights_available(weights_path)),
        "clip_deps_installed": bool(clip_deps_ok),
    }


class RecognizeFoodRequest(BaseModel):
    # Flutter currently sends `image`, keep it as an alias.
    image_base64: str = Field(..., alias="image")
    max_results: int = 3

    class Config:
        populate_by_name = True


class RecognizeFoodPrediction(BaseModel):
    food_name: str
    confidence: float  # 0..100
    calories: float
    proteins: float
    fats: float
    carbs: float
    portion: int
    emoji: str = "🍽️"
    category: str = "other"
    # Diagnostics (safe to ignore by clients)
    ai_engine: str = "unknown"  # yolo | clip | yolo+clip
    yolo_label: Optional[str] = None
    used_clip_fallback: bool = False


class RecognizeFoodResponse(BaseModel):
    predictions: List[RecognizeFoodPrediction]
    # Diagnostics (safe to ignore by clients)
    engine: str = "unknown"
    yolo_weights_path: Optional[str] = None
    yolo_weights_available: bool = False


def _decode_image(b64: str) -> Image.Image:
    try:
        raw = base64.b64decode(b64, validate=False)
        return Image.open(BytesIO(raw))
    except Exception:
        raise HTTPException(status_code=400, detail="Invalid image base64")


def _crop_xyxy(image: Image.Image, bbox_xyxy: tuple[float, float, float, float]) -> Image.Image:
    """Crop bbox from image with bounds checking. Falls back to full image if crop is invalid."""
    try:
        w, h = image.size
        x1, y1, x2, y2 = bbox_xyxy
        x1 = max(0, min(int(x1), w - 1))
        y1 = max(0, min(int(y1), h - 1))
        x2 = max(1, min(int(x2), w))
        y2 = max(1, min(int(y2), h))
        if x2 <= x1 or y2 <= y1:
            return image
        # avoid tiny crops that confuse CLIP
        if (x2 - x1) < 24 or (y2 - y1) < 24:
            return image
        return image.crop((x1, y1, x2, y2))
    except Exception:
        return image


@router.post("/recognize-food", response_model=RecognizeFoodResponse)
async def recognize_food_legacy(
    payload: Dict[str, Any],
    request: Request,
    db: AsyncSession = Depends(get_db),
):
    """
    Public endpoint (no auth) for image recognition.
    NOTE: Monetization/scan limits should be enforced once mobile auth is wired to backend.
    """
    image_b64: Optional[str] = payload.get("image") or payload.get("image_base64")
    if not image_b64 or not isinstance(image_b64, str):
        raise HTTPException(status_code=422, detail="Missing field: image (base64)")

    max_results = payload.get("max_results", 3)
    try:
        max_results = int(max_results)
    except Exception:
        max_results = 3
    max_results = max(1, min(max_results, 10))

    image = _decode_image(image_b64)

    # Monetization: enforce scan limits for logged-in users (YooKassa premium => unlimited).
    user = await get_optional_user(request, db)
    if user is not None:
        result = await db.execute(select(Subscription).where(Subscription.user_id == user.id))
        sub = result.scalar_one_or_none()
        if sub is None:
            sub = Subscription(user_id=user.id)
            db.add(sub)
            await db.commit()
            await db.refresh(sub)

        if normalize_subscription_state(sub):
            await db.commit()
            await db.refresh(sub)

        if not is_subscription_active(sub):
            if sub.photo_scans_used >= sub.photo_scans_limit:
                raise HTTPException(status_code=402, detail="No scans remaining")
            sub.photo_scans_used += 1
            db.add(sub)
            await db.commit()

    out: List[RecognizeFoodPrediction] = []
    weights_path = resolve_yolo_weights_path()

    # Priority 1: Vision API (Gemini/OpenAI) — works without any ML deps.
    # This is the default for production deployments.
    if vision_available():
        try:
            vision_preds = await recognize_food_via_vision(image_b64)
            if vision_preds:
                for p in vision_preds[:max_results]:
                    out.append(
                        RecognizeFoodPrediction(
                            food_name=p["food_name"],
                            confidence=float(p["confidence"]),
                            calories=float(p["calories"]),
                            proteins=float(p["proteins"]),
                            fats=float(p["fats"]),
                            carbs=float(p["carbs"]),
                            portion=int(p["portion"]),
                            emoji=p.get("emoji", "🍽️"),
                            category=p.get("category", "other"),
                            ai_engine="vision",
                            yolo_label=None,
                            used_clip_fallback=False,
                        )
                    )
                return RecognizeFoodResponse(
                    predictions=out,
                    engine="vision",
                    yolo_weights_path=weights_path,
                    yolo_weights_available=bool(yolo_weights_available(weights_path)),
                )
        except Exception:
            # fall through to YOLO/CLIP
            pass

    # Priority 2: YOLO weights trained on prepared labeled datasets (YOLO/COCO exports).
    if _YOLO_AVAILABLE and yolo_weights_available():
        yolo = get_yolo_recognizer()
        detections = yolo.predict(image=image, top_k=max_results)
        clip = get_recognizer()

        for d in detections:
            name = d.class_name
            match = match_food(name)
            used_clip = False

            # If YOLO label is generic (class_XX) or didn't match our DB, use CLIP on the detected crop
            # to recover a real food name from our curated food database.
            if match is None or str(name).startswith("class_"):
                crop = image
                if d.bbox_xyxy is not None:
                    crop = _crop_xyxy(image, d.bbox_xyxy)
                clip_preds = clip.predict(image=crop, top_k=1)
                if clip_preds:
                    used_clip = True
                    clip_food = clip_preds[0].food
                    clip_name = str(clip_food.get("name", "Неизвестно"))
                    match = match_food(clip_name) or dict(clip_food)
                    # Blend confidences (both are 0..100)
                    try:
                        d_conf = float(d.confidence)
                        c_conf = float(clip_preds[0].confidence)
                        blended = round(d_conf * 0.6 + c_conf * 0.4, 2)
                    except Exception:
                        blended = float(d.confidence)
                else:
                    match = {"name": name, "calories": 150, "proteins": 10, "fats": 8, "carbs": 15, "portion": 100}
                    blended = float(d.confidence)
            else:
                blended = float(d.confidence)

            out.append(
                RecognizeFoodPrediction(
                    food_name=str(match.get("name", name)),
                    confidence=blended,
                    calories=float(match.get("calories", 0)),
                    proteins=float(match.get("proteins", 0)),
                    fats=float(match.get("fats", 0)),
                    carbs=float(match.get("carbs", 0)),
                    portion=int(match.get("portion", 100)),
                    emoji=str(match.get("emoji", "🍽️")),
                    category=str(match.get("category", "other")),
                    ai_engine="yolo+clip" if used_clip else "yolo",
                    yolo_label=str(name),
                    used_clip_fallback=bool(used_clip),
                )
            )
    else:
        # Fallback: CLIP similarity against our DB (still deterministic, but not dataset-trained).
        recognizer = get_recognizer()
        preds = recognizer.predict(image=image, top_k=max_results)
        for p in preds:
            food = match_food(str(p.food.get("name", ""))) or p.food
            out.append(
                RecognizeFoodPrediction(
                    food_name=str(food.get("name", "Неизвестно")),
                    confidence=round(float(p.confidence), 2),
                    calories=float(food.get("calories", 0)),
                    proteins=float(food.get("proteins", 0)),
                    fats=float(food.get("fats", 0)),
                    carbs=float(food.get("carbs", 0)),
                    portion=int(food.get("portion", 100)),
                    emoji=str(food.get("emoji", "🍽️")),
                    category=str(food.get("category", "other")),
                    ai_engine="clip",
                    yolo_label=None,
                    used_clip_fallback=False,
                )
            )

    return RecognizeFoodResponse(
        predictions=out,
        engine="yolo" if yolo_weights_available() else "clip",
        yolo_weights_path=weights_path,
        yolo_weights_available=bool(yolo_weights_available(weights_path)),
    )





