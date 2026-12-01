#!/bin/sh
set -eu
umask 077
PATH=/usr/sbin:/usr/bin:/sbin:/bin
export PATH

package=$(CDPATH= cd -P "$(dirname "$0")" && pwd)
. "$package/tools/panel-install-common.sh"

case "$#:${1:-}" in
    0:) check_only=0 ;;
    1:--check) check_only=1 ;;
    *) fail 'Aufruf: sh install.sh [--check]' ;;
esac

require_flint4
for command in flock timeout uci ubus pidof usleep sha256sum; do
    command -v "$command" >/dev/null || fail "Router-Werkzeug fehlt: $command"
done
[ -x /etc/init.d/gl_screen ] && [ -x "$rpcd" ] || fail 'Die erforderlichen Router-Dienste fehlen.'
[ -d "$(dirname "$config")" ] && regular_parents "$config" || fail 'Das UCI-Konfigurationsverzeichnis fehlt.'

check_targets() {
    local target
    for target in "$bundle" "$state" \
        /etc/rc.d/*flint4-panel-live /etc/rc.d/*flint4-panel-gesture; do
        if exists "$target"; then fail "Bereits vorhandene Installation oder Startdatei: $target"; fi
    done
    while IFS= read -r target; do
        valid_target "$target" && regular_parents "$target" || fail "Ungültiges Installationsziel: $target"
        if exists "$target"; then fail "Datei existiert bereits: $target"; fi
        case "$target" in
            "$bundle"/*|"$luci_catalog") ;;
            *) [ -d "$(dirname "$target")" ] || fail "Router-Verzeichnis fehlt: $(dirname "$target")" ;;
        esac
    done < "$scratch/files"
    if exists "$config"; then
        [ -f "$config" ] && [ ! -L "$config" ] && [ "$(uci -q get flint4-panel-live.settings)" = panel ] ||
            fail 'Die vorhandene Display-Konfiguration ist keine gültige UCI-Konfiguration.'
    fi
    [ "$("$payload$display" status 2>/dev/null)" = "$original_status" ] ||
        fail 'Für eine Erstinstallation muss die GL.iNet-Originalanzeige laufen und im Autostart stehen.'
    if pidof flint4-panel-gesture >/dev/null 2>&1; then fail 'Ein Gestendienst läuft bereits.'; fi
    [ -z "$(ubus list flint4.display)" ] || fail 'Eine Display-Konfiguration ist bereits in LuCI registriert.'
}

scratch=''
registration=''
registered=0
finish() {
    code=$?
    trap - EXIT HUP INT TERM
    if [ "$code" -ne 0 ] && [ "$registered" -eq 1 ]; then
        printf 'Installation abgebrochen. Der vorherige Zustand wird wiederhergestellt.\n' >&2
        flock -u 8
        if ! /bin/sh "$package/uninstall.sh" 8>&-; then
            printf 'Rücknahme unvollständig. Zum erneuten Versuch: sh uninstall.sh\n' >&2
        fi
    fi
    if [ -n "$registration" ]; then rm -rf "$registration"; fi
    if [ -n "$scratch" ]; then rm -rf "$scratch"; fi
    exit "$code"
}
trap finish EXIT
trap 'exit 1' HUP INT TERM

scratch=$(mktemp -d /tmp/flint4-panel-setup.XXXXXXXX)
payload=$scratch/payload
build=$package/build/router
for filename in lv.so flint4-panel-gesture flint4-display-stop-original; do
    [ -f "$build/$filename" ] && [ -s "$build/$filename" ] && [ ! -L "$build/$filename" ] ||
        fail "ARM64-Datei fehlt: build/router/$filename. Zuerst BUILD.md folgen."
done
[ -d "$package/runtime" ] && [ ! -L "$package/runtime" ] || fail 'Das Programmverzeichnis runtime fehlt.'
[ -z "$(find "$package/runtime" ! -type f ! -type d -print)" ] || fail 'Das Programmpaket enthält Spezialdateien oder Links.'
mkdir -p "$payload$bundle/lib"
cp -R "$package/runtime/." "$payload$bundle/"
cp "$build/lv.so" "$payload$bundle/lib/lv.so"
find "$payload$bundle" -type f -exec chmod 644 '{}' +
chmod 755 "$payload$bundle/run.sh" "$payload$bundle/weather.sh"

stage_file() {
    local source="$1" target="$2" mode="$3"
    [ -f "$source" ] && [ ! -L "$source" ] || fail "Datei im Programmordner fehlt: $source"
    mkdir -p "$(dirname "$payload$target")"
    cp "$source" "$payload$target"
    chmod "$mode" "$payload$target"
}

for target in "$display" "$gesture" "$live" /usr/libexec/rpcd/flint4.display; do
    stage_file "$package/router$target" "$target" 755
done
for target in /www/luci-static/resources/view/system/flint4-display.js \
    /usr/share/luci/menu.d/luci-app-flint4-display.json \
    /usr/share/rpcd/acl.d/luci-app-flint4-display.json "$luci_catalog"; do
    stage_file "$package/router$target" "$target" 644
done
stage_file "$build/flint4-panel-gesture" /usr/sbin/flint4-panel-gesture 755
stage_file "$build/flint4-display-stop-original" /usr/libexec/flint4-display-stop-original 755
stage_file "$package/uninstall.sh" "$uninstaller" 755
stage_file "$package/tools/panel-install-common.sh" "$install_common" 644

find "$payload" -type f > "$scratch/staged"
sed "s|^$payload||" "$scratch/staged" | LC_ALL=C sort > "$scratch/files"
timeout -k 1 10 /bin/sh "$payload$bundle/run.sh" check
timeout -k 1 10 "$payload/usr/sbin/flint4-panel-gesture" --self-test
[ -s "$package/router$config" ] || fail 'Die Beispielkonfiguration fehlt.'

if [ "$check_only" -eq 0 ]; then lock_installation; fi
check_targets
if [ "$check_only" -eq 1 ]; then
    printf 'Prüfung bestanden. Die Installation kann auf diesem Flint 4 gestartet werden.\n'
    exit 0
fi

registration=$(mktemp -d /etc/.flint4-panel-install.XXXXXXXX)
cp "$scratch/files" "$registration/files"
if ! exists "$config"; then
    cp "$package/router$config" "$registration/sample-config"
    chmod 600 "$registration/sample-config"
    sha256sum < "$registration/sample-config" > "$registration/sample-checksum"
fi
# Register the planned files before placing any of them on the router.
mv "$registration" "$state"
registration=''
registered=1
if [ -f "$state/sample-config" ]; then ln "$state/sample-config" "$config"; fi

while IFS= read -r target; do
    (umask 022; mkdir -p "$(dirname "$target")")
    cp -p "$payload$target" "$target"
done < "$state/files"

: > "$state/luci"
refresh_luci flint4.display || fail 'Die LuCI-Display-Einstellungen konnten nicht geladen werden.'
: > "$state/services"
"$display" live 8>&- || fail 'Die Live-Anzeige konnte nicht gestartet werden.'
service_action "$gesture" enable
service_action "$gesture" start
service_action "$gesture" enabled
wait_for_gesture 1 || fail 'Der Gestendienst konnte nicht gestartet werden.'
[ "$("$display" status)" = "$live_status" ] || fail 'Der Zustand der Anzeige konnte nicht bestätigt werden.'
printf 'flint4-panel läuft und startet beim Neustart.\n'
printf 'Originalanzeige: flint4-display original\nDeinstallation: %s\n' "$uninstaller"
