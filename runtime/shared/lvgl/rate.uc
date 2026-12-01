// SPDX-License-Identifier: GPL-2.0-only
// Flint 4 preview source, 2026-11-27. See NOTICE.md for upstream credits.
'use strict';

/*
 * The one byte rate ladder. The traffic page and the idle screen each carried a
 * copy, differing only in whether they answered an array or an object.
 *
 * Safe to import from a page, like lib/weather.uc, only because it holds no
 * state. The loadfile() rule still stands for anything that does.
 */

const KB = 1000;
const MB = 1000000;
const GB = 1000000000;

/* Three significant digits at most, and truncated rather than rounded, so a
   reading never overstates the link. */
function number_fmt(value) {
	if (value >= 100)
		return sprintf('%d', int(value));

	return sprintf('%.1f', int(value * 10) / 10.0);
}

/**
 * rate_fmt - a byte rate as a value and a unit
 * @bytes: the rate in bytes per second
 *
 * Bytes, never bits: the kernel counters are bytes and so is the readout. The
 * rate is held in B/s rather than kB/s, because in kB/s everything under a
 * kilobyte a second floors to zero, which is most of what a quiet link does.
 *
 * Return: value with the matching decimal byte-rate unit.
 */
export function rate_fmt(bytes) {
	if (bytes >= GB)
		return { value: number_fmt(bytes / (GB * 1.0)), unit: 'GB/s' };

	if (bytes >= MB)
		return { value: number_fmt(bytes / (MB * 1.0)), unit: 'MB/s' };
	if (bytes >= KB)
		return { value: number_fmt(bytes / (KB * 1.0)), unit: 'kB/s' };
	return { value: sprintf('%d', int(bytes)), unit: 'B/s' };
};

/* The UPLINK screen uses decimal megabits at every speed. */
export function mbit_fmt(bytes, decimal) {
	let megabits = bytes * 8.0 / MB;
	if (megabits > 0 && megabits < 0.001)
		return replace('<0.001', '.', decimal ?? ',');
	return replace(sprintf(megabits > 0 && megabits < 1 ? '%.3f' : '%.2f', megabits), '.', decimal ?? ',');
};
