// SPDX-License-Identifier: GPL-2.0-only
// Flint 4 preview source, 2026-11-27. See NOTICE.md for upstream credits.
'use strict';

import * as lv from 'lv';
import { W, H, C_SCREEN, C_SURFACE, C_TXT, C_TXT_DIM, C_RULE, C_ACTION, C_ALERT, C_OK } from 'lvgl.theme';
import { FONT_REG_13, FONT_REG_15, FONT_REG_26, FONT_LIGHT_45, FONT_SEMI_15 } from 'lvgl.assets';
import { box_new, dialog_new, header_new, label_new, list_new, text_new, text_set } from 'lvgl.widget';
import { rows_new } from 'lvgl.component.rows';
import { qrplate_new, PLATE } from 'lvgl.component.qrplate';

const TITLES = { weather: 'Wetter', wifi: 'WLAN', qrcodes: 'WLAN-QR-Codes',
	clients: 'Verbundene Geräte', interfaces: 'Schnittstellen', ports: 'Netzwerkbuchsen',
	router: 'Router', brightness: 'Helligkeit', reboot: 'Neustart' };
const EMPTY = { wifi: 'Keine aktiven WLANs gefunden', qrcodes: 'Keine WLAN-QR-Codes verfügbar',
	clients: 'Keine verbundenen Geräte gefunden', interfaces: 'Keine Schnittstellen verfügbar',
	ports: 'Keine Buchsen erkannt' };

function centered(parent, font, colour, label, y, width) {
	let entry = text_new(parent, font, colour, label);
	entry.obj.set({ x: 0, y, w: width ?? W });
	entry.obj.style({ text_align: lv.TEXT_ALIGN_CENTER });
	return entry;
}

function button(parent, x, y, w, h, label, colour, action) {
	let obj = box_new(parent, C_SURFACE, 9);
	obj.set({ x, y, w, h });
	obj.clickable(true);
	label_new(obj, FONT_SEMI_15, colour, label).set({ align: lv.ALIGN_CENTER });
	obj.on(lv.EVENT_CLICKED, action);
	return action;
}

function modal(parent, defer) {
	let obj;
	function close() {
		if (!obj) return;
		let previous = obj;
		obj = null;
		previous.hidden(true);
		defer(() => previous.delete());
	}
	function open(make) {
		if (obj) return;
		obj = make();
		obj.flag('scroll_chain_hor', false);
		obj.flag('scroll_chain_ver', false);
	}
	return { close, open, shown: () => !!obj };
}

function weather_sky(code) {
	if (code == null) return [ 0x283747, 0x101922 ];
	if (code <= 1) return [ 0x185577, 0x0b203d ];
	if (code <= 48) return [ 0x384f65, 0x101c2b ];
	if ((code >= 71 && code <= 77) || code == 85 || code == 86)
		return [ 0x3b5968, 0x122431 ];
	if (code >= 95) return [ 0x47365f, 0x1a152c ];
	return [ 0x263f63, 0x0e182b ];
}

const WEATHER_ICON_SIZE = 56;
const WEATHER_ICON_GAP = 12;
const WEATHER_ICON_COLOUR = {
	'clear-day': 0xffd276, 'clear-night': 0xdaebff,
	'partly-day': 0xffedbf, 'partly-night': 0xdaebff,
	fog: 0xbdcfdf, rain: 0x9ad9ff, snow: 0xe2f3ff, storm: 0xffdf8e
};

function weather_symbol(code, is_day) {
	if (code == 0) return is_day == null ? null : is_day ? 'clear-day' : 'clear-night';
	if (code == 1 || code == 2)
		return is_day == null ? 'cloud' : is_day ? 'partly-day' : 'partly-night';
	if (code == 3) return 'cloud';
	if (code == 45 || code == 48) return 'fog';
	if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82)) return 'rain';
	if ((code >= 71 && code <= 77) || code == 85 || code == 86) return 'snow';
	if (code >= 95 && code <= 99) return 'storm';
	return null;
}

function weather_page(tile, api) {
	const t = api.locale.t;
	let background;
	if (api.settings.background == 'default') {
		background = box_new(tile, C_SCREEN, 0);
		background.set({ x: 0, y: 0, w: W, h: H });
	}
	let old_top;
	header_new(tile, t(TITLES.weather));
	let condition = centered(tile, FONT_SEMI_15, C_TXT, api.city, 55);
	let icon = lv.image(tile);
	icon.clickable(false);
	icon.hidden(true);
	let last_symbol, image;
	let temperature = text_new(tile, FONT_LIGHT_45, C_TXT, '');
	temperature.obj.set({ y: 72 });
	let range = centered(tile, FONT_REG_15, C_TXT, '', 139);
	let wind = centered(tile, FONT_REG_13, 0xe1eaf2, '', 161);
	let updated = centered(tile, FONT_REG_13, 0xc1cbd7, '', 194);
	return { update: function() {
		let current = api.weather();
		let sky = weather_sky(current?.code);
		if (background && old_top != sky[0]) {
			background.style({ bg_color: sky[0], bg_grad_color: sky[1],
				bg_grad_dir: lv.GRAD_DIR_VER, bg_grad_opa: lv.OPA_COVER });
			old_top = sky[0];
		}
		text_set(condition, api.city);
		let symbol = weather_symbol(current?.code, current?.is_day);
		if (symbol != last_symbol) {
			last_symbol = symbol;
			image = symbol ? lv.image_load('assets/weather/' + symbol + '.png', true) : null;
			icon.hidden(image == null);
			if (image != null) {
				icon.src(image);
				icon.style({ image_recolor: WEATHER_ICON_COLOUR[symbol] ?? 0xe3eef9,
					image_recolor_opa: lv.OPA_COVER });
			}
		}
		let reading = current?.temperature ?? '–';
		let icon_space = image == null ? 0 : WEATHER_ICON_SIZE + WEATHER_ICON_GAP;
		let left = int((W - lv.text_width(FONT_LIGHT_45, reading) - icon_space) / 2);
		icon.set({ x: left, y: 67 });
		temperature.obj.set({ x: left + icon_space });
		text_set(temperature, reading);
		text_set(range, current?.condition ?? t('Wetterdaten derzeit nicht verfügbar'));
		text_set(wind, current ? current.range + '\n' + current.wind : '');
		text_set(updated, current ? sprintf(t('Open-Meteo.com · Stand %s'), current.updated) : '');
		return current ? 1 : 0;
	} };
}

function router_page(tile, api) {
	const t = api.locale.t;
	header_new(tile, t(TITLES.router));
	centered(tile, FONT_REG_15, C_TXT_DIM, t('LAN-IP-Adresse'), 42);
	let address = centered(tile, FONT_REG_26, C_TXT, '', 59);
	box_new(tile, C_RULE, 0).set({ x: 24, y: 94, w: W - 48, h: 1 });
	centered(tile, FONT_REG_15, C_TXT_DIM, t('WAN-IP (pppoe-wan)'), 103);
	let wan = centered(tile, FONT_REG_26, C_TXT, '', 120);
	box_new(tile, C_RULE, 0).set({ x: 24, y: 155, w: W - 48, h: 1 });
	centered(tile, FONT_REG_15, C_TXT_DIM, t('Laufzeit'), 164);
	let uptime = centered(tile, FONT_REG_26, C_TXT, '', 181);

	return { update: function() {
		let info = api.router();
		text_set(address, info.address ?? '-');
		text_set(wan, info.wan_address ?? '-');
		let seconds = info.uptime;
		let label = '-';
		if (seconds != null) {
			let days = int(seconds / 86400);
			let clock = sprintf('%02d:%02d:%02d', int(seconds / 3600) % 24,
				int(seconds / 60) % 60, seconds % 60);
			label = days ? sprintf('%d %s  %s', days, t(days == 1 ? 'Tag' : 'Tage'), clock) : clock;
		}
		text_set(uptime, label);
		return info.address && info.uptime != null ? 1 : 0;
	} };
}

function brightness_page(tile, api) {
	const t = api.locale.t;
	header_new(tile, t(TITLES.brightness));
	let value = centered(tile, FONT_LIGHT_45, C_TXT, '', 57);
	let status = centered(tile, FONT_REG_13, C_TXT_DIM, '', 190);
	function update() {
		let light = api.brightness();
		text_set(value, light ? light.percent + ' %' : '–');
		if (!light) text_set(status, t('Helligkeit nicht verfügbar'));
		return light ? 1 : 0;
	}
	function change(delta) {
		text_set(status, api.change_brightness(delta, true) ? '' : t('Änderung fehlgeschlagen'));
		update();
	}
	let down = button(tile, 38, 133, 112, 47, '−', C_ACTION, () => change(-10));
	button(tile, 170, 133, 112, 47, '+', C_ACTION, () => change(10));
	return { update, preview: down };
}

function reboot_page(tile, api, defer) {
	const t = api.locale.t;
	header_new(tile, t(TITLES.reboot));
	centered(tile, FONT_REG_15, C_TXT, t('Beim Neustart wird die Verbindung\nkurz unterbrochen.'), 72);
	let status = centered(tile, FONT_REG_13, C_TXT_DIM, '', 191);
	let sheet = modal(tile, defer);
	function open() {
		text_set(status, '');
		sheet.open(() => dialog_new(tile, {
			title: t('Router neu starten?'),
			body: t('Alle Geräte verlieren kurz die Verbindung.'),
			cancel: t('Abbrechen'), confirm: t('Neu starten'),
			on_cancel: sheet.close,
			on_confirm: function() {
				sheet.close();
				text_set(status, t(api.reboot() ? 'Neustart angefordert' : 'Neustart fehlgeschlagen'));
			}
		}).obj);
	}
	button(tile, 40, 133, 240, 47, t('Router neu starten'), C_ALERT, open);
	return { leave: sheet.close, preview: open };
}

function wps_panel(tile, api, defer) {
	const t = api.locale.t;
	let sheet = modal(tile, defer);
	let status;
	let bands = [];
	function update() {
		if (!sheet.shown()) return;
		for (let row in bands) {
			let value = api.wps_status(row.band);
			row.active = value == 'Active';
			row.available = value != null;
			let state = ({ Active: 'Kopplung läuft', Disabled: 'Bereit',
				'Timed-out': 'Abgelaufen', Overlap: 'Mehrere Geräte erkannt' })[value] ?? 'Nicht verfügbar';
			text_set(row.label, t(state));
			text_set(row.action, row.available ? t(row.active ? 'Stoppen' : 'Starten') : '–');
		}
	}
	function change(row) {
		if (!row.available) return;
		let start = !row.active;
		let ok = api.wps_change(row.band, start);
		text_set(status, t(!ok ? 'WPS-Befehl fehlgeschlagen' :
			start ? 'Jetzt WPS am anderen Gerät starten' : 'WPS gestoppt'));
		update();
	}
	function open() {
		sheet.open(function() {
			let overlay = box_new(tile, C_SCREEN, 0);
			overlay.set({ x: 0, y: 0, w: W, h: H });
			overlay.clickable(true);
			header_new(overlay, t('WPS-Kopplung'));
			bands = [];
			for (let spec in [ { band: '2.4', name: '2,4 GHz' }, { band: '5', name: '5 GHz' } ]) {
				let y = 46 + length(bands) * 51;
				label_new(overlay, FONT_SEMI_15, C_TXT, t(spec.name)).set({ x: 18, y });
				let label = text_new(overlay, FONT_REG_13, C_TXT_DIM, '');
				label.obj.set({ x: 18, y: y + 19 });
				let control = box_new(overlay, C_SURFACE, 9);
				control.set({ x: 182, y, w: 120, h: 42 });
				control.clickable(true);
				let action = centered(control, FONT_SEMI_15, C_ACTION, '', 12, 120);
				let row = { band: spec.band, label, action };
				control.on(lv.EVENT_CLICKED, () => change(row));
				push(bands, row);
			}
			status = centered(overlay, FONT_REG_13, C_TXT_DIM, '', 152);
			button(overlay, 85, 177, 150, 42, t('Schließen'), C_ACTION, sheet.close);
			return overlay;
		});
		update();
	}
	return { open, update, close: sheet.close, shown: sheet.shown };
}

function list_page(name, tile, api, defer) {
	const t = api.locale.t;
	let wps = name == 'wifi' ? wps_panel(tile, api, defer) : null;
	let area = list_new(tile, { title: t(TITLES[name]), height: wps ? H - 62 : H - 22 });
	if (wps) button(tile, 10, 181, 300, 42, 'WPS', C_ACTION, wps.open);
	let rows = rows_new(area, { empty: t(EMPTY[name]), h: 42, large: true, y: 2 });
	let info = name == 'qrcodes' ? centered(tile, FONT_REG_13, C_TXT_DIM, '', 216) : null;
	let sheet = name == 'qrcodes' ? modal(tile, defer) : null;

	function reveal(net) {
		let payload = api.qr(net.id);
		if (!payload) {
			text_set(info, t('QR-Code für dieses WLAN nicht verfügbar'));
			return;
		}
		sheet.open(function() {
			let overlay = box_new(tile, C_SCREEN, 0);
			overlay.set({ x: 0, y: 0, w: W, h: H });
			overlay.clickable(true);
			let title = centered(overlay, FONT_SEMI_15, C_TXT, net.label, 13);
			title.obj.long_mode(lv.LABEL_LONG_DOTS);
			let qr = qrplate_new(overlay);
			qr.obj.set({ x: int((W - PLATE) / 2), y: 42 });
			qr.set(payload);
			button(overlay, 85, 182, 150, 42, t('Schließen'), C_ACTION, sheet.close);
			return overlay;
		});
	}

	function update() {
		if (sheet?.shown()) return 0;
		if (wps?.shown()) { wps.update(); return 0; }
		let items = api[name == 'qrcodes' ? 'wifi' : name]();
		if (name == 'qrcodes') items = filter(items, (item) => item.can_join);
		rows.set(sprintf('%J', items), items, function(item) {
			return { label: item.label, secondary: item.secondary,
				dot: item.active == null ? null : item.active ? C_OK : C_TXT_DIM,
				accessory: sheet ? 'chevron' : null,
				on_tap: sheet ? () => reveal(item) : null };
		});
		return length(items);
	}

	return { update, leave: wps ? wps.close : sheet ? () => { sheet.close(); text_set(info, ''); } : null,
		preview: wps ? wps.open : sheet ? () => { let item = api.wifi()[0]; if (item) reveal(item); } : null };
}

export function extra_page(name, tile, api, defer) {
	if (name == 'weather') return weather_page(tile, api);
	if (name == 'router') return router_page(tile, api);
	if (name == 'brightness') return brightness_page(tile, api);
	if (name == 'reboot') return reboot_page(tile, api, defer);
	return list_page(name, tile, api, defer);
};
