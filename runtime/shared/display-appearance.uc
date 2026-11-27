// SPDX-License-Identifier: GPL-2.0-only
// Flint 4 preview source, 2026-11-27. See NOTICE.md for upstream credits.
'use strict';

export const PALETTES = {
	standard: { label: 'Standard', screen: 0x000000, surface: 0x1c1c1e, raised: 0x2c2c2e,
		action: 0x0a84ff, series: 0x0a6cff, series_alt: 0x64d2ff, download: 0xc8f031, upload: 0x9a7cf2 },
	ocean: { label: 'Ozean', screen: 0x07151d, surface: 0x142e3c, raised: 0x22495a,
		action: 0x72d7f7, series: 0x48bee9, series_alt: 0x8be6c6, download: 0x45d6ed, upload: 0x8be6ae },
	amber: { label: 'Bernstein', screen: 0x1a1009, surface: 0x39291e, raised: 0x523625,
		action: 0xffce77, series: 0xffac51, series_alt: 0xffd78b, download: 0xffc35b, upload: 0xf497af },
	violet: { label: 'Violett', screen: 0x130e20, surface: 0x2c223c, raised: 0x433352,
		action: 0xd0acff, series: 0xb596f9, series_alt: 0xeeaefa, download: 0xbda6fc, upload: 0xf48cc8 }
};

export const FONT_PROFILES = { standard: 'Standard', bold: 'Kräftig', large: 'Größer' };
export const APPEARANCE_CHOICES = { colour_palette: PALETTES, font_profile: FONT_PROFILES };

export function appearance_options(values) {
	return {
		colour_palette: PALETTES[values?.colour_palette] ? values.colour_palette : 'standard',
		font_profile: FONT_PROFILES[values?.font_profile] ? values.font_profile : 'standard'
	};
};
