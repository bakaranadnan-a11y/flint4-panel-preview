// SPDX-License-Identifier: GPL-2.0-only
// Flint 4 preview source, 2026-11-27. See NOTICE.md for upstream credits.
'use strict';

export const CHART_POINTS = 28;
export const UPLINK_DEVICE = 'pppoe-wan';
const PEAK_WINDOW_SECONDS = 300;
const RATE_BUCKETS = [ 2000, 10000, 50000, 250000, 1000000, 5000000,
		       25000000, 125000000, 312500000, 1250000000 ];

export function monotonic() {
	let now = clock(true);
	return now[0] + now[1] / 1000000000.0;
};

function blank_history() {
	let points = [];
	for (let i = 0; i < CHART_POINTS; i++)
		push(points, null);
	return points;
}

function uplink_state() {
	return {
		device: null, bucket: RATE_BUCKETS[0],
		rx: blank_history(), tx: blank_history(), peaks: { rx: null, tx: null }
	};
}

function percentage(part, total) {
	if (part == null || total == null || total <= 0)
		return null;
	return int(min(100, max(0, part * 100.0 / total)) + 0.5);
}

export function create_sampler(files, bus_call) {
	const state = {
		cpu: null, mem: null, flash: null, temp: null, ...uplink_state(), zte: uplink_state()
	};
	let previous_cpu;

	function read(path) {
		let text = files.readfile(path);
		return type(text) == 'string' ? trim(text) : null;
	}

	function integer_file(path, signed) {
		let text = read(path);
		let pattern = signed ? /^-?[0-9]+$/ : /^[0-9]+$/;
		return text != null && match(text, pattern) ? int(text) : null;
	}

	const sensors = filter(files.glob('/sys/class/thermal/thermal_zone*/type') ?? [],
		path => match(read(path) ?? '', /^cpu(-[0-9]+)?-thermal$/));

	function read_cpu() {
		let raw = read('/proc/stat');
		if (raw == null)
			return null;
		let fields = split(replace(split(raw, '\n')[0], /[ \t]+/g, ' '), ' ');
		if (fields[0] != 'cpu' || length(fields) < 9)
			return null;
		let total = 0;
		/* The first eight counters exclude guest fields already counted in user/nice. */
		for (let i = 1; i <= 8; i++) {
			if (!match(fields[i], /^[0-9]+$/))
				return null;
			total += int(fields[i]);
		}
		let idle = int(fields[4]) + int(fields[5]);
		return { total, busy: total - idle };
	}

	function read_system() {
		let current = read_cpu();
		state.cpu = current && previous_cpu
			? percentage(current.busy - previous_cpu.busy, current.total - previous_cpu.total)
			: null;
		previous_cpu = current;

		let info = bus_call('system', 'info');
		let mem = info?.memory;
		let root = info?.root;
		state.mem = mem?.available != null ? percentage(mem.total - mem.available, mem.total) : null;
		state.flash = percentage(root?.used, root?.total);
		let hottest = null;
		for (let path in sensors) {
			let temp = integer_file(replace(path, /\/type$/, '/temp'), true);
			if (temp != null)
				hottest = hottest == null ? temp : max(hottest, temp);
		}
		state.temp = hottest == null ? null : int(hottest / 1000.0 + (hottest < 0 ? -0.5 : 0.5));
		return current != null;
	}

	function uplink_sampler(metrics, network, expected_device) {
		const object = 'network.interface.' + network;
		let previous;
		let peak_samples = [];

		function clear_history() {
			metrics.rx = blank_history();
			metrics.tx = blank_history();
			peak_samples = [];
		}

		function update_peaks(now) {
			let rx = metrics.rx[-1], tx = metrics.tx[-1];
			if (rx != null && tx != null)
				push(peak_samples, { now, rx, tx });
			while (length(peak_samples) && peak_samples[0].now < now - PEAK_WINDOW_SECONDS)
				shift(peak_samples);

			let peak_rx = null, peak_tx = null;
			for (let sample in peak_samples) {
				peak_rx = max(peak_rx ?? 0, sample.rx);
				peak_tx = max(peak_tx ?? 0, sample.tx);
			}
			metrics.peaks = { rx: peak_rx, tx: peak_tx };
		}

		return function(now) {
			let status = bus_call(object, 'status');
			let device = status?.up && (status.l3_device ?? status.device) == expected_device
				? expected_device : null;
			if (device != metrics.device) {
				metrics.device = device;
				clear_history();
				previous = null;
			}
			let path = device ? '/sys/class/net/' + device + '/statistics/' : null;
			let rx = path ? integer_file(path + 'rx_bytes', false) : null;
			let tx = path ? integer_file(path + 'tx_bytes', false) : null;
			let current = rx != null && tx != null ? { rx, tx, now } : null;
			let elapsed = current && previous ? now - previous.now : 0;
			let reset = current && previous && (rx < previous.rx || tx < previous.tx);
			if (reset)
				clear_history();
			for (let key in [ 'rx', 'tx' ]) {
				shift(metrics[key]);
				push(metrics[key], elapsed > 0 && !reset
					? int((current[key] - previous[key]) / elapsed) : null);
			}
			previous = current;
			update_peaks(now);

			let peak = 0;
			for (let value in [ ...metrics.rx, ...metrics.tx ])
				if (value != null && value > peak)
					peak = value;
			metrics.bucket = RATE_BUCKETS[-1];
			for (let bucket in RATE_BUCKETS) {
				if (peak <= bucket) {
					metrics.bucket = bucket;
					break;
				}
			}
			return current != null;
		};
	}

	const read_dsl = uplink_sampler(state, 'wan', UPLINK_DEVICE);
	const read_zte = uplink_sampler(state.zte, 'secondwan', 'eth1.3');

	function sample(now) {
		let dsl = read_dsl(now);
		let zte = read_zte(now);
		let cpu = read_system();
		return (dsl || zte) && cpu && state.mem != null && state.flash != null && state.temp != null;
	}

	return { state, sample };
};

export function router_sampler(fs, ubus) {
	let connection;
	return create_sampler(fs, (object, method) => {
		try {
			connection ??= ubus.connect(null, 1);
			let reply = connection?.call({ object, method });
			if (object == 'system' && reply == null)
				connection = null;
			return reply;
		}
		catch (error) {
			connection = null;
			return null;
		}
	});
};
