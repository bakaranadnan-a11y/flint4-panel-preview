// SPDX-License-Identifier: GPL-2.0-only
// Flint 4 preview source, 2026-11-27. See NOTICE.md for upstream credits.
'use strict';

import * as lv from 'lv';
import { W, H, C_SURFACE, C_RAISED, C_TXT_DIM } from 'lvgl.theme';
import { FONT_REG_13 } from 'lvgl.assets';
import { box_new, header_new, label_new } from 'lvgl.widget';

export const DASHBOARD_X = 12;
export const DASHBOARD_W = W - 2 * DASHBOARD_X;
const CARD_TOP = 44;
export const CARD_GAP = 8;
const CARD_H = 83;

export function dashboard_backdrop(parent) {
	let base = box_new(parent, 0x15171a, 0);
	base.set({ x: 0, y: 0, w: W, h: H });
	let grid = lv.image_load('assets/uplink/network-grid.png');
	if (grid != null) {
		let image = lv.image(base);
		image.src(grid);
		image.clickable(false);
	}
	return base;
};

export function dashboard_header(parent, title, detail) {
	header_new(parent, title, false, null);
	let width = lv.text_width(FONT_REG_13, detail) + 20;
	let badge = box_new(parent, C_SURFACE, 11);
	badge.set({ x: W - DASHBOARD_X - width, y: 12, w: width, h: 23 });
	badge.style({ bg_opa: 220, border_color: C_RAISED, border_width: 1 });
	label_new(badge, FONT_REG_13, C_TXT_DIM, detail).set({ align: lv.ALIGN_CENTER });
};

export function dashboard_card(parent, x, row, width) {
	let card = box_new(parent, C_SURFACE, 10);
	card.set({ x, y: CARD_TOP + row * (CARD_H + CARD_GAP), w: width, h: CARD_H });
	card.style({ bg_opa: 238, border_color: C_RAISED, border_width: 1 });
	return card;
};
