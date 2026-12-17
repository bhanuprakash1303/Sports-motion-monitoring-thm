# Backend image: FastAPI + Uvicorn.
#
# Entry point verified against backend/api/main.py -- `app = FastAPI(...)`,
# routers mounted under /api/v1. Health check uses the existing
# GET /api/v1/health endpoint (backend/api/routes_live.py).
#
# python:3.11-slim matches requirements-python = ">=3.11" in pyproject.toml.
# numpy/pandas/scipy/scikit-learn all ship manylinux wheels for this base,
# so no compiler toolchain is needed -- kept single-stage deliberately.

FROM python:3.11-slim

WORKDIR /app

# Install dependencies first so this layer is cached across code changes.
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY backend ./backend
COPY configs ./configs

# Storage paths are created on demand by the app (RawDataStore,
# SessionRepository), but data/ is where the ./data bind mount lands --
# pre-creating it (and its subfolders) avoids the app's first write
# racing directory creation, and gives the non-root user below a
# directory it's guaranteed to already own.
RUN mkdir -p data/raw data/processed data/sessions data/features data/experiments

# Run as a non-root user. UID 1000 matches the default first user on most
# Linux hosts, which keeps bind-mount permissions simple in the common
# case; Docker Desktop (Mac/Windows) bind mounts don't enforce UID
# matching at all.
RUN groupadd --gid 1000 appuser && useradd --uid 1000 --gid appuser --no-create-home appuser \
    && chown -R appuser:appuser /app
USER appuser

EXPOSE 8000

# GET /api/v1/health -> {"status": "ok"}. No extra packages installed for
# this -- urllib is stdlib, avoiding a curl/wget dependency in the image.
HEALTHCHECK --interval=10s --timeout=5s --start-period=10s --retries=5 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8000/api/v1/health', timeout=3)" || exit 1

# No --reload: this is the production-style container. Local development
# still uses `uvicorn backend.api.main:app --reload` directly (see README).
CMD ["uvicorn", "backend.api.main:app", "--host", "0.0.0.0", "--port", "8000"]
