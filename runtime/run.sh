#!/bin/sh
set -eu
PATH=/usr/sbin:/usr/bin:/sbin:/bin
export PATH

fail() {
    printf '%s\n' "$*" >&2
    exit 1
}

case "$#" in 1) ;; *) fail 'Aufruf: run.sh check|run' ;; esac
case "$1" in check|run) ;; *) fail 'Aufruf: run.sh check|run' ;; esac

[ "$(cat /tmp/sysinfo/board_name 2>/dev/null)" = glinet,gl-be14000 ] ||
    fail 'Diese Live-Anzeige ist fuer den Flint 4.'
[ "$(uname -m)" = aarch64 ] && [ "$(uname -r)" = 6.12.94 ] &&
    [ "$(cat /etc/glversion 2>/dev/null)" = 4.11.0 ] &&
    grep -Fxq "DISTRIB_REVISION='r32295+946-c25265953b'" /etc/openwrt_release ||
    fail 'Der Firmware-Build passt nicht zu dieser Live-Anzeige.'

bundle=$(CDPATH= cd -P "$(dirname "$0")" && pwd) || fail 'App-Verzeichnis fehlt.'
cd "$bundle"
[ -x /usr/bin/ucode ] && [ -r lib/lv.so ] || fail 'ucode oder das Displaymodul fehlt.'
[ -c /dev/fb0 ] && [ "$(cat /sys/class/graphics/fb0/name 2>/dev/null)" = st7789p3 ] &&
    [ "$(cat /sys/class/graphics/fb0/virtual_size 2>/dev/null)" = 240,320 ] &&
    [ "$(cat /sys/class/graphics/fb0/bits_per_pixel 2>/dev/null)" = 16 ] &&
    [ "$(cat /sys/class/graphics/fb0/stride 2>/dev/null)" = 480 ] ||
    fail 'Der erwartete Framebuffer fehlt.'

touch=''
for name in /sys/class/input/event*/device/name; do
    [ -r "$name" ] || continue
    [ "$(cat "$name")" = 'Hynitron CST353X Touchscreen' ] || continue
    [ -z "$touch" ] || fail 'Mehr als ein passendes Touchgeraet gefunden.'
    event=$(basename "$(dirname "$(dirname "$name")")")
    touch=/dev/input/$event
done
[ -n "$touch" ] && [ -c "$touch" ] || fail 'Der erwartete Touchscreen fehlt.'

if [ "$1" = check ]; then
    exec /usr/bin/ucode -L "$bundle/lib" -L "$bundle/shared" "$bundle/pilot.uc" dienst-pruefen
fi
pidof gl_screen >/dev/null 2>&1 && fail 'Der GL.iNet-Displaydienst ist noch aktiv.'
# Startanimation von GL.iNet beenden (sonst malt sie ueber die Live-Anzeige)
if pidof screen_boot >/dev/null 2>&1; then
    killall -USR1 screen_boot 2>/dev/null || :
    sleep 1
    killall -KILL screen_boot 2>/dev/null || :
fi
exec /usr/bin/ucode -L "$bundle/lib" -L "$bundle/shared" "$bundle/pilot.uc" dienst 270 "$touch"
