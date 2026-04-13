# Multi-stage build for API
FROM python:3.11-slim as api-builder

WORKDIR /app

# Install dependencies
COPY api/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy API code
COPY api/ ./api/

# Production stage
FROM python:3.11-slim

WORKDIR /app

# Copy installed packages and code
COPY --from=api-builder /usr/local/lib/python3.11/site-packages /usr/local/lib/python3.11/site-packages
COPY --from=api-builder /usr/local/bin /usr/local/bin
COPY api/ ./api/
COPY food_yolov8.pt ./food_yolov8.pt

# Expose port
EXPOSE 8000

# Run API
CMD ["uvicorn", "api.index:app", "--host", "0.0.0.0", "--port", "8000"]


