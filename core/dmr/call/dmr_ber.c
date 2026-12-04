// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
#include "dmr/call/dmr_ber.h"
#include "dmr/ambe/ambeFec.h"

void dmr_ber_reset(dmr_ber_t *b)
{
	b->e4 = DMR_BER_UNKNOWN;
}

// errors in bits bits: the new value is a quarter of this burst and three quarters of what was
static bool mix(dmr_ber_t *b, uint32_t errors, uint32_t bits)
{
	uint16_t now = (uint16_t)(errors * 10000u / bits), was = b->e4;
	b->e4 = was == DMR_BER_UNKNOWN ? now : (uint16_t)((3u * was + now) / 4u);
	return b->e4 != was;
}

bool dmr_ber_voice(dmr_ber_t *b, const uint8_t *voice)
{
	uint8_t bits[AMBE_PARAM_BITS];
	uint32_t errors = 0;
	for (int f = 0; f < AMBE_BURST_BYTES / AMBE_FRAME_BYTES; f++) {
		ambe_fec_result_t r;
		(void)ambeFecDecode(&voice[f * AMBE_FRAME_BYTES], bits, &r);
		errors += r.errors;
	}
	return mix(b, errors, 3u * DMR_BER_FRAME_BITS);
}

bool dmr_ber_lost(dmr_ber_t *b, uint8_t frames)
{
	return frames != 0 && mix(b, DMR_BER_LOST_ERRORS, DMR_BER_FRAME_BITS);
}

uint8_t dmr_ber_quality(uint16_t e4)
{
	// The log scale's steps, each a third of a decade: 10 %, 4.6 %, 2.2 %, 1 %, ... 0.01 %
	static const uint16_t step[] = { 1000, 464, 215, 100, 46, 22, 10, 5, 2, 1 };
	if (e4 == DMR_BER_UNKNOWN) {
		return 0;
	}
	uint8_t q = 0;
	for (unsigned i = 0; i < sizeof step / sizeof step[0]; i++) {
		if (e4 < step[i]) {
			q = (uint8_t)((i + 1u) * 10u);
		}
	}
	return q;
}
