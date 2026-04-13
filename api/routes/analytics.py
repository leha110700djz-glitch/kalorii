"""
Analytics routes
"""
from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func, and_
from datetime import date, timedelta
from typing import List

from db import get_db
from models import User, FoodEntry, WaterEntry
from schemas import AnalyticsSummary, TrendData, WeeklySummary
from auth import get_current_user

router = APIRouter()


@router.get("/summary", response_model=AnalyticsSummary)
async def get_analytics_summary(
    days: int = 30,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Get analytics summary for the past N days"""
    end_date = date.today()
    start_date = end_date - timedelta(days=days)
    
    # Get all food entries for the period
    result = await db.execute(
        select(FoodEntry)
        .where(and_(
            FoodEntry.user_id == current_user.id,
            FoodEntry.date >= start_date,
            FoodEntry.date <= end_date
        ))
        .order_by(FoodEntry.date)
    )
    entries = result.scalars().all()
    
    # Group by date
    daily_data = {}
    for entry in entries:
        d = entry.date.isoformat()
        if d not in daily_data:
            daily_data[d] = {"calories": 0, "proteins": 0, "fats": 0, "carbs": 0}
        daily_data[d]["calories"] += entry.calories
        daily_data[d]["proteins"] += entry.proteins
        daily_data[d]["fats"] += entry.fats
        daily_data[d]["carbs"] += entry.carbs
    
    # Calculate averages
    total_days = len(daily_data)
    if total_days > 0:
        avg_calories = sum(d["calories"] for d in daily_data.values()) / total_days
        avg_proteins = sum(d["proteins"] for d in daily_data.values()) / total_days
        avg_fats = sum(d["fats"] for d in daily_data.values()) / total_days
        avg_carbs = sum(d["carbs"] for d in daily_data.values()) / total_days
    else:
        avg_calories = avg_proteins = avg_fats = avg_carbs = 0
    
    # Build trends data
    dates = sorted(daily_data.keys())
    trends = TrendData(
        dates=dates,
        calories=[daily_data[d]["calories"] for d in dates],
        proteins=[daily_data[d]["proteins"] for d in dates],
        fats=[daily_data[d]["fats"] for d in dates],
        carbs=[daily_data[d]["carbs"] for d in dates]
    )
    
    # Weekly breakdown
    weekly = []
    current_date = start_date
    while current_date <= end_date:
        week_end = min(current_date + timedelta(days=6), end_date)
        week_entries = [e for e in entries if current_date <= e.date <= week_end]
        
        if week_entries:
            week_days = len(set(e.date for e in week_entries))
            weekly.append({
                "week_start": current_date.isoformat(),
                "week_end": week_end.isoformat(),
                "avg_calories": sum(e.calories for e in week_entries) / max(week_days, 1),
                "avg_proteins": sum(e.proteins for e in week_entries) / max(week_days, 1),
                "avg_fats": sum(e.fats for e in week_entries) / max(week_days, 1),
                "avg_carbs": sum(e.carbs for e in week_entries) / max(week_days, 1),
                "days_tracked": week_days
            })
        
        current_date += timedelta(days=7)
    
    return AnalyticsSummary(
        total_days_tracked=total_days,
        avg_daily_calories=round(avg_calories, 1),
        avg_daily_proteins=round(avg_proteins, 1),
        avg_daily_fats=round(avg_fats, 1),
        avg_daily_carbs=round(avg_carbs, 1),
        trends=trends,
        weekly=weekly
    )


@router.get("/streaks")
async def get_streaks(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Get tracking streaks"""
    # Get all unique dates with entries
    result = await db.execute(
        select(func.distinct(FoodEntry.date))
        .where(FoodEntry.user_id == current_user.id)
        .order_by(FoodEntry.date.desc())
    )
    dates = [row[0] for row in result.fetchall()]
    
    if not dates:
        return {
            "current_streak": 0,
            "longest_streak": 0,
            "total_days": 0
        }
    
    # Calculate current streak
    current_streak = 0
    today = date.today()
    check_date = today
    
    for d in dates:
        if d == check_date:
            current_streak += 1
            check_date -= timedelta(days=1)
        elif d < check_date:
            break
    
    # Calculate longest streak
    longest_streak = 0
    streak = 0
    prev_date = None
    
    for d in sorted(dates):
        if prev_date is None or (d - prev_date).days == 1:
            streak += 1
        else:
            longest_streak = max(longest_streak, streak)
            streak = 1
        prev_date = d
    
    longest_streak = max(longest_streak, streak)
    
    return {
        "current_streak": current_streak,
        "longest_streak": longest_streak,
        "total_days": len(dates)
    }


