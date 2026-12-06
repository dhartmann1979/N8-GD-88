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
9. [Am Funkgerät](#9-am-funkgerät) – [Display-Variante wählen](#display-variante-von-hand-wählen), [Das N8-Menü](#91-das-n8-menü), [GPS, dAPRS und Sprechziel](#92-gps-daprs-und-sprechziel-am-gerät)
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

### Mehrfachauswahl und Löschen

Kanäle, Kontakte, Zonen und RX-Gruppen haben links ein Kästchen pro Zeile. Über der Liste stehen dann:

| Knopf | Wirkung |
|---|---|
| **Alle** / **Keine** | alle (gefilterten) Einträge wählen oder die Auswahl aufheben |
| **n löschen** (rot) | löscht die gewählten Einträge nach einer Rückfrage. Gelöschte Kanäle verschwinden auch aus allen Zonen, gelöschte Kontakte aus Kanälen und RX-Gruppen |
| **Leistung setzen** (nur Kanäle) | stellt die Leistung aller gewählten Kanäle auf einmal ein, eine der fünf Stufen oder Gerätestandard |

Einen einzelnen Kanal löschst du auch im Kanal-Dialog mit **Kanal löschen**. Bearbeiten öffnet der Stift oder ein
Klick auf den Namen. In einer Zone entfernt „n löschen“ die gewählten Kanäle nur aus der Zone. Beim Hinzufügen zu
Zonen und RX-Gruppen gibt es eine Suche und „Alle sichtbaren“.

![Kanäle mit Mehrfachauswahl](../../screenshots/cps-kanaele-auswahl.png)

### Leistung

Im Kanal-Dialog wählst du eine der fünf Stufen der Werkskalibrierung: **100 mW, 500 mW, 1 W, 2,5 W oder 5 W**, oder
„Gerätestandard“ (1 W). v26.12b7 hatte 50-mW-Zwischenstufen; die gibt es nicht mehr. Hast du in b7 eine
Zwischenstufe gespeichert, lies den Codeplug einmal mit diesem CPS und schreibe ihn zurück: Das CPS macht daraus die
Stufe darunter. Ohne diesen Schritt sendet das Gerät auf einem solchen Kanal mit 5 W.

Auf den Freifunk-Kanälen ist die Leistung bis zur Grenze frei wählbar: PMR446 100 mW oder 500 mW, Freenet 100 mW,
500 mW oder 1 W (mit Grenzstreifen 100 mW oder 500 mW).

### Bandplan & Relais: Kanäle erzeugen

*Codeplug › Bandplan & Relais* macht aus Bandplan und Relaislisten fertige Kanäle, analog und digital.

1. **Betriebsart wählen.** „Nur hören“ legt alle Amateurfunk-Kanäle als „Nur RX“ an: Du hörst Relais und Simplex, das
   Gerät sendet dort nicht. „Amateurfunk“ legt sie zum Senden an, mit Ablage, CTCSS, Color Code und Zeitschlitz; dafür
   brauchst du ein Rufzeichen.
2. **Kanalvorlagen** aus dem Bandplan ankreuzen und „In den Codeplug“:

   | Vorlage | Inhalt |
   |---|---|
   | 2 m FM-Simplex | 145,2125–145,5875 MHz im 12,5-kHz-Raster, Anruf 145,500 |
   | 70 cm FM-Simplex | 433,400–433,5875 MHz, Anruf 433,500 |
   | DMR-Simplex | DV-Anruf 145,375 und 433,450, DMR-Simplex 433,6125–433,6875 (TG 99, CC 1, TS 1) |
   | 2 m Relais-Raster | 145,600–145,7875 MHz, Ablage −600 kHz |
   | 70 cm Relais-Raster | 438,650–439,425 MHz, Ablage −7,6 MHz |
   | Nur hören | APRS 144,800 und ISS 145,800 |

3. **Relais** laden, filtern (Land, Bundesland, Band, FM/DMR, Suche), ankreuzen und „in den Codeplug“:
   - **RepeaterMap (Locator):** FM- und DMR-Relais im Umkreis deines Locators (z. B. JO41OR) von
     [repeatermap.de](https://repeatermap.de), nach Entfernung sortiert, ohne Zugangsschlüssel. Die Liste zeigt
     Locator und Entfernung. DMR-Relais kommen mit Color Code 1 an, weil die Suchseite keinen nennt; prüfe ihn im
     Kanal. Andere Betriebsarten (C4FM, D-STAR) lässt das CPS weg. Der Locator wird für das nächste Mal gespeichert.
   - **DMR-Relais (RadioID.net):** weltweit rund 11 000, in Deutschland rund 750, mit Color Code und den
     Sprechgruppen je Zeitschlitz. Pro Relais entstehen zwei Kanäle (TS1, TS2); die erste Sprechgruppe des
     Zeitschlitzes wird als Kontakt angelegt und als Ziel eingetragen.
   - **N8schicht-Liste:** die Relais aus dem Repository n8schicht.
   - **Datei:** CHIRP-CSV (FM-Relais mit Ablage und CTCSS), eine JSON-Datei mit einer Liste „relais“ oder eine im
     Browser gespeicherte Suchseite von repeatermap.de.

   CTCSS-Töne nennt die Suchseite von repeatermap.de nicht; trage sie bei FM-Relais im Kanal nach.
4. Mit „Zonen anlegen“ kommt jede Vorlage in eine eigene Zone, Relais in „Relais“ (bei mehr als 80 Kanälen
   „Relais 2“ und so weiter).

Darunter steht der Bandplan für 2 m, 70 cm, PMR446 und Freenet zum Nachschlagen; gelb markiert ist, was nichts für
FM- und DMR-Betrieb ist.

![Bandplan & Relais](../../screenshots/cps-bandplan.png)

### Sprechgruppen aus der N8schicht-Liste

*Codeplug › Kontakte › Sprechgruppen-Liste* lädt die Liste aus dem Repository
[n8schicht](https://github.com/dhartmann1979/n8schicht/blob/main/talkgroup_ids.json) (über 1400 Sprechgruppen).
Ohne Internet nimmt das CPS den Stand, der bei seiner Version mitkam. Suche nach Name oder Nummer, „Deutschland
(262…)“ wählt alle deutschen Gruppen, „Alle sichtbaren“ alles, was die Suche zeigt. Vorhandene Gruppen sind
ausgegraut. Namen werden auf 16 Zeichen gekürzt, Umlaute ausgeschrieben (BADEN-WUERTTEMBE).

![Sprechgruppen-Liste](../../screenshots/cps-sprechgruppen.png)

### DMR-ID-Datenbank (FreeRadioID.net)

Mit der ID-Datenbank zeigt das Funkgerät bei einem DMR-Ruf Rufzeichen, Namen und Ort statt nur der Nummer.

1. *Codeplug › DMR-ID-Datenbank* öffnen.
2. Quelle wählen: **Nur FreeRadioID.net** (die dort registrierten IDs) oder **Alle IDs (mit RadioID.net)**, rund
   340 000 IDs. Dann „IDs laden“.
3. Bei „Alle IDs“ die Länder wählen. Voreingestellt sind Deutschland, Österreich und die Schweiz (rund 25 000 IDs).
   FreeRadioID.net-IDs sind immer dabei. Der Platz reicht bei 24 Zeichen für rund 26 500 IDs; bei 16 Zeichen für mehr.
4. „Ins Funkgerät schreiben“. Das Funkgerät startet danach neu.

Die Vorschau zeigt, wie die Einträge im Funkgerät stehen (Umlaute ausgeschrieben, nur Buchstaben, Ziffern und Punkt).

![DMR-ID-Datenbank](../../screenshots/cps-dmr-ids.png)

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

*Codeplug › Freifunk-Kanäle* legt die 16 PMR446-Kanäle und die 6 Freenet-Kanäle an (auf Wunsch auch 16 DMR446-Kanäle
und die 6 Freenet-Kanäle in DMR) und eine Zone „Freifunk“.

Die Firmware schützt diese Bänder selbst, egal was im Codeplug steht:

| Band | Senden |
|---|---|
| PMR446, 446,00625-446,19375 MHz | nur auf den 16 Kanälen, FM oder DMR, 12,5 kHz, 100 mW oder 500 mW |
| Freenet, 149,025-149,1125 MHz | nur auf den 6 Kanälen, FM oder DMR, 12,5 kHz, 100 mW, 500 mW oder 1 W (Standard); im **Grenzstreifen** höchstens 500 mW |
| zwischen den Kanälen | gar nicht |
| alles andere | wie gewohnt; mit **Freifunk-Modus** gar nicht |

Zwischen **Amateurfunk (AFU)** und **Freifunk** schaltest du an zwei Stellen um:

- **am Funkgerät:** im Menü die Kachel **Betriebsart** (oder *Einstellungen › Sprechen & Hören › Freifunk-Modus*),
- **im CPS:** *Codeplug › Grundeinstellungen › Betriebsart*, dann „Codeplug schreiben“.

| Betriebsart | Senden |
|---|---|
| Amateurfunk (AFU) | auf allen Bändern frei; auf den PMR446- und Freenet-Kanälen gelten trotzdem deren Grenzen |
| Freifunk | nur PMR446 (FM und DMR, 100 mW oder 500 mW) und Freenet (FM und DMR, 100 mW, 500 mW oder 1 W) |

Freifunk ist für Geräte gedacht, die ohne Amateurfunk-Zulassung genutzt werden. Die Statuszeile zeigt dann FREI,
sonst AFU.

### Grenzstreifen Belgien/Polen

Innerhalb von 10 km zur Grenze nach Belgien oder Polen erlaubt die Allgemeinzuteilung für Freenet (Vfg. 45/2025) nur
0,5 W statt 1 W. Schalte dort den **Grenzstreifen** ein:

- **am Funkgerät:** *Einstellungen › Sprechen & Hören › Grenzstreifen BE/PL*,
- **im CPS:** *Codeplug › Grundeinstellungen › Grenzstreifen* (An, Aus oder Gerät entscheidet), dann „Codeplug schreiben“.

Mit Grenzstreifen sendet das Gerät auf Freenet höchstens mit 500 mW, in beiden Betriebsarten. Ein Freenet-Kanal mit
1 W sendet dann mit 500 mW, die Leistungstaste schaltet nur zwischen 100 mW und 500 mW. PMR446 bleibt wie es ist
(500 mW). Neue Freifunk-Kanäle legt das CPS mit eingeschaltetem Grenzstreifen gleich mit 500 mW an.

### Grundeinstellungen im CPS: voreinstellen und sichern

*Codeplug › Grundeinstellungen* legt Einstellungen des Funkgeräts im Codeplug fest: die Betriebsart, den Grenzstreifen und die Hinweistöne
(Ruf-Ende, Sendezeitbegrenzung, Akku, abgelehntes Senden). Jede Einstellung hat drei Stellungen:

| Stellung | Wirkung |
|---|---|
| An / Aus, AFU / Freifunk | der Codeplug setzt die Einstellung bei jedem Schreiben, auch wenn am Gerät inzwischen umgeschaltet wurde |
| Gerät entscheidet | der Codeplug sagt nichts dazu; das Funkgerät behält, was am Gerät eingestellt ist |

Schaltest du am Gerät um, steht das beim nächsten „Codeplug lesen“ auch im CPS.

**Vorlage:** „Als Vorlage sichern“ schreibt die Grundeinstellungen in eine Datei (`.n8set`), auf Wunsch mit Rufzeichen,
DMR-ID und Startbild. „Vorlage laden“ übernimmt sie in einen anderen Codeplug, zum Beispiel um mehrere Geräte gleich
voreinzustellen. Was in der Vorlage fehlt, bleibt, wie es ist. Den ganzen Codeplug sicherst du weiterhin als Projekt
oder Abbild (`.n8cp`); ab dieser Version enthält er auch die Grundeinstellungen.

![Grundeinstellungen](../../screenshots/cps-grundeinstellungen.png)

**Amateurfunk hören im Freifunk-Modus:** Empfangen geht immer überall. Mit *Codeplug › Bandplan & Relais* und der
Betriebsart „Nur hören“ legst du Relais und Simplex-Kanäle als reine Empfangskanäle an (siehe Abschnitt 5).

![Freifunk-Kanäle](../../screenshots/cps-freifunk.png)
![Freifunk-Modus am Gerät](../../screenshots/firmware/freifunk_modus.png)

## 9. Am Funkgerät

- **Sprache:** Deutsch ist eingestellt. Wechseln unter *Einstellungen › Anzeige › Sprache*.
- **Theme:** „N8“ ist eingestellt. Hell, Hoher Kontrast und Nacht (rot) unter *Einstellungen › Anzeige › Theme*.
- **Zweikanal:** SK1 (über PTT) wechselt zwischen A und B, lang gedrückt schaltet Zweikanal-Betrieb ein und aus.
  Die Anzeige dazu steht unter „Zweikanal-Anzeige“.
- **Über:** *Einstellungen › Erweitert › Über* zeigt Version, Build und Lizenz.

### Startbildschirm

Der Startbildschirm ist wie die Anzeige eines Funkgeräts aufgebaut, in den Farben der N8schicht:

| Bereich | Was er zeigt |
|---|---|
| Statuszeile oben | Zustand (RUHE, RX, TX), Betriebsart FM/DMR, **AFU** oder **FREI** (Freifunk-Modus), GPS-Schüssel mit der **Zahl der Satelliten**, Feldstärke, Akku |
| Kanal | Zone und Platz in der Zone, Kanalnummer und Name groß, darunter Frequenz oder Sprechziel |
| Abzeichen | Ton, Bandbreite, Zeitschlitz und Color Code als Felder; die **Leistung** mit vier Balken und der Wattzahl (gelb mit Punkt: vorübergehend geändert, rot: höchste Stufe) |
| Messfeld unten | ein Balkenmesser mit Skala, je nachdem was das Gerät gerade tut (siehe unten) |

Die GPS-Zahl zeigt die Satelliten des Fix. Solange das Gerät noch sucht, steht dort gelb, wie viele es sieht.

**Das Messfeld** wechselt von selbst:

| Anzeige | Wann | Skala |
|---|---|---|
| **S** | immer, wenn nichts anderes gilt; im Leerlauf grau, beim Empfang farbig | S-Stufen nach IARU (S9 = −93 dBm, 6 dB je Stufe): grün bis S9, gelb +10/+20 dB, rot +40 dB |
| **BER** | bei einem DMR-Ruf | Bitfehlerrate der Sprache von 10 % (links) bis 0,01 % (rechts). Grün unter 1 %, gelb bis etwa 5 %, rot darüber. Rechts der Wert, etwa 0,3 % |
| **MIC** | beim Senden mit eigener Stimme (Einkanal-Anzeige) | Mikrofonpegel in dB unter Vollaussteuerung. Blau ist gut, gelb laut, rot übersteuert |

Die Bitfehlerrate misst die Firmware an der Fehlerkorrektur der Sprachrahmen. Sie sagt mehr über die Verständlichkeit
als die Feldstärke: Ein starkes, aber gestörtes Signal hat viele Balken im S-Meter und wenige bei BER.

Die **Leistungstaste** (SK3) schaltet durch die fünf Stufen 100 mW, 500 mW, 1 W, 2,5 W und 5 W. Auf einem
PMR446-Kanal schaltet sie nur zwischen 100 mW und 500 mW, auf einem Freenet-Kanal zwischen 100 mW, 500 mW und 1 W.

BER- und MIC-Anzeige sind im Simulator geprüft, am Gerät noch nicht.

| Ruhe (FM) | DMR-Ruf mit BER | Senden mit MIC-Pegel |
|---|---|---|
| ![Start](../../screenshots/firmware/home_fm.png) | ![BER](../../screenshots/firmware/empfang_ber.png) | ![MIC](../../screenshots/firmware/senden_mic.png) |

| Leistung, vorübergehend auf 5 W | GPS mit Satellitenzahl |
|---|---|
| ![Leistung](../../screenshots/firmware/home_leistung.png) | ![GPS](../../screenshots/firmware/home_gps.png) |

### Zweikanal-Anzeige

Im Zweikanal-Betrieb zeigt das Gerät beide Empfänger, jeden mit eigenem Messfeld:

| Bereich | Was er zeigt |
|---|---|
| Oben, groß: der gewählte Kanal | Kennung A oder B auf N8-Blau, Kanalnummer und Name, rechts **PTT** (hier sendest du). Darunter die **Frequenz in der größten Schrift**, rechts Zone und Leistung. Dann das Sprechziel oder der Anrufer und rechts Zeitschlitz und Color Code oder „Gehört vor …“. Darunter das große Messfeld mit Skala: S, bei einem DMR-Ruf BER, beim Senden MIC |
| Darunter, klein: der andere Empfänger | Kennung, Kanalnummer und Name, rechts die Frequenz. Darunter Sprechziel oder Anrufer. Dann ein kompaktes S-Meter mit Messwert |
| Unten | die letzten Rufe mit ihrem Kanal |

Farben wie überall: Kennung und Frequenz werden **grün**, wenn dort ein Ruf ankommt (dazu **RX**), und **rot** beim
Senden (**TX**). SK1 tauscht die beiden: Der gewählte Kanal ist immer der große.

Ein eigener Entwurf der N8schicht nach dem Vorbild der Anzeigen von Zweiband-Handfunkgeräten; kein Nachbau einer
bestimmten Anzeige.

| Ruhe | Ruf auf dem gewählten Kanal | Ruf auf dem zweiten Empfänger |
|---|---|---|
| ![Zweikanal](../../screenshots/firmware/home_dual.png) | ![Zweikanal RX](../../screenshots/firmware/dual_rx_a.png) | ![Zweikanal RX B](../../screenshots/firmware/dual_rx_b.png) |

| Senden mit Mikrofonpegel | |
|---|---|
| ![Zweikanal TX](../../screenshots/firmware/dual_tx.png) | |

### Display-Variante von Hand wählen

Das GD-88 gibt es mit verschiedenen Displays. Die Firmware erkennt das eingebaute normalerweise selbst. Steht das Bild
trotzdem falsch (klein in einer Ecke, auf dem Kopf, Farben verkehrt), wählst du die Variante beim Einschalten:

| Beim Einschalten gedrückt halten | Wirkung |
|---|---|
| `*` | nächste Display-Variante (3 → 0 → 2 → 1 → 3 …). Taste nach etwa 2 Sekunden loslassen |
| `#` | zurück zur automatischen Erkennung |

1. Funkgerät aus.
2. `*` gedrückt halten und mit dem Lautstärkeknopf einschalten. Nach etwa 2 Sekunden loslassen.
3. Steht das Bild noch nicht richtig, ausschalten und Schritt 2 wiederholen. Nach höchstens vier Durchgängen bist du
   wieder bei der ersten Variante.

Das Gerät merkt sich die Wahl. *Werkzeuge › Diagnose* zeigt sie in der Zeile `lcd` mit `user`. Ein Zurücksetzen auf
Werkseinstellungen stellt wieder auf automatisch.

Der Bildschirm im Update-Modus (IAP_A/IAP_B) kommt nicht von der N8-Firmware, sondern vom Loader des Herstellers.
Den ändert die N8-Firmware nie. Er liest den Display-Eintrag im Flash und zeigt auf einem Gerät mit falschem Eintrag
dasselbe falsche Bild wie vorher. Zum Flashen musst du ihn nicht lesen können: Das CPS sagt dir jeden Schritt.

### 9.1 Das N8-Menü

Die linke Softtaste (**Menü/OK**) öffnet das Menü. Es ist ein **Icon-Menü** wie beim Original: elf Kacheln in vier
Spalten mit großem Symbol, Nummer oben links und Namen darunter. Die gewählte Kachel ist blau hinterlegt. Jede Seite mit
Titel trägt oben den N8-Banner mit Mondsichel-Logo, darunter eine Linie in N8-Blau. Einstellungen, Werkzeuge und die
Aktionen auf einem Kontakt sind Listen mit einem Symbol vor jedem Eintrag. Passt ein Text neben dem Symbol nicht ganz,
zeigt die Liste keine Symbole, damit nichts gekürzt wird.

| Taste | Wirkung |
|---|---|
| Menü/OK | Menü öffnen, Eintrag wählen, Einstellung ändern |
| ▲ / ▼ | Eintrag wechseln, im Icon-Menü von Kachel zu Kachel (zeilenweise); vom ersten Eintrag nach oben geht es ans Ende |
| 0–9 | Eintrag mit dieser Nummer direkt öffnen |
| Zurück (rechte Softtaste) | eine Ebene zurück, lang gedrückt zum Startbildschirm |

Die letzte Kachel, **Betriebsart**, schaltet mit einem Druck auf OK zwischen **Amateurfunk** (alle Bänder) und
**Freifunk** (senden nur auf PMR446 und Freenet) um. Ihr Symbol und das Kürzel AFU/FREI in der Statuszeile zeigen, was
gilt. Hören geht in beiden Betriebsarten überall.

| | |
|---|---|
| ![Icon-Menü](../../screenshots/firmware/menu.png) | ![Icon-Menü, Betriebsart gewählt](../../screenshots/firmware/menu_unten.png) |
| ![Betriebsart auf Freifunk umgeschaltet](../../screenshots/firmware/betriebsart.png) | |
| ![Einstellungen](../../screenshots/firmware/einstellungen.png) | ![Werkzeuge](../../screenshots/firmware/werkzeuge.png) |

**Der Menübaum:**

| Nr. | Eintrag | Inhalt |
|---|---|---|
| 1 | Kontakte | Sprechgruppen und Einzelrufe, Suche mit 0–9, `#` für Aktionen |
| 2 | Nachrichten | DMR-Textnachrichten |
| 3 | Zuletzt | gehörte und eigene Rufe |
| 4 | Zonen | Zonen wechseln und bearbeiten |
| 5 | Kanäle | alle Kanäle des Codeplugs, Kanal bearbeiten |
| 6 | Werkzeuge | Suchlauf, Position, Hotspot, USB-Netzwerk, Gleichwellen-Relais, Roaming, Diagnose, APRS |
| 7 | Einstellungen | Ton, Anzeige, Sprechen & Hören, Privatsphäre, Standort, Verbindungen, Energiesparen, Tasten, Tastensperre, Mein Funkgerät, Signaltöne, Erweitert |
| 8 | GPS & Diagnose | GPS-Status mit Fix, Satelliten, Position und Höhe; ▲/▼ blättert zu Himmel (Satelliten nach System), Signal und Locator-Raster |
| 9 | dAPRS im Ruf | öffnet *Einstellungen › Standort* auf „In DMR-Rufen senden“; rechts steht, ob es an ist |
| 0 | Ziel TG/PC | Sprechziel wählen: Sprechgruppe (TG), Einzelruf (PC), Nummer eingeben oder Kontakt wählen. Nur auf DMR-Kanälen |

Die Einträge 1 bis 7 haben dieselben Nummern wie in RadioFoundry, so gelten Tastenfolgen aus dessen Anleitung weiter.

### 9.2 GPS, dAPRS und Sprechziel am Gerät

**GPS & Diagnose (Menü 8).** Die erste Seite zeigt Fix (2D/3D), genutzte und gesehene Satelliten, Breite und Länge
(dezimal und in Grad, Minuten, Sekunden), Höhe, Geschwindigkeit mit Richtung und den Maidenhead-Locator. ▲/▼ blättert
zur Himmelsansicht mit allen Satelliten nach System (GPS, GLONASS, Galileo, BeiDou), zur Signalstärke je Satellit und
zum Locator-Raster. Ohne Fix prüfst du hier, ob die Antenne Satelliten sieht.

| | |
|---|---|
| ![GPS-Status](../../screenshots/firmware/gps.png) | ![GPS-Himmel](../../screenshots/firmware/gps_himmel.png) |

**dAPRS im Ruf (Menü 9).** Mit OK auf „In DMR-Rufen senden“ geht deine Position als GPS-Info in jedem DMR-Ruf mit
(in-band, ohne eigenes Datenpaket). Pro Kanal und Zeitschlitz stellst du das im CPS ein (Abschnitt 7); dieser Schalter
gilt für alle DMR-Rufe. Darüber stehen GPS, Positionsquelle und die feste Position für Orte ohne GPS-Empfang.

**Ziel TG/PC (Menü 0).** Die Liste zeigt die Sprechgruppen des Kanals und seiner RX-Gruppe. OK spricht mit dem
gewählten Ziel, OK lang macht es zum Standard des Kanals. „Nummer eingeben …“ nimmt eine Sprechgruppe oder DMR-ID
direkt, „Kontakt wählen …“ öffnet die Kontakte. Dieselbe Liste öffnet `#` lang gedrückt auf dem Startbildschirm.

| | |
|---|---|
| ![dAPRS](../../screenshots/firmware/daprs.png) | ![Ziel TG/PC](../../screenshots/firmware/ziel_tg_pc.png) |

**Aktionen auf einem Kontakt** (`#` in der Kontaktliste): Sprechen, als Kanal-Standard setzen, Nachricht, Funkcheck,
Rufton, als Kontakt speichern – jeweils mit Symbol.

![Aktionen](../../screenshots/firmware/aktionen.png)

| | |
|---|---|
| ![Start](../../screenshots/firmware/boot.png) | ![Kanäle](../../screenshots/firmware/channels.png) |
| ![Anzeige](../../screenshots/firmware/anzeige.png) | ![Sprache](../../screenshots/firmware/sprache.png) |

## 10. Zurück zur Original-Firmware

Im CPS unter *Firmware* steht unten der Block **Zurück zur Original-Firmware (voller Flash)**:

1. **Original A …** wählt die A-Datei (`B49E.D64.…`), **Original B …** die B-Datei (`B49C.D64.…`) aus dem
   Firmware-Paket von radioddity.com. Das CPS erkennt die bekannten Versionen an der Prüfsumme und lässt keine Datei auf
   den falschen Chip. Eine unbekannte Datei mit dem richtigen Anfang nimmt es nur nach Rückfrage, eine N8-Datei nie.
2. Funkgerät in den Update-Modus bringen (P2 beim Einschalten, oben steht IAP_A) und **Chip A zurücksetzen**.
3. P2 lange drücken, bis IAP_B oben steht, dann **Chip B zurücksetzen**.
4. Funkgerät aus- und einschalten. Den gesicherten Codeplug mit der Radioddity-CPS zurückschreiben.

„Voller Flash“ heißt: Der ganze Anwendungsbereich des Chips (1 MB ab 0x0300C000) wird gelöscht und mit der
Original-Datei beschrieben, der Rest mit 0xFF. Von der N8-Firmware bleibt nichts stehen, auch nicht der Codec-Bereich.
Der Loader des Herstellers, die Kalibrierung und der Display-Eintrag liegen außerhalb und bleiben unverändert. Darum
kommst du jederzeit wieder in den Update-Modus, auch wenn ein Vorgang abbricht.

**Symbole und Schriften der Original-Firmware:** Sie liegen im Datenspeicher des Geräts (SPI-NAND), nicht in der
Firmware-Datei. Die N8-Firmware beschreibt und löscht dort nur ihren eigenen Bereich, 32 Blöcke (4 MB) ab Block 1920
von 2048. Die Werksdaten liegen alle weit darunter und werden nie angefasst. Nach dem Zurücksetzen hat die
Original-Firmware ihre Symbole, Schriften und ihr Startbild deshalb unverändert. Die Daten der N8-Firmware (Codeplug,
Einstellungen, DMR-ID-Datenbank) bleiben in ihrem Bereich stehen; die Original-Firmware nutzt ihn nicht.

Sollte die Original-Firmware nach dem Zurücksetzen doch falsche oder fehlende Symbole zeigen, melde das bitte mit
einem Foto: Dann stimmt etwas anderes nicht, etwa die Datei für den falschen Gerätestand.

Der Radioddity-Updater aus dem Firmware-Paket geht ebenso: Update-Modus mit P2 (IAP_A), A-Datei schreiben, P2 lang
(IAP_B), B-Datei schreiben.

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
| Bild klein in einer Ecke, auf dem Kopf, Farben invertiert | falsche Display-Variante erkannt. Beim Einschalten `*` halten, bis es stimmt (Abschnitt 9, *Display-Variante von Hand wählen*); `#` stellt zurück auf automatisch. Bitte die Zeile `lcd` aus *Werkzeuge › Diagnose* melden, dann erkennt die nächste Version das Display selbst |
| Update-Modus (IAP_A/IAP_B) zeigt ein falsches Bild | kommt vom Loader des Herstellers, nicht von N8. Flashen geht trotzdem: einfach den Schritten im CPS folgen |
| Rauschen nach einiger Zeit im Leerlauf, ein anderes Funkgerät hört nichts | kam vom Energiesparen des Empfängers: beim Ein- und Ausschalten des Empfangsteils öffnete kurz die Rauschsperre. Ab v26.12b7 hält die Firmware den Lautsprecher dabei stumm. Hörst du es weiter, *Einstellungen › Energiesparen › Akkusparen* aus und melde es mit Zweikanal an/aus |
| Kanal lässt sich im CPS nicht löschen | ab v26.12b7: Kästchen anklicken und „löschen“ über der Liste, oder im Kanal-Dialog „Kanal löschen“. Vorher lag der Papierkorb rechts außerhalb des Fensters |
| Am Gerät „Kein Codec: Sprache aus“ | erneut mit dem CPS flashen und die richtige A-Datei wählen |
| Das Gerät startet von selbst neu | Gleich danach, **ohne auszuschalten**, *Einstellungen › Erweitert › Absturzprotokoll* öffnen und den Bildschirm fotografieren. Dort steht, was passiert ist (z. B. „Fault … at … in radio“, Laufzeit, Build) und in der letzten Zeile, warum das Gerät zuletzt gestartet ist. „Kein Absturz aufgezeichnet“ zusammen mit „Watchdog-Reset oder Spannungseinbruch“ heißt: Reset von außerhalb der Firmware, oft ein kurzer Spannungseinbruch beim Senden mit schwachem Akku. Das Foto bitte mit der Versionsnummer melden |
| PTT reagiert im DMR-Betrieb verzögert | Vor dem Senden spielt das Gerät den Sprecherlaubnis-Ton und sendet erst danach (bis zu 0,4 s), weil der Ton sonst mit auf die Aussendung käme. Unter *Einstellungen › Ton › Sprecherlaubnis-Ton* abschalten: dann sendet das Gerät ohne diese Wartezeit. Über ein Relais kommt in jedem Fall die Zeit dazu, bis das Relais aufgetastet ist |
| PTT zeigt „Freifunk: nur PMR446/Freenet-Kanäle“ | Freifunk-Modus ist an, oder die Frequenz liegt zwischen den PMR/Freenet-Kanälen |

### Wenn das Gerät von selbst neu startet

Öffne gleich nach dem Neustart, ohne das Gerät auszuschalten, *Einstellungen › Erweitert › Absturzprotokoll* und
fotografiere den Bildschirm. Die letzte Zeile nennt den Grund für den letzten Start und die Laufzeit davor.

![Absturzprotokoll ohne Eintrag, mit dem Grund für den letzten Start](../../screenshots/firmware/absturzprotokoll.png)

| Anzeige | Bedeutung |
|---|---|
| „Fault … at … in …“, „Hang …“, „Stack …“ | Fehler in der Firmware. Mit dem Foto und der Versionsnummer lässt sich die Stelle im Programm finden |
| „Kein Absturz aufgezeichnet“ und „Watchdog-Reset oder Spannungseinbruch“ | Reset von außerhalb der Firmware: das Programm stand mit gesperrten Unterbrechungen, oder die Akkuspannung ist kurz eingebrochen (z. B. beim Senden mit schwachem Akku) |
| „Letzter Start: eingeschaltet“ | das Gerät war ganz ohne Spannung: ausgeschaltet oder Akku ab |
