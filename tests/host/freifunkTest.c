// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
// The Freifunk lock's rules (core/radio/freifunk.h): the PMR446 and Freenet grids, the modes, Freifunk mode and the
// power labels
#include <stdio.h>
#include "radio/freifunk.h"

static int failures;
#define CHECK(cond) do { if (!(cond)) { printf("FAIL %s:%d: %s\n", __FILE__, __LINE__, #cond); failures++; } } while (0)

int main(void)
{
	// PMR446: 16 channels, 12.5 kHz apart from 446.00625 MHz
	CHECK(freifunk_band(446006250u) == FREIFUNK_PMR446 && freifunk_channel(446006250u) == 1);
	CHECK(freifunk_band(446193750u) == FREIFUNK_PMR446 && freifunk_channel(446193750u) == 16);
	CHECK(freifunk_channel(446100000u - 6250u) == 8);	// 446.09375
	CHECK(freifunk_band(446006260u) == FREIFUNK_PMR446);	// 10 Hz codeplug rounding
	CHECK(freifunk_band(446012500u) == FREIFUNK_OFF_GRID);	// between two channels
	CHECK(freifunk_band(446000000u) == FREIFUNK_OFF_GRID);
	CHECK(freifunk_band(446206250u) == FREIFUNK_NONE);
	// Freenet: six channels
	CHECK(freifunk_band(149025000u) == FREIFUNK_FREENET && freifunk_channel(149025000u) == 1);
	CHECK(freifunk_channel(149112500u) == 6);
	CHECK(freifunk_band(149062500u) == FREIFUNK_OFF_GRID);	// no channel at 149.0625
	CHECK(freifunk_band(145500000u) == FREIFUNK_NONE);
	// Transmit rules
	CHECK(freifunk_tx_check(446006250u, false, false) == FREIFUNK_TX_OK);
	CHECK(freifunk_tx_check(446006250u, true, true) == FREIFUNK_TX_OK);		// DMR446
	CHECK(freifunk_tx_check(149050000u, true, false) == FREIFUNK_TX_OK);	// DMR on Freenet's 12.5 kHz channels
	CHECK(freifunk_tx_check(149050000u, true, true) == FREIFUNK_TX_OK);
	CHECK(freifunk_tx_check(149021875u, true, true) == FREIFUNK_TX_OFF_GRID);	// a 6.25 kHz channel: not ours
	CHECK(freifunk_tx_check(149050000u, false, true) == FREIFUNK_TX_OK);
	CHECK(freifunk_tx_check(446012500u, false, false) == FREIFUNK_TX_OFF_GRID);
	CHECK(freifunk_tx_check(145500000u, false, false) == FREIFUNK_TX_OK);	// a ham band, Freifunk mode off
	CHECK(freifunk_tx_check(145500000u, true, true) == FREIFUNK_TX_ONLY_FREE);
	CHECK(freifunk_limited(446106250u) && freifunk_limited(149100000u) && !freifunk_limited(438000000u));
	// The most each band allows
	CHECK(freifunk_max_mw(446106250u) == 500 && freifunk_max_mw(149100000u) == 1000);
	CHECK(freifunk_max_mw(446012500u) == 0 && freifunk_max_mw(438000000u) == 0);
	// The border strip (within 10 km of Belgium and Poland): Freenet at most 500 mW, PMR446 unchanged
	CHECK(!freifunk_border());
	freifunk_set_border(true);
	CHECK(freifunk_border());
	CHECK(freifunk_max_mw(149100000u) == FREIFUNK_FREENET_BORDER_MW && freifunk_max_mw(446106250u) == 500);
	CHECK(freifunk_max_mw(438000000u) == 0);
	freifunk_set_border(false);
	CHECK(freifunk_max_mw(149100000u) == 1000);
	// Power labels
	CHECK(freifunk_label_mw("100mW") == 100);
	CHECK(freifunk_label_mw("500mW") == 500);
	CHECK(freifunk_label_mw("1W") == 1000);
	CHECK(freifunk_label_mw("2.5W") == 2500);
	CHECK(freifunk_label_mw("0,5 W") == 500);
	CHECK(freifunk_label_mw("High") == 0);
	CHECK(freifunk_label_mw(NULL) == 0);
	if (failures == 0)
		printf("freifunkTest: passed (0 failures)\n");
	return failures != 0;
}
