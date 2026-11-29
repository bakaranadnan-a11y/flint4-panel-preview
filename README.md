# flint4-panel

Eine alternative Touchscreen-Anzeige für den GL.iNet Flint 4 (GL-BE14000) mit GL.iNet-Firmware. Die inoffizielle Weiterentwicklung von `glinet-panel-ui` nutzt den eingebauten Bildschirm über `/dev/fb0` und kann per Wischgeste zur GL.iNet-Originalanzeige wechseln.

[Frage stellen oder Fehler melden](https://github.com/bakaranadnan-a11y/flint4-panel-preview/issues/new?template=frage-oder-fehler.yml)

## Vorschau

Die Galerie zeigt alle 13 Displayseiten mit Beispieldaten. Die Router-Seite verwendet IP-Adressen aus den für Dokumentation reservierten Bereichen.

| UPLINK | Wetter |
| --- | --- |
| ![UPLINK mit Download, Upload, Verlauf und Spitzenwerten](docs/images/uplink.png) | ![Wetteransicht mit Wolkensymbol für Berlin](docs/images/weather.png) |
| **WLAN und WPS** | **WLAN-QR-Codes** |
| ![WLAN-Übersicht mit WPS-Taste](docs/images/wifi.png) | ![WLAN-Auswahl für QR-Codes](docs/images/qrcodes.png) |
| **Verbundene Geräte** | **Schnittstellen** |
| ![Liste verbundener Geräte](docs/images/clients.png) | ![Aktive und inaktive Netzwerkschnittstellen](docs/images/interfaces.png) |
| **Netzwerkbuchsen** | **System** |
| ![Netzwerkbuchsen mit Verbindungsstatus](docs/images/ports.png) | ![System mit CPU, RAM, Speicher und Temperatur](docs/images/system.png) |
| **Router** | **Helligkeit** |
| ![Router mit LAN-IP, WAN-IP und Laufzeit](docs/images/router.png) | ![Helligkeitsanzeige mit Minus- und Plus-Taste](docs/images/brightness.png) |
| **Neustart** | **Farben** |
| ![Neustartseite mit Schaltfläche](docs/images/reboot.png) | ![Farbauswahl mit Palettenvorschau und Speichertaste](docs/images/colours.png) |
| **Schrift** | |
| ![Schriftauswahl mit Vorschau und Speichertaste](docs/images/fonts.png) | |

### LuCI → System → Display

![LuCI-Display-Einstellungen mit den Reitern Anzeige, Ruhezustand, PIN-Sperre, Wetter und Seiten](docs/images/luci-display.jpg)

## Funktionen

- **UPLINK** zeigt Download und Upload von `pppoe-wan` in Mbit/s, den Verlauf und die Höchstwerte der letzten fünf Minuten.
- **System und Router** zeigen CPU, RAM, Speicher und Temperatur sowie LAN-IP, öffentliche PPPoE-IPv4 und Laufzeit. Weitere Seiten zeigen Wetter, WLAN, WLAN-QR-Codes, verbundene Geräte, Schnittstellen und Ports.
- **Bedienung am Gerät** umfasst Helligkeit, Farben, Schrift, WPS und eine Neustartseite. Über die Seiten für Farben und Schrift lassen sich Änderungen direkt speichern.
- **LuCI → System → Display** bietet Seitenauswahl, Hintergrund, Helligkeit, Wetterort, Ruhezustand und eine optionale sechsstellige Display-PIN.
- **Seitennavigation** erfolgt durch waagerechtes Wischen. Bei ausgeschalteter Wisch-Navigation erscheinen Tasten für die vorherige und nächste Seite.
- **Separates WPS-Extra** ergänzt die Displaytaste um die Routerbefehle `wps24` und `wps5` sowie eine eigene LuCI-Seite mit WPS-Status, Start und Stopp. [WPS-Extra](extras/wps/README.md)

## Installation und Deinstallation

**Das ARM64-Installations-ZIP enthält die fertigen Programmdateien.** Es ist für den Flint 4 (GL-BE14000) mit **GL.iNet 4.11.0 beta6**, Build `r32295+917-c25265953b` und Kernel `6.12.94`, vorgesehen. Die GL.iNet-Originalanzeige muss laufen und für den Autostart aktiviert sein.

1. **Am Rechner.** Lade `flint4-panel-v0.1.0-preview.2-Flint4-ARM64-Installationspaket.zip` unter **Assets** herunter. Entpacke es in deinen Download-Ordner. Dort liegt jetzt der Ordner `flint4-panel-install`. [Download auf GitHub](https://github.com/bakaranadnan-a11y/flint4-panel-preview/releases/tag/v0.1.0-preview.2)
2. **Am Rechner.** Verbinde dich per WLAN oder LAN mit dem Flint 4. Öffne Terminal auf dem Mac oder Linux-PC oder PowerShell mit OpenSSH unter Windows. Führe die Befehle einzeln aus. Ersetze `192.168.8.1`, falls dein Router eine andere Adresse hat. Bei der Passwortabfrage verwendest du das Admin-Passwort des Routers. [SSH-Anleitung von GL.iNet](https://docs.gl-inet.com/router/en/4/tutorials/ssh_log_in_to_the_router/)

   ```sh
   cd "$HOME/Downloads"
   scp -O -r ./flint4-panel-install root@192.168.8.1:/tmp/
   ssh root@192.168.8.1
   ```

3. **Auf dem Flint 4.** Prüfe nach der SSH-Anmeldung, ob die Installation eingerichtet werden kann.

   ```sh
   cd /tmp/flint4-panel-install
   sh install.sh --check
   ```

   Sobald **„Prüfung bestanden“** erscheint, führe `sh install.sh` aus. Die neue Anzeige startet automatisch. Ihre Einstellungen findest du unter **LuCI → System → Display**. Meldet die Prüfung einen anderen Firmware-Build oder bereits vorhandene Programmdateien, halte an und prüfe die Meldung.

Über SSH entfernt `flint4-panel-uninstall` die Installation und stellt die GL.iNet-Originalanzeige mit Autostart wieder her. Eine vorhandene oder angepasste Display-Konfiguration bleibt dabei erhalten. [Aus dem Quellcode bauen](BUILD.md)

## Zur GL.iNet-Originalanzeige zurück

Bei eingerichteter Live-Anzeige ist der Rückweg zur Originalanzeige jederzeit möglich. Am **Display** genügt ein einzelner senkrechter Wisch vom oberen oder unteren Rand über die Mitte. Bei aktiver PIN-Sperre zuerst die Live-Anzeige entsperren. Die Geste wechselt die laufende Anzeige.

Für die dauerhafte Rückkehr am **Router** als `root` über SSH ausführen. Das geht auch bei dunklem Display oder ausgefallenem Touchscreen.

```sh
flint4-display original
```

Der Befehl startet die GL.iNet-Originalanzeige (`gl_screen`) und richtet sie für den Autostart ein. `flint4-display status` zeigt an, welche Anzeige läuft und welche beim Neustart startet.

## Getesteter Stand

Die Live-Anzeige wurde auf einem **Flint 4 (GL-BE14000)** mit **GL.iNet 4.11.0 beta6**, Firmware-Build `r32295+917-c25265953b`, Kernel `6.12.94` und ARM64 erprobt. Die Startprüfung erwartet genau diesen Stand. Andere GL.iNet-Firmwarestände und der offizielle OpenWrt-Snapshot sind ungeprüft. Die WAN-Raten und die öffentliche WAN-IP setzen eine aktive Verbindung über `pppoe-wan` voraus.

`v0.1.0-preview.2` ergänzt den geprüften Programmstand um ein Installations-ZIP mit fertigen ARM64-Dateien. Das entpackte Paket wurde in einer lokalen ARM64-Testumgebung installiert und deinstalliert. [Build-Anleitung für die ARM64-Dateien](BUILD.md)

### Hardwaretest am 27. November 2026

- **Display.** Die Preview lief rund zwölf Sekunden aus `/tmp`. Sie aktualisierte das Bild über `/dev/fb0` mit Live-Messwerten und öffnete das Touch-Eingabegerät. Alle elf auf dem Testgerät aktivierten Seiten ließen sich rendern. Der Selbsttest für Wischgesten und die Abfrage der Display-Einstellungen für LuCI waren erfolgreich.
- **WPS auf 2,4 und 5 GHz.** `wps24` und `wps5` wurden nacheinander auf dem Gerät getestet. Beide Skripte öffneten das jeweilige Kopplungsfenster, und der Router meldete „Aktiv“. Der anschließende Stopp schloss das Fenster jeweils. Danach meldete der Router „Abgelaufen“.

Nach dem Displaytest lief die zuvor eingerichtete Live-Anzeige wieder mit ihrer bisherigen Helligkeit und ihrem Autostart. Die Prüfsummen der kontrollierten Dateien und Einstellungen stimmten mit dem Ausgangszustand überein. Die temporären Testdateien wurden entfernt.

### Installation, Neustart und Deinstallation am 28. November 2026

- **Installation und Neustart.** Der Installer übernahm die vorhandenen Display-Einstellungen. Nach einem vollständigen Router-Neustart starteten die Live-Anzeige und der Gestendienst automatisch. Die LuCI-Schnittstelle war wieder verfügbar.
- **Deinstallation.** Beim ersten Test blieb ein alter Link des Gestendienstes zurück. Im Nachtest auf demselben Firmware-Build entfernte der korrigierte Deinstaller den einstelligen `K9`-Link und den zweistelligen `K09`-Link. Die GL.iNet-Originalanzeige lief wieder und ihr Autostart war aktiv. Der Nachtest lief ohne Router-Neustart.
- **Wiederherstellung.** Die vorherige Live-Anzeige lief nach dem Nachtest wieder mit ihrer Helligkeit, Wischsteuerung und ihrem Autostart. Die Display-Einstellungen entsprachen per Prüfsumme dem Ausgangsstand. Die temporären Testdateien wurden entfernt.

Die Wetterseite sendet die Koordinaten und die Zeitzone des gewählten Orts an Open-Meteo und ruft damit die Wetterdaten ab. Die API liefert Daten unter CC BY 4.0. Das Projekt formatiert die Werte für das Display. Für den öffentlichen API-Zugang gelten die Nutzungsbedingungen von Open-Meteo. [Wetterdaten von Open-Meteo](https://open-meteo.com/) · [Nutzungsbedingungen](https://open-meteo.com/en/terms)

## Lizenz und Danksagung

Der Projektcode steht unter GPL-2.0-only. Das Original stammt aus `blogic/glinet-panel-ui` und verwendet die LVGL-Anbindung von John Crispin. Danke an „oli“ für die im Forum vorgestellte Idee einer eigenen LuCI-Displayseite. [Lizenz](LICENSE) · [Quellen und Lizenzhinweise](NOTICE.md)

**Vantage** ist ein LuCI-Theme mit Dashboard von **anothaDev**. Das Design war das Vorbild für die UPLINK- und Systemseiten. [Vantage-Originalprojekt](https://github.com/anothaDev/luci-theme-vantage) · [Vantage-Fork von bakaranadnan-a11y](https://github.com/bakaranadnan-a11y/luci-theme-vantage)
