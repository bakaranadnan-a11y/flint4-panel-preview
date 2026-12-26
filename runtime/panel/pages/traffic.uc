// SPDX-License-Identifier: GPL-2.0-only
// Flint 4 preview source, 2026-11-27. See NOTICE.md for upstream credits.
'use strict';

import * as lv from 'lv';
import { FONT_REG_11, FONT_REG_26, FONT_SEMI_15, font_profile } from 'lvgl.assets';
import { C_TXT, C_TXT_DIM, C_RULE, W,
	C_UPLINK_DOWN as DOWNLOAD_COLOUR, C_UPLINK_UP as UPLOAD_COLOUR } from 'lvgl.theme';
import { text_new, text_set, bars_new, bar_scaled, box_new, label_new } from 'lvgl.widget';
import { DASHBOARD_X, DASHBOARD_W, dashboard_card, dashboard_header, dashboard_backdrop } from 'lvgl.component.dashboard';
import { mbit_fmt } from 'lvgl.rate';

const LABEL_X = 12;
const BARS_X = 150;
const BARS_W = DASHBOARD_W - BARS_X - 14;
const BARS_Y = 20;
const BARS_H = 44;
const UNIT = 'Mbit/s';
const SMALL_VALUE = font_profile('standard').sample;
const PACKET_LENGTH = 32;
const PACKET_PERIOD = 0.075;

function packet_new(parent, direction, y, offset) {
	let colour = direction > 0 ? DOWNLOAD_COLOUR : UPLOAD_COLOUR;
	let trail = box_new(parent, colour, 0);
	trail.set({ y, w: PACKET_LENGTH, h: 2 });
	trail.style({ bg_grad_color: colour, bg_grad_dir: lv.GRAD_DIR_HOR,
		bg_main_opa: direction > 0 ? 0 : 135, bg_grad_opa: direction > 0 ? 135 : 0 });
	let head = box_new(parent, colour, 1);
	head.set({ y: y - 1, w: 3, h: 4 });
	head.style({ bg_opa: 173 });
	trail.hidden(true);
	head.hidden(true);
	return { trail, head, direction, offset, shown: false };
}

function animate_packets(state, packets, distance_time) {
	let span = W + 2 * PACKET_LENGTH;

	for (let packet in packets) {
		let bytes = packet.direction > 0 ? state.rx[-1] : state.tx[-1];
		let shown = bytes != null && bytes > 0;
		if (packet.shown != shown) {
			packet.trail.hidden(!shown);
			packet.head.hidden(!shown);
			packet.shown = shown;
		}
		if (!shown) continue;

		let speed = 45 + min(145, bytes / 55000);
		packet.offset += distance_time * speed;
		if (packet.offset >= span) packet.offset -= span;
		let x = int(packet.offset) - PACKET_LENGTH;
		if (packet.direction < 0) x = W - x;
		packet.trail.set({ x: packet.direction > 0 ? x - PACKET_LENGTH : x });
		packet.head.set({ x: x - 1 });
	}
}

function meter_new(parent, row, colour, title, points) {
	let card = dashboard_card(parent, DASHBOARD_X, row, DASHBOARD_W);
	label_new(card, FONT_SEMI_15, colour, title).set({ x: LABEL_X, y: 8 });
	let reading = text_new(card, FONT_REG_26, C_TXT, '');
	reading.obj.set({ x: LABEL_X, y: 28 });
	let unit = label_new(card, FONT_REG_11, C_TXT_DIM, UNIT);
	let peak = text_new(card, FONT_REG_11, C_TXT_DIM, '');
	peak.obj.set({ x: LABEL_X, y: 61 });

	for (let y in [ BARS_Y, BARS_Y + 22, BARS_Y + BARS_H ]) {
		let guide = box_new(card, C_RULE, 0);
		guide.set({ x: BARS_X, y, w: BARS_W, h: 1 });
		guide.style({ bg_opa: 100 });
	}
	let bars = bars_new(card, colour, BARS_X, BARS_Y, BARS_W, BARS_H, points);
	return { reading, unit, peak, bars };
}

function rate_number(bytes, decimal) {
	return bytes == null ? '—' : mbit_fmt(bytes, decimal);
}

function meter_set(meter, bytes, peak, locale) {
	let value = rate_number(bytes, locale.decimal);
	if (meter.reading.last != value) {
		let max_width = BARS_X - LABEL_X - lv.text_width(FONT_REG_11, UNIT) - 12;
		let font = lv.text_width(FONT_REG_26, value) <= max_width ? FONT_REG_26 : SMALL_VALUE;
		meter.reading.obj.style({ text_font: font });
		meter.reading.obj.set({ y: font == FONT_REG_26 ? 28 : 33 });
		meter.unit.set({ x: LABEL_X + lv.text_width(font, value) + 5, y: 43 });
		text_set(meter.reading, value);
	}
	text_set(meter.peak, sprintf(locale.t('Spitze %s'), rate_number(peak, locale.decimal)));
}

export function build(parent, ctx, subtitle, state) {
	const locale = ctx.locale;
	let last_frame, packets;
	if ((ctx.background ?? 'default') == 'default') {
		let base = dashboard_backdrop(parent);
		packets = [
			packet_new(base, 1, 41, 110),
			packet_new(base, -1, 130, 220),
			packet_new(base, 1, 130, 260),
			packet_new(base, -1, 222, 125)
		];
	}
	dashboard_header(parent, 'UPLINK', subtitle);
	const down = meter_new(parent, 0, DOWNLOAD_COLOUR, 'Download', ctx.points);
	const up = meter_new(parent, 1, UPLOAD_COLOUR, 'Upload', ctx.points);

	function update() {
		let scale = v => v > 0 ? bar_scaled(v, state.bucket, BARS_H) : 0;
		down.bars.points(0, map(state.rx, scale));
		up.bars.points(0, map(state.tx, scale));
		meter_set(down, state.rx[-1], state.peaks?.rx, locale);
		meter_set(up, state.tx[-1], state.peaks?.tx, locale);
	}

	function animate(now) {
		if (!packets) return;
		let elapsed = last_frame == null ? 0 : now - last_frame;
		if (last_frame != null && elapsed < PACKET_PERIOD) return;
		last_frame = now;
		animate_packets(state, packets, min(elapsed, 0.15));
	}

	return { update, animate };
};
