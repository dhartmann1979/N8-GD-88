// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
// The highest power level a channel may use (core/radio/power_top.h): the licence-free bands' limits on a radio with
// levels of 100 mW, 500 mW, 1 W, 2.5 W and 5 W, and on one with no level low enough
#include <stdio.h>
#include "radio/power_top.h"

#ifdef POWER_HIGH
static const char *const names[] = { "5W", "25W" };
#else
static const char *const names[] = { "100mW", "500mW", "1W", "2.5W", "5W" };
#endif
const board_t board = { .name = "test", .power_count = sizeof(names) / sizeof(names[0]), .power_names = names };

static int failures;
#define CHECK(cond) do { if (!(cond)) { printf("FAIL %s:%d: %s\n", __FILE__, __LINE__, #cond); failures++; } } while (0)

int main(void)
{
#ifdef POWER_HIGH
#if CONFIG_FREIFUNK
	CHECK(radio_power_top(446006250u) == -1);	// no level within the limit
#endif
	CHECK(radio_power_top(145500000u) == 1);
#else
#if CONFIG_FREIFUNK
	CHECK(radio_power_top(446006250u) == 1);	// PMR446: 100 mW and 500 mW
	CHECK(radio_power_top(149025000u) == 2);	// Freenet: up to 1 W
#endif
	CHECK(radio_power_top(438500000u) == 4);	// no limit
	CHECK(radio_power_top(446012500u) == 4);	// between the channels: nothing keys there anyway
#endif
	if (failures == 0)
		printf("powerTopTest: passed (0 failures)\n");
	return failures != 0;
}
