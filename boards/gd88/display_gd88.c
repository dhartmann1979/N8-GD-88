// SPDX-License-Identifier: MIT
// Copyright (c) 2026 The RadioFoundry Authors
// Copyright (c) 2026 Die N8schicht (panel choice by ID)
// GD-88 display: an ILI9341-class TFT on the SoC's i8080 LCD controller, backlight PWM0 on PTA15. Panel variant 3 is
// 320x240; the others are 220x176, at the offsets ili9341_glass() gives. Full resolution in 16 colors, as in
// hardware-dm32.md: the core's frame buffer holds a palette index per pixel (37.5 KB at 320x240) and each row goes out
// as RGB565.
//
// Which controller is fitted: a panel that answers ID 0xC505 to command 0xD3 is the register-style one (type 1), one
// that answers 0x1193 the 320x240 one (type 3, whatever its record says); else the panel record in program flash at
// 0x031FD000 gives the type ("lcd" and 0..3), else type 3 (panel_pick_gd88.c).
#include "gd88.h"
#include "config.h"
#include "pins.h"
#include "platform.h"
#include "hal_time.h"
#include "display/ili9341/ili9341.h"
#include "panel_pick_gd88.h"

// IO_DIPLEX2 bits cleared: the bus pins to the LCD controller
#define LCDC_PINS		0x7FFF8u

// The largest glass, until init reads which one is fitted
#define PANEL_W			320u
#define PANEL_H			240u
#define PANEL_RECORD		0x031FD000u
// The record is four bytes, "lcd" and the type 0..3; which one a panel gets: panel_pick_gd88.c

static bool ready;
static ili9341_t panel;

static void bus_begin(void)
{
}

static void bus_reset(bool level)
{
	hrc_pin_write(PIN_LCD_RESET, level);
}

static const ili9341_bus_t bus = {
	.begin = bus_begin,
	.end = hrc_lcdc_drain,
	.cmd = hrc_lcdc_cmd,
	.data = hrc_lcdc_data,
	.pixels = hrc_lcdc_pixels,
	.pixels4 = hrc_lcdc_pixels4,
	.reset = bus_reset,
	.delay_ms = hal_delay_ms,
	.read = hrc_lcdc_read,
};

static const char *source = "dflt";
static uint16_t panel_id;

static uint8_t panel_variant(void)
{
	panel_id = ili9341_read_id(&panel);
	return gd88_panel_pick(panel_id, (const volatile uint8_t *)PANEL_RECORD, &source);
}

uint8_t gd88_panel_variant(void)
{
	return panel.variant;
}

const char *gd88_panel_source(void)
{
	return source;
}

uint16_t gd88_panel_id(void)
{
	return panel_id;
}

static void lcdc_init(void)
{
	uint32_t s = hrc_irq_save();
	IO_DIPLEX2 &= ~LCDC_PINS;
	hrc_irq_restore(s);
	hrc_pin_out(PIN_LCD_RESET, true);
	hrc_lcdc_start();
}

// The setup for variant v: the glass's size and offsets, the insets for it, the controller's init set
static void setup(uint8_t v)
{
	panel.variant = v;
	// Before the UI starts (app.c: displays first), so the UI lays out for the glass this variant has
	ili9341_glass_t g = ili9341_glass(panel.variant);
	panel.width = gd88_display.width = g.width;
	panel.height = gd88_display.height = g.height;
	panel.x_off = g.x_off;
	panel.y_off = g.y_off;
	// The bezel insets were set on the full 320x240 panel; the small glass's window already sits on what shows
	gd88_display.inset_right = panel.variant == ILI9341_VARIANT_3 ? CONFIG_DISPLAY_INSET_RIGHT : 0;
	ili9341_init(&panel);
}

static uint8_t automatic;	// the variant gd88_panel_pick chose at init

static void init(void)
{
	lcdc_init();
	panel.bus = &bus;
	automatic = panel_variant();
	hrc_pin_out(PIN_KEY_LIGHT, false);
	setup(automatic);
	ready = true;
}

// N8: the user's pick at start-up (hal_display_t.boot_pick): * held steps to the next setup, # held goes back to the
// automatic one; the choice is kept in the settings. For a panel its ID and record don't name right, and so the picture
// can be made readable without a computer
static uint8_t boot_pick(uint8_t stored)
{
	uint32_t held = gd88_input_held();
	uint8_t v;
	uint8_t pick = gd88_panel_boot_pick(stored, automatic, (held & (1u << KEY_STAR)) != 0,
					    (held & (1u << KEY_HASH)) != 0, &v);
	if (pick != 0) {
		source = "user";
	}
	if (v != panel.variant) {
		setup(v);
	}
	// Until * and # are let go (at most 5 s), so the key held for the pick doesn't reach the UI as a press (* opens
	// Quick)
	uint32_t t0 = hal_millis();
	while ((held & ((1u << KEY_STAR) | (1u << KEY_HASH))) != 0 && hal_millis() - t0 < 5000u) {
		held = gd88_input_held();
	}
	return pick;
}

static void flush(const void *fb, const uint16_t *palette, uint16_t y0, uint16_t y1)
{
	if (!ready || fb == NULL) {
		return;
	}
	ili9341_write_rows_indexed(&panel, (const uint8_t *)fb, palette, y0, y1);
}

static void set_backlight(uint8_t percent)
{
	hrc_backlight(percent);
}

static void set_key_light(bool on)
{
	hrc_pin_write(PIN_KEY_LIGHT, on);
}

hal_display_t gd88_display = {	// not const: the panel found at init sets the size
	.inset_top = CONFIG_DISPLAY_INSET_TOP, .inset_bottom = CONFIG_DISPLAY_INSET_BOTTOM,
	.inset_left = CONFIG_DISPLAY_INSET_LEFT, .inset_right = CONFIG_DISPLAY_INSET_RIGHT,
	.width = PANEL_W,
	.height = PANEL_H,
	.bpp = 4,
	.init = init,
	.flush_indexed = flush,
	.set_backlight = set_backlight,
	.set_key_light = set_key_light,
	.boot_pick = boot_pick,
};
