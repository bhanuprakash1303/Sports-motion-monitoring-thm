# CLAUDE.md

THM Multi-IMU Sports Motion Monitoring platform (Arduino + MPU6050 / iPhone → FastAPI → React). Independent student
research project; no authentication by design.

**Before changing anything, read [docs/LLM_CONTEXT.md](docs/LLM_CONTEXT.md)**, then the relevant doc:
[ARCHITECTURE](docs/ARCHITECTURE.md), [API_REFERENCE](docs/API_REFERENCE.md), [DATA_PROCESSING](docs/DATA_PROCESSING.md),
[HARDWARE_AND_FIRMWARE](docs/HARDWARE_AND_FIRMWARE.md), [PROJECT_STATUS](docs/PROJECT_STATUS.md).

## Commands
```bash
docker compose up --build                       # app: http://localhost:8080 · API docs: http://localhost:8000/api/v1/docs
docker compose down
python3 -m venv .venv && source .venv/bin/activate && pip install -r requirements-dev.txt
python -m pytest -q                             # backend tests
uvicorn backend.api.main:app --reload --port 8000
cd frontend/react-dashboard && npm install && npm run dev      # :5173, proxies to :8000
cd frontend/react-dashboard && npm run lint && npm run build   # tsc -b + vite build
```

## Rules
- Inspect source before proposing changes; never assume an endpoint, schema or result exists. Never invent test results.
- Never modify or delete raw data (`data/raw/**`, `Ex_data/`); processing writes derived files to `data/processed/`.
- Keep API contracts and the Arduino `POST /api/v1/imu` / `GET /api/v1/device/config` behaviour stable.
- Do not add authentication, MQTT, a database or new dependencies without a demonstrated need. Don't commit secrets
  (`firmware/.../config.h`, `.env`).
- Keep implemented / verified / prototype / future distinctions honest in code comments, UI text and docs.
- Run `pytest` after backend changes, `npm run lint && npm run build` after frontend changes; update docs when
  architecture or APIs change.
