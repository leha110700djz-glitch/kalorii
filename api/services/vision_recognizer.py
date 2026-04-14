"""
Vision-API food recognizer — server-side.
Uses Groq (free, fast, works from RU), Gemini, or OpenAI.
API keys come from env vars — users never enter them.
"""

from __future__ import annotations

import base64
import json
import os
import re
from typing import Any, Dict, List, Optional

import httpx


SYSTEM_PROMPT_RU = (
    "Ты — эксперт-нутрициолог. Проанализируй фото еды.\n"
    "Шаги:\n"
    "1) Определи блюдо (название на русском)\n"
    "2) Оцени ВИДИМУЮ массу порции на фото в граммах по размеру относительно тарелки/приборов. "
    "Если видишь несколько штук — посчитай и умножь на типичный вес одной.\n"
    "3) Верни КБЖУ на 100г (справочные).\n\n"
    "Верни СТРОГО валидный JSON без markdown:\n"
    '{"predictions":[{"food_name":"название","calories":кал_на_100г,'
    '"proteins":белки_на_100г,"fats":жиры_на_100г,"carbs":углеводы_на_100г,'
    '"portion":видимая_масса_г,"portion_note":"объяснение оценки массы",'
    '"confidence":0_до_100,"emoji":"🍽️",'
    '"category":"meat|fish|vegetables|fruits|grains|dairy|sweets|drinks|fastfood|other"}]}\n'
    "Возвращай 1-3 варианта."
)

LABEL_SYSTEM_PROMPT_RU = (
    "Проанализируй фото этикетки продукта. Найди КБЖУ на 100г.\n"
    "Верни СТРОГО валидный JSON без markdown:\n"
    '{"name":"название продукта","calories":X,"proteins":X,"fats":X,"carbs":X,'
    '"portion":100,"confidence":0_до_100,"category":"other"}\n'
    "Если данные не читаются — confidence=0."
)


def _parse_json_from_text(text: str) -> Optional[dict]:
    if not text:
        return None
    text = re.sub(r"^```(?:json)?\s*", "", text.strip())
    text = re.sub(r"\s*```$", "", text)
    try:
        return json.loads(text)
    except Exception:
        pass
    match = re.search(r"\{.*\}", text, re.DOTALL)
    if match:
        try:
            return json.loads(match.group(0))
        except Exception:
            return None
    return None


async def _call_groq_vision(image_b64: str, system_prompt: str) -> Optional[dict]:
    """Groq — free, fastest, works from Russia."""
    api_key = os.getenv("GROQ_API_KEY", "").strip()
    if not api_key:
        return None

    model = os.getenv("GROQ_MODEL", "meta-llama/llama-4-scout-17b-16e-instruct")

    try:
        async with httpx.AsyncClient(timeout=30) as client:
            resp = await client.post(
                "https://api.groq.com/openai/v1/chat/completions",
                headers={
                    "Authorization": f"Bearer {api_key}",
                    "Content-Type": "application/json",
                },
                json={
                    "model": model,
                    "messages": [
                        {
                            "role": "user",
                            "content": [
                                {"type": "text", "text": system_prompt + "\n\nОтветь ТОЛЬКО JSON."},
                                {
                                    "type": "image_url",
                                    "image_url": {"url": f"data:image/jpeg;base64,{image_b64}"},
                                },
                            ],
                        }
                    ],
                    "max_tokens": 800,
                    "temperature": 0.2,
                },
            )
            if resp.status_code != 200:
                return None
            data = resp.json()
            text = data["choices"][0]["message"]["content"]
            return _parse_json_from_text(text)
    except Exception:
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


async def _call_openrouter_vision(image_b64: str, system_prompt: str) -> Optional[dict]:
    """OpenRouter — works from Russia, unified API to all models."""
    api_key = os.getenv("OPENROUTER_API_KEY", "").strip()
    if not api_key:
        return None

    model = os.getenv("OPENROUTER_MODEL", "google/gemini-2.0-flash-exp:free")

    try:
        async with httpx.AsyncClient(timeout=45) as client:
            resp = await client.post(
                "https://openrouter.ai/api/v1/chat/completions",
                headers={
                    "Authorization": f"Bearer {api_key}",
                    "Content-Type": "application/json",
                    "HTTP-Referer": "https://kalorii.app",
                    "X-Title": "Kalorii",
                },
                json={
                    "model": model,
                    "messages": [
                        {
                            "role": "user",
                            "content": [
                                {"type": "text", "text": system_prompt},
                                {
                                    "type": "image_url",
                                    "image_url": {"url": f"data:image/jpeg;base64,{image_b64}"},
                                },
                            ],
                        }
                    ],
                    "response_format": {"type": "json_object"},
                    "max_tokens": 800,
                    "temperature": 0.2,
                },
            )
            if resp.status_code != 200:
                return None
            data = resp.json()
            text = data["choices"][0]["message"]["content"]
            return _parse_json_from_text(text)
    except Exception:
        return None


async def recognize_food_via_vision(image_b64: str) -> Optional[List[Dict[str, Any]]]:
    """
    Recognize food. Priority: Groq > OpenRouter > Gemini > OpenAI.
    Groq and OpenRouter work from Russia without VPN.
    """
    result = None
    for caller in [_call_groq_vision, _call_openrouter_vision, _call_gemini_vision, _call_openai_vision]:
        result = await caller(image_b64, SYSTEM_PROMPT_RU)
        if result:
            break

    if not result:
        return None

    preds = result.get("predictions") or []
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
                "portion_note": str(p.get("portion_note", ""))[:200],
                "emoji": str(p.get("emoji", "🍽️"))[:4],
                "category": str(p.get("category", "other"))[:30],
            })
        except Exception:
            continue
    return out if out else None


async def scan_label_via_vision(image_b64: str) -> Optional[Dict[str, Any]]:
    """Scan nutrition label. Same priority chain."""
    result = None
    for caller in [_call_groq_vision, _call_openrouter_vision, _call_gemini_vision, _call_openai_vision]:
        result = await caller(image_b64, LABEL_SYSTEM_PROMPT_RU)
        if result:
            break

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
        os.getenv("GROQ_API_KEY", "").strip()
        or os.getenv("OPENROUTER_API_KEY", "").strip()
        or os.getenv("GEMINI_API_KEY", "").strip()
        or os.getenv("OPENAI_API_KEY", "").strip()
    )
