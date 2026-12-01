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
        return [_('Active, pairing in progress'), '#22c55e'];
    case 'Disabled':
        return [_('Disabled'), '#ef4444'];
    case 'Timed-out':
        return [_('Expired'), '#ef4444'];
    case 'Overlap':
        return [_('Multiple devices found'), '#ef4444'];
    default:
        return [value || _('Unavailable'), '#9ca3af'];
    }
}

function resultInfo(data) {
    var value = data && data.last_wps_result;

    switch (value) {
    case 'Success':
        return [_('Successful'), '#22c55e'];
    case 'Failed':
    case 'Failure':
        return [_('Failed'), '#ef4444'];
    case 'None':
        return [_('No pairing recorded'), '#9ca3af'];
    default:
        return [value || _('Unavailable'), '#9ca3af'];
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
                E('strong', {}, _('WPS status') + ': '),
                pbc
            ]),

            E('p', {}, [
                E('strong', {}, _('Last result') + ': '),
                result
            ]),

            E('button', {
                'class': 'btn cbi-button-action',
                'type': 'button',
                'click': ui.createHandlerFn(
                    this, 'handleWPS', iface, 'start'
                )
            }, _('Start WPS')),

            ' ',

            E('button', {
                'class': 'btn cbi-button-reset',
                'type': 'button',
                'click': ui.createHandlerFn(
                    this, 'handleWPS', iface, 'stop'
                )
            }, _('Stop WPS'))
        ]);
    },

    render: function(data) {
        this.fields = {};

        this.message = E('p', {},
            _('WPS status refreshes every 2 seconds.'));

        var page = E('div', {}, [
            E('h2', {}, _('WPS Control')),

            this.message,

            this.renderBand(_('2.4 GHz'), 'ra0', data[0]),

            this.renderBand('5 GHz', 'rai0', data[1]),

            E('button', {
                'class': 'btn cbi-button',
                'type': 'button',
                'click': ui.createHandlerFn(this, 'refreshAll')
            }, _('Refresh now'))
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
            _('Applying the WPS action …');

        return wps[iface][action]().then(function() {
            self.message.textContent =
                action === 'start'
                ? _('WPS pairing started.')
                : _('WPS pairing ended.');

            return self.refreshOne(iface);
        }).catch(function(err) {
            self.message.textContent =
                _('Error') + ': ' + String(err);
        });
    },

    handleSave: null,
    handleSaveApply: null,
    handleReset: null
});
