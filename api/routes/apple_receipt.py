from fastapi import APIRouter
from pydantic import BaseModel
import httpx

router = APIRouter()


class ReceiptRequest(BaseModel):
    receipt_data: str  # Base64 encoded App Store receipt


class ReceiptResponse(BaseModel):
    is_valid: bool
    product_id: str | None = None
    expires_date: str | None = None


@router.post("/verify-receipt", response_model=ReceiptResponse)
async def verify_apple_receipt(request: ReceiptRequest):
    """
    Verify an Apple App Store receipt.
    In production, this validates with Apple's servers.
    """
    # Apple verification endpoints
    # Production: https://buy.itunes.apple.com/verifyReceipt
    # Sandbox: https://sandbox.itunes.apple.com/verifyReceipt

    verify_url = "https://buy.itunes.apple.com/verifyReceipt"
    sandbox_url = "https://sandbox.itunes.apple.com/verifyReceipt"

    payload = {"receipt-data": request.receipt_data}

    try:
        async with httpx.AsyncClient(timeout=15) as client:
            resp = await client.post(verify_url, json=payload)
            data = resp.json()

            # Status 21007 means sandbox receipt sent to production
            if data.get("status") == 21007:
                resp = await client.post(sandbox_url, json=payload)
                data = resp.json()

            if data.get("status") == 0:
                # Valid receipt
                latest = data.get("latest_receipt_info", [{}])
                if latest:
                    info = latest[-1] if isinstance(latest, list) else latest
                    return ReceiptResponse(
                        is_valid=True,
                        product_id=info.get("product_id"),
                        expires_date=info.get("expires_date"),
                    )

            return ReceiptResponse(is_valid=False)

    except Exception:
        return ReceiptResponse(is_valid=False)
