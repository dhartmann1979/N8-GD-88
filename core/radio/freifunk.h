// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
// The Freifunk lock of N8 firmware (docs/spec/freifunk.md). Receive works everywhere. On the licence-free bands
// (PMR446: 16 channels, 446.00625-446.19375 MHz; Freenet: 6 channels at 149 MHz, FM or DMR) the radio transmits only on
// the channels themselves, at 12.5 kHz and at most 500 mW (PMR446) or 1 W (Freenet; 500 mW in the border strip, within
// 10 km of Belgium and Poland). With Freifunk mode on (Settings > Talk & listen) it transmits nowhere else. The rules are
// pure functions of the frequency and the border strip setting (freifunk_set_border) so the host tests check them.
#ifndef FREIFUNK_H
#define FREIFUNK_H

#include <stdbool.h>
#include <stdint.h>

#define FREIFUNK_PMR_MAX_MW	500u
#define FREIFUNK_FREENET_MAX_MW	1000u
#define FREIFUNK_FREENET_BORDER_MW	500u	// within 10 km of the Belgian and Polish borders (BNetzA Vfg. 45/2025)
#define FREIFUNK_PMR_CHANNELS	16u
#define FREIFUNK_FREENET_CHANNELS	6u

typedef enum {
	FREIFUNK_NONE,		// not a licence-free frequency
	FREIFUNK_PMR446,	// one of the 16 PMR446 channels
	FREIFUNK_FREENET,	// one of the 6 Freenet channels
	FREIFUNK_OFF_GRID,	// inside a licence-free band but not on one of its channels
} freifunk_band_t;

typedef enum {
	FREIFUNK_TX_OK,
	FREIFUNK_TX_OFF_GRID,	// in PMR446 or Freenet, but between the channels
	FREIFUNK_TX_ONLY_FREE,	// Freifunk mode: only the licence-free channels
} freifunk_tx_t;

// Which licence-free band, if any, hz is in
freifunk_band_t freifunk_band(uint32_t hz);
// The channel number (1-based) of hz in its band, 0 for none
uint8_t freifunk_channel(uint32_t hz);
// Whether the radio may transmit on hz: dmr says whether the transmission is digital (DMR, P25, NXDN), only whether
// Freifunk mode is on
freifunk_tx_t freifunk_tx_check(uint32_t hz, bool digital, bool only);
// True when a transmission on hz must keep to the licence-free limits (12.5 kHz, freifunk_max_mw)
bool freifunk_limited(uint32_t hz);
// The most a transmission on hz may run, in mW: the band's limit on a licence-free channel, 0 for no limit
uint32_t freifunk_max_mw(uint32_t hz);
// The border strip: on, Freenet's limit is FREIFUNK_FREENET_BORDER_MW. The radio core sets it from its settings
// (radio_settings_t.freifunk_border) before it checks a transmission and whenever they change
void freifunk_set_border(bool on);
bool freifunk_border(void);
// A power label's milliwatts ("500mW", "2.5W", "1 W"); 0 when it isn't one
uint32_t freifunk_label_mw(const char *label);

#endif
