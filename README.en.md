# Cinematic Autopilot

**A drone that flies cinematic shots around a person on its own.** Open source, built in public, step by step.

DJI Matrice 4E + DJI Manifold 3 (NVIDIA Orin NX) + DJI Payload SDK. A camera operator picks a person and a shot (lock-on, orbit, later dronie, tracking, tele parallax) via widgets in DJI Pilot 2. The app on the Manifold detects the person, plans the shot and flies it, keeping the person well framed. The pilot can take over at any time.

> Deutsche Fassung: [README.md](README.md)

> ⚠️ **Safety first.** This is experimental flight software. It controls an aircraft over 1 kg close to people. Use at your own risk, only with the certificates, insurance and permissions your country requires, and only with a pilot ready to take over at any moment. See [Safety](#safety).

## Status

| What | Status |
| --- | --- |
| Hardware inventory (B0) | ✅ [docs/hardware-check.md](docs/hardware-check.md) (German) |
| Sprint to the first real flight (2026-12-10) | 🔄 [docs/sprint-2026-12-10.md](docs/sprint-2026-12-10.md) |
| Progress, decisions, lessons | [docs/progress.md](docs/progress.md) |
| Dev log | [docs/devlog/](docs/devlog/) |

## What we learned so far

- **The Manifold 3 does not connect to a PC over USB.** Its USB-C port only takes devices like docks and drives. A USB Ethernet adapter in that port puts it on the network; then SSH works.
- **The PSDK is not on the device.** It comes from [dji-sdk/Payload-SDK](https://github.com/dji-sdk/Payload-SDK) (we use 3.18.0).
- **The Manifold's system clock is wrong.** Time comes from the drone's telemetry.
- **DJI Assistant 2 simulates the Matrice 4E.** Flight control can be tested there without any motor spinning.

## Build

DJI's license does not allow redistributing the Payload SDK, so it is not in this repo:

```bash
scripts/fetch_psdk.sh        # fetches PSDK 3.18.0 into third_party/psdk and checks the checksum
```

You need your own app in the [DJI Developer Center](https://developer.dji.com/). App ID, key and license go into `.env.local` (template: `.env.local.example`), never into git.

## Safety

The hard rules are in [CLAUDE.md](CLAUDE.md) (German). In short:

- Only a human starts flights. There is no motor start command in the code.
- When the pilot takes over, the app releases control and **never** requests it back.
- HOLD widget, watchdog, target loss and every limit lead straight to hover.
- Built-in obstacle avoidance always stays on.
- Order: simulation → DJI simulator → ground test without propellers → flight at half speed.

## How this is built

Built by one human together with [Claude Code](https://claude.com/claude-code) as the AI developer. Every task has a measurable acceptance check (`scripts/verify.sh`), every change is checked by an independent review agent. Rules for agents: [AGENTS.md](AGENTS.md).

## License

- Code: [Apache-2.0](LICENSE)
- Documentation: [CC BY 4.0](LICENSES/CC-BY-4.0.txt)
- Third party: see [NOTICE](NOTICE). The DJI Payload SDK is under DJI's own license and is not part of this repo.

DJI, Matrice, Manifold and DJI Pilot are trademarks of SZ DJI Technology Co., Ltd. This project is not affiliated with DJI.
