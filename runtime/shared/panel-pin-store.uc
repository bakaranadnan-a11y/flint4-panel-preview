// SPDX-License-Identifier: GPL-2.0-only
// Flint 4 preview source, 2026-11-27. See NOTICE.md for upstream credits.
'use strict';

import { CONFIG, SECTION } from './display-settings.uc';

export const PIN_OPTION = 'pin_hash';
export const UNLOCK_FILE = '/var/lock/flint4-panel-unlocked';

export function valid_pin(pin) {
	return type(pin) == 'string' && length(pin) == 6 && !!match(pin, /^[0-9]{6}$/);
};

export function read_pin_hash(cursor) {
	return cursor.get(CONFIG, SECTION, PIN_OPTION);
};

function decode_hash(hash) {
	return type(hash) == 'string' ? match(hash, /^\$6\$([.\/0-9A-Za-z]{1,16})\$([.\/0-9A-Za-z]{86})$/) : null;
}

function hash_pin(pin, salt) {
	if (!valid_pin(pin)) return null;
	let fs = require('fs');
	let pipe = fs.pipe();
	if (!pipe) return null;
	let written = pipe[1].write(pin + '\n');
	pipe[1].close();
	let proc;
	if (written == 7) {
		// Only the inherited descriptor and the salt are in the command line.
		let args = salt ? ' -salt ' + salt : '';
		proc = fs.popen(sprintf('exec /usr/bin/openssl passwd -6 -stdin%s </proc/self/fd/%d 2>/dev/null',
			args, pipe[0].fileno()));
	}
	pipe[0].close();
	if (!proc) return null;
	let hash = trim(proc.read(160) ?? '');
	return proc.close() == 0 && decode_hash(hash) ? hash : null;
}

export function create_pin_hash(pin) {
	return hash_pin(pin, null);
};

export function verify_pin(pin, expected) {
	let parts = decode_hash(expected);
	let actual = parts && hash_pin(pin, parts[1]);
	if (!actual || length(actual) != length(expected)) return false;
	let diff = 0;
	for (let i = 0; i < length(expected); i++)
		diff |= ord(actual, i) ^ ord(expected, i);
	return diff == 0;
};
