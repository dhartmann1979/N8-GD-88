<!-- SPDX-License-Identifier: MIT -->
<!-- Copyright (c) 2026 Die N8schicht -->
# N8-GD-88 CPS

Flutter-App (Windows, Linux, macOS): Firmware flashen und Codeplug programmieren für das Radioddity GD-88 mit
N8-Firmware. Bedienung: [../docs/anleitung/de](../docs/anleitung/de/README.md).

| Datei | Was |
|---|---|
| `lib/src/link.dart` | serielle Leitung (libserialport), PTY für den Simulator |
| `lib/src/iap.dart` | Update-Modus des Herstellers (IAP_A, IAP_B): Erase, Seiten, Prüfsumme |
| `lib/src/codec.dart` | Codec-Einbau aus der Original-A-Datei (Port von `tools/hrc7000_codec.py`) |
| `lib/src/cps.dart` | CPS-Protokoll der Firmware (R, X 1/2/3, C) |
| `lib/src/codeplug.dart` | Codeplug-Abbild: Kanäle, Zonen, Kontakte, RX-Gruppen, Allgemein, Freifunk-Liste |
| `lib/src/db.dart` | verschlüsselte Datenbank (SQLite3MultipleCiphers, PBKDF2) |
| `lib/ui/` | Oberfläche im N8-Design |
| `assets/codec_gd88.json` | Profile, Layouts, Codec-Karten (aus `tools/n8_cps_assets.py`, ohne Codec-Bytes) |

```sh
flutter pub get
make -C ../tests/host cpsSim      # für test/cps_sim_test.dart
flutter test
flutter build linux --release --split-debug-info=build/symbols   # windows / macos auf dem jeweiligen System
```
