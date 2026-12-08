# B0-psdk-hello – PSDK-App startet, Widgets erscheinen

**Art:** Bench am Boden. **Propeller: AB.** Motoren bleiben aus.
**Wer:** nur der Mensch. Claude startet nichts davon.
**Reihenfolge:** Dieser Test kommt vor allen anderen `B0-*`.

## Ziel
1. Verbindet sich eine **per SSH gestartete** App mit der Drohne, oder geht das nur über den App-Manager (`.dpk`)? Davon hängt `scripts/fly.sh` ab.
2. Erscheinen Custom Widgets in Pilot 2? Lassen sich Tasten der RC Plus 2 darauf legen?
3. Läuft die App, während DJIs `Smart3DExplore` läuft?
4. Liefert die PSDK Datum und Uhrzeit (GPS), obwohl die Systemuhr falsch geht?
5. Läuft die App weiter, wenn der USB-LAN-Adapter abgezogen wird? (Wichtig für den Flugstart ohne SSH.)

## Voraussetzungen
- PSDK 3.18.0 von GitHub (`dji-sdk/Payload-SDK`, Tag `3.18.0`).
- App-ID, App-Key, App-License und Developer-Account aus dem DJI-Developer-Center. Sie stehen nur lokal in `.env.local` und `dji_sdk_app_info.h`, nie im Git.
- Drohne an, RC Plus 2 mit Pilot 2 an, Manifold-LED langsam grün.

## Das Menü des DJI-Samples (Tag 3.18.0, `samples/sample_c++/platform/linux/manifold3/application/main.cpp`)

Die Widgets startet das Sample schon beim Programmstart (`DjiTest_WidgetStartService` in `application.cpp`). Für diesen Test wird **keine Menütaste gebraucht**.

| Taste | Bedeutung laut Menü | In diesem Test |
| --- | --- | --- |
| `0` | Fc subscribe – Quaternion und GPS-Daten lesen | erlaubt (nur lesen, für Ziel 4) |
| `2` | HMS info – Systemmeldungen lesen | erlaubt |
| `3` | Network state & custom HMS | erlaubt |
| `1` | Flight controller – Flugsteuerung | **VERBOTEN** |
| `j` | Hms Enhance – „shake motor and play sound“ | **VERBOTEN** (Motor) |
| `a` | Gimbal manager – bewegt den Gimbal | **VERBOTEN** |
| alle anderen | Kamera, Stereo, Liveview, RTK, Lidar, Radar, AR, MOP | in diesem Test nicht drücken |

## Schritte
1. Auf dem Manifold in `~/psdk-test` das Sample `samples/sample_c++/platform/linux/manifold3` nativ bauen. Die App-Daten trägst du in `dji_sdk_app_info.h` ein.
2. Systemzeit notieren: `date -u`.
3. Sample per SSH starten, **Smart3DExplore läuft dabei weiter**. Keine Taste drücken, nur die Ausgabe beobachten.
4. In Pilot 2 nachsehen: Erscheint die App, erscheinen die Widgets?
5. In Pilot 2 unter den Einstellungen der Fernsteuerung prüfen, ob sich eine benutzerdefinierte Taste auf ein Widget legen lässt.
6. Taste `0` drücken: Stehen in den GPS-Daten auch Datum und Uhrzeit? Notieren und mit der echten Zeit vergleichen.
7. USB-LAN-Adapter am Manifold abziehen, 30 s warten. Bleiben die Widgets in Pilot 2 da? Adapter wieder einstecken, per SSH neu verbinden. Läuft das Sample noch (`ps aux | grep -i sample`)?
8. Sample mit Strg+C beenden.
9. Nur falls Schritt 3 scheitert, weil Smart3DExplore stört: **Nicht selbst stoppen.** Notieren und mich fragen. Den DJI-Dienst stoppt man nur mit sudo, das ist eine Änderung am DJI-System.
10. Nur falls die App per SSH keine Verbindung bekommt: das Sample mit `tools/build_dpk/build_dpk.sh -i app.json` verpacken. In `app.json` muss `user_app_id` der App-ID im Code gleichen und `firmware_version` (xx.xx.xx.xx) der Version in `application.cpp`. Dann über Pilot 2 → Application Management installieren und starten.

## Grenzen und Abbruch
- Propeller ab, Drohne steht am Boden, nichts in Reichweite der Rotoren.
- Abbruch beim SSH-Start: Strg+C, dann Drohne ausschalten.
- Abbruch beim `.dpk`: App in Pilot 2 → Application Management beenden, sonst Drohne ausschalten.

## Erwartetes Ergebnis
- Init per SSH-Start gelingt, oder nur per `.dpk` (dann ist das der Befund).
- Widgets in Pilot 2 sichtbar.
- Klar ist, ob Smart3DExplore stört, ob GPS-Zeit kommt und ob die App das Abziehen des Adapters übersteht.

## Danach ablegen
- Konsolenausgabe als `logs/field/B0-psdk-hello-<datum>.txt`.
- Screenshot aus Pilot 2 mit den Widgets.
- Notiz: SSH-Start ja/nein, `.dpk` nötig ja/nein, RC-Tasten ja/nein, GPS-Zeit ja/nein, Smart3DExplore stört ja/nein, App überlebt Abziehen ja/nein.
