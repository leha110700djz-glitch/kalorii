"""
Database models for NutriScan Pro
"""
from datetime import datetime, date
from typing import Optional, List
from sqlalchemy import (
    Column, Integer, String, Float, Boolean, DateTime, Date, 
    ForeignKey, Text, Enum as SQLEnum
)
from sqlalchemy.orm import relationship
from enum import Enum

from db import Base


class EntryType(str, Enum):
    MANUAL = "manual"
    PHOTO = "photo"
    BARCODE = "barcode"


class SubscriptionPlan(str, Enum):
    FREE = "free"
    WEEKLY = "weekly"
    MONTHLY = "monthly"
    YEARLY = "yearly"


class Goal(str, Enum):
    LOSE = "lose"
    MAINTAIN = "maintain"
    GAIN = "gain"


class ActivityLevel(str, Enum):
    SEDENTARY = "sedentary"
    LIGHT = "light"
    MODERATE = "moderate"
    ACTIVE = "active"


class User(Base):
    __tablename__ = "users"
    
    id = Column(Integer, primary_key=True, index=True)
    email = Column(String(255), unique=True, nullable=False, index=True)
    name = Column(String(100), nullable=False)
    password_hash = Column(String(255), nullable=True)  # For email/password auth
    
    # Profile
    gender = Column(String(10), nullable=True)
    age = Column(Integer, nullable=True)
    weight = Column(Float, nullable=True)
    height = Column(Integer, nullable=True)
    goal = Column(String(20), nullable=True)  # lose, maintain, gain
    activity_level = Column(String(20), nullable=True)
    
    # Targets (calculated from profile)
    target_calories = Column(Integer, default=2000)
    target_proteins = Column(Integer, default=150)
    target_fats = Column(Integer, default=65)
    target_carbs = Column(Integer, default=250)
    target_water = Column(Integer, default=2000)
    
    # Status
    is_active = Column(Boolean, default=True)
    is_verified = Column(Boolean, default=False)
    
    # Timestamps
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
    
    # Relationships
    food_entries = relationship("FoodEntry", back_populates="user", cascade="all, delete-orphan")
    water_entries = relationship("WaterEntry", back_populates="user", cascade="all, delete-orphan")
    subscription = relationship("Subscription", back_populates="user", uselist=False, cascade="all, delete-orphan")


class FoodEntry(Base):
    __tablename__ = "food_entries"
    
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False, index=True)
    
    date = Column(Date, nullable=False, index=True)
    name = Column(String(255), nullable=False)
    emoji = Column(String(10), nullable=True)
    
    # Nutrition
    calories = Column(Float, nullable=False)
    proteins = Column(Float, nullable=False)
    fats = Column(Float, nullable=False)
    carbs = Column(Float, nullable=False)
    
    # Portion
    portion_grams = Column(Float, nullable=False)
    
    # Type
    entry_type = Column(String(20), default="manual")
    meal_type = Column(String(20), nullable=True)  # breakfast, lunch, dinner, snack
    
    # Timestamps
    created_at = Column(DateTime, default=datetime.utcnow)
    
    # Relationships
    user = relationship("User", back_populates="food_entries")


class WaterEntry(Base):
    __tablename__ = "water_entries"
    
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False, index=True)
    
    date = Column(Date, nullable=False, index=True)
    amount_ml = Column(Integer, nullable=False)
    
    created_at = Column(DateTime, default=datetime.utcnow)
    
    user = relationship("User", back_populates="water_entries")


class Subscription(Base):
    __tablename__ = "subscriptions"
    
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), unique=True, nullable=False)
    
    plan = Column(String(20), default="free")
    is_active = Column(Boolean, default=False)
    
    # Limits
    photo_scans_limit = Column(Integer, default=5)
    photo_scans_used = Column(Integer, default=0)
    
    # Dates
    started_at = Column(DateTime, nullable=True)
    expires_at = Column(DateTime, nullable=True)
    
    # Payment
    payment_id = Column(String(255), nullable=True)
    payment_provider = Column(String(50), nullable=True)
    
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
    
    user = relationship("User", back_populates="subscription")



