from fastapi import APIRouter
from pydantic import BaseModel
import base64
import re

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
    """
    Scan nutrition label from image.
    In production, this would use OCR (Tesseract/Google Vision).
    For now, returns a placeholder response.
    """
    # TODO: Integrate OCR service for label text extraction
    # The image is base64 encoded and can be decoded for OCR processing
    # image_bytes = base64.b64decode(request.image)

    # Placeholder: return default values indicating OCR not yet configured
    return LabelScanResponse(
        name="Продукт (этикетка)",
        calories=0,
        proteins=0,
        fats=0,
        carbs=0,
        portion=100,
        confidence=0,
        category="other"
    )
