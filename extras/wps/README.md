# Optionales WPS-Extra

Die Displaytaste unter **WLAN → WPS** nutzt die WPS-Funktionen von `hostapd` direkt. Dieses Extra ergänzt sie um zwei getrennte Shell-Skripte und die LuCI-Seite **System → WPS-Steuerung**.

| Aufruf auf dem Router | Funktion |
| --- | --- |
| `/usr/bin/wps24` | Startet WPS auf `hostapd.ra0` (2,4 GHz) und zeigt den Status an. |
| `/usr/bin/wps5` | Startet WPS auf `hostapd.rai0` (5 GHz) und zeigt den Status an. |
| LuCI → System → WPS-Steuerung | Zeigt den Status und das letzte Ergebnis je Band und bietet WPS-Start und -Stopp. |

Die genannten Aufrufe öffnen ein WPS-Kopplungsfenster. Voraussetzung sind die beiden `hostapd`-Objekte der getesteten Flint-4-Firmware und die WPS-Funktion des jeweiligen WLANs. Auf anderen Firmwareständen können die Objektnamen abweichen.

Der Ordner `router/` bildet die Pfade auf dem Flint 4 ab. Die beiden Skripte bleiben ausführbar. Die physische WPS-Taste liegt in der Zuständigkeit der Router-Firmware.
