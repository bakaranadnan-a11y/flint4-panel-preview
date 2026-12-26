// SPDX-License-Identifier: GPL-2.0-only
'use strict';

import { CHART_POINTS, create_sampler } from '../runtime/shared/telemetry.uc';
import { read_settings, validate_settings } from '../runtime/shared/display-settings.uc';

function check(condition, message) {
	if (!condition) die(message + '\n');
}

const temperature = '/sys/class/thermal/thermal_zone0/';
const dsl = { up: true, device: 'eth2', l3_device: 'pppoe-wan' };
const zte = { up: true, device: 'eth1.3' };
const system = { memory: { available: 75, total: 100 }, root: { used: 15, total: 100 } };
const data = {
	'/proc/stat': 'cpu 10 0 10 100 0 0 0 0',
	[temperature + 'type']: 'cpu-thermal',
	[temperature + 'temp']: '48000'
};
const replies = { 'network.interface.wan': dsl, 'network.interface.secondwan': zte, system };
const sampler = create_sampler({ readfile: path => data[path], glob: () => [ temperature + 'type' ] },
	object => replies[object]);
const dsl_counters = '/sys/class/net/pppoe-wan/statistics/';
const zte_counters = '/sys/class/net/eth1.3/statistics/';

function measure(now, dsl_rx, dsl_tx, zte_rx, zte_tx) {
	const deltas = {
		[dsl_counters + 'rx_bytes']: dsl_rx, [dsl_counters + 'tx_bytes']: dsl_tx,
		[zte_counters + 'rx_bytes']: zte_rx, [zte_counters + 'tx_bytes']: zte_tx
	};
	for (let path in keys(deltas))
		data[path] = sprintf('%d', int(data[path] ?? '0') + deltas[path]);
	return sampler.sample(now);
}

const state = sampler.state;
check(measure(0, 0, 0, 0, 0), 'Both interfaces are readable');
check(state.rx[-1] == null && state.zte.rx[-1] == null, 'A first counter is not a rate');
measure(1, 10000000, 2000000, 3000000, 400000);
check(state.rx[-1] == 10000000 && state.tx[-1] == 2000000, 'DSL rates');
check(state.zte.rx[-1] == 3000000 && state.zte.tx[-1] == 400000, 'ZTE rates');
measure(2, 100000, 120000, 30000000, 4000000);
check(state.peaks.rx == 10000000 && state.zte.peaks.rx == 30000000, 'Independent peaks');
check(state.bucket < state.zte.bucket, 'Independent chart scales');
for (let seconds = 3; seconds <= 302; seconds++)
	measure(seconds, 100000, 120000, 300000, 400000);
check(state.peaks.rx == 100000 && state.peaks.tx == 120000, 'DSL peaks expire after five minutes');
check(state.zte.peaks.rx == 30000000 && state.zte.peaks.tx == 4000000, '5G retains its most recent peak');
measure(303, 100000, 120000, 300000, 400000);
check(state.zte.peaks.rx == 300000 && state.zte.peaks.tx == 400000, '5G peak expiration');
check(length(state.rx) == CHART_POINTS && length(state.zte.rx) == CHART_POINTS, 'Chart sizes');

zte.up = false;
check(measure(304, 500000, 600000, 700000, 800000), 'DSL remains readable without 5G');
check(state.zte.rx[-1] == null && state.zte.peaks.rx == null, 'Offline 5G has no measurements');
check(state.peaks.rx == 500000 && state.rx[-2] == 100000, '5G loss leaves DSL history intact');
zte.up = true;
measure(305, 100000, 120000, 300000, 400000);
check(state.zte.rx[-1] == null, '5G reconnect starts a new counter sample');
dsl.up = false;
check(measure(306, 100000, 120000, 300000, 400000), '5G remains readable without DSL');
check(state.rx[-1] == null && state.zte.rx[-1] == 300000, 'Rates stay with the selected link');

data[zte_counters + 'rx_bytes'] = '0';
measure(307, 0, 0, 0, 0);
check(state.zte.rx[-1] == null && state.zte.peaks.rx == null, 'Counter reset clears only the affected series');
zte.l3_device = 'pppoe-wan';
check(!measure(308, 0, 0, 300000, 400000), 'A different device cannot populate the 5G chart');

const previous = read_settings({ get_all: () => ({ brightness: '70', pages: [ 'weather', 'traffic', 'system' ] }) });
check(join(',', previous.pages) == 'traffic,weather,system', 'Existing selection remains valid in display order');
const enabled = validate_settings({ ...previous, pages: [ 'weather', 'traffic_5g', 'traffic' ] });
check(join(',', enabled?.pages) == 'traffic,traffic_5g,weather', '5G follows DSL even when enabled later');
const alone = validate_settings({ ...previous, pages: [ 'traffic_5g' ] });
check(join(',', alone?.pages) == 'traffic_5g', '5G is independently selectable');
check(validate_settings({ ...previous, pages: [ 'traffic_5g', 'traffic_5g' ] }) == null, 'Reject duplicated pages');
check(validate_settings({ ...previous, pages: [ 'traffic_5g', 'unknown' ] }) == null, 'Reject unknown pages');
print('Independent rates, peaks, disconnects, counter resets and page order passed.\n');
