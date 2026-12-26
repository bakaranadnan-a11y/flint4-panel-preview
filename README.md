# flint4-panel

An alternative touchscreen interface for the GL.iNet Flint 4 (GL-BE14000) running GL.iNet firmware. This unofficial adaptation of `glinet-panel-ui` uses the built-in screen through `/dev/fb0`. A vertical swipe switches back to the original GL.iNet display.

[Ask a question or report a bug](https://github.com/bakaranadnan-a11y/flint4-panel-preview/issues/new?template=frage-oder-fehler.yml)

<a name="vorschau"></a>

## Screenshots

The gallery shows the 13 standard touchscreen pages, the optional 5G page, and the diagnostic touch page with sample data. The Router page uses IP addresses reserved for documentation.

| UPLINK | Weather |
| --- | --- |
| ![UPLINK with download and upload rates, history, and peaks](docs/images/uplink.png) | ![Weather in Berlin with a cloudy icon](docs/images/weather.png) |
| **Wi-Fi and WPS** | **Wi-Fi QR codes** |
| ![Wi-Fi overview with a WPS button](docs/images/wifi.png) | ![Wi-Fi network selection for QR codes](docs/images/qrcodes.png) |
| **Connected devices** | **Interfaces** |
| ![List of connected devices](docs/images/clients.png) | ![Active and inactive network interfaces](docs/images/interfaces.png) |
| **Ethernet ports** | **System** |
| ![Ethernet ports and their link status](docs/images/ports.png) | ![System page with CPU, RAM, storage, and temperature](docs/images/system.png) |
| **Router** | **Brightness** |
| ![Router page with LAN IP, WAN IP, and uptime](docs/images/router.png) | ![Brightness controls with minus and plus buttons](docs/images/brightness.png) |
| **Reboot** | **Colours** |
| ![Reboot page with a reboot button](docs/images/reboot.png) | ![Colour selection with a palette preview and Save button](docs/images/colours.png) |
| **Fonts** | **UPLINK (ZTE 5G), optional** |
| ![Font selection with a preview and Save button](docs/images/fonts.png) | ![Second UPLINK page for a 5G connection](docs/images/uplink-5g.png) |
| **Touch test, diagnostic** | |
| ![Touch test with live coordinates and a marker](docs/images/touch.png) | |

### LuCI → System → Display

**Screen**

![Screen tab with brightness, display language, background, and swipe settings](docs/images/luci-displaym.png)

**Idle**

![Idle tab with idle behaviour, timeout, and clock format](docs/images/luci-idle.png)

**PIN lock**

![PIN lock tab with the current status and PIN management](docs/images/luci-pin.png)

**Weather**

![Weather tab with location name and coordinates, filled with sample values](docs/images/luci-weather.png)

**Pages**

![Pages tab with all touchscreen pages and the diagnostic pages option](docs/images/luci-pages.png)

## Features

- **UPLINK (DSL)** shows live download and upload in Mbit/s, traffic charts and rolling five-minute peaks for `pppoe-wan`. Enable **UPLINK (ZTE 5G)** under **LuCI → System → Display → Pages** for the same charts and independent peaks on `secondwan` (`eth1.3`). It appears directly after DSL when both pages are enabled.
- **System and Router** show CPU, RAM, storage, temperature, LAN IP, public PPPoE IPv4 address, and uptime. Other pages show weather, Wi-Fi, Wi-Fi QR codes, connected devices, interfaces, and ports.
- **Touchscreen controls** let you adjust brightness, colours, and fonts, start WPS, and reboot the router. You can save colour and font changes directly on their respective pages.
- **LuCI → System → Display** lets you select pages, set the background and brightness, choose a weather location and idle mode, and set an optional six-digit display PIN.
- **Display PIN** protects the live display at startup and after the idle timeout. Only a salted SHA-512 hash is saved (`option pin_hash`), never the PIN itself. Five incorrect entries block input for 30 seconds.
- **Diagnostic pages** are off by default. Enable them under **LuCI → System → Display → Pages** (`option test_pages '1'`) to add the `touch`, `fonts`, and `colours` pages after your selected pages. The touch page shows live coordinates and a marker under your finger. Pages that are already selected are not repeated.
- **Display language** under **LuCI → System → Display** switches all touchscreen pages between German and English. The choice is saved, and German is the default. The LuCI Display and WPS settings pages use LuCI's interface language.
- **Page navigation** uses horizontal swipes. Previous and Next buttons appear when swipe navigation is disabled.
- **The optional WPS add-on** complements the display button with the `wps24` and `wps5` commands and a LuCI page for checking WPS status and starting or stopping pairing. [WPS add-on](extras/wps/README.md)

<a name="installation-und-deinstallation"></a>

## Installation and uninstallation

**The ARM64 installation ZIP includes prebuilt program files.** It is for the Flint 4 (GL-BE14000) running **GL.iNet 4.11.0 beta9**, build `r32295+946-c25265953b`, with kernel `6.12.94`. For beta6, use [v0.1.0-preview.3](https://github.com/bakaranadnan-a11y/flint4-panel-preview/releases/tag/v0.1.0-preview.3). The original GL.iNet display must be running and set to start at boot.

1. **On your computer.** Download `flint4-panel-v0.1.0-beta.1-Flint4-ARM64-Installationspaket.zip` from **Assets**. Extract it to your Downloads folder. It contains a folder named `flint4-panel-install`. [Download on GitHub](https://github.com/bakaranadnan-a11y/flint4-panel-preview/releases/tag/v0.1.0-beta.1)
2. **On your computer.** Connect to the Flint 4 over Wi-Fi or Ethernet. Open Terminal on Mac or Linux, or PowerShell with OpenSSH on Windows. Run the commands one at a time. Replace `192.168.8.1` if your router uses a different address. Enter the router's admin password when prompted. [GL.iNet SSH guide](https://docs.gl-inet.com/router/en/4/tutorials/ssh_log_in_to_the_router/)

   ```sh
   cd "$HOME/Downloads"
   scp -O -r ./flint4-panel-install root@192.168.8.1:/tmp/
   ssh root@192.168.8.1
   ```

3. **On the Flint 4.** After signing in over SSH, run the pre-installation check.

   ```sh
   cd /tmp/flint4-panel-install
   sh install.sh --check
   ```

   When you see **`Prüfung bestanden`** (check passed), run `sh install.sh`. The new display starts automatically. Its settings are under **LuCI → System → Display**. If the check reports a different firmware build or existing program files, stop and review the message.

To uninstall, run `flint4-panel-uninstall` over SSH on the Flint 4. This restores the original GL.iNet display, enables it at boot, and keeps any existing or customised display settings. [Build from source](BUILD.md)

To upgrade an installation created by a previous preview installer, run that installation's `flint4-panel-uninstall` command before installing this version.

## Return to the original GL.iNet display

To switch back on the **touchscreen**, swipe vertically from the top or bottom edge past the middle. If the display PIN is enabled, unlock the live display first. The gesture switches the display for the current session.

To make the original display the default again, connect to the **Flint 4** over SSH as `root` and run the command below. This also works if the screen is blank or touch input is unavailable.

```sh
flint4-display original
```

This starts the original GL.iNet display (`gl_screen`) and enables it at boot. Run `flint4-display status` to see which display is running and which one will start after a reboot.

<a name="getesteter-stand"></a>

## Tested firmware and hardware

The live display was tested on a **Flint 4 (GL-BE14000)** with **GL.iNet 4.11.0 beta9**, firmware build `r32295+946-c25265953b`, kernel `6.12.94`, and ARM64. The startup check requires this exact firmware build. Beta8 has the same build number, so the check also accepts it, but this release was not tested on it. DSL rates and the Router page's public WAN IP require an active `pppoe-wan` connection.

`v0.1.0-beta.1` includes the same prebuilt ARM64 files as `v0.1.0-preview.3`. The installer is unchanged and was tested for this release in a simulated router environment. The new ZIP has not yet been installed from scratch on a router running beta9. [ARM64 build instructions](BUILD.md)

### Beta9 test on 26 December 2026

The program files in this release run on a Flint 4 with GL.iNet 4.11.0 beta9. The live display and the gesture service were running and enabled at boot. The diagnostic pages were switched on and saved in **LuCI → System → Display**. The files were updated in place over an existing installation.

The tests below were run with earlier previews on beta6, build `r32295+917-c25265953b`.

### Hardware test on 27 November 2026

- **Display.** The preview ran from `/tmp` for about twelve seconds. It updated the screen with live measurements through `/dev/fb0` and opened the touch input device. All eleven pages enabled on the test router rendered successfully. The swipe gesture self-test and the LuCI display settings query passed.
- **WPS on 2.4 and 5 GHz.** The `wps24` and `wps5` scripts were tested in sequence on the router. Each opened a pairing window for its band, and the router reported `Aktiv` (active). Stopping WPS closed each window, after which the router reported `Abgelaufen` (expired).

After the display test, the previous live display resumed with its original brightness and startup settings. The files and settings that were checked matched their original checksums, and the temporary test files were removed.

### Installation, reboot, and uninstallation on 28 November 2026

- **Installation and reboot.** The installer kept the existing display settings. After a full router reboot, the live display and the gesture service started automatically, and the LuCI interface was available again.
- **Uninstallation.** The first test left a gesture service link behind. In a repeat test on the same firmware build, the corrected uninstaller removed both the single-digit `K9` link and the two-digit `K09` link. The original GL.iNet display was running again and enabled at boot. The repeat test ran without rebooting the router.
- **Restoration.** After the repeat test, the previous live display resumed with its original brightness, swipe controls, and startup settings. The display settings matched their original checksum, and the temporary test files were removed.

### Language test on 1 December 2026

The multilingual display ran temporarily on a Flint 4 with the beta6 build. English and German were saved in **LuCI → System → Display** and checked against the saved router configuration. The live display reopened the framebuffer and touch device after each change. A separate render check on the router covered all 13 pages in both languages. The previous display installation, settings, and startup links were restored and verified.

The weather page sends the selected location's coordinates and time zone to Open-Meteo to retrieve weather data. The API provides data under CC BY 4.0, and flint4-panel formats it for the display. Public API access is subject to Open-Meteo's terms. [Weather data from Open-Meteo](https://open-meteo.com/) · [Terms of use](https://open-meteo.com/en/terms)

## Licence and acknowledgements

The project code is licensed under GPL-2.0-only. It is based on `blogic/glinet-panel-ui` and uses John Crispin's LVGL bindings. Thanks to oli for sharing the idea of a dedicated LuCI display page in the forum. [Licence](LICENSE) · [Sources and licence notices](NOTICE.md)

**Vantage** is a LuCI theme and dashboard by **anothaDev**. Its design inspired the UPLINK and System pages. [Original Vantage project](https://github.com/anothaDev/luci-theme-vantage) · [Vantage fork by bakaranadnan-a11y](https://github.com/bakaranadnan-a11y/luci-theme-vantage)
