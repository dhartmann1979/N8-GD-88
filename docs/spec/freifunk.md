<!-- SPDX-License-Identifier: MIT -->
<!-- Copyright (c) 2026 Die N8schicht -->

# Freifunk lock (N8)

N8 firmware keeps the licence-free bands legal. The rules are in `core/radio/freifunk.c` (`CONFIG_FREIFUNK`, on in
the firmware), checked by `tests/host/freifunkTest.c`.

| Band | Channels | Modes | Width | Power |
|---|---|---|---|---|
| PMR446 | 16, 446.00625-446.19375 MHz, 12.5 kHz apart | FM and DMR (DMR446) | 12.5 kHz | at most 500 mW |
| Freenet | 6: 149.025, 149.0375, 149.050, 149.0875, 149.100, 149.1125 MHz | FM and DMR | 12.5 kHz | at most 1 W; 500 mW in the border strip |

- Receive is never limited.
- Between the channels of a band (446.000-446.200 MHz, 149.01875-149.11875 MHz) the radio does not transmit.
- On a channel every keying (PTT, replies, beacons, the hotspot, a CW ID) goes out at 12.5 kHz and at no more than
  the band's power (`freifunk_max_mw`). The highest level allowed is the last whose label (`board_power_name`) is within
  it (`radio_power_top`, `core/radio/power_top.h`). A board with no such level does not transmit there.
- The levels up to that one stay free to choose: the channel's level and the power key use them, the power key wrapping
  at the limit. A channel set higher, or to the radio's default where that is higher, runs and shows the limit's level.
- **Freifunk mode** (Settings > Talk & listen > Freifunk mode, `SETTINGS_RS_FREIFUNK` in `settings_t.rs_flags`): the
  radio transmits on these channels only.
- The mode is a key of the codeplug's settings area, 0x000A ([codeplug-settings.md](codeplug-settings.md) 3,
  `radio_opmode_rows` in `core/radio/radio_keys.h`), so a CPS can set it. A key that is present holds the mode
  (`opmode_apply`), the menu and the hub's tile write the key and then the setting (`opmode_job` in
  `core/ui/ui_svc_storage.c`), and an absent key leaves the radio's own mode alone. The N8 CPS shows it under
  Codeplug > Grundeinstellungen (`cps/lib/src/kv.dart`), with a third position that removes the key.
- **Border strip** (Settings > Talk & listen > Border strip BE/PL, `SETTINGS_RS_FF_BORDER` in `settings_t.rs_flags`,
  `radio_settings_t.freifunk_border`): within 10 km of the Belgian and Polish borders the general assignment for
  Freenet (BNetzA Vfg. 45/2025) allows 500 mW instead of 1 W. With it on, Freenet's limit (`freifunk_max_mw`) is
  `FREIFUNK_FREENET_BORDER_MW` in both operating modes; PMR446 is unchanged. The radio core hands the setting to the
  lock (`freifunk_set_border`) whenever its settings change and before every keying, so the view's power, the power
  key and every transmission follow at once. Like the mode it is a key of the settings area, 0x000B, held the same way
  (`radio_opmode_rows`); the N8 CPS sets it under Codeplug > Grundeinstellungen.
- PTT refused by the lock shows `TXDENY_FREIFUNK`: "Freifunk: PMR446/Freenet channels only".

`tx_check` (`core/radio/radio_sm.c`) refuses PTT with the channel's mode; `key_tx` enforces width, power and the
grid for every transmission, whatever keys it.
