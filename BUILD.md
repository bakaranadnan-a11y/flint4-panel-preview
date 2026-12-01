# Bauen und lokal ansehen

## Vorschau auf dem Mac

Vorausgesetzt werden Python 3, die Xcode Command Line Tools (`clang`) und ein für den Mac gebautes `ucode` vom Stand `85922056`. Der Bau von `ucode` aus diesem Quellstand benötigt CMake, pkg-config und json-c. [ucode-Quellstand](https://github.com/ucode-lang/ucode/tree/85922056)

Im Projektordner auf dem **Mac** ausführen. `ucode` muss über den Suchpfad der Shell erreichbar sein.

```sh
python3 native/build_module.py mac-preview build/macos/lv.so
mkdir -p build/screenshots
cd runtime
ucode -L "$PWD/../build/macos" -L "$PWD/shared" \
  pilot.uc vorschau "$PWD/../build/screenshots/panel" 270
```

Die Vorschau schreibt pro Seite ein PNG und einen simulierten 16-Bit-Bildpuffer in `build/screenshots`. Sie rendert mit Testdaten und greift dabei weder auf den Router noch auf die Wetter-API zu.

Für die englische Vorschau im Ordner `runtime/` ausführen.

```sh
ucode -L "$PWD/../build/macos" -L "$PWD/shared" \
  pilot.uc vorschau "$PWD/../build/screenshots/panel-en" 270 default 1 standard standard speichern-pruefen en
```

## LuCI-Übersetzungen bauen

LuCI verwendet die in LuCI gewählte Sprache. Die Touchscreen-Sprache stellst du unter **System → Display → Displaysprache** ein. Der Installer liefert den deutschen LuCI-Katalog mit. Die englischen Texte stehen in den Ansichten.

Nach Änderungen an den Übersetzungen im Projektordner mit OpenWrts `po2lmo` ausführen.

```sh
po2lmo po/de/flint4-display.po router/usr/lib/lua/luci/i18n/flint4-display.de.lmo
po2lmo extras/wps/po/de/wps-control.po extras/wps/router/usr/lib/lua/luci/i18n/flint4-wps-control.de.lmo
```

## Zielmodule für den Flint 4 bauen

Auf dem **Mac oder Linux-Entwicklungsrechner** im Projektordner mit Python 3 und Zig 0.15.2 ausführen. [Zig](https://ziglang.org/download/)

```sh
python3 native/build_module.py linux-arm64 build/router/lv.so
zig cc -target aarch64-linux-musl -O2 -static native/tools/gesture.c \
  -o build/router/flint4-panel-gesture
zig cc -target aarch64-linux-musl -O2 -static native/tools/stop-original.c \
  -o build/router/flint4-display-stop-original
```

## Aufbau der Router-Fassung

| Quelle | Pfad auf dem Router |
| --- | --- |
| Inhalt von `runtime/` | `/usr/share/flint4-panel-live/` |
| `build/router/lv.so` | `/usr/share/flint4-panel-live/lib/lv.so` |
| Inhalt von `router/` | Entsprechende Pfade unter `/` |
| `build/router/flint4-panel-gesture` | `/usr/sbin/flint4-panel-gesture` |
| `build/router/flint4-display-stop-original` | `/usr/libexec/flint4-display-stop-original` |
| Inhalt von `extras/wps/router/` | Optionale WPS-Befehle und LuCI-Dateien, siehe [WPS-Extra](extras/wps/README.md) |

Der Start auf dem Router setzt die ucode-Module `fs`, `uci` und `ubus`, Procd und die gerätespezifischen GL.iNet-Dienste voraus. Für Wetter sind `curl`, `jsonfilter` und das CA-Zertifikatspaket erforderlich. `sh /usr/share/flint4-panel-live/run.sh check` prüft auf dem **Router** das Modell, die Firmware, den Framebuffer, das Eingabegerät und das Laden des Moduls. Der Prüfmodus startet die Displayanzeige nicht.

## Installation und Deinstallation

Die Skripte wurden lokal in einer ARM64-Testumgebung und auf einem Flint 4 geprüft. Die Installation setzt einen **Flint 4 (GL-BE14000)** mit der getesteten GL.iNet-Firmware und mit laufender Originalanzeige im Autostart voraus. [Firmware-Build und Testergebnisse](README.md#getesteter-stand)

Auf dem **Mac oder Linux-Entwicklungsrechner** zuerst die drei ARM64-Dateien aus dem vorherigen Abschnitt bauen. Für eine spätere Installation den Projektordner einschließlich `build/router/` auf den **Router** übertragen und dort per SSH als `root` im Projektordner ausführen.

```sh
sh install.sh --check
sh install.sh
```

`--check` prüft das Gerät, das gebaute Modul und die Installationsziele in einem temporären Verzeichnis. Die Installation richtet die Live-Anzeige, Wischsteuerung und LuCI-Einstellungen ein und startet die Live-Anzeige mit Autostart. Bei einem Fehler versucht sie, den vorherigen Zustand wiederherzustellen. Bei bereits vorhandenen Display-Programmdateien bricht sie ab. Eine vorhandene gültige UCI-Konfiguration wird übernommen. Das separate WPS-Extra wird unabhängig verwaltet.

Für eine spätere vollständige Deinstallation auf dem **Router** als `root` ausführen. Alternativ kann im übertragenen Projektordner `sh uninstall.sh` verwendet werden.

```sh
flint4-panel-uninstall
```

Die Deinstallation schaltet zuerst auf die GL.iNet-Originalanzeige zurück, prüft sie und aktiviert deren Autostart. Anschließend entfernt sie die für diese Installation erfassten Dateien und aktualisiert die LuCI-Einträge. Eine vorhandene oder angepasste Display-Konfiguration bleibt erhalten. Wenn die Originalanzeige nicht bestätigt werden kann, bleiben die Programmdateien für einen weiteren Versuch erhalten.

## Bilder neu erzeugen

Die fertigen Grafiken liegen unter `runtime/assets`. Das Punktraster lässt sich mit Node.js und dem Modul `pngjs` über `node tools/draw-grid.cjs runtime/assets/uplink/network-grid.png` neu erzeugen. Auf dem Mac rendert `swift tools/draw-weather-icons.swift runtime/assets/weather` die Wettersymbole.
