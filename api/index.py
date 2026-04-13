"""
FastAPI application entry point for Vercel
"""
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from contextlib import asynccontextmanager

# Fixed imports - relative instead of absolute
from db import init_db
from seed import seed_test_users
from routes import auth, food, water, analytics, subscription, user
from routes import recognize_food
from routes import ai_chat, label_scan, apple_receipt


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Startup: Initialize database
    init_db()
    seed_test_users()
    yield
    # Shutdown: cleanup if needed
    pass


app = FastAPI(
    title="Kalorii API",
    description="AI-powered calorie counter API for Russian market",
    version="1.0.0",
    lifespan=lifespan
)

# CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # In production, specify exact origins
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Include routers
app.include_router(auth.router, prefix="/api/auth", tags=["auth"])
app.include_router(food.router, prefix="/api/food", tags=["food"])
app.include_router(water.router, prefix="/api/water", tags=["water"])
app.include_router(analytics.router, prefix="/api/analytics", tags=["analytics"])
app.include_router(subscription.router, prefix="/api/subscription", tags=["subscription"])
app.include_router(user.router, prefix="/api/user", tags=["user"])
app.include_router(recognize_food.router, prefix="/api", tags=["ai"])
app.include_router(ai_chat.router, prefix="/api/ai", tags=["ai"])
app.include_router(label_scan.router, prefix="/api", tags=["scan"])
app.include_router(apple_receipt.router, prefix="/api/apple", tags=["apple"])


@app.get("/")
async def root():
    return {"message": "Kalorii API", "version": "1.0.0"}


@app.get("/api/health")
async def health():
    return {"status": "ok"}


# For Vercel serverless
handler = app


# For local development with uvicorn
if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=5000)


