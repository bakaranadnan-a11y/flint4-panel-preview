// SPDX-License-Identifier: GPL-2.0-only
// Flint 4 preview source, 2026-11-27. See NOTICE.md for upstream credits.
'use strict';

import * as lv from 'lv';
import { W, H, C_SCREEN, C_SURFACE, C_TXT, C_TXT_DIM, C_ACTION, C_ALERT } from 'lvgl.theme';
import { FONT_SEMI_15, FONT_SEMI_21, FONT_REG_13 } from 'lvgl.assets';
import { header_new, box_new, label_new, text_new, text_set } from 'lvgl.widget';

function button(parent, x, y, w, h, title, action) {
	let root = box_new(parent, C_SURFACE, 8);
	root.set({ x, y, w, h });
	root.clickable(true);
	let label = label_new(root, FONT_SEMI_15, C_TXT, title);
	label.set({ align: lv.ALIGN_CENTER });
	root.on(lv.EVENT_CLICKED, action);
	return { root, label };
}

export function appearance_editor(parent, opts) {
	const t = opts.locale.t;
	const body = box_new(parent, C_SCREEN, 0);
	body.set({ x: 0, y: 0, w: W, h: H });
	body.style({ bg_opa: lv.OPA_TRANSP });
	header_new(body, t(opts.title), false, null);

	const name = text_new(body, FONT_SEMI_21, C_TXT, '');
	name.obj.set({ x: 64, y: 51, w: W - 128 });
	name.obj.style({ text_align: lv.TEXT_ALIGN_CENTER });
	const status = text_new(body, FONT_REG_13, C_TXT_DIM, '');
	status.obj.set({ x: 12, y: 155, w: W - 24 });
	status.obj.style({ text_align: lv.TEXT_ALIGN_CENTER });
	const paint = opts.sample(body, opts.locale);
	const choices = keys(opts.options);
	const current = index(choices, opts.current);
	let selected = current;
	let confirm;

	function redraw(message) {
		let key = choices[selected];
		let dirty = selected != current;
		text_set(name, t(opts.label(opts.options[key])));
		paint(key);
		text_set(status, message ?? t(dirty ? 'Vorschau' : 'Aktiv'));
		status.obj.style({ text_color: dirty ? C_TXT : C_TXT_DIM });
		confirm.root.clickable(dirty);
		confirm.root.style({ bg_color: dirty ? C_ACTION : C_SURFACE });
		confirm.label.style({ text_color: dirty ? C_SCREEN : C_TXT_DIM });
	}

	function change(delta) {
		selected = (selected + delta + length(choices)) % length(choices);
		redraw();
	}

	function save() {
		if (selected == current) return;
		let result = opts.save(choices[selected]);
		if (result != 'ok') {
			text_set(status, t(result == 'busy' ? 'Bitte erneut versuchen' : 'Speichern fehlgeschlagen'));
			status.obj.style({ text_color: C_ALERT });
		}
	}

	button(body, 12, 43, 46, 39, '<', () => change(-1));
	button(body, W - 58, 43, 46, 39, '>', () => change(1));
	confirm = button(body, 79, 178, 162, 38, t('Speichern'), save);
	let details;

	function close_details() {
		details?.hidden(true);
		body.hidden(false);
	}

	button(body, W - 100, 8, 88, 29, t('Übersicht'), () => {
		if (!details) {
			details = box_new(parent, C_SCREEN, 0);
			details.set({ x: 0, y: 0, w: W, h: H });
			opts.details(details, opts.locale);
			button(details, W - 100, 8, 88, 29, t('Zurück'), close_details);
		}
		body.hidden(true);
		details.hidden(false);
	});

	redraw();
	return {
		leave: () => {
			close_details();
			selected = current;
			redraw();
		},
		preview: () => change(1),
		applied: () => redraw(t('Gespeichert')),
		save
	};
};
