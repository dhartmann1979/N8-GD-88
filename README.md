<!-- SPDX-License-Identifier: MIT -->
<!-- Copyright (c) 2026 Die N8schicht -->
<p align="center">
  <img src="docs/icons/n8-logo.png" height="72" alt="N8">
</p>

<h1 align="center">N8-GD-88</h1>

<p align="center">
  Firmware im N8-Design für das <b>Radioddity GD-88</b> (Kydera DR-880UV) – mit N8-CPS als App für Windows, Linux und macOS.<br>
  Ein Projekt von <b>Die N8schicht</b>.
</p>

> [!NOTE]
> **Version 26.12.** Die erste Versionsreihe ohne Vorschau-Kennzeichen. Sie baut auf der GD-88-Portierung von RadioFoundry
> auf, die dort noch in Arbeit ist (Pull Request #183). Was am Gerät erprobt ist und was nur im Simulator, steht im
> [Handbuch, Abschnitt 18](docs/anleitung/de/README.md#18-stand-der-erprobung). Vor dem Flashen die Original-Firmware
> und den Codeplug mit der Hersteller-Software sichern; zurück geht es jederzeit über den Update-Modus.

<p align="center">
  <img src="docs/screenshots/firmware/boot.png" width="320" alt="Startbild">
  <img src="docs/screenshots/firmware/home_dual.png" width="320" alt="Zweikanal-Betrieb">
  <img src="docs/screenshots/firmware/freifunk_modus.png" width="320" alt="Freifunk-Modus">
</p>
<p align="center">
  <img src="docs/screenshots/firmware/menu.png" width="320" alt="N8-Menü">
  <img src="docs/screenshots/firmware/einstellungen.png" width="320" alt="Einstellungen mit Symbolen">
  <img src="docs/screenshots/firmware/gps.png" width="320" alt="GPS und Diagnose">
</p>

## Was drin ist

**Firmware** (beide Chips des GD-88, A und B):

- **N8-Design:** Theme „N8“ als Standard – Nachtblau-Schwarz, Statusleiste und Markierung in N8-Blau `#5ac8fa`.
- **N8-Menü:** Das Hauptmenü ist ein Icon-Menü wie beim Original (Kacheln mit großen Symbolen). Jede Seite mit Titel
  trägt oben den N8-Banner mit Mondsichel-Logo und einer Linie in N8-Blau. Einstellungen, Werkzeuge und die Aktionen
  auf einem Kontakt haben ein eigenes Iconset (38 Symbole). Neu im Menü:
  **8 GPS & Diagnose**, **9 dAPRS im Ruf** (Position in jedem DMR-Ruf an/aus) und **0 Ziel TG/PC**.
  Startbild mit Mondsichel, drei Sternen und „N8“, Gerätename in N8-Blau, Segmentbalken und den eigenen Startzeilen.
  Die anderen Themes (Hell, Hoher Kontrast, Nacht) bleiben wählbar.
- **Deutsch als Standardsprache:** alle 1.156 Texte der Oberfläche übersetzt. Englisch, Spanisch und weitere
  Sprachen sind unter *Einstellungen › Anzeige › Sprache* wählbar.
- **Leistung auf einen Blick:** fünf Stufen (100 mW, 500 mW, 1 W, 2,5 W, 5 W) als Abzeichen mit Balken und Wattzahl
  auf dem Startbildschirm. Auf PMR446 und Freenet frei wählbar bis zur Grenze (500 mW, 1 W).
- **Messfeld auf dem Startbildschirm:** S-Meter in S-Stufen, bei DMR die Bitfehlerrate (BER), beim Senden der
  Mikrofonpegel. Am GPS-Symbol die Zahl der Satelliten.
- **Zweikanal-Anzeige:** der gewählte Kanal groß mit Frequenz und Messfeld, der zweite Empfänger klein darunter mit
  eigenem S-Meter.
- **Betriebsart** Amateurfunk oder Freifunk als Kachel im Menü, in der Statuszeile als AFU oder FREI; auch im CPS
  einstellbar (*Codeplug › Grundeinstellungen*).
- **Freifunk-Sperre:** Auf PMR446 (16 Kanäle, FM und DMR) und Freenet (6 Kanäle, FM und DMR) wird nur auf den Kanälen,
  mit 12,5 kHz und höchstens 500 mW (PMR446) oder 1 W (Freenet; im **Grenzstreifen** zu Belgien und Polen 500 mW, am
  Gerät und im CPS schaltbar) gesendet. Der **Freifunk-Modus** (*Einstellungen › Sprechen & Hören*) erlaubt
  das Senden nur noch dort. Empfangen geht immer überall. Details: [docs/spec/freifunk.md](docs/spec/freifunk.md).
- **Alles von RadioFoundry:** FM, DMR (Sprache, SMS, Daten), Zweikanal-Betrieb mit dem zweiten Empfänger, Suchlauf,
  APRS, GPS, Hotspot-Modus, P25 und NXDN (laut Upstream auf dem GD-88 getestet, Leistungsstufen noch nicht am
  Wattmeter geprüft).
- **GPS, APRS und Position im DMR-Ruf:** Position als GPS-Info in jedem DMR-Ruf (pro Kanal und Zeitschlitz oder für
  alle Rufe), APRS über DMR an BrandMeister 262999 und über FM. Die N8-Grundwerte passen für Deutschland (Region
  Europa, über FM und DMR).
- **Bluetooth-tauglich:** Die Firmware wartet bis 600 ms auf zerstückelte CPS-Anfragen, damit der Programmieradapter
  TIDRADIO TD-BL-1 zuverlässig arbeitet.
- **Über-Seite:** „N8-GD-88 (RadioFoundry)“, beide Copyright-Zeilen, Betreuer Die N8schicht.

**N8-GD-88 CPS** (Flutter-App für Windows, Linux und macOS):

- **Firmware flashen** über den Update-Modus des Herstellers (IAP_A, IAP_B): neueste Version direkt von GitHub laden
  oder eigene Datei wählen. Die Seite passt ohne Scrollen ins Fenster: Ein Display im N8-Stil zeigt Anschluss,
  Version alt → neu, Chip A/B mit Fortschritt und den nächsten Schritt. Der Sprach-Codec wird **auf deinem Rechner** aus deiner Original-Firmware (A-Datei) eingesetzt
  und nie mitgeliefert.
- **Zurück zur Original-Firmware** mit vollem Flash: A- und B-Datei des Herstellers wählen, das CPS prüft sie an der
  Prüfsumme und schreibt den ganzen 1-MB-Bereich jedes Chips neu. Nichts von N8 bleibt stehen.
- **Codeplug lesen und schreiben:** Kanäle (bis 1024), Zonen (68 × 80 Kanäle), Kontakte (1024), RX-Gruppen,
  Rufzeichen, DMR-ID und Startzeilen. Fertige **Freifunk-Kanäle** (PMR446, Freenet, optional in DMR) mit einem Klick.
- **Grundeinstellungen:** Betriebsart (Amateurfunk/Freifunk), Grenzstreifen BE/PL und Hinweistöne im Codeplug voreinstellen, als Vorlage
  (`.n8set`) sichern und in andere Codeplugs laden.
- **Bluetooth mit dem TIDRADIO TD-BL-1:** Codeplug ohne Kabel lesen und schreiben. Das CPS stellt den Adapter
  selbst auf 115200 Baud, passt Block- und Stückgröße der Verbindung an, filtert doppelte Meldungen und schreibt nur
  geänderte Sektoren. „Geschwindigkeit messen“ zeigt Durchsatz und Fehler. Firmware flashen bleibt aus Sicherheitsgründen
  beim Kabel.
- **GPS & APRS:** Position im DMR-Ruf pro Kanal und Zeitschlitz (oder alle DMR-Kanäle mit einem Klick), bis zu 8
  APRS-Konfigurationen (SSID, Symbol, Kommentar, Pfade, Frequenz, Unschärfe), Auswahl im Kanal.
- **Mehrfachauswahl in allen Listen:** Kanäle, Kontakte, Zonen und RX-Gruppen gemeinsam löschen, Leistung für viele
  Kanäle auf einmal setzen.
- **Bandplan & Relais:** Kanäle aus dem Bandplan (2 m, 70 cm) und aus Relaislisten erzeugen, analog und digital,
  zum Senden oder nur zum Hören (auch im Freifunk-Modus). FM- und DMR-Relais im Umkreis deines Locators direkt aus der
  Umkreissuche von **repeatermap.de**, mit CTCSS und Color Code aus den Bemerkungen, DMR-Relais von RadioID.net.
- **Sprechgruppen-Liste der N8schicht** (über 1400 TGs) und **DMR-ID-Datenbank von FreeRadioID.net** (Rufzeichen und
  Namen bei Rufen, D-A-CH voreingestellt, wahlweise alle RadioID.net-IDs).
- **Sprechgruppe und Einzelruf (TG/PC):** Art pro Kontakt mit einem Klick, Vorlagen für BrandMeister Deutschland
  (9, 91, 92, 920, 262, 2621–2629, Echotest 262997, Trennen 4000).
- **Verschlüsselte Datenbank** (SQLite3MultipleCiphers, ChaCha20-Poly1305) für Projekte, Einstellungen und das
  Protokoll. Das Salz legt der Einrichtungs-Assistent an; ein Passwort ist optional.
- **N8-Design:** Kopfzeile wie beim ADN-FRN-Server, Menübaum links mit zugeklappten Gruppen, gleich hohe Blöcke,
  ganze Fensterbreite, Impressum und Datenschutz in der App.

<p align="center">
  <img src="docs/screenshots/cps-kanaele.png" width="49%" alt="CPS: Kanäle">
  <img src="docs/screenshots/cps-firmware.png" width="49%" alt="CPS: Firmware flashen">
</p>
<p align="center">
  <img src="docs/screenshots/cps-verbindung.png" width="49%" alt="CPS: Verbindung mit Bluetooth">
  <img src="docs/screenshots/cps-aprs.png" width="49%" alt="CPS: GPS und APRS">
</p>

## Download

Fertige Dateien gibt es unter [Releases](https://github.com/dhartmann1979/N8-GD-88/releases):

| Datei | Was |
|---|---|
| `N8-GD-88-CPS-<Version>-windows-x64.zip` | CPS für Windows 10/11: entpacken, `n8_gd88_cps.exe` starten |
| `N8-GD-88-CPS-<Version>-linux-x64.tar.gz` | CPS für Linux: entpacken, `./install.sh` (prüft und korrigiert die Rechte, auch den Kabelzugriff) |
| `N8-GD-88-CPS-<Version>-macos.zip` | CPS für macOS 11+ (nicht signiert: beim ersten Start Rechtsklick › Öffnen) |
| `N8-GD-88-A-<Version>-nocodec.bin` | Firmware für Chip A (Hauptchip), ohne Codec |
| `N8-GD-88-B-<Version>-nocodec.bin` | Firmware für Chip B (zweiter Empfänger), ohne Codec |
| `SHA256SUMS` | Prüfsummen |

Die Firmware-Dateien braucht man nicht von Hand: der CPS lädt sie selbst.

**Kurzanleitung:** [in sechs Schritten zum Funkbetrieb](docs/anleitung/de/kurzanleitung.md)

**Handbuch:** [docs/anleitung/de](docs/anleitung/de/README.md) – Installation, Flashen, Codeplug, Freifunk, zurück
zur Original-Firmware, Fehlerbehebung.

## Aufbau

```
boards/gd88, boards/gd88b   das GD-88 (Chip A und Chip B), von RadioFoundry
core/                       Funk, DMR, Oberfläche (N8-Theme, Startbild, Freifunk-Sperre: core/radio/freifunk.c)
core/ui/lang/de.po          die deutsche Übersetzung
cps/                        N8-GD-88 CPS (Flutter): lib/src = Protokolle, Codec, Datenbank; lib/ui = Oberfläche
packaging/linux/            Installer für Linux
tools/n8_cps_assets.py      Codec-Daten des GD-88 für den CPS (ohne Codec-Bytes)
tools/n8_icons.py           N8-Logo und vollständiges Icon-Set
docs/anleitung/de/          Benutzerhandbuch
docs/spec/freifunk.md       Spezifikation der Freifunk-Sperre
```

## Bauen

Firmware (braucht `csky-elf-gcc`, am einfachsten im Docker-Image von RadioFoundry):

```sh
git submodule update --init
tools/docker/csky-toolchain/run.sh make BOARD=gd88  RELEASE=v26.12b1   # Chip A
tools/docker/csky-toolchain/run.sh make BOARD=gd88b RELEASE=v26.12b1   # Chip B
# Ergebnis: build/gd88/rfoundry_gd88_install.bin, build/gd88b/rfoundry_gd88b_install.bin
```

Tests und Simulator (nur ein C-Compiler und zlib):

```sh
make -C tests/host                    # alle Host-Tests, auch freifunkTest
make -C tests/host -B uiSim UI_LANG=de && UI_LANG=de tests/host/uiSim --gallery /tmp/galerie
```

CPS (Flutter 3.50):

```sh
cd cps && flutter pub get && flutter test && flutter build linux   # oder windows / macos
```

Ohne Funkgerät lässt sich der CPS gegen den CPS-Code der Firmware testen:
`socat PTY,link=/tmp/gd88,raw,echo=0 EXEC:"tests/host/cpsSim --populate"`, dann den CPS mit
`N8_EXTRA_PORTS=/dev/pts/N` starten (der echte PTY-Pfad).

## Releases

Jeder Push auf `main` baut Firmware (beide Chips) und CPS (Windows, Linux, macOS) und führt alle Tests aus. Steht in
`VERSION` eine neue Versionsnummer, veröffentlicht die CI automatisch ein GitHub-Release; die Notizen kommen aus
[CHANGELOG.md](CHANGELOG.md).

## Herkunft und Lizenz

N8-GD-88 baut auf [RadioFoundry](https://github.com/RadioFoundry/RadioFoundry) auf (MIT, © 2026 The RadioFoundry
Authors), Stand Pull Request #183 „GD-88: bring-up“. Der erste Commit ist der unveränderte Import; alle N8-Änderungen
folgen in eigenen Commits. Einzelheiten: [UPSTREAM.md](UPSTREAM.md). Die README von RadioFoundry liegt unter
[README.radiofoundry.md](README.radiofoundry.md).

Lizenz: MIT ([LICENSE](LICENSE)); `AUTHORS` und `CONTRIBUTORS` nennen die Urheber von RadioFoundry, die N8-Änderungen
tragen zusätzlich „Copyright (c) 2026 Die N8schicht“. Der AMBE+2-Codec gehört DVSI: er ist in keiner Datei dieses
Repositorys und keines Releases enthalten.

[Impressum](IMPRESSUM.md) · [Datenschutz](DATENSCHUTZ.md)
