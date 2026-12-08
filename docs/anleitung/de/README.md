<!-- SPDX-License-Identifier: MIT -->
<!-- Copyright (c) 2026 Die N8schicht -->
# N8-GD-88 – Handbuch

Handbuch zur N8-Firmware für das Radioddity GD-88 (baugleich Kydera DR-880UV) und zum N8-GD-88 CPS, Stand Version 26.12.

Wer nur schnell auf Sendung will, nimmt die [Kurzanleitung](kurzanleitung.md): Firmware einspielen, Codeplug schreiben,
funken.

**Teil A – Das Funkgerät**

1. [Überblick](#1-überblick)
2. [Das Display erklärt](#2-das-display-erklärt)
3. [Tasten](#3-tasten)
4. [Das Menü](#4-das-menü)
5. [Betriebsart: Amateurfunk oder Freifunk](#5-betriebsart-amateurfunk-oder-freifunk)
6. [DMR: Sprechziel, GPS und dAPRS](#6-dmr-sprechziel-gps-und-daprs)

**Teil B – Der CPS**

7. [Was du brauchst](#7-was-du-brauchst)
8. [CPS installieren und einrichten](#8-cps-installieren-und-einrichten)
9. [Firmware flashen](#9-firmware-flashen)
10. [Codeplug lesen, bearbeiten, schreiben](#10-codeplug-lesen-bearbeiten-schreiben)
11. [Kanäle erzeugen: Freifunk, Bandplan, Relais](#11-kanäle-erzeugen-freifunk-bandplan-relais)
12. [Grundeinstellungen voreinstellen und sichern](#12-grundeinstellungen-voreinstellen-und-sichern)
13. [Kontakte, Sprechgruppen, DMR-ID-Datenbank](#13-kontakte-sprechgruppen-dmr-id-datenbank)
14. [GPS & APRS im CPS](#14-gps--aprs-im-cps)
15. [Bluetooth: TIDRADIO TD-BL-1](#15-bluetooth-tidradio-td-bl-1)

**Teil C – Pflege**

16. [Zurück zur Original-Firmware](#16-zurück-zur-original-firmware)
17. [Fehlerbehebung](#17-fehlerbehebung)
18. [Stand der Erprobung](#18-stand-der-erprobung)

---

# Teil A – Das Funkgerät

## 1. Überblick

Die N8-Firmware ersetzt die Firmware beider Chips des GD-88. Sie bringt:

| | |
|---|---|
| **Zwei Empfänger** | Das GD-88 hört auf zwei Kanälen gleichzeitig. Die Zweikanal-Anzeige zeigt beide, jeden mit eigenem Messfeld |
| **Messfeld** | S-Meter in S-Stufen, bei einem DMR-Ruf die Bitfehlerrate (BER), beim Senden der Mikrofonpegel (MIC) |
| **Betriebsart** | Amateurfunk (alle Bänder) oder Freifunk (senden nur auf PMR446 und Freenet), am Gerät und im CPS umschaltbar |
| **Fünf Leistungsstufen** | 100 mW, 500 mW, 1 W, 2,5 W, 5 W; auf den Freifunk-Kanälen bis zur erlaubten Grenze |
| **DMR** | Sprechgruppen und Einzelrufe, Sprechziel am Gerät wählbar, DMR-ID-Datenbank mit Rufzeichen und Namen, Textnachrichten |
| **GPS** | Satelliten in der Statuszeile, Position im DMR-Ruf (dAPRS), APRS über DMR und FM |
| **Icon-Menü** | elf Kacheln im N8-Design, Deutsch, Englisch und vier weitere Sprachen, vier Themes |
| **CPS** | für Windows, Linux und macOS: Codeplug, Firmware, Relais nach Locator, Bandplan, Bluetooth |

Die Original-Firmware lässt sich jederzeit wieder aufspielen (Abschnitt 16). Die Werksdaten des Geräts (Kalibrierung,
Symbole und Schriften der Original-Firmware, der Loader für den Update-Modus) fasst die N8-Firmware nie an.

![Startbild](../../screenshots/firmware/boot.png)

## 2. Das Display erklärt

Das Display hat immer denselben Aufbau: oben die **Statuszeile**, in der Mitte der Kanal, unten das **Messfeld** und
darunter eine Zeile mit Tastenhinweisen.

### 2.1 Der Startbildschirm

![Startbildschirm mit Nummern](../../screenshots/firmware/display_start.png)

| Nr. | Anzeige | Bedeutung |
|---|---|---|
| 1 | **RUHE**, **RX**, **TX** | was das Gerät gerade tut: wartet, empfängt (grün), sendet (rot) |
| 2 | **FM** oder **DMR** | die Sendeart des Kanals |
| 3 | **AFU** oder **FREI** | die Betriebsart: Amateurfunk oder Freifunk (Abschnitt 5) |
| 4 | Schüssel mit Zahl | GPS: die Zahl der Satelliten des Fix. Gelb heißt: Das Gerät sucht noch und sieht so viele |
| 5 | Akku mit Prozent | Ladezustand |
| 6 | Zone | die gewählte Zone |
| 7 | Nummer und Name | der Kanal: blau die Kanalnummer, groß der Name |
| 8 | → Sprechziel | bei DMR die Sprechgruppe oder der Einzelruf, an den du sendest; bei FM die Frequenz |
| 9 | Abzeichen | DMR: Zeitschlitz (TS1/TS2) und Color Code (CC). FM: Ton und Bandbreite. Dazu die **Leistung** mit Balken und Wattzahl |
| 10 | Zuletzt gehört | die letzten Rufe; „Noch keine Rufe gehört“, solange nichts kam |
| 11 | **Messfeld** | Balkenmesser mit Skala; das Feld links sagt, was er misst: S, BER oder MIC (Abschnitt 2.3) |
| 12 | schmaler grauer Balken | der **Rauschpegel** des Kanals ohne Station, unter dem S-Balken; beim Empfang 0 (Abschnitt 2.3) |
| 13 | Tastenhinweise | was die Tasten hier tun |
| 14 | 3/16 | Platz des Kanals in der Zone |
| 15 | Messwert | der Wert zum Balken; „--“, solange keine Station zu hören ist |

Die Feldstärke steht nicht mehr als Balken in der Statuszeile: Sie steht im Messfeld, mit dem Rauschpegel darunter.

**Die Leistung** im Abzeichen (9) hat drei Farben: normal ist sie die Stufe des Kanals; **gelb mit Punkt** heißt, du
hast sie mit der Leistungstaste vorübergehend geändert; **rot** ist die höchste Stufe.

| Ruhe auf einem FM-Kanal | Leistung vorübergehend geändert |
|---|---|
| ![FM](../../screenshots/firmware/home_fm.png) | ![Leistung](../../screenshots/firmware/home_leistung.png) |

### 2.2 Ein DMR-Ruf kommt an

![DMR-Ruf mit Nummern](../../screenshots/firmware/display_dmr_ruf.png)

| Nr. | Anzeige | Bedeutung |
|---|---|---|
| 1 | **RX** (grün) | das Gerät empfängt |
| 2 | N8-Banner | die Sprechgruppe oder der Einzelruf, über den der Ruf kommt |
| 3 | große Nummer | die DMR-ID des Anrufers. Steht sie in der ID-Datenbank, stehen hier Rufzeichen und Name |
| 4 | TS1 / TS2 | der Zeitschlitz |
| 5 | Text in Anführungszeichen | der Name, den das Funkgerät des Anrufers mitsendet (Talker Alias) |
| 6 | Ziel | noch einmal das Ziel des Rufs |
| 7 | **BER** | das Messfeld zeigt jetzt die Bitfehlerrate statt der Feldstärke |
| 8 | „PTT antwortet“ | ein Druck auf die PTT antwortet auf diesen Ruf, auch wenn der Kanal ein anderes Sprechziel hat |
| 9 | Messwert | die Bitfehlerrate in Prozent |

### 2.3 Das Messfeld: S, BER, MIC

Das Messfeld wechselt von selbst. Links steht, was es gerade misst:

| Anzeige | Wann | Skala und Farben |
|---|---|---|
| **S** | immer, wenn nichts anderes gilt; der Balken nur beim Empfang einer Station, sonst der Rauschbalken darunter | S-Stufen nach IARU (S9 = −93 dBm, 6 dB je Stufe). Grün bis S9, gelb +10 und +20 dB, rot +40 dB |
| **BER** | bei einem DMR-Ruf | Bitfehlerrate der Sprache von 10 % (links) bis 0,01 % (rechts). Grün unter 1 %, gelb bis etwa 5 %, rot darüber |
| **MIC** | beim Senden mit eigener Stimme (Einkanal-Anzeige) | Mikrofonpegel in dB unter Vollaussteuerung. Blau ist gut, gelb laut, rot übersteuert |

**S-Balken und Rauschbalken teilen sich die Arbeit.** Der große S-Balken zeigt nur eine Station: einen Ruf, einen
Träger oder das, was du mit der Monitor-Taste öffnest. Ist nichts zu hören, ist er leer und der Wert lautet „--“.
Der schmale graue Balken darunter zeigt dann den Rauschpegel, also den Pegel, den der Empfänger auf diesem Kanal ohne
Station misst (vor der ersten Messung den Wert, den das Gerät im Leerlauf gelernt hat). Sobald eine Station kommt,
läuft der S-Balken hoch und der Rauschbalken fällt auf 0; endet der Empfang, kehrt sich das um. Reicht der graue
Balken im Leerlauf weit nach rechts, ist der Kanal verrauscht oder gestört. Großes S-Meter und Rauschbalken zeigt nur
der obere Kanal; im Zweikanal-Betrieb hat der untere Kanal ein kleines S-Meter ohne Rauschbalken.

**Wie sich das S-Meter bewegt.** Beide Balken laufen stufenlos, auch zwischen zwei Stufen, wie die Nadel eines
Zeigerinstruments: Sie steigen in wenigen Hundertstelsekunden auf den neuen Wert und sinken langsamer zurück. Solange
sich ein Balken bewegt, zeichnet das Gerät 30 Bilder pro Sekunde, sonst keines. Eine kurze helle Marke bleibt eine
Sekunde an der höchsten Stelle des S-Balkens stehen und sinkt dann nach, so sieht man auch kurze Spitzen.

**Wozu BER?** Die Feldstärke sagt, wie stark ein Signal ist, die Bitfehlerrate, wie gut es zu verstehen ist. Ein
starkes, aber gestörtes Signal hat viele Balken im S-Meter und wenige bei BER. Die Firmware misst sie an der
Fehlerkorrektur der Sprachrahmen.

**Wozu MIC?** Sprich so, dass der Balken im blauen Bereich bleibt und nur bei lauten Silben gelb wird. Dauernd rot
klingt bei der Gegenstelle verzerrt.

| S-Meter beim Empfang | BER bei einem DMR-Ruf | MIC beim Senden |
|---|---|---|
| ![S](../../screenshots/firmware/empfang_smeter.png) | ![BER](../../screenshots/firmware/empfang_ber.png) | ![MIC](../../screenshots/firmware/senden_mic.png) |

### 2.4 Die Zweikanal-Anzeige

Im Zweikanal-Betrieb hört das Gerät auf zwei Kanälen gleichzeitig. Der gewählte Kanal steht oben groß, der andere
darunter klein. Jeder hat sein eigenes Messfeld.

![Zweikanal-Anzeige mit Nummern](../../screenshots/firmware/display_zweikanal.png)

| Nr. | Anzeige | Bedeutung |
|---|---|---|
| 1 | **RX** | das Gerät empfängt (auf welchem Kanal, zeigen 3 und 11) |
| 2 | **DUAL** | Zweikanal-Betrieb ist an |
| 3 | **A** mit Nummer und Name | der gewählte Kanal. Hier sendest du. Die Kennung wird grün, wenn hier ein Ruf ankommt, rot beim Senden |
| 4 | Frequenz | in der größten Schrift, mit Zone und Leistung rechts (12) |
| 5 | Anrufer und Ziel | bei einem Ruf die DMR-ID oder der Name und die Sprechgruppe; sonst das Sprechziel des Kanals |
| 6 | großes Messfeld | S, bei einem DMR-Ruf BER, beim Senden MIC |
| 7 | schmaler grauer Balken | der Rauschpegel unter dem S-Balken, nur beim oberen Kanal und nur ohne Station (Abschnitt 2.3) |
| 8 | **B** mit Nummer und Name | der zweite Empfänger, darunter sein Sprechziel |
| 9 | kleines S-Meter | die Feldstärke auf dem zweiten Empfänger |
| 10 | Tastenhinweise | was die Tasten hier tun: `#` öffnet die Optionen |
| 11 | **RX** / **PTT** / **TX** | rechts am gewählten Kanal: PTT heißt „hier sendest du“, RX „hier kommt ein Ruf an“, TX „hier sendest du gerade“ |
| 12 | Zone und Leistung | des gewählten Kanals |
| 13 | Messwert | zum großen Messfeld, hier S9+22 dB |
| 14 | Frequenz, TS und CC | des zweiten Empfängers |

Auf welchem Kanal ein Ruf läuft, zeigen Farbe und Kennung des Kanals; jeder Kanal hat sein eigenes S-Meter.

Die Seitentaste über der PTT (SK1) tauscht A und B: Der gewählte Kanal ist immer der große. Lang gedrückt schaltet sie
den Zweikanal-Betrieb ein und aus.

| Ruhe | Ruf auf dem zweiten Empfänger | Senden mit Mikrofonpegel |
|---|---|---|
| ![Zweikanal](../../screenshots/firmware/home_dual.png) | ![Ruf auf B](../../screenshots/firmware/dual_rx_b.png) | ![Senden](../../screenshots/firmware/dual_tx.png) |

### 2.5 Farben

| Farbe | Bedeutung |
|---|---|
| N8-Blau | gewählt, Banner, Kanalnummer |
| Grün | Empfang |
| Rot | Senden; höchste Leistungsstufe; im Messfeld: zu viel |
| Gelb | Hinweis: Leistung vorübergehend geändert, GPS sucht noch, Pegel hoch |
| Grau | Leerlauf, nichts zu messen |

Vier Themes stehen unter *Einstellungen › Anzeige › Theme*: N8 (dunkel, ab Werk), Hell, Hoher Kontrast und Nacht (rot).

### 2.6 Display-Variante von Hand wählen

Das GD-88 gibt es mit verschiedenen Displays. Die Firmware erkennt das eingebaute normalerweise selbst. Steht das Bild
trotzdem falsch (klein in einer Ecke, auf dem Kopf, Farben verkehrt), wählst du die Variante beim Einschalten:

| Beim Einschalten gedrückt halten | Wirkung |
|---|---|
| `*` | nächste Display-Variante (3 → 0 → 2 → 1 → 3 …). Taste nach etwa 2 Sekunden loslassen |
| `#` | zurück zur automatischen Erkennung |

Das Gerät merkt sich die Wahl. *Werkzeuge › Diagnose* zeigt sie in der Zeile `lcd` mit `user`. Ein Zurücksetzen auf
Werkseinstellungen stellt wieder auf automatisch.

Der Bildschirm im Update-Modus (IAP_A/IAP_B) kommt vom Loader des Herstellers, nicht von der N8-Firmware. Er zeigt auf
einem Gerät mit falschem Display-Eintrag dasselbe falsche Bild wie vorher. Zum Flashen musst du ihn nicht lesen können:
Der CPS sagt dir jeden Schritt.

## 3. Tasten

| Taste | Kurz gedrückt | Lang gedrückt |
|---|---|---|
| **PTT** | senden | |
| Seitentaste über der PTT (**SK1**) | im Zweikanal-Betrieb A und B tauschen | Zweikanal-Betrieb ein oder aus |
| Seitentaste unter der PTT (**SK2**) | Monitor: bei FM öffnet sie die Rauschsperre, solange du drückst; bei DMR schaltet sie den Digital-Monitor | |
| Orange Taste oben | nächste Leistungsstufe | |
| Linke Softtaste (**Menü/OK**) | Menü öffnen, Eintrag wählen, Einstellung ändern | speichern, dauerhaft machen |
| Rechte Softtaste (**Zurück**) | eine Ebene zurück | zum Startbildschirm |
| ▲ / ▼ | Kanal wechseln; im Menü Eintrag wechseln | |
| Grüne Taste | A/B wie SK1 | |
| Rote Taste | zwischen Kanal und VFO wechseln | |
| **0–9** | im Menü: Eintrag mit dieser Nummer öffnen | |
| `*` | Schnelleinstellungen | Tasten sperren oder entsperren |
| `#` | Aktionen | Sprechziel wählen (Abschnitt 6) |
| Lautstärkeknopf | ein/aus, Lautstärke | |

Welche Aufgabe die Seitentasten und die orange Taste haben, lässt sich unter *Einstellungen › Tasten* ändern.

**Leistung:** Die orange Taste schaltet durch 100 mW, 500 mW, 1 W, 2,5 W und 5 W. Auf einem PMR446-Kanal schaltet sie
nur zwischen 100 mW und 500 mW, auf einem Freenet-Kanal zwischen 100 mW, 500 mW und 1 W.

**Beim Einschalten gehalten:** SK1 startet den Update-Modus (Abschnitt 9), `*` und `#` wählen die Display-Variante
(Abschnitt 2.6).

![Schnelleinstellungen](../../screenshots/firmware/quick_dmr.png)

## 4. Das Menü

Die linke Softtaste öffnet das Menü: elf Kacheln in vier Spalten, jede mit Symbol, Nummer und Namen. Die gewählte
Kachel ist blau hinterlegt. Jede Seite trägt oben den N8-Banner.

| | |
|---|---|
| ![Icon-Menü](../../screenshots/firmware/menu.png) | ![Icon-Menü, Betriebsart gewählt](../../screenshots/firmware/menu_unten.png) |

| Nr. | Kachel | Inhalt |
|---|---|---|
| 1 | Kontakte | Sprechgruppen und Einzelrufe, Suche mit 0–9, `#` für Aktionen |
| 2 | Nachrichten | DMR-Textnachrichten |
| 3 | Zuletzt | gehörte und eigene Rufe |
| 4 | Zonen | Zonen wechseln und bearbeiten |
| 5 | Kanäle | alle Kanäle des Codeplugs, Kanal bearbeiten |
| 6 | Werkzeuge | Suchlauf, Position, Hotspot, USB-Netzwerk, Gleichwellen-Relais, Roaming, Diagnose, APRS |
| 7 | Einstellungen | Ton, Anzeige, Sprechen & Hören, Privatsphäre, Standort, Verbindungen, Energiesparen, Tasten, Tastensperre, Mein Funkgerät, Signaltöne, Erweitert |
| 8 | GPS & Diagnose | GPS-Status mit Fix, Satelliten, Position und Höhe; ▲/▼ blättert zu Himmel, Signal und Locator-Raster |
| 9 | dAPRS im Ruf | öffnet *Einstellungen › Standort* auf „In DMR-Rufen senden“ |
| 0 | Ziel TG/PC | Sprechziel wählen. Nur auf DMR-Kanälen |
| – | **Betriebsart** | schaltet mit OK zwischen Amateurfunk und Freifunk um (Abschnitt 5) |

Einstellungen, Werkzeuge und die Aktionen auf einem Kontakt sind Listen mit einem Symbol vor jedem Eintrag.

| | |
|---|---|
| ![Einstellungen](../../screenshots/firmware/einstellungen.png) | ![Werkzeuge](../../screenshots/firmware/werkzeuge.png) |
| ![Anzeige](../../screenshots/firmware/anzeige.png) | ![Sprache](../../screenshots/firmware/sprache.png) |
| ![Kanäle](../../screenshots/firmware/channels.png) | ![Aktionen auf einem Kontakt](../../screenshots/firmware/aktionen.png) |

**Häufig gebraucht:**

| Was | Wo |
|---|---|
| Sprache | *Einstellungen › Anzeige › Sprache* (Deutsch ab Werk) |
| Theme | *Einstellungen › Anzeige › Theme* |
| Sprecherlaubnis-Ton | *Einstellungen › Ton › Sprecherlaubnis-Ton* (siehe Abschnitt 17, PTT) |
| Lautstärke der Töne | *Einstellungen › Ton › Tonlautstärke*. Die Töne folgen nicht dem Lautstärkeknopf |
| Version und Build | *Einstellungen › Erweitert › Über* |

## 5. Betriebsart: Amateurfunk oder Freifunk

Die Betriebsart legt fest, wo das Gerät senden darf. **Hören geht in beiden Betriebsarten überall.**

| Betriebsart | Statuszeile | Senden |
|---|---|---|
| **Amateurfunk** | AFU | auf allen Bändern frei. Auf den PMR446- und Freenet-Kanälen gelten trotzdem deren Grenzen |
| **Freifunk** | FREI | nur auf PMR446 und Freenet. Für Geräte, die ohne Amateurfunk-Zulassung genutzt werden |

| Band | Kanäle | Sendeart | Leistung |
|---|---|---|---|
| PMR446, 446,00625–446,19375 MHz | 16, im 12,5-kHz-Raster | FM und DMR | 100 mW oder 500 mW |
| Freenet, 149,025–149,1125 MHz | 6, im 12,5-kHz-Raster | FM und DMR | 100 mW, 500 mW oder 1 W |
| zwischen den Kanälen dieser Bänder | – | – | gar nicht |

Die Firmware hält diese Grenzen selbst ein, egal was im Codeplug steht: Ein PMR446-Kanal mit 5 W im Codeplug sendet
mit 500 mW.

**Umschalten:**

- **am Funkgerät:** im Menü die Kachel **Betriebsart**, OK. Die Statuszeile wechselt sofort zwischen AFU und FREI.
  Derselbe Schalter steht unter *Einstellungen › Sprechen & Hören › Freifunk-Modus*.
- **im CPS:** *Codeplug › Grundeinstellungen › Betriebsart*, dann „Codeplug schreiben“ (Abschnitt 12).

| Kachel Betriebsart | Auf Freifunk umgeschaltet |
|---|---|
| ![Betriebsart](../../screenshots/firmware/menu_unten.png) | ![Freifunk](../../screenshots/firmware/betriebsart.png) |

Drückst du im Freifunk auf einem anderen Kanal die PTT, sendet das Gerät nicht und zeigt „Freifunk: nur
PMR446/Freenet-Kanäle“.

### Grenzstreifen Belgien/Polen

Innerhalb von 10 km zur Grenze nach Belgien oder Polen erlaubt die Allgemeinzuteilung für Freenet (Vfg. 45/2025) nur
0,5 W statt 1 W. Schalte dort den **Grenzstreifen** ein:

- **am Funkgerät:** *Einstellungen › Sprechen & Hören › Grenzstreifen BE/PL*,
- **im CPS:** *Codeplug › Grundeinstellungen › Grenzstreifen*.

Mit Grenzstreifen sendet das Gerät auf Freenet höchstens mit 500 mW, in beiden Betriebsarten. PMR446 bleibt, wie es ist.

### Amateurfunk hören im Freifunk

Empfangen ist nie gesperrt. Mit *Codeplug › Bandplan & Relais* und „Nur hören“ legst du Relais und Simplex-Kanäle als
reine Empfangskanäle an (Abschnitt 11).

## 6. DMR: Sprechziel, GPS und dAPRS

**Sprechziel (Menü 0, oder `#` lang auf dem Startbildschirm).** Die Liste zeigt die Sprechgruppen des Kanals und seiner
RX-Gruppe. OK spricht mit dem gewählten Ziel, OK lang macht es zum Standard des Kanals. „Nummer eingeben …“ nimmt eine
Sprechgruppe oder DMR-ID direkt, „Kontakt wählen …“ öffnet die Kontakte.

**GPS & Diagnose (Menü 8).** Die erste Seite zeigt Fix (2D/3D), genutzte und gesehene Satelliten, Breite und Länge,
Höhe, Geschwindigkeit mit Richtung und den Maidenhead-Locator. ▲/▼ blättert zur Himmelsansicht mit allen Satelliten
nach System (GPS, GLONASS, Galileo, BeiDou), zur Signalstärke je Satellit und zum Locator-Raster.

**dAPRS im Ruf (Menü 9).** Mit „In DMR-Rufen senden“ geht deine Position als GPS-Info in jedem DMR-Ruf mit, ohne
eigenes Datenpaket. Pro Kanal und Zeitschlitz stellst du das im CPS ein (Abschnitt 14).

| Sprechziel | GPS-Status |
|---|---|
| ![Ziel TG/PC](../../screenshots/firmware/ziel_tg_pc.png) | ![GPS](../../screenshots/firmware/gps.png) |

| GPS-Himmel | dAPRS |
|---|---|
| ![Himmel](../../screenshots/firmware/gps_himmel.png) | ![dAPRS](../../screenshots/firmware/daprs.png) |

Die Wege, auf denen das Gerät seine Position sendet:

| Funktion | Was passiert | Einstellen |
|---|---|---|
| Position im DMR-Ruf | bei jedem Sprachruf geht die Position im Ruf mit | pro Kanal und Zeitschlitz im CPS, oder für alle Rufe am Gerät |
| APRS über DMR | Positionsberichte an das APRS-Gateway von BrandMeister (262999) | am Gerät; ab Werk an |
| APRS über FM | AX.25-Baken mit 1200 Baud | APRS-Konfiguration im CPS, im Kanal ausgewählt |
| GPS-Abfragen (LRRP) | das Gerät beantwortet Standortanfragen | am Gerät |

Am Gerät unter *Einstellungen › Standort*: GPS ein, Positionsquelle (GPS, fest oder automatisch), feste Position für
Orte ohne GPS-Empfang, „In DMR-Rufen senden“ und „GPS-Abfragen beantworten“.

---

# Teil B – Der CPS

## 7. Was du brauchst

| | |
|---|---|
| Funkgerät | Radioddity GD-88 oder Kydera DR-880UV (Plus) |
| Kabel | das Programmierkabel des GD-88 (K1-Stecker, USB-Seriell-Wandler im Kabel). Das GD-88 hat keine USB-Buchse |
| Bluetooth (optional) | der Programmieradapter TIDRADIO TD-BL-1, für Codeplug lesen und schreiben ohne Kabel (Abschnitt 15) |
| Rechner | Windows 10/11, Linux (x64) oder macOS 11+ |
| Original-Firmware | das Firmware-Paket des GD-88 von radioddity.com. Daraus wird die **A-Datei** (`B49E.D64.…`) gebraucht: Sie liefert den Sprach-Codec |

Unterstützte A-Dateien (vom CPS an der Prüfsumme erkannt): B49E.D64.EHRSAB.007 (2022-10-27), EOPSAB.013
(2023-03-27), EOPSAB.017 (2024-05-10), EOPSAB.018 (2024-06-07), EOPSAB.021 (2025-01-19).

> [!IMPORTANT]
> Vor dem ersten Flashen mit der Radioddity-Software den Codeplug sichern. Die Original-Firmware lässt sich jederzeit
> wieder aufspielen (Abschnitt 16).

## 8. CPS installieren und einrichten

- **Windows:** `N8-GD-88-CPS-…-windows-x64.zip` entpacken, `n8_gd88_cps.exe` starten. Den Treiber für das Kabel
  (FTDI oder CH340) bringt Windows meist selbst mit.
- **Linux:** `N8-GD-88-CPS-…-linux-x64.tar.gz` entpacken und im Ordner `./install.sh` ausführen (oder
  `sudo ./install.sh` für alle Nutzer). Das Skript prüft und korrigiert die Dateirechte, legt einen Starter mit Icon an
  und prüft, ob du in der Gruppe `dialout` (bzw. `uucp` bei Arch) bist; als root trägt es dich ein. Danach einmal ab-
  und wieder anmelden.
- **macOS:** `N8-GD-88-CPS-…-macos.zip` entpacken, die App in „Programme“ ziehen. Sie ist nicht signiert: beim ersten
  Start Rechtsklick › Öffnen.

**Erster Start.** Ein Assistent richtet in vier Schritten die verschlüsselte Datenbank ein, in der der CPS Projekte,
Einstellungen und das Protokoll speichert:

1. **Willkommen** – was gespeichert wird.
2. **Salz** – zufällig erzeugt; du kannst ein eigenes eintragen (Base64, mindestens 16 Bytes).
3. **Passwort (optional)** – mit Passwort wird es bei jedem Start abgefragt. Ohne Passwort ist die Datei trotzdem
   verschlüsselt, der Schlüssel hängt dann nur am Salz.
4. **Fertig** – die Datenbank wird angelegt.

Passwort setzen, ändern oder entfernen geht später unter *System › Datenbank & Sicherheit*.

| Assistent | Übersicht |
|---|---|
| ![Assistent](../../screenshots/cps-wizard-salz.png) | ![Übersicht](../../screenshots/cps-uebersicht.png) |

## 9. Firmware flashen

Die Seite *Firmware flashen* passt ganz ins Fenster, ohne Scrollen. Links zeigt ein **Display im N8-Stil** alles, was
beim Flashen zählt:

- **Statuszeile:** Zustand (BEREIT, IAP, FERTIG, FEHLER), der gewählte Anschluss und ob du N8 installierst oder die
  Original-Firmware zurückschreibst. Bei Bluetooth oder ohne Anschluss wird die Angabe rot.
- **GERÄT:** die Firmware im Funkgerät. „Abfragen“ fragt die laufende N8-Firmware nach ihrer Version, „Verbindung
  prüfen“ trägt sie ebenfalls ein. Ein Release erkennt das CPS am Commit und zeigt z. B. `v26.12.2 · b85157e4`.
- **A Hauptchip / B Empfänger:** Version alt → neu, Zustand (OFFEN, BEREIT, WARTE, LÖSCHT, SCHREIBT, FERTIG, FEHLER)
  und ein Fortschrittsbalken in Segmenten wie das S-Meter.
- **CODEC:** der erkannte Codec-Spender, gelb, solange er fehlt.
- **NÄCHSTER SCHRITT:** was jetzt zu tun ist, während des Flashens der laufende Vorgang, bei Fehlern die Meldung in Rot.
- **Hilfe** unten links öffnet die ausführlichen Erklärungen, **Abbrechen** erscheint während des Flashens.

Rechts stehen nur die Knöpfe, oben rechts wechselst du zwischen **N8 installieren** und **Original** (Abschnitt 16).

1. **N8-Firmware:** „Neueste von GitHub“ lädt die aktuelle Version für beide Chips. Alternativ eigene Dateien wählen
   (`N8-GD-88-A-…-nocodec.bin`, `N8-GD-88-B-…-nocodec.bin`).
2. **Codec-Spender:** die A-Datei aus dem Radioddity-Paket wählen. Der CPS erkennt sie und setzt den Codec auf deinem
   Rechner in die Firmware ein, für beide Chips.
3. **Port:** unter *Gerät › Verbindung* den Port des Kabels wählen.
4. **Chip A:** Funkgerät aus, Kabel in die K1-Buchse. Die **Seitentaste über der PTT** (SK1; im CPS „P2“) halten und
   mit dem Lautstärkeknopf einschalten, bis die LED rot leuchtet und oben **IAP_A** steht. Taste loslassen. Im CPS
   „Chip A flashen“: Er löscht, schreibt und vergleicht die Prüfsumme.
5. **Chip B:** im Update-Modus dieselbe Taste **lange drücken**, bis oben **IAP_B** steht (manchmal braucht es mehr
   als einen Versuch). Im CPS „Chip B flashen“.
6. Funkgerät aus- und einschalten: Das N8-Startbild erscheint.

![Firmware flashen](../../screenshots/cps-firmware.png)

Die Firmware flashst du nur mit dem Kabel, nicht über Bluetooth.

## 10. Codeplug lesen, bearbeiten, schreiben

Nach dem Flashen spricht das GD-88 mit dem CPS über dasselbe Kabel, im normalen Betrieb, ohne Update-Modus.

1. *Gerät › Verbindung:* Port des Kabels oder den Bluetooth-Adapter wählen, „Verbindung prüfen“.
2. *Gerät › Lesen & Schreiben:* „Codeplug lesen“.
3. Bearbeiten unter *Codeplug*: Allgemein (Rufzeichen, DMR-ID, Startzeilen), Grundeinstellungen, Kanäle, Zonen,
   Kontakte, RX-Gruppen.
4. „Codeplug schreiben“: Das Funkgerät speichert und startet neu.

Das Disketten-Symbol oben rechts (oder Strg+S) speichert den Codeplug als Projekt in der verschlüsselten Datenbank.
Unter *Gerät › Projekte* öffnest du Projekte wieder; *Exportieren* sichert ein Abbild als `.n8cp`-Datei.

| Verbindung | Lesen & Schreiben |
|---|---|
| ![Verbindung](../../screenshots/cps-verbindung.png) | ![Schreiben](../../screenshots/cps-schreiben.png) |

| Allgemein | Kanäle |
|---|---|
| ![Allgemein](../../screenshots/cps-allgemein.png) | ![Kanäle](../../screenshots/cps-kanaele.png) |

| Kanal bearbeiten | Zonen |
|---|---|
| ![Kanal](../../screenshots/cps-kanal-dialog.png) | ![Zonen](../../screenshots/cps-zonen.png) |

### Mehrfachauswahl und Löschen

Kanäle, Kontakte, Zonen und RX-Gruppen haben links ein Kästchen pro Zeile. Über der Liste stehen dann:

| Knopf | Wirkung |
|---|---|
| **Alle** / **Keine** | alle (gefilterten) Einträge wählen oder die Auswahl aufheben |
| **n löschen** (rot) | löscht die gewählten Einträge nach einer Rückfrage. Gelöschte Kanäle verschwinden auch aus allen Zonen, gelöschte Kontakte aus Kanälen und RX-Gruppen |
| **Leistung setzen** (nur Kanäle) | stellt die Leistung aller gewählten Kanäle auf einmal ein |

Einen einzelnen Kanal löschst du auch im Kanal-Dialog mit **Kanal löschen**. In einer Zone entfernt „n löschen“ die
gewählten Kanäle nur aus der Zone.

![Kanäle mit Mehrfachauswahl](../../screenshots/cps-kanaele-auswahl.png)

### Leistung

Im Kanal-Dialog wählst du eine der fünf Stufen: **100 mW, 500 mW, 1 W, 2,5 W oder 5 W**, oder „Gerätestandard“ (1 W).
Auf den Freifunk-Kanälen ist die Leistung bis zur Grenze frei wählbar: PMR446 100 mW oder 500 mW, Freenet 100 mW,
500 mW oder 1 W (mit Grenzstreifen 100 mW oder 500 mW).

## 11. Kanäle erzeugen: Freifunk, Bandplan, Relais

### Freifunk-Kanäle

*Codeplug › Freifunk-Kanäle* legt die 16 PMR446-Kanäle und die 6 Freenet-Kanäle an, auf Wunsch auch in DMR (16
DMR446-Kanäle, 6 Freenet-DMR-Kanäle), und eine Zone „Freifunk“.

![Freifunk-Kanäle](../../screenshots/cps-freifunk.png)

### Bandplan & Relais

*Codeplug › Bandplan & Relais* macht aus Bandplan und Relaislisten fertige Kanäle, analog und digital.

1. **Betriebsart wählen.** „Nur hören“ legt alle Amateurfunk-Kanäle als „Nur RX“ an: Du hörst Relais und Simplex, das
   Gerät sendet dort nicht. „Amateurfunk“ legt sie zum Senden an; dafür brauchst du ein Rufzeichen.
2. **Kanalvorlagen** aus dem Bandplan ankreuzen und „In den Codeplug“:

   | Vorlage | Inhalt |
   |---|---|
   | 2 m FM-Simplex | 145,2125–145,5875 MHz im 12,5-kHz-Raster, Anruf 145,500 |
   | 70 cm FM-Simplex | 433,400–433,5875 MHz, Anruf 433,500 |
   | DMR-Simplex | DV-Anruf 145,375 und 433,450, DMR-Simplex 433,6125–433,6875 (TG 99, CC 1, TS 1) |
   | 2 m Relais-Raster | 145,600–145,7875 MHz, Ablage −600 kHz |
   | 70 cm Relais-Raster | 438,650–439,425 MHz, Ablage −7,6 MHz |
   | Nur hören | APRS 144,800 und ISS 145,800 |

3. **Relais** laden, filtern (Band, FM/DMR, Suche), ankreuzen und „in den Codeplug“:

   | Quelle | Was sie liefert |
   |---|---|
   | **RepeaterMap (Locator)** | FM- und DMR-Relais auf 2 m und 70 cm im Umkreis deines Locators (z. B. JO41OR) aus der Umkreissuche von [repeatermap.de](https://repeatermap.de), nach Entfernung sortiert, mit Locator, Kilometern und Bemerkungen. Umkreis 25, 50, 100 oder 150 km. Ohne Zugangsschlüssel. Locator und Umkreis werden gespeichert |
   | **DMR-Relais (RadioID.net)** | weltweit rund 11 000 DMR-Relais mit Color Code und den Sprechgruppen je Zeitschlitz. Pro Relais entstehen zwei Kanäle (TS1, TS2) |
   | **N8schicht-Liste** | die Relais aus dem Repository n8schicht |
   | **Datei** | CHIRP-CSV (FM-Relais mit Ablage und CTCSS), eine JSON-Datei mit einer Liste „relais“ oder eine im Browser gespeicherte Such- oder Umkreisseite von repeatermap.de |

4. Mit „Zonen anlegen“ kommt jede Vorlage in eine eigene Zone, Relais in „Relais“ (bei mehr als 80 Kanälen
   „Relais 2“ und so weiter).

**Zu RepeaterMap:** CTCSS-Ton und Color Code stehen bei repeatermap.de nur in den Bemerkungen. Der CPS übernimmt sie
von dort, wenn sie genannt sind („CTCSS 88,5 Hz“, „Subton 67 Hz“, „CC1“, „Color Code 3“; der Rufton 1750 Hz zählt
nicht). Fehlen sie, kommen FM-Relais ohne Ton und DMR-Relais mit Color Code 1: bitte im Kanal prüfen. C4FM, D-STAR und Relais auf Bändern außerhalb von 2 m und 70 cm lässt der CPS
weg, weil das Funkgerät sie nicht kann. Hat ein Rufzeichen mehrere Relais am selben Ort, bekommt das zweite die
Frequenz in den Namen (`DB0XX 145.675`), damit keines verloren geht.

Darunter steht der Bandplan für 2 m, 70 cm, PMR446 und Freenet zum Nachschlagen.

![Bandplan & Relais](../../screenshots/cps-bandplan.png)

## 12. Grundeinstellungen voreinstellen und sichern

*Codeplug › Grundeinstellungen* legt Einstellungen des Funkgeräts im Codeplug fest: die **Betriebsart**, den
**Grenzstreifen** und die **Hinweistöne** (Ruf-Ende, Sendezeitbegrenzung, Akku, abgelehntes Senden).

Jede Einstellung hat drei Stellungen:

| Stellung | Wirkung |
|---|---|
| An / Aus, AFU / Freifunk | der Codeplug setzt die Einstellung bei jedem Schreiben, auch wenn am Gerät inzwischen umgeschaltet wurde |
| Gerät entscheidet | der Codeplug sagt nichts dazu; das Funkgerät behält, was am Gerät eingestellt ist |

Schaltest du am Gerät um, steht das beim nächsten „Codeplug lesen“ auch im CPS.

**Vorlage:** „Als Vorlage sichern“ schreibt die Grundeinstellungen in eine Datei (`.n8set`), auf Wunsch mit
Rufzeichen, DMR-ID und Startbild. „Vorlage laden“ übernimmt sie in einen anderen Codeplug, zum Beispiel um mehrere
Geräte gleich voreinzustellen. Was in der Vorlage fehlt, bleibt, wie es ist. Den ganzen Codeplug sicherst du als
Projekt oder Abbild (`.n8cp`); er enthält auch die Grundeinstellungen.

![Grundeinstellungen](../../screenshots/cps-grundeinstellungen.png)

## 13. Kontakte, Sprechgruppen, DMR-ID-Datenbank

**Sprechgruppe (TG) und Einzelruf (PC).** Ein Kontakt ist eine Sprechgruppe, ein Einzelruf an eine DMR-ID oder ein
Alle-Ruf. **BrandMeister DE** legt die üblichen Ziele an: Lokal 9, Weltweit 91, Europa 92, D-A-CH 920, Deutschland 262,
die Regionen 2621 bis 2629 sowie Echotest 262997 und Trennen 4000 als Einzelruf. Vorhandene Kontakte werden nicht
doppelt angelegt.

| Kontakte | BrandMeister DE |
|---|---|
| ![Kontakte](../../screenshots/cps-kontakte.png) | ![BrandMeister DE](../../screenshots/cps-kontakte-bm.png) |

**Sprechgruppen aus der N8schicht-Liste.** *Codeplug › Kontakte › Sprechgruppen-Liste* lädt die Liste aus dem
Repository [n8schicht](https://github.com/dhartmann1979/n8schicht/blob/main/talkgroup_ids.json) (über 1400
Sprechgruppen). Ohne Internet nimmt der CPS den Stand, der bei seiner Version mitkam. „Deutschland (262…)“ wählt alle
deutschen Gruppen. Namen werden auf 16 Zeichen gekürzt, Umlaute ausgeschrieben.

![Sprechgruppen-Liste](../../screenshots/cps-sprechgruppen.png)

**DMR-ID-Datenbank.** Mit ihr zeigt das Funkgerät bei einem DMR-Ruf Rufzeichen, Namen und Ort statt nur der Nummer.

1. *Codeplug › DMR-ID-Datenbank* öffnen.
2. Quelle wählen: **Nur FreeRadioID.net** oder **Alle IDs (mit RadioID.net)**, rund 340 000 IDs. Dann „IDs laden“.
3. Bei „Alle IDs“ die Länder wählen. Voreingestellt sind Deutschland, Österreich und die Schweiz (rund 25 000 IDs).
   Der Platz reicht bei 24 Zeichen für rund 26 500 IDs, bei 16 Zeichen für mehr.
4. „Ins Funkgerät schreiben“. Das Funkgerät startet danach neu.

![DMR-ID-Datenbank](../../screenshots/cps-dmr-ids.png)

## 14. GPS & APRS im CPS

Unter *Codeplug › GPS & APRS*:

- **Position in DMR-Rufen:** „Alle DMR-Kanäle einschalten“ setzt die Position für den Zeitschlitz jedes DMR-Kanals.
  Einzeln geht es im Kanal-Dialog mit den Schaltern **TS 1** und **TS 2**.
- **APRS-Konfigurationen:** bis zu 8, je mit Name, SSID, Symbol, Kommentar (23 Zeichen), Pfad 1 und 2,
  APRS-Frequenz und Positions-Unschärfe. Im Kanal-Dialog wählst du die Konfiguration für den Kanal.

| GPS & APRS | APRS-Konfiguration |
|---|---|
| ![GPS & APRS](../../screenshots/cps-aprs.png) | ![APRS-Konfiguration](../../screenshots/cps-aprs-dialog.png) |

## 15. Bluetooth: TIDRADIO TD-BL-1

Der TD-BL-1 steckt wie das Kabel in der K1-Buchse und funkt per Bluetooth LE zum Rechner. Damit liest und schreibst
du den Codeplug ohne Kabel. Die Firmware flashst du weiter nur mit dem Kabel: Der Update-Modus des Geräts verträgt
die Pausen einer Funkverbindung nicht, und ein abgebrochener Flash-Vorgang lässt einen Chip leer zurück.

1. Adapter in die K1-Buchse stecken, Funkgerät einschalten.
2. *Gerät › Verbindung:* im Block **Bluetooth** auf das Such-Symbol klicken und den Adapter wählen.
3. **Verbindung prüfen.** Beim ersten Mal stellt der CPS die Baudrate des Adapters auf 115200 um und verbindet sich
   neu. Das dauert einige Sekunden und ist danach im Adapter gespeichert.
4. **Geschwindigkeit messen** liest 8 KB und zeigt Durchsatz, Wiederholungen und die Zeit für einen ganzen Codeplug.

| | |
|---|---|
| Stückgröße | 20 Byte funktionieren mit jedem Adapter und Rechner. 64, 128 oder 180 Byte sind schneller, wenn beide sie können. Gibt es Wiederholungen, wieder kleiner stellen |
| Schreiben | nur geänderte 4-KB-Sektoren. Passt die Gerätekennung nicht zum gelesenen Codeplug, schreibt der CPS alles |

Systemvoraussetzungen: Windows 10/11 mit Bluetooth LE, macOS 11+ (beim ersten Suchen den Bluetooth-Zugriff erlauben),
Linux mit laufendem BlueZ (`bluetoothd`).

---

# Teil C – Pflege

## 16. Zurück zur Original-Firmware

Im CPS unter *Firmware flashen* oben rechts auf **Original** umschalten. Das Display zeigt dann die gewählten
Original-Dateien als „neu“, rechts stehen die Knöpfe:

1. **Original A …** wählt die A-Datei (`B49E.D64.…`), **Original B …** die B-Datei (`B49C.D64.…`) aus dem
   Firmware-Paket von radioddity.com. Der CPS erkennt die bekannten Versionen an der Prüfsumme und lässt keine Datei auf
   den falschen Chip.
2. Funkgerät in den Update-Modus bringen (oben steht IAP_A) und **Chip A zurücksetzen**.
3. Die Taste lange drücken, bis IAP_B oben steht, dann **Chip B zurücksetzen**.
4. Funkgerät aus- und einschalten. Den gesicherten Codeplug mit der Radioddity-CPS zurückschreiben.

„Voller Flash“ heißt: Der ganze Anwendungsbereich des Chips wird gelöscht und mit der Original-Datei beschrieben. Von
der N8-Firmware bleibt nichts stehen. Der Loader des Herstellers, die Kalibrierung und der Display-Eintrag liegen
außerhalb und bleiben unverändert. Darum kommst du jederzeit wieder in den Update-Modus, auch wenn ein Vorgang abbricht.

**Symbole und Schriften der Original-Firmware** liegen im Datenspeicher des Geräts, nicht in der Firmware-Datei. Die
N8-Firmware beschreibt dort nur ihren eigenen Bereich (4 MB am Ende); die Werksdaten liegen weit darunter und werden
nie angefasst. Nach dem Zurücksetzen hat die Original-Firmware ihre Symbole, Schriften und ihr Startbild unverändert.

![Zurück zur Original-Firmware](../../screenshots/cps-firmware-original.png)

## 17. Fehlerbehebung

| Problem | Lösung |
|---|---|
| „Keine Antwort“ bei Verbindung prüfen | Funkgerät an? N8-Firmware drauf? Stecker ganz in der K1-Buchse? Richtigen Port gewählt? |
| Linux: Port lässt sich nicht öffnen | Gruppe `dialout` (bzw. `uucp`) fehlt: `sudo usermod -aG dialout $USER`, neu anmelden |
| „Das Funkgerät hat den Update-Modus nicht gemeldet“ | Taste beim Einschalten länger halten, bis IAP_A oben steht; Kabel erst einstecken, dann einschalten |
| A-Datei wird nicht erkannt | nur die A-Dateien aus Abschnitt 7 werden unterstützt (nicht die B-Datei, kein ZIP) |
| Prüfsumme passt nicht | erneut flashen; Kabel nicht bewegen |
| Am Gerät „Kein Codec: Sprache aus“ | erneut mit dem CPS flashen und die richtige A-Datei wählen |
| Bild klein in einer Ecke, auf dem Kopf, Farben verkehrt | Display-Variante von Hand wählen (Abschnitt 2.6) |
| PTT zeigt „Freifunk: nur PMR446/Freenet-Kanäle“ | Betriebsart Freifunk ist an, oder die Frequenz liegt zwischen den Kanälen (Abschnitt 5) |
| Betriebsart springt nach „Codeplug schreiben“ zurück | im CPS steht sie fest auf AFU oder Freifunk. *Grundeinstellungen › Betriebsart* auf „Gerät entscheidet“ stellen |
| PTT reagiert im DMR-Betrieb verzögert | Vor dem Senden spielt das Gerät den Sprecherlaubnis-Ton und sendet erst danach (bis zu 0,4 s). Unter *Einstellungen › Ton › Sprecherlaubnis-Ton* abschalten. Über ein Relais kommt die Zeit dazu, bis das Relais aufgetastet ist |
| Rauschen nach einiger Zeit im Leerlauf | *Einstellungen › Energiesparen › Akkusparen* aus und bitte melden, mit Zweikanal an oder aus |
| Bluetooth: Adapter wird nicht gefunden | Funkgerät an? Adapter fest in der K1-Buchse? Noch mit einer anderen App verbunden? Bluetooth am Rechner an? |
| Bluetooth: viele Wiederholungen oder Abbrüche | Stückgröße auf 20 Byte stellen, Rechner näher ans Funkgerät |
| Relais aus RepeaterMap ohne Ton oder mit falschem Color Code | die Bemerkung des Eintrags nennt ihn nicht: im Kanal nachtragen (Abschnitt 11) |

### Wenn das Gerät von selbst neu startet

Seit v26.12.3 hat das Gerät kein Absturzprotokoll mehr auf dem Bildschirm. Nach einem Fehler in der Firmware startet es
weiterhin von selbst neu. Melde einen Neustart bitte mit der Versionsnummer (*Einstellungen › Erweitert › Über*) und
dazu: Kanal (Simplex oder Relais), Empfang oder Senden, Zweikanal an oder aus und den Ladestand des Akkus.

## 18. Stand der Erprobung

Die N8-Firmware baut auf RadioFoundry auf. Dort sind auf dem GD-88 erprobt: FM, DMR-Sprache und -Daten, Zweikanal-Empfang
auf dem zweiten Empfänger, Senden, gespeicherte Einstellungen und die Verbindung zum Rechner.

Die Zusätze der N8-Firmware sind im Simulator und mit automatischen Tests geprüft. **Am Gerät noch nicht bestätigt**
sind:

| Funktion | Stand |
|---|---|
| BER-Anzeige, MIC-Pegel | im Simulator geprüft |
| Zweikanal-Anzeige | im Simulator geprüft |
| Betriebsart und Grenzstreifen aus dem CPS | gegen den Firmware-Code im Simulator geprüft |
| Leistungsstufen | ohne Wattmeter-Messung |

Bekannt und offen:

- **Neustarts im DMR-Betrieb** wurden gemeldet; die Ursache ist nicht gefunden. Was zu einer Meldung gehört, steht in
  Abschnitt 17.
- **PTT im DMR-Betrieb** fühlt sich träge an; die bekannte Wartezeit ist der Sprecherlaubnis-Ton (Abschnitt 17).

Rückmeldungen dazu sind willkommen.
