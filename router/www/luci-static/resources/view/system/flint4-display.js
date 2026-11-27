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
			'aria-label': _('Aktive Seiten'),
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
		invalid: _('Prüfe Helligkeit, Wartezeit, Wetterort, Koordinaten und Seitenauswahl.'),
		pin_invalid: _('Gib in beide Felder dieselbe sechsstellige PIN ein.'),
		busy: _('Die Anzeige wechselt gerade. Versuche es in einem Moment erneut.'),
		save_failed: _('Die Änderungen konnten nicht übernommen werden. Die bisherigen Einstellungen wurden wiederhergestellt.'),
		restore_failed: _('Die Einstellungen konnten nicht vollständig wiederhergestellt werden. Prüfe die Anzeige am Router.')
	};
	if (reply?.status !== 'ok')
		throw new Error(messages[reply?.status] || _('Die Display-Einstellungen konnten nicht geladen werden.'));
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
		}, _('Display (Flint 4)'), _('Einstellungen für die Live-Anzeige und ihr Verhalten im Ruhezustand.'));
		const section = map.section(form.NamedSection, 'settings', 'panel');
		section.tab('display', _('Anzeige'));
		section.tab('idle', _('Ruhezustand'));
		section.tab('lock', _('PIN-Sperre'));
		section.tab('weather', _('Wetter'));
		section.tab('pages', _('Seiten'));

		let o = section.taboption('display', form.Value, 'brightness', _('Helligkeit (%)'));
		o.datatype = 'range(10,100)';
		o.rmempty = false;

		o = section.taboption('display', form.ListValue, 'background', _('Hintergrund'));
		o.value('default', _('Wie bisher (Netzwerkpfad und Wetterfarben)'));
		o.value('0', _('Schwarz'));
		o.value('1', _('Senkrechte Linien'));
		o.value('2', _('Waagerechte Linien'));
		o.value('3', _('Senkrechte Wellen'));
		o.value('4', _('Waagerechte Wellen'));
		o.value('5', _('Steile diagonale Linien'));
		o.value('6', _('Flache diagonale Linien'));
		o.value('7', _('Steile diagonale Wellen'));
		o.value('8', _('Flache diagonale Wellen'));
		o.rmempty = false;

		o = section.taboption('display', form.Flag, 'scroll', _('Seiten durch Wischen wechseln'),
			_('Bei ausgeschalteter Option erscheinen auf dem Display die Tasten „Zurück“ und „Weiter“.'));
		o.rmempty = false;

		o = section.taboption('idle', form.ListValue, 'idle_mode', _('Verhalten bei Inaktivität'));
		o.value('never', _('Anzeige eingeschaltet lassen'));
		o.value('clock', _('Uhr anzeigen'));
		o.value('blank', _('Bildschirm ausschalten'));
		o.rmempty = false;

		o = section.taboption('idle', form.Value, 'idle_minutes', _('Wartezeit (Minuten)'));
		o.datatype = 'range(1,30)';
		o.rmempty = false;

		o = section.taboption('idle', form.Flag, 'clock_24h', _('24-Stunden-Uhr'));
		o.rmempty = false;

		o = section.taboption('lock', form.DummyValue, 'pin_enabled', _('PIN-Sperre'),
			_('Schützt die Live-Anzeige beim Start und nach der im Ruhezustand eingestellten Wartezeit.'));
		o.cfgvalue = () => map.data.get('json', 'settings', 'pin_enabled') === '1' ? _('Aktiv') : _('Aus');

		o = section.taboption('lock', form.ListValue, 'pin_action', _('PIN verwalten'));
		o.value('keep', _('Einstellung beibehalten'));
		o.value('set', _('PIN setzen oder ändern'));
		o.value('remove', _('PIN-Sperre ausschalten'));
		o.default = 'keep';

		for (const [ field, label ] of [
			[ 'new_pin', _('Neue PIN') ], [ 'confirm_pin', _('PIN wiederholen') ]
		]) {
			o = section.taboption('lock', form.Value, field, label);
			o.password = true;
			o.depends('pin_action', 'set');
			o.rmempty = false;
			o.validate = (sectionId, value) => /^[0-9]{6}$/.test(value) || _('Genau sechs Ziffern eingeben.');
		}

		o = section.taboption('weather', form.Value, 'city', _('Wetterort'),
			_('Der Ortsname erscheint auf dem Display. Die Wetterdaten werden für die Koordinaten abgerufen.'));
		o.rmempty = false;

		o = section.taboption('weather', form.Value, 'latitude', _('Breitengrad'), _('Dezimalzahl mit Punkt, z. B. 52.52000.'));
		o.datatype = 'range(-90,90)';
		o.rmempty = false;

		o = section.taboption('weather', form.Value, 'longitude', _('Längengrad'), _('Dezimalzahl mit Punkt, z. B. 13.40500.'));
		o.datatype = 'range(-180,180)';
		o.rmempty = false;

		o = section.taboption('pages', PageSelection, 'pages', _('Aktive Seiten'),
			_('Mindestens eine Seite auswählen.'));
		o.value('traffic', _('UPLINK'));
		o.value('weather', _('Wetter'));
		o.value('wifi', _('WLAN / WPS'));
		o.value('qrcodes', _('WLAN-QR-Codes'));
		o.value('clients', _('Verbundene Geräte'));
		o.value('interfaces', _('Schnittstellen'));
		o.value('ports', _('Netzwerkbuchsen'));
		o.value('system', _('System'));
		o.value('router', _('Router'));
		o.value('brightness', _('Helligkeit'));
		o.value('reboot', _('Neustart'));
		o.value('colours', _('Farben'));
		o.value('fonts', _('Schrift'));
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
		}).then(() => ui.addNotification(null, E('p', {}, _('Display-Einstellungen gespeichert.')), 'success'));
	}
});
