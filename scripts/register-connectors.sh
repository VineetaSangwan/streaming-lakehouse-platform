#!/usr/bin/env bash
# Registers all Kafka Connect connectors defined in infra/kafka-connect/.
set -euo pipefail

CONNECT_URL="${CONNECT_URL:-http://localhost:8083}"
CONFIG_DIR="$(dirname "$0")/../infra/kafka-connect"

echo "Waiting for Kafka Connect at $CONNECT_URL ..."
until curl -sf "$CONNECT_URL/connectors" > /dev/null; do sleep 3; done

for file in "$CONFIG_DIR"/*.json; do
  name=$(basename "$file" .json)
  echo "Registering $name"
  curl -s -X DELETE "$CONNECT_URL/connectors/$name" > /dev/null || true
  curl -sf -X POST -H "Content-Type: application/json" \
       --data @"$file" "$CONNECT_URL/connectors" > /dev/null
done

sleep 5
for file in "$CONFIG_DIR"/*.json; do
  name=$(basename "$file" .json)
  echo "$name: $(curl -s "$CONNECT_URL/connectors/$name/status")"
done