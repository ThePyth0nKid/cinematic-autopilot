# Cinematic Autopilot

**Eine Drohne, die Kamerafahrten um eine Person selbst fliegt.** Open Source, gebaut in der Öffentlichkeit, Schritt für Schritt.

DJI Matrice 4E + DJI Manifold 3 (NVIDIA Orin NX) + DJI Payload SDK. Ein Kameramann wählt in DJI Pilot 2 per Widget eine Person und eine Fahrt (Lock-on, Orbit, später Dronie, Tracking, Tele-Parallaxe). Die App auf dem Manifold erkennt die Person, plant die Fahrt und fliegt sie, mit der Person sauber im Bild. Der Pilot kann jederzeit übernehmen.

> English version: [README.en.md](README.en.md)

> ⚠️ **Sicherheit zuerst.** Das ist experimentelle Flugsoftware. Sie steuert ein Fluggerät über 1 kg in der Nähe von Menschen. Nutzung auf eigene Gefahr, nur mit den nötigen Zertifikaten, Versicherung und Genehmigungen deines Landes, nur mit einem Piloten, der jederzeit übernehmen kann. Siehe [Sicherheit](#sicherheit).

## Stand

| Was | Stand |
| --- | --- |
| Bestandsaufnahme der Hardware (B0) | ✅ [docs/hardware-check.md](docs/hardware-check.md) |
| Sprint bis zum ersten echten Flug (10.12.2026) | 🔄 [docs/sprint-2026-12-10.md](docs/sprint-2026-12-10.md) |
| Fortschritt, Entscheidungen, Lektionen | [docs/progress.md](docs/progress.md) |
| Entwicklertagebuch | [docs/devlog/](docs/devlog/) |

## Was wir bisher gelernt haben

- **Der Manifold 3 hängt nicht per USB am PC.** Seine USB-C-Buchse nimmt nur Geräte wie Docks und Sticks. Ein USB-LAN-Adapter darin bringt ihn ins Netz, dann geht SSH.
- **Die PSDK liegt nicht auf dem Gerät.** Sie kommt von [dji-sdk/Payload-SDK](https://github.com/dji-sdk/Payload-SDK) (wir nutzen 3.18.0).
- **Die Systemuhr des Manifold stimmt nicht.** Zeit kommt aus der Telemetrie der Drohne.
- **DJI Assistant 2 simuliert die Matrice 4E.** Darin lässt sich die Flugsteuerung testen, ohne dass sich ein Motor dreht.

## Aufbau

| Ordner | Inhalt |
| --- | --- |
| `docs/` | Konzept, Plan, Bestandsaufnahme, Testaufträge (`docs/flight-tests/`), Devlog |
| `config/` | Parameter; `limits.yaml` und `metrics.yaml` sind geschützt und ändert nur der Mensch |
| `scripts/` | `fetch_psdk.sh` (holt die PSDK), `verify.sh` (Abnahme je Aufgabe), `fly.sh` (nur der Mensch) |
| `tools/scrub/` | Prüfung, dass nichts Privates ins Repo kommt (läuft als Git-Hook und in CI) |
| `third_party/` | wird geholt, nie eingecheckt (PSDK, GoogleTest) |

## Bauen

Die DJI Payload SDK darf laut DJI-Lizenz nicht weitergegeben werden. Deshalb liegt sie nicht in diesem Repo:

```bash
scripts/fetch_psdk.sh        # holt PSDK 3.18.0 nach third_party/psdk und prüft die Prüfsumme
```

Du brauchst eine eigene App im [DJI Developer Center](https://developer.dji.com/). App-ID, Key und Lizenz kommen in `.env.local` (Vorlage: `.env.local.example`) und nie ins Git.

## Sicherheit

Die harten Regeln stehen in [CLAUDE.md](CLAUDE.md). Kurz:

- Flüge startet nur der Mensch. Im Code gibt es keinen Startbefehl für Motoren.
- Übernimmt der Pilot, gibt die App die Steuerung ab und fordert sie **nie** zurück.
- HOLD-Widget, Watchdog, Zielverlust und jede Grenze führen sofort zum Schweben.
- Die eingebaute Hinderniserkennung bleibt immer an.
- Reihenfolge: Simulation → DJI-Simulator → Boden ohne Propeller → Flug mit halbem Tempo.

## Wie hier gearbeitet wird

Gebaut von einem Menschen zusammen mit [Claude Code](https://claude.com/claude-code) als KI-Entwickler. Jede Aufgabe hat ein messbares Abnahmekriterium (`scripts/verify.sh`), jede Änderung prüft ein unabhängiger Review-Agent. Regeln für Agenten: [AGENTS.md](AGENTS.md).

## Lizenz

- Code: [Apache-2.0](LICENSE)
- Dokumentation: [CC BY 4.0](LICENSES/CC-BY-4.0.txt)
- Drittanbieter: siehe [NOTICE](NOTICE). Die DJI Payload SDK unterliegt DJIs eigener Lizenz und ist nicht Teil dieses Repos.

DJI, Matrice, Manifold und DJI Pilot sind Marken von SZ DJI Technology Co., Ltd. Dieses Projekt ist nicht mit DJI verbunden.
