#!/usr/bin/env bash
# Stops all containers, deletes data volumes, restarts and re-registers connectors.
set -euo pipefail
cd "$(dirname "$0")/.."

docker compose down -v
docker compose up -d
./scripts/register-connectors.sh