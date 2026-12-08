#!/usr/bin/env bash
# HUMAN ONLY. Starts bench or flight runs on the Manifold.
# Claude Code is denied access to this script via .claude/settings.json.
# Creates a short-lived arming file that the binary checks in --mode=flight.
set -euo pipefail
cd "$(dirname "$0")/.."
source .env.local   # MANIFOLD_HOST, MANIFOLD_USER, APP_DIR

TEST_ID="${1:?usage: scripts/fly.sh <TEST-ID from docs/flight-tests/>}"
MODE="${2:-bench}"   # bench | flight

if [[ ! -f "docs/flight-tests/${TEST_ID}.md" ]]; then
  echo "No test order docs/flight-tests/${TEST_ID}.md" >&2; exit 1
fi

echo "=== Test order ${TEST_ID} ==="
cat "docs/flight-tests/${TEST_ID}.md"
echo
echo "Checklist: pilot ready at RC, area clear, geofence set, battery > 60 %, props ${MODE/bench/OFF}."
read -r -p "Type FREIGABE FLUG to continue: " answer < /dev/tty
if [[ "$answer" != "FREIGABE FLUG" ]]; then
  echo "Aborted."; exit 1
fi

ssh "${MANIFOLD_USER}@${MANIFOLD_HOST}" \
  "date +%s > ${APP_DIR}/run/ARMED && ${APP_DIR}/bin/cinematic --mode=${MODE} --test=${TEST_ID}; rm -f ${APP_DIR}/run/ARMED"

mkdir -p logs/field
scp "${MANIFOLD_USER}@${MANIFOLD_HOST}:${APP_DIR}/logs/latest.mcap" "logs/field/${TEST_ID}-$(date +%Y%m%d-%H%M).mcap"
echo "Log saved to logs/field/. Tell Claude: 'Werte ${TEST_ID} aus'."
