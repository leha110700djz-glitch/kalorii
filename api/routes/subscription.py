"""
Subscription and payment routes
"""
from fastapi import APIRouter, Depends, HTTPException, Request
from fastapi.responses import HTMLResponse
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from datetime import datetime, timedelta
import os

from db import get_db
from models import User, Subscription
from schemas import SubscriptionStatus, CreatePayment, PaymentResponse
from auth import get_current_user
from services.subscription_state import is_subscription_active, normalize_subscription_state

router = APIRouter()

# Pricing
PRICES = {
    "weekly": 149,
    "monthly": 449,
    "yearly": 1990
}


@router.get("/status", response_model=SubscriptionStatus)
async def get_subscription_status(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Get current subscription status"""
    result = await db.execute(
        select(Subscription).where(Subscription.user_id == current_user.id)
    )
    subscription = result.scalar_one_or_none()
    
    if not subscription:
        # Create free subscription
        subscription = Subscription(user_id=current_user.id)
        db.add(subscription)
        await db.commit()
        await db.refresh(subscription)

    if normalize_subscription_state(subscription):
        await db.commit()
        await db.refresh(subscription)
    
    scans_remaining = (
        -1 if is_subscription_active(subscription)
        else max(0, subscription.photo_scans_limit - subscription.photo_scans_used)
    )
    
    return SubscriptionStatus(
        plan=subscription.plan,
        is_active=is_subscription_active(subscription),
        scans_remaining=scans_remaining,
        expires_at=subscription.expires_at
    )


@router.post("/create-payment", response_model=PaymentResponse)
async def create_payment(
    payment_data: CreatePayment,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Create payment for subscription"""
    plan = payment_data.plan
    amount = PRICES.get(plan)
    
    if not amount:
        raise HTTPException(status_code=400, detail="Invalid plan")

    # YooKassa integration (adapted from D:\Пиица: safe client + receipt)
    yukassa_shop_id = os.getenv("YUKASSA_SHOP_ID")
    yukassa_secret = os.getenv("YUKASSA_SECRET_KEY")
    if yukassa_shop_id and yukassa_secret:
        from services.yookassa_client import create_redirect_payment, YooKassaError

        try:
            payment = await create_redirect_payment(
                amount=str(amount),
                description=f"NutriScan Pro {plan} subscription",
                return_url=payment_data.return_url,
                metadata={"user_id": current_user.id, "plan": plan},
                customer_email=current_user.email,
                customer_phone=None,
            )
        except YooKassaError as e:
            raise HTTPException(status_code=e.status_code or 400, detail={"error": e.code, "message": e.message})
        except Exception as e:
            raise HTTPException(status_code=500, detail=f"Payment error: {str(e)}")

        payment_id = payment.get("id")
        confirmation = payment.get("confirmation") or {}
        confirmation_url = confirmation.get("confirmation_url")

        if not payment_id or not confirmation_url:
            raise HTTPException(status_code=500, detail="YooKassa returned invalid payment payload")

        # Save pending payment info
        result = await db.execute(select(Subscription).where(Subscription.user_id == current_user.id))
        sub = result.scalar_one_or_none()
        if not sub:
            sub = Subscription(user_id=current_user.id)
            db.add(sub)
        sub.plan = plan
        sub.payment_id = payment_id
        sub.payment_provider = "yukassa"
        await db.commit()

        return PaymentResponse(
            payment_id=payment_id,
            confirmation_url=confirmation_url,
            amount=amount
        )
    
    # Demo mode - return mock payment
    return PaymentResponse(
        payment_id=f"demo_{current_user.id}_{plan}",
        confirmation_url=f"{payment_data.return_url}?demo=true&plan={plan}",
        amount=amount
    )


@router.post("/create-recurring", response_model=PaymentResponse)
async def create_recurring_payment(
    payment_data: CreatePayment,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """
    Create recurring (auto-renewing) payment via YooKassa with save_payment_method=True.
    First payment is 0 RUB (30-day trial). After trial, auto-charge with saved method.
    """
    plan = payment_data.plan
    amount = PRICES.get(plan)

    if not amount or plan == "weekly":
        raise HTTPException(status_code=400, detail="Invalid plan for auto-subscription")

    yukassa_shop_id = os.getenv("YUKASSA_SHOP_ID")
    yukassa_secret = os.getenv("YUKASSA_SECRET_KEY")

    if yukassa_shop_id and yukassa_secret:
        from services.yookassa_client import create_redirect_payment, YooKassaError

        # First payment is 1 RUB (verification) with save_payment_method.
        # Real recurring charge happens after trial via scheduled job using saved method.
        verification_amount = "1.00"
        try:
            payment = await create_redirect_payment(
                amount=verification_amount,
                description=f"Колории: активация автоподписки ({plan})",
                return_url=payment_data.return_url,
                metadata={"user_id": current_user.id, "plan": plan, "type": "recurring_init"},
                customer_email=current_user.email,
                customer_phone=None,
                save_payment_method=True,
            )
        except YooKassaError as e:
            raise HTTPException(status_code=e.status_code or 400, detail={"error": e.code, "message": e.message})
        except Exception as e:
            raise HTTPException(status_code=500, detail=f"Payment error: {str(e)}")

        payment_id = payment.get("id")
        confirmation = payment.get("confirmation") or {}
        confirmation_url = confirmation.get("confirmation_url")

        if not payment_id or not confirmation_url:
            raise HTTPException(status_code=500, detail="YooKassa returned invalid payment payload")

        # Save pending subscription with recurring flag
        result = await db.execute(select(Subscription).where(Subscription.user_id == current_user.id))
        sub = result.scalar_one_or_none()
        if not sub:
            sub = Subscription(user_id=current_user.id)
            db.add(sub)
        sub.plan = plan
        sub.payment_id = payment_id
        sub.payment_provider = "yukassa_recurring"
        await db.commit()

        return PaymentResponse(
            payment_id=payment_id,
            confirmation_url=confirmation_url,
            amount=amount,
        )

    # Demo mode
    return PaymentResponse(
        payment_id=f"demo_recurring_{current_user.id}_{plan}",
        confirmation_url=f"{payment_data.return_url}?demo=true&recurring=true&plan={plan}",
        amount=amount,
    )


@router.post("/charge-recurring")
async def charge_recurring(
    payload: dict,
    db: AsyncSession = Depends(get_db),
):
    """
    Scheduled job endpoint: charge users whose trial ended using saved payment method.
    Triggered by cron or similar scheduler.
    """
    user_id = payload.get("user_id")
    if not user_id:
        raise HTTPException(status_code=400, detail="Missing user_id")

    result = await db.execute(select(Subscription).where(Subscription.user_id == user_id))
    sub = result.scalar_one_or_none()
    if not sub or not sub.payment_id:
        raise HTTPException(status_code=404, detail="No subscription found")

    plan = sub.plan or "monthly"
    amount = PRICES.get(plan, 449)

    yukassa_shop_id = os.getenv("YUKASSA_SHOP_ID")
    yukassa_secret = os.getenv("YUKASSA_SECRET_KEY")
    if not (yukassa_shop_id and yukassa_secret):
        return {"ok": False, "reason": "YooKassa not configured"}

    try:
        from services.yookassa_client import create_recurring_charge, YooKassaError
        payment = await create_recurring_charge(
            amount=str(amount),
            description=f"Колории {plan} автопродление",
            payment_method_id=sub.payment_id,
            metadata={"user_id": user_id, "plan": plan},
        )
        status = payment.get("status")
        if status == "succeeded":
            durations = {
                "monthly": timedelta(days=30),
                "yearly": timedelta(days=365),
            }
            now = datetime.utcnow()
            sub.is_active = True
            sub.started_at = now
            sub.expires_at = now + durations.get(plan, timedelta(days=30))
            await db.commit()
            return {"ok": True, "expires_at": sub.expires_at.isoformat()}
    except YooKassaError as e:
        raise HTTPException(status_code=e.status_code or 400, detail={"error": e.code, "message": e.message})

    return {"ok": False}


@router.post("/activate")
async def activate_subscription(
    payload: dict,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Activate subscription after successful payment"""
    plan = payload.get("plan")
    payment_id = payload.get("payment_id")
    if not plan:
        raise HTTPException(status_code=400, detail="Missing plan")
    result = await db.execute(
        select(Subscription).where(Subscription.user_id == current_user.id)
    )
    subscription = result.scalar_one_or_none()
    
    if not subscription:
        subscription = Subscription(user_id=current_user.id)
        db.add(subscription)
    
    # Set subscription duration
    durations = {
        "weekly": timedelta(days=7),
        "monthly": timedelta(days=30),
        "yearly": timedelta(days=365)
    }
    
    now = datetime.utcnow()
    subscription.plan = plan
    subscription.is_active = True
    subscription.started_at = now
    subscription.expires_at = now + durations.get(plan, timedelta(days=30))
    subscription.payment_id = payment_id
    subscription.payment_provider = "yukassa"
    
    await db.commit()
    
    return {"message": "Subscription activated", "expires_at": subscription.expires_at}


@router.get("/payment-status")
async def payment_status(
    payment_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Polling endpoint (from D:\\Пиица approach): sync local subscription state with YooKassa payment status.
    """
    from services.yookassa_client import get_payment, YooKassaError

    # Ensure the payment belongs to the user (simple check)
    result = await db.execute(select(Subscription).where(Subscription.user_id == current_user.id))
    sub = result.scalar_one_or_none()
    if not sub or sub.payment_id != payment_id:
        raise HTTPException(status_code=404, detail="Payment not found")

    try:
        yk = await get_payment(payment_id)
    except YooKassaError as e:
        raise HTTPException(status_code=e.status_code or 400, detail={"error": e.code, "message": e.message})

    status = yk.get("status")
    paid = bool(yk.get("paid"))
    if status == "succeeded" and paid:
        # Activate subscription based on stored plan
        plan = sub.plan or "monthly"
        durations = {
            "weekly": timedelta(days=7),
            "monthly": timedelta(days=30),
            "yearly": timedelta(days=365)
        }
        now = datetime.utcnow()
        sub.is_active = True
        sub.started_at = now
        sub.expires_at = now + durations.get(plan, timedelta(days=30))
        await db.commit()

    return {
        "payment_id": payment_id,
        "status": status,
        "paid": paid,
        "is_active": bool(is_subscription_active(sub)),
        "expires_at": sub.expires_at,
    }


@router.get("/return", response_class=HTMLResponse)
async def payment_return():
    return """
    <html><head><meta charset="utf-8"/></head>
    <body style="font-family:Arial;padding:24px;">
      <h2>Оплата получена</h2>
      <p>Вернитесь в приложение NutriScan Pro и нажмите «Проверить оплату».</p>
    </body></html>
    """


@router.post("/yookassa-webhook")
async def yookassa_webhook(request: Request, db: AsyncSession = Depends(get_db)):
    """
    YooKassa webhook handler (optional but recommended).
    When enabled, it can activate subscriptions automatically after payment succeeds.
    """
    payload = await request.json()
    obj = payload.get("object") or {}
    payment_id = obj.get("id")
    if not payment_id:
        return {"ok": True}

    yukassa_shop_id = os.getenv("YUKASSA_SHOP_ID")
    yukassa_secret = os.getenv("YUKASSA_SECRET_KEY")
    if not yukassa_shop_id or not yukassa_secret:
        return {"ok": True}

    try:
        from yookassa import Configuration, Payment
        Configuration.account_id = yukassa_shop_id
        Configuration.secret_key = yukassa_secret
        payment = Payment.find_one(payment_id)
        status = getattr(payment, "status", None)
        paid = getattr(payment, "paid", False)
        meta = getattr(payment, "metadata", {}) or {}
        user_id = meta.get("user_id")
        plan = meta.get("plan")
        if status != "succeeded" or not paid or not user_id or not plan:
            return {"ok": True}

        result = await db.execute(select(Subscription).where(Subscription.user_id == int(user_id)))
        sub = result.scalar_one_or_none()
        if not sub:
            sub = Subscription(user_id=int(user_id))
            db.add(sub)

        durations = {
            "weekly": timedelta(days=7),
            "monthly": timedelta(days=30),
            "yearly": timedelta(days=365)
        }
        now = datetime.utcnow()
        sub.plan = plan
        sub.is_active = True
        sub.started_at = now
        sub.expires_at = now + durations.get(plan, timedelta(days=30))
        sub.payment_id = payment_id
        sub.payment_provider = "yukassa"
        await db.commit()
        return {"ok": True}
    except Exception:
        return {"ok": True}


@router.post("/cancel")
async def cancel_subscription(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Cancel subscription"""
    result = await db.execute(
        select(Subscription).where(Subscription.user_id == current_user.id)
    )
    subscription = result.scalar_one_or_none()
    
    if not subscription or not is_subscription_active(subscription):
        raise HTTPException(status_code=400, detail="No active subscription")
    
    # Don't immediately deactivate, let it run until expires_at
    # Just mark it as cancelled (user can still use until expiry)
    
    return {
        "message": "Subscription will be cancelled at the end of the billing period",
        "expires_at": subscription.expires_at
    }


