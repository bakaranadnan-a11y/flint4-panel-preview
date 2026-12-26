// SPDX-License-Identifier: GPL-2.0-only
// Flint 4 preview source, 2026-11-27. See NOTICE.md for upstream credits.
'use strict';

import * as lv from 'lv';
import { W, H, C_SCREEN, C_SURFACE, C_TXT, C_TXT_DIM, apply_palette } from 'lvgl.theme';
import { FONT_REG_13, FONT_TNUM_10, apply_font_profile } from 'lvgl.assets';
import { box_new, label_new, text_new, text_set } from 'lvgl.widget';
import { CHART_POINTS, UPLINK_DEVICE, monotonic, router_sampler } from 'telemetry';
import { demo_data, router_data } from 'panel-data';
import { extra_page } from 'extra-pages';
import { PATTERNS, read_appearance, save_appearance } from 'display-settings';
import { appearance_options } from 'display-appearance';
import { idle_display } from 'panel-idle';
import { panel_lock } from 'panel-lock';
import { UNLOCK_FILE, read_pin_hash, verify_pin } from 'panel-pin-store';
import { build as build_uplink } from './panel/pages/traffic.uc';
import * as system_page from './panel/pages/system.uc';
import * as colours from './panel/pages/colours.uc';
import * as fonts from './panel/pages/fonts.uc';
import * as touch from './panel/pages/touch.uc';

const mode = ARGV[0];
const preview = mode == 'vorschau';
const daemon = mode == 'dienst';
const checking_pages = mode == 'seiten-pruefen';
const checking = mode == 'pruefen' || mode == 'dienst-pruefen';
if (!preview && !checking && !checking_pages && !daemon && mode != 'anzeigen')
	die('Unbekannter Modus.\n');
const telemetry = preview ? null : router_sampler(require('fs'), require('ubus'));
const sources_ready = preview || telemetry.sample(monotonic());

if (checking) {
	if (type(lv.display_fb0) != 'function' || type(lv.fb0_ok) != 'function')
		die('Das mitgelieferte Framebuffer-Modul wurde nicht geladen.\n');
	if (mode == 'pruefen' && !sources_ready)
		die('WAN- oder Systemwerte konnten nicht gelesen werden.\n');
	print('ucode und das mitgelieferte LVGL-Modul sind geladen.\n');
	if (sources_ready)
		print('WAN- und Systemmessquellen sind lesbar.\n');
	exit(0);
}

if (preview && !ARGV[1])
	die('Es fehlt der Pfad fuer die Vorschau.\n');
const degrees = checking_pages ? 270 : preview ? int(ARGV[2] ?? 270) : int(ARGV[1] ?? 270);
if (degrees != 90 && degrees != 270)
	die('Ungueltige Ausrichtung.\n');

if (!lv.init() || !lv.display_fb0(preview || checking_pages, degrees))
	die('Das Ausgabegeraet konnte nicht geoeffnet werden.\n');

/* The 320-pixel touch axis runs in the opposite direction to the panel. */
if (!preview && !checking_pages && !lv.indev_evdev(ARGV[2], 0, 319, 239, 0))
	die('Der Touchscreen konnte nicht geoeffnet werden.\n');

const demo = {
	cpu: 27, mem: 43, flash: 18, temp: 54, bucket: 5500000,
	rx: [ 390000, 871000, 1074000, 1620000, 2793000, 4341000, 4839000,
	      2932000, 1366000, 1012000, 637000, 973000, 1342000, 2888000,
	      3234000, 2380000, 1659000, 1213000, 2705000, 3120000, 4779000,
	      5120000, 3396000, 2805000, 1512000, 901000, 1264000, 2200000 ],
	tx: [ 171000, 361000, 574000, 810000, 1120000, 781000, 596000, 440000,
	      381000, 237000, 810000, 934000, 1048000, 890000, 673000, 481000,
	      691000, 1178000, 1405000, 1050000, 899000, 618000, 325000, 450000,
	      810000, 1050000, 772000, 810000 ]
};
demo.zte = {
	bucket: 12500000,
	rx: map(demo.rx, (_, i) => demo.rx[(i + 9) % CHART_POINTS] * 2),
	tx: map(demo.tx, (_, i) => demo.tx[CHART_POINTS - 1 - i] * 3)
};
for (let link in [ demo, demo.zte ])
	link.peaks = { rx: max(...link.rx), tx: max(...link.tx) };
const values = preview ? demo : telemetry.state;
const api = preview ? demo_data(ARGV[3], ARGV[4], ARGV[8]) : router_data(require('fs'), require('ubus'),
	require('uci'), checking_pages ? ARGV[1] : null);
const views = api.pages;
const settings = api.settings;
const t = api.locale.t;
const pattern = PATTERNS[int(settings.background) - 1];
const page_swipe = settings.scroll == '1';
const appearance = preview ?
	appearance_options({ colour_palette: ARGV[5], font_profile: ARGV[6] }) :
	read_appearance(require('uci').cursor());

const screen = lv.screen_create();
screen.style({ bg_color: C_SCREEN, pad_all: 0, border_width: 0 });
screen.scrollbar(lv.SCROLLBAR_OFF);
screen.scrollable(false);

if (int(settings.background) > 0) {
	let image = lv.image_load(sprintf('assets/backgrounds/%s.png', pattern));
	if (image == null) die('Das Hintergrundbild konnte nicht geladen werden.\n');
	let backdrop = lv.image(screen);
	backdrop.src(image);
	backdrop.clickable(false);
}

const deferred = [];
function defer(fn) { push(deferred, fn); }
const caption = preview ? t('TESTDATEN') : 'LIVE';
const touch_point = preview ? () => ({ x: 236, y: 72, pressed: true }) : () => lv.touch_point();
const built_in = {
	traffic: { build: (tile, ctx) => build_uplink(tile, ctx, UPLINK_DEVICE, ctx.state) },
	traffic_5g: { build: (tile, ctx) => build_uplink(tile, ctx, 'ZTE 5G', ctx.state.zte) },
	system: system_page, colours, fonts, touch
};
let pager, tiles, metrics, pages, legend;
let active = -1;
let page_due = 0;
let previous_button, next_button;

function legend_update() {
	let page = pager.tile_active()?.col ?? 0;
	if (page == active) return;
	pages[active]?.leave?.();
	active = page;
	page_due = 0;
	text_set(legend, sprintf('%s   %d/%d', caption, page + 1, length(views)));
	previous_button?.hidden(page == 0);
	next_button?.hidden(page == length(views) - 1);
}

function page_button(x, label, move) {
	let button = box_new(screen, C_SURFACE, 4);
	button.set({ x, y: H - 20, w: 70, h: 20 });
	button.clickable(true);
	label_new(button, FONT_REG_13, C_TXT, label).set({ align: lv.ALIGN_CENTER });
	button.on(lv.EVENT_CLICKED, () => {
		let target = active + move;
		if (target >= 0 && target < length(views)) {
			pager.tile_set(target, 0, false);
			legend_update();
		}
	});
	return button;
}

let build_pages;

function change_appearance(key, value) {
	let status = preview ? 'ok' : daemon ?
		save_appearance(require('fs'), require('uci'), key, value) : 'failed';
	if (status == 'ok') {
		appearance[key] = value;
		let position = active;
		defer(() => {
			build_pages(position);
			pages[position]?.applied?.();
		});
	}
	return status;
}

build_pages = function(position) {
	pager?.delete();
	legend?.obj.delete();
	previous_button?.delete();
	next_button?.delete();
	previous_button = next_button = null;
	metrics = [];
	pages = [];
	active = -1;

	apply_palette(appearance.colour_palette);
	apply_font_profile(appearance.font_profile);
	screen.style({ bg_color: settings.background == '0' ? 0 : C_SCREEN });
	pager = lv.tileview(screen);
	pager.set({ x: 0, y: 0, w: W, h: H });
	pager.style({ bg_opa: lv.OPA_TRANSP, pad_all: 0, border_width: 0 });
	pager.scrollbar(lv.SCROLLBAR_OFF);

	// The binding stores each page number on its ucode tile handle.
	// Keep those handles alive for as long as the tileview can be used.
	tiles = [];
	for (let i = 0; i < length(views); i++) {
		let dir = length(views) == 1 ? 0 : i == 0 ? lv.DIR_RIGHT :
			i == length(views) - 1 ? lv.DIR_LEFT : lv.DIR_HOR;
		let tile = pager.tile_add(i, 0, dir);
		tile.style({ bg_opa: lv.OPA_TRANSP, pad_all: 0, border_width: 0 });
		tile.scrollable(false);
		push(tiles, tile);
	}

	for (let i = 0; i < length(views); i++) {
		let name = views[i];
		let page = built_in[name];
		if (page) {
			let controls = page.build(tiles[i], {
				state: values, points: CHART_POINTS, background: settings.background,
				appearance, locale: api.locale, save_appearance: change_appearance, touch_point
			}) ?? page;
			if (controls.update) {
				controls.update();
				push(metrics, controls);
			}
			push(pages, controls);
		} else {
			push(pages, extra_page(name, tiles[i], api, defer));
		}
	}

	legend = text_new(screen, FONT_TNUM_10, C_TXT_DIM, '');
	legend.obj.set({ y: H - 12, w: W, x: 0 });
	legend.obj.style({ text_align: lv.TEXT_ALIGN_CENTER });
	legend.obj.clickable(false);

	if (!page_swipe) {
		pager.scrollable(false);
		if (length(views) > 1) {
			previous_button = page_button(10, t('Zurück'), -1);
			next_button = page_button(W - 80, t('Weiter'), 1);
		}
	}
	pager.on(lv.EVENT_VALUE_CHANGED, legend_update);
	pager.tile_set(position, 0, false);
	legend_update();
};

function run_deferred() {
	while (length(deferred)) {
		let action = shift(deferred);
		action();
	}
}

lv.screen_load(screen);
build_pages(0);

function refresh() {
	lv.refresh();
	if (!lv.fb0_ok())
		die('Der Framebuffer konnte nicht aktualisiert werden.\n');
}

if (preview || checking_pages) {
	for (let i = 0; i < length(views); i++) {
		pager.tile_set(i, 0, false);
		legend_update();
		run_deferred();
		let result = pages[i].update?.();
		pages[i].animate?.(monotonic());
		refresh();
		if (checking_pages) {
			if (views[i] == 'wifi' && (!api.wps_status('2.4') || !api.wps_status('5')))
				die('WPS-Status konnte nicht für beide Bänder gelesen werden.\n');
			print(sprintf('%s OK%s\n', views[i], type(result) == 'int' ? sprintf(' (%d)', result) : ''));
			continue;
		}
		if (!lv.screenshot(sprintf('%s-%s.png', ARGV[1], views[i])) ||
		    !lv.fb0_dump(sprintf('%s-%s.rgb565', ARGV[1], views[i])))
			die('Die Vorschau konnte nicht gespeichert werden.\n');
		if (pages[i].preview) {
			pages[i].preview();
			refresh();
			if (!lv.screenshot(sprintf('%s-%s-aktion.png', ARGV[1], views[i])))
				die('Die Aktionsvorschau konnte nicht gespeichert werden.\n');
			if (ARGV[7] == 'speichern-pruefen' && pages[i].save) {
				pages[i].save();
				run_deferred();
				if (active != i) die('Die Seite ist beim Speichern gewechselt.\n');
				refresh();
				if (!lv.screenshot(sprintf('%s-%s-gespeichert.png', ARGV[1], views[i])))
					die('Die gespeicherte Vorschau fehlt.\n');
			}
		}
	}
	exit(0);
}

const start = monotonic();
const pin_hash = read_pin_hash(require('uci').cursor());
let access_file, guard, idle, now = start;

if (pin_hash != null) {
	const fs = require('fs');
	guard = panel_lock(
		input => verify_pin(input, pin_hash),
		() => !!(access_file = fs.open(UNLOCK_FILE, 'a+e', 0o600)),
		() => {
			if (!access_file) return;
			access_file.close();
			access_file = null;
			pages[active]?.leave?.();
		},
		() => {
			lv.screen_load(screen);
			idle?.reset(now);
			page_due = 0;
		}, settings.language);
	guard.tick(start);
	guard.show();
}
idle = idle_display(screen, api, start, guard);
if (settings.brightness != null)
	api.change_brightness(int(settings.brightness), false);
refresh();

let due = start + 1;
let exiting = false;
if (daemon)
	signal('TERM', () => { exiting = true; });
while (!exiting && ((now = monotonic()) - start < 15 || daemon)) {
	if (now >= due) {
		telemetry.sample(now);
		for (let page in metrics)
			page.update();
		due = now + 1;
	}
	if (!idle?.active() && !guard?.visible()) pages[active]?.animate?.(now);
	guard?.tick(now);
	lv.timer_handler();
	run_deferred();
	let pressed = lv.touch_point()?.pressed;
	idle?.tick(now, pressed);
	if (now >= page_due && !pressed && !idle?.active() && !guard?.visible()) {
		let name = views[active];
		if (name != 'traffic' && name != 'traffic_5g' && name != 'system')
			pages[active]?.update?.();
		page_due = now + (name == 'router' ? 1 : 5);
	}
	if (!lv.fb0_ok()) {
		idle?.restore_light();
		die('Der Framebuffer konnte nicht aktualisiert werden.\n');
	}
	sleep(20);
}
idle?.restore_light();
