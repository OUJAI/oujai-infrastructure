# OUJAI Infrastructure

Local-first Docker Compose environment for the OUJAI MVP-1 operational digital twin.

## Active runtime

The active stack contains only:

- PostgreSQL 16 — authoritative operational database.
- FastAPI backend — REST/JSON API, JWT authentication, bed operations, and database-backed health checks.

Physical IoT sensors, MQTT, Mosquitto, and the MQTT simulator are retired from the active MVP-1 runtime. Historical Mosquitto configuration is retained in this repository but is not mounted or started by Compose.

## Prerequisites

- Docker Desktop with Docker Compose v2.
- oujai-backend checked out as a sibling directory to this repository.

Expected local layout:

~~~text
workspace/
├── oujai-backend/
└── oujai-infrastructure/
~~~

## First-time setup (PowerShell)

From the infrastructure repository:

~~~powershell
Copy-Item .env.example .env
$adminPassword = [Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes(32)).ToLower()
$appPassword = [Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes(32)).ToLower()
$jwtSecret = [Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes(32)).ToLower()
$envText = Get-Content .env -Raw
$envText = $envText.Replace("replace_with_random_hex_admin_password", $adminPassword)
$envText = $envText.Replace("replace_with_random_hex_app_password", $appPassword)
$envText = $envText.Replace("replace_with_random_hex_jwt_secret", $jwtSecret)
[System.IO.File]::WriteAllText((Join-Path $PWD ".env"), $envText, [System.Text.UTF8Encoding]::new($false))
docker compose config
docker compose up --build -d
docker compose ps
~~~

The backend waits for PostgreSQL health, bootstraps a restricted application DB role, applies Alembic migrations with the owner account, grants the runtime role least-privilege access (including no UPDATE/DELETE on the audit table), seeds the canonical 30-bed inventory, and starts Uvicorn as a non-root user.

## Verification

~~~powershell
docker compose ps
docker compose logs backend --tail 100
Invoke-RestMethod http://localhost:8000/api/v1/health
~~~

Expected health inventory: ER=10, ICU=8, GW=12, total=30. Health is read from PostgreSQL, not an in-memory fallback.

## Create the first application user

After the stack is healthy, run the user-management command inside the backend container:

~~~powershell
docker compose exec backend python -m app.db.create_user --username admin --role ADMIN
~~~

The command prompts for a password (minimum 12 characters). Do not put credentials in shell history or commit them.

## Authentication

Obtain a short-lived access token:

~~~powershell
$body = @{ username = "admin"; password = "YOUR_PASSWORD" } | ConvertTo-Json
$token = (Invoke-RestMethod -Method Post -Uri http://localhost:8000/api/v1/auth/token -ContentType "application/json" -Body $body).access_token
$headers = @{ Authorization = "Bearer $token" }
Invoke-RestMethod http://localhost:8000/api/v1/beds -Headers $headers
~~~

## Useful commands

~~~powershell
docker compose down
docker compose down -v  # destructive: removes the local PostgreSQL volume
docker compose logs -f backend
docker compose logs -f postgres
~~~

Do not run down -v unless you intentionally want to delete the local database.

## Security and data boundary

- Use synthetic data only; never load real patient PII/PHI or clinical notes.
- Set a unique JWT_SECRET_KEY of at least 32 characters in .env.
- .env is local-only and must never be committed.
- Bed-state updates require a verified JWT and a role authorized by backend policy.
- The backend derives actor identity and role from the database-backed token subject; client-supplied actor fields are rejected.
- The backend uses a restricted PostgreSQL role. The migration owner credentials are used only for bootstrap/migrations; the runtime role cannot update/delete audit rows.
- Bed updates and audit inserts share one transaction. PostgreSQL row locks serialize concurrent changes.
