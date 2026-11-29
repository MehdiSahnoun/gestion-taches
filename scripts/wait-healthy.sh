#!/usr/bin/env bash
set -euo pipefail

URL="${1:-http://localhost:8080/health.php}"
MAX_ATTEMPTS="${2:-30}"
SLEEP_SECONDS="${3:-2}"

echo "Checking health at ${URL}..."

for ((i=1; i<=MAX_ATTEMPTS; i++)); do
  if curl -fsS "${URL}" > /dev/null; then
    echo "OK: service is healthy (attempt ${i}/${MAX_ATTEMPTS})"
    exit 0
  fi
  echo "Waiting... (${i}/${MAX_ATTEMPTS})"
  sleep "${SLEEP_SECONDS}"
done

echo "ERROR: service did not become healthy after ${MAX_ATTEMPTS} attempts" >&2
exit 1
