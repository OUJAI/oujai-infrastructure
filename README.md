# OUJAI — Infrastructure, Docker Compose, Mosquitto & GitHub Bootstrap (`oujai-infrastructure`)

## 1. Project Name and Summary
**`oujai-infrastructure`** provides the reproducible multi-container local orchestration (`Docker Compose`), Eclipse Mosquitto 2.x MQTT broker configuration, health-check scripts, reusable GitHub Actions CI workflows, and the automated GitHub CLI (`gh`) organization/repository bootstrap script for **OUJAI — Hospital Digital Twin**.

## 2. Purpose and Responsibilities
- Orchestrate PostgreSQL 16, Eclipse Mosquitto 2.x, `oujai-backend`, `oujai-iot-simulator`, and `oujai-web` using a single `docker-compose.yml` file.
- Provide the Mosquitto broker configuration (`mosquitto/config/mosquitto.conf`).
- Provide reusable GitHub Actions workflow templates (`workflows/`) for Python (`pytest`), Node/TypeScript (`vitest`), and Flutter (`flutter test`).
- Provide `scripts/bootstrap_oujai_github.sh` to automatically create and configure all 8 private repositories under `https://github.com/oujai` once the organization is created.

## 3. Scope and Explicit Exclusions
- **In Scope:** `docker-compose.yml`, `mosquitto.conf`, `.env.example`, health-check script, GitHub Actions YAML templates, and `gh` CLI automation script.
- **Explicit Exclusions:** No Kubernetes (`k8s`) manifests, no Redis containers, no microservices service-mesh, and no production cloud secrets.

## 4. Primary Owner and Supporting Contributors
- **Primary Owner:** Member 1 — IT Student (`<GITHUB_USERNAME_IT>`)
- **Supporting Contributors:**
  - Member 2 — DS-1 (`<GITHUB_USERNAME_DS1>`): Mosquitto & simulator container wiring

## 5. Technology Stack and Prerequisites
- Docker Engine 25+ & Docker Compose v2.24+
- Eclipse Mosquitto 2.0+
- PostgreSQL 16-alpine
- GitHub CLI (`gh` 2.45+) for running `scripts/bootstrap_oujai_github.sh`

## 6. Installation and Setup Instructions
```bash
git clone https://github.com/oujai/oujai-infrastructure.git
cd oujai-infrastructure
cp .env.example .env
```

## 7. Required Environment Variables
See [`.env.example`](./.env.example):
- `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB`, `POSTGRES_PORT`
- `MQTT_PORT` (`1883`)
- `BACKEND_PORT` (`8000`)
- `WEB_PORT` (`5173`)

## 8. Exact Commands to Run the Repository Locally
Validate the Docker Compose file and start the infrastructure services (PostgreSQL + Mosquitto):
```bash
docker compose config
docker compose up -d postgres mosquitto
```
When all sibling repositories are cloned in the parent workspace directory (`../oujai-backend`, `../oujai-web`, `../oujai-iot-simulator`), bring up the entire stack:
```bash
docker compose --profile fullstack up --build
```

## 9. Expected Successful Startup Result
- `oujai-postgres` passes its `pg_isready` health check on port `5432`.
- `oujai-mosquitto` listens on port `1883`.
- Running `./scripts/healthcheck.sh` reports `PASS` for all configuration files.

## 10. Testing Commands and Expected Results
```bash
bash ./scripts/healthcheck.sh
```
Expected result: Verifies `docker-compose.yml`, `mosquitto/config/mosquitto.conf`, `.env.example`, and `scripts/bootstrap_oujai_github.sh` syntax (`PASS`).

## 11. Folder Structure
```text
oujai-infrastructure/
├── .env.example                        # Proposed template environment variables
├── .gitignore                          # Ignore local .env & volume data
├── README.md                           # Repository documentation
├── docker-compose.yml                  # Multi-container orchestration (Proposed template)
├── mosquitto/
│   └── config/
│       └── mosquitto.conf              # Eclipse Mosquitto 2.x configuration
├── scripts/
│   ├── bootstrap_oujai_github.sh       # Idempotent gh CLI script to create/push all 8 repos
│   └── healthcheck.sh                  # Infrastructure config verification script
└── workflows/
    ├── backend-ci.yml                  # GitHub Actions CI for oujai-backend & simulator
    ├── data-science-ci.yml             # GitHub Actions CI for oujai-data-science
    ├── mobile-ci.yml                   # GitHub Actions CI for oujai-mobile
    └── web-ci.yml                      # GitHub Actions CI for oujai-web
```

## 12. Interfaces Owned by This Repository
- Container network `oujai-net`, PostgreSQL port `5432`, Mosquitto broker port `1883`, Backend port `8000`, Web port `5173`.

## 13. Dependencies on Other OUJAI Repositories
- Orchestrates `oujai-backend`, `oujai-iot-simulator`, and `oujai-web`.

## 14. How to Contribute
Branch from `main` (`infra/<id>-<slug>`), verify `bash ./scripts/healthcheck.sh`, and submit a PR reviewed by Member 1 (IT).

## 15. Troubleshooting
- **Port 5432 or 1883 already in use on host:** Override `POSTGRES_PORT=5433` or `MQTT_PORT=1884` in `.env`.

## 16. Security and Synthetic-Data Requirements
Never commit real passwords or cloud SSH keys in `.env` or `mosquitto.conf`.

## 17. Definition of Done
- [x] `docker-compose.yml` defines PostgreSQL 16, Mosquitto 2.x, Backend, Simulator, and Web services.
- [x] `bootstrap_oujai_github.sh` automates private repo creation, labels, topics, and initial push for all 8 OUJAI repositories.

## 18. Related Repositories
- Governance: [`.github`](https://github.com/oujai/.github)
- Central Documentation: [`oujai-docs`](https://github.com/oujai/oujai-docs)
- Backend API: [`oujai-backend`](https://github.com/oujai/oujai-backend)
