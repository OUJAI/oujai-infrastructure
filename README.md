# OUJAI Infrastructure

Local-first Docker Compose environment for the OUJAI MVP-1 operational digital twin.

## Active runtime

The active stack contains:

- PostgreSQL 16 — authoritative operational database.
- FastAPI backend — REST/JSON API, JWT authentication, bed operations, and database-backed health checks.
- One-shot initialization and seed tasks — run before the API service and exit after successful completion.

Physical IoT sensors, MQTT, Mosquitto, and the MQTT simulator are retired from the active MVP-1 runtime. Historical Mosquitto configuration is retained in this repository but is not mounted or started by Compose.

## Prerequisites

- Docker Desktop with Docker Compose v2.
- `oujai-backend` checked out as a sibling directory to this repository.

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
New-Item -ItemType Directory -Force .\secrets | Out-Null

function New-SecretFile {
    param([string]$Path)
    $value = [Convert]::ToHexString(
        [Security.Cryptography.RandomNumberGenerator]::GetBytes(32)
    ).ToLower()
    [System.IO.File]::WriteAllText(
        (Join-Path $PWD $Path),
        $value,
        [System.Text.UTF8Encoding]::new($false)
    )
}

New-SecretFile ".\secrets\postgres_password.txt"
New-SecretFile ".\secrets\app_db_password.txt"
New-SecretFile ".\secrets\jwt_secret_key.txt"

docker compose config
docker compose up --build -d
docker compose ps
~~~

The secret files are ignored by Git. Do not paste their contents into chat, logs, or commits. The `.env` file contains paths and non-secret settings only.

If you already have an older `.env` containing `POSTGRES_PASSWORD`, `APP_DB_PASSWORD`, and `JWT_SECRET_KEY` as plain values, do not overwrite it with the example. Run the migration helper once; it writes those values into the ignored secret files, replaces the plain-value entries with file-path entries, and never prints the values:

~~~powershell
.\\scripts\\migrate_env_to_file_secrets.ps1
docker compose config
~~~


## Startup sequence and credential boundaries

Compose starts the services in this order:

1. PostgreSQL starts with its owner password mounted as a file secret.
2. `backend-init` waits for PostgreSQL health, creates/updates the restricted runtime role, applies Alembic migrations as the owner, seeds the approved 13-table directory (ER/ICU/GW = 10/8/12) using migration-owner credentials, and applies explicit least-privilege grants. It receives the owner and runtime DB secrets, but no JWT secret.
3. `backend-seed` retains the legacy compatibility inventory seed using only runtime DB credentials. The approved schema is seeded separately by `backend-init`; do not confuse the two inventories.
4. `backend` starts Uvicorn with only the runtime DB and JWT secrets. The owner password and migration credentials are never passed to the long-running API container.

The API and PostgreSQL ports bind to localhost only. The API and one-shot backend tasks run read-only with a temporary `/tmp`, dropped Linux capabilities, no-new-privileges, and resource limits. Container names are Compose-generated so isolated project names can be used for testing.

## Verification

~~~powershell
docker compose ps
docker compose logs backend-init --tail 100
docker compose logs backend-seed --tail 100
docker compose logs backend --tail 100
Invoke-RestMethod http://localhost:8000/api/v1/approved/health
~~~

Expected health inventory: ER=10, ICU=8, GW=12, total=30. Health is read from PostgreSQL, not an in-memory fallback.

## Create the first application user

After the stack is healthy, run the user-management command inside the backend container:

~~~powershell
docker compose run --rm -it backend-init python -m app.db.create_approved_user --name "OUJAI Administrator" --email admin@example.test --role ADMIN
~~~

The command prompts for a password (minimum 12 characters). Do not put credentials in shell history or commit them.

## Authentication

Obtain a short-lived approved-schema access token:

~~~powershell
$body = @{ email = "admin@example.test"; password = "YOUR_PASSWORD" } | ConvertTo-Json
$token = (Invoke-RestMethod -Method Post -Uri http://localhost:8000/api/v1/approved/auth/token -ContentType "application/json" -Body $body).access_token
$headers = @{ Authorization = "Bearer $token" }
Invoke-RestMethod http://localhost:8000/api/v1/approved/beds -Headers $headers
~~~

## Isolated test stack

Use a unique Compose project name and non-conflicting host ports. This creates a separate volume and containers without touching the normal `oujai-digital-twin` stack:

~~~powershell
$env:POSTGRES_PORT = "55432"
$env:BACKEND_PORT = "18000"
docker compose -p oujai-phase2-test -f docker-compose.yml up --build -d
docker compose -p oujai-phase2-test -f docker-compose.yml ps
Remove-Item Env:POSTGRES_PORT
Remove-Item Env:BACKEND_PORT
~~~

Remove only the disposable test stack when finished:

~~~powershell
docker compose -p oujai-phase2-test -f docker-compose.yml down
~~~

Do not use `down -v` against the existing `oujai-digital-twin` project. It deletes its PostgreSQL data volume.

## Useful commands

~~~powershell
docker compose logs -f backend
docker compose logs -f postgres
docker compose restart backend
~~~

## Security and data boundary

- Use synthetic data only; never load real patient PII/PHI or clinical notes.
- Keep owner, runtime, and JWT secrets in separate files under `secrets/`; never commit them.
- The owner password is mounted only into PostgreSQL and the one-shot initialization task.
- The long-running backend receives only the runtime DB password and JWT signing key.
- The runtime role has explicit per-table privileges, no DELETE/TRUNCATE, and no access to Alembic's version table.
- API and database ports are bound to localhost for the local development stack.
- Bed-state updates require a verified JWT and a role authorized by backend policy.
- The backend derives actor identity and role from the database-backed token subject; client-supplied actor fields are rejected.
- Bed updates and audit inserts share one transaction. PostgreSQL row locks serialize concurrent changes.
