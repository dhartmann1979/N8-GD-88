// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
// The GD-88's panel choice (panel_pick_gd88.c): a known ID wins over the panel record, the record over the default
#include <stdio.h>
#include <string.h>
#include "panel_pick_gd88.h"
#include "display/ili9341/ili9341.h"

static int fails;

static void check(const char *what, uint16_t id, const char *rec, uint8_t want, const char *want_src)
{
	const char *src = NULL;
	uint8_t v = gd88_panel_pick(id, (const volatile uint8_t *)rec, &src);
	if (v != want || src == NULL || strcmp(src, want_src) != 0) {
		printf("FAIL %s: variant %u (%s), want %u (%s)\n", what, v, src ? src : "?", want, want_src);
		fails++;
	}
}

int main(void)
{
	check("register-style ID", ILI9341_ID_REG, "lcd3", ILI9341_VARIANT_REG, "read");
	// The radio that showed the small, flipped, inverted picture: "lcd0" in the record, ID 0x1193, a 320x240 glass
	check("0x1193 over its lcd0 record", GD88_PANEL_ID_320_LCD0, "lcd0", ILI9341_VARIANT_3, "read");
	check("0x1193 without a record", GD88_PANEL_ID_320_LCD0, "\xff\xff\xff\xff", ILI9341_VARIANT_3, "read");
	check("record type 0", 0x0000, "lcd0", ILI9341_VARIANT_0, "rec");
	check("record type 2 as a byte", 0x9341, "lcd\x02", ILI9341_VARIANT_2, "rec");
	check("record out of range", 0x0000, "lcd7", ILI9341_VARIANT_3, "dflt");
	check("no record", 0x0000, "\xff\xff\xff\xff", ILI9341_VARIANT_3, "dflt");
	check("no record pointer", 0x0000, NULL, ILI9341_VARIANT_3, "dflt");
	// The pick at start-up: * steps 3 -> 0 -> 2 -> 1 -> 3 from the setup in effect, # goes back to automatic
	struct {
		const char *what;
		uint8_t stored, automatic;
		bool star, hash;
		uint8_t pick, variant;
	} b[] = {
		{ "nothing held, automatic", 0, ILI9341_VARIANT_3, false, false, 0, ILI9341_VARIANT_3 },
		{ "nothing held, a stored pick stays", 1 + ILI9341_VARIANT_0, ILI9341_VARIANT_3, false, false,
		  1 + ILI9341_VARIANT_0, ILI9341_VARIANT_0 },
		{ "* from automatic 0 (the lcd0 record)", 0, ILI9341_VARIANT_0, true, false, 1 + ILI9341_VARIANT_2,
		  ILI9341_VARIANT_2 },
		{ "* from automatic 3", 0, ILI9341_VARIANT_3, true, false, 1 + ILI9341_VARIANT_0, ILI9341_VARIANT_0 },
		{ "* from 0", 1 + ILI9341_VARIANT_0, ILI9341_VARIANT_3, true, false, 1 + ILI9341_VARIANT_2, ILI9341_VARIANT_2 },
		{ "* from 2", 1 + ILI9341_VARIANT_2, ILI9341_VARIANT_3, true, false, 1 + ILI9341_VARIANT_REG,
		  ILI9341_VARIANT_REG },
		{ "* from 1 wraps to 3", 1 + ILI9341_VARIANT_REG, ILI9341_VARIANT_0, true, false, 1 + ILI9341_VARIANT_3,
		  ILI9341_VARIANT_3 },
		{ "# back to automatic", 1 + ILI9341_VARIANT_2, ILI9341_VARIANT_0, false, true, 0, ILI9341_VARIANT_0 },
		{ "# wins over *", 1 + ILI9341_VARIANT_2, ILI9341_VARIANT_3, true, true, 0, ILI9341_VARIANT_3 },
		{ "a stored value out of range is automatic", 9, ILI9341_VARIANT_3, false, false, 0, ILI9341_VARIANT_3 },
	};
	for (unsigned i = 0; i < sizeof b / sizeof b[0]; i++) {
		uint8_t v = 0xFF;
		uint8_t p = gd88_panel_boot_pick(b[i].stored, b[i].automatic, b[i].star, b[i].hash, &v);
		if (p != b[i].pick || v != b[i].variant) {
			printf("FAIL %s: pick %u variant %u, want %u %u\n", b[i].what, p, v, b[i].pick, b[i].variant);
			fails++;
		}
	}
	printf(fails ? "# FAILED gd88PanelTest\n" : "# PASSED gd88PanelTest\n");
	return fails != 0;
}
