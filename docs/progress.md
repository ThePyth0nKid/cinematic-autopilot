# Fortschritt

Diese Datei ist das Gedächtnis des Loops. Jede Iteration liest sie zuerst und aktualisiert sie zuletzt. Knapp halten: Stand, Entscheidungen, Blocker. Kein Tagebuch.

**Aktuell läuft der Sprint bis 10.12.2026:** [docs/sprint-2026-12-10.md](sprint-2026-12-10.md). Seine Tore stehen unten in einer eigenen Tabelle.

## Sprint-Tore

| Tor | Status | Beleg |
| --- | --- | --- |
| G1a DJI-Sample läuft, Widgets sichtbar | TODO | |
| G1b App-Gerüst, Telemetrie, Log, überlebt Adapter-Abzug | TODO | |
| G3a Hoheit und Safety im DJI-Simulator | TODO | |
| G2 Erkennung ≥ 20 fps, Gimbal folgt am Boden | TODO | |
| G3b Lock-on und Orbit im DJI-Simulator | TODO | |
| Code-Freeze | TODO | |

## Status (Plan)

| ID | Status | Branch | Versuche | Letztes Ergebnis |
| --- | --- | --- | --- | --- |
| A00 | TODO | | 0 | nach dem Sprint: Mac-Speicher frei, cmake |
| A01 | TODO | | 0 | nach dem Sprint: Container mit GCC 10 |
| A02 | TODO | | 0 | |
| A03 | TODO | | 0 | |
| A04 | TODO | | 0 | |
| A05 | TODO | | 0 | |
| A06 | TODO | | 0 | |
| A07 | TODO | | 0 | |
| A08 | TODO | | 0 | |
| A09 | TODO | | 0 | |
| A10 | TODO | | 0 | im Sprint vorgezogen als `safety` |
| A11 | TODO | | 0 | |
| A12 | TODO | | 0 | im Sprint vorgezogen als Erkennung auf dem Gerät |
| A13 | TODO | | 0 | im Sprint vorgezogen als `psdk_adapter` |
| A14 | TODO | | 0 | |
| B0 | REVIEW | | 1 | `docs/hardware-check.md`; DONE, wenn die vier `B0-*` abgeschlossen sind |
| B0-psdk-hello | WAITING_HUMAN | | 0 | entspricht G1a |
| B0-streams | WAITING_HUMAN | | 0 | nach G1a |
| B0-camera-gimbal-laser | WAITING_HUMAN | | 0 | nach G1a; Untermenüs der Samples vorher eintragen |
| B0-flight-control-sim | WAITING_HUMAN | | 0 | Teil A sofort; Teil B ersetzt durch G3a |

Statuswerte: TODO, IN_PROGRESS, REVIEW, DONE, BLOCKED (mit Grund), WAITING_HUMAN (mit Verweis auf Testauftrag oder Frage).

## Entscheidungen
- 2026-12-08: Zugang zum Manifold über einen USB-LAN-Adapter im Heimnetz. Die USB-C-Buchse des Manifold verbindet laut Handbuch keinen Computer.
- 2026-12-08: Öffentliches Repo, neue Historie. Lizenz Apache-2.0 (Code) und CC BY 4.0 (Doku), weil eine proprietäre DJI-Bibliothek gelinkt wird.
- 2026-12-08: PSDK 3.18.0 von GitHub, geholt per Skript, nie eingecheckt (DJI-EULA).
- 2026-12-08: Sprint in C++17, Build auf dem Manifold mit GCC 9.4.
- 2026-12-08: Personenerkennung mit YOLOX (Apache-2.0) statt Ultralytics (AGPL).

## Gelernte Lektionen
- Die Start-Annahmen „USB-C direkt am Rechner“ und „feste Adresse in einem USB-Netz“ stimmten nicht. Für „PSDK vorinstalliert“ fand sich in lesbaren Pfaden nichts. Regel: Fakten zum Gerät kommen nur mit Beleg ins Konzept.
- Das DJI-Sample-Menü enthält Punkte, die Motoren bewegen (`[1]` Flight controller, `[j]` „shake motor“). Testaufträge nennen erlaubte Tasten als Positivliste aus dem Quelltext des verwendeten Tags.
- Das DJI-Flugsteuerungs-Sample schaltet die Notfallaktion bei Funkverlust ab und setzt eine feste Remote-ID. Daraus wurde ein Build-Check gegen genau diese Aufrufe.
- Die Systemuhr des Manifold ist keine Zeitquelle, und TLS-Downloads auf dem Gerät scheitern daran.

## Offene Fragen an den Menschen
1. **`CLAUDE.md`** (geschützt) nennt C++20. Vorschlag: „Sprint in C++17 auf GCC 9.4; danach C++20 im Umfang von GCC 10 im Container.“ Dazu: „Die Systemuhr des Manifold ist keine UTC-Quelle.“
2. **`scripts/fly.sh`** (geschützt): Diff zur Freigabe am Mittwoch, 19 Uhr:
   - `dji_app_ctl stop Smart3DExplore`
   - Start mit `setsid nohup`
   - PID und SHA in eine Datei
   - kein Auto-Neustart
   - Logs nach der Landung holen
3. **`config/limits.yaml`** (geschützt): Vorschlag für Donnerstag:

   | Grenze | Wert |
   | --- | --- |
   | Höhe | 30 m |
   | Entfernung | 100 m |
   | Horizontal | 3 m/s |
   | Vertikal | 1,5 m/s |
   | Gierrate | 15 °/s |
   | Abstand zur Person | ≥ 8 m |
4. **Feld-Netz:** Reiserouter oder Mac mit Internetfreigabe. Ohne DHCP bekommt das Manifold keine Adresse.
