// SPDX-License-Identifier: GPL-2.0-only
// Flint 4 preview source, 2026-11-27. See NOTICE.md for upstream credits.
'use strict';

import * as lv from 'lv';
import { W, H, C_TXT, C_TXT_DIM, C_RULE } from 'lvgl.theme';
import { FONT_TNUM_10, FONT_SEMI_10, FONT_REG_11, FONT_TNUM_12, FONT_REG_13,
	FONT_SEMI_15, FONT_REG_20, FONT_SEMI_21, FONT_REG_26,
	FONT_LIGHT_27, FONT_LIGHT_45, FONT_THIN_112, font_profile } from 'lvgl.assets';
import { header_new, scroll_new, box_new, label_new } from 'lvgl.widget';
import { FONT_PROFILES } from 'display-appearance';
import { appearance_editor } from 'appearance-editor';

const base = font_profile('standard');
const SAMPLES = [
	[ FONT_TNUM_10, '192.0.2.1', 10, 'Tabellarisch' ],
	[ FONT_SEMI_10, 'Flint 4', 10, 'Halbfett' ],
	[ base.small, 'Flint 4', 11, 'Normal' ],
	[ FONT_TNUM_12, '192.0.2.1', 12, 'Tabellarisch' ],
	[ base.regular, 'Flint 4', 13, 'Normal' ],
	[ base.body, 'Flint 4', 15, 'Normal' ],
	[ FONT_SEMI_15, 'Flint 4', 15, 'Halbfett' ],
	[ base.sample, 'Flint 4', 20, 'Normal' ],
	[ FONT_SEMI_21, 'Flint 4', 21, 'Halbfett' ],
	[ FONT_REG_26, '↓ 12,3 Mbit/s', 26, 'Normal' ],
	[ FONT_LIGHT_27, '123,4', 27, 'Leicht' ],
	[ FONT_LIGHT_45, '12:34', 45, 'Leicht' ],
	[ FONT_THIN_112, '12:34', 112, 'Dünn' ]
];

function details(parent, locale) {
	header_new(parent, locale.t('Schrift'), false, null);
	const area = scroll_new(parent, 12, 44, W - 24, H - 66);
	let y = 0;
	for (let sample in SAMPLES) {
		let font = sample[0], text = replace(sample[1], ',', locale.decimal);
		let name = sprintf('%d · %s', sample[2], locale.t(sample[3]));
		let stacked = lv.text_width(font, text) > W - 120;
		let height = lv.font_line_height(font);
		let caption = label_new(area, FONT_REG_11, C_TXT_DIM, name);
		caption.set({ x: 0, y: y + (stacked ? 5 : max(7, int((height - 12) / 2) + 5)), w: W - 36 });
		caption.style({ text_align: lv.TEXT_ALIGN_RIGHT });
		label_new(area, font, C_TXT, text).set({ x: 0, y: y + (stacked ? 22 : 5) });
		y += height + (stacked ? 25 : 10);
		box_new(area, C_RULE, 0).set({ x: 0, y, w: W - 30, h: 1 });
		y++;
	}
}

function sample(parent, locale) {
	let reading = label_new(parent, FONT_REG_20, C_TXT, replace('17,60 Mbit/s', ',', locale.decimal));
	reading.set({ x: 0, y: 91, w: W });
	reading.style({ text_align: lv.TEXT_ALIGN_CENTER });
	let caption = label_new(parent, FONT_REG_13, C_TXT_DIM, locale.t('Messwerte auf dem Flint 4'));
	caption.set({ x: 0, y: 126, w: W });
	caption.style({ text_align: lv.TEXT_ALIGN_CENTER });
	return key => {
		let profile = font_profile(key);
		reading.style({ text_font: profile.sample });
		caption.style({ text_font: profile.regular });
	};
}

function build(parent, ctx) {
	return appearance_editor(parent, {
		title: 'Schrift', locale: ctx.locale, options: FONT_PROFILES, label: name => name,
		current: ctx.appearance.font_profile, sample, details,
		save: key => ctx.save_appearance('font_profile', key)
	});
}

export { build };
