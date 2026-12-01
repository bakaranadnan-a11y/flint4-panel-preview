// SPDX-License-Identifier: GPL-2.0-only
// Flint 4 preview source, 2026-11-27. See NOTICE.md for upstream credits.
'use strict';

import { W, C_SCREEN, C_SURFACE, C_TXT, C_TXT_DIM, C_RULE, C_SERIES, C_SERIES_ALT,
	C_ACTION, C_OK, C_ALERT, C_UPLINK_DOWN, C_UPLINK_UP } from 'lvgl.theme';
import { FONT_REG_11 } from 'lvgl.assets';
import { header_new, box_new, label_new } from 'lvgl.widget';
import { PALETTES } from 'display-appearance';
import { appearance_editor } from 'appearance-editor';

function details(parent, locale) {
	const swatches = [
		[ C_SCREEN, 'Hintergrund' ], [ C_SURFACE, 'Fläche' ], [ C_RULE, 'Trennlinie' ],
		[ C_TXT, 'Text' ], [ C_TXT_DIM, 'Text gedimmt' ], [ C_ACTION, 'Aktion' ],
		[ C_UPLINK_DOWN, 'Download' ], [ C_UPLINK_UP, 'Upload' ], [ C_OK, 'Aktiv' ],
		[ C_SERIES, 'Messreihe 1' ], [ C_SERIES_ALT, 'Messreihe 2' ], [ C_ALERT, 'Fehler' ]
	];
	header_new(parent, locale.t('Farben'), false, null);
	const width = int((W - 36) / 3);
	for (let i = 0; i < length(swatches); i++) {
		let colour = swatches[i][0], name = swatches[i][1];
		let x = 12 + (i % 3) * (width + 6);
		let y = 45 + int(i / 3) * 43;
		let swatch = box_new(parent, colour, 4);
		swatch.set({ x, y, w: width, h: 17 });
		swatch.style({ border_color: C_RULE, border_width: 1 });
		label_new(parent, FONT_REG_11, C_TXT, locale.t(name)).set({ x, y: y + 18 });
		label_new(parent, FONT_REG_11, C_TXT_DIM, sprintf('#%06X', colour)).set({ x, y: y + 30 });
	}
}

function sample(parent, locale) {
	const columns = [
		[ 'screen', 'Grundfarbe' ], [ 'action', 'Akzent' ],
		[ 'download', 'Download' ], [ 'upload', 'Upload' ]
	];
	let swatches = [];
	for (let i = 0; i < length(columns); i++) {
		let x = 12 + i * 75;
		let swatch = box_new(parent, C_SURFACE, 4);
		swatch.set({ x, y: 98, w: 70, h: 25 });
		swatch.style({ border_width: 1, border_color: C_RULE });
		label_new(parent, FONT_REG_11, C_TXT, locale.t(columns[i][1])).set({ x, y: 126 });
		push(swatches, swatch);
	}
	return key => {
		for (let i = 0; i < length(swatches); i++)
			swatches[i].style({ bg_color: PALETTES[key][columns[i][0]] });
	};
}

function build(parent, ctx) {
	return appearance_editor(parent, {
		title: 'Farben', locale: ctx.locale, options: PALETTES, label: palette => palette.label,
		current: ctx.appearance.colour_palette, sample, details,
		save: key => ctx.save_appearance('colour_palette', key)
	});
}

export { build };
