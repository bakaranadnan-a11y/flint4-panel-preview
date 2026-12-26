'use strict';
'require view';
'require form';
'require rpc';
'require ui';

const getSettings = rpc.declare({ object: 'flint4.display', method: 'get' });
const saveSettings = rpc.declare({ object: 'flint4.display', method: 'save', params: [ 'settings' ] });

const PageSelection = form.MultiValue.extend({
	renderWidget(sectionId, optionIndex, value) {
		const selected = new Set(L.toArray(value));
		const disabled = this.readonly ?? this.map.readonly;
		return E('div', {
			id: this.cbid(sectionId),
			role: 'group',
			'aria-label': _('Enabled pages'),
			style: 'display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,11rem),1fr));gap:.25rem 1rem;max-width:38rem'
		}, this.keylist.map((page, index) => E('label', {
			style: 'display:flex;align-items:center;gap:.55rem;min-height:2rem'
		}, [
			E('input', {
				type: 'checkbox',
				value: page,
				checked: selected.has(page) ? '' : null,
				disabled: disabled ? '' : null
			}),
			E('span', {}, [ this.vallist[index] ])
		])));
	},

	formvalue(sectionId) {
		const group = this.map.findElement('id', this.cbid(sectionId));
		const checked = group?.querySelectorAll('input:checked');
		return checked?.length ? Array.from(checked, input => input.value) : null;
	}
});

function checkReply(reply) {
	const messages = {
		invalid: _('Check the display language, brightness, idle timeout, weather location, coordinates and page selection.'),
		pin_invalid: _('Enter the same six-digit PIN in both fields.'),
		busy: _('The display is switching. Try again in a moment.'),
		save_failed: _('Could not apply the changes. The previous settings were restored.'),
		restore_failed: _('Could not fully restore the settings. Check the router display.')
	};
	if (reply?.status !== 'ok')
		throw new Error(messages[reply?.status] || _('Could not load the display settings.'));
	return reply.settings;
}

function equalValue(key, value, loaded) {
	if (key === 'pages')
		return Array.isArray(value) && Array.isArray(loaded) &&
			value.length === loaded.length && value.every(page => loaded.includes(page));
	return value === loaded;
}

return view.extend({
	load() {
		return getSettings().then(checkReply);
	},

	render(settings) {
		this.loadedSettings = { ...settings, pages: settings.pages.slice() };
		const map = this.displayMap = new form.JSONMap({
			settings: Object.assign({ '.type': 'panel' }, settings)
		}, _('Display (Flint 4)'), _('Configure the live display and how it behaves when idle.'));
		const section = map.section(form.NamedSection, 'settings', 'panel');
		section.tab('display', _('Screen'));
		section.tab('idle', _('Idle'));
		section.tab('lock', _('PIN lock'));
		section.tab('weather', _('Weather'));
		section.tab('pages', _('Pages'));

		let o = section.taboption('display', form.Value, 'brightness', _('Brightness (%)'));
		o.datatype = 'range(10,100)';
		o.rmempty = false;

		o = section.taboption('display', form.ListValue, 'language', _('Display language'),
			_('Language used on the Flint 4 touchscreen.'));
		o.value('de', 'Deutsch');
		o.value('en', 'English');
		o.default = 'de';
		o.rmempty = false;

		o = section.taboption('display', form.ListValue, 'background', _('Background'));
		o.value('default', _('Default (network grid and weather colours)'));
		o.value('0', _('Black'));
		o.value('1', _('Vertical lines'));
		o.value('2', _('Horizontal lines'));
		o.value('3', _('Vertical waves'));
		o.value('4', _('Horizontal waves'));
		o.value('5', _('Steep diagonal lines'));
		o.value('6', _('Shallow diagonal lines'));
		o.value('7', _('Steep diagonal waves'));
		o.value('8', _('Shallow diagonal waves'));
		o.rmempty = false;

		o = section.taboption('display', form.Flag, 'scroll', _('Swipe to change pages'),
			_('When disabled, Back and Next buttons appear on the touchscreen.'));
		o.rmempty = false;

		o = section.taboption('idle', form.ListValue, 'idle_mode', _('When idle'));
		o.value('never', _('Keep the screen on'));
		o.value('clock', _('Show the clock'));
		o.value('blank', _('Turn off the screen'));
		o.rmempty = false;

		o = section.taboption('idle', form.Value, 'idle_minutes', _('Idle timeout (minutes)'));
		o.datatype = 'range(1,30)';
		o.rmempty = false;

		o = section.taboption('idle', form.Flag, 'clock_24h', _('24-hour clock'));
		o.rmempty = false;

		o = section.taboption('lock', form.DummyValue, 'pin_enabled', _('PIN lock'),
			_('Locks the live display at startup and after the configured idle timeout.'));
		o.cfgvalue = () => map.data.get('json', 'settings', 'pin_enabled') === '1' ? _('Active') : _('Off');

		o = section.taboption('lock', form.ListValue, 'pin_action', _('Manage PIN'));
		o.value('keep', _('Keep current setting'));
		o.value('set', _('Set or change PIN'));
		o.value('remove', _('Disable the PIN lock'));
		o.default = 'keep';

		for (const [ field, label ] of [
			[ 'new_pin', _('New PIN') ], [ 'confirm_pin', _('Confirm PIN') ]
		]) {
			o = section.taboption('lock', form.Value, field, label);
			o.password = true;
			o.depends('pin_action', 'set');
			o.rmempty = false;
			o.validate = (sectionId, value) => /^[0-9]{6}$/.test(value) || _('Enter exactly six digits.');
		}

		o = section.taboption('weather', form.Value, 'city', _('Weather location'),
			_('The location name appears on the touchscreen. The coordinates are used to fetch weather data.'));
		o.rmempty = false;

		o = section.taboption('weather', form.Value, 'latitude', _('Latitude'), _('Enter a decimal number with a dot, e.g. 52.52000.'));
		o.datatype = 'range(-90,90)';
		o.rmempty = false;

		o = section.taboption('weather', form.Value, 'longitude', _('Longitude'), _('Enter a decimal number with a dot, e.g. 13.40500.'));
		o.datatype = 'range(-180,180)';
		o.rmempty = false;

		o = section.taboption('pages', PageSelection, 'pages', _('Enabled pages'),
			_('Select at least one page.'));
		o.value('traffic', _('UPLINK (DSL)'));
		o.value('traffic_5g', _('UPLINK (ZTE 5G)'));
		o.value('weather', _('Weather'));
		o.value('wifi', _('Wi-Fi / WPS'));
		o.value('qrcodes', _('Wi-Fi QR codes'));
		o.value('clients', _('Connected devices'));
		o.value('interfaces', _('Network interfaces'));
		o.value('ports', _('Ethernet ports'));
		o.value('system', _('System'));
		o.value('router', _('Router'));
		o.value('brightness', _('Brightness'));
		o.value('reboot', _('Router reboot'));
		o.value('colours', _('Colours'));
		o.value('fonts', _('Fonts'));
		o.rmempty = false;

		o = section.taboption('pages', form.Flag, 'test_pages', _('Diagnostic pages'),
			_('Adds the touch, fonts and colours test pages after the enabled pages.'));
		o.rmempty = false;

		return map.render();
	},

	handleSaveApply: null,

	handleSave() {
		const map = this.displayMap;
		return map.save(() => {
			const fields = map.data.get('json', 'settings');
			const changes = Object.fromEntries(Object.entries(fields).filter(([ key, value ]) =>
				!key.startsWith('.') && key !== 'pin_enabled' && !equalValue(key, value, this.loadedSettings[key])));
			return saveSettings(JSON.stringify({ changes })).then(reply => {
				const saved = checkReply(reply);
				this.loadedSettings = { ...saved, pages: saved.pages.slice() };
				for (const key of [ 'pin_action', 'new_pin', 'confirm_pin' ])
					map.data.unset('json', 'settings', key);
				for (const [ key, value ] of Object.entries(saved))
					map.data.set('json', 'settings', key, value);
			});
		}).then(() => ui.addNotification(null, E('p', {}, _('Display settings saved.')), 'success'));
	}
});
