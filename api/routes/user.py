"""
User profile routes
"""
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession

from db import get_db
from models import User, Subscription
from schemas import UserProfile, UserProfileUpdate
from auth import get_current_user, calculate_targets
from sqlalchemy import select
from services.subscription_state import is_subscription_active, normalize_subscription_state

router = APIRouter()


@router.put("/profile", response_model=UserProfile)
async def update_profile(
    profile_data: UserProfileUpdate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Update user profile"""
    update_data = profile_data.model_dump(exclude_unset=True)
    
    for field, value in update_data.items():
        setattr(current_user, field, value)
    
    # Recalculate targets if profile is complete
    if all([
        current_user.gender,
        current_user.age,
        current_user.weight,
        current_user.height,
        current_user.goal,
        current_user.activity_level
    ]):
        targets = calculate_targets(
            current_user.gender,
            current_user.age,
            current_user.weight,
            current_user.height,
            current_user.goal,
            current_user.activity_level
        )
        current_user.target_calories = targets["calories"]
        current_user.target_proteins = targets["proteins"]
        current_user.target_fats = targets["fats"]
        current_user.target_carbs = targets["carbs"]
        current_user.target_water = targets["water"]
    
    db.add(current_user)
    await db.commit()
    await db.refresh(current_user)

    # Premium status (same logic as /auth/me)
    res = await db.execute(select(Subscription).where(Subscription.user_id == current_user.id))
    sub = res.scalar_one_or_none()
    if sub is not None and normalize_subscription_state(sub):
        await db.commit()
        await db.refresh(sub)
    is_premium = is_subscription_active(sub)
    
    return UserProfile(
        id=current_user.id,
        email=current_user.email,
        name=current_user.name,
        gender=current_user.gender,
        age=current_user.age,
        weight=current_user.weight,
        height=current_user.height,
        goal=current_user.goal,
        activity_level=current_user.activity_level,
        target_calories=current_user.target_calories,
        target_proteins=current_user.target_proteins,
        target_fats=current_user.target_fats,
        target_carbs=current_user.target_carbs,
        target_water=current_user.target_water,
        is_premium=is_premium,
        created_at=current_user.created_at
    )


@router.delete("/account")
async def delete_account(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Delete user account and all data"""
    await db.delete(current_user)
    await db.commit()
    return {"message": "Account deleted successfully"}


