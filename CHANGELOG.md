<!-- SPDX-License-Identifier: MIT -->
<!-- Copyright (c) 2026 Die N8schicht -->
# Changelog

## v26.12b1 – 03.12.2026

Erste Vorschau von N8-GD-88: die RadioFoundry-Firmware für das Radioddity GD-88 im N8-Design, mit deutscher
Oberfläche, Freifunk-Sperre und eigenem CPS als App für Windows, Linux und macOS.

> **Vorschau.** Die GD-88-Portierung von RadioFoundry ist noch nicht in dessen Hauptzweig. Original-Firmware und
> Codeplug vorher sichern; zurück geht es jederzeit mit dem Radioddity-Updater.

### Firmware (Chip A und Chip B)

- **Grundlage:** RadioFoundry, Stand Pull Request #183 „GD-88: bring-up“ (Commit `9587048`, 02.12.2026), unverändert
  importiert. FM, DMR (Sprache, SMS, Daten), Zweikanal-Betrieb mit dem zweiten Empfänger, Suchlauf, APRS, GPS,
  Hotspot-Modus, P25 und NXDN laut Upstream auf dem GD-88 getestet; die Leistungsstufen sind noch nicht am Wattmeter
  geprüft.
- **N8-Theme als Standard:** Hintergrund Nachtblau `#0b0f1a`, Statusleiste, Markierung und Kanalnummern in N8-Blau
  `#5ac8fa` mit schwarzer Schrift, blaugraue Nebentexte und Linien. Das frühere „Dunkel“ heißt jetzt „N8“; Hell, Hoher
  Kontrast und Nacht bleiben.
- **N8-Startbild:** Mondsichel mit drei Sternen und „N8“, ohne Bitmap aus Kreisen und Bändern gezeichnet und damit auf
  jedem Display scharf (320×240 Farbe bis 128×64 mono). Darunter der Gerätename in N8-Blau, ein Segmentbalken wie das
  S-Meter, die eigenen Startzeilen aus dem Codeplug und die Fußzeile „N8-GD-88 <Version>“.
- **Deutsch:** vollständige Übersetzung aller 1.156 Texte (`core/ui/lang/de.po`). Das Gerät startet auf Deutsch
  (`CONFIG_LANG_DE`, `CONFIG_LANG_DEFAULT_DE`); andere Sprachen bleiben wählbar.
- **Freifunk-Sperre** (`core/radio/freifunk.c`, `CONFIG_FREIFUNK`):
  - PMR446 (16 Kanäle, FM und DMR446) und Freenet (6 Kanäle, nur FM): Senden nur auf den Kanälen, mit 12,5 kHz und
    der höchsten Leistungsstufe bis 500 mW (beim GD-88 „500mW“).
  - Zwischen den Kanälen dieser Bänder wird nicht gesendet.
  - Gilt für jede Aussendung (PTT, Antworten, Baken, Hotspot, CW-Kennung), geprüft beim Tasten selbst.
  - **Freifunk-Modus** unter *Einstellungen › Sprechen & Hören*: nur noch auf PMR446- und Freenet-Kanälen senden.
  - Gesperrtes PTT zeigt „Freifunk: nur PMR446/Freenet-Kanäle“ und „Freien Kanal wählen, Freenet nur FM“.
  - Host-Test `freifunkTest`, Spezifikation `docs/spec/freifunk.md`, Texte in allen Sprachen.
- **Über-Seite:** „N8-GD-88 (RadioFoundry)“, RadioFoundrys MIT-Lizenzzeile plus „N8: (c) 2026 Die N8schicht“,
  Betreuer aus `MAINTAINERS.n8`, Projektadresse github.com/dhartmann1979/N8-GD-88.

### N8-GD-88 CPS (neu)

- Flutter-App für **Windows, Linux und macOS** im N8-Design: Kopfzeile wie beim ADN-FRN-Server, Menübaum links
  (Gruppen zugeklappt), gleich hohe Blöcke über die ganze Fensterbreite, vollständiges Icon-Set.
- **Firmware flashen** über den Update-Modus des Herstellers: IAP_A (Hauptchip), dann IAP_B (zweiter Empfänger).
  Neueste Version direkt von GitHub oder eigene Dateien; Prüfsumme nach jedem Chip.
- **Codec-Einbau auf dem eigenen Rechner:** die A-Datei der Original-Firmware wird an der SHA-256 erkannt (fünf
  Versionen 2022-2025), der AMBE+2-Codec ausgeschnitten und in die Firmware beider Chips gesetzt – byte-genau wie
  RadioFoundrys `tools/hrc7000_codec.py` (Test gegen dessen Ausgabe). Der Codec wird nie mitgeliefert.
- **Codeplug** lesen und schreiben über das CPS-Protokoll der Firmware: Kanäle (1024), Zonen (68 × 80), Kontakte
  (1024), RX-Gruppen (76 × 32), Rufzeichen, DMR-ID, Startzeilen. Getestet gegen den echten CPS-Code der Firmware
  (`tests/host/cpsSim`).
- **Freifunk-Kanäle** mit einem Klick: PMR446 1-16, Freenet 1-6, optional DMR446, Zone „Freifunk“.
- **Verschlüsselte Datenbank:** SQLite3MultipleCiphers mit ChaCha20-Poly1305; Schlüssel per PBKDF2-HMAC-SHA256
  (120.000 Runden) aus dem Salz des Einrichtungs-Assistenten und optionalem Passwort. Projekte, Einstellungen und
  Protokoll liegen nur dort.
- Projekte speichern/öffnen, Abbild als `.n8cp` exportieren/importieren, Protokoll, Impressum und Datenschutz in der App.
- **Linux-Installer** `install.sh`: prüft und korrigiert die Dateirechte, legt Starter und Icon an und prüft den
  Zugriff auf das Programmierkabel (Gruppe `dialout`/`uucp`, als root wird sie eingetragen).

### Projekt

- Eigene CI: Host-Tests, Übersetzungsprüfung, Simulator-Screenshots, Firmware für beide Chips im C-SKY-Image von
  RadioFoundry, CPS-Tests und Builds für alle drei Systeme, automatisches Release aus `VERSION` und diesem Changelog.
- Deutsches Handbuch (`docs/anleitung/de`), Screenshots von Firmware und CPS, Herkunft (`UPSTREAM.md`), Impressum,
  Datenschutz, Icon-Set (`docs/icons`).
