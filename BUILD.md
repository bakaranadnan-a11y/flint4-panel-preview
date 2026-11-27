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

Die Datei `router/etc/config/flint4-panel-live` zeigt eine Ausgangskonfiguration mit Berlin als Beispielort. Eine bestehende Display-Konfiguration kann eine PIN-Einstellung enthalten. Bei späterer Installation oder Aktualisierung bleibt sie auf dem Gerät und wird aus einer Sicherung bei Bedarf separat wiederhergestellt.

## Bilder neu erzeugen

Die fertigen Grafiken liegen unter `runtime/assets`. Das Punktraster lässt sich mit Node.js und dem Modul `pngjs` über `node tools/draw-grid.cjs runtime/assets/uplink/network-grid.png` neu erzeugen. Auf dem Mac rendert `swift tools/draw-weather-icons.swift runtime/assets/weather` die Wettersymbole.
