FROM node:22-alpine AS frontend-builder

WORKDIR /frontend
COPY sti-frontend/package.json sti-frontend/package-lock.json ./
RUN npm ci
COPY sti-frontend/ .
RUN npm run build

FROM python:3.14-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

WORKDIR /app

# Install system dependencies for GeoDjango (GDAL, GEOS, PROJ, SpatiaLite)
RUN apt-get update && apt-get install -y --no-install-recommends \
    binutils \
    build-essential \
    gdal-bin \
    libgdal-dev \
    libgeos-dev \
    libproj-dev \
    libsqlite3-mod-spatialite \
    && rm -rf /var/lib/apt/lists/*

# Install CPU-only PyTorch first so sentence-transformers doesn't pull large CUDA wheels,
# then install project dependencies and gunicorn for production serving.
COPY requirements.txt .
RUN pip install --upgrade pip \
    && pip install --index-url https://download.pytorch.org/whl/cpu torch \
    && pip install -r requirements.txt \
    && pip install gunicorn

RUN pip install whitenoise

# Copy backend source and built frontend bundle
COPY . .
COPY --from=frontend-builder /frontend/dist /app/frontend_dist

# Ensure runtime directories exist and collect static files
RUN mkdir -p /app/media/models /app/media/uploads /app/media/chroma /app/media/knowledge \
    && python manage.py collectstatic --noinput

EXPOSE 8000

CMD ["sh", "-c", "python manage.py migrate --noinput && gunicorn config.wsgi:application --bind 0.0.0.0:8000 --workers 2 --timeout 300"]
