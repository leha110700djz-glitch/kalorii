"""
Water tracking routes
"""
from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func, and_
from datetime import date
from typing import List

from db import get_db
from models import User, WaterEntry
from schemas import WaterEntryCreate, WaterEntryResponse
from auth import get_current_user

router = APIRouter()


@router.post("", response_model=WaterEntryResponse, status_code=status.HTTP_201_CREATED)
async def add_water(
    entry: WaterEntryCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Add water entry"""
    entry_date = entry.date or date.today()
    
    water_entry = WaterEntry(
        user_id=current_user.id,
        date=entry_date,
        amount_ml=entry.amount_ml
    )
    
    db.add(water_entry)
    await db.commit()
    await db.refresh(water_entry)
    
    return water_entry


@router.get("/daily/{entry_date}")
async def get_daily_water(
    entry_date: date,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Get daily water total"""
    result = await db.execute(
        select(func.sum(WaterEntry.amount_ml))
        .where(and_(
            WaterEntry.user_id == current_user.id,
            WaterEntry.date == entry_date
        ))
    )
    total = result.scalar() or 0
    
    return {
        "date": entry_date,
        "total_ml": total,
        "target_ml": current_user.target_water,
        "percentage": round(total / current_user.target_water * 100, 1) if current_user.target_water > 0 else 0
    }


@router.get("/entries", response_model=List[WaterEntryResponse])
async def get_water_entries(
    start_date: date = None,
    end_date: date = None,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Get water entries"""
    query = select(WaterEntry).where(WaterEntry.user_id == current_user.id)
    
    if start_date:
        query = query.where(WaterEntry.date >= start_date)
    if end_date:
        query = query.where(WaterEntry.date <= end_date)
    
    query = query.order_by(WaterEntry.date.desc(), WaterEntry.created_at.desc())
    
    result = await db.execute(query)
    return result.scalars().all()


