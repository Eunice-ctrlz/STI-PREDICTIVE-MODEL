# Stage 1: build the React frontend so Django can serve it from the same domain.
FROM node:22-alpine AS frontend-builder

WORKDIR /frontend
COPY sti-frontend/package.json sti-frontend/package-lock.json ./
RUN npm ci
COPY sti-frontend/ .
RUN npm run build

# Stage 2: Django backend (Render, Docker Hub image, or docker-compose).
FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

# GeoDjango libraries: PostGIS in production, SpatiaLite as the local fallback.
RUN apt-get update && apt-get install -y --no-install-recommends \
    gdal-bin \
    libgdal-dev \
    libgeos-dev \
    libproj-dev \
    libspatialite-dev \
    libsqlite3-mod-spatialite \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# CPU-only PyTorch first so sentence-transformers doesn't pull multi-GB CUDA wheels.
COPY requirements.txt .
RUN pip install --upgrade pip \
    && pip install --index-url https://download.pytorch.org/whl/cpu torch \
    && pip install -r requirements.txt

COPY . .
COPY --from=frontend-builder /frontend/dist /app/frontend_dist

RUN mkdir -p /app/media/models /app/media/uploads \
    && python manage.py collectstatic --noinput

EXPOSE 8000

# Render injects $PORT; elsewhere default to 8000.
CMD ["sh", "-c", "python manage.py migrate --noinput && gunicorn config.wsgi:application --bind 0.0.0.0:${PORT:-8000} --workers 2 --timeout 120"]
