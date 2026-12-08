# Cinematic Autopilot

Eine DJI Matrice 4E soll Kamerafahrten um eine Person selbst fliegen. Der Kameramann tippt in DJI Pilot 2 auf „Lock-on“ oder „Orbit“, die Drohne fliegt los, und die Person bleibt im Bild. Der Pilot kann jederzeit übernehmen. Am 10. Dezember 2026 fliegt die erste Fassung zum ersten Mal.

Das Projekt entsteht öffentlich. Was schiefgeht, steht im [Devlog](docs/devlog/).

[English version](README.en.md) · [Sprint bis zum ersten Flug](docs/sprint-2026-12-10.md) · [Was auf dem Bordcomputer läuft](docs/hardware-check.md) · [Regeln für KI-Agenten](AGENTS.md)

> [!WARNING]
> Das ist experimentelle Flugsoftware. Sie steuert eine Drohne in der Nähe von Menschen und ist noch nie geflogen. Nutze sie nur mit den Zertifikaten, der Versicherung und den Genehmigungen, die dein Land verlangt, und nur mit einem Piloten, der jederzeit übernehmen kann.

## Der Plan bis Donnerstag

Jede Stufe fliegt nur, wenn ihr Tor vorher bestanden ist. Fällt ein Tor, fliegt die Stufe darunter.

| Stufe | Was die Drohne tut | Stand |
| --- | --- | --- |
| Rückfall | Die Personenerkennung läuft live mit, geflogen wird von Hand. | offen |
| Muss-0 | Der Gimbal folgt der Person, den Rest fliegt der Pilot. | offen |
| Muss | **Lock-on:** Die Drohne schwebt und dreht sich mit der Person mit, der Gimbal neigt nach. | offen |
| Soll | **Orbit:** ein Kreis mit 15 m Radius um eine stehende Person, 2 m/s. | offen |

```mermaid
flowchart LR
    G1["G1<br/>App spricht<br/>mit der Drohne"] --> G3a["G3a<br/>Übernahme und<br/>HOLD im Simulator"]
    G3a --> G2["G2<br/>Erkennung<br/>am Boden"]
    G2 --> G3b["G3b<br/>Lock-on und Orbit<br/>im Simulator"]
    G3b --> F["Do 10.12.<br/>erster Flug"]
```

Getestet wird im Simulator von DJI Assistant 2, mit der echten Drohne am USB-Kabel. Die Motoren bleiben aus, Fernsteuerung, Gimbal und Kamera sind echt. Die Tore im Detail stehen im [Sprint-Dokument](docs/sprint-2026-12-10.md).

## So greift es ineinander

```mermaid
flowchart LR
    CAM["Kamera der M4E"] --> DET["Erkennung<br/>YOLOX auf TensorRT"]
    DET --> TRK["Tracker"]
    TRK --> CTL["Regler<br/>Gieren und Gimbal"]
    UI["Widgets in Pilot 2"] --> SAF["Sicherheit<br/>Zustandsautomat"]
    CTL --> GATE["CommandGate"]
    SAF --> GATE
    GATE --> ADP["psdk_adapter"]
    ADP --> FC["Flugsteuerung<br/>der Drohne"]
    RC["Pilot an der<br/>Fernsteuerung"] -.->|übernimmt jederzeit| FC
```

Alles links vom Adapter ist gewöhnliches C++ ohne DJI-Code und läuft auch auf dem PC in Tests und Simulation. Flugbefehle kennt nur `CommandGate`. Es nullt veraltete Befehle, begrenzt Tempo und Gierrate und lässt keine Bewegung auf die Person zu. Den einzigen Aufruf an DJIs Flugsteuerung macht der Adapter, und ein Build-Check sorgt dafür, dass das so bleibt.

## Was der Code nie tut

- Motoren starten oder abheben. Starten und Landen macht der Pilot.
- Die Steuerung zurückfordern, nachdem der Pilot übernommen hat. Das gilt auch nach einem Neustart der App in der Luft.
- Die Hinderniserkennung abschalten oder die Notfallaktion bei Funkverlust deaktivieren.

Der HOLD-Knopf in Pilot 2, ein Watchdog (200 ms) und ein verlorenes Ziel (1,5 s) bringen die Drohne in den Schwebeflug. Die harten Regeln stehen in [CLAUDE.md](CLAUDE.md).

## Was wir am ersten Tag gelernt haben

Die Notizen vom 8. Dezember 2026, ausführlich im [Devlog](docs/devlog/2026-12-08.md):

- **Ein USB-Kabel vom Bordcomputer zum PC zeigt gar nichts.** Laut Handbuch nimmt die USB-C-Buchse des Manifold 3 nur Docks und Sticks. Ein USB-LAN-Adapter in derselben Buchse bringt ihn ins Netz, dann geht SSH.
- **Die Uhr des Manifold stand auf dem 19. August.** Ohne Zeitabgleich scheitert HTTPS auf dem Gerät mit „certificate is not yet valid“. Zeit nehmen wir deshalb aus der Telemetrie der Drohne.
- **Die DJI Payload SDK lag nicht auf dem Gerät.** Sie kommt von [GitHub](https://github.com/dji-sdk/Payload-SDK), wir nutzen Version 3.18.0.
- **DJIs Beispielprogramm hat eine Taste, die laut Menü die Motoren rütteln lässt.** Sein Flugsteuerungs-Beispiel schaltet außerdem die Notfallaktion bei Funkverlust ab. Beides übernehmen wir nicht, und der Build-Check lehnt solche Aufrufe ab.
- **DJI Assistant 2 kann die Matrice 4E simulieren** (ab Version 2.1.14). Andere Entwickler berichten, dass eine eigene PSDK-App dabei mitläuft. Wir prüfen das am Mittwoch mit unserer Drohne.

## Hardware

| Teil | Modell |
| --- | --- |
| Drohne | DJI Matrice 4E |
| Bordcomputer | DJI Manifold 3 am E-Port, NVIDIA Orin NX, JetPack 5.1.3, CUDA 11.4, TensorRT 8.5.2 |
| Fernsteuerung | DJI RC Plus 2 mit DJI Pilot 2 |
| Netz zum Bordcomputer | USB-LAN-Adapter mit Realtek RTL8156 in der USB-C-Buchse des Manifold |

## Bauen

Die App entsteht gerade im Sprint. Die Bauanleitung kommt mit dem ersten lauffähigen Stand. Was es jetzt schon gibt:

```bash
# im geklonten Repo:
git config core.hooksPath .githooks     # Datenschutz- und Sicherheitsprüfung vor jedem Commit
scripts/fetch_psdk.sh                   # holt die DJI Payload SDK 3.18.0 und prüft die Prüfsumme
```

DJIs Lizenz verbietet das Weitergeben der SDK, deshalb liegt sie nicht im Repo. Für die eigene Drohne brauchst du eine App im [DJI Developer Center](https://developer.dji.com/). Ihre Zugangsdaten kommen in `.env.local` auf dem Bordcomputer und nie ins Git.

## Wie hier gearbeitet wird

Ein Mensch und [Claude Code](https://claude.com/claude-code) als KI-Entwickler. Jede Aufgabe hat ein messbares Abnahmekriterium in `scripts/verify.sh`. Jede Änderung prüft ein zweiter, unabhängiger KI-Reviewer. Flüge startet nur der Mensch.

| Ordner | Inhalt |
| --- | --- |
| `docs/` | Konzept, Plan, Sprint, Bestandsaufnahme, Testaufträge in `docs/flight-tests/`, Devlog |
| `config/` | Parameter. `limits.yaml` und `metrics.yaml` ändert nur der Mensch. |
| `scripts/` | `fetch_psdk.sh`, `check_forbidden.sh`, `verify.sh` und `fly.sh` (nur für den Menschen) |
| `tools/scrub/` | prüft vor jedem Commit, dass keine privaten Daten ins Repo gelangen |

## Lizenz

Code unter [Apache-2.0](LICENSE), Dokumentation unter [CC BY 4.0](LICENSES/CC-BY-4.0.txt). Fremde Software steht in [NOTICE](NOTICE). Die DJI Payload SDK hat ihre eigene Lizenz und ist nicht Teil dieses Repos.

DJI, Matrice, Manifold und DJI Pilot sind Marken von SZ DJI Technology Co., Ltd. Dieses Projekt hat keine Verbindung zu DJI.
