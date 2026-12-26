// SPDX-License-Identifier: GPL-2.0-only
// Flint 4 preview source, 2026-11-27. See NOTICE.md for upstream credits.
'use strict';

import { APPEARANCE_CHOICES, appearance_options } from './display-appearance.uc';

export const CONFIG = 'flint4-panel-live';
export const SECTION = 'settings';
export const BACKLIGHT = '/sys/class/backlight/backlight/';
export const DEFAULT_PAGES = [ 'traffic', 'weather', 'wifi', 'qrcodes', 'clients',
	'interfaces', 'ports', 'system', 'router', 'brightness', 'reboot' ];
export const AVAILABLE_PAGES = [ 'traffic', 'traffic_5g', ...slice(DEFAULT_PAGES, 1), 'colours', 'fonts' ];
export const TEST_PAGES = [ 'touch', 'fonts', 'colours' ];
export const PATTERNS = [
	'bg-1-vert-lines', 'bg-2-horiz-lines', 'bg-3-vert-waves', 'bg-4-horiz-waves',
	'bg-5-diag-steep', 'bg-6-diag-shallow', 'bg-7-diag-waves-steep',
	'bg-8-diag-waves-shallow'
];

const IMAGES = [ 'default', '0', ...map(PATTERNS, (name, i) => sprintf('%d', i + 1)) ];
const LANGUAGES = [ 'de', 'en' ];
const DEFAULT_LANGUAGE = 'de';
const IDLE_MODES = [ 'never', 'clock', 'blank' ];
const FLAGS = [ '0', '1' ];
const DISPLAY_LOCK = '/var/lock/flint4-display.lock';

function whole(value, low, high) {
	return type(value) == 'string' && match(value, /^[0-9]{1,3}$/) &&
		+value >= low && +value <= high ? sprintf('%d', +value) : null;
}

function choice(value, options) {
	return index(options, value) >= 0 ? value : null;
}

function coordinate(value, limit) {
	return type(value) == 'string' && match(value, /^-?[0-9]{1,3}([.][0-9]{1,8})?$/) &&
		+value >= -limit && +value <= limit ? value : null;
}

function city_name(value) {
	let city = type(value) == 'string' ? trim(value) : '';
	return length(city) > 0 && length(city) <= 80 && !match(city, /[[:cntrl:]]/) ? city : null;
}

function selected_pages(values) {
	const selected = type(values) == 'array' ? values : [ values ];
	return filter(AVAILABLE_PAGES, name => index(selected, name) >= 0);
}

export function read_settings(cursor) {
	let cfg = cursor.get_all(CONFIG, SECTION) ?? {};
	let pages = selected_pages(cfg.pages);
	return {
		brightness: whole(cfg.brightness, 10, 100),
		background: choice(cfg.background, IMAGES) ?? 'default',
		language: choice(cfg.language, LANGUAGES) ?? DEFAULT_LANGUAGE,
		idle_mode: choice(cfg.idle_mode, IDLE_MODES) ?? 'never',
		idle_minutes: whole(cfg.idle_minutes, 1, 30) ?? '5',
		clock_24h: choice(cfg.clock_24h, FLAGS) ?? '1',
		scroll: choice(cfg.scroll, FLAGS) ?? '1',
		city: city_name(cfg.city) ?? 'Berlin',
		latitude: coordinate(cfg.latitude, 90) ?? '52.52000',
		longitude: coordinate(cfg.longitude, 180) ?? '13.40500',
		test_pages: choice(cfg.test_pages, FLAGS) ?? '0',
		pages: length(pages) ? pages : DEFAULT_PAGES
	};
};

// Diagnostic pages follow the selected pages without changing the saved selection.
export function visible_pages(settings) {
	return settings.test_pages != '1' ? settings.pages :
		[ ...settings.pages, ...filter(TEST_PAGES, name => index(settings.pages, name) < 0) ];
};

export function validate_settings(input) {
	if (type(input) != 'object') return null;
	let pages = selected_pages(input.pages);
	if (type(input.pages) != 'array' || !length(pages) || length(pages) != length(input.pages))
		return null;
	let settings = {
		brightness: whole(input.brightness, 10, 100),
		background: choice(input.background, IMAGES),
		language: choice(input.language, LANGUAGES),
		idle_mode: choice(input.idle_mode, IDLE_MODES),
		idle_minutes: whole(input.idle_minutes, 1, 30),
		clock_24h: choice(input.clock_24h, FLAGS),
		scroll: choice(input.scroll, FLAGS),
		city: city_name(input.city),
		latitude: coordinate(input.latitude, 90),
		longitude: coordinate(input.longitude, 180),
		test_pages: choice(input.test_pages, FLAGS),
		pages
	};
	for (let key in keys(settings)) {
		if (settings[key] == null) return null;
	}
	return settings;
};

export function read_brightness(fs) {
	let maximum = int(trim(fs.readfile(BACKLIGHT + 'max_brightness') ?? ''));
	let raw = trim(fs.readfile(BACKLIGHT + 'brightness') ?? '');
	return maximum > 0 && raw != '' ?
		{ maximum, raw: int(raw), percent: int((int(raw) * 100 + maximum / 2) / maximum) } : null;
};

export function read_appearance(cursor) {
	return appearance_options(cursor.get_all(CONFIG, SECTION));
};

export function save_appearance(fs, uci, key, value) {
	if (type(value) != 'string' || index(keys(APPEARANCE_CHOICES[key] ?? {}), value) < 0)
		return 'failed';
	let lock = fs.open(DISPLAY_LOCK, 'a+e', 0o600);
	if (!lock || !lock.lock('xn')) {
		lock?.close();
		return 'busy';
	}
	let status = 'failed';
	let directory;
	try {
		directory = fs.mkdtemp('/tmp/flint4-display-style-XXXXXX');
		if (directory) {
			let cursor = uci.cursor('/etc/config', directory);
			if (read_appearance(cursor)[key] == value ||
			    (cursor.set(CONFIG, SECTION, key, value) && cursor.commit(CONFIG)))
				status = 'ok';
		}
	} catch (error) {
		status = 'failed';
	}
	if (directory) {
		fs.unlink(directory + '/' + CONFIG);
		fs.rmdir(directory);
	}
	lock.close();
	return status;
};
