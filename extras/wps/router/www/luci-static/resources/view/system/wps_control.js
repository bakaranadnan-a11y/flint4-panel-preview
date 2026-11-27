'use strict';
'require view';
'require rpc';
'require ui';
'require poll';

var wps = {
    ra0: {
        start: rpc.declare({ object: 'hostapd.ra0', method: 'wps_start' }),
        stop: rpc.declare({ object: 'hostapd.ra0', method: 'wps_cancel' }),
        status: rpc.declare({ object: 'hostapd.ra0', method: 'wps_status' })
    },
    rai0: {
        start: rpc.declare({ object: 'hostapd.rai0', method: 'wps_start' }),
        stop: rpc.declare({ object: 'hostapd.rai0', method: 'wps_cancel' }),
        status: rpc.declare({ object: 'hostapd.rai0', method: 'wps_status' })
    }
};

function pbcInfo(data) {
    var value = data && data.pbc_status;

    switch (value) {
    case 'Active':
        return ['Aktiv - Kopplung läuft', '#22c55e'];
    case 'Disabled':
        return ['Deaktiviert', '#ef4444'];
    case 'Timed-out':
        return ['Abgelaufen', '#ef4444'];
    case 'Overlap':
        return ['Mehrere Geräte erkannt', '#ef4444'];
    default:
        return [value || 'Nicht verfügbar', '#9ca3af'];
    }
}

function resultInfo(data) {
    var value = data && data.last_wps_result;

    switch (value) {
    case 'Success':
        return ['Erfolgreich', '#22c55e'];
    case 'Failed':
    case 'Failure':
        return ['Fehlgeschlagen', '#ef4444'];
    case 'None':
        return ['Keine Kopplung registriert', '#9ca3af'];
    default:
        return [value || 'Nicht verfügbar', '#9ca3af'];
    }
}

function updateLabel(element, info) {
    element.textContent = info[0];
    element.style.color = info[1];
    element.style.fontWeight = '700';
}

return view.extend({
    load: function() {
        return Promise.all([
            L.resolveDefault(wps.ra0.status(), null),
            L.resolveDefault(wps.rai0.status(), null)
        ]);
    },

    updateBand: function(iface, data) {
        var fields = this.fields[iface];

        updateLabel(fields.pbc, pbcInfo(data));
        updateLabel(fields.result, resultInfo(data));
    },

    renderBand: function(name, iface, data) {
        var pbc = E('span');
        var result = E('span');

        this.fields[iface] = {
            pbc: pbc,
            result: result
        };

        this.updateBand(iface, data);

        return E('div', { 'class': 'cbi-section' }, [
            E('h3', {}, name),

            E('p', {}, [
                E('strong', {}, 'WPS-Status: '),
                pbc
            ]),

            E('p', {}, [
                E('strong', {}, 'Letztes Ergebnis: '),
                result
            ]),

            E('button', {
                'class': 'btn cbi-button-action',
                'type': 'button',
                'click': ui.createHandlerFn(
                    this, 'handleWPS', iface, 'start'
                )
            }, 'WPS starten'),

            ' ',

            E('button', {
                'class': 'btn cbi-button-reset',
                'type': 'button',
                'click': ui.createHandlerFn(
                    this, 'handleWPS', iface, 'stop'
                )
            }, 'WPS stoppen')
        ]);
    },

    render: function(data) {
        this.fields = {};

        this.message = E('p', {},
            'WPS-Status wird alle 2 Sekunden aktualisiert.');

        var page = E('div', {}, [
            E('h2', {}, 'WPS-Steuerung'),

            this.message,

            this.renderBand('2,4 GHz', 'ra0', data[0]),

            this.renderBand('5 GHz', 'rai0', data[1]),

            E('button', {
                'class': 'btn cbi-button',
                'type': 'button',
                'click': ui.createHandlerFn(this, 'refreshAll')
            }, 'Jetzt aktualisieren')
        ]);

        poll.add(L.bind(this.refreshAll, this), 2);

        return page;
    },

    refreshOne: function(iface) {
        var self = this;

        return wps[iface].status().then(function(data) {
            self.updateBand(iface, data);
        }).catch(function(err) {
            self.updateBand(iface, null);
        });
    },

    refreshAll: function() {
        return Promise.all([
            this.refreshOne('ra0'),
            this.refreshOne('rai0')
        ]);
    },

    handleWPS: function(iface, action) {
        var self = this;

        self.message.textContent =
            'WPS-Aktion wird ausgeführt ...';

        return wps[iface][action]().then(function() {
            self.message.textContent =
                action === 'start'
                ? 'WPS-Kopplung gestartet.'
                : 'WPS-Kopplung beendet.';

            return self.refreshOne(iface);
        }).catch(function(err) {
            self.message.textContent =
                'Fehler: ' + String(err);
        });
    },

    handleSave: null,
    handleSaveApply: null,
    handleReset: null
});
