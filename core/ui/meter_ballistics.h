// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
// A bar meter's motion (docs/spec/ui.md 2.6): the bar follows its reading as an analog meter's needle does, up fast
// and down slower, with a peak mark that holds a moment and then sinks. Positions are fixed point, METER_Q to a
// segment, so a bar can be drawn to the pixel between its segments. Pure: no drawing, the caller gives the time.
#ifndef METER_BALLISTICS_H
#define METER_BALLISTICS_H

#include <stdbool.h>
#include <stdint.h>

#define METER_Q			256	// one segment
#define METER_RISE_MS		15	// time constant up: 70 % of the way in a frame at 30 a second
#define METER_FALL_MS		180	// time constant down
#define METER_FALL_MIN_QS	(2 * METER_Q)	// ... and at least 2 segments a second, so it settles
#define METER_SNAP_Q		(METER_Q / 16)	// closer than this is there (under a pixel of a segment)
#define METER_PEAK_HOLD_MS	1000	// the peak mark stays this long
#define METER_PEAK_FALL_QS	(6 * METER_Q)	// then sinks 6 segments a second
#define METER_FRAME_MS		33	// the frame while a meter moves: 30 a second (ui.c FRAME_METER_MS)
#define METER_DT_MAX_MS		(2 * METER_FRAME_MS)	// a longer pause (a still screen, another screen) counts as this:
						// a reading that comes after it still moves the bar

typedef struct {
	int32_t pos;		// the bar, in METER_Q to a segment
	int32_t peak;		// the peak mark, the same (never below pos)
	uint32_t peak_ms;	// when the peak was last raised
	uint32_t last_ms;	// the last step
	bool started;		// stepped at least once
} meter_ballistics_t;

void meter_ballistics_reset(meter_ballistics_t *m);
// One step toward target (>= 0) at now_ms; the first step after a reset is at the target. True while the bar or its
// peak mark still moves, so a redraw is due
bool meter_ballistics_step(meter_ballistics_t *m, int32_t target, uint32_t now_ms);

#endif
