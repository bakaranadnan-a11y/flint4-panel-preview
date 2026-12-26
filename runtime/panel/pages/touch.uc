// SPDX-License-Identifier: GPL-2.0-only
// Flint 4 preview source, 2026-12-26. See NOTICE.md for upstream credits.
'use strict';

import * as lv from 'lv';
import { W, C_TXT, C_TXT_DIM, C_RULE, C_SERIES, TRACK_SPACE } from 'lvgl.theme';
import { FONT_LIGHT_27, FONT_REG_13, FONT_SEMI_15 } from 'lvgl.assets';
import { box_new, label_new, outline_new, text_new, text_set } from 'lvgl.widget';

const AREA_H = 214;
const MARK = 14;
const INSET = 6;
const SPOT = 14;

function build(parent, ctx) {
	const t = ctx.locale.t;

	function centered(font, colour, label, y) {
		let entry = text_new(parent, font, colour, label);
		entry.obj.set({ x: 0, y, w: W });
		entry.obj.style({ text_align: lv.TEXT_ALIGN_CENTER });
		return entry;
	}

	for (let x in [ INSET, W - MARK - INSET ])
		for (let y in [ INSET, AREA_H - MARK - INSET ])
			outline_new(parent, C_RULE).set({ x, y, w: MARK, h: MARK });

	centered(FONT_SEMI_15, C_TXT, t('Touch-Test'), 40);
	const x_value = text_new(parent, FONT_LIGHT_27, C_TXT, '-');
	const y_value = text_new(parent, FONT_LIGHT_27, C_TXT, '-');
	for (let axis in [ [ 'X', x_value, 70 ], [ 'Y', y_value, 170 ] ]) {
		label_new(parent, FONT_REG_13, C_TXT_DIM, axis[0]).set({ x: axis[2], y: 101 });
		axis[1].obj.set({ x: axis[2] + 20, y: 93, w: 70 });
		axis[1].obj.style({ text_letter_space: TRACK_SPACE });
	}
	centered(FONT_REG_13, C_TXT_DIM, t('Ecken antippen und Werte vergleichen'), 145);

	const spot = box_new(parent, C_SERIES, SPOT);
	spot.set({ x: 0, y: 0, w: SPOT, h: SPOT });
	spot.hidden(true);

	return {
		// Show the coordinates LVGL uses, after rotation and calibration.
		// Keep the last reading visible after the finger is lifted.
		animate: function() {
			let point = ctx.touch_point();
			let pressed = !!point?.pressed;
			if (pressed) {
				text_set(x_value, sprintf('%d', point.x));
				text_set(y_value, sprintf('%d', point.y));
				spot.set({ x: point.x - int(SPOT / 2), y: point.y - int(SPOT / 2) });
			}
			spot.hidden(!pressed);
		},
		leave: () => spot.hidden(true)
	};
}

export { build };
