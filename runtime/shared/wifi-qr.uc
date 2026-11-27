// SPDX-License-Identifier: GPL-2.0-only
// Flint 4 preview source, 2026-11-27. See NOTICE.md for upstream credits.
'use strict';

const SPECIAL = [ '\\', ';', ',', ':', '"' ];

function escaped(value) {
	let out = value ?? '';

	for (let ch in SPECIAL)
		out = replace(out, ch, '\\' + ch);

	return out;
}

function auth_of(security) {
	if (security == 'Open' || security == 'OWE')
		return 'nopass';
	if (security == 'WEP')
		return 'WEP';
	if (security == 'WPA3')
		return 'SAE';

	return 'WPA';
}

/**
 * qr_payload - build the WIFI: join string a phone camera reads
 * @net: a network from state.networks, carrying ssid, key, security and hidden
 *
 * Return: the payload string.
 */
export function qr_payload(net) {
	let auth = auth_of(net.security);
	let out = sprintf('WIFI:T:%s;S:%s;', auth, escaped(net.ssid));

	if (auth != 'nopass')
		out += sprintf('P:%s;', escaped(net.key));

	if (net.hidden)
		out += 'H:true;';

	return out + ';';
};
