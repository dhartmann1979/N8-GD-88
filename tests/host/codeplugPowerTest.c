// SPDX-License-Identifier: MIT
// Copyright (c) 2026 The RadioFoundry Authors
// The open-firmware power byte (qdmr's 10-step scale) on radios with POWER_COUNT levels: decode, and encode back.
// With more than 10 levels the radio has a power_qdmr table (hal/board.h)
#include <stdio.h>
#include <string.h>
#include "codeplug/codeplug.h"
#include "board.h"

static int failures;

void storage_lock(void) {}
void storage_unlock(void) {}

#define CHECK(cond) do { if (!(cond)) { printf("FAIL %s:%d: %s\n", __FILE__, __LINE__, #cond); failures++; } } while (0)

static band_t bands[] = { { 400000000, 480000000, true } };

#if POWER_COUNT > 10
// A radio with fine levels (99: 100 mW to 5 W in 50 mW steps): qdmr's steps through power_qdmr
static const uint8_t qdmr[10] = { 0, 0, 8, 8, 18, 18, 48, 48, POWER_COUNT - 1u, POWER_COUNT - 1u };
static const uint8_t stops[] = { 0, 8, 18, 48, POWER_COUNT - 1u };
#endif
const board_t board = { .name = "test", .bands = bands, .band_count = 1, .power_count = POWER_COUNT,
#if POWER_COUNT > 10
	.power_qdmr = qdmr,
	.power_stops = stops,
	.power_stop_count = sizeof(stops),
#endif
};

static uint8_t decode(uint8_t byte)
{
	uint8_t r[CODEPLUG_OPENFW_CHANNEL_SIZE];
	channel_t ch;
	memset(r, 0, sizeof(r));
	channel_t seed = { .rx_hz = 433450000, .tx_hz = 433450000, .power = 0 };
	codeplug_openfw_encode(&seed, r);
	r[0x19] = byte;
	CHECK(codeplug_openfw_decode(r, &ch));
	return ch.power;
}

int main(void)
{
	CHECK(decode(0) == CODEPLUG_POWER_DEFAULT);
#if POWER_COUNT == 2
	// qdmr: 1 min, 3 low, 6 mid, 9 high, 10 max
	CHECK(decode(1) == 0 && decode(3) == 0 && decode(5) == 0);
	CHECK(decode(6) == 1 && decode(9) == 1 && decode(10) == 1);
#elif POWER_COUNT > 10
	// qdmr's steps keep their old meaning; 11 and up name a level exactly, the top clamped
	CHECK(decode(1) == 0 && decode(3) == 8 && decode(5) == 18 && decode(7) == 48 && decode(10) == POWER_COUNT - 1u);
	CHECK(decode(11) == 0 && decode(12) == 1 && decode(11 + 30) == 30 && decode(255) == POWER_COUNT - 1u);
#elif POWER_COUNT >= 9
	CHECK(decode(1) == 0 && decode(3) == 2 && decode(9) == 8);
	CHECK(decode(10) == POWER_COUNT - 1u && decode(200) == POWER_COUNT - 1u);
#endif
	// Every level encodes to a byte that decodes to the same level
	for (uint8_t level = 0; level < POWER_COUNT; level++) {
		uint8_t r[CODEPLUG_OPENFW_CHANNEL_SIZE];
		channel_t in = { .rx_hz = 433450000, .tx_hz = 433450000, .power = level }, out;
		memset(r, 0, sizeof(r));
		codeplug_openfw_encode(&in, r);
		CHECK(r[0x19] >= 1 && r[0x19] <= 10 + POWER_COUNT);
#if POWER_COUNT > 10
		// A level on qdmr's scale keeps its byte there, so older firmware reads it the same
		CHECK((level == 18) == (r[0x19] == 5));
#endif
		CHECK(codeplug_openfw_decode(r, &out) && out.power == level);
	}
	// The power key: between the stops, wrapping; from a level between two, the stop in that direction
#if POWER_COUNT > 10
	CHECK(board_power_step(0, 1) == 8 && board_power_step(8, 1) == 18 && board_power_step(POWER_COUNT - 1u, 1) == 0);
	CHECK(board_power_step(0, -1) == POWER_COUNT - 1u && board_power_step(18, -1) == 8);
	CHECK(board_power_step(25, 1) == 48 && board_power_step(25, -1) == 18);
#else
	CHECK(board_power_step(0, 1) == (POWER_COUNT > 1 ? 1 : 0) && board_power_step(0, -1) == POWER_COUNT - 1u);
#endif
	printf(failures ? "# codeplugPowerTest FAILED (%d)\n" : "# codeplugPowerTest PASSED\n", failures);
	return failures ? 1 : 0;
}
