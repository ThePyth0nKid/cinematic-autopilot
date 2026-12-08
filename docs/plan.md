# Detaillierter Plan mit Abnahmekriterien

Stand: 2026-12-08, überarbeitet nach der Bestandsaufnahme B0 (`docs/hardware-check.md`).

> **Bis Donnerstag, 10.12.2026, gilt der Sprint [docs/sprint-2026-12-10.md](sprint-2026-12-10.md).** Er zieht Teile von A10, A12 und A13 vor und baut in C++17 direkt auf dem Manifold. Danach geht es hier weiter.

Jede Aufgabe hat eine ID, ein prüfbares Ergebnis und einen Gate-Typ.

- **AUTO:** Der Loop darf die Aufgabe selbst abschließen, wenn `scripts/verify.sh <ID>` mit Exit 0 endet und der Reviewer APPROVE gibt.
- **MENSCH:** Braucht Hardware, Flug oder eine Entscheidung. Der Loop bereitet alles vor (Code, Testauftrag in `docs/flight-tests/<ID>.md`) und stoppt dann.

Abhängigkeiten stehen in Klammern. Eine Aufgabe startet erst, wenn alle Abhängigkeiten in `docs/progress.md` als DONE stehen.

## Änderungen nach B0

1. Neue Aufgabe **A00** (Mensch): Arbeitsplatz Mac vorbereiten. Die Platte ist zu 96 % voll, cmake fehlt.
2. **A01:** Das Ziel-Binary entsteht mit GCC 10 für Ubuntu 20.04 (glibc 2.31, libstdc++ 6.0.28), mit einem Sysroot für CUDA 11.4, TensorRT 8.5.2 und OpenCV 4.5.4. `verify` prüft das.
3. **A02:** Zeit-Interface, weil die Systemuhr des Manifold falsch geht.
4. **A09:** Sonnenstand nur aus der UTC der Telemetrie.
5. **A12:** Export für TensorRT 8.5.2 (ONNX opset ≤ 17).
6. **A13:** PSDK 3.18.0 von GitHub fest einbinden, Make-Ziel `dpk`.
7. **B0:** Erledigt bis auf vier Testaufträge `B0-*` (eigene Zeilen in `docs/progress.md`). B1 bis B4 hängen an ihnen.
8. **B2:** Ersatzweg ohne Simulator. **B5:** Vorher entscheidet der Mensch, ob die Hinderniserkennung bei PSDK-Joystick als geprüft gilt.
9. **B3:** Messwerte kommen in die ungeschützte Datei `config/hardware.yaml`, nie in `limits.yaml` oder `metrics.yaml`.

## Zielsystem (Befund B0, gilt für alle Aufgaben)

| Punkt | Wert |
| --- | --- |
| Gerät | Manifold 3, NVIDIA Orin NX, 8 Kerne ARM64, 14,5 GB RAM |
| System | Ubuntu 20.04.6, L4T R35.5.0 (JetPack 5.1.3), glibc 2.31, libstdc++ 6.0.28 |
| GPU-Stack | CUDA 11.4, cuDNN 8.6, TensorRT 8.5.2, DeepStream 6.3, OpenCV 4.5.4 mit CUDA |
| Compiler auf dem Gerät | GCC 9.4, cmake 3.16 |
| PSDK | keine Entwicklungsdateien in lesbaren Pfaden; Version 3.18.0 von GitHub |
| Zugang | SSH `dji@<manifold-ip>` über USB-LAN-Adapter im Heimnetz |
| Systemuhr | unzuverlässig (kein NTP); Zeit aus Telemetrie |

---

## Phase A – Software ohne Drohne (läuft im Loop)

Ziel: Planer, Regler, Tracking-Logik, Sicherheit und Simulation sind fertig und gemessen, bevor die Drohne überhaupt angeschlossen ist.

### A00 Arbeitsplatz Mac · MENSCH
- Mindestens 30 GB frei auf dem Mac (Stand B0: 7,8 GB frei, 96 % belegt).
- `brew install cmake ninja`, Docker Desktop läuft, Claude Code aktuell (`claude update`).
- SSH-Schlüssel des Mac beim Manifold eintragen (für Phase B).
- **Verify:** `df -h ~` zeigt ≥ 30 GB frei; `cmake --version` ≥ 3.22; `docker run --rm --platform linux/arm64 ubuntu:20.04 true` endet mit Exit 0.

### A01 Repository und Toolchain · AUTO (A00)
- CMake-Projekt C++20, Module laut `CLAUDE.md`, GoogleTest, clang-format, clang-tidy, `.gitignore`, `.env.local.example`.
- **Zielbuild:** Docker-Image `linux/arm64` auf Basis Ubuntu 20.04 mit `g++-10` und cmake ≥ 3.22. C++20 nur im Umfang von GCC 10 (zum Beispiel kein `std::format`). Läuft auf dem Mac nativ, unter Windows über WSL2.
- **Sysroot** für die Geräte-Bibliotheken: CUDA 11.4, TensorRT 8.5.2, OpenCV 4.5.4. Entweder ein L4T-r35-Basisimage oder ein vom Manifold lesend kopierter Sysroot (`/usr/local/cuda-11.4`, TensorRT-Header und -Bibliotheken, `/usr/local/include/opencv4` mit Bibliotheken). Die Kopie macht der Mensch oder Claude in einer interaktiven Sitzung; der Loop hat kein SSH.
- **Host-Build** für Tests mit dem Compiler des Rechners.
- `Makefile` mit `build`, `build-arm64`, `test`, `sim`, `replay`, `deploy`, `lint`.
- **Verify:**
  - `make build test lint` ohne Fehler und Warnungen.
  - Ein leerer Test läuft in beiden Build-Varianten.
  - Das arm64-Binary verlangt kein `GLIBCXX` über 3.4.28 und kein `GLIBC` über 2.31 (Prüfung per `objdump -T` in `verify.sh`).
  - Ein Test-Binary, das gegen `libnvinfer` linkt, baut im Container.

### A02 Core-Bibliothek · AUTO (A01)
- Monotone Zeitbasis, Vektoren und Quaternionen (Eigen erlaubt), Koordinatensysteme ENU, Body, Kamera und Ziel, SPSC-Ringpuffer mit Zeitstempel, YAML-Konfiguration mit Schema-Validierung.
- **Zeit-Interface:** Die monotone Uhr ist für Regelung und Puffer da. UTC kommt nur aus einer Quelle, die die Telemetrie speist. Die Systemuhr des Manifold wird nie als UTC benutzt.
- **Verify:**
  - Unit-Tests inklusive Koordinaten-Roundtrips (Fehler < 1e-9) und Ringpuffer unter Last ohne Datenverlust.
  - Ungültige YAML wird abgelehnt.
  - Ohne Telemetrie-Zeit meldet das Zeit-Interface „UTC unbekannt“.

### A03 Simulator · AUTO (A02)
- Punktmassen-Drohne mit Geschwindigkeits- und Beschleunigungsgrenzen und Antwortverzögerung, Yaw-Dynamik, Gimbal nur Tilt (-90° bis +35°), Kameramodell mit 24/70/168 mm und Zoom.
- Simulierte Person mit Szenarien:
  - S1 steht still
  - S2 geht geradeaus, 1,5 m/s
  - S3 joggt mit Kurven, 3,5 m/s
  - S4 Sprint oder Bike, 8 m/s mit Richtungswechseln
  - S5 wie S2, mit 1 s Verdeckung
  - S6 wie S2, 150 m entfernt, Tele
  - S7 wie S3 zwischen Hindernissen (Bäume, Gebäude als Quader)
- Synthetische Erkennungen: Bounding-Box-Rauschen 2 % der Bildbreite, Latenz 150 ms, 5 % Aussetzer, gelegentliche falsche Personen.
- Läuft schneller als Echtzeit, deterministisch mit Seed.
- **Verify:** `make sim SCENARIO=S1..S7` läuft durch; gleiche Seeds ergeben identische Logs.

### A04 Logging und Replay · AUTO (A02)
- Binäres Log (MCAP) aller Topics; Python-Tool `tools/replay` mit Plots: Bahn, Geschwindigkeit, Ruck, Yaw-Rate, Framing-Fehler, Kosten der Kandidaten.
- `tools/metrics` berechnet aus einem Log alle Kennzahlen unten als JSON.
- Jedes Log trägt monotone Zeit und, falls bekannt, Telemetrie-UTC, nie die Systemuhr allein.
- **Verify:** Sim-Log aus S2 wird geladen, `tools/metrics` liefert JSON mit allen Feldern; Plot-PNGs entstehen.

### A05 Trajektorien · AUTO (A02)
- Minimum-Jerk-Segmente und B-Splines, Zeitparametrisierung unter Grenzen für Geschwindigkeit, Beschleunigung und Ruck; separates Yaw-Profil mit Ease-in und Ease-out; Überblenden zwischen alter und neuer Bahn über 0,5 s.
- **Verify:** Property-Tests mit 10 000 Zufallsfällen: keine Grenzverletzung, Stetigkeit von Position, Geschwindigkeit und Beschleunigung an allen Übergängen.

### A06 Shot-Familien · AUTO (A05)
- Parametrische Familien im Ziel-Koordinatensystem: Orbit, Helix, Reveal (Steig-Variante), Tracking/Side-Follow, Dronie, Push-In, Tilt Reveal, Fly-by, Tele-Parallax, Dolly Zoom, Pedestal, Top-Down.
- Jede Familie hat Ease-in, Hauptteil, Ease-out und Wertebereiche aus `config/shots.yaml` (Startwerte aus dem Shot-Katalog in `docs/konzept.md`).
- **Verify:** Für jede Familie erzeugt ein Test 500 Zufallsparameter; alle Bahnen halten Grenzen und Mindestabstand zur Person.

### A07 Ziel-Schätzer · AUTO (A03)
- Sehstrahl-Boden-Schnitt, optionale Laser-Korrektur (1 Hz), Kalman-Filter CV und CTRV mit automatischem Wechsel, Latenzkompensation, Zielverlust-Logik.
- **Verify (Sim):**
  - Positionsfehler RMS: S2 < 0,5 m, S3 < 1,0 m, S4 < 2,0 m.
  - Prädiktion über 150 ms Latenz reduziert den Fehler gegenüber ohne Prädiktion um mindestens 30 %.

### A08 Framing-Regler · AUTO (A03, A07)
- Zielpunkt im Bild (Drittelregel, Blickraum in Bewegungsrichtung), Vorsteuerung aus Bahn, PI mit Deadband und Tiefpass, Gains skaliert mit Bildwinkel; Yaw über Drohne, Tilt über Gimbal.
- **Verify (Sim, Fehler in Anteil der Bildbreite):**

| Szenario | Framing-Fehler RMS | Framing-Fehler max | Yaw-Ruck RMS |
| --- | --- | --- | --- |
| S1 | < 0,02 | < 0,05 | so niedrig wie in `config/metrics.yaml` |
| S2 | < 0,04 | < 0,10 | dito |
| S3 | < 0,06 | < 0,15 | dito |
| S4 | < 0,10 | < 0,25 | dito |
| S6 (168 mm) | < 0,05 | < 0,12 | dito |

### A09 Planer mit Kostenfunktion · AUTO (A06, A07)
- Sampling von 50–200 Kandidaten je Tastendruck.
- Kosten: Abstand zu Hindernissen, Verdeckung (Raycast), Sonnenstand, Parallaxe, Dynamik, Akku, Geofence, 180-Grad-Regel.
- Der Sonnenstand kommt aus Position und **Telemetrie-UTC**. Ohne UTC entfällt der Sonnen-Term, der Planer läuft weiter.
- Neuplanung 2–5 Hz relativ zur Ziel-Prädiktion.
- Die 200 Läufe S7 dürfen auf einem Cluster-Runner laufen.
- **Verify (Sim S7):**
  - Null Kollisionen und null Grenzverletzungen über 200 Läufe.
  - Mindestabstand zu Hindernissen ≥ Wert aus `limits.yaml`.
  - Planungszeit p95 < 300 ms auf dem PC (auf dem Manifold in B3 erneut messen).

### A10 Zustandsautomat und Safety · AUTO (A02)
- Zustände Idle, Ziel gewählt, Lock-on, Planung, Fahrt, Ausklang, Hold; Watchdog; Limits aus `limits.yaml`; Erkennung des Hoheitsverlusts; Arming-Prüfung für `--mode=flight`.
- **Verify:** Fault-Injection-Tests für:
  - Telemetrie-Ausfall, hängende Regelschleife, Zielverlust
  - Geofence, Akku, Pilot übernimmt, HOLD-Widget
  - fehlende oder alte Arming-Datei

  Jeder Fall führt innerhalb von 100 ms (Simzeit) zu Hold; kein Fall fordert die Hoheit zurück.

### A11 End-to-End in der Simulation · AUTO (A08, A09, A10, A04)
- Komplette Kette Widget-Ereignis → Planung → Fahrt → Ausklang in der Simulation für alle Shot-Familien und S1–S7.
- **Verify:** `tools/metrics` erfüllt alle Schwellen aus `config/metrics.yaml` für jede Kombination; Ergebnis-Tabelle in `docs/sim-report.md`.

### A12 Vision-Pipeline offline · AUTO (A02)
- YOLO-Personenmodell plus ByteTrack oder BoT-SORT mit Re-ID auf Videodateien (öffentliche Testclips oder eigene Drohnenclips in `data/clips/`). Läuft auf dem Windows-PC in WSL2 (RTX 4070).
- Export nach ONNX mit **opset ≤ 17** und FP16-tauglich, passend zu TensorRT 8.5.2 auf dem Manifold. Die TensorRT-Engine wird erst in B3 auf dem Gerät gebaut.
- **Verify:**
  - Auf den Testclips liegen die ID-Wechsel pro Minute unter dem Wert in `config/metrics.yaml`.
  - Das ONNX-Modell lädt mit opset ≤ 17.
  - Die Laufzeitmessung auf dem PC ist dokumentiert.

### A13 PSDK-Adapter gegen Mocks · AUTO (A10)
- PSDK **3.18.0** aus `dji-sdk/Payload-SDK` fest einbinden (`third_party/psdk`, Tag und Commit in `docs/progress.md`). Vorlage ist `samples/sample_c++/platform/linux/manifold3`.
- Schnittstelle `psdk_adapter` mit Mock-Implementierung für Tests; echte Implementierung gegen die PSDK-Header, ohne Hardware nur kompiliert.
- App-ID, Key und Lizenz kommen beim Build aus `.env.local`, nie aus dem Git.
- Make-Ziel `dpk`: verpackt das arm64-Binary mit `tools/build_dpk/build_dpk.sh` und einer `app.json`. Deren `firmware_version` muss der Version im Code entsprechen.
- **Verify:**
  - Baut im arm64-Container gegen die PSDK.
  - Alle Aufrufe sind hinter dem Interface; Tests mit Mock grün.
  - `make dpk` erzeugt mit Platzhalter-App-Daten eine `.dpk`, und die Versionen stimmen überein.

### A14 Phase-A-Abschluss · MENSCH
- Zusammenfassung, Sim-Report, offene Risiken. Der Mensch entscheidet über den Start von Phase B.

---

## Phase B – Hardware (jede Aufgabe mit menschlichem Gate)

### B0 Bestandsaufnahme · MENSCH
- Erledigt am 2026-12-08: `docs/hardware-check.md`, Rohdaten privat beim Maintainer.
- Offen sind vier Testaufträge (Propeller ab), in dieser Reihenfolge:
  1. `B0-psdk-hello`: Startweg SSH oder `.dpk`, Widgets, RC-Tasten, GPS-Zeit, Smart3DExplore, Abziehen des Adapters
  2. `B0-streams`: Livestreams, Latenz, Stereo-Bilder (nach 1)
  3. `B0-camera-gimbal-laser`: Zoom, Belichtung, Aufnahme, Laser, Gimbal-Tilt (nach 1; der Loop trägt vorher die Untermenüs der Samples ein)
  4. `B0-flight-control-sim`: Teil A „Simulator vorhanden?“ sofort; Teil B gesperrt, bis das eigene Prüfprogramm aus A13 bzw. B2 existiert
- Die Testaufträge stehen als eigene Zeilen in `docs/progress.md`. B0 wird erst DONE, wenn alle vier abgeschlossen sind.
- Die Ergebnisse ergänzen `docs/hardware-check.md` und gegebenenfalls `docs/konzept.md`.

### B1 PSDK-Init, Telemetrie, Widgets · MENSCH (B0-psdk-hello, A13)
- App startet auf dem Manifold auf dem Weg, den `B0-psdk-hello` bestätigt hat. Widgets inklusive HOLD erscheinen in Pilot 2, Telemetrie läuft mit 50 Hz ins Log, Telemetrie-UTC kommt im Zeit-Interface an. Drohne am Boden, Motoren aus.
- Falls nur der Start über `.dpk` geht: Der Mensch passt `scripts/fly.sh` an (geschützte Datei), bevor B1 weiterläuft.
- **Mensch-Entscheidung, festgehalten in `docs/progress.md`:** Wie wird im Flug gestartet und scharf geschaltet, wenn der LAN-Adapter abgezogen ist und kein SSH besteht? Grundsatz: nie scharf schalten, bevor der Adapter abgezogen ist.
- **Verify:** Log und Screenshot vom Menschen; `tools/metrics` bestätigt Telemetrie-Rate und UTC.

### B2 Steuerungshoheit · MENSCH (B1, B0-flight-control-sim)
- **Mit Simulator:** Hoheit holen und freigeben, Watchdog, Übernahme durch Pilot – mit dem eigenen Prüfprogramm, nie mit dem Flight-Controller-Menü des DJI-Samples.
- **Ohne Simulator (Ersatzweg):** Bench, Propeller ab, Motoren aus. Hoheit holen und abgeben und die Übernahme an der RC am Boden messen – nur falls die PSDK das am Boden ohne Motorstart zulässt. Sonst Befund „nicht am Boden prüfbar“ an den Menschen.
- **Verify:** Übernahme wird in < 100 ms erkannt, App geht in Hold.

### B3 Livebild und Erkennung auf dem Manifold · MENSCH (B1, A12, B0-streams)
- Stream dekodieren (NVDEC über FFmpeg/GStreamer oder DeepStream 6.3), YOLO als TensorRT-8.5-Engine, die auf dem Manifold mit `trtexec` gebaut wird. Dazu Tracker und Zielwahl per Widget; Latenz messen.
- Jede Leistungsmessung loggt Energiemodus und eingeschaltete CPU-Kerne mit. In B0 waren 4 von 8 Kernen aus.
- **Verify:** ≥ 25 fps, gemessene Latenz in `config/hardware.yaml` eingetragen (ungeschützt, neu), Planungszeit p95 auf dem Manifold < 300 ms.

### B4 Bench ohne Propeller · MENSCH (B3, B0-camera-gimbal-laser)
- Gimbal-Tilt und Zoom folgen der Person, Aufnahme startet und stoppt automatisch.

### B5 Lock-on im Schwebeflug · MENSCH (B4, B2)
- Vorher entscheidet der Mensch ausdrücklich, ob die Hinderniserkennung bei PSDK-Joystick-Steuerung als geprüft gilt (`B0-flight-control-sim` Teil B oder anderer Nachweis). Ohne diese Entscheidung kein Flug.
- Vor jedem Flug: USB-LAN-Adapter am Manifold abziehen und die Buchse abdecken (Handbuch Kap. 1.1: „When the port is not in use, make sure to cover it and tighten the thumb screw.“).
- **Verify aus Flug-Log:** Framing-Fehler RMS < 0,05 bei stehender Person, kein Pendeln.

### B6 Erste Fahrt: Orbit bei 50 % Tempo · MENSCH (B5)
### B7 Bewegte Ziele: Tracking und Side-Follow mit Jogger · MENSCH (B6)
### B8 Tele: Tele-Parallax und Dolly Zoom · MENSCH (B7)
### B9 Umgebung: Stereo-Karte oder Sicherheitszonen, Reveal · MENSCH (B8)
### B10 Restliche Fahrten, Feinschliff mit echten Logs · MENSCH (B9)

Für jede B-Aufgabe gilt: Der Loop liefert Code, Testauftrag und Auswerteskript. Nach dem Flug wertet der Loop das Log aus, vergleicht mit Sim und passt Gains oder Modelle an. Nie geändert werden `config/limits.yaml`, `config/metrics.yaml`, `scripts/fly.sh` und `CLAUDE.md`. Bedarf dort nur als Vorschlag in `docs/progress.md`.
