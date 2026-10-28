#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

test -f "${ROOT_DIR}/docker-compose.yml"
test -f "${ROOT_DIR}/mosquitto/config/mosquitto.conf"
test -f "${ROOT_DIR}/.env.example"
bash -n "${ROOT_DIR}/scripts/bootstrap_oujai_github.sh"

echo "PASS: oujai-infrastructure configuration and scripts verified."
