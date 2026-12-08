# Cinematic Autopilot

Cinematic Autopilot is meant to let a DJI Matrice 4E fly camera moves around a person on its own. The camera operator taps a button the app adds to DJI Pilot 2, such as "Lock-on" or "Orbit", and the drone keeps the person in frame by itself. The pilot takes back control with the pause button on the remote controller. The first test flight is scheduled for 10 December 2026.

Mistakes and detours go into the [dev log](docs/devlog/) (German).

[Deutsche Fassung](README.md) · [Sprint to the first flight](docs/sprint-2026-12-10.md) (German) · [What runs on the onboard computer](docs/hardware-check.md) (German) · [Rules for AI agents](AGENTS.md)

> [!WARNING]
> This is experimental flight software. It is meant to control a drone close to people and has never flown. Only use it with the certificates, insurance and permissions your country requires, and only with a pilot who can take over with the pause button.

## Plan to the first flight on 10 December 2026

Every stage is preceded by a test on the ground or in the simulator, called a gate here. If a gate fails, the stage one row up flies on 10 December instead.

| Stage | What the drone does | Needs |
| --- | --- | --- |
| Fallback | Person detection runs live, the pilot flies by hand. | G1 |
| Gimbal follows | The gimbal tilts after the person, the pilot flies the rest. | G1, G2 |
| Lock-on | The drone holds its position and turns after the person. The gimbal tilts along. | G3a, G3b, plus a short hover test |
| Orbit | A 15 m radius circle around a standing person at 2 m/s. | G3b |

```mermaid
flowchart LR
    G1["G1<br/>app talks<br/>to the drone"] --> G3a["G3a<br/>takeover and<br/>HOLD in the simulator"]
    G3a --> G2["G2<br/>detection<br/>on the ground"]
    G2 --> G3b["G3b<br/>lock-on and orbit<br/>in the simulator"]
    G3b --> F["10 Dec<br/>first flight"]
```

Before the flight we want to test in the DJI Assistant 2 simulator. The drone is connected to the PC through the USB-C port on the aircraft; the port on the Manifold stays free. According to DJI support, the simulator handles the Matrice 4E ([#441](https://github.com/dji-sdk/Payload-SDK/issues/441)). Another developer ran their own PSDK app against it with a Matrice 4TD ([#539](https://github.com/dji-sdk/Payload-SDK/issues/539)). We check this with our 4E on 9 December. The gates in detail are in the [sprint document](docs/sprint-2026-12-10.md) (German).

## From camera frame to flight command

```mermaid
flowchart TB
    CAM["M4E camera"] --> IN["psdk_adapter<br/>frames and widgets"]
    UI["Widgets in Pilot 2"] --> IN
    IN --> DET["Detection<br/>YOLOX on TensorRT"]
    DET --> TRK["Tracker"]
    TRK --> CTL["Controller<br/>yaw and gimbal"]
    IN --> SAF["Safety<br/>state machine"]
    CTL --> GATE["CommandGate"]
    SAF --> GATE
    GATE --> OUT["psdk_adapter<br/>joystick"]
    OUT --> FC["Drone flight<br/>controller"]
    RC["Pilot at the<br/>remote controller"] -.->|"pause button"| FC
```

Everything between the two adapter boxes is C++ without DJI code and can be tested on a PC. As of 8 December 2026 the repo holds documents and check scripts; the C++ code is being written during the sprint.

Motion commands only pass through `CommandGate`. Commands older than 100 ms are set to zero. Speed and yaw rate are capped, and no command that moves the drone towards the person gets through. The DJI call for motion commands sits in exactly one place in the adapter. `scripts/check_forbidden.sh` rejects any second call site and runs before every commit and in CI.

## What the app must never do

- Start the motors or take off. The pilot takes off and lands.
- Request control again after the pilot has taken over, not even after the app restarts in the air.
- Switch off obstacle avoidance or change the failsafe for a lost radio link.

When the camera operator presses HOLD, when telemetry or the control loop stops for 200 ms, or when the person has been out of frame for 1.5 s, the app sends zero commands for at most 0.5 s. Then it hands control back to the remote controller. The full rules are in [CLAUDE.md](CLAUDE.md) (German); [AGENTS.md](AGENTS.md) summarises them in English.

## Notes from 8 December 2026

In full in the [dev log](docs/devlog/2026-12-08.md) (German):

- Windows does not detect the Manifold over a USB cable. According to the manual, no computer can be connected directly to the Manifold 3's USB-C port. A USB Ethernet adapter in that same port puts it on the network, and SSH works.
- The Manifold's clock said 19 August. With that time, HTTPS fails on the device. The app is meant to take time from the drone's telemetry instead; the first test with the app shows whether the PSDK provides it.
- We found no development files of the DJI Payload SDK on the device: no headers, library or samples. We fetch them from [GitHub](https://github.com/dji-sdk/Payload-SDK), version 3.18.0.
- We take no code from DJI's sample programs. `scripts/check_forbidden.sh` rejects calls that start motors, switch off obstacle avoidance or change the failsafe for a lost radio link.

## Hardware

| Part | Model |
| --- | --- |
| Drone | DJI Matrice 4E |
| Onboard computer | DJI Manifold 3 on the E-Port, NVIDIA Orin NX, JetPack 5.1.3, CUDA 11.4, TensorRT 8.5.2 |
| Remote controller | DJI RC Plus 2 with DJI Pilot 2 |
| Network to the onboard computer | USB Ethernet adapter with Realtek RTL8156 in the Manifold's USB-C port |

## Build

As of 8 December 2026 the app is being written in the sprint that ends on 10 December; build instructions follow with the first working version. What exists today:

```bash
# inside your clone:
git config core.hooksPath .githooks     # privacy and safety check before every commit
scripts/fetch_psdk.sh                   # fetches DJI Payload SDK 3.18.0 and verifies its checksum
```

DJI's end user license does not allow redistributing the SDK's source code and headers, so the SDK is not in this repo. For your own drone you need an app in the [DJI Developer Center](https://developer.dji.com/). Its app ID, key and license go into `.env.local` on the onboard computer, never into git; `scripts/device/set_app_credentials.sh` creates that file without showing the values.

## How this is built

[Claude Code](https://claude.com/claude-code) writes the code. A task from the plan only counts as done when it passes its check and a second AI agent with a fresh context approves the diff. The maintainer decides on every sprint gate and every flight, and starts flights by hand through `scripts/fly.sh`.

| Folder | Contents |
| --- | --- |
| `docs/` | concept, plan, sprint, hardware inventory, test procedures in `docs/flight-tests/`, dev log (German) |
| `config/` | parameters. Only the maintainer edits `limits.yaml` and `metrics.yaml`. |
| `scripts/` | `fetch_psdk.sh`, `check_forbidden.sh`, `verify.sh`, `fly.sh` (maintainer only) and `device/` for the onboard computer |
| `tools/scrub/` | checks before every commit that no private data enters the repo |

## License

Code under [Apache-2.0](LICENSE), documentation in `docs/` under [CC BY 4.0](LICENSES/CC-BY-4.0.txt). Third-party software is listed in [NOTICE](NOTICE). The DJI Payload SDK has its own license and is not part of this repo.

DJI, Matrice, Manifold and DJI Pilot are trademarks of SZ DJI Technology Co., Ltd. This is an independent project, not affiliated with, endorsed or sponsored by DJI. All other product names belong to their owners.
