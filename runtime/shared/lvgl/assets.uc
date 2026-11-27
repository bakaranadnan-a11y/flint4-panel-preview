// SPDX-License-Identifier: GPL-2.0-only
// Flint 4 preview source, 2026-11-27. See NOTICE.md for upstream credits.
'use strict';

import * as lv from 'lv';

/* Both loaders below need LVGL up, and this runs before the application reaches
   its own lv.init(). Idempotent, so that later call is a no-op. */
lv.init();

const FONT_DIR	= 'assets/fonts';
const ICON_DIR	= 'assets/icons';

function face(name) {
	return lv.font_load(sprintf('%s/%s.bin', FONT_DIR, name));
}

function mark(name) {
	return lv.image_load(sprintf('%s/%s.png', ICON_DIR, name), true);
}

/*
 * A face is named for what it is, because a name for what it draws goes stale:
 * the 26 was called MERIDIEM and never drew one, and the 27 was called RATE
 * after the traffic page had moved off it.
 *
 * Two faces at one size are a weight apart on purpose. Where sizes are close
 * the weight carries the hierarchy, because at 10 px a single pixel of size is
 * invisible on this glass.
 *
 * TNUM is a cut, not a modifier: its digits, full stop, comma and colon are
 * remapped onto tabular variants so an address sits on a fixed grid, and it is
 * not interchangeable with the regular cut of the same size.
 *
 * LIGHT and THIN carry digits and a separator only. That restriction, not the
 * size, is what makes them cheap: the 112 px clock costs less than the 26 px
 * regular face beside it.
 */
export const FONT_TNUM_10	= face('inter_regular_10_tnum');
export const FONT_SEMI_10	= face('inter_semibold_10');
const REG_11 = face('inter_regular_11');
export const FONT_TNUM_12	= face('inter_regular_12_tnum');
const REG_13 = face('inter_regular_13');
const REG_15 = face('inter_regular_15');
export const FONT_SEMI_15	= face('inter_semibold_15');
const REG_20 = face('inter_regular_20');
export const FONT_SEMI_21	= face('inter_semibold_21');
export const FONT_REG_26	= face('inter_regular_26');
export const FONT_LIGHT_27	= face('inter_light_27');
export const FONT_LIGHT_45	= face('inter_light_45');
export const FONT_THIN_112	= face('inter_thin_112');

const TYPOGRAPHY = {
	standard: { small: REG_11, regular: REG_13, body: REG_15, sample: REG_20 },
	bold: { small: REG_11, regular: FONT_SEMI_15, body: FONT_SEMI_15, sample: FONT_SEMI_21 },
	large: { small: REG_13, regular: REG_15, body: REG_15, sample: FONT_REG_26 }
};

export let FONT_REG_11 = REG_11;
export let FONT_REG_13 = REG_13;
export let FONT_REG_15 = REG_15;
export let FONT_REG_20 = REG_20;

export function font_profile(key) {
	return TYPOGRAPHY[key] ?? TYPOGRAPHY.standard;
};

export function apply_font_profile(key) {
	let profile = font_profile(key);
	FONT_REG_11 = profile.small;
	FONT_REG_13 = profile.regular;
	FONT_REG_15 = profile.body;
	FONT_REG_20 = profile.sample;
};

export const IMAGE_CHEVRON	= mark('icon_chevron');
export const IMAGE_BACK		= mark('icon_back');
export const IMAGE_EYE		= mark('icon_eye');
export const IMAGE_EYE_OFF	= mark('icon_eye_off');
export const IMAGE_BACKSPACE	= mark('icon_backspace');
export const IMAGE_LOCK		= mark('icon_lock');
export const IMAGE_SUN		= mark('icon_sun');
export const IMAGE_INFO		= mark('icon_info');
