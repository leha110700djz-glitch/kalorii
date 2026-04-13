from fastapi import APIRouter, HTTPException, Depends
from pydantic import BaseModel
from typing import List, Optional
import os
import httpx

router = APIRouter()

class ChatMessage(BaseModel):
    role: str
    content: str

class ChatRequest(BaseModel):
    messages: List[ChatMessage]
    provider: str = "gigachat"

class ChatResponse(BaseModel):
    content: str
    provider: str

@router.post("/chat", response_model=ChatResponse)
async def ai_chat(request: ChatRequest):
    provider = request.provider
    messages = [{"role": m.role, "content": m.content} for m in request.messages]

    # Add system prompt for nutrition context
    system_msg = {
        "role": "system",
        "content": "Ты — профессиональный нутрициолог и диетолог. Отвечай на русском языке. "
                   "Помогай с подсчётом калорий, составлением рационов, рекомендациями по питанию. "
                   "Будь дружелюбным и давай конкретные советы."
    }
    full_messages = [system_msg] + messages

    try:
        if provider == "gigachat":
            return await _call_gigachat(full_messages)
        elif provider == "openai":
            return await _call_openai(full_messages)
        elif provider == "gemini":
            return await _call_gemini(full_messages)
        elif provider == "claude":
            return await _call_claude(full_messages)
        else:
            # Fallback response
            return ChatResponse(
                content="Выбранный AI-провайдер недоступен. Пожалуйста, выберите другой в настройках.",
                provider=provider
            )
    except Exception as e:
        # Return friendly error, don't crash
        return ChatResponse(
            content=f"Сервис временно недоступен. Попробуйте позже. ({str(e)[:100]})",
            provider=provider
        )

async def _call_openai(messages):
    api_key = os.getenv("OPENAI_API_KEY", "")
    if not api_key:
        raise Exception("OPENAI_API_KEY not set")
    async with httpx.AsyncClient(timeout=30) as client:
        resp = await client.post(
            "https://api.openai.com/v1/chat/completions",
            headers={"Authorization": f"Bearer {api_key}", "Content-Type": "application/json"},
            json={"model": "gpt-4o-mini", "messages": messages, "max_tokens": 1000}
        )
        data = resp.json()
        return ChatResponse(content=data["choices"][0]["message"]["content"], provider="openai")

async def _call_gigachat(messages):
    api_key = os.getenv("GIGACHAT_API_KEY", "")
    if not api_key:
        raise Exception("GIGACHAT_API_KEY not set")
    async with httpx.AsyncClient(timeout=30, verify=False) as client:
        # GigaChat uses OAuth token
        auth_resp = await client.post(
            "https://ngw.devices.sberbank.ru:9443/api/v2/oauth",
            headers={"Authorization": f"Basic {api_key}", "Content-Type": "application/x-www-form-urlencoded"},
            data={"scope": "GIGACHAT_API_PERS"}
        )
        token = auth_resp.json().get("access_token", "")
        resp = await client.post(
            "https://gigachat.devices.sberbank.ru/api/v1/chat/completions",
            headers={"Authorization": f"Bearer {token}", "Content-Type": "application/json"},
            json={"model": "GigaChat", "messages": messages, "max_tokens": 1000}
        )
        data = resp.json()
        return ChatResponse(content=data["choices"][0]["message"]["content"], provider="gigachat")

async def _call_gemini(messages):
    api_key = os.getenv("GEMINI_API_KEY", "")
    if not api_key:
        raise Exception("GEMINI_API_KEY not set")
    # Convert messages to Gemini format
    parts = []
    for m in messages:
        parts.append({"text": f"{m['role']}: {m['content']}"})
    async with httpx.AsyncClient(timeout=30) as client:
        resp = await client.post(
            f"https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key={api_key}",
            json={"contents": [{"parts": parts}]}
        )
        data = resp.json()
        text = data["candidates"][0]["content"]["parts"][0]["text"]
        return ChatResponse(content=text, provider="gemini")

async def _call_claude(messages):
    api_key = os.getenv("ANTHROPIC_API_KEY", "")
    if not api_key:
        raise Exception("ANTHROPIC_API_KEY not set")
    # Convert: separate system from user/assistant
    system_text = ""
    chat_msgs = []
    for m in messages:
        if m["role"] == "system":
            system_text += m["content"] + "\n"
        else:
            chat_msgs.append(m)
    async with httpx.AsyncClient(timeout=30) as client:
        resp = await client.post(
            "https://api.anthropic.com/v1/messages",
            headers={
                "x-api-key": api_key,
                "anthropic-version": "2023-06-01",
                "Content-Type": "application/json"
            },
            json={"model": "claude-sonnet-4-20250514", "max_tokens": 1000, "system": system_text.strip(), "messages": chat_msgs}
        )
        data = resp.json()
        return ChatResponse(content=data["content"][0]["text"], provider="claude")
