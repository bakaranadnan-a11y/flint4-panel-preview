// SPDX-License-Identifier: GPL-2.0-only
// Flint 4 preview source, 2026-11-27. See NOTICE.md for upstream credits.
'use strict';

import { FONT_REG_26, FONT_SEMI_15 } from 'lvgl.assets';
import { C_RULE, C_TXT, C_TXT_DIM, C_OK, C_UPLINK_DOWN } from 'lvgl.theme';
import { box_new, label_new, text_new, text_set } from 'lvgl.widget';
import { threshold_colour } from 'lvgl.threshold';
import { DASHBOARD_X, DASHBOARD_W, CARD_GAP, dashboard_card, dashboard_header, dashboard_backdrop } from 'lvgl.component.dashboard';

const METRICS = [
	{ key: 'cpu', label: 'CPU', unit: '%', low: 0, high: 100 },
	{ key: 'mem', label: 'RAM', unit: '%', low: 0, high: 100 },
	{ key: 'flash', label: 'Speicher', unit: '%', low: 0, high: 100 },
	{ key: 'temp', label: 'Temperatur', unit: '°C', low: 30, high: 90 }
];
const CARD_W = int((DASHBOARD_W - CARD_GAP) / 2);
const TRACK_X = 12;
const TRACK_W = CARD_W - 2 * TRACK_X - 2;
let cards;
let state;

function metric_new(parent, spec, index, t) {
	let x = DASHBOARD_X + index % 2 * (CARD_W + CARD_GAP);
	let card = dashboard_card(parent, x, int(index / 2), CARD_W);
	label_new(card, FONT_SEMI_15, C_TXT_DIM, t(spec.label)).set({ x: TRACK_X, y: 9 });
	let reading = text_new(card, FONT_REG_26, C_TXT, '');
	reading.obj.set({ x: TRACK_X, y: 28 });
	let track = box_new(card, C_RULE, 3);
	track.set({ x: TRACK_X, y: 64, w: TRACK_W, h: 5 });
	track.style({ bg_opa: 120 });
	let fill = box_new(card, C_UPLINK_DOWN, 3);
	fill.set({ x: TRACK_X, y: 64, w: 1, h: 5 });
	return { reading, fill, spec };
}

function page_build(parent, ctx) {
	state = ctx.state;
	if ((ctx.background ?? 'default') == 'default')
		dashboard_backdrop(parent);
	dashboard_header(parent, 'System', 'Flint 4');
	cards = map(METRICS, (spec, index) => metric_new(parent, spec, index, ctx.locale.t));
}

function page_update() {
	for (let card in cards) {
		let spec = card.spec;
		let value = state[spec.key];
		let reading = value == null ? '—' : sprintf('%d %s', value, spec.unit);
		if (card.reading.last == reading) continue;
		text_set(card.reading, reading);
		let fraction = value == null ? 0 : (value - spec.low) * 1.0 / (spec.high - spec.low);
		let width = int(TRACK_W * max(0, min(1, fraction)) + 0.5);
		card.fill.hidden(width == 0);
		if (width > 0) {
			let colour = threshold_colour(value);
			card.fill.style({ bg_color: colour == C_OK ? C_UPLINK_DOWN : colour });
			card.fill.set({ w: width });
		}
	}
}

export { page_build as build, page_update as update };
