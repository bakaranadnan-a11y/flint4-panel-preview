// SPDX-License-Identifier: GPL-2.0-only
// Flint 4 preview source, 2026-11-27. See NOTICE.md for upstream credits.
'use strict';

import * as lv from 'lv';
import { C_SCREEN, C_TXT, C_TXT_DIM } from 'lvgl.theme';
import { FONT_REG_20, FONT_THIN_112 } from 'lvgl.assets';
import { text_new, text_set } from 'lvgl.widget';

export function idle_display(main, api, now, guard) {
	let settings = api.settings;
	if (settings.idle_mode == 'never' && !guard) return null;

	let screen = lv.screen_create();
	screen.style({ bg_color: C_SCREEN, bg_opa: lv.OPA_COVER });
	screen.scrollable(false);
	let clock, marker;
	if (settings.idle_mode == 'clock') {
		clock = text_new(screen, FONT_THIN_112, C_TXT, '');
		clock.obj.set({ align: lv.ALIGN_CENTER, y: -6 });
		marker = text_new(screen, FONT_REG_20, C_TXT_DIM, '');
		marker.obj.set({ align: lv.ALIGN_BOTTOM_MID, y: -30 });
	}

	let delay = int(settings.idle_minutes) * 60;
	let deadline = now + delay;
	let backlight, awake_touch, idle = false, clock_due = 0;

	function reset(now) { deadline = now + delay; }

	function update_clock() {
		let t = localtime(time());
		let hour = t.hour;
		if (settings.clock_24h == '1') {
			text_set(clock, sprintf('%02d:%02d', hour, t.min));
		} else {
			text_set(clock, sprintf('%d:%02d', hour % 12 || 12, t.min));
			text_set(marker, hour >= 12 ? 'PM' : 'AM');
		}
	}

	function restore_light() {
		if (backlight != null && api.set_backlight(backlight))
			backlight = null;
	}

	function tick(now, pressed) {
		if (!idle) {
			if (pressed) reset(now);
			if (now < deadline) return;
			if (settings.idle_mode == 'never') {
				if (!guard.visible()) guard.show();
				reset(now);
				return;
			}
			guard?.hide();
			idle = true;
			awake_touch = false;
			clock_due = 0;
			if (!clock) {
				backlight = api.brightness()?.raw;
				if (backlight != null) api.set_backlight(0);
			}
			lv.screen_load(screen);
		}
		if (clock && now >= clock_due) {
			update_clock();
			clock_due = now + 1;
		}
		if (pressed) awake_touch = true;
		if (pressed || !awake_touch) return;
		// Consume both the press and release on the idle screen.
		if (guard) guard.show();
		else lv.screen_load(main);
		restore_light();
		idle = false;
		reset(now);
	}

	return { tick, reset, restore_light, active: () => idle };
};
