// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
// The bar meter's motion (core/ui/meter_ballistics.c): up fast, down slower, the peak mark held then sinking, settled
// once there, and a reading after a long pause still moving the bar
#include <stdio.h>
#include "ui/meter_ballistics.h"

static int checks, failures;
#define CHECK(c) do { checks++; if (!(c)) { failures++; printf("FAIL %s:%d: %s\n", __FILE__, __LINE__, #c); } } while (0)

// Steps at 20 frames a second from t until the bar settles or n frames pass; returns the frames it took
static int run(meter_ballistics_t *m, int32_t target, uint32_t *t, int n)
{
	for (int i = 1; i <= n; i++) {
		*t += METER_FRAME_MS;
		if (!meter_ballistics_step(m, target, *t) && m->pos == target)
			return i;
	}
	return n + 1;
}

int main(void)
{
	meter_ballistics_t m;
	uint32_t t = 1000;

	// The first step is at the reading: nothing to animate from
	meter_ballistics_reset(&m);
	CHECK(!meter_ballistics_step(&m, 5 * METER_Q, t) && m.pos == 5 * METER_Q && m.peak == m.pos);

	// Up: more than half the way in the first frame, there within a few frames, never past it
	meter_ballistics_reset(&m);
	(void)meter_ballistics_step(&m, 0, t);
	t += METER_FRAME_MS;
	CHECK(meter_ballistics_step(&m, 9 * METER_Q, t));
	CHECK(m.pos > 9 * METER_Q / 2 && m.pos < 9 * METER_Q);
	int up = run(&m, 9 * METER_Q, &t, 40);
	CHECK(up <= 5 && m.pos == 9 * METER_Q);

	// Down: slower than up, but settled within a second and a half, the peak mark held at the top meanwhile
	uint32_t t0 = t;
	t += METER_FRAME_MS;
	(void)meter_ballistics_step(&m, 1 * METER_Q, t);
	CHECK(m.pos < 9 * METER_Q && m.pos > 6 * METER_Q);	// a frame down: under a quarter of the way
	CHECK(m.peak == 9 * METER_Q);
	int down = run(&m, 1 * METER_Q, &t, 60);
	CHECK(down > up && down <= 30 && m.pos == 1 * METER_Q);
	CHECK(t - t0 < METER_PEAK_HOLD_MS || m.peak < 9 * METER_Q);

	// The peak mark: held, then sinking, then gone into the bar; no redraw asked for while it only holds
	meter_ballistics_reset(&m);
	t = 5000;
	(void)meter_ballistics_step(&m, 10 * METER_Q, t);
	t += METER_FRAME_MS;
	(void)meter_ballistics_step(&m, 0, t);
	uint32_t left = t - METER_FRAME_MS;	// the bar left its peak after the step before
	(void)run(&m, 0, &t, 200);	// the bar settles first, at 0
	CHECK(m.pos == 0);
	bool still = true;
	int sink = 0;
	for (int i = 0; i < 100 && m.peak > 0; i++) {
		t += METER_FRAME_MS;
		bool moving = meter_ballistics_step(&m, 0, t);
		if (t - left + METER_FRAME_MS < METER_PEAK_HOLD_MS)
			still = still && !moving && m.peak == 10 * METER_Q;
		else
			sink++;
	}
	CHECK(still);
	CHECK(m.peak == 0 && sink > 10 && sink < 60);
	t += METER_FRAME_MS;
	CHECK(!meter_ballistics_step(&m, 0, t));

	// A reading after a long still pause (no frame drawn): the bar still moves to it, as after one short step
	t += 5000;
	CHECK(meter_ballistics_step(&m, 7 * METER_Q, t) && m.pos > 3 * METER_Q && m.pos < 7 * METER_Q);
	(void)run(&m, 7 * METER_Q, &t, 40);

	// Two steps at the same time move nothing; a negative reading counts as none; the clock wrapping is a short step
	uint32_t p = (uint32_t)m.pos;
	CHECK(meter_ballistics_step(&m, 3 * METER_Q, t) && (uint32_t)m.pos == p);
	meter_ballistics_reset(&m);
	t = 0xFFFFFFF0u;
	(void)meter_ballistics_step(&m, 0, t);
	t += METER_FRAME_MS;	// wraps
	CHECK(meter_ballistics_step(&m, -5, t) == false && m.pos == 0);
	(void)meter_ballistics_step(&m, 4 * METER_Q, t + METER_FRAME_MS);
	CHECK(m.pos > 2 * METER_Q && m.pos < 4 * METER_Q);

	printf("meterBallisticsTest: %d checks, %d failures\n", checks, failures);
	return failures ? 1 : 0;
}
