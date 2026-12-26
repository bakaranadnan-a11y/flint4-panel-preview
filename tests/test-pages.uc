// SPDX-License-Identifier: GPL-2.0-only
'use strict';

import { read_settings, validate_settings, visible_pages } from '../runtime/shared/display-settings.uc';
import { create_pin_hash, valid_pin, verify_pin } from '../runtime/shared/panel-pin-store.uc';

function check(condition, message) {
	if (!condition) die(message + '\n');
}

function shown(values) {
	return join(',', visible_pages(read_settings({ get_all: () => values })));
}

const pages = [ 'traffic', 'system' ];
check(shown({ pages }) == 'traffic,system', 'Test pages are off by default');
check(shown({ pages, test_pages: '0' }) == 'traffic,system', 'Test pages can be disabled');
check(shown({ pages, test_pages: 'yes' }) == 'traffic,system', 'An invalid flag stays off');
check(shown({ pages, test_pages: '1' }) == 'traffic,system,touch,fonts,colours', 'Test pages come last');
check(shown({ pages: [ 'traffic', 'fonts' ], test_pages: '1' }) == 'traffic,fonts,touch,colours',
	'Selected pages are not repeated');
check(shown({ pages: [ 'traffic', 'touch' ] }) == 'traffic', 'The touch page needs test_pages');

const settings = read_settings({ get_all: () => ({ brightness: '70', pages, test_pages: '1' }) });
check(join(',', settings.pages) == 'traffic,system', 'The saved selection is unchanged');
check(sprintf('%J', validate_settings(settings)) == sprintf('%J', settings), 'Settings survive saving');
check(validate_settings({ ...settings, test_pages: '2' }) == null, 'Reject an invalid flag');

for (let pin in [ '12345', '1234567', '12345a', '12345\n', '', null, 123456 ])
	check(!valid_pin(pin), 'Reject an invalid PIN');
const hash = create_pin_hash('012345');
check(hash && index(hash, '012345') < 0, 'The PIN is stored as a hash');
check(verify_pin('012345', hash), 'Accept the correct PIN');
check(!verify_pin('012346', hash) && !verify_pin('12345', hash), 'Reject an incorrect PIN');
print('Test pages and PIN checks passed.\n');
