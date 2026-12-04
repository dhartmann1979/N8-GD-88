// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
// The DMR voice bit error rate (core/dmr/call/dmr_ber.h): clean frames, flipped bits, lost frames, the meter's scale
#include <stdio.h>
#include <string.h>
#include "dmr/call/dmr_ber.h"
#include "dmr/ambe/ambeFec.h"

static int failures;
#define CHECK(cond) do { if (!(cond)) { printf("FAIL %s:%d: %s\n", __FILE__, __LINE__, #cond); failures++; } } while (0)

int main(void)
{
	uint8_t bits[AMBE_PARAM_BITS], burst[AMBE_BURST_BYTES], bad[AMBE_BURST_BYTES];
	for (int i = 0; i < AMBE_PARAM_BITS; i++)
		bits[i] = (uint8_t)((i * 7 + 3) % 3 == 0);
	for (int f = 0; f < 3; f++)
		ambeFecEncode(bits, &burst[f * AMBE_FRAME_BYTES]);

	dmr_ber_t b;
	dmr_ber_reset(&b);
	CHECK(b.e4 == DMR_BER_UNKNOWN && dmr_ber_quality(b.e4) == 0);
	CHECK(dmr_ber_voice(&b, burst) && b.e4 == 0);		// clean: the first burst sets it
	CHECK(!dmr_ber_voice(&b, burst) && b.e4 == 0);
	CHECK(dmr_ber_quality(0) == 100);

	// One flipped bit in each frame's first word: 3 errors in 141 bits, 2.1 %
	memcpy(bad, burst, sizeof bad);
	int bit = -1;	// the first bit of a frame the code protects (the frame also carries 25 bits it doesn't)
	for (int k = 0; k < AMBE_FRAME_BITS && bit < 0; k++) {
		ambe_fec_result_t r;
		uint8_t one[AMBE_FRAME_BYTES], out[AMBE_PARAM_BITS];
		memcpy(one, burst, sizeof one);
		one[k / 8] ^= (uint8_t)(0x80u >> (k % 8));
		(void)ambeFecDecode(one, out, &r);
		if (r.errors == 1)
			bit = k;
	}
	CHECK(bit >= 0);
	for (int f = 0; f < 3; f++)
		bad[f * AMBE_FRAME_BYTES + bit / 8] ^= (uint8_t)(0x80u >> (bit % 8));
	dmr_ber_reset(&b);
	CHECK(dmr_ber_voice(&b, bad) && b.e4 == 3u * 10000u / 141u);
	// Smoothing: clean bursts bring it down by a quarter each, to nothing
	uint16_t was = b.e4;
	CHECK(dmr_ber_voice(&b, burst) && b.e4 < was && b.e4 >= was * 3 / 4);
	for (int i = 0; i < 40; i++)
		(void)dmr_ber_voice(&b, burst);
	CHECK(b.e4 <= 1);
	// Lost frames count as past correcting
	dmr_ber_reset(&b);
	CHECK(dmr_ber_lost(&b, 3) && b.e4 == 7u * 10000u / 47u);
	CHECK(!dmr_ber_lost(&b, 0));
	// The scale: falls with the rate, 0 from 10 %
	CHECK(dmr_ber_quality(1000) == 0 && dmr_ber_quality(5000) == 0);
	CHECK(dmr_ber_quality(100) == 30 && dmr_ber_quality(99) == 40 && dmr_ber_quality(10) == 60);
	for (uint16_t e = 1; e < 1200; e++)
		CHECK(dmr_ber_quality(e) <= dmr_ber_quality((uint16_t)(e - 1)));
	if (failures == 0)
		printf("dmrBerTest: passed (0 failures)\n");
	return failures != 0;
}
