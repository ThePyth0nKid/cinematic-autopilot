# AGENTS.md

Rules for AI coding agents working in this repository. The binding rules are in [CLAUDE.md](CLAUDE.md) (German); this file summarizes them for agents that do not read CLAUDE.md.

1. **Never start a process that can spin motors, take off, land or move the drone.** Flights and bench runs are started only by a human via `scripts/fly.sh`. Do not run, change or bypass `scripts/fly.sh`.
2. **Protected files:** `config/limits.yaml`, `config/metrics.yaml`, `scripts/fly.sh`, `CLAUDE.md`. Propose changes in `docs/progress.md`, never edit them.
3. **Control authority:** after a pilot takeover the app never requests control again, not even after a restart. HOLD, watchdog (> 200 ms), target loss (> 1.5 s) and every limit lead to hold.
4. **Never disable obstacle avoidance or the RC-lost failsafe.** A build check rejects `DISABLE_RC_LOST_ACTION`, `SetRCLostAction`, `Set*ObstacleAvoidance*`, `StartTakeoff`, `TurnOnMotors`, `EmergencyStopMotor`, `SHAKE_MOTOR`. Only `src/psdk_adapter/joystick_sink.cpp` may call `DjiFlightController_ExecuteJoystickAction`, and only `CommandGate` (src/safety) may feed that sink.
5. **No DJI files in git.** The PSDK (headers, `libpayloadsdk.a`, samples) is fetched into `third_party/` by `scripts/fetch_psdk.sh`. Do not copy DJI sample code; files carrying DJI's proprietary file header are rejected in CI.
6. **No secrets, no private data.** App ID/key/license only in `.env.local`. No IP addresses, user paths, GPS positions, serial numbers or real names in commits. `tools/scrub/pruefen.py` runs as a git hook and in CI.
7. **Test first, then code.** A task is done only when `scripts/verify.sh <ID>` exits 0 and an independent reviewer approves. Never weaken tests or thresholds.
8. **Look up PSDK API names in the headers** of the fetched version; never guess.
9. Language: talk to the maintainer in German; code, comments, commit messages and branch names in English.
