#!/bin/sh
set -eu
PATH=/usr/sbin:/usr/bin:/sbin:/bin
export PATH
umask 077

cache=${2:-/tmp/flint4-panel-weather.json}
tmp=
child=
cleanup() {
    if [ -n "$child" ]; then kill "$child" 2>/dev/null || :; fi
    if [ -n "$tmp" ]; then rm -f "$tmp"; fi
}
trap cleanup EXIT
trap 'exit 0' HUP INT TERM

fetch_weather() {
    latitude=$(uci -q get flint4-panel-live.settings.latitude || printf 52.52000)
    longitude=$(uci -q get flint4-panel-live.settings.longitude || printf 13.40500)
    timezone=$(uci -q get flint4-panel-live.settings.timezone || printf Europe/Berlin)
    awk -v x="$latitude" -v y="$longitude" 'BEGIN {
        n = "^-?[0-9]+([.][0-9]+)?$"
        exit !(x ~ n && y ~ n && x >= -90 && x <= 90 && y >= -180 && y <= 180)
    }' || return 1
    case "$timezone" in ''|*[!A-Za-z0-9_+/-]*) return 1 ;; esac
    tmp=$(mktemp "${cache}.XXXXXXXX") || return 1
    /usr/bin/curl -fsS --proto '=https' --max-time 10 \
        --cacert /etc/ssl/certs/ca-certificates.crt -G 'https://api.open-meteo.com/v1/forecast' \
        --data-urlencode "latitude=$latitude" --data-urlencode "longitude=$longitude" \
        --data-urlencode "timezone=$timezone" --data-urlencode 'forecast_days=1' \
        --data-urlencode 'current=temperature_2m,weather_code,wind_speed_10m,relative_humidity_2m,is_day' \
        --data-urlencode 'daily=temperature_2m_max,temperature_2m_min' >"$tmp" &
    child=$!
    if wait "$child" && [ -n "$(jsonfilter -i "$tmp" -e '@.current.time')" ] &&
       [ -n "$(jsonfilter -i "$tmp" -e '@.current.temperature_2m')" ] &&
       [ -n "$(jsonfilter -i "$tmp" -e '@.current.is_day')" ]; then
        child=
        mv -f "$tmp" "$cache" || return 1
        tmp=
        return 0
    fi
    child=
    rm -f "$tmp"
    tmp=
    return 1
}

case "${1:-loop}" in
    once) fetch_weather ;;
    loop)
        while :; do
            if fetch_weather; then delay=900; else delay=120; fi
            sleep "$delay" &
            child=$!
            wait "$child"
            child=
        done
        ;;
    *) exit 2 ;;
esac
