<!-- SPDX-License-Identifier: MIT -->
<!-- Copyright (c) 2026 Die N8schicht -->
# N8-GD-88 – Handbuch

Dieses Handbuch beschreibt die N8-Firmware für das Radioddity GD-88 (baugleich Kydera DR-880UV) und den N8-GD-88 CPS.

1. [Was du brauchst](#1-was-du-brauchst)
2. [CPS installieren](#2-cps-installieren)
3. [Erster Start: verschlüsselte Datenbank](#3-erster-start-verschlüsselte-datenbank)
4. [Firmware flashen](#4-firmware-flashen)
5. [Codeplug lesen, bearbeiten, schreiben](#5-codeplug-lesen-bearbeiten-schreiben)
6. [Bluetooth: TIDRADIO TD-BL-1](#6-bluetooth-tidradio-td-bl-1)
7. [GPS, APRS und TG/PC](#7-gps-aprs-und-tgpc)
8. [Freifunk: PMR446 und Freenet](#8-freifunk-pmr446-und-freenet)
9. [Am Funkgerät](#9-am-funkgerät)
10. [Zurück zur Original-Firmware](#10-zurück-zur-original-firmware)
11. [Fehlerbehebung](#11-fehlerbehebung)

## 1. Was du brauchst

| | |
|---|---|
| Funkgerät | Radioddity GD-88 oder Kydera DR-880UV (Plus) |
| Kabel | das Programmierkabel des GD-88 (K1-Stecker, USB-Seriell-Wandler im Kabel, z. B. FTDI). Das GD-88 hat keine USB-Buchse |
| Bluetooth (optional) | der Programmieradapter TIDRADIO TD-BL-1 mit K1-Stecker, für Codeplug lesen und schreiben ohne Kabel (Abschnitt 6) |
| Rechner | Windows 10/11, Linux (x64) oder macOS 11+ |
| Original-Firmware | das Firmware-Paket des GD-88 von radioddity.com (Download-Bereich). Daraus wird die **A-Datei** (`B49E.D64.…`) gebraucht: sie liefert den Sprach-Codec |

Unterstützte A-Dateien (vom CPS an der Prüfsumme erkannt): B49E.D64.EHRSAB.007 (2022-10-27), EOPSAB.013
(2023-03-27), EOPSAB.017 (2024-05-10), EOPSAB.018 (2024-06-07), EOPSAB.021 (2025-01-19).

> [!IMPORTANT]
> Vor dem ersten Flashen mit der Radioddity-Software den Codeplug sichern. Die Original-Firmware lässt sich jederzeit
> wieder aufspielen (Abschnitt 10).

## 2. CPS installieren

- **Windows:** `N8-GD-88-CPS-…-windows-x64.zip` entpacken, `n8_gd88_cps.exe` starten. Den Treiber für das Kabel
  (FTDI oder CH340) bringt Windows meist selbst mit.
- **Linux:** `N8-GD-88-CPS-…-linux-x64.tar.gz` entpacken und im Ordner `./install.sh` ausführen (oder
  `sudo ./install.sh` für alle Nutzer). Das Skript prüft und korrigiert die Dateirechte, legt einen Starter mit Icon an
  und prüft, ob du in der Gruppe `dialout` (bzw. `uucp` bei Arch) bist; als root trägt es dich ein. Danach einmal ab-
  und wieder anmelden.
- **macOS:** `N8-GD-88-CPS-…-macos.zip` entpacken, die App in „Programme“ ziehen. Sie ist nicht signiert: beim ersten
  Start Rechtsklick › Öffnen.

## 3. Erster Start: verschlüsselte Datenbank

Beim ersten Start führt ein Assistent in vier Schritten durch die Einrichtung:

1. **Willkommen** – was gespeichert wird (Projekte, Einstellungen, Protokoll).
2. **Salz** – zufällig erzeugt; du kannst ein eigenes eintragen (Base64, mindestens 16 Bytes).
3. **Passwort (optional)** – mit Passwort wird es bei jedem Start abgefragt. Ohne Passwort ist die Datei trotzdem
   verschlüsselt, der Schlüssel hängt dann nur am Salz.
4. **Fertig** – die Datenbank wird angelegt.

![Assistent](../../screenshots/cps-wizard-salz.png)

Passwort setzen, ändern oder entfernen geht später unter *System › Datenbank & Sicherheit*.

## 4. Firmware flashen

Im CPS unter *Firmware › Firmware flashen*:

1. **N8-Firmware:** „Neueste von GitHub“ lädt die aktuelle Version für beide Chips. Alternativ eigene Dateien wählen
   (`N8-GD-88-A-…-nocodec.bin`, `N8-GD-88-B-…-nocodec.bin`).
2. **Codec-Spender:** die A-Datei aus dem Radioddity-Paket wählen. Der CPS erkennt sie und setzt den Codec auf deinem
   Rechner in die Firmware ein, für beide Chips.
3. **Port:** unter *Gerät › Verbindung* den Port des Kabels wählen.
4. **Chip A:** Funkgerät aus, Kabel in die K1-Buchse. Die **obere Seitentaste P2** halten und mit dem
   Lautstärkeknopf einschalten, bis die LED rot leuchtet und oben **IAP_A** steht. P2 loslassen. Im CPS
   „Chip A flashen“ – er löscht, schreibt und vergleicht die Prüfsumme.
5. **Chip B:** im Update-Modus **P2 lange drücken**, bis oben **IAP_B** steht (manchmal braucht es mehr als einen
   Versuch). Im CPS „Chip B flashen“.
6. Funkgerät aus- und einschalten: das N8-Startbild erscheint.

![Firmware flashen](../../screenshots/cps-firmware.png)

## 5. Codeplug lesen, bearbeiten, schreiben

Nach dem Flashen spricht das GD-88 das CPS-Protokoll der N8-Firmware über dasselbe Kabel (kein Update-Modus nötig,
das Funkgerät läuft normal).

1. *Gerät › Verbindung:* Port des Kabels oder den Bluetooth-Adapter wählen, „Verbindung prüfen“.
2. *Gerät › Lesen & Schreiben:* „Codeplug lesen“.
3. Bearbeiten unter *Codeplug*: Allgemein (Rufzeichen, DMR-ID, Startzeilen), Kanäle, Zonen, Kontakte, RX-Gruppen.
4. „Codeplug schreiben“ – das Funkgerät speichert und startet neu. Über Bluetooth schreibt das CPS nur die Teile, die
   sich seit dem Lesen geändert haben.

Mit dem Disketten-Symbol oben rechts (oder Strg+S) wird der Codeplug als Projekt in der verschlüsselten Datenbank
gespeichert. Unter *Gerät › Projekte* lassen sich Projekte wieder öffnen; *Exportieren* sichert ein Abbild als
`.n8cp`-Datei.

![Lesen & Schreiben](../../screenshots/cps-schreiben.png)
![Kanäle](../../screenshots/cps-kanaele.png)
![Kanal bearbeiten](../../screenshots/cps-kanal-dialog.png)
![Zonen](../../screenshots/cps-zonen.png)

## 6. Bluetooth: TIDRADIO TD-BL-1

Der TD-BL-1 steckt wie das Kabel in der K1-Buchse und funkt per Bluetooth LE zum Rechner. Damit liest und schreibst
du den Codeplug ohne Kabel. Die Firmware flashst du weiter nur mit dem Kabel: der Update-Modus des Geräts verträgt
die Pausen einer Funkverbindung nicht, und ein abgebrochener Flash-Vorgang lässt einen Chip leer zurück.

1. Adapter in die K1-Buchse stecken, Funkgerät einschalten (N8-Firmware, normaler Betrieb).
2. *Gerät › Verbindung:* im Block **Bluetooth** auf das Such-Symbol klicken. Programmieradapter stehen oben in der
   Liste. Den Adapter wählen.
3. **Verbindung prüfen.** Beim ersten Mal fragt das CPS die Baudrate des Adapters ab (ab Werk oft 9600), stellt sie
   auf 115200 um, startet den Adapter neu und verbindet sich wieder. Das dauert einige Sekunden und ist danach im
   Adapter gespeichert.
4. **Geschwindigkeit messen** liest 8 KB und zeigt Durchsatz, Wiederholungen und die Zeit für einen ganzen Codeplug.

![Verbindung](../../screenshots/cps-verbindung.png)

Was das CPS über Bluetooth anders macht:

| | |
|---|---|
| Stückgröße | 20 Byte funktionieren mit jedem Adapter und Rechner. 64, 128 oder 180 Byte sind schneller, wenn beide sie können. Gibt es Wiederholungen, wieder kleiner stellen |
| Lesen | die Blockgröße wächst bei fehlerfreier Verbindung bis 2 KB und halbiert sich bei Fehlern |
| Schreiben | nur geänderte 4-KB-Sektoren. Vorher liest das CPS die Gerätekennung zurück: passt sie nicht zum gelesenen Codeplug (anderes Gerät), schreibt es alles |
| Doppelte Meldungen | manche Linux-Rechner (BlueZ) melden jedes Paket zweimal. Das CPS erkennt das und filtert sie |
| Firmware | wartet bis 600 ms auf eine zerstückelte Anfrage (sonst 50 ms) |

Systemvoraussetzungen: Windows 10/11 mit Bluetooth LE, macOS 11+ (beim ersten Suchen den Bluetooth-Zugriff erlauben),
Linux mit laufendem BlueZ (`bluetoothd`).

## 7. GPS, APRS und TG/PC

Das GD-88 hat einen GPS-Empfänger. Die N8-Firmware sendet die Position auf diese Wege:

| Funktion | Was passiert | Einstellen |
|---|---|---|
| Position im DMR-Ruf (in-band) | bei jedem Sprachruf geht die Position als GPS-Info im Ruf mit, ohne eigenes Datenpaket | pro Kanal und Zeitschlitz im CPS, oder für alle Rufe am Gerät |
| APRS über DMR | Positionsberichte an das APRS-Gateway von BrandMeister (262999, Region Europa) | am Gerät; ab Werk an |
| APRS über FM | AX.25-Baken mit 1200 Baud | APRS-Konfiguration im CPS, im Kanal ausgewählt |
| GPS-Abfragen (LRRP) | das Gerät beantwortet Standortanfragen | am Gerät |

**Im CPS** unter *Codeplug › GPS & APRS*:

- **Position in DMR-Rufen:** „Alle DMR-Kanäle einschalten“ setzt die Position für den Zeitschlitz jedes DMR-Kanals.
  Einzeln geht es im Kanal-Dialog mit den Schaltern **TS 1** und **TS 2**. Die Kanalliste zeigt das in der Spalte
  *Position*.
- **APRS-Konfigurationen:** bis zu 8, je mit Name, SSID, Symbol, Kommentar (23 Zeichen), Pfad 1 und 2,
  APRS-Frequenz und Positions-Unschärfe. Im Kanal-Dialog wählst du die Konfiguration für den Kanal.

![GPS & APRS](../../screenshots/cps-aprs.png)
![APRS-Konfiguration](../../screenshots/cps-aprs-dialog.png)

**Am Funkgerät** unter *Einstellungen › Standort*: GPS ein, Positionsquelle (GPS, fest oder automatisch), feste
Position für Orte ohne GPS-Empfang, „In DMR-Rufen senden“ (für alle DMR-Rufe) und „GPS-Abfragen beantworten“.

**Sprechgruppe (TG) und Einzelruf (PC):** Ein Kontakt ist entweder eine Sprechgruppe, ein Einzelruf an eine DMR-ID
oder ein Alle-Ruf. Im Kontakt-Dialog wählst du die Art mit einem Klick. **BrandMeister DE** legt die üblichen Ziele an:
Lokal 9, Weltweit 91, Europa 92, D-A-CH 920, Deutschland 262, die Regionen 2621 bis 2629 sowie Echotest 262997 und
Trennen 4000 als Einzelruf. Vorhandene Kontakte werden nicht doppelt angelegt. Im Kanal-Dialog zeigt die Auswahl
*TX-Kontakt* zu jedem Kontakt TG oder PC und die Nummer.

![Kontakte](../../screenshots/cps-kontakte.png)
![BrandMeister DE](../../screenshots/cps-kontakte-bm.png)

## 8. Freifunk: PMR446 und Freenet

*Codeplug › Freifunk-Kanäle* legt die 16 PMR446-Kanäle und die 6 Freenet-Kanäle an (auf Wunsch auch 16 DMR446-Kanäle)
und eine Zone „Freifunk“.

Die Firmware schützt diese Bänder selbst, egal was im Codeplug steht:

| Band | Senden |
|---|---|
| PMR446, 446,00625-446,19375 MHz | nur auf den 16 Kanälen, FM oder DMR, 12,5 kHz, höchstens 500 mW |
| Freenet, 149,025-149,1125 MHz | nur auf den 6 Kanälen, nur FM, 12,5 kHz, höchstens 500 mW |
| zwischen den Kanälen | gar nicht |
| alles andere | wie gewohnt; mit **Freifunk-Modus** gar nicht |

Den Freifunk-Modus schaltest du am Funkgerät ein: *Einstellungen › Sprechen & Hören › Freifunk-Modus*. Dann sendet
das GD-88 nur noch auf PMR446 und Freenet – praktisch für Geräte, die ohne Amateurfunk-Zulassung genutzt werden.
Empfangen geht immer überall.

![Freifunk-Kanäle](../../screenshots/cps-freifunk.png)
![Freifunk-Modus am Gerät](../../screenshots/firmware/freifunk_modus.png)

## 9. Am Funkgerät

- **Sprache:** Deutsch ist eingestellt. Wechseln unter *Einstellungen › Anzeige › Sprache*.
- **Theme:** „N8“ ist eingestellt. Hell, Hoher Kontrast und Nacht (rot) unter *Einstellungen › Anzeige › Theme*.
- **Zweikanal:** SK1 (über PTT) wechselt zwischen A und B, lang gedrückt schaltet Zweikanal-Betrieb ein und aus.
- **Über:** *Einstellungen › Erweitert › Über* zeigt Version, Build und Lizenz.

| | |
|---|---|
| ![Start](../../screenshots/firmware/boot.png) | ![Kanäle](../../screenshots/firmware/channels.png) |
| ![Einstellungen](../../screenshots/firmware/settings.png) | ![Sprache](../../screenshots/firmware/sprache.png) |

## 10. Zurück zur Original-Firmware

Mit dem Radioddity-Updater aus dem Firmware-Paket, genau wie bei einem normalen Update: Update-Modus mit P2 (IAP_A),
A-Datei schreiben, P2 lang (IAP_B), B-Datei schreiben, danach den gesicherten Codeplug mit der Radioddity-CPS
zurückschreiben.

## 11. Fehlerbehebung

| Problem | Lösung |
|---|---|
| „Keine Antwort“ bei Verbindung prüfen | Funkgerät an? N8-Firmware drauf? Stecker ganz in die K1-Buchse? Richtigen Port gewählt? |
| Linux: Port lässt sich nicht öffnen | Gruppe `dialout` (bzw. `uucp`) fehlt: `sudo usermod -aG dialout $USER`, neu anmelden. `install.sh` prüft das |
| „Das Funkgerät hat den Update-Modus nicht gemeldet“ | P2 beim Einschalten länger halten, bis IAP_A oben steht; Kabel erst einstecken, dann einschalten |
| A-Datei wird nicht erkannt | nur die A-Dateien aus Abschnitt 1 werden unterstützt (nicht die B-Datei, kein ZIP) |
| Bluetooth: Adapter wird nicht gefunden | Funkgerät an? Adapter fest in der K1-Buchse? Ist er noch mit einer anderen App oder einem Handy verbunden? Bluetooth am Rechner an (Linux: `bluetoothd` läuft)? |
| Bluetooth: „Die Adapter-Baudrate ließ sich nicht … stellen“ | Funkgerät und Adapter einmal aus- und wieder einschalten, dann erneut prüfen |
| Bluetooth: viele Wiederholungen oder Abbrüche | Stückgröße auf 20 Byte stellen, Rechner näher ans Funkgerät |
| Bluetooth: Firmware flashen gesperrt | gewollt: zum Flashen das Kabel wählen (Abschnitt 4) |
| Prüfsumme passt nicht | erneut flashen; Kabel nicht bewegen |
| Am Gerät „Kein Codec: Sprache aus“ | erneut mit dem CPS flashen und die richtige A-Datei wählen |
| PTT zeigt „Freifunk: nur PMR446/Freenet-Kanäle“ | Freifunk-Modus ist an, oder die Frequenz liegt zwischen den PMR/Freenet-Kanälen |
