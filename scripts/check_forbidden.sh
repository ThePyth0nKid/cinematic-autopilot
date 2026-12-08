#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Safety and license guard. Fails if
#  - code calls PSDK functions that disable failsafes or start motors,
#  - any file other than src/psdk_adapter/joystick_sink.cpp sends joystick commands,
#  - any DJI-owned file (carrying DJI's proprietary notice) is in the repository.
# Runs in scripts/verify.sh, as a git hook and in CI.
set -euo pipefail
cd "$(dirname "$0")/.."

fail=0
code_dirs=()
for d in src apps tests tools; do [[ -d "$d" ]] && code_dirs+=("$d"); done

if ((${#code_dirs[@]})); then
  forbidden='DISABLE_RC_LOST_ACTION|SetRCLostAction|Set[A-Za-z]*ObstacleAvoidance[A-Za-z]*|StartTakeoff|TurnOnMotors|EmergencyStopMotor|SHAKE_MOTOR'
  if hits="$(grep -rnE "$forbidden" "${code_dirs[@]}" --include='*.c' --include='*.cc' --include='*.cpp' --include='*.h' --include='*.hpp' 2>/dev/null)"; then
    echo "FAIL: forbidden PSDK call (failsafe/obstacle avoidance/motor start):" >&2
    echo "$hits" >&2
    fail=1
  fi

  if hits="$(grep -rln 'DjiFlightController_ExecuteJoystickAction' "${code_dirs[@]}" 2>/dev/null | grep -v '^src/psdk_adapter/joystick_sink.cpp$')"; then
    echo "FAIL: joystick commands outside src/psdk_adapter/joystick_sink.cpp:" >&2
    echo "$hits" >&2
    fail=1
  fi
fi

if hits="$(git ls-files -z 2>/dev/null | xargs -0 grep -li 'remains, the property of DJI' 2>/dev/null | grep -v '^scripts/check_forbidden\.sh$' | grep -v '^\.github/')"; then
  echo "FAIL: DJI-owned files in the repository (DJI EULA forbids redistribution):" >&2
  echo "$hits" >&2
  fail=1
fi

if ((fail)); then exit 1; fi
echo "OK: no forbidden calls, joystick only in psdk_adapter/joystick_sink, no DJI files"
