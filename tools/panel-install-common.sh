# Shared by the installer and the installed uninstaller.
bundle=/usr/share/flint4-panel-live
state=/etc/flint4-panel-install
config=/etc/config/flint4-panel-live
display=/usr/sbin/flint4-display
gesture=/etc/init.d/flint4-panel-gesture
live=/etc/init.d/flint4-panel-live
rpcd=/etc/init.d/rpcd
uninstaller=/usr/sbin/flint4-panel-uninstall
install_common=/usr/libexec/flint4-panel-install-common.sh
luci_catalog=/usr/lib/lua/luci/i18n/flint4-display.de.lmo

original_status='GL.iNet-Original: aktiv=ein, Autostart=ein
Live-Anzeige: aktiv=aus, Autostart=aus'
live_status='GL.iNet-Original: aktiv=aus, Autostart=aus
Live-Anzeige: aktiv=ein, Autostart=ein'

fail() {
    printf '%s\n' "$*" >&2
    exit 1
}

require_flint4() {
    [ "$(id -u)" = 0 ] || fail 'Bitte auf dem Flint 4 als root ausführen.'
    [ "$(cat /tmp/sysinfo/board_name 2>/dev/null)" = glinet,gl-be14000 ] ||
        fail 'Dieses Skript ist für den Flint 4 (GL-BE14000) vorgesehen.'
}

lock_installation() {
    exec 8>/var/lock/flint4-panel-install.lock
    flock -n 8 || fail 'Eine Installation oder Deinstallation läuft bereits.'
}

exists() { [ -e "$1" ] || [ -L "$1" ]; }

regular_parents() {
    local parent
    parent=$(dirname "$1")
    while [ "$parent" != / ]; do
        [ ! -L "$parent" ] || return 1
        parent=$(dirname "$parent")
    done
}

valid_target() {
    case "$1" in
        *[!A-Za-z0-9_./-]*|*//*|*/../*|*/./*|*/..|*/.|*/) return 1 ;;
        "$bundle"/*|"$display"|"$gesture"|"$live"|"$uninstaller"|"$install_common"|"$luci_catalog"|\
        /usr/sbin/flint4-panel-gesture|/usr/libexec/flint4-display-stop-original|\
        /usr/libexec/rpcd/flint4.display|/www/luci-static/resources/view/system/flint4-display.js|\
        /usr/share/luci/menu.d/luci-app-flint4-display.json|\
        /usr/share/rpcd/acl.d/luci-app-flint4-display.json) return 0 ;;
        *) return 1 ;;
    esac
}

service_action() { timeout -k 1 10 "$@" 8>&-; }

wait_for_gesture() {
    local expected="$1" count running
    for count in $(seq 1 30); do
        running=0
        if pidof flint4-panel-gesture >/dev/null 2>&1; then running=1; fi
        if [ "$running" -eq "$expected" ]; then return 0; fi
        usleep 100000
    done
    return 1
}

wait_for_rpc() {
    local expected="$1" count
    for count in $(seq 1 20); do
        if [ "$(ubus list flint4.display)" = "$expected" ]; then return 0; fi
        usleep 100000
    done
    return 1
}

refresh_luci() {
    local expected="$1" cache
    for cache in /tmp/luci-indexcache.*.json; do
        if [ -f "$cache" ]; then rm -f "$cache" || return 1; fi
    done
    if service_action "$rpcd" reload && wait_for_rpc "$expected"; then return 0; fi
    service_action "$rpcd" restart && wait_for_rpc "$expected"
}
