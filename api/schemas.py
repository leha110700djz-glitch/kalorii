"""
Pydantic schemas for API requests/responses
"""
from pydantic import BaseModel, EmailStr, Field
from typing import Optional, List
from datetime import date, datetime


# Auth Schemas
class UserRegister(BaseModel):
    email: EmailStr
    name: str = Field(..., min_length=2, max_length=100)
    password: str = Field(..., min_length=6)


class UserLogin(BaseModel):
    email: EmailStr
    password: str


class Token(BaseModel):
    access_token: str
    token_type: str = "bearer"


class UserProfile(BaseModel):
    id: int
    email: str
    name: str
    gender: Optional[str] = None
    age: Optional[int] = None
    weight: Optional[float] = None
    height: Optional[int] = None
    goal: Optional[str] = None
    activity_level: Optional[str] = None
    target_calories: int = 2000
    target_proteins: int = 150
    target_fats: int = 65
    target_carbs: int = 250
    target_water: int = 2000
    is_verified: bool = False
    is_premium: bool = False
    created_at: Optional[datetime] = None
    
    class Config:
        from_attributes = True


class UserProfileUpdate(BaseModel):
    name: Optional[str] = None
    gender: Optional[str] = None
    age: Optional[int] = None
    weight: Optional[float] = None
    height: Optional[int] = None
    goal: Optional[str] = None
    activity_level: Optional[str] = None


# Food Schemas
class FoodEntryCreate(BaseModel):
    name: str
    emoji: Optional[str] = None
    calories: float = Field(..., gt=0)
    proteins: float = Field(..., ge=0)
    fats: float = Field(..., ge=0)
    carbs: float = Field(..., ge=0)
    portion_grams: float = Field(..., gt=0)
    entry_type: str = "manual"
    meal_type: Optional[str] = None
    date: Optional[date] = None


class FoodEntryResponse(BaseModel):
    id: int
    user_id: int
    date: date
    name: str
    emoji: Optional[str] = None
    calories: float
    proteins: float
    fats: float
    carbs: float
    portion_grams: float
    entry_type: str
    meal_type: Optional[str] = None
    created_at: datetime
    
    class Config:
        from_attributes = True


class DailySummary(BaseModel):
    date: date
    total_calories: float = 0
    total_proteins: float = 0
    total_fats: float = 0
    total_carbs: float = 0
    entries_count: int = 0
    entries: List[FoodEntryResponse] = []


class PhotoRecognitionRequest(BaseModel):
    image_base64: str


class FoodSuggestion(BaseModel):
    name: str
    emoji: Optional[str] = None
    calories_per_100g: float
    proteins_per_100g: float
    fats_per_100g: float
    carbs_per_100g: float


class PhotoRecognitionResponse(BaseModel):
    suggestions: List[FoodSuggestion]
    confidence: float


# Water Schemas
class WaterEntryCreate(BaseModel):
    amount_ml: int = Field(..., gt=0)
    date: Optional[date] = None


class WaterEntryResponse(BaseModel):
    id: int
    user_id: int
    date: date
    amount_ml: int
    created_at: datetime
    
    class Config:
        from_attributes = True


class DailyWaterSummary(BaseModel):
    date: date
    total_ml: int = 0
    entries: List[WaterEntryResponse] = []


# Analytics Schemas
class TrendData(BaseModel):
    dates: List[str]
    calories: List[float]
    proteins: List[float]
    fats: List[float]
    carbs: List[float]


class WeeklySummary(BaseModel):
    week_start: str
    week_end: str
    avg_calories: float
    avg_proteins: float
    avg_fats: float
    avg_carbs: float
    days_tracked: int


class AnalyticsSummary(BaseModel):
    total_days_tracked: int
    avg_daily_calories: float
    avg_daily_proteins: float
    avg_daily_fats: float
    avg_daily_carbs: float
    trends: TrendData
    weekly: List[WeeklySummary]


# Subscription Schemas
class SubscriptionStatus(BaseModel):
    plan: str
    is_active: bool
    scans_remaining: int
    expires_at: Optional[datetime] = None


class CreatePayment(BaseModel):
    plan: str  # weekly, monthly, yearly
    return_url: str


class PaymentResponse(BaseModel):
    payment_id: str
    confirmation_url: str
    amount: float

