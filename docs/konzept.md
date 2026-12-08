# Cinematic Autopilot – Konzept (Matrice 4E + Manifold 3)

Stand: 2026-12-08. Verbindliche fachliche Spezifikation. Regeln und Ablauf stehen in `CLAUDE.md`, `docs/plan.md` und `loop.md`.

## Ziel und Bedienkonzept

Ein Kameramann wählt per Tastendruck auf der Fernsteuerung eine Person und eine Kamerafahrt. Die Drohne plant daraus die beste Variante für die aktuelle Umgebung und fliegt sie, mit der Person sauber im Bild. Bewegte und schnelle Personen sowie Teleaufnahmen aus großer Distanz sind ausdrücklich Teil des Ziels.

**Rollen**

- **Pilot:** hält die Fernsteuerung, ist rechtlich verantwortlich und kann jederzeit übernehmen.
- **Kameramann:** bedient die Widgets in DJI Pilot 2 (kann dieselbe Person wie der Pilot sein).
- **Cinematic Autopilot:** C++-App auf dem Manifold 3, steuert Flug, Gimbal-Tilt, Zoom und Aufnahme.

**Widgets in DJI Pilot 2 (PSDK Custom Widget)**

| Widget | Typ | Wirkung |
| --- | --- | --- |
| Ziel wechseln | Button | Springt zur nächsten erkannten Person, Statusfenster zeigt die ID |
| Lock-on | Schalter | Hält die Person per Yaw und Tilt im Bild, Drohne bleibt auf Position |
| Fahrten (siehe Shot-Katalog) | Buttons | Plant und startet die Fahrt |
| Tempo | Schieberegler | Skaliert die Fahrtgeschwindigkeit (z. B. 0,5–1,5) |
| Distanz | Liste | Nah / Mittel / Weit (Weit nutzt Tele-Optik) |
| Aufnahme auto | Schalter | Startet und stoppt die Aufnahme automatisch mit der Fahrt |
| HOLD | Button | Bricht sofort ab und schwebt; immer sichtbar |

**Zustände der App:** Idle → Ziel gewählt → Lock-on → Planung → Fahrt → Ausklang → Lock-on. Aus jedem Zustand führen HOLD, Kontrollverlust, Zielverlust und jedes Sicherheitslimit sofort in den Zustand Hold.

## Hardware und Verbindungen

| Gerät | Rolle | Verbindung |
| --- | --- | --- |
| Mac (Apple Silicon) | Hauptentwicklung, Loop, ARM64-Builds | SSH zum Manifold über das Heimnetz (B0) |
| Windows-PC mit RTX 4070 (12 GB) | Vision: YOLO-Auswertung und Training | Cluster-Netz, WSL2 |
| Externe RTX 3060 (12 GB) im Cluster | Nebenjobs: lange Trainings- und Auswerteläufe | Cluster-Netz |
| Manifold 3 (Orin NX, ARM64, 100 TOPS) | App, Inferenz, Planung, Regelung | E-Port zur Drohne; SSH `dji@<manifold-ip>` über einen USB-LAN-Adapter in seiner USB-C-Buchse |
| Matrice 4E | Flug, Kameras 24/70/168 mm, Laser-Entfernungsmesser | Funk zur Fernsteuerung |
| DJI RC Plus 2 Enterprise mit Pilot 2 | Widgets, Livebild, App-Verwaltung des Manifold, Übernahme | Funk |

**Kamera-Eckdaten der 4E**

- Weitwinkel 24 mm mit 4/3-Sensor, Mittel-Tele 70 mm, Tele 168 mm mit bis zu 112× Hybrid-Zoom
- Video maximal 4K mit 30 fps, H.264 mit bis zu 60 Mbit/s
- Laser-Entfernungsmesser bis 1800 m bei 1 Hz
- Gimbal: Tilt -90° bis +35°, Pan nicht steuerbar (Schwenks laufen über das Yaw der Drohne)

**Manifold 3 – geprüft in B0 (2026-12-08, Belege in `docs/hardware-check.md`)**

- Ubuntu 20.04.6, L4T R35.5.0 (JetPack 5.1.3), CUDA 11.4, TensorRT 8.5.2, DeepStream 6.3, OpenCV 4.5.4 mit CUDA, GCC 9.4, glibc 2.31.
- **In den für `dji` lesbaren Pfaden liegen keine PSDK-Entwicklungsdateien** (Header, Bibliothek, Samples). Die DJI-Laufzeit `dji_sdk_agent` läuft. Version 3.18.0 kommt von GitHub (Manifold 3 mit 4E ab 3.15.0). FFmpeg mit Entwicklungsdateien, das die Samples verlangen, ist installiert.
- Zugang per SSH und VNC (5900, im Browser 6080), Benutzer `dji`.
- Die USB-C-Buchse des Manifold verbindet keinen Computer (Handbuch v1.2; Windows sah kein Gerät). Zugang über einen USB-LAN-Adapter in dieser Buchse, im Heimnetz per DHCP.
- Das Manifold hat ein internes USB-Netz (`rndis0`), vermutlich die Verbindung zum Fluggerät. Ob es vom Heimnetz aus erreichbar ist, ist ungeprüft (`ip_forward` = 0).
- Die Systemuhr geht falsch (kein NTP). UTC kommt aus der Telemetrie.
- DJIs App `Smart3DExplore` läuft bereits als Dienst.

**Manifold 3 – laut DJI-Doku, noch nicht geprüft**

- Entwicklung direkt auf dem Gerät oder per Cross-Compile; Release als `.dpk` (`tools/build_dpk/build_dpk.sh` mit `app.json`), Installation über Pilot 2 → Application Management oder FlightHub 2.
- Apps werden in Pilot 2 über die Kameraansicht gestartet; es läuft immer nur eine App.
- Ob eine per SSH gestartete App mit der Drohne spricht, klärt der Testauftrag `B0-psdk-hello`.
- LED: dauerhaft grün = Start, langsam grün = läuft, langsam gelb = Überhitzung.

## Systemarchitektur

Ein einziger C++-Prozess auf dem Manifold 3 verbindet Sensoren und Widgets über den Planer mit Flug, Gimbal und Kamera. Planer und Regler bleiben frei von der PSDK, damit sie auf dem PC testbar sind.

Datenfluss:

- Telemetrie (50 Hz), Livebild (24/70/168 mm), Stereo-Kameras (falls verfügbar), Widgets
- → `vision` (YOLO, Tracker mit Re-ID, Ziel in 3D, Kalman-Filter, Prädiktion), `env` (Voxelkarte, Geofence), `ui` (State-Machine, Zielwahl, Shot-Wahl)
- → `planner` (Kandidaten, Kosten, Minimum-Jerk-Trajektorie, Neuplanung 2–5 Hz)
- → `control` (50-Hz-Schleife: Bahn folgen, Framing über Yaw und Tilt)
- → Flug (Joystick-Sollwerte), Gimbal (nur Tilt), Kamera (Zoom, Aufnahme)
- `safety` (Watchdog, Limits, Pilot-Übernahme) steht neben allem und erzwingt jederzeit Hold. Jedes Modul schreibt ins Log für Replay auf dem PC.

## Module im Detail

Jede Zahl ist ein Startwert zum Tunen.

### 1. Telemetrie und Zeit
- PSDK-Subscriptions: Lage-Quaternion, Position (GPS/RTK), Geschwindigkeit, Höhe, Gimbal-Winkel, Flugmodus, Steuerungshoheit, Akku.
- Monotone Zeitbasis. Bild-Zeitstempel minus gemessene Stream-Latenz ergibt die Aufnahmezeit des Bildes.

### 2. Personen-Tracking (auch schnell und weit weg)
1. **Erkennung:** YOLO-Personenmodell (n oder s) auf der GPU des Manifold, Ziel 25–30 fps.
2. **Tracking mit Re-ID:** BoT-SORT oder ByteTrack plus Re-ID, damit das Ziel nach Verdeckung wiedergefunden wird.
3. **3D-Schätzung:** Sehstrahl aus Pixel, Intrinsik, Gimbal- und Fluglage; Schnitt mit dem Boden; Korrektur durch den Laser (1 Hz).
4. **Filter:** Kalman CV, für schnelle Ziele CTRV. Prädiktion um die Latenz nach vorn.
5. **Zielverlust:** bis 1,5 s weiter prädizieren, danach Hold.

### 3. Zoom und Optikwahl
- Optik folgt der gewünschten Bildgröße der Person (Totale, Halbtotale, Nah) und der Distanz: 24, 70 oder 168 mm.
- Brennweitenwechsel nur zwischen Fahrten oder als bewusster, langsamer Zoom-Effekt.
- Bei Tele werden die Framing-Gains mit dem Bildwinkel skaliert.

### 4. Umgebungsmodell
- Falls die PSDK auf der 4E Stereo-Bilder liefert: Disparität, Tiefe, lokale Voxelkarte (ca. 0,5 m, 60 m Radius).
- Sonst: konservative Sicherheitszonen plus Geofence.
- Die eingebaute Hinderniserkennung bleibt immer aktiv.

### 5. Shot-Planer
1. Jede Fahrt ist eine parametrische Familie im Ziel-Koordinatensystem.
2. Pro Tastendruck 50–200 Kandidaten (Radius, Höhe, Startwinkel, Richtung, Tempo, Brennweite).
3. Kosten: Kollisionsabstand, Verdeckung, Sonnenstand, Hintergrund, Parallaxe, Dynamik, Akku, Geofence, 180-Grad-Regel.
4. Gewinner wird Minimum-Jerk- oder B-Spline-Trajektorie mit separatem Yaw-Profil (Ease-in, Ease-out).
5. Neuplanung 2–5 Hz relativ zur Ziel-Prädiktion; Sprünge über 0,5 s eingeblendet.

### 6. Ausführung und Framing
- Regelschleife 50 Hz: Geschwindigkeits-Sollwerte (Erd-KS) plus Yaw über die PSDK-Joystick-Schnittstelle.
- Framing: Zielpunkt im Bild (Drittelregel, Blickraum), Vorsteuerung plus PI mit Deadband und Tiefpass.
- Grenzen für Yaw-Rate, Yaw-Beschleunigung, Ruck und Tilt-Rate entscheiden über den Film-Look.

### 7. Kamera und Aufnahme
- 4K30, höchste Bitrate; Belichtung und Weißabgleich vor der Fahrt sperren; Verschluss möglichst nah an 1/60 s.
- Aufnahme 2 s vor der Fahrt starten, 2 s nach dem Ausklang stoppen.

### 8. Logging und Replay
- Jeder Flug schreibt Telemetrie, Erkennungen, Pläne, Kosten und Befehle (MCAP).
- Replay-Tool auf dem PC lässt Planer und Regler offline neu laufen.

## Shot-Katalog

Alle Fahrten sind relativ zur Person definiert. Jede Fahrt: Ease-in (1–2 s), Hauptteil, Ease-out (1–2 s), danach Lock-on. Grundregeln: langsam fliegen, höchstens zwei Bewegungsachsen gleichzeitig, vor und nach der Bewegung weiter aufnehmen.

| Fahrt | Was die Drohne tut | Startwerte | Optik | Priorität |
| --- | --- | --- | --- | --- |
| Orbit | Kreis um die Person | 1,3–2,2 m/s, Radius 8–45 m, Höhe 3–25 m, max. 1,5 Runden | 24/70 mm | Hoch |
| Helix | Orbit und gleichzeitig steigen, Tilt folgt | eine Runde in 8–12 s, max. 2 Runden | 24 mm | Hoch |
| Dronie / Pull-Back | Rückwärts und steigend weg | 1,8–3,6 m/s, Endabstand 30–120 m | 24 mm | Hoch |
| Push-In | Langsam auf die Person zu | 0,9–1,8 m/s, stoppen bevor sie das Bild füllt | 24/70 mm | Hoch |
| Tilt Reveal | Vorwärts, Kamera kippt von unten zum Horizont | 2,2–4,5 m/s, Tilt ohne Pause | 24 mm | Hoch |
| Tracking / Side-Follow | Parallel neben der Person | Seitenabstand 6–18 m konstant | 24/70 mm | Hoch |
| Tele-Parallax | Weit entfernt seitlich fliegen, Tele auf Person | Distanz 80–400 m | 168 mm | Hoch |
| Dolly Zoom (Vertigo) | Fliegen und gegenläufig zoomen, Person bleibt gleich groß | Bildgröße konstant regeln | Zoom | Hoch, falls Zoom stufenlos |
| Reveal (Steigen) | Steigend hinter einer Kante hervor | 5–10 s | 24 mm | Mittel |
| Fly-by | Vorbeiflug mit Schwenk durch die Person | Yaw-Rate am Passierpunkt begrenzt | 24 mm | Mittel |
| Follow / Chase | Hinter der Person her | Tempo angleichen | 24 mm | Mittel |
| Pedestal | Senkrecht steigen, Kamera waagerecht | 1,3–2,7 m/s | 24 mm | Mittel |
| Top-Down | Kamera senkrecht nach unten | 30–120 m Höhe | 24 mm | Mittel |
| Parallax Orbit | Orbit mit nahem Vordergrund | Vordergrund 3–6 m | 24 mm | Spät, braucht Karte |
| Fly-Over | Tief anfliegen, spät steigen | 3,5–6,7 m/s | 24 mm | Spät, braucht Karte |
| Fly-Through | Durch eine Lücke | – | – | Nicht automatisieren |

Gestaltungsregeln: naher Vordergrund gibt Parallaxe (Bonus in der Kostenfunktion); 180-Grad-Regel zwischen Fahrten; nicht in die Sonne schwenken.

## Sicherheit und Recht

**Technische Regeln:** siehe `CLAUDE.md` (verbindlich). Kurz: Pilot kann immer übernehmen, App holt die Hoheit nie zurück; HOLD, Watchdog, Zielverlust und Limits aus `config/limits.yaml` führen zu Hold; eingebaute Hinderniserkennung bleibt an; Flüge startet nur der Mensch über `scripts/fly.sh`; Reihenfolge Simulation → Bench ohne Propeller → Flug mit 50 % Tempo.

**Recht in Deutschland (vor dem ersten Flug klären):** passende Betriebskategorie und Klassenkennzeichnung der 4E, Fernpiloten-Kompetenz, Registrierung, Versicherung; Sichtverbindung und Pilotenverantwortung gelten auch bei automatischen Fahrten; keine Überflüge über Unbeteiligte, geografische Zonen beachten (dipul.de); gefilmte Personen müssen einverstanden sein.

## Offene Punkte (in B0 und B-Tests klären)

Stand nach B0 (2026-12-08). Antworten mit Belegen in `docs/hardware-check.md`, Testaufträge in `docs/flight-tests/B0-*.md`.

- [x] Verbindung Mac ↔ Manifold: nicht per USB-C, sondern über einen USB-LAN-Adapter im Heimnetz. Vom Mac aus erreichbar.
- [x] OS, Jetson/L4T-Version, CUDA, TensorRT, Python-Pakete auf dem Manifold: geklärt.
- [x] Installierte PSDK-Version: keine; 3.18.0 von GitHub verwenden.
- [ ] Stereo-Bilder der Hinderniskameras über die PSDK auf der 4E verfügbar? → `B0-streams`
- [ ] Welche Livestreams (Weit, Mittel-Tele, Tele), Auflösung, Latenz? → `B0-streams`
- [ ] Optik, Zoom (stufenlos?), Belichtung, Weißabgleich, Aufnahme über den Camera Manager steuerbar? → `B0-camera-gimbal-laser`
- [ ] Laser-Distanz über die PSDK abrufbar? → `B0-camera-gimbal-laser`
- [ ] Gimbal-Tilt per Winkel und Geschwindigkeit steuerbar? → `B0-camera-gimbal-laser`
- [ ] Eingebaute Hinderniserkennung aktiv bei PSDK-Joystick-Steuerung? → `B0-flight-control-sim`
- [ ] DJI-Simulator für die 4E mit PSDK-Flugsteuerung verfügbar? → `B0-flight-control-sim`
- [ ] Physische Tasten der RC Plus 2 auf Widgets mappbar? → `B0-psdk-hello`
- [ ] Firmware-Stände von Drohne, Fernsteuerung und Manifold zueinander passend? Per SSH ohne root nicht ablesbar; in DJI Assistant 2 oder Pilot 2 prüfen.
- [ ] Neu: Startet eine per SSH gestartete PSDK-App mit Drohnenverbindung, oder nur `.dpk`? → `B0-psdk-hello`
- [ ] Neu: Liefert die PSDK eine UTC-Zeit? Blockiert `Smart3DExplore` eine eigene App? → `B0-psdk-hello`

## Quellen

- DJI Payload SDK: https://developer.dji.com/payload-sdk
- PSDK-Tutorial inkl. Manifold Quick Start: https://developer.dji.com/doc/payload-sdk-tutorial/en/
- Manifold Development Environment: https://developer.dji.com/doc/payload-sdk-tutorial/en/manifold-quick-start/manifold-development.html
- Manifold 3 Handbuch v1.2: https://dl.djicdn.com/downloads/Manifold_3/20250828/Manifold_3_User_Manual_v1.2_en.pdf
- Matrice 4 Series Specs: https://www.dji.com/support/product/matrice-4-series
- Payload-SDK auf GitHub: https://github.com/dji-sdk/Payload-SDK
- The Drone U – 14 Types of Shots: https://www.thedroneu.com/blog/types-of-shots-in-drone-cinematography/
