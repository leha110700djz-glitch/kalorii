from fastapi import APIRouter
from pydantic import BaseModel

from services.vision_recognizer import scan_label_via_vision, vision_available

router = APIRouter()


class LabelScanRequest(BaseModel):
    image: str  # base64 encoded image


class LabelScanResponse(BaseModel):
    name: str
    calories: float
    proteins: float
    fats: float
    carbs: float
    portion: int
    confidence: int
    category: str


@router.post("/scan-label", response_model=LabelScanResponse)
async def scan_label(request: LabelScanRequest):
    """Scan nutrition label from image using Vision API (Groq/Gemini/OpenAI)."""
    if vision_available():
        result = await scan_label_via_vision(request.image)
        if result and result.get("confidence", 0) > 0:
            return LabelScanResponse(
                name=result.get("name", "Продукт"),
                calories=result.get("calories", 0),
                proteins=result.get("proteins", 0),
                fats=result.get("fats", 0),
                carbs=result.get("carbs", 0),
                portion=result.get("portion", 100),
                confidence=result.get("confidence", 0),
                category=result.get("category", "other"),
            )

    return LabelScanResponse(
        name="Не удалось прочитать этикетку",
        calories=0, proteins=0, fats=0, carbs=0,
        portion=100, confidence=0, category="other",
    )
