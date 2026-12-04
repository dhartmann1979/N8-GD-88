// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
// GD-88 panel choice (panel_pick_gd88.h). A known ID wins over the record: the record names the type the factory
// fitted, and one type number has been seen on two glasses (0: a 220x176 one and the 320x240 one of
// GD88_PANEL_ID_320_LCD0)
#include <stddef.h>
#include "panel_pick_gd88.h"
#include "display/ili9341/ili9341.h"

// The largest glass, the default when neither the ID nor the record says otherwise
#define PANEL_DEFAULT		ILI9341_VARIANT_3

uint8_t gd88_panel_pick(uint16_t id, const volatile uint8_t *rec, const char **src)
{
	*src = "read";
	if (id == ILI9341_ID_REG) {
		return ILI9341_VARIANT_REG;
	}
	if (id == GD88_PANEL_ID_320_LCD0) {
		return ILI9341_VARIANT_3;
	}
	*src = "dflt";
	if (rec == NULL || rec[0] != 'l' || rec[1] != 'c' || rec[2] != 'd') {
		return PANEL_DEFAULT;
	}
	uint8_t t = rec[3];
	if (t >= '0' && t <= '9') {
		t = (uint8_t)(t - '0');
	}
	if (t >= ILI9341_VARIANTS) {
		return PANEL_DEFAULT;
	}
	*src = "rec";
	return t;
}

uint8_t gd88_panel_boot_pick(uint8_t stored, uint8_t automatic, bool star, bool hash, uint8_t *variant)
{
	static const uint8_t order[ILI9341_VARIANTS] = { ILI9341_VARIANT_3, ILI9341_VARIANT_0, ILI9341_VARIANT_2,
							 ILI9341_VARIANT_REG };
	uint8_t pick = stored <= ILI9341_VARIANTS ? stored : 0;
	if (hash) {
		pick = 0;
	} else if (star) {
		uint8_t now = pick ? (uint8_t)(pick - 1u) : automatic, k = 0;
		while (k < ILI9341_VARIANTS && order[k] != now) {
			k++;
		}
		pick = (uint8_t)(order[(k + 1u) % ILI9341_VARIANTS] + 1u);
	}
	*variant = pick ? (uint8_t)(pick - 1u) : automatic;
	return pick;
}
