# Cinematic Autopilot

A DJI Matrice 4E that flies camera moves around a person on its own. The camera operator taps "Lock-on" or "Orbit" in DJI Pilot 2, the drone starts moving, and the person stays in frame. The pilot can take over at any moment. The first version flies for the first time on 10 December 2026.

This project is built in public. Whatever goes wrong ends up in the [dev log](docs/devlog/).

[Deutsche Fassung](README.md) · [Sprint to the first flight](docs/sprint-2026-12-10.md) · [What runs on the onboard computer](docs/hardware-check.md) · [Rules for AI agents](AGENTS.md)

> [!WARNING]
> This is experimental flight software. It controls a drone close to people and has never flown. Only use it with the certificates, insurance and permissions your country requires, and only with a pilot who can take over at any moment.

## The plan until Thursday

Each stage only flies if its gate passed first. If a gate fails, the stage below it flies instead.

| Stage | What the drone does | Status |
| --- | --- | --- |
| Fallback | Person detection runs live, the pilot flies by hand. | open |
| Must-0 | The gimbal follows the person, the pilot flies the rest. | open |
| Must | **Lock-on:** the drone hovers and turns with the person, the gimbal tilts along. | open |
| Should | **Orbit:** a 15 m radius circle around a standing person at 2 m/s. | open |

```mermaid
flowchart LR
    G1["G1<br/>app talks<br/>to the drone"] --> G3a["G3a<br/>takeover and<br/>HOLD in the simulator"]
    G3a --> G2["G2<br/>detection<br/>on the ground"]
    G2 --> G3b["G3b<br/>lock-on and orbit<br/>in the simulator"]
    G3b --> F["Thu 10 Dec<br/>first flight"]
```

Testing happens in the DJI Assistant 2 simulator with the real drone on a USB cable. The motors stay off; remote controller, gimbal and camera are real. Details of each gate are in the [sprint document](docs/sprint-2026-12-10.md) (German).

## How the parts fit together

```mermaid
flowchart LR
    CAM["M4E camera"] --> DET["Detection<br/>YOLOX on TensorRT"]
    DET --> TRK["Tracker"]
    TRK --> CTL["Controller<br/>yaw and gimbal"]
    UI["Widgets in Pilot 2"] --> SAF["Safety<br/>state machine"]
    CTL --> GATE["CommandGate"]
    SAF --> GATE
    GATE --> ADP["psdk_adapter"]
    ADP --> FC["Drone flight<br/>controller"]
    RC["Pilot at the<br/>remote controller"] -.->|takes over any time| FC
```

Everything left of the adapter is plain C++ without DJI code, and it also runs on a PC for tests and simulation. Only `CommandGate` knows flight commands. It zeroes stale commands, caps speed and yaw rate, and never moves the drone towards the person. The single call into DJI's flight controller lives in the adapter, and a build check keeps it that way.

## What the code never does

- Start the motors or take off. The pilot takes off and lands.
- Request control again after the pilot took over, even after the app restarts in the air.
- Switch off obstacle avoidance or disable the failsafe for a lost radio link.

The HOLD button in Pilot 2, a watchdog (200 ms) and a lost target (1.5 s) all put the drone into a hover. The hard rules are in [CLAUDE.md](CLAUDE.md) (German).

## What we learned on day one

Notes from 8 December 2026, in full in the [dev log](docs/devlog/2026-12-08.md) (German):

- **A USB cable from the onboard computer to the PC shows nothing at all.** According to the manual, the Manifold 3's USB-C port only takes docks and drives. A USB Ethernet adapter in that same port puts it on the network, and SSH works.
- **The Manifold's clock said 19 August.** Without time sync, HTTPS on the device fails with "certificate is not yet valid". We take time from the drone's telemetry instead.
- **The DJI Payload SDK was not on the device.** It comes from [GitHub](https://github.com/dji-sdk/Payload-SDK); we use version 3.18.0.
- **DJI's sample program has a key that, according to its menu, shakes the motors.** Its flight control sample also disables the failsafe for a lost radio link. We use neither, and the build check rejects such calls.
- **DJI Assistant 2 can simulate the Matrice 4E** (from version 2.1.14). Other developers report that their own PSDK app runs along. We check that with our drone on Wednesday.

## Hardware

| Part | Model |
| --- | --- |
| Drone | DJI Matrice 4E |
| Onboard computer | DJI Manifold 3 on the E-Port, NVIDIA Orin NX, JetPack 5.1.3, CUDA 11.4, TensorRT 8.5.2 |
| Remote controller | DJI RC Plus 2 with DJI Pilot 2 |
| Network to the onboard computer | USB Ethernet adapter with Realtek RTL8156 in the Manifold's USB-C port |

## Build

The app is being written during the sprint. Build instructions come with the first working version. What exists today:

```bash
# inside your clone:
git config core.hooksPath .githooks     # privacy and safety check before every commit
scripts/fetch_psdk.sh                   # fetches DJI Payload SDK 3.18.0 and verifies its checksum
```

DJI's license does not allow redistributing the SDK, so it is not in this repo. For your own drone you need an app in the [DJI Developer Center](https://developer.dji.com/). Its credentials go into `.env.local` on the onboard computer, never into git.

## How this is built

One human, with [Claude Code](https://claude.com/claude-code) as the AI developer. Every task has a measurable acceptance check in `scripts/verify.sh`. A second, independent AI reviewer checks every change. Only the human starts flights.

| Folder | Contents |
| --- | --- |
| `docs/` | concept, plan, sprint, hardware inventory, test orders in `docs/flight-tests/`, dev log |
| `config/` | parameters. Only the human edits `limits.yaml` and `metrics.yaml`. |
| `scripts/` | `fetch_psdk.sh`, `check_forbidden.sh`, `verify.sh` and `fly.sh` (human only) |
| `tools/scrub/` | checks before every commit that no private data enters the repo |

## License

Code under [Apache-2.0](LICENSE), documentation under [CC BY 4.0](LICENSES/CC-BY-4.0.txt). Third-party software is listed in [NOTICE](NOTICE). The DJI Payload SDK has its own license and is not part of this repo.

DJI, Matrice, Manifold and DJI Pilot are trademarks of SZ DJI Technology Co., Ltd. This project is not affiliated with DJI.
