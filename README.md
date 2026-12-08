# Cinematic Autopilot

Cinematic Autopilot soll eine DJI Matrice 4E Kamerafahrten um eine Person selbst fliegen lassen. Der Kameramann tippt in DJI Pilot 2 auf einen Knopf, den die App dort einblendet, etwa „Lock-on“ oder „Orbit“. Die Drohne hält die Person dann von selbst im Bild. Mit der Pause-Taste der Fernsteuerung übernimmt der Pilot sofort wieder. Der erste Flugtest ist für den 10. Dezember 2026 angesetzt.

Fehler und Umwege schreiben wir ins [Devlog](docs/devlog/).

[English version](README.en.md) · [Sprint bis zum ersten Flug](docs/sprint-2026-12-10.md) · [Was auf dem Bordcomputer läuft](docs/hardware-check.md) · [Regeln für KI-Agenten](AGENTS.md)

> [!WARNING]
> Das ist experimentelle Flugsoftware. Sie soll eine Drohne in der Nähe von Menschen steuern und ist noch nie geflogen. Nutze sie nur mit den Zertifikaten, der Versicherung und den Genehmigungen, die dein Land verlangt, und nur mit einem Piloten, der mit der Pause-Taste übernehmen kann.

## Plan bis zum ersten Flug am 10. Dezember 2026

Vor jeder Stufe steht ein Test am Boden oder im Simulator, hier Tor genannt. Fällt ein Tor durch, fliegt am 10. Dezember die Stufe eine Zeile höher.

| Stufe | Was die Drohne tut | Braucht |
| --- | --- | --- |
| Rückfall | Die Personenerkennung läuft live mit, geflogen wird von Hand. | G1 |
| Gimbal folgt | Der Gimbal neigt sich der Person nach, den Rest fliegt der Pilot. | G1, G2 |
| Lock-on | Die Drohne bleibt auf der Stelle und dreht sich der Person nach. Der Gimbal neigt mit. | G3a, G3b, dazu ein kurzer Schwebetest |
| Orbit | Ein Kreis mit 15 m Radius um eine stehende Person, 2 m/s. | G3b |

```mermaid
flowchart LR
    G1["G1<br/>App spricht<br/>mit der Drohne"] --> G3a["G3a<br/>Übernahme und<br/>HOLD im Simulator"]
    G3a --> G2["G2<br/>Erkennung<br/>am Boden"]
    G2 --> G3b["G3b<br/>Lock-on und Orbit<br/>im Simulator"]
    G3b --> F["10.12.<br/>erster Flug"]
```

Vor dem Flug wollen wir im Simulator von DJI Assistant 2 testen. Die Drohne hängt dabei über die USB-C-Buchse am Fluggerät am PC, die Buchse am Manifold bleibt frei. Laut DJI-Support kann der Simulator die Matrice 4E ([#441](https://github.com/dji-sdk/Payload-SDK/issues/441)). Ein anderer Entwickler hat dabei eine eigene PSDK-App laufen lassen, mit einer Matrice 4TD ([#539](https://github.com/dji-sdk/Payload-SDK/issues/539)). Mit unserer 4E prüfen wir das am 9. Dezember. Die Tore im Detail stehen im [Sprint-Dokument](docs/sprint-2026-12-10.md).

## Vom Kamerabild zum Flugbefehl

```mermaid
flowchart TB
    CAM["Kamera der M4E"] --> IN["psdk_adapter<br/>Bild und Widgets"]
    UI["Widgets in Pilot 2"] --> IN
    IN --> DET["Erkennung<br/>YOLOX auf TensorRT"]
    DET --> TRK["Tracker"]
    TRK --> CTL["Regler<br/>Gieren und Gimbal"]
    IN --> SAF["Sicherheit<br/>Zustandsautomat"]
    CTL --> GATE["CommandGate"]
    SAF --> GATE
    GATE --> OUT["psdk_adapter<br/>Joystick"]
    OUT --> FC["Flugsteuerung<br/>der Drohne"]
    RC["Pilot an der<br/>Fernsteuerung"] -.->|"Pause-Taste"| FC
```

Alles zwischen den beiden Adapter-Kästen ist C++ ohne DJI-Code und lässt sich auf dem PC testen. Stand 8. Dezember 2026 liegen im Repo Dokumente und Prüfskripte, der C++-Code entsteht im Sprint.

Bewegungsbefehle gehen nur durch `CommandGate`. Befehle, die älter als 100 ms sind, setzt es auf null. Tempo und Gierrate deckelt es, eine Bewegung auf die Person zu lässt es nie durch. Der DJI-Aufruf für Bewegungsbefehle steht an genau einer Stelle im Adapter. `scripts/check_forbidden.sh` lehnt jede zweite Stelle ab und läuft vor jedem Commit und in der CI.

## Was die App nie tun darf

- Motoren starten oder abheben. Start und Landung macht der Pilot.
- Die Steuerung zurückfordern, nachdem der Pilot übernommen hat, auch nicht nach einem Neustart der App in der Luft.
- Die Hinderniserkennung abschalten oder die Notfallaktion bei Funkverlust verstellen.

Drückt der Kameramann HOLD, fehlen 200 ms lang Telemetrie oder Regelschleife oder ist die Person 1,5 s aus dem Bild, sendet die App höchstens 0,5 s Nullbefehle. Danach gibt sie die Steuerung an die Fernsteuerung zurück. Die vollständigen Regeln stehen in [CLAUDE.md](CLAUDE.md).

## Notizen vom 8. Dezember 2026

Ausführlich im [Devlog](docs/devlog/2026-12-08.md):

- Ein USB-Kabel vom Bordcomputer zum PC zeigt nichts. Laut Handbuch lässt sich an die USB-C-Buchse des Manifold 3 kein Computer direkt anschließen. Ein USB-LAN-Adapter in derselben Buchse bringt ihn ins Netz, dann geht SSH.
- Die Uhr des Manifold stand auf dem 19. August. Mit dieser Uhrzeit scheitert HTTPS auf dem Gerät. Die App soll die Zeit deshalb aus der Telemetrie der Drohne nehmen; ob die PSDK sie liefert, zeigt der erste Test mit der App.
- Auf dem Gerät fanden wir keine Entwicklungsdateien der DJI Payload SDK, also keine Header, Bibliothek oder Beispiele. Wir holen sie von [GitHub](https://github.com/dji-sdk/Payload-SDK), Version 3.18.0.
- Aus DJIs Beispielprogrammen übernehmen wir keinen Code. `scripts/check_forbidden.sh` lehnt Aufrufe ab, die Motoren starten, die Hinderniserkennung abschalten oder die Notfallaktion bei Funkverlust verstellen.

## Hardware

| Teil | Modell |
| --- | --- |
| Drohne | DJI Matrice 4E |
| Bordcomputer | DJI Manifold 3 am E-Port, NVIDIA Orin NX, JetPack 5.1.3, CUDA 11.4, TensorRT 8.5.2 |
| Fernsteuerung | DJI RC Plus 2 mit DJI Pilot 2 |
| Netz zum Bordcomputer | USB-LAN-Adapter mit Realtek RTL8156 in der USB-C-Buchse des Manifold |

## Bauen

Stand 8. Dezember 2026: Die App entsteht im Sprint bis zum 10. Dezember, die Bauanleitung folgt mit dem ersten lauffähigen Stand. Was es schon gibt:

```bash
# im geklonten Repo:
git config core.hooksPath .githooks     # Datenschutz- und Sicherheitsprüfung vor jedem Commit
scripts/fetch_psdk.sh                   # holt die DJI Payload SDK 3.18.0 und prüft die Prüfsumme
```

DJIs Endnutzer-Lizenz erlaubt nicht, Quelltext und Header der SDK weiterzugeben. Deshalb liegt sie nicht im Repo. Für die eigene Drohne brauchst du eine App im [DJI Developer Center](https://developer.dji.com/). App-ID, Schlüssel und Lizenz dieser App kommen in `.env.local` auf dem Bordcomputer und nie ins Git; `scripts/device/set_app_credentials.sh` legt die Datei an, ohne die Werte anzuzeigen.

## Wie hier gearbeitet wird

Den Code schreibt [Claude Code](https://claude.com/claude-code). Eine Aufgabe aus dem Plan gilt erst als fertig, wenn sie ihre Prüfung besteht und ein zweiter KI-Agent mit frischem Kontext den Diff freigibt. Über die Sprint-Tore und jeden Flug entscheidet der Maintainer. Flüge startet er von Hand über `scripts/fly.sh`.

| Ordner | Inhalt |
| --- | --- |
| `docs/` | Konzept, Plan, Sprint, Bestandsaufnahme, Testaufträge in `docs/flight-tests/`, Devlog |
| `config/` | Parameter. `limits.yaml` und `metrics.yaml` ändert nur der Maintainer. |
| `scripts/` | `fetch_psdk.sh`, `check_forbidden.sh`, `verify.sh`, `fly.sh` (startet nur der Maintainer) und `device/` für den Bordcomputer |
| `tools/scrub/` | prüft vor jedem Commit, dass keine privaten Daten ins Repo gelangen |

## Lizenz

Code unter [Apache-2.0](LICENSE), Dokumentation in `docs/` unter [CC BY 4.0](LICENSES/CC-BY-4.0.txt). Fremde Software steht in [NOTICE](NOTICE). Die DJI Payload SDK hat ihre eigene Lizenz und ist nicht Teil dieses Repos.

DJI, Matrice, Manifold und DJI Pilot sind Marken von SZ DJI Technology Co., Ltd. Das Projekt ist unabhängig und wird von DJI weder unterstützt noch geprüft. Alle weiteren Produktnamen gehören ihren Inhabern.
