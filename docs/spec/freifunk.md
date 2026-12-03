<!-- SPDX-License-Identifier: MIT -->
<!-- Copyright (c) 2026 Die N8schicht -->

# Freifunk lock (N8)

N8 firmware keeps the licence-free bands legal. The rules are in `core/radio/freifunk.c` (`CONFIG_FREIFUNK`, on in
the firmware), checked by `tests/host/freifunkTest.c`.

| Band | Channels | Modes | Width | Power |
|---|---|---|---|---|
| PMR446 | 16, 446.00625-446.19375 MHz, 12.5 kHz apart | FM and DMR (DMR446) | 12.5 kHz | at most 500 mW |
| Freenet | 6: 149.025, 149.0375, 149.050, 149.0875, 149.100, 149.1125 MHz | FM only | 12.5 kHz | at most 500 mW |

- Receive is never limited.
- Between the channels of a band (446.000-446.200 MHz, 149.01875-149.11875 MHz) the radio does not transmit.
- On a channel every keying (PTT, replies, beacons, the hotspot, a CW ID) goes out at 12.5 kHz and at the highest
  power level whose label (`board_power_name`) is 500 mW or less. A board with no such level does not transmit there.
- **Freifunk mode** (Settings > Talk & listen > Freifunk mode, `SETTINGS_RS_FREIFUNK` in `settings_t.rs_flags`): the
  radio transmits on these channels only.
- PTT refused by the lock shows `TXDENY_FREIFUNK`: "Freifunk: PMR446/Freenet channels only".

`tx_check` (`core/radio/radio_sm.c`) refuses PTT with the channel's mode; `key_tx` enforces width, power and the
grid for every transmission, whatever keys it.
