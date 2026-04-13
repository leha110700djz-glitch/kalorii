"""
YooKassa client copied/adapted from D:\\Пиица (only payment part).

Goals:
- Safe error handling around YooKassa SDK (requests HTTPError quirks)
- Create redirect payments (card + SBP supported by YooKassa checkout)
- Fetch payment status reliably
- Provide minimal receipt (54-FZ) with customer email/phone
"""

from __future__ import annotations

import asyncio
import functools
import json
import os
from uuid import uuid4
from typing import Any, Dict, Optional

import requests
from yookassa import Payment as YKPayment, Configuration


class YooKassaError(Exception):
    def __init__(self, message: str, code: str | None = None, status_code: int | None = None):
        super().__init__(message)
        self.message = message
        self.code = code
        self.status_code = status_code


def _configure():
    shop_id = os.getenv("YUKASSA_SHOP_ID")
    secret = os.getenv("YUKASSA_SECRET_KEY")
    if not shop_id or not secret:
        raise YooKassaError("YooKassa is not configured", code="CONFIG_MISSING")
    Configuration.account_id = shop_id
    Configuration.secret_key = secret


def _safe_yk_create(payload: dict, idempotency_key: str) -> dict:
    try:
        obj = YKPayment.create(payload, idempotency_key=idempotency_key)
        if hasattr(obj, "json"):
            return json.loads(obj.json())
        if hasattr(obj, "dict"):
            return obj.dict()
        return obj.__dict__
    except requests.exceptions.HTTPError as e:
        resp = getattr(e, "response", None)
        status_code = resp.status_code if resp is not None else None
        msg = str(e)
        code = None
        if resp is not None:
            try:
                data = resp.json()
                code = data.get("code") or data.get("type")
                msg = data.get("description") or data.get("message") or msg
            except Exception:
                msg = resp.text[:500] if resp.text else msg
        raise YooKassaError(msg, code=code, status_code=status_code) from e
    except Exception as e:
        # YooKassa SDK exceptions can have code/description
        if hasattr(e, "code") and hasattr(e, "description"):
            raise YooKassaError(
                getattr(e, "description", None) or str(e),
                code=getattr(e, "code", None),
                status_code=getattr(getattr(e, "response", None), "status_code", None),
            ) from e
        raise YooKassaError(f"Payment SDK error: {e}", code="SDK_ERROR") from e


def _safe_yk_find_one(payment_id: str) -> dict:
    try:
        obj = YKPayment.find_one(payment_id)
        if hasattr(obj, "json"):
            return json.loads(obj.json())
        if hasattr(obj, "dict"):
            return obj.dict()
        return obj.__dict__
    except requests.exceptions.HTTPError as e:
        resp = getattr(e, "response", None)
        status_code = resp.status_code if resp is not None else None
        msg = str(e)
        code = None
        if resp is not None:
            try:
                data = resp.json()
                code = data.get("code") or data.get("type")
                msg = data.get("description") or data.get("message") or msg
            except Exception:
                msg = resp.text[:500] if resp.text else msg
        raise YooKassaError(msg, code=code, status_code=status_code) from e
    except Exception as e:
        if hasattr(e, "code") and hasattr(e, "description"):
            raise YooKassaError(
                getattr(e, "description", None) or str(e),
                code=getattr(e, "code", None),
                status_code=getattr(getattr(e, "response", None), "status_code", None),
            ) from e
        raise YooKassaError(f"Payment SDK error: {e}", code="SDK_ERROR") from e


def _minimal_receipt(*, amount: str, description: str, customer_email: Optional[str], customer_phone: Optional[str]) -> dict:
    customer: Dict[str, Any] = {}
    if customer_phone:
        customer["phone"] = customer_phone
    if customer_email:
        customer["email"] = customer_email
    if not customer:
        customer["email"] = "customer@nutriscan.local"

    return {
        "customer": customer,
        "items": [
            {
                "description": (description or "Подписка")[:128],
                "quantity": "1.00",
                "amount": {"value": amount, "currency": "RUB"},
                "vat_code": 1,
                "payment_subject": "service",
                "payment_mode": "full_payment",
            }
        ],
    }


async def create_redirect_payment(
    *,
    amount: str,
    description: str,
    return_url: str,
    metadata: dict | None = None,
    customer_email: str | None = None,
    customer_phone: str | None = None,
    save_payment_method: bool = False,
) -> dict:
    _configure()
    payload = {
        "amount": {"value": amount, "currency": "RUB"},
        "capture": True,
        "description": description,
        "confirmation": {"type": "redirect", "return_url": return_url},
        "metadata": metadata or {},
        "receipt": _minimal_receipt(
            amount=amount, description=description, customer_email=customer_email, customer_phone=customer_phone
        ),
    }
    if save_payment_method:
        payload["save_payment_method"] = True

    loop = asyncio.get_running_loop()
    return await loop.run_in_executor(None, functools.partial(_safe_yk_create, payload, str(uuid4())))


async def create_recurring_charge(
    *,
    amount: str,
    description: str,
    payment_method_id: str,
    metadata: dict | None = None,
) -> dict:
    """
    Charge a saved payment method (автосписание) without user interaction.
    Requires a payment_method_id obtained from a prior save_payment_method=True payment.
    """
    _configure()
    payload = {
        "amount": {"value": amount, "currency": "RUB"},
        "capture": True,
        "description": description,
        "payment_method_id": payment_method_id,
        "metadata": metadata or {},
    }

    loop = asyncio.get_running_loop()
    return await loop.run_in_executor(None, functools.partial(_safe_yk_create, payload, str(uuid4())))


async def get_payment(payment_id: str) -> dict:
    _configure()
    loop = asyncio.get_running_loop()
    return await loop.run_in_executor(None, functools.partial(_safe_yk_find_one, payment_id))


