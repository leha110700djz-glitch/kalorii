from __future__ import annotations

import os
from datetime import datetime, timedelta

from sqlalchemy.orm import Session

from auth import get_password_hash
from db import SessionLocal
from models import User, Subscription


def _upsert_user(db: Session, *, email: str, name: str, password: str) -> User:
    user = db.query(User).filter(User.email == email).first()
    if user is None:
        user = User(
            email=email,
            name=name,
            password_hash=get_password_hash(password),
            is_active=True,
            is_verified=False,
        )
        db.add(user)
        db.commit()
        db.refresh(user)
    return user


def _upsert_subscription(
    db: Session,
    *,
    user_id: int,
    plan: str,
    is_active: bool,
    expires_at: datetime | None,
    provider: str,
    scans_limit: int = 5,
) -> Subscription:
    sub = db.query(Subscription).filter(Subscription.user_id == user_id).first()
    if sub is None:
        sub = Subscription(user_id=user_id)
        db.add(sub)
        db.commit()
        db.refresh(sub)

    sub.plan = plan
    sub.is_active = is_active
    sub.started_at = datetime.utcnow() if is_active else None
    sub.expires_at = expires_at
    sub.payment_provider = provider
    sub.photo_scans_limit = scans_limit
    db.add(sub)
    db.commit()
    db.refresh(sub)
    return sub


def seed_test_users() -> None:
    """
    Creates two test users if missing:
      - Regular user with premium trial for N days
      - Premium user with long premium

    Enable by setting env:
      SEED_TEST_USERS=1

    Optional:
      TEST_TRIAL_DAYS=3
    """
    if os.getenv("SEED_TEST_USERS", "0") not in ("1", "true", "yes", "on"):
        return

    trial_days = int(os.getenv("TEST_TRIAL_DAYS", "3") or "3")

    db = SessionLocal()
    try:
        # Regular trial user
        u1 = _upsert_user(
            db,
            email=os.getenv("TEST_USER_EMAIL", "user@nutriscan.local"),
            name=os.getenv("TEST_USER_NAME", "Test User"),
            password=os.getenv("TEST_USER_PASSWORD", "12345678"),
        )
        _upsert_subscription(
            db,
            user_id=u1.id,
            plan="trial",
            is_active=True,
            expires_at=datetime.utcnow() + timedelta(days=trial_days),
            provider="trial",
            scans_limit=5,
        )

        # Premium user
        u2 = _upsert_user(
            db,
            email=os.getenv("TEST_PREMIUM_EMAIL", "premium@nutriscan.local"),
            name=os.getenv("TEST_PREMIUM_NAME", "Premium User"),
            password=os.getenv("TEST_PREMIUM_PASSWORD", "12345678"),
        )
        _upsert_subscription(
            db,
            user_id=u2.id,
            plan="yearly",
            is_active=True,
            expires_at=datetime.utcnow() + timedelta(days=365),
            provider="seed",
            scans_limit=5,
        )
    finally:
        db.close()




