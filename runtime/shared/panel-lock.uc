// SPDX-License-Identifier: GPL-2.0-only
// Flint 4 preview source, 2026-11-27. See NOTICE.md for upstream credits.
'use strict';

import * as lv from 'lv';
import { C_SCREEN, C_SURFACE, C_RAISED, C_TXT, C_TXT_DIM, C_ALERT, C_RULE, W } from 'lvgl.theme';
import { FONT_REG_13, FONT_REG_20, FONT_SEMI_21, IMAGE_BACKSPACE } from 'lvgl.assets';
import { box_new, icon_new, label_new, text_new, text_set } from 'lvgl.widget';
import { display_locale } from 'display-language';

const PIN_DIGITS = 6;
const ATTEMPTS = 5;
const WAIT_SECONDS = 30;

export function panel_lock(check_pin, grant_access, revoke_access, unlock, language) {
	const t = display_locale(language).t;
	const screen = lv.screen_create();
	screen.style({ bg_color: C_SCREEN, bg_opa: lv.OPA_COVER });
	screen.scrollable(false);
	const title = label_new(screen, FONT_SEMI_21, C_TXT, t('Display gesperrt'));
	title.set({ x: 0, y: 10, w: W });
	title.style({ text_align: lv.TEXT_ALIGN_CENTER });
	const status = text_new(screen, FONT_REG_13, C_TXT_DIM, '');
	status.obj.set({ x: 0, y: 39, w: W });
	status.obj.style({ text_align: lv.TEXT_ALIGN_CENTER });

	const dots = [];
	for (let i = 0; i < PIN_DIGITS; i++) {
		let dot = box_new(screen, C_SCREEN, 5);
		dot.set({ x: 105 + i * 20, y: 61, w: 10, h: 10 });
		dot.style({ border_color: C_RULE, border_width: 1 });
		push(dots, dot);
	}

	let shown = false;
	let entered = '';
	let attempts = 0;
	let retry_at = 0;
	let now = 0;

	function dots_update() {
		for (let i = 0; i < length(dots); i++) {
			let fill = i < length(entered);
			dots[i].style({ bg_color: fill ? C_TXT : C_SCREEN, border_color: fill ? C_TXT : C_RULE });
		}
	}

	function message(value, alert) {
		text_set(status, value);
		status.obj.style({ text_color: alert ? C_ALERT : C_TXT_DIM });
	}

	function tick(time) {
		now = time;
		if (!shown || retry_at == 0) return;
		if (now >= retry_at) {
			retry_at = 0;
			attempts = 0;
			message(t('Sechsstellige PIN eingeben'), false);
		} else {
			message(sprintf(t('Erneut versuchen in %d s'), max(1, int(retry_at - now + 0.999))), true);
		}
	}

	function keypress(key) {
		if (!shown || retry_at > now) return;
		message(t('Sechsstellige PIN eingeben'), false);
		if (key == null) {
			if (length(entered)) entered = substr(entered, 0, length(entered) - 1);
		} else {
			entered += key;
		}
		dots_update();
		if (length(entered) != PIN_DIGITS) return;
		let accepted = check_pin(entered);
		entered = '';
		dots_update();
		if (accepted && grant_access()) {
			shown = false;
			attempts = 0;
			unlock();
		} else if (accepted) {
			message(t('Entsperren fehlgeschlagen'), true);
		} else if (++attempts >= ATTEMPTS) {
			retry_at = now + WAIT_SECONDS;
			tick(now);
		} else {
			message(t('PIN ist falsch'), true);
		}
	}

	function hide() {
		revoke_access();
		shown = false;
		entered = '';
	}

	function show() {
		hide();
		shown = true;
		dots_update();
		message(t('Sechsstellige PIN eingeben'), false);
		tick(now);
		lv.screen_load(screen);
	}

	function key_new(col, row, digit) {
		let key = box_new(screen, C_SURFACE, 7);
		key.set({ x: 16 + col * 98, y: 80 + row * 38, w: 92, h: 34 });
		key.style({ bg_color: C_RAISED }, lv.PART_MAIN | lv.STATE_PRESSED);
		key.clickable(true);
		if (digit == null)
			icon_new(key, IMAGE_BACKSPACE, C_TXT_DIM).set({ align: lv.ALIGN_CENTER });
		else
			label_new(key, FONT_REG_20, C_TXT, digit).set({ align: lv.ALIGN_CENTER });
		key.on(lv.EVENT_CLICKED, () => keypress(digit));
	}

	for (let i = 0; i < 9; i++) key_new(i % 3, int(i / 3), sprintf('%d', i + 1));
	key_new(1, 3, '0');
	key_new(2, 3, null);
	return { hide, show, tick, keypress, visible: () => shown };
};
