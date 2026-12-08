# B0 – Bestandsaufnahme Manifold 3

Stand: 2026-12-08. Erhoben per SSH vom Windows-PC, nur lesende Befehle.

**Belege:**

| Kürzel | Quelle |
| --- | --- |
| [B] | Rohbelege (Befehlsausgaben vom 2026-12-08); privat beim Maintainer, weil sie Netzadressen enthalten |
| [S] | in der Sitzung beobachtet; der Befehl steht dabei |
| [GH] | GitHub `dji-sdk/Payload-SDK` |
| [HB] | Handbuch Manifold 3 v1.2 |

Was nur geschlossen ist, steht als **Vermutung** oder **ungeprüft** da.

## Kurzfazit

- Das Manifold ist im Heimnetz per SSH erreichbar (Windows-PC mit Schlüssel). Vom Mac antwortet Port 22, ein Mac-Schlüssel ist noch nicht eingetragen. Der Weg führt über einen USB-LAN-Adapter in der USB-C-Buchse des Manifold, nicht über ein USB-Kabel zum Rechner.
- Auf dem Gerät läuft JetPack 5.1.3 (L4T R35.5.0) mit CUDA 11.4, TensorRT 8.5.2, DeepStream 6.3 und OpenCV 4.5.4 mit CUDA. Der Compiler ist GCC 9.4.
- **In den für `dji` lesbaren Pfaden liegen keine PSDK-Entwicklungsdateien** (Header, `libpayloadsdk`, Samples, `.dpk`). Die DJI-Laufzeit (`dji_sdk_agent`) läuft. Root-Bereiche wie `/vendor_app/Smart3DExplore` sind ungeprüft. Für die Entwicklung kommt die PSDK 3.18.0 von GitHub.
- **Die Systemuhr geht falsch** (19.08.2026 statt 08.12.2026, kein NTP). Für Sonnenstand und Log-Zeiten darf die App ihr nicht trauen.

## Verbindung

| Punkt | Befund | Beleg |
| --- | --- | --- |
| USB-C Manifold → PC | Geht nicht. Windows erkennt kein Gerät, kein Treiberfehler. | [HB] Kap. 1.1: „does not support connecting a computer directly“; [S] `pnputil /enum-devices /connected` und `/problem` |
| Funktionierender Weg | USB-LAN-Adapter Realtek RTL8156 (2,5 GbE, Treiber `cdc_ncm`) in der USB-C-Buchse des Manifold, Kabel an den Switch | [B] `lsusb`; [B] `readlink …/eth0/device/driver` |
| Adresse | per DHCP vom Heimrouter; der Router löst auch den Hostnamen des Geräts auf | [B]; [S] `nslookup` |
| SSH | OpenSSH 8.2p1. `PubkeyAuthentication yes`; `PasswordAuthentication` ist nicht gesetzt (OpenSSH-Standard: erlaubt). Der Server bietet `publickey,password` an. Schlüssel des Windows-PCs eingetragen. | [B] `ssh -V`, `grep … sshd_config`; [S] `ssh -v`, `ssh -o BatchMode=yes dji@<manifold-ip> echo ok` → `ok` |
| Mac → Manifold | Port 22 vom Mac erreichbar; Mac-Schlüssel nicht eingetragen | [S] `nc -z <manifold-ip> 22` auf dem Mac |
| Internes Netz | Das Manifold hat eine USB-Netzschnittstelle `rndis0` in einem internen /24-Netz. Über die Brücke `l4tbr0` laufen Routen in sechs weitere interne Netze und eine zweite Route in das `rndis0`-Netz. Dazu kommt eine zweite Standardroute `default dev l4tbr0 metric 200`: Ohne `eth0`, also im Flug, geht Verkehr ins interne Netz. **Vermutung:** Das ist die Verbindung zum Fluggerät über den E-Port. `ip_forward` ist 0. Ob das interne Netz vom Heimnetz aus erreichbar ist, ist ungeprüft (Firewall braucht root). | [B] `ip route`, `cat /proc/sys/net/ipv4/ip_forward` |

## Fakten

| Bereich | Befund | Beleg |
| --- | --- | --- |
| Betriebssystem | Ubuntu 20.04.6 LTS, Kernel 5.10.192-tegra, aarch64 | [B] |
| Modul | Device-Tree: „NVIDIA Orin NX Developer Kit“ | [B] |
| CPU | 8 Kerne ARMv8, max. 1984 MHz. Online waren bei beiden Messungen nur die Kerne 0–3, obwohl der Energiemodus MAXN ist. **Vermutung:** DJIs Skript `/system/bin/offline_acpu.sh` oder die „adaptive power“-Funktion (PSDK 3.16.0) schaltet sie ab. | [B] `nvpmodel -q`, [B] `cpu/online`, `tegrastats`; [GH] Release 3.16.0 |
| RAM | 14834 MB, rund 12,8 GB verfügbar im Leerlauf; Swap 29668 MB aus acht zram-Geräten | [B] `free -m`, `swapon --show` |
| Speicher | NVMe WD SN530, 238,5 GB. `/` 27 GB (8,7 GB frei), zweite Partition gleicher Größe ohne Mountpunkt (**Vermutung:** A/B-Root). `/home`, `/usr`, `/etc`, `/var` sind Overlays (9,2 GB frei). `/open_app` 99 GB (94 GB frei). `/blackbox` 59 GB. | [B] `df`; [B] `lsblk` |
| JetPack | L4T R35.5.0 = JetPack 5.1.3 | [B] |
| CUDA / cuDNN | CUDA 11.4 (nvcc V11.4.315), cuDNN 8.6.0 | [B] |
| TensorRT | 8.5.2 (C++-Header und Python 8.5.2.2), `trtexec` unter `/usr/src/tensorrt/bin` | [B] |
| DeepStream / VPI | DeepStream 6.3, VPI 2.4.8 | [B] |
| OpenCV | 4.5.4 mit CUDA 11.4, GPU-Arch 8.7, ein CUDA-Gerät erkannt; C++-Header unter `/usr/local/include/opencv4`, Python `cv2` 4.5.4. Daneben Ubuntu-Laufzeitpakete OpenCV 4.2. `libopencv-dev` ist nicht installiert. | [B] |
| Python | 3.8.10 (Standard) und 3.9.5; pip 24.3.1; numpy 1.17.4, tensorrt 8.5.2.2, torchvision 0.15.1 **ohne** torch, jetson-stats 4.3.0. Es fehlen torch, onnxruntime und ultralytics. | [B] |
| Toolchain | gcc/g++ 9.4.0, dazu gcc/g++ 8. `aarch64-linux-gnu-g++` zeigt auf g++-9, das ist der Name aus dem PSDK-CMake. cmake 3.16.3, make 4.2.1, git 2.25.1. Es fehlen clang, ninja und Docker. | [B] |
| C++-Laufzeit | libstdc++6 10.5.0 (Quellpaket gcc-10), `libstdc++.so.6.0.28`; glibc 2.31 | [B] `dpkg -s libstdc++6` |
| Bibliotheken | Vorhanden: ffmpeg 4.2.7 (NVIDIA-Build) mit libavcodec-, libavformat- und libswscale-dev; eigen3 3.3.7; yaml-cpp-dev 0.6.2; libssl-dev 1.1.1f; gstreamer-dev 1.16; libusb-1.0 als Laufzeit. Nicht installiert: libgtest-dev, libusb-1.0-0-dev. | [B] `dpkg -l` |
| PSDK-Dateien | Keine Treffer als Benutzer `dji` in `/usr /home /opt /etc /var /open_app /data`. `/vendor_app/Smart3DExplore` ist für `dji` nicht lesbar. | [B] `find …` |
| DJI-Dienste | `dji_app_mgr`, `dji_sdk_agent`, `dji_sys`, `dji_sys_ctrl`, `dji_sec`, `dji_blackbox`, `dji_kmsg`, `dji_ftpd`, `dji_upgrade`, alle als root aus `/system/bin` | [B] `ps` |
| DJI-App | `Smart3DExplore` unter `/vendor_app`, läuft als Dienst. Zeitstempel 2026-05-09 laut Geräteuhr; die Uhr ist unzuverlässig. | [B] |
| DJI-Werkzeuge | `/system/bin/install.py` (Standardziel `/open_app/install`), `dji_app_ctl`, `payload_config.sh`, `sdk_agent_config.sh`, `netctl.sh`, `offline_acpu.sh`. Nur gelistet bzw. als Text gelesen, nichts ausgeführt. | [S] `ls /system/bin`, `head install.py` |
| App-Grenzen | `/system/etc/app_cgroup.json`: Gruppe `3rdserv` mit Speichergrenze 10 GiB, weich 8 GiB. **Vermutung:** Das gilt für Fremd-Apps. | [S] `head /system/etc/app_cgroup.json` |
| Offene Ports | 21, 22, 139, 445, 5900, 6080, 8080, alle auf allen Schnittstellen. Samba-Freigabe `aibox` = `/open_app`, nur lesend, Gruppe `nvidia`. Port 6080 ist noVNC (`websockify` auf 5900). Port 8080 antwortet mit einer HTML-Seite unbekannter Herkunft. | [B] `ss -tln`; [S] `smb.conf`, `ps`, `curl -I :8080` |
| Internet | Ja: Ping 1.1.1.1 (14 ms), DNS löst github.com auf. DNS-Server in dieser Reihenfolge: 114.114.114.114, 8.8.8.8, Router. `curl` fehlt. | [B]; [S] `resolv.conf` |
| Uhrzeit | Falsch: 19.08.2026 statt 08.12.2026. NTP inaktiv, RTC auf 1970. | [B] `timedatectl` |
| Temperatur | Leerlauf 39–42 °C, GPU 0 % | [B] `tegrastats` |
| Reste früherer Projekte | Keine Reste eigener früherer Projekte gefunden. Im Home liegen ein VS-Code-Server mit chinesischem Sprachpaket (Zeitstempel 2024-12-26 laut Geräteuhr), Nsight Systems und eine Bash-Historie mit 337 Zeilen. Deren einzige Treffer auf „psdk|payload|dpk“ sind zwei `dpkg`-Aufrufe. **Vermutung:** Werks-Reste von DJI. Nichts angefasst. | [B] |

## PSDK auf GitHub (Stand 2026-12-08) [GH]

- Neueste Version 3.18.0 vom 05.11.2026 (`gh api repos/dji-sdk/Payload-SDK/releases/latest`).
- Release-Notizen:
  - 3.15.0: „Added Manifold 3 support for Matrice 4E/4T with basic and advanced features.“
  - 3.16.0: externe Netzwerkadapter am Manifold 3, `install.py` ohne root, Attitude Mode und Kamera-Statusmeldungen (Modus, Zoom) für 4T/4E, „adaptive power“.
  - 3.17.0: Gimbal-Fehlerbehebung auf dem Manifold 3 und eine Korrektur für „the Release build compiled on Manifold 3“.
- `samples/sample_c++/platform/linux/manifold3`: CMake, `-std=c++11`, Compiler `aarch64-linux-gnu-g++`, `find_package(FFMPEG REQUIRED)`.
- `psdk_lib/lib/aarch64-linux-gnu-gcc/libpayloadsdk.a`.
- Das Sample startet die Widgets beim Programmstart (`DjiTest_WidgetStartService` in `application.cpp`, Tag 3.18.0).
- Das Hauptmenü (`main.cpp`, Tag 3.18.0) enthält `[1] Flight controller` und `[j] Hms Enhance – shake motor`. Die Testaufträge verbieten beide Tasten.
- Verpackt wird mit `tools/build_dpk/build_dpk.sh -i app.json`. `user_app_id` muss der App-ID im Code gleichen, `firmware_version` (xx.xx.xx.xx) der Version im Code.
- DJIs Doku-Seiten werden per JavaScript erzeugt und ließen sich nicht automatisch lesen.

## Offene Punkte aus `docs/konzept.md`

| Punkt | Stand |
| --- | --- |
| Verbindung Mac ↔ Manifold | **geklärt (mit Beleg):** nicht per USB-C. Über den USB-LAN-Adapter im Heimnetz; Port 22 vom Mac erreichbar. |
| OS, L4T, CUDA, TensorRT, Python-Pakete | **geklärt (mit Beleg):** siehe „Fakten“. |
| Installierte PSDK-Version | **geklärt für die Entwicklung:** keine PSDK-Entwicklungsdateien in lesbaren Pfaden. 3.18.0 von GitHub verwenden (Manifold 3 mit 4E ab 3.15.0). |
| Stereo-Bilder der Hinderniskameras | offen, braucht Test mit laufender PSDK-App → `B0-streams` (Sample-Taste `d`) |
| Livestreams, Auflösung, Latenz | offen, braucht Test mit laufender PSDK-App → `B0-streams` |
| Optik, Zoom stufenlos, Belichtung, Weißabgleich, Aufnahme | offen, braucht Test mit laufender PSDK-App → `B0-camera-gimbal-laser` |
| Laser-Distanz | offen, braucht Test mit laufender PSDK-App → `B0-camera-gimbal-laser` |
| Gimbal-Tilt per Winkel und Geschwindigkeit | offen, braucht Test mit laufender PSDK-App → `B0-camera-gimbal-laser` |
| Hinderniserkennung bei Joystick-Steuerung | offen, braucht Simulator und eigenes Prüfprogramm → `B0-flight-control-sim` Teil B (gesperrt) |
| DJI-Simulator für die 4E | unklar → `B0-flight-control-sim` Teil A (ohne App, sofort möglich) |
| RC-Plus-2-Tasten auf Widgets | offen, braucht Test mit laufender PSDK-App → `B0-psdk-hello` |
| Firmware-Stände zueinander passend | unklar. Ohne root ist per SSH kein Firmware-Stand ablesbar. Abgleich in DJI Assistant 2 oder Pilot 2. |

## Neue Punkte, die das Konzept nicht kannte

1. **Uhrzeit:** Die Systemuhr steht im August, NTP ist aus. Sonnenstand, Log-Zeitstempel und Dateinamen brauchen UTC aus der Telemetrie. Für die Regelung zählt nur die monotone Uhr. Ob die PSDK Datum und Uhrzeit liefert, klärt `B0-psdk-hello`.
2. **Eine App zur Zeit:** DJIs `Smart3DExplore` läuft schon als Dienst. Ob sie eine eigene App blockiert, klärt `B0-psdk-hello`.
3. **Startweg und Flugbetrieb:** Unklar ist, ob eine per SSH gestartete PSDK-App sich mit der Drohne verbindet. `scripts/fly.sh` setzt das voraus. Im Flug gibt es aber kein SSH: Der Adapter steckt in der USB-C-Buchse, und [HB] Kap. 1.1 sagt „When the port is not in use, make sure to cover it and tighten the thumb screw.“ Ob ein Adapter im Flug stecken darf, steht nirgends. Wie im Flug gestartet und scharf geschaltet wird, entscheidet der Mensch in B1. `B0-psdk-hello` prüft, ob die App das Abziehen des Adapters übersteht.
4. **Halbe CPU:** Im Leerlauf sind 4 von 8 Kernen aus. Leistungsmessungen in B3 loggen den Kernzustand mit.
5. **Offene Dienste im Heimnetz:** SSH mit erlaubtem Passwort-Login, VNC, FTP, Samba und Port 8080 sind im LAN erreichbar.
6. **Docks:** Für Strom, Stick und Netz gleichzeitig nennt die DJI-Supportseite zwei Docks: UGREEN CM512 und Anker A8380 (553, 8-in-1).

## Empfehlungen für `docs/plan.md`

1. **Compiler und Sysroot:**
   - C++20 nur im Umfang von **GCC 10**. Das Ziel-Binary entsteht in einem `linux/arm64`-Container auf Basis Ubuntu 20.04 mit `g++-10`.
   - Für CUDA 11.4, TensorRT 8.5.2 und OpenCV 4.5.4 braucht der Container einen passenden Sysroot: entweder ein L4T-r35-Basisimage oder ein vom Gerät lesend kopierter Sysroot (`/usr/local/cuda-11.4`, TensorRT-Header und -Bibliotheken, `/usr/local/include/opencv4` mit Bibliotheken).
   - `verify` prüft, dass das Binary kein `GLIBCXX` über 3.4.28 und kein `GLIBC` über 2.31 verlangt.
   - Ein nativer Build auf dem Gerät mit GCC 9 reicht für C++20 nicht. Als Ausweg bleibt `g++-10` aus focal-universe auf dem Gerät; die Installation entscheidet der Mensch.
2. **PSDK:** Version 3.18.0 fest einbinden (`third_party/psdk`, Tag und Commit dokumentiert). Den Manifold-3-Plattformcode der Samples als Vorlage für `psdk_adapter` nehmen. App-ID, Key und Lizenz kommen beim Build aus `.env.local` und landen nie im Git.
3. **YOLO-Laufzeit:** TensorRT 8.5.2 in C++ auf dem Gerät. ONNX-Export mit opset ≤ 17, FP16. Die Engine wird auf dem Manifold selbst mit `trtexec` gebaut. torch und onnxruntime braucht das Gerät nicht. Für Dekodierung und Inferenz ist DeepStream 6.3 eine Option.
4. **Apps starten:** In der Entwicklung per SSH, falls `B0-psdk-hello` das bestätigt. Ausgeliefert wird als `.dpk` (`build_dpk.sh` + `app.json`), installiert über Pilot 2 → Application Management oder FlightHub 2. Dafür ein Make-Ziel `dpk` in A13.
5. **Zeitquelle:** In A02 ein Zeit-Interface mit monotoner Uhr und UTC aus der Telemetrie. A09 rechnet den Sonnenstand nur aus der Telemetrie-UTC.
6. **Rechner:**
   - Mac: Loop und arm64-Container. Die Platte ist zu 96 % voll (7,8 GB frei), cmake fehlt. Vorher mindestens 30 GB freiräumen.
   - Windows-PC: A12 in WSL2 auf der RTX 4070.
   - Manifold: Messungen.
   - Lange Simulationsreihen (A09: 200 Läufe S7) gehören nach Hausregel auf einen Cluster-Runner.
7. **Testrahmen:** GoogleTest ist auf dem Gerät nicht installiert. Tests laufen auf Host und im Container, auf dem Manifold nur Laufzeit- und Leistungsmessungen.

## Testaufträge aus B0 (alle mit Propeller ab; `B0-psdk-hello` zuerst)

| Datei | Klärt |
| --- | --- |
| `docs/flight-tests/B0-psdk-hello.md` | PSDK-Init, Startweg SSH oder `.dpk`, Widgets, RC-Tasten, GPS-Zeit, Smart3DExplore, Abziehen des Adapters |
| `docs/flight-tests/B0-streams.md` | Livestreams, Auflösung, Latenz, Stereo-Bilder |
| `docs/flight-tests/B0-camera-gimbal-laser.md` | Zoom, Belichtung, Weißabgleich, Aufnahme, Laser, Gimbal-Tilt |
| `docs/flight-tests/B0-flight-control-sim.md` | Teil A: Simulator vorhanden? Teil B (gesperrt bis eigenes Prüfprogramm): Hoheit, Hinderniserkennung |
