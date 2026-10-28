#!/usr/bin/env bash
# ==============================================================================
# OUJAI — Automated GitHub Organization & 8-Repository Bootstrap Script
# ==============================================================================
# Prerequisites:
#   1. Manually create the 'oujai' GitHub Organization at https://github.com/account/organizations/new
#      (GitHub's API does not allow personal OAuth/PAT integrations to create a new billing organization).
#   2. Authenticate GitHub CLI: gh auth login
#   3. Run this script from the unpacked oujai_workspace directory:
#      bash oujai-infrastructure/scripts/bootstrap_oujai_github.sh
# ==============================================================================
set -euo pipefail

ORG="oujai"
WORKSPACE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

echo "=== Stage 1: Verifying GitHub CLI authentication and '${ORG}' organization access ==="
gh auth status
if ! gh api "orgs/${ORG}" >/dev/null 2>&1; then
  echo "ERROR: Organization 'https://github.com/${ORG}' does not exist yet or you lack access."
  echo "Please create the '${ORG}' organization manually first at: https://github.com/account/organizations/new"
  exit 1
fi

declare -A REPO_DESC=(
  [".github"]="OUJAI — Organization profile, contribution guidelines, issue/PR templates, and community standards"
  ["oujai-docs"]="OUJAI — Project requirements, system architecture, Mermaid diagrams, API/MQTT/WS contracts, data dictionary, and 18-week roadmap"
  ["oujai-backend"]="OUJAI — FastAPI modular monolith, PostgreSQL models, Alembic migrations, JWT RBAC, REST APIs, WebSockets, and Bed State Machine"
  ["oujai-web"]="OUJAI — React + TypeScript operational dashboard, bed board, 3D/2D hospital map, patient flow, alerts, analytics, and 24-72h forecast UI"
  ["oujai-mobile"]="OUJAI — Flutter mobile operational assistant for role-authorized bedside workflows and alert acknowledgment"
  ["oujai-data-science"]="OUJAI — Synthetic operational datasets, data validation, KPI specifications, and 24-72h AI bed-demand forecasting"
  ["oujai-iot-simulator"]="OUJAI — Python 30-bed MQTT pressure-sensor telemetry simulator, event schemas, and simulator tests"
  ["oujai-infrastructure"]="OUJAI — Docker Compose, Eclipse Mosquitto config, GitHub Actions CI templates, health checks, and deployment scripts"
)

REPOS=(".github" "oujai-docs" "oujai-backend" "oujai-web" "oujai-mobile" "oujai-data-science" "oujai-iot-simulator" "oujai-infrastructure")

for REPO in "${REPOS[@]}"; do
  FULL_REPO="${ORG}/${REPO}"
  DESC="${REPO_DESC[$REPO]}"
  echo "=== Processing ${FULL_REPO} ==="

  if gh repo view "${FULL_REPO}" >/dev/null 2>&1; then
    echo "Repository ${FULL_REPO} already exists — skipping creation to avoid duplication."
  else
    # Note: .github must be public if you want profile/README.md visible to anonymous visitors,
    # or private if strictly internal to organization members. Defaulting to --private per policy.
    gh repo create "${FULL_REPO}" --private --description "${DESC}"
    echo "Created private repository: https://github.com/${FULL_REPO}"
  fi

  # Push prepared repository files if the remote main branch is empty
  REPO_DIR="${WORKSPACE_ROOT}/${REPO}"
  if [ -d "${REPO_DIR}" ]; then
    pushd "${REPO_DIR}" >/dev/null
    if [ ! -d ".git" ]; then
      git init -b main
      git add .
      git commit -m "chore: initial OUJAI repository structure and complete documentation"
      git remote add origin "https://github.com/${FULL_REPO}.git" || true
      git push -u origin main
    fi
    popd >/dev/null
  fi

  # Create standard labels idempotently
  gh label create "feature" --repo "${FULL_REPO}" --color "0E8A16" --description "Official OUJAI feature work" --force
  gh label create "bug" --repo "${FULL_REPO}" --color "D73A4A" --description "Reproducible defect" --force
  gh label create "documentation" --repo "${FULL_REPO}" --color "0075CA" --description "Architecture, contract, or README update" --force
  gh label create "testing" --repo "${FULL_REPO}" --color "FBCA04" --description "Unit, integration, or QA test" --force
  gh label create "security-synthetic-data" --repo "${FULL_REPO}" --color "B60205" --description "RBAC, secret protection, or synthetic data mandate" --force
done

echo "=== Completed OUJAI 8-repository bootstrap under https://github.com/${ORG} ==="
