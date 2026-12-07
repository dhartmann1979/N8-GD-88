// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
// A bar meter's motion (meter_ballistics.h)
#include "ui/meter_ballistics.h"

#include <string.h>

void meter_ballistics_reset(meter_ballistics_t *m)
{
	memset(m, 0, sizeof *m);
}

// A first-order step over dt toward the reading: dt / (dt + tau) of the way, so a slow frame never overshoots
static int32_t approach(int32_t from, int32_t to, uint32_t dt, uint32_t tau)
{
	int64_t d = (int64_t)to - from;
	return from + (int32_t)(d * (int64_t)dt / (int64_t)(dt + tau));
}

bool meter_ballistics_step(meter_ballistics_t *m, int32_t target, uint32_t now_ms)
{
	if (target < 0)
		target = 0;
	if (!m->started) {
		m->started = true;
		m->last_ms = now_ms;
		m->pos = target;
		m->peak = target;
		m->peak_ms = now_ms;
		return false;
	}
	uint32_t dt = now_ms - m->last_ms;
	m->last_ms = now_ms;
	if (dt > METER_DT_MAX_MS)
		dt = METER_DT_MAX_MS;
	if (dt != 0) {
		if (target > m->pos) {
			int32_t p = approach(m->pos, target, dt, METER_RISE_MS);
			m->pos = p > m->pos ? p : m->pos + 1;
		} else if (target < m->pos) {
			int32_t p = approach(m->pos, target, dt, METER_FALL_MS);
			int32_t floor_step = (int32_t)(METER_FALL_MIN_QS * dt / 1000u);
			if (m->pos - p < floor_step)
				p = m->pos - (floor_step > 0 ? floor_step : 1);
			m->pos = p < target ? target : p;
		}
		int32_t d = target - m->pos;
		if (d < METER_SNAP_Q && d > -METER_SNAP_Q)
			m->pos = target;
		if (m->peak > m->pos && now_ms - m->peak_ms >= METER_PEAK_HOLD_MS) {
			int32_t fall = (int32_t)(METER_PEAK_FALL_QS * dt / 1000u);
			m->peak -= fall > 0 ? fall : 1;
		}
	}
	if (m->peak <= m->pos) {	// the hold starts when the bar leaves its peak
		m->peak = m->pos;
		m->peak_ms = now_ms;
	}
	// A held peak mark stands still: no redraw for it until the frame before it starts to sink
	return m->pos != target || (m->peak > m->pos && now_ms - m->peak_ms + METER_FRAME_MS >= METER_PEAK_HOLD_MS);
}
