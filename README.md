# THM | Sports Motion Monitoring

**Multi-IMU Acquisition, Signal Processing and Movement Analysis** — an independent student research platform that
collects inertial data from an Arduino + MPU6050 rig and an iPhone, stores it unmodified, processes it, and shows it
in a live dashboard and a research dashboard.

> **Security statement.** This application is intended for local research, development and demonstration. Authentication
> has intentionally been removed. Do not expose this deployment publicly or use it to process sensitive personal data
> without implementing appropriate security controls.

> **Independence notice.** This is a student project. It is not an official product of, and is not endorsed or
> supported by, Technische Hochschule Mittelhessen (THM). The THM logo (`Thm_kit/thm.png`) is used unmodified for
> identification of the academic context only; it is a THM trademark — obtain THM's permission before redistributing it
> or publishing this repository.

![Live dashboard](docs/images/live-dashboard.png)
*Live Dashboard with no hardware connected: it shows "No data" rather than invented readings.*

## 1. Research motivation and problem statement
Wearable inertial measurement units (IMUs) are a low-cost way to quantify movement in sport, but low-cost hardware raises
open engineering questions: what sampling rate and timing quality can a cheap Wi-Fi microcontroller actually deliver, how
trustworthy is each processing stage, and how do consumer-phone sensors compare? This project builds an
end-to-end, inspectable pipeline to study those questions honestly, separating what is *implemented* from what is
*validated*.

## 2. Objectives
1. Acquire multi-IMU data from an Arduino UNO WiFi Rev2 over HTTP, with sequence numbers to measure packet loss.
2. Accept iPhone IMU data (Sensor Logger HTTP Push / CSV) as a separate, parallel source.
3. Keep raw data immutable; derive everything else.
4. Provide validation, calibration, filtering, segmentation, feature extraction and movement analytics.
5. Visualise live signals and recorded experiments, with explicit validation labels.

## 3. Main capabilities
- Live dashboard (WebSocket with REST fallback): Arduino and iPhone status, sampling rates, accelerometer/gyroscope charts.
- Session management (create/start/stop), acquisition-quality health reports (rate, jitter, gaps, duplicates).
- Offline pipeline: bias calibration, zero-phase Butterworth filtering, peak-based repetition detection, time/frequency
  features, bilateral symmetry, rule-based technique indicators, session analytics.
- Research dashboard over recorded iPhone datasets (data quality, calibration sanity, filtering, repetitions, figures).
- Swagger API documentation, pytest suite, one-command Docker start.

## 4. Architecture overview
```mermaid
flowchart LR
    MPU[MPU6050 x2] --> ARD[Arduino UNO WiFi Rev2]
    ARD -- "HTTP POST /api/v1/imu" --> API
    PH[iPhone Sensor Logger] -- "HTTP Push /api/v1/iphone/imu" --> API
    subgraph FastAPI :8000
      API[REST API] --> RAW[(Raw files<br/>data/raw)]
      RAW --> PROC[Processing pipeline] --> DER[(Derived<br/>data/processed)]
      API --> WS[WebSocket /ws/live]
    end
    WS --> UI
    API --> UI[React + Vite dashboard :8080<br/>Live · Research · Sessions/Data]
```
Details: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## 5. Technology stack
Python 3.11 · FastAPI · Uvicorn · pandas/NumPy/SciPy · scikit-learn (lazy, ML scaffolding) · matplotlib (figures) ·
React 19 · Vite · TypeScript · Recharts · Nginx · Docker Compose · Arduino C++ (`WiFiNINA`, `SoftwareWire`) · pytest.

## 6. Requirements
**Hardware (optional — the app runs without it):** Arduino UNO WiFi Rev2; 1–2 MPU6050 breakouts (the current rig has 2;
the historical design had 4); jumper wires; USB cable; optionally an iPhone with *Sensor Logger*. All devices on the same
Wi-Fi as the computer.
**Software:** Docker Desktop with Compose v2 (recommended) — or Python 3.11+ and Node.js 20+; Arduino IDE for firmware.

## 7. Quick start
```bash
git clone <repository-url> && cd sports-motion-monitoring
docker compose up --build
```
| | URL |
|---|---|
| Dashboard | http://localhost:8080 |
| Backend | http://localhost:8000 |
| API docs (Swagger) | http://localhost:8000/api/v1/docs |

Stop: `docker compose down`. Data persists in `./data`. No `.env` required. Full guide, including development without
Docker: [docs/GETTING_STARTED.md](docs/GETTING_STARTED.md).

**Two modes.** *Software/demo mode*: explore the recorded experimental datasets shipped in `data/` with no hardware.
*Hardware mode*: connect the Arduino and/or iPhone (below). The app never fabricates live data; synthetic sessions
(`scripts/create_mock_session.py`) are explicitly flagged **MOCK**.

## 8. API
REST under `/api/v1`, WebSocket at `/ws/live`, interactive docs at `/api/v1/docs`.
Reference: [docs/API_REFERENCE.md](docs/API_REFERENCE.md).

## 9. Hardware setup and Arduino configuration
Current rig: **2 × MPU6050 on one software-I²C bus** — SDA D2, SCL D3, IMU1 = 0x68 (AD0 low), IMU2 = 0x69 (AD0 high).
(Historical 4-IMU, two-bus design and the reasons for it: [docs/HARDWARE_AND_FIRMWARE.md](docs/HARDWARE_AND_FIRMWARE.md).)

1. `cd firmware/arduino/imu_streamer && cp config.example.h config.h`
2. Set Wi-Fi name/password and `CFG_SERVER_IP` = **your computer's LAN IP** (not `localhost`). Find it: macOS
   `ipconfig getifaddr en0`, Linux `hostname -I`, Windows `ipconfig`. `config.h` is git-ignored.
3. Flash with the Arduino IDE (libraries `WiFiNINA`, `SoftwareWire`), Serial Monitor at 9600 baud.
4. In the dashboard start a session (*Sessions / Data → New experiment*); the Arduino begins sampling within ~3 s.

## 10. iPhone Sensor Logger setup
Push URL: `http://<LAN-IP>:8000/api/v1/iphone/imu` (accelerometer + gyroscope enabled, optional gravity/orientation).
Add `?session_id=<id>` to target a session. Never use `localhost` on the phone. See
[docs/GETTING_STARTED.md](docs/GETTING_STARTED.md#7-send-iphone-data-sensor-logger).

## 11. Data processing pipeline
Raw → validation → calibration → filtering → segmentation → features → movement analysis → session analytics.
Raw data is never overwritten. Explained, with the maths, in [docs/DATA_PROCESSING.md](docs/DATA_PROCESSING.md).

## 12. Dataset structure
`data/sessions/*.json` (metadata) · `data/raw/<session>/imu_data.jsonl` (Arduino raw) · `data/raw/iphone/<dataset>/*.csv`
(recorded iPhone datasets, committed samples) · `data/raw/iphone_http/…` (HTTP-push streams) ·
`data/datasets/*.json` · `data/processed/**` (derived). Original CSV exports are in `Ex_data/`. Only the two small
recorded iPhone datasets are meant to be committed; everything else under `data/` is local (see `.gitignore`).
Layout details: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md#storage).

## 13. Testing
```bash
python3 -m venv .venv && source .venv/bin/activate && pip install -r requirements-dev.txt
python -m pytest -q                                   # 233 passed at the time of the last cleanup
cd frontend/react-dashboard && npm install && npm run lint && npm run build
```
No frontend unit tests exist. See [docs/PROJECT_STATUS.md](docs/PROJECT_STATUS.md) for what is and is not verified.

## 14. Troubleshooting
| Symptom | Fix |
|---|---|
| Port already in use | `BACKEND_PORT=8001 FRONTEND_PORT=8081 docker compose up --build` |
| "Backend unreachable" | `docker compose ps` / `docker compose logs backend` |
| Arduino/iPhone can't connect | Use the computer's LAN IP, same network, allow port 8000 in the firewall; check `http://<LAN-IP>:8000/api/v1/health` from another device |
| Arduino connected, no data | Start a session first — the firmware only samples while a session is active |
| iPhone 422 | See `data/raw/iphone_http/_diagnostics.log` |
More in [docs/GETTING_STARTED.md](docs/GETTING_STARTED.md#10-troubleshooting).

## 15. Known limitations
Arduino rates of 8.65 Hz / 7.75 Hz were measured against a 10 Hz target before the firmware was restructured; the
restructured firmware is not hardware-validated. Arduino values are raw counts with no unit conversion. Single-process
state. Few, single-subject recordings. Config files and the session form still reflect the 4-IMU rig. Full list:
[docs/LLM_CONTEXT.md §15](docs/LLM_CONTEXT.md).

## 16. Research status and validation boundaries
Acquisition, ingestion, storage, API, and the arithmetic of filtering/feature extraction are tested. Repetition counting,
segmentation, technique indicators, symmetry and session analytics are **unvalidated prototypes** (no ground truth).
**Not implemented:** sensor fusion, trained machine learning, cross-source (Arduino vs iPhone) comparison.
This is not a medical, clinical or injury-risk tool. See [docs/PROJECT_STATUS.md](docs/PROJECT_STATUS.md).

## 17. Future development
Hardware re-validation of the firmware; unit conversion and accelerometer calibration; annotated ground truth;
multi-subject/placement studies; orientation estimation; labelled dataset → ML; automated frontend tests.

## 18. Documentation map
[Getting started](docs/GETTING_STARTED.md) · [Architecture](docs/ARCHITECTURE.md) ·
[Hardware & firmware](docs/HARDWARE_AND_FIRMWARE.md) · [Data processing](docs/DATA_PROCESSING.md) ·
[API](docs/API_REFERENCE.md) · [Project status](docs/PROJECT_STATUS.md) · [LLM context](docs/LLM_CONTEXT.md) ·
[CLAUDE.md](CLAUDE.md) · [Experiment reports](docs/results/README.md)

## 19. Academic attribution, third-party licences and AI assistance
- Third-party software: FastAPI, Uvicorn, Pydantic, NumPy, pandas, SciPy, scikit-learn, matplotlib, PyYAML (BSD/MIT-style);
  React, Vite, Recharts (MIT); Nginx (BSD-2); Arduino libraries `WiFiNINA` (LGPL) and `SoftwareWire`. Check each
  package's licence before redistribution.
- *Sensor Logger* (iOS app) produced the iPhone data; it is a third-party app not affiliated with this project.
- The THM logo belongs to Technische Hochschule Mittelhessen (see the independence notice).
- Recorded datasets contain one participant's motion data; do not republish without consent.
- AI assistance: parts of the code, tests, UI restyling and documentation were produced with AI coding assistants
  (Claude Code, among others) and reviewed by the author.
- **Licence:** no `LICENSE` file has been added yet — the copyright holder, the permission to use the THM logo, and
  dataset licensing must be decided by the author (and supervising institution) first. Until then, all rights are reserved.
