<!-- SPDX-License-Identifier: MIT -->
<!-- Copyright (c) 2026 Die N8schicht -->
# N8-GD-88 – Kurzanleitung

In sechs Schritten vom Original-GD-88 zum Funkbetrieb mit der N8-Firmware. Alles Weitere steht im
[Handbuch](README.md).

## Das brauchst du

- Radioddity GD-88 oder Kydera DR-880UV mit Programmierkabel (K1-Stecker)
- einen Rechner mit Windows 10/11, Linux oder macOS 11+
- das Firmware-Paket des GD-88 von radioddity.com: daraus die **A-Datei** (`B49E.D64.…`)
- den **N8-GD-88 CPS** und die Firmware von der
  [Release-Seite](https://github.com/dhartmann1979/N8-GD-88/releases/latest)

> [!IMPORTANT]
> Sichere zuerst deinen Codeplug mit der Radioddity-Software. Zurück zur Original-Firmware kommst du jederzeit
> ([Handbuch, Abschnitt 16](README.md#16-zurück-zur-original-firmware)).

## 1. CPS starten

CPS entpacken und starten (Linux: `./install.sh`). Der Assistent legt die verschlüsselte Datenbank an; ein Passwort ist
freiwillig.

## 2. Firmware flashen

Unter *Firmware flashen*:

1. „Neueste von GitHub“ lädt die Firmware für beide Chips.
2. Als Codec-Spender die A-Datei von Radioddity wählen.
3. Funkgerät aus, Kabel einstecken. Die **Seitentaste über der PTT** halten und einschalten, bis oben **IAP_A** steht.
   „Chip A flashen“.
4. Dieselbe Taste lange drücken, bis **IAP_B** steht. „Chip B flashen“.
5. Aus- und einschalten: Das N8-Startbild erscheint.

Das Display links zeigt dabei Anschluss, Version alt → neu, Fortschritt je Chip und den nächsten Schritt.

![Firmware flashen](../../screenshots/cps-firmware.png)

## 3. Codeplug lesen

*Gerät › Verbindung*: Port wählen, „Verbindung prüfen“. Dann *Gerät › Lesen & Schreiben* › „Codeplug lesen“.

## 4. Einrichten

| Du willst | Dann |
|---|---|
| **ohne Lizenz funken** (PMR446, Freenet) | *Codeplug › Freifunk-Kanäle* › „In den Codeplug“. Unter *Grundeinstellungen › Betriebsart* **Freifunk** wählen |
| **Amateurfunk** | *Codeplug › Allgemein*: Rufzeichen und DMR-ID eintragen. *Bandplan & Relais*: Locator eingeben (z. B. JO41OR), Relais ankreuzen, „in den Codeplug“ |
| **Amateurfunk nur hören** | wie Amateurfunk, aber in *Bandplan & Relais* „Nur hören“ wählen |
| **Namen statt DMR-IDs sehen** | *Codeplug › DMR-ID-Datenbank* › „IDs laden“ › „Ins Funkgerät schreiben“ |

## 5. Codeplug schreiben

*Gerät › Lesen & Schreiben* › „Codeplug schreiben“. Das Funkgerät startet neu. Mit dem Disketten-Symbol sicherst du den
Codeplug als Projekt.

## 6. Funken

![Startbildschirm](../../screenshots/firmware/display_start.png)

| Taste | Wirkung |
|---|---|
| ▲ / ▼ | Kanal wechseln |
| PTT | senden |
| Orange Taste oben | Leistungsstufe |
| Seitentaste über der PTT | lang: Zweikanal-Betrieb; kurz: A und B tauschen |
| Linke Softtaste | Menü |
| `#` lang | Sprechziel bei DMR wählen |

Oben in der Statuszeile steht, was gilt: **RUHE/RX/TX**, **FM/DMR**, **AFU** oder **FREI**, GPS-Satelliten und Akku.
Unten das Messfeld: **S** für die Feldstärke (der Balken zeigt nur Stationen; ohne Station zeigt der schmale graue Balken darunter den Rauschpegel, beim Empfang steht er auf 0), **BER** für die Qualität eines DMR-Rufs, **MIC** für deinen
Mikrofonpegel. Was jede Anzeige bedeutet, erklärt das [Handbuch, Abschnitt 2](README.md#2-das-display-erklärt).

Die Betriebsart schaltest du am Gerät mit der Kachel **Betriebsart** im Menü um.

## Wenn etwas nicht geht

[Fehlerbehebung im Handbuch](README.md#17-fehlerbehebung). Startet das Gerät von selbst neu, melde es bitte mit
Versionsnummer, Kanal und ob du gerade empfangen oder gesendet hast.
