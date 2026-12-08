#!/usr/bin/env bash
# Deterministic acceptance check per task. Exit 0 = task criteria met.
# The loop adds a case for each task BEFORE implementing it (test first).
# Thresholds live in config/metrics.yaml (protected) - never hardcode lower values here.
set -euo pipefail
cd "$(dirname "$0")/.."

ID="${1:-}"
if [[ -z "$ID" ]]; then
  echo "usage: scripts/verify.sh <TASK-ID>" >&2
  exit 2
fi

# Guard: protected files must be unchanged versus main.
PROTECTED=(config/limits.yaml config/metrics.yaml scripts/fly.sh)
if git rev-parse --verify main >/dev/null 2>&1; then
  for f in "${PROTECTED[@]}"; do
    if ! git diff --quiet main -- "$f" 2>/dev/null; then
      echo "FAIL: protected file changed: $f" >&2
      exit 1
    fi
  done
fi

run_tests() { make build && make test FILTER="$1"; }
metrics() { python3 tools/metrics/check.py --scenario "$1" --task "$ID"; }

case "$ID" in
  A01) make build && make test && make lint ;;
  A02) run_tests 'core.*' ;;
  A03) for s in S1 S2 S3 S4 S5 S6 S7; do make sim SCENARIO="$s" SEED=1; done
       python3 tools/metrics/determinism.py ;;
  A04) make sim SCENARIO=S2 SEED=1 && python3 tools/metrics/check.py --schema-only ;;
  A05) run_tests 'trajectory.*' ;;
  A06) run_tests 'shots.*' ;;
  A07) run_tests 'estimator.*' && for s in S2 S3 S4; do metrics "$s"; done ;;
  A08) run_tests 'framing.*' && for s in S1 S2 S3 S4 S6; do metrics "$s"; done ;;
  A09) run_tests 'planner.*' && metrics S7 ;;
  A10) run_tests 'safety.*' ;;
  A11) python3 tools/metrics/full_matrix.py ;;
  A12) python3 tools/vision/eval_clips.py ;;
  A13) make build-arm64 && run_tests 'psdk_adapter.*' ;;
  *) echo "No automatic verification for $ID (human gate or not yet defined)." >&2
     exit 3 ;;
esac

# Safety tests must always pass, whatever the task.
run_tests 'safety.*'
echo "PASS: $ID"
