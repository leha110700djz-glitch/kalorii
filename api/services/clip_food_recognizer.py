"""
CLIP-based food recognition against the built-in food database.

Goal: deterministic, non-random top-k suggestions with confidence.
Works best when food names are common (e.g. "Сыр", "Огурец", "Борщ").
"""

from __future__ import annotations

from dataclasses import dataclass
from functools import lru_cache
from typing import Any, Dict, List, Tuple

import numpy as np
from PIL import Image

try:
    import torch
    from transformers import CLIPModel, CLIPProcessor
except Exception:  # pragma: no cover
    torch = None  # type: ignore
    CLIPModel = None  # type: ignore
    CLIPProcessor = None  # type: ignore


# Small RU->EN hints for common ingredients. Helps CLIP when RU tokenization is weak.
_RU_TO_EN_HINTS: Dict[str, str] = {
    "Сыр": "cheese",
    "Огурец": "cucumber",
    "Помидор": "tomato",
    "Яблоко": "apple",
    "Банан": "banana",
    "Куриная грудка": "chicken breast",
    "Пельмени": "dumplings",
    "Борщ": "borscht",
    "Рамен": "ramen",
    "Пицца": "pizza",
}


def _food_prompts(food_name: str) -> List[str]:
    food_name = food_name.strip()
    en_hint = _RU_TO_EN_HINTS.get(food_name)

    prompts = [
        f"еда {food_name}",
        f"фото еды: {food_name}",
        f"{food_name}, food",
        f"a photo of {food_name}, food",
    ]
    if en_hint:
        prompts.extend(
            [
                f"{en_hint}, food",
                f"a photo of {en_hint}, food",
                f"a photo of {en_hint}",
            ]
        )
    return prompts


@dataclass(frozen=True)
class Prediction:
    food: Dict[str, Any]
    score: float  # similarity score (cosine)
    confidence: float  # 0..100


class ClipFoodRecognizer:
    def __init__(self, foods: List[Dict[str, Any]]):
        if torch is None or CLIPModel is None or CLIPProcessor is None:
            raise RuntimeError(
                "CLIP dependencies are not installed. Install torch + transformers."
            )

        self._foods = foods
        self._model_name = "openai/clip-vit-base-patch32"
        self._device = "cuda" if torch.cuda.is_available() else "cpu"

        # Lazy heavy init but still within process lifetime.
        self._model = CLIPModel.from_pretrained(self._model_name).to(self._device)
        self._processor = CLIPProcessor.from_pretrained(self._model_name)

        self._text_embs, self._food_indices = self._build_text_index()

    def _build_text_index(self) -> Tuple["torch.Tensor", List[int]]:
        """
        Build a matrix of averaged text embeddings (one row per food).
        Returns:
          - text_embs: shape [N, D], L2-normalized
          - food_indices: mapping row -> index in self._foods
        """
        import torch  # local import for type checkers

        embs: List["torch.Tensor"] = []
        food_indices: List[int] = []

        with torch.no_grad():
            for i, food in enumerate(self._foods):
                name = str(food.get("name", "")).strip()
                if not name:
                    continue

                prompts = _food_prompts(name)
                text_inputs = self._processor(
                    text=prompts,
                    return_tensors="pt",
                    padding=True,
                    truncation=True,
                ).to(self._device)

                text_features = self._model.get_text_features(**text_inputs)
                text_features = text_features / text_features.norm(dim=-1, keepdim=True)

                # Average prompt embeddings for the food label
                avg = text_features.mean(dim=0)
                avg = avg / avg.norm()

                embs.append(avg)
                food_indices.append(i)

        if not embs:
            raise RuntimeError("Food text index is empty (no food names found).")

        text_embs = torch.stack(embs, dim=0)  # [N, D]
        return text_embs, food_indices

    def predict(self, image: Image.Image, top_k: int = 3) -> List[Prediction]:
        import torch  # local import for type checkers

        if top_k <= 0:
            return []

        image = image.convert("RGB")
        inputs = self._processor(images=image, return_tensors="pt").to(self._device)

        with torch.no_grad():
            image_features = self._model.get_image_features(**inputs)
            image_features = image_features / image_features.norm(dim=-1, keepdim=True)

            # Cosine similarity because both are normalized
            sims = (image_features @ self._text_embs.T).squeeze(0)  # [N]

            k = min(int(top_k), int(sims.shape[0]))
            values, indices = torch.topk(sims, k=k)

            # Convert similarity to a pseudo-probability distribution for confidence
            # Temperature improves separation; CLIP logits are typically scaled in training,
            # but we use a reasonable constant here.
            probs = torch.softmax(values * 10.0, dim=0)

        preds: List[Prediction] = []
        for rank in range(k):
            row = int(indices[rank].item())
            food_idx = self._food_indices[row]
            food = self._foods[food_idx]

            score = float(values[rank].item())
            confidence = float(probs[rank].item() * 100.0)

            preds.append(Prediction(food=food, score=score, confidence=confidence))

        return preds


@lru_cache(maxsize=1)
def get_recognizer() -> ClipFoodRecognizer:
    # Import here to avoid circular imports.
    from food_database import FOODS

    # Normalize food list: ensure dicts
    foods: List[Dict[str, Any]] = [dict(f) for f in FOODS]
    return ClipFoodRecognizer(foods=foods)


