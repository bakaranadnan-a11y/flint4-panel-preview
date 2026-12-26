# Quellen und Lizenzhinweise

Projektcode von `flint4-panel` einschließlich des WPS-Extras steht unter GPL-2.0-only. Die Lizenztexte und Urheberhinweise der eingebundenen Projekte gelten für deren jeweilige Dateien. [GNU General Public License Version 2](LICENSE)

| Bestandteil | Herkunft und Lizenz |
| --- | --- |
| Panel-Anwendung und Hintergrundmuster | Abgeleitet von [`blogic/glinet-panel-ui`, `61df0a1`](https://github.com/blogic/glinet-panel-ui/tree/61df0a1297c3831e2b89940efe9d41ecade70a2f), GPL-2.0-only. |
| Ucode-Bindung und Bedienelement-Symbole | [`blogic/ucode-mod-lvgl`, `df617f0`](https://github.com/blogic/ucode-mod-lvgl/tree/df617f0018616bd860ad1a0a1aa77e088ce7b1d4), Copyright John Crispin, GPL-2.0-only. [Lizenz](native/binding/LICENSE.txt) |
| LVGL | [LVGL v9.3.0](https://github.com/lvgl/lvgl/tree/v9.3.0), MIT. Lizenzhinweise eingebundener Komponenten liegen in ihren jeweiligen Verzeichnissen. [Lizenz](native/lvgl/LICENCE.txt) |
| Ucode-Header | [ucode, `85922056`](https://github.com/ucode-lang/ucode/tree/85922056), ISC. [Lizenz](licenses/ucode-ISC.txt) |
| json-c-Header | [json-c 0.18](https://github.com/json-c/json-c/tree/json-c-0.18-20240915), MIT. [Lizenz](licenses/json-c-MIT.txt) |
| Inter-Schrift | [The Inter Project Authors](https://github.com/rsms/inter), SIL Open Font License 1.1. Die Dateien für LVGL enthalten umgewandelte Schriftgrößen und Teilsätze aus Inter. [Lizenz](runtime/assets/fonts/OFL.txt) |

## Änderungen vom 26. und 27. November 2026

Die Bindung wurde um die Framebuffer-Ausgabe, den Vorschaumodus und die Touch-Eingabe unter der GL.iNet-Firmware erweitert. Die Display-Anwendung wurde für die Ausrichtung des Flint 4 angepasst und um die Navigation, die Live-Messwerte, eigene Seiten und Geräteaktionen erweitert. Display-Dienste, Anzeigewechsel, PIN-Sperre und LuCI-Einstellungen gehören zu dieser Weiterentwicklung. Das Punktraster und die Wettersymbole wurden für dieses Projekt gezeichnet. Die Beispielbilder wurden lokal mit Testdaten gerendert.

Vantage ist ein LuCI-Theme mit Dashboard von **anothaDev** und diente als gestalterisches Vorbild für UPLINK und System. [Vantage-Originalprojekt](https://github.com/anothaDev/luci-theme-vantage) · [Vantage-Fork von bakaranadnan-a11y](https://github.com/bakaranadnan-a11y/luci-theme-vantage)

„oli“ stellte im Forum eine LuCI-Displayseite und Skripte für den offiziellen OpenWrt-Snapshot vor und gab damit die Anregung zur LuCI-Seite. Die mitgelieferte LuCI-Implementierung verwendet die eigene RPC-Schnittstelle `flint4.display`.

## Änderung vom 26. Dezember 2026

Die Touch-Testseite ist von `ucode/pages/touch.uc` aus `blogic/glinet-panel-ui` abgeleitet. Die Option `test_pages` folgt demselben Projekt. Der Forenbeitrag von „oli“ gab den Anstoß.

## Wetterdaten im Betrieb

Wetterdaten von Open-Meteo stehen unter CC BY 4.0. Die Live-Anzeige übersetzt Wettercodes in Texte und Symbole und formatiert Zahlen als Anzeigewerte. [Open-Meteo](https://open-meteo.com/) · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) · [Nutzungsbedingungen](https://open-meteo.com/en/terms)
