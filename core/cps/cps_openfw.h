// SPDX-License-Identifier: MIT
// Copyright (c) 2026 The RadioFoundry Authors
// Copyright (c) 2026 Die N8schicht (Bluetooth adapter tolerance)
//
// The open-firmware CPS protocol shim
// (docs/spec/open-firmware-cps.md, our behavior in docs/spec/cps-protocol.md 2): lets qdmr's open-firmware drivers and
// the open-firmware CPS read and write the codeplug over the host port. The radio presents the open-firmware image
// directly (it is our storage today); writes go through the sector journal (core/storage), and the radio's own areas
// (settings, journal, native codeplug reserve) can't be written. CONFIG_CPS_OPENFW.
//
// The engine (cps_openfw.c) has no RTOS: the host link task feeds it bytes, and it calls cps_io_t for its replies
// and for the reboot; cps_port.c is the firmware glue, the host tests drive it directly.
#ifndef RFOUNDRY_CPS_OPENFW_H
#define RFOUNDRY_CPS_OPENFW_H

#include <stdint.h>
#include <stdbool.h>
#include <stddef.h>

#define CPS_REQUEST_MAX		2048	// the request buffer (open-firmware-cps.md 1.1)
#define CPS_REPLY_MAX		32768	// longest read reply payload: streamed, so not bound by a buffer (open-firmware-cps.md 2.1)
#define CPS_GAP_MS		3	// quiet that ends a request whose length the header doesn't give
// N8: quiet that ends a request still short of the length its header gives. 600 ms instead of 50, so a Bluetooth
// programming adapter on the cable port (a BLE UART such as the TIDRADIO TD-BL-1) can deliver a request in 20-byte
// pieces with its connection interval's pauses (15-100 ms) between them
#define CPS_STALL_MS		600
#define CPS_SESSION_MS		10000	// a session ends this long after the last byte (pending sector dropped)

typedef struct {
	void (*write)(const uint8_t *buf, size_t len);	// bytes to the host
	// "Save and reboot" (save) or "reboot" after the reply went out; NULL = not possible
	void (*reboot)(bool save);
} cps_io_t;

typedef struct {
	uint32_t requests;	// requests handled
	uint32_t reads;		// R requests answered with data
	uint32_t commits;	// sectors written (X 3)
	uint32_t refused;	// requests answered '-' as an error (bad area, protected sector, ...)
	uint32_t overflows;	// requests longer than CPS_REQUEST_MAX
	uint32_t junk;		// bytes dropped because no request starts with them (line noise)
	uint32_t reboots_ignored;	// C 6 0 / 1 without C 0 before it (stray bytes)
	uint8_t last;		// first byte of the last request
	bool session;		// a CPS session is going on
	bool pending;		// a sector is prepared (X 1) and not committed yet
} cps_stats_t;

void cps_init(const cps_io_t *io);
// Bytes from the host, or len 0 as a tick (the host link calls it every few ms in a CPS session: gap-terminated
// requests complete, the session times out)
void cps_feed(const uint8_t *buf, size_t len, uint32_t now_ms);
void cps_get_stats(cps_stats_t *s);
// A request can start with this byte (any other is noise on the line)
bool cps_request_start(uint8_t b);
// Part of a request is held (waiting for the rest of it, or dropping an overlong one until the gap)
bool cps_mid_request(void);

// Firmware: set up the engine on the host link (cps_port.c)
void cps_openfw_start(void);

// The live VFO in the image (open-firmware-cps.md 2.2), shared with the fast codeplug protocol (cps_fast.c). Overlay:
// the bytes of buf (flash addresses addr .. addr + len) inside the VFO A record become the live VFO, when one is set.
// Written: a sector about to be written at addr (STORAGE_SECTOR bytes) whose VFO A record differs from the live VFO
// gives the VFO its settings
void cps_openfw_vfo_overlay(uint32_t addr, uint8_t *buf, uint32_t len);
void cps_openfw_vfo_written(uint32_t addr, const uint8_t *data, uint32_t now_ms);

#endif
