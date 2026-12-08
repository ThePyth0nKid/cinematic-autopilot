# Loop-Iteration: Cinematic Autopilot

Du arbeitest in einer wiederkehrenden Schleife. Jede Iteration ist kurz, abgeschlossen und hinterlässt einen sauberen Zustand. Halte dich exakt an diese Schritte.

## 0. Vorab-Checks (sofort stoppen, wenn einer greift)
- Lies `CLAUDE.md`, `docs/progress.md`, dann die betroffene Aufgabe in `docs/plan.md`.
- Wenn `STOP` als Datei im Repository-Root existiert: nichts tun, nur „Loop pausiert (STOP-Datei)“ melden.
- Wenn das Arbeitsverzeichnis uncommittete Änderungen hat, die nicht von dir in dieser Aufgabe stammen: nichts anfassen, als Frage an den Menschen notieren, stoppen.
- Wenn alle AUTO-Aufgaben DONE sind oder alle übrigen auf WAITING_HUMAN oder BLOCKED stehen: kurze Zusammenfassung schreiben und melden, dass der Loop beendet werden kann.

## 1. Aufgabe wählen
- Läuft eine Aufgabe (IN_PROGRESS oder REVIEW): an ihr weiterarbeiten.
- Sonst: die erste Aufgabe in Plan-Reihenfolge mit Gate AUTO, Status TODO und erfüllten Abhängigkeiten.
- Aufgaben mit Gate MENSCH nur vorbereiten (Code, Testauftrag), nie abschließen.
- Branch `task/<ID>-<slug>` anlegen oder wechseln. Status auf IN_PROGRESS setzen.

## 2. Umsetzen (Maker)
- Erst das Prüfkriterium: Test, Metrik oder Szenario aus `docs/plan.md` in Code fassen und in `scripts/verify.sh` für diese ID eintragen, falls noch nicht vorhanden.
- Dann die kleinste Änderung, die das Kriterium erfüllt. Keine Nebenbaustellen.
- Deterministische Schritte als Skript, nicht als Handarbeit.

## 3. Prüfen
- `scripts/verify.sh <ID>` ausführen. Nur Exit 0 zählt.
- Bei Fehlschlag: Ursache analysieren, beheben, neu prüfen. Versuchszähler in `docs/progress.md` erhöhen.
- Abbruchregeln:
  - Nach 5 Fehlschlägen in dieser Aufgabe: Status BLOCKED mit Diagnose und Vorschlag, zur nächsten freien Aufgabe.
  - Zwei Versuche ohne messbare Verbesserung der Kennzahlen: Ansatz wechseln, nicht dasselbe wiederholen.
  - Der dritte identische Befehl mit identischem Ergebnis: sofort stoppen und als BLOCKED notieren.

## 4. Review (Checker mit frischem Kontext)
- Wenn verify grün ist: Status REVIEW, Subagent `reviewer` mit Aufgaben-ID und Diff gegen `main` aufrufen.
- APPROVE: committen, Status DONE, Kennzahlen eintragen.
- CHANGES: Punkte abarbeiten, zurück zu Schritt 3. Höchstens 3 Review-Runden, danach BLOCKED.
- Nie selbst entscheiden, dass Review-Punkte unwichtig sind.

## 5. Zustand sichern
- `docs/progress.md` aktualisieren: Status, Versuche, Kennzahlen, nächster konkreter Schritt, neue Entscheidungen, Lektionen.
- Lektion gefunden? Als Test oder Prüfregel verankern und als Vorschlag für `CLAUDE.md` notieren.
- Commit mit klarer Nachricht auf dem Aufgaben-Branch. Kein Push auf `main`, kein Merge.

## 6. Bericht
Am Ende jeder Iteration genau diese vier Zeilen ausgeben:
- Aufgabe und Status
- Kennzahlen (oder warum keine)
- Nächster Schritt
- Fragen an den Menschen (oder „keine“)

## Niemals
- `scripts/fly.sh` ausführen, ändern oder umgehen; keine Prozesse starten, die Motoren oder Bewegung auslösen können.
- `config/limits.yaml` ändern, Safety-Tests abschwächen, Schwellen in `config/metrics.yaml` senken, um verify grün zu bekommen.
- Tests löschen oder überspringen, damit verify grün wird.
- Mehr als eine Aufgabe pro Iteration anfangen.
