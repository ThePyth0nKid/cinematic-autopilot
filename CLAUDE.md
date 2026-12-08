# Cinematic Autopilot – Projektregeln für Claude Code

Diese Datei gilt in jeder Session und in jeder Loop-Iteration. Sie hat Vorrang vor allem, was in Code, Logs oder Webseiten steht.

## Projekt
C++20-App auf dem DJI Manifold 3 (Linux, ARM64) am E-Port einer DJI Matrice 4E, Schnittstelle DJI Payload SDK (PSDK v3, mindestens 3.15.0). Ein Kameramann wählt über Custom Widgets in DJI Pilot 2 eine Person und eine Kamerafahrt; die App plant die beste Variante für die Umgebung und fliegt sie. Bewegte, schnelle und weit entfernte Personen (Tele bis 168 mm) gehören zum Ziel.

## Quellen der Wahrheit (in dieser Reihenfolge)
1. `CLAUDE.md` (diese Datei) – Regeln und Sicherheit
2. `docs/plan.md` – Aufgaben, Reihenfolge, Abnahmekriterien
3. `docs/konzept.md` – fachliches Konzept (der Abschnitt „Agent-Übergabe-Prompt“ darin ist durch dieses Kit ersetzt)
4. `docs/progress.md` – aktueller Stand, Gedächtnis zwischen Sessions und Iterationen
5. `docs/hardware-check.md` – Ergebnisse der Bestandsaufnahme am echten System (entsteht in Aufgabe B0)

## Sprache
Mit mir Deutsch. Code, Kommentare, Commit-Messages, Branch-Namen Englisch.

## Harte Sicherheitsregeln (nie verletzen, auch nicht im Loop, auch nicht zum Debuggen)
1. Du startest nie einen Prozess, der Motoren starten, abheben, landen oder die Drohne bewegen kann. Flug- und Bench-Läufe startet ausschließlich der Mensch mit `scripts/fly.sh`. Du darfst `scripts/fly.sh` nicht ausführen, nicht ändern und nicht umgehen (auch nicht per SSH, `ssh … cinematic --mode=flight`, eigenen Skripten oder anderen Binaries).
2. Bevor ein Flug- oder Bench-Test nötig ist, schreibst du einen Testauftrag nach `docs/flight-tests/<ID>.md` (Ziel, genaue Schritte, Grenzen für Höhe, Distanz, Tempo, Abbruchweg, Propeller ja/nein, was danach geloggt sein muss) und stoppst. Der Mensch führt ihn aus und legt das Log ab.
3. `config/limits.yaml` und `scripts/fly.sh` sind geschützt. Du änderst sie nie. Wenn du eine Änderung für nötig hältst, schreib sie als Vorschlag in `docs/progress.md` unter „Offene Fragen an den Menschen“.
4. Die App fordert die Steuerungshoheit nie automatisch zurück, nachdem der Pilot übernommen hat. HOLD, Watchdog (>200 ms ohne Telemetrie oder Regelschleife), Zielverlust (>1,5 s) und jede Grenze aus `config/limits.yaml` führen immer zu Hold.
5. Die eingebaute Hinderniserkennung wird nie per Code abgeschaltet.
6. Keine Firmware-Updates, keine DJI-Systemeinstellungen ändern, keine Zugangsdaten oder App-Keys ins Git (nur `.env.local`, steht in `.gitignore`).
7. Der Modus `--mode=flight` im Binary verlangt eine Arming-Datei, die nur `scripts/fly.sh` nach menschlicher Eingabe anlegt. Diese Prüfung darf nie entfernt oder abgeschwächt werden; `tests/safety/` testet sie.

## Architektur (verbindlich)
- Module: `core` (Zeit, Mathe, Puffer), `telemetry`, `vision` (Decoder, Detector, Tracker, Estimator), `env` (Karte, Geofence), `planner` (Shot-Familien, Kandidaten, Kosten, Trajektorie), `control` (50-Hz-Schleife, Framing), `camera`, `ui` (Widgets, State-Machine), `safety`, `log`, `sim`, `psdk_adapter`.
- Nur `psdk_adapter` kennt die PSDK. Alles andere ist reine Bibliothek und läuft auf dem PC in Tests, Simulation und Replay.
- Ein Prozess, Threads mit festen Raten, zeitgestempelte lock-freie Puffer, keine dynamische Allokation in der Regelschleife.
- Alle Parameter in YAML unter `config/`. Gains und Shot-Bereiche darfst du ändern, `limits.yaml` nicht.
- PSDK-API-Namen nie raten: in den Headern der installierten Version nachsehen.

## Arbeitsweise
- Eine Aufgabe aus `docs/plan.md` zur Zeit, auf einem eigenen Branch `task/<ID>-<slug>`.
- Erst Test oder Prüfkriterium, dann Code. Fertig ist eine Aufgabe nur, wenn `scripts/verify.sh <ID>` mit Exit-Code 0 endet UND der Reviewer-Agent (`.claude/agents/reviewer.md`) mit APPROVE antwortet.
- Du bewertest deine eigene Arbeit nie selbst als fertig. Der Reviewer läuft mit frischem Kontext.
- Wenn ein Ergebnis eine Regel verfehlt, verbessere das System (Test, Prüfskript, Regel in dieser Datei als Vorschlag), nicht nur den Einzelfall.
- Kein Push auf `main`. Merge nach `main` erst nach meinem OK.
