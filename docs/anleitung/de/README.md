<!-- SPDX-License-Identifier: MIT -->
<!-- Copyright (c) 2026 Die N8schicht -->
# N8-GD-88 – Handbuch

Dieses Handbuch beschreibt die N8-Firmware für das Radioddity GD-88 (baugleich Kydera DR-880UV) und den N8-GD-88 CPS.

1. [Was du brauchst](#1-was-du-brauchst)
2. [CPS installieren](#2-cps-installieren)
3. [Erster Start: verschlüsselte Datenbank](#3-erster-start-verschlüsselte-datenbank)
4. [Firmware flashen](#4-firmware-flashen)
5. [Codeplug lesen, bearbeiten, schreiben](#5-codeplug-lesen-bearbeiten-schreiben)
6. [Freifunk: PMR446 und Freenet](#6-freifunk-pmr446-und-freenet)
7. [Am Funkgerät](#7-am-funkgerät)
8. [Zurück zur Original-Firmware](#8-zurück-zur-original-firmware)
9. [Fehlerbehebung](#9-fehlerbehebung)

## 1. Was du brauchst

| | |
|---|---|
| Funkgerät | Radioddity GD-88 oder Kydera DR-880UV (Plus) |
| Kabel | das Programmierkabel des GD-88 (K1-Stecker, USB-Seriell-Wandler im Kabel, z. B. FTDI). Das GD-88 hat keine USB-Buchse |
| Rechner | Windows 10/11, Linux (x64) oder macOS 11+ |
| Original-Firmware | das Firmware-Paket des GD-88 von radioddity.com (Download-Bereich). Daraus wird die **A-Datei** (`B49E.D64.…`) gebraucht: sie liefert den Sprach-Codec |

Unterstützte A-Dateien (vom CPS an der Prüfsumme erkannt): B49E.D64.EHRSAB.007 (2022-10-27), EOPSAB.013
(2023-03-27), EOPSAB.017 (2024-05-10), EOPSAB.018 (2024-06-07), EOPSAB.021 (2025-01-19).

> [!IMPORTANT]
> Vor dem ersten Flashen mit der Radioddity-Software den Codeplug sichern. Die Original-Firmware lässt sich jederzeit
> wieder aufspielen (Abschnitt 8).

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

1. *Gerät › Verbindung:* Port wählen, „Verbindung prüfen“.
2. *Gerät › Lesen & Schreiben:* „Codeplug lesen“.
3. Bearbeiten unter *Codeplug*: Allgemein (Rufzeichen, DMR-ID, Startzeilen), Kanäle, Zonen, Kontakte, RX-Gruppen.
4. „Codeplug schreiben“ – das Funkgerät speichert und startet neu.

Mit dem Disketten-Symbol oben rechts (oder Strg+S) wird der Codeplug als Projekt in der verschlüsselten Datenbank
gespeichert. Unter *Gerät › Projekte* lassen sich Projekte wieder öffnen; *Exportieren* sichert ein Abbild als
`.n8cp`-Datei.

![Kanäle](../../screenshots/cps-kanaele.png)
![Kanal bearbeiten](../../screenshots/cps-kanal-dialog.png)
![Zonen](../../screenshots/cps-zonen.png)

## 6. Freifunk: PMR446 und Freenet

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

## 7. Am Funkgerät

- **Sprache:** Deutsch ist eingestellt. Wechseln unter *Einstellungen › Anzeige › Sprache*.
- **Theme:** „N8“ ist eingestellt. Hell, Hoher Kontrast und Nacht (rot) unter *Einstellungen › Anzeige › Theme*.
- **Zweikanal:** SK1 (über PTT) wechselt zwischen A und B, lang gedrückt schaltet Zweikanal-Betrieb ein und aus.
- **Über:** *Einstellungen › Erweitert › Über* zeigt Version, Build und Lizenz.

| | |
|---|---|
| ![Start](../../screenshots/firmware/boot.png) | ![Kanäle](../../screenshots/firmware/channels.png) |
| ![Einstellungen](../../screenshots/firmware/settings.png) | ![Sprache](../../screenshots/firmware/sprache.png) |

## 8. Zurück zur Original-Firmware

Mit dem Radioddity-Updater aus dem Firmware-Paket, genau wie bei einem normalen Update: Update-Modus mit P2 (IAP_A),
A-Datei schreiben, P2 lang (IAP_B), B-Datei schreiben, danach den gesicherten Codeplug mit der Radioddity-CPS
zurückschreiben.

## 9. Fehlerbehebung

| Problem | Lösung |
|---|---|
| „Keine Antwort“ bei Verbindung prüfen | Funkgerät an? N8-Firmware drauf? Stecker ganz in die K1-Buchse? Richtigen Port gewählt? |
| Linux: Port lässt sich nicht öffnen | Gruppe `dialout` (bzw. `uucp`) fehlt: `sudo usermod -aG dialout $USER`, neu anmelden. `install.sh` prüft das |
| „Das Funkgerät hat den Update-Modus nicht gemeldet“ | P2 beim Einschalten länger halten, bis IAP_A oben steht; Kabel erst einstecken, dann einschalten |
| A-Datei wird nicht erkannt | nur die A-Dateien aus Abschnitt 1 werden unterstützt (nicht die B-Datei, kein ZIP) |
| Prüfsumme passt nicht | erneut flashen; Kabel nicht bewegen |
| Am Gerät „Kein Codec: Sprache aus“ | erneut mit dem CPS flashen und die richtige A-Datei wählen |
| PTT zeigt „Freifunk: nur PMR446/Freenet-Kanäle“ | Freifunk-Modus ist an, oder die Frequenz liegt zwischen den PMR/Freenet-Kanälen |
