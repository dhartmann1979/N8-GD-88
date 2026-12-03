// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
// GD-88: which ILI9341 init set (ili9341.h) a panel gets, from the ID it answers to 0xD3 and the panel record in
// program flash. Pure, so the host test checks it (boards/gd88/tests/gd88PanelTest.c)
#ifndef PANEL_PICK_GD88_H
#define PANEL_PICK_GD88_H

#include <stdint.h>

// The 320x240 panel whose record says "lcd0": it needs variant 3's set (MADCTL 0xC8, inversion on). With variant 0's
// set it showed a 220x176 picture in the top left corner, upside down and in inverted colors (seen on a radio)
#define GD88_PANEL_ID_320_LCD0	0x1193u

// The variant for a panel that answered id, with the 4-byte panel record rec ("lcd" and the type 0..3, an ASCII digit
// taken too; rec NULL or anything else: none). *src: "read" (the ID decided), "rec" (the record) or "dflt"
uint8_t gd88_panel_pick(uint16_t id, const volatile uint8_t *rec, const char **src);

#endif
