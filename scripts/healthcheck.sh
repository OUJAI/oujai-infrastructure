#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

test -f "${ROOT_DIR}/docker-compose.yml"
test -f "${ROOT_DIR}/.env.example"
bash -n "${ROOT_DIR}/scripts/bootstrap_oujai_github.sh"
docker compose --env-file "${ROOT_DIR}/.env.example" -f "${ROOT_DIR}/docker-compose.yml" config --quiet

if grep -Eiq 'mosquitto|mqtt|iot-simulator' "${ROOT_DIR}/docker-compose.yml"; then
    echo "FAIL: retired MQTT services must not be part of the active compose stack."
    exit 1
fi

echo "PASS: REST-only OUJAI Compose configuration and scripts verified."
