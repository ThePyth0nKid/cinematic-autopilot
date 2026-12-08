# B0-streams – Livestreams und Stereo-Bilder

**Art:** Bench am Boden. **Propeller: AB.** Motoren bleiben aus.
**Wer:** nur der Mensch. Erst nach erfolgreichem `B0-psdk-hello`.

## Ziel
1. Welche Kamerastreams liefert die PSDK auf der 4E (Weit 24 mm, Mittel-Tele 70 mm, Tele 168 mm), in welcher Auflösung und Bildrate?
2. Wie groß ist die Latenz vom Bild bis zur App?
3. Liefert die PSDK auf der 4E Stereo-Bilder der Hinderniskameras?

## Tasten im DJI-Sample (Tag 3.18.0)

| Taste | Bedeutung laut Menü | In diesem Test |
| --- | --- | --- |
| `n` | H.264 liveview – speichert H.264-Dateien | erlaubt |
| `r` | Dual H.264 liveview – zwei Streams | erlaubt |
| `d` | Stereo vision view – Stereobild anzeigen | erlaubt |
| `1` | Flight controller | **VERBOTEN** |
| `j` | Hms Enhance – „shake motor“ | **VERBOTEN** (Motor) |
| `a` | Gimbal manager | **VERBOTEN** |
| `i` | AI sample (braucht `.dpk`) | nicht in diesem Test |

## Schritte
1. Sample aus `B0-psdk-hello` per SSH starten.
2. `n` und `r`: Für jede angebotene Kamera Auflösung, Bildrate und Codec aus der Ausgabe notieren. Die H.264-Dateien bleiben im Arbeitsordner.
3. Latenz grob messen: Handy mit Stoppuhr in Millisekunden vor die Kamera halten. Bildschirm des Manifold (Browser auf `http://<manifold-ip>:6080`, noVNC) und Handy gemeinsam fotografieren, drei Wiederholungen.
4. `d`: Kommen Graubilder an? Welche Kamerapaare, welche Auflösung?

## Grenzen und Abbruch
- Propeller ab.
- Abbruch: Strg+C, dann Drohne ausschalten.

## Erwartetes Ergebnis
Tabelle Stream → Auflösung, fps, Codec, Latenz. Stereo-Bilder ja oder nein.

## Danach ablegen
- Konsolenausgabe `logs/field/B0-streams-<datum>.txt`, Latenzfotos, je eine kurze H.264-Datei pro Stream.
