"""
Vision-API based food recognizer (Gemini / OpenAI Vision).

Works without any ML dependencies — just needs an API key in env:
  GEMINI_API_KEY or OPENAI_API_KEY

Recognizes food from image and returns structured КБЖУ data in Russian.
Falls back gracefully if no keys are set.
"""

from __future__ import annotations

import base64
import json
import os
import re
from typing import Any, Dict, List, Optional

import httpx


SYSTEM_PROMPT_RU = (
    "Ты — эксперт-нутрициолог. Проанализируй фото еды и определи блюдо.\n"
    "Верни СТРОГО валидный JSON без markdown, без ```json обёрток, без комментариев.\n"
    "Формат:\n"
    '{"predictions":[{"food_name":"название","calories":кал_на_100г,'
    '"proteins":белки_на_100г,"fats":жиры_на_100г,"carbs":углеводы_на_100г,'
    '"portion":ориентировочный_вес_порции_г,"confidence":0_до_100,'
    '"emoji":"🍝","category":"meat|fish|vegetables|fruits|grains|dairy|sweets|drinks|fastfood|other"}]}\n'
    "Название на русском. Возвращай 1-3 наиболее вероятных варианта."
)

LABEL_SYSTEM_PROMPT_RU = (
    "Проанализируй фото этикетки продукта. Найди КБЖУ на 100г.\n"
    "Верни СТРОГО валидный JSON без markdown:\n"
    '{"name":"название продукта","calories":X,"proteins":X,"fats":X,"carbs":X,'
    '"portion":100,"confidence":0_до_100,"category":"other"}\n'
    "Если данные не читаются — confidence ставь 0."
)


def _parse_json_from_text(text: str) -> Optional[dict]:
    """Extract JSON from AI response, even if wrapped in markdown."""
    if not text:
        return None
    # Strip markdown code fences
    text = re.sub(r"^```(?:json)?\s*", "", text.strip())
    text = re.sub(r"\s*```$", "", text)
    # Try direct parse
    try:
        return json.loads(text)
    except Exception:
        pass
    # Try to find first {...} block
    match = re.search(r"\{.*\}", text, re.DOTALL)
    if match:
        try:
            return json.loads(match.group(0))
        except Exception:
            return None
    return None


async def _call_gemini_vision(image_b64: str, system_prompt: str) -> Optional[dict]:
    api_key = os.getenv("GEMINI_API_KEY", "").strip()
    if not api_key:
        return None

    url = (
        "https://generativelanguage.googleapis.com/v1beta/models/"
        f"gemini-2.0-flash:generateContent?key={api_key}"
    )
    payload = {
        "contents": [
            {
                "parts": [
                    {"text": system_prompt},
                    {"inline_data": {"mime_type": "image/jpeg", "data": image_b64}},
                ]
            }
        ],
        "generationConfig": {
            "temperature": 0.2,
            "maxOutputTokens": 800,
            "responseMimeType": "application/json",
        },
    }

    try:
        async with httpx.AsyncClient(timeout=30) as client:
            resp = await client.post(url, json=payload)
            data = resp.json()
            text = data["candidates"][0]["content"]["parts"][0]["text"]
            return _parse_json_from_text(text)
    except Exception:
        return None


async def _call_openai_vision(image_b64: str, system_prompt: str) -> Optional[dict]:
    api_key = os.getenv("OPENAI_API_KEY", "").strip()
    if not api_key:
        return None

    payload = {
        "model": "gpt-4o-mini",
        "response_format": {"type": "json_object"},
        "messages": [
            {"role": "system", "content": system_prompt},
            {
                "role": "user",
                "content": [
                    {"type": "text", "text": "Проанализируй это фото."},
                    {
                        "type": "image_url",
                        "image_url": {"url": f"data:image/jpeg;base64,{image_b64}"},
                    },
                ],
            },
        ],
        "max_tokens": 800,
    }

    try:
        async with httpx.AsyncClient(timeout=30) as client:
            resp = await client.post(
                "https://api.openai.com/v1/chat/completions",
                headers={
                    "Authorization": f"Bearer {api_key}",
                    "Content-Type": "application/json",
                },
                json=payload,
            )
            data = resp.json()
            text = data["choices"][0]["message"]["content"]
            return _parse_json_from_text(text)
    except Exception:
        return None


async def recognize_food_via_vision(image_b64: str) -> Optional[List[Dict[str, Any]]]:
    """
    Recognize food using Gemini or OpenAI Vision.
    Returns a list of predictions or None if no vision API is configured.
    """
    # Try Gemini first (free tier), fall back to OpenAI
    result = await _call_gemini_vision(image_b64, SYSTEM_PROMPT_RU)
    if not result:
        result = await _call_openai_vision(image_b64, SYSTEM_PROMPT_RU)

    if not result:
        return None

    preds = result.get("predictions") or []
    # Sanitize & clamp values
    out: List[Dict[str, Any]] = []
    for p in preds[:3]:
        try:
            out.append({
                "food_name": str(p.get("food_name") or "Неизвестно")[:80],
                "confidence": max(0, min(100, int(p.get("confidence", 75)))),
                "calories": float(p.get("calories", 150) or 150),
                "proteins": float(p.get("proteins", 8) or 8),
                "fats": float(p.get("fats", 5) or 5),
                "carbs": float(p.get("carbs", 15) or 15),
                "portion": int(p.get("portion", 100) or 100),
                "emoji": str(p.get("emoji", "🍽️"))[:4],
                "category": str(p.get("category", "other"))[:30],
            })
        except Exception:
            continue
    return out if out else None


async def scan_label_via_vision(image_b64: str) -> Optional[Dict[str, Any]]:
    """
    Scan nutrition label using Vision API.
    Returns structured nutrition data or None.
    """
    result = await _call_gemini_vision(image_b64, LABEL_SYSTEM_PROMPT_RU)
    if not result:
        result = await _call_openai_vision(image_b64, LABEL_SYSTEM_PROMPT_RU)

    if not result:
        return None

    try:
        return {
            "name": str(result.get("name") or "Продукт с этикетки")[:80],
            "calories": float(result.get("calories", 0) or 0),
            "proteins": float(result.get("proteins", 0) or 0),
            "fats": float(result.get("fats", 0) or 0),
            "carbs": float(result.get("carbs", 0) or 0),
            "portion": int(result.get("portion", 100) or 100),
            "confidence": max(0, min(100, int(result.get("confidence", 70)))),
            "category": str(result.get("category", "other"))[:30],
        }
    except Exception:
        return None


def vision_available() -> bool:
    """Check if any vision API key is configured."""
    return bool(
        os.getenv("GEMINI_API_KEY", "").strip() or os.getenv("OPENAI_API_KEY", "").strip()
    )
