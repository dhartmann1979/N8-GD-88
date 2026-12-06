// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
// The Freifunk lock (freifunk.h, docs/spec/freifunk.md)
#include "radio/freifunk.h"

// PMR446: 446.00625 MHz + n * 12.5 kHz, n = 0..15. The band edges a transmission must not cross: 446.0-446.2 MHz
#define PMR_FIRST_HZ	446006250u
#define PMR_STEP_HZ	12500u
#define PMR_LO_HZ	446000000u
#define PMR_HI_HZ	446200000u

// Freenet (Germany): six 12.5 kHz channels between 149.025 and 149.1125 MHz, FM or DMR
static const uint32_t freenet_hz[FREIFUNK_FREENET_CHANNELS] = {
	149025000u, 149037500u, 149050000u, 149087500u, 149100000u, 149112500u,
};
#define FREENET_LO_HZ	149018750u
#define FREENET_HI_HZ	149118750u

// A tolerance for a frequency typed or stored in coarser units (the codeplug's 10 Hz)
#define GRID_TOL_HZ	50u

// The border strip setting (freifunk_set_border): written by the radio core, read by any task that asks for a limit
static volatile bool border;

void freifunk_set_border(bool on)
{
	border = on;
}

bool freifunk_border(void)
{
	return border;
}

static uint8_t pmr_channel(uint32_t hz)
{
	for (uint8_t i = 0; i < FREIFUNK_PMR_CHANNELS; i++) {
		uint32_t c = PMR_FIRST_HZ + i * PMR_STEP_HZ;
		if (hz + GRID_TOL_HZ >= c && hz <= c + GRID_TOL_HZ)
			return (uint8_t)(i + 1u);
	}
	return 0;
}

static uint8_t freenet_channel(uint32_t hz)
{
	for (uint8_t i = 0; i < FREIFUNK_FREENET_CHANNELS; i++) {
		if (hz + GRID_TOL_HZ >= freenet_hz[i] && hz <= freenet_hz[i] + GRID_TOL_HZ)
			return (uint8_t)(i + 1u);
	}
	return 0;
}

freifunk_band_t freifunk_band(uint32_t hz)
{
	if (hz >= PMR_LO_HZ && hz <= PMR_HI_HZ)
		return pmr_channel(hz) != 0 ? FREIFUNK_PMR446 : FREIFUNK_OFF_GRID;
	if (hz >= FREENET_LO_HZ && hz <= FREENET_HI_HZ)
		return freenet_channel(hz) != 0 ? FREIFUNK_FREENET : FREIFUNK_OFF_GRID;
	return FREIFUNK_NONE;
}

uint8_t freifunk_channel(uint32_t hz)
{
	switch (freifunk_band(hz)) {
	case FREIFUNK_PMR446: return pmr_channel(hz);
	case FREIFUNK_FREENET: return freenet_channel(hz);
	default: return 0;
	}
}

freifunk_tx_t freifunk_tx_check(uint32_t hz, bool digital, bool only)
{
	switch (freifunk_band(hz)) {
	case FREIFUNK_PMR446:
	case FREIFUNK_FREENET:
		// FM and DMR on every channel: DMR446 on PMR446's 16, and Freenet's six 12.5 kHz channels carry analog
		// and digital alike (its general assignment; only its 6.25 kHz channels are digital only, and they aren't
		// channels here)
		(void)digital;
		return FREIFUNK_TX_OK;
	case FREIFUNK_OFF_GRID:
		return FREIFUNK_TX_OFF_GRID;
	default:
		return only ? FREIFUNK_TX_ONLY_FREE : FREIFUNK_TX_OK;
	}
}

bool freifunk_limited(uint32_t hz)
{
	freifunk_band_t b = freifunk_band(hz);
	return b == FREIFUNK_PMR446 || b == FREIFUNK_FREENET;
}

uint32_t freifunk_max_mw(uint32_t hz)
{
	switch (freifunk_band(hz)) {
	case FREIFUNK_PMR446:
		return FREIFUNK_PMR_MAX_MW;
	case FREIFUNK_FREENET:
		return border ? FREIFUNK_FREENET_BORDER_MW : FREIFUNK_FREENET_MAX_MW;
	default:
		return 0;
	}
}

uint32_t freifunk_label_mw(const char *label)
{
	if (label == 0)
		return 0;
	uint32_t whole = 0, frac = 0, div = 1;
	bool digit = false, dot = false;
	const char *p = label;
	for (; *p != '\0'; p++) {
		if (*p >= '0' && *p <= '9') {
			digit = true;
			if (dot) {
				if (div < 1000u) {
					frac = frac * 10u + (uint32_t)(*p - '0');
					div *= 10u;
				}
			} else {
				whole = whole * 10u + (uint32_t)(*p - '0');
			}
		} else if ((*p == '.' || *p == ',') && !dot) {
			dot = true;
		} else {
			break;
		}
	}
	if (!digit)
		return 0;
	while (*p == ' ')
		p++;
	if (p[0] == 'm' && (p[1] == 'W' || p[1] == 'w'))
		return whole;				// mW: no fractions that matter
	if (p[0] == 'W' || p[0] == 'w')
		return whole * 1000u + frac * 1000u / div;
	return 0;
}
