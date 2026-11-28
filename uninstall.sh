#!/bin/sh
set -eu
umask 077
PATH=/usr/sbin:/usr/bin:/sbin:/bin
export PATH

package=$(CDPATH= cd -P "$(dirname "$0")" && pwd)
if [ -r "$package/tools/panel-install-common.sh" ]; then
    . "$package/tools/panel-install-common.sh"
else
    . /usr/libexec/flint4-panel-install-common.sh
fi

[ "$#" -eq 0 ] || fail 'Aufruf: sh uninstall.sh'

require_flint4
lock_installation
if ! exists "$state"; then
    fail 'Keine von diesem Installer registrierte Installation gefunden.'
fi
[ -d "$state" ] && [ ! -L "$state" ] && [ -s "$state/files" ] && [ ! -L "$state/files" ] ||
    fail 'Dateiliste der Installation fehlt oder ist ungültig.'

# Check the whole file list before changing any service or removing a file.
while IFS= read -r target; do
    valid_target "$target" && regular_parents "$target" || fail "Unsicheres Deinstallationsziel: $target"
    if [ -d "$target" ] && [ ! -L "$target" ]; then fail "Erwartete Datei ist ein Verzeichnis: $target"; fi
done < "$state/files"

if [ -f "$state/services" ]; then
    [ -x "$display" ] && [ -x "$gesture" ] && [ -x "$live" ] ||
        fail 'Ein Displaydienst fehlt. Die Projektdateien bleiben für die Wiederherstellung erhalten.'
    previous=$("$display" status)
    gesture_enabled=0
    if "$gesture" enabled; then gesture_enabled=1; fi
    if ! service_action "$gesture" disable || ! service_action "$gesture" stop ||
       ! wait_for_gesture 0 || ! "$display" original 8>&- || ! service_action "$live" stop ||
       [ "$("$display" status)" != "$original_status" ]; then
        if [ "$previous" = "$live_status" ]; then "$display" live 8>&- || :; fi
        if [ "$gesture_enabled" -eq 1 ]; then
            service_action "$gesture" enable || :
            service_action "$gesture" start || :
        fi
        fail 'Originalanzeige konnte nicht bestätigt werden. Die Projektdateien wurden behalten.'
    fi
    rm -f "$state/services"
fi

# rc.common's disable only removes stop links with a two-digit priority.
legacy_gesture_link=/etc/rc.d/K9flint4-panel-gesture
if [ -L "$legacy_gesture_link" ] &&
   [ "$(readlink "$legacy_gesture_link")" = "../init.d/${gesture##*/}" ]; then
    rm -f "$legacy_gesture_link" || fail 'Der bisherige Autostart-Link des Gestendienstes konnte nicht entfernt werden.'
fi

remove_file() {
    local target="$1" parent
    rm -f "$target"
    case "$target" in
        "$bundle"/*)
            parent=$(dirname "$target")
            while rmdir "$parent" 2>/dev/null; do
                [ "$parent" != "$bundle" ] || break
                parent=$(dirname "$parent")
            done
            ;;
    esac
}

while IFS= read -r target; do
    case "$target" in
        "$uninstaller"|"$install_common") ;;
        *) remove_file "$target" ;;
    esac
done < "$state/files"

if [ -f "$state/luci" ]; then
    refresh_luci '' || fail 'LuCI konnte nicht aktualisiert werden. Deinstallation erneut ausführen.'
    rm -f "$state/luci"
fi

# A changed or pre-existing UCI file belongs to the user.
if [ -f "$state/sample-config" ] && [ ! -L "$config" ] &&
   [ "$config" -ef "$state/sample-config" ] &&
   [ "$(sha256sum < "$config")" = "$(cat "$state/sample-checksum")" ]; then
    rm -f "$config"
fi
rm -f "$state/sample-config" "$state/sample-checksum"
while IFS= read -r target; do
    case "$target" in
        "$uninstaller"|"$install_common") remove_file "$target" ;;
    esac
done < "$state/files"
rm -f "$state/files"
rmdir "$state"
printf 'flint4-panel entfernt.\n'
if [ -f "$config" ]; then printf 'Display-Einstellungen für eine spätere Installation: %s\n' "$config"; fi
