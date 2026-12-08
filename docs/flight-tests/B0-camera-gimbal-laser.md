# B0-camera-gimbal-laser – Kamera, Zoom, Laser, Gimbal-Tilt

**Art:** Bench am Boden. **Propeller: AB.** Motoren bleiben aus. **Der Gimbal bewegt sich in diesem Test.**
**Wer:** nur der Mensch. Erst nach erfolgreichem `B0-psdk-hello`.

## Ziel
1. Zoom: stufenlos oder in Schritten? Welche Brennweiten sind direkt ansteuerbar?
2. Belichtung und Weißabgleich sperren, Verschlusszeit setzen, Aufnahme starten und stoppen über den Camera Manager?
3. Laser-Entfernung über die PSDK abrufbar, mit welcher Rate?
4. Gimbal-Tilt per Winkel und per Geschwindigkeit steuerbar, in welchem Bereich?

## Tasten im DJI-Sample (Tag 3.18.0)

| Taste | Bedeutung laut Menü | In diesem Test |
| --- | --- | --- |
| `e` | Camera manager – Kamera interaktiv testen | erlaubt |
| `a` | Gimbal manager – steuert den Gimbal | erlaubt, nur Schritt 5 |
| `1` | Flight controller | **VERBOTEN** |
| `j` | Hms Enhance – „shake motor“ | **VERBOTEN** (Motor) |

## Vor dem Test
Ich lese den Quelltext der Gimbal- und Kamera-Samples aus Tag 3.18.0 und trage hier die genauen Untermenüs ein. Dann ist klar, ob das Gimbal-Sample freie Winkel annimmt oder eine feste Abfolge fährt. **Ohne diesen Eintrag Schritt 5 nicht ausführen.**

## Schritte
1. Sample aus `B0-psdk-hello` per SSH starten.
2. `e`: Zoom in kleinen Schritten verstellen und die gemeldeten Werte notieren.
3. `e`: Belichtungsmodus, Verschluss und Weißabgleich lesen und setzen. Eine Aufnahme von 10 s starten und stoppen.
4. `e`: Gibt es einen Punkt für Laser-Entfernung? Falls ja, eine Wand in 5–20 m anpeilen und Distanz und Rate notieren. Falls nein, notieren.
5. `a`: Gimbal-Tilt gemäß dem Eintrag oben, nur Tilt.

## Grenzen und Abbruch
- Propeller ab. Gimbal frei beweglich, nichts im Schwenkbereich, Schutzkappe ab.
- Abbruch: Strg+C, dann Drohne ausschalten.

## Erwartetes Ergebnis
Je Punkt: geht ja oder nein, Wertebereich, Rate, Fehlercodes.

## Danach ablegen
- Konsolenausgabe `logs/field/B0-camera-gimbal-laser-<datum>.txt`, die Testaufnahme, Notizen zu Zoomstufen und Laserrate.
