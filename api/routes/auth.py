"""
Authentication routes
"""
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, delete
from datetime import timedelta

from db import get_db
from models import User, Subscription, FoodEntry, WaterEntry
from schemas import UserRegister, UserLogin, Token, UserProfile
from auth import (
    get_password_hash, 
    verify_password, 
    create_access_token,
    get_current_user,
    calculate_targets,
    ACCESS_TOKEN_EXPIRE_HOURS
)
from services.subscription_state import is_subscription_active, normalize_subscription_state

router = APIRouter()


@router.post("/register", response_model=Token)
async def register(
    user_data: UserRegister,
    db: AsyncSession = Depends(get_db)
):
    """Register new user"""
    # Check if email exists
    result = await db.execute(select(User).where(User.email == user_data.email))
    existing_user = result.scalar_one_or_none()
    
    if existing_user:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Email already registered"
        )
    
    # Create user
    hashed_password = get_password_hash(user_data.password)
    user = User(
        email=user_data.email,
        name=user_data.name,
        password_hash=hashed_password
    )
    
    db.add(user)
    await db.commit()
    await db.refresh(user)
    
    # Create free subscription
    subscription = Subscription(user_id=user.id, plan="free")
    db.add(subscription)
    await db.commit()
    
    # Generate token
    access_token = create_access_token(
        data={"sub": user.id},
        expires_delta=timedelta(hours=ACCESS_TOKEN_EXPIRE_HOURS)
    )
    
    return Token(access_token=access_token)


@router.post("/login", response_model=Token)
async def login(
    credentials: UserLogin,
    db: AsyncSession = Depends(get_db)
):
    """Login user"""
    result = await db.execute(select(User).where(User.email == credentials.email))
    user = result.scalar_one_or_none()
    
    if not user or not verify_password(credentials.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Incorrect email or password"
        )
    
    if not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="User account is disabled"
        )
    
    access_token = create_access_token(
        data={"sub": user.id},
        expires_delta=timedelta(hours=ACCESS_TOKEN_EXPIRE_HOURS)
    )
    
    return Token(access_token=access_token)


@router.get("/me", response_model=UserProfile)
async def get_me(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Get current user profile"""
    # Check subscription
    result = await db.execute(
        select(Subscription).where(Subscription.user_id == current_user.id)
    )
    subscription = result.scalar_one_or_none()
    if subscription is not None and normalize_subscription_state(subscription):
        await db.commit()
        await db.refresh(subscription)
    is_premium = is_subscription_active(subscription)
    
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


@router.post("/refresh", response_model=Token)
async def refresh_token(current_user: User = Depends(get_current_user)):
    """Refresh access token"""
    access_token = create_access_token(
        data={"sub": current_user.id},
        expires_delta=timedelta(hours=ACCESS_TOKEN_EXPIRE_HOURS)
    )
    return Token(access_token=access_token)


@router.delete("/delete-account")
async def delete_account(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Delete user account and all associated data (Apple App Store requirement)"""
    user_id = current_user.id

    # Delete subscriptions
    await db.execute(delete(Subscription).where(Subscription.user_id == user_id))
    # Delete food entries
    await db.execute(delete(FoodEntry).where(FoodEntry.user_id == user_id))
    # Delete water entries
    await db.execute(delete(WaterEntry).where(WaterEntry.user_id == user_id))
    # Delete user record
    await db.execute(delete(User).where(User.id == user_id))

    await db.commit()
    return {"message": "Account deleted"}


