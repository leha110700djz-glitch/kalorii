"""
Food entries routes
"""
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func, and_
from datetime import date, datetime
from typing import List, Optional

from db import get_db
from models import User, FoodEntry, WaterEntry
from schemas import (
    FoodEntryCreate, 
    FoodEntryResponse, 
    DailySummary,
    PhotoRecognitionRequest,
    PhotoRecognitionResponse,
    FoodSuggestion
)
from auth import get_current_user
from food_database import FOODS

router = APIRouter()


@router.post("", response_model=FoodEntryResponse, status_code=status.HTTP_201_CREATED)
async def create_food_entry(
    entry: FoodEntryCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Add food entry"""
    entry_date = entry.date or date.today()
    
    food_entry = FoodEntry(
        user_id=current_user.id,
        date=entry_date,
        name=entry.name,
        emoji=entry.emoji,
        calories=entry.calories,
        proteins=entry.proteins,
        fats=entry.fats,
        carbs=entry.carbs,
        portion_grams=entry.portion_grams,
        entry_type=entry.entry_type,
        meal_type=entry.meal_type
    )
    
    db.add(food_entry)
    await db.commit()
    await db.refresh(food_entry)
    
    return food_entry


@router.get("/daily/{entry_date}", response_model=DailySummary)
async def get_daily_summary(
    entry_date: date,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Get daily nutrition summary"""
    # Get food entries
    result = await db.execute(
        select(FoodEntry)
        .where(and_(
            FoodEntry.user_id == current_user.id,
            FoodEntry.date == entry_date
        ))
        .order_by(FoodEntry.created_at.desc())
    )
    entries = result.scalars().all()
    
    # Calculate totals
    total_calories = sum(e.calories for e in entries)
    total_proteins = sum(e.proteins for e in entries)
    total_fats = sum(e.fats for e in entries)
    total_carbs = sum(e.carbs for e in entries)
    
    # Get water total
    water_result = await db.execute(
        select(func.sum(WaterEntry.amount_ml))
        .where(and_(
            WaterEntry.user_id == current_user.id,
            WaterEntry.date == entry_date
        ))
    )
    total_water = water_result.scalar() or 0
    
    return DailySummary(
        date=entry_date,
        total_calories=total_calories,
        total_proteins=total_proteins,
        total_fats=total_fats,
        total_carbs=total_carbs,
        total_water_ml=total_water,
        target_calories=current_user.target_calories,
        target_proteins=current_user.target_proteins,
        target_fats=current_user.target_fats,
        target_carbs=current_user.target_carbs,
        target_water_ml=current_user.target_water,
        entries=[FoodEntryResponse.model_validate(e) for e in entries]
    )


@router.get("/entries", response_model=List[FoodEntryResponse])
async def get_food_entries(
    start_date: Optional[date] = None,
    end_date: Optional[date] = None,
    limit: int = 100,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Get food entries for a date range"""
    query = select(FoodEntry).where(FoodEntry.user_id == current_user.id)
    
    if start_date:
        query = query.where(FoodEntry.date >= start_date)
    if end_date:
        query = query.where(FoodEntry.date <= end_date)
    
    query = query.order_by(FoodEntry.date.desc(), FoodEntry.created_at.desc()).limit(limit)
    
    result = await db.execute(query)
    return result.scalars().all()


@router.delete("/{entry_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_food_entry(
    entry_id: int,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Delete food entry"""
    result = await db.execute(
        select(FoodEntry).where(and_(
            FoodEntry.id == entry_id,
            FoodEntry.user_id == current_user.id
        ))
    )
    entry = result.scalar_one_or_none()
    
    if not entry:
        raise HTTPException(status_code=404, detail="Entry not found")
    
    await db.delete(entry)
    await db.commit()


@router.get("/search")
async def search_foods(
    q: str,
    category: Optional[str] = None,
    limit: int = 20
):
    """Search food database"""
    q_lower = q.lower()
    
    results = []
    for food in FOODS:
        if q_lower in food["name"].lower():
            if category and food.get("category") != category:
                continue
            results.append(food)
            if len(results) >= limit:
                break
    
    return results


@router.post("/recognize", response_model=PhotoRecognitionResponse)
async def recognize_food(
    request: PhotoRecognitionRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Recognize food from photo (AI feature)"""
    # TODO: Implement actual AI recognition
    # For now, return random suggestions from database
    import random
    
    sample_foods = random.sample(FOODS, min(3, len(FOODS)))
    
    suggestions = [
        FoodSuggestion(
            name=food["name"],
            emoji=food.get("emoji", "🍽️"),
            calories=food["calories"],
            proteins=food["proteins"],
            fats=food["fats"],
            carbs=food["carbs"],
            portion_grams=food.get("portion", 100),
            confidence=random.uniform(0.7, 0.95)
        )
        for food in sample_foods
    ]
    
    return PhotoRecognitionResponse(
        suggestions=suggestions,
        scans_remaining=5  # TODO: Check actual subscription
    )


