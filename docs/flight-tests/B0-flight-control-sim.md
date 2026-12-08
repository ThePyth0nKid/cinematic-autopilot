# B0-flight-control-sim – Simulator, Steuerungshoheit, Hinderniserkennung

**Wer:** nur der Mensch. **Propeller: AB.**

Der Auftrag hat zwei Teile. Teil A ist sofort möglich und braucht keine App. Teil B ist **gesperrt**, bis es ein eigenes Prüfprogramm gibt.

**Das Menü `1` (Flight controller) des DJI-Samples wird für diesen Test nie benutzt.** Seine Unterpunkte holen die Steuerungshoheit und beginnen teils mit einem Start (Takeoff).

## Teil A – Gibt es einen Simulator? (ohne App)
1. Drohne einschalten. Die USB-C-Buchse **am Fluggerät** (nicht am Manifold) mit dem Windows-PC verbinden.
2. DJI Assistant 2 (Enterprise) öffnen, Gerät wählen, nach „Simulator“ suchen.
3. Notieren: Simulator vorhanden ja oder nein. Falls ja: Bildschirmfoto der Simulator-Seite. Nichts starten.

## Teil B – Steuerungshoheit und Hinderniserkennung im Simulator (gesperrt)
Voraussetzungen, alle nötig:
- Teil A ergab „Simulator vorhanden“.
- Im Repo gibt es ein eigenes Prüfprogramm (vorbereitet in A13/B2). Es holt die Hoheit und gibt sie ab, meldet die Übernahme durch den Piloten und **startet nie einen Takeoff**. Joystick-Sollwerte sind hart auf höchstens 0,5 m/s begrenzt, die Laufzeit auf höchstens 10 s.
- Der Motor-Notstopp an der RC Plus 2 ist aus dem Handbuch der Matrice 4E hier eingetragen: ______ (vor dem Test ausfüllen).

Schritte:
1. Simulator in DJI Assistant 2 starten. **Abhaken, bevor irgendetwas läuft:**
   - [ ] Assistant 2 zeigt eine laufende Simulation.
   - [ ] Pilot 2 zeigt die Simulator-Anzeige.
   - [ ] Drohne mechanisch gesichert, Propeller ab.
2. Prüfprogramm per SSH starten: Hoheit holen, an der RC übernehmen, Meldung und Zeit notieren.
3. Mit dem Prüfprogramm 0,5 m/s auf ein simuliertes Hindernis zu. Bremst die Drohne selbst?

## Grenzen und Abbruch
- Nur im Simulator.
- **Bricht die Simulator-Verbindung ab (USB, Assistant 2): sofort Strg+C, nicht fortsetzen.**
- Abbruch: Pilot übernimmt an der RC, Strg+C, Motor-Notstopp laut Eintrag oben, Drohne ausschalten.

## Erwartetes Ergebnis
Simulator ja oder nein; Meldung der Pilot-Übernahme mit Zeit; Hinderniserkennung bei PSDK-Joystick aktiv ja oder nein.

## Danach ablegen
- Teil A: Bildschirmfoto. Teil B: Konsolenausgabe `logs/field/B0-flight-control-sim-<datum>.txt`.
