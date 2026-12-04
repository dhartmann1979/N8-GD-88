// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
// The bit error rate of the DMR voice being heard, from what the voice frames' own error correction had to repair
// (dmr/ambe/ambeFec.h): each 20 ms frame protects 47 bits on air with two Golay words, and the decoder says how many
// it corrected. Smoothed over about a quarter of a second, so a meter can show it. Pure: no radio, no clock.
#ifndef DMR_BER_H
#define DMR_BER_H

#include <stdbool.h>
#include <stdint.h>

#define DMR_BER_UNKNOWN		0xFFFFu
#define DMR_BER_FRAME_BITS	47u	// Golay (24,12) and (23,12): the bits the count is of
#define DMR_BER_LOST_ERRORS	7u	// what a frame past correcting counts as (ambe_fec_result_t.errors)

typedef struct {
	uint16_t e4;	// errors per 10 000 bits, DMR_BER_UNKNOWN before the first burst
} dmr_ber_t;

void dmr_ber_reset(dmr_ber_t *b);
// One voice burst as it came off the air (three 9-byte frames, before any decryption). Returns true when e4 moved
bool dmr_ber_voice(dmr_ber_t *b, const uint8_t *voice);
// frames frames that never came or could not be used
bool dmr_ber_lost(dmr_ber_t *b, uint8_t frames);
// The rate as a quality 0..100 for a meter: 100 at no errors, 0 at 10 % and worse, even steps on a log scale between
// (0.1 % is about 67, 1 % about 33)
uint8_t dmr_ber_quality(uint16_t e4);

#endif
