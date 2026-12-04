// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
// The highest power level a transmission may use at a frequency. On a licence-free channel (radio/freifunk.h) that is
// the last level whose label is within the band's limit, so the levels below it stay free to choose; elsewhere the
// board's top level.
#ifndef RADIO_POWER_TOP_H
#define RADIO_POWER_TOP_H

#include "config.h"
#include "board.h"
#if CONFIG_FREIFUNK
#include "radio/freifunk.h"
#endif

// The level, or -1 where the lock applies and no level is within the limit (the radio does not transmit there)
static inline int radio_power_top(uint32_t tx_hz)
{
#if CONFIG_FREIFUNK
	uint32_t max = freifunk_max_mw(tx_hz);
	if (max != 0) {
		int top = -1;
		for (uint8_t i = 0; i < board.power_count; i++) {
			uint32_t mw = freifunk_label_mw(board_power_name(i, tx_hz));
			if (mw != 0 && mw <= max) {
				top = i;
			}
		}
		return top;
	}
#else
	(void)tx_hz;
#endif
	return (int)board.power_count - 1;
}

#endif
