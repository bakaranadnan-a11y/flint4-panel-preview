// SPDX-License-Identifier: GPL-2.0-only
// Flint 4 preview source, 2026-11-27. See NOTICE.md for upstream credits.
'use strict';

import { qr_payload } from 'wifi-qr';
import { UPLINK_DEVICE } from 'telemetry';
import { BACKLIGHT, CONFIG, DEFAULT_PAGES, read_brightness, read_settings } from 'display-settings';

function textfile(fs, path) {
	return trim(fs.readfile(path) ?? '');
}

function jsonfile(fs, path) {
	try {
		return json(fs.readfile(path) ?? '');
	}
	catch (e) {
		return null;
	}
}

function weather_name(code) {
	if (code == 0) return 'Klar';
	if (code == 1) return 'Überwiegend klar';
	if (code == 2) return 'Teilweise bewölkt';
	if (code == 3) return 'Bedeckt';
	if (code == 45 || code == 48) return 'Nebel';
	if (code >= 51 && code <= 57) return 'Nieselregen';
	if (code >= 61 && code <= 67) return 'Regen';
	if (code >= 71 && code <= 77) return 'Schneefall';
	if (code >= 80 && code <= 82) return 'Regenschauer';
	if (code == 85 || code == 86) return 'Schneeschauer';
	if (code >= 95 && code <= 99) return 'Gewitter';
	return 'Aktuelles Wetter';
}

function wlan_security(value) {
	if (value == 'none') return 'Open';
	if (value == 'owe') return 'OWE';
	if (match(value ?? '', /^wep/)) return 'WEP';
	if (match(value ?? '', /^sae-mixed/)) return 'WPA2/WPA3';
	if (match(value ?? '', /^sae/)) return 'WPA3';
	if (match(value ?? '', /^psk-mixed/)) return 'WPA/WPA2';
	if (match(value ?? '', /^psk2/)) return 'WPA2';
	if (match(value ?? '', /^psk/)) return 'WPA';
	return 'Anderer Schutz';
}

function band_name(band) {
	return ({ '2g': '2,4 GHz', '5g': '5 GHz', '6g': '6 GHz' })[band] ?? '';
}

function port_row(label, active, speed) {
	let secondary = active == null ? 'Status unbekannt' : active ? 'Verbunden' : 'Kein Link';
	if (active && speed > 0) secondary += sprintf(' · %d Mbit/s', speed);
	return { label, secondary, active };
}

function public_ipv4(address) {
	let octets = iptoarr(address);
	if (length(octets) != 4) return false;

	let a = octets[0], b = octets[1], c = octets[2], d = octets[3];
	// IANA IPv4 special-purpose registry and the multicast range.
	if (a == 0 || a == 10 || a == 127 || a >= 224) return false;
	if (a == 100 && b >= 64 && b <= 127) return false;
	if (a == 169 && b == 254) return false;
	if (a == 172 && b >= 16 && b <= 31) return false;
	if (a == 192 && b == 0 && c == 0) return d == 9 || d == 10;
	if (a == 192 && ((b == 0 && c == 2) || (b == 88 && c == 99) || b == 168)) return false;
	if (a == 198 && (b == 18 || b == 19 || (b == 51 && c == 100))) return false;
	if (a == 203 && b == 0 && c == 113) return false;
	return true;
}

export function router_data(fs, ubus, uci, staged_weather) {
	let cursor = uci.cursor();
	let cache_path = staged_weather ?? '/tmp/flint4-panel-weather.json';
	let connection;
	function call(object, method, action) {
		try {
			connection ??= ubus.connect(null, 1);
			if (!connection) return null;
			let reply = connection.call({ object, method, data: {} });
			let failed = ubus.error(true);
			if (failed != null) return null;
			return action ? true : reply;
		}
		catch (e) {
			connection = null;
			return null;
		}
	}

	let settings = read_settings(cursor);

	function weather() {
		let cfg = cursor.get_all(CONFIG, 'settings') ?? {};
		let cache = jsonfile(fs, cache_path);
		let mtime = fs.stat(cache_path)?.mtime;
		let current = cache?.current;
		if (cache?.timezone != (cfg.timezone ?? 'Europe/Berlin') || mtime == null ||
		    time() - mtime > 7200 || current?.temperature_2m == null ||
		    current.time == null || cache.daily?.temperature_2m_min?.[0] == null ||
		    cache.daily?.temperature_2m_max?.[0] == null)
			return null;
		return { temperature: replace(sprintf('%.1f °C', current.temperature_2m), '.', ','),
			condition: weather_name(current.weather_code), code: current.weather_code,
			is_day: current.is_day,
			range: sprintf('Heute %.0f bis %.0f °C', cache.daily.temperature_2m_min[0],
				cache.daily.temperature_2m_max[0]),
			wind: sprintf('Wind %.0f km/h   |   Feuchte %.0f %%', current.wind_speed_10m,
				current.relative_humidity_2m),
			updated: substr(current.time, 11, 5) };
	}

	function wifi() {
		cursor.unload('wireless');
		let rows = [];
		cursor.foreach('wireless', 'wifi-iface', function(n) {
			if (n.mode != 'ap' || !n.ssid || n.disabled == '1' ||
			    cursor.get('wireless', n.device, 'disabled') == '1')
				return;
			let security = wlan_security(n.encryption);
			let band = band_name(cursor.get('wireless', n.device, 'band'));
			push(rows, { id: n['.name'], label: n.ssid,
				secondary: join(' · ', filter([band, security], (s) => !!s)),
				can_join: security != 'Anderer Schutz', hidden: n.hidden == '1' });
		});
		return rows;
	}

	function qr(id) {
		let item;
		for (let n in wifi()) {
			if (n.id == id && n.can_join) item = n;
		}
		if (!item) return null;
		let security = wlan_security(cursor.get('wireless', id, 'encryption'));
		let key = cursor.get('wireless', id, 'key');
		if (security == 'WEP')
			key = cursor.get('wireless', id, 'key' + key) ?? key;
		if (!key && security != 'Open' && security != 'OWE') return null;
		return qr_payload({ ssid: item.label, key, security, hidden: item.hidden });
	}

	function clients() {
		let reply = call('gl-clients', 'list');
		let rows = [];
		for (let _, item in reply?.clients ?? {}) {
			if (!item.online) continue;
			push(rows, { label: item.name || item.ip || item.mac || 'Gerät',
				secondary: join(' · ', filter([item.ip, item.iface], (s) => !!s)) });
		}
		return sort(rows, (a, b) => lc(a.label) > lc(b.label) ? 1 : lc(a.label) < lc(b.label) ? -1 : 0);
	}

	function interfaces() {
		let reply = call('network.interface', 'dump');
		return map(reply?.interface ?? [], (item) => ({ label: item.interface,
			secondary: join(' · ', filter([item.up ? 'Aktiv' : 'Inaktiv',
				item['ipv4-address']?.[0]?.address ?? item['ipv6-address']?.[0]?.address ??
				item.l3_device ?? item.device], (s) => !!s)), active: item.up }));
	}

	function ports() {
		let rows = [];
		let pipe = fs.popen('/sbin/swconfig dev switch0 show', 'r');
		let switch_status = pipe?.read('all') ?? '';
		pipe?.close();
		cursor.unload('eth_ports_config_map');
		cursor.foreach('eth_ports_config_map', 'port', function(port) {
			if (port.type == 'gsw' && port.switch == 'switch0' &&
			    match(port.port ?? '', /^[0-9]+$/)) {
				let link = match(switch_status, regexp(sprintf(
					'port:%d link:(up|down)( speed:([0-9]+))?', int(port.port))));
				push(rows, port_row(port.silk, link ? link[1] == 'up' : null, int(link?.[3])));
			}
			else if (port.type == 'dsa' && match(port.port ?? '', /^[a-z0-9]+$/)) {
				let dir = '/sys/class/net/' + port.port + '/';
				let carrier = textfile(fs, dir + 'carrier');
				push(rows, port_row(port.silk, carrier ? carrier == '1' : null,
					int(textfile(fs, dir + 'speed'))));
			}
		});
		return rows;
	}

	function router() {
		let lan = call('network.interface.lan', 'status');
		let wan = call('network.interface.wan', 'status');
		let pppoe = wan?.up && (wan.l3_device ?? wan.device) == UPLINK_DEVICE;
		let addresses = pppoe ? wan['ipv4-address'] ?? [] : [];
		let address = filter(addresses, (item) => public_ipv4(item.address))[0]?.address;
		let uptime = match(textfile(fs, '/proc/uptime'), /^([0-9]+)/);
		return { address: lan?.up ? lan['ipv4-address']?.[0]?.address : null,
			wan_address: address,
			uptime: uptime ? int(uptime[1]) : null };
	}

	function set_backlight(raw) {
		return fs.writefile(BACKLIGHT + 'brightness', sprintf('%d\n', raw)) > 0;
	}

	function brightness() { return read_brightness(fs); }

	function change_brightness(amount, relative) {
		let light = brightness();
		if (!light) return false;
		let percent = max(10, min(100, relative ? light.percent + amount : amount));
		return set_backlight(int((light.maximum * percent + 50) / 100));
	}

	function wps_status(band) {
		let object = ({ '2.4': 'hostapd.ra0', '5': 'hostapd.rai0' })[band];
		return object ? call(object, 'wps_status')?.pbc_status : null;
	}

	function wps_change(band, start) {
		let object = ({ '2.4': 'hostapd.ra0', '5': 'hostapd.rai0' })[band];
		return object && call(object, start ? 'wps_start' : 'wps_cancel', true) == true;
	}

	return { pages: settings.pages, city: settings.city, settings, weather, wifi, qr,
		clients, interfaces, ports, router, brightness, change_brightness, set_backlight, wps_status, wps_change,
		reboot: () => call('system', 'reboot', true) == true };
};

export function demo_data(background, scroll) {
	let networks = [ { id: 'demo', label: 'Beispiel-WLAN', secondary: '5 GHz · WPA2/WPA3', can_join: true },
		{ id: 'guest', label: 'Beispiel-Gast', secondary: '2,4 GHz · WPA2', can_join: true } ];
	let percent = 70;
	let wps = { '2.4': 'Disabled', '5': 'Disabled' };
	let settings = read_settings({ get_all: () => ({ background, scroll, pages: [ ...DEFAULT_PAGES, 'colours', 'fonts' ] }) });
	return { pages: settings.pages, city: settings.city, settings, wifi: () => networks,
		qr: () => qr_payload({ssid: 'Beispiel-WLAN', key: 'demo123456', security: 'WPA2'}),
		weather: () => ({ temperature: '4,0 °C', condition: 'Teilweise bewölkt', code: 2, is_day: 1,
			range: 'Heute 1 bis 8 °C', wind: 'Wind 12 km/h   |   Feuchte 60 %', updated: '21:00' }),
		clients: () => [ { label: 'Beispiel-Notebook', secondary: '192.0.2.9 · WLAN' } ],
		interfaces: () => [ { label: 'wan', secondary: 'Aktiv · 192.0.2.1', active: true },
			{ label: 'guest', secondary: 'Inaktiv', active: false } ],
		ports: () => map([1000, 2500, 0, 0, 10000, 0, 100, 0, 1000, 0],
			(speed, i) => port_row('Port ' + (i + 1), speed > 0, speed)),
		wps_status: (band) => wps[band],
		wps_change: (band, start) => !!(wps[band] = start ? 'Active' : 'Disabled'),
		router: () => ({ address: '192.0.2.1', wan_address: '203.0.113.42',
			uptime: 22 * 86400 + 3 * 3600 + 27 * 60 + 41 }),
		brightness: () => ({ percent }),
		change_brightness: (delta) => (percent = max(10, min(100, percent + delta))) > 0,
		reboot: () => true };
};
