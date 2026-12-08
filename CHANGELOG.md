<!-- SPDX-License-Identifier: MIT -->
<!-- Copyright (c) 2026 Die N8schicht -->
# Changelog

## v26.12.4 – 08.12.2026

Firmware: Der große S-Balken zeigt nur noch Stationen, der Rauschpegel steht nur im schmalen Balken darunter und
fällt beim Empfang auf 0, die Anzeige läuft mit 30 Bildern pro Sekunde noch flüssiger. CPS: Die Seite *Firmware
flashen* passt ohne Scrollen ins Fenster und zeigt alles Wichtige auf einem Display im N8-Stil, die ganze Oberfläche
ist kompakter und das Programmpaket kleiner.

### Firmware: S-Meter und Rauschbalken

#### Geändert

- **Der S-Balken zeigt nur noch Stationen.** Er füllt sich, sobald eine Station zu hören ist: ein DMR-Ruf, ein
  FM-Träger, der die Rauschsperre öffnet, oder das, was du mit der Monitor-Taste öffnest. Ist nichts zu hören, ist er
  leer und der Messwert rechts lautet „--“. Bisher stand im Leerlauf dort ein grauer Balken mit dem Rauschen, der sich
  leicht mit einem schwachen Signal verwechseln ließ.
- **Der Rauschpegel steht nur im schmalen Balken darunter.** Ohne Station zeigt der graue Balken das Rauschen, das der
  Empfänger gerade misst, vor der ersten Messung den im Leerlauf gelernten Wert. Kommt eine Station, fällt er auf 0
  und der S-Balken übernimmt; endet der Empfang, läuft der S-Balken zurück und der Rauschbalken wieder hoch. So steht
  immer nur eine Größe auf dem Messfeld, und man sieht auf einen Blick, ob der Kanal frei, verrauscht oder belegt ist.
- **Noch flüssiger.** Solange sich ein Balken bewegt, zeichnet das Gerät 30 statt 20 Bilder pro Sekunde, und der
  S-Balken steigt schneller auf den neuen Wert (Zeitkonstante 15 statt 20 ms). Steht alles still, zeichnet es weiter
  gar nicht neu. Weil nur die geänderten Zeilen zum Display gehen und das Zeichnen seit v26.12.3 etwa doppelt so schnell
  ist, kostet das kaum Rechenzeit.
- Wie bisher gilt das nur für das große S-Meter des oberen Kanals. Das kleine S-Meter des unteren Kanals im
  Zweikanal-Betrieb sowie BER und MIC bleiben unverändert.

#### Tests und Doku

- Zwei neue Abläufe im Anzeige-Test: ohne Station bleibt der S-Wert leer, mit Station zeigt er den Pegel.
- Handbuch (Abschnitt 2.3 und Legenden), Kurzanleitung, Spezifikation `docs/spec/ui.md` und alle Bildschirmfotos mit
  dem Messfeld neu.

### CPS: Flash-Display und schlankere Oberfläche

#### Neu

- **Flash-Display.** Links auf der Flash-Seite steht ein Display im Stil der N8-Firmware, eigenständig gezeichnet und
  kein Nachbau eines Geräts:
  - **Statuszeile** in N8-Blau mit Zustand (BEREIT, IAP, FERTIG, FEHLER), Anschluss und Modus (N8 oder ORIGINAL).
    Ohne Anschluss oder bei Bluetooth wird die Anschlussangabe rot, denn geflasht wird nur mit dem Kabel.
  - **GERÄT:** die Firmware im Funkgerät. Der Knopf „Abfragen“ fragt die laufende N8-Firmware, auch „Verbindung
    prüfen“ trägt die Version ein. Das CPS ordnet den gemeldeten Commit dem passenden Release auf GitHub zu, z. B.
    `v26.12.2 · b85157e4`; ohne Netz bleibt es beim Commit.
  - **Chip A (Hauptchip) und Chip B (Empfänger)** je mit Version alt → neu, Zustand (OFFEN, BEREIT, WARTE, LÖSCHT,
    SCHREIBT, FERTIG, FEHLER) und Fortschrittsbalken aus Segmenten wie das S-Meter, mit Prozentangabe.
  - **CODEC:** der erkannte Codec-Spender, gelb, solange die A-Datei fehlt.
  - **NÄCHSTER SCHRITT:** sagt jederzeit, was als Nächstes zu tun ist (Kabel wählen, Dateien laden, IAP_A bzw. IAP_B
    einstellen, Chip flashen, aus- und einschalten). Während des Flashens steht dort der laufende Vorgang, nach einem
    Fehler die Meldung in Rot. Die letzte Meldung („Release v26.12.4 geladen“) steht klein darüber.
  - **Softkey-Zeile** mit „Hilfe“ und, während des Flashens, „Abbrechen“.
- **Version neuer Dateien.** Bei eigenen Dateien liest das CPS die Version aus dem Dateinamen
  (`N8-GD-88-A-v26.12.4-nocodec.bin` → `v26.12.4`), beim Download vom Release.

#### Geändert

- **Flash-Seite ohne Scrollen.** Statt sechs Blöcken mit langen Texten untereinander stehen rechts nur noch die vier
  Schritte mit ihren Knöpfen (Firmware, Codec-Spender, Chip A, Chip B). Auf schmalen Fenstern rücken sie in zwei
  Spalten unter das Display. Die Schrift des Displays wächst mit dem Fenster.
- **Zurück zur Original-Firmware** ist kein eigener Block am Seitenende mehr, sondern ein Umschalter oben rechts
  („N8 installieren“ / „Original“). Display und Ablauf sind dieselben, die Funktion ist unverändert.
- **Erklärungen hinter „Hilfe“.** Die ausführlichen Texte (Sicherung vorher, Codec-Spender, Update-Modus, voller Flash,
  Symbole und Startbild) stehen vollständig im Hilfe-Fenster. Auf der Seite bleibt nur ein kurzer Hinweis zur
  Sicherung.
- **Kompaktere Oberfläche überall:** Kopfzeile 48 statt 56 Pixel hoch, Seitenleiste 228 statt 250 Pixel breit,
  kleinere Abstände zwischen und in den Blöcken, kompakte Dichte für Knöpfe, Listen und Felder. So passt auf jeder
  Seite mehr ins Fenster.

#### Kleiner

- **Paket `archive` entfernt.** Es war nur für eine CRC-32-Prüfsumme eingebunden; die rechnet das CPS jetzt selbst
  (geprüft gegen den Prüfwert von zlib). Damit fallen auch `posix` und eine Abhängigkeit weniger beim Bauen weg.
- **Debug-Symbole außerhalb des Pakets.** Die Builds laufen mit `--split-debug-info`: Der App-Code (`libapp.so`) ist
  unter Linux 6,6 statt 8,1 MB groß, das ganze Paket etwa 27 statt 29 MB. Fehlermeldungen bleiben lesbar.

#### Tests

- Neue Widget-Tests: Die Flash-Seite passt auf 1140×812, 1000×600 und 820×640 Pixel ohne Scrollen und ohne
  Überlauf, in beiden Modi. Das Display zeigt Fortschritt, Zustände und Abbrechen richtig. Versionen aus Dateinamen
  und die Zuordnung Commit → Release sind getestet, die neue CRC-32 gegen den Prüfwert.


## v26.12.3 – 07.12.2026

S-Meter flüssig animiert mit Spitzenmarke und Rauschbalken, Absturzprotokoll entfernt, Code abgesichert: statische
Analyse und strengere Warnungen in der CI, neun Fehler behoben, Zeichnen etwa doppelt so schnell.

### Geändert

- **S-Meter läuft stufenlos und flüssig.** Der S-Balken springt nicht mehr Segment für Segment, sondern läuft wie die
  Nadel eines Zeigerinstruments auf den Wert, auch zwischen zwei S-Stufen (1 dB genau). Er steigt in wenigen
  Hundertstelsekunden (70 % des Wegs im ersten Bild) und sinkt langsamer zurück, damit man den Pegel ablesen kann.
- **Spitzenmarke.** Eine schmale helle Marke bleibt eine Sekunde an der höchsten Stelle stehen und sinkt dann nach.
  So sieht man auch kurze Spitzen, etwa bei Fading oder den Bursts eines DMR-Rufs.
- **Rauschpegel als eigener schmaler Balken** unter dem S-Balken, durchgehend auf derselben Skala statt in Segmenten,
  und ebenso animiert. Er ist immer da, damit der S-Balken seine Höhe behält, und füllt sich, sobald das Gerät den
  Rauschpegel des Kanals kennt.
- **Nur oben.** Großes S-Meter und Rauschbalken gibt es nur beim oberen Kanal. Im Zweikanal-Betrieb behält der untere
  Kanal sein kleines S-Meter ohne Rauschbalken. BER und MIC zeigen wie bisher ganze Segmente.
- **Neu gezeichnet wird nur, solange sich das Meter bewegt**, im Takt der Anzeige (20 Bilder pro Sekunde). Steht der
  Balken, fordert er kein Bild an; die stehende Spitzenmarke erst, wenn sie zu sinken beginnt.
- **Zeichnen etwa doppelt so schnell.** Die Kantenglättung der Schrift merkt sich die Farbe jeder Kante, statt sie für
  jeden Bildpunkt neu zu mischen und in der Palette zu suchen, und Flächen werden byteweise gefüllt. Gemessen mit
  callgrind auf der animierten Startanzeige: 230 statt 530 Millionen Befehle für dieselben Bilder, die Bilder sind
  Pixel für Pixel gleich. Das lässt dem Gerät mehr Rechenzeit für Funk und Ton.

### Entfernt

- **Absturzprotokoll.** *Einstellungen › Erweitert › Absturzprotokoll*, die Frage nach einem Absturz und der
  Absturzbericht über DMR sind weg (`CONFIG_CRASH_SCREEN=n`). Nach einem Fehler in der Firmware startet das Gerät
  weiterhin von selbst neu, statt stehen zu bleiben.
- **Symbol-ZIP** (`N8-GD-88-<Version>-symbols.zip`) in den Releases: Sie diente nur dazu, Adressen aus dem
  Absturzprotokoll zu deuten.

### Behoben

Gefunden mit der neuen statischen Analyse (Clang-Analyzer und cppcheck):

- Vier Stellen lasen ein Byte hinter ihrer Grenze, bevor sie die Grenze prüften: der DMR-Talker-Alias beim Senden,
  der APRS-Empfänger einer Nachricht, die Tasknamen im Debug-Link und die MMDVM-Gerätebeschreibung.
- Beim Teilen einer Zone über DMR konnte ein Aufruf ohne Puffer trotzdem hineinschreiben (Null-Zeiger).
- Codeplug: Beim Ändern einer APRS-Konfiguration wurde die Kennung aus einem nicht gelesenen Puffer geprüft.
- ID-Datenbank per TFTP: Bei einem fehlerhaften Kopf wurde die Datensatzzahl uninitialisiert gelesen.
- Einstellungsspeicher: Die Prüfung eines abgebrochenen Speichervorgangs konnte hinter die 4-Byte-Kennung greifen.

Diese Fehler betreffen Randfälle; ein Zusammenhang mit den gemeldeten Neustarts im DMR-Betrieb ist nicht belegt.

### Absicherung (CI)

- **Statische Analyse bei jedem Pull Request:** `tools/static_analysis.py` lässt den Clang-Analyzer und cppcheck über
  den gesamten gemeinsamen Code (`core/`) laufen. Jeder neue Fund lässt die CI scheitern. Geprüfte Fehlalarme stehen
  mit Begründung in `tools/static_analysis_baseline.txt`.
- **Strengere Compiler-Warnungen** für Firmware und Host-Tests (`-Wformat=2`, `-Wvla`, `-Wpointer-arith`,
  `-Wstrict-prototypes`, `-Wold-style-definition`, `-Wduplicated-cond`), und **null Warnungen**: Eine Warnung aus
  unserem Code beim Firmware-Bau lässt die CI scheitern.
- **Host-Tests zusätzlich unter AddressSanitizer und UndefinedBehaviorSanitizer** in jedem Lauf.
- Die Stack-Prüfung beider Chips läuft weiter bei jedem Bau.

### Tests

- `meterBallisticsTest`: Anstieg, Abfall, Spitzenmarke, Ruhe, lange Pause, Zeitüberlauf.
- Ablauftests im Simulator auf 320×240: Das Meter bewegt sich zu einem neuen Wert und steht danach still
  (Simulator-Befehl `rssi:<dBm>`).
- Tests für den Talker-Alias ohne Endzeichen (fängt den Lesefehler unter AddressSanitizer) und das Zonen-Teilen ohne
  Puffer.

### Dokumentation

- Handbuch Abschnitt 2.3 (Bewegung des S-Meters, Rauschbalken nur oben), Abschnitt 17 (Neustart melden ohne
  Absturzprotokoll), Kurzanleitung; Bildschirmfotos des Funkgeräts neu.

### Hinweis

- Am Gerät ungeprüft. Wie flüssig das S-Meter auf dem Gerät läuft, hängt von der Rechenzeit der Anzeige ab; die
  Stack-Prüfung der CI zeigt, ob die Anzeige-Task genug Reserve behält.
- Die Firmware ist neu, der CPS unverändert bis auf die Versionsnummer.

## v26.12.2 – 07.12.2026

CPS: Relais von repeatermap.de aus der Umkreissuche, mit CTCSS-Ton und Color Code aus den Bemerkungen.

### Geändert

- **RepeaterMap (Locator) nutzt die Umkreissuche** von repeatermap.de (`aroundme.php`) statt der Textsuche. Auch sie
  braucht keinen Zugangsschlüssel. Der CPS fragt gezielt FM und DMR auf 2 m und 70 cm an, also nur das, was das GD-88
  kann. Mittelpunkt ist dein Locator.
- **Umkreis wählbar:** 25, 50, 100 oder 150 km, wie auf der Seite. Locator und Umkreis werden gespeichert.
- **Bemerkungen** der Einträge stehen in der Relaisliste (Echolink-Node, Netz, Hinweise der Sysops).
- **CTCSS-Ton aus den Bemerkungen:** „CTCSS 88,5 Hz“, „Subton 67 Hz“ oder „123 Hz“ werden erkannt und als Ton des
  FM-Kanals übernommen. Nur die 50 üblichen Töne zählen, der Rufton 1750 Hz nicht.
- **Color Code aus den Bemerkungen:** „CC1“, „Color Code 3“ oder „Farbcode 7“ setzt den Color Code des DMR-Kanals.
  Ohne Angabe bleibt CC 1.
- Der Parser findet die Spalten über die Kopfzeile und liest damit Such- und Umkreisseite, auch als gespeicherte Datei.

### Tests

- Test gegen eine echte Umkreisseite um JO41OR: Töne, Color Code, Rufton 1750 Hz, Bänder.

### Dokumentation

- Handbuch, Abschnitt Bandplan & Relais: Umkreissuche, Umkreis, CTCSS und Color Code aus den Bemerkungen.

### Hinweis

- Die Firmware ist unverändert bis auf die Versionsnummer.

## v26.12.1 – 06.12.2026

Anzeige: Rauschpegel als grauer Schatten im S-Meter, Statuszeile und Zweikanal-Anzeige aufgeräumt.

### Geändert

- **Rauschpegel im S-Meter.** Unter dem S-Balken liegt jetzt ein schmaler grauer Streifen: der Pegel, den der
  Empfänger auf dem Kanal ohne Signal misst. Das Gerät lernt ihn, solange der Kanal frei ist. So liest man ein Signal
  gegen das Rauschen, auf dem es steht: Je weiter der farbige Balken über den Schatten hinausragt, desto besser.
  In der Einkanal-Anzeige und im Zweikanal-Betrieb im Messfeld von Kanal A.
- **Feldstärke-Balken aus der Statuszeile entfernt.** Die vier Balken vor dem Akku gibt es nicht mehr; die Feldstärke
  steht im S-Meter. Die Statuszeile zeigt Zustand, Sendeart, Betriebsart, GPS und Akku.
- **Zweikanal-Anzeige ohne Empfangszeile.** Die Zeile „Empfang auf A“ mit ihrem Pegelverlauf unter den beiden Kanälen
  entfällt: Jeder Kanal hat sein eigenes S-Meter, und Farbe und Kennung zeigen, wo ein Ruf läuft.

### Dokumentation

- Handbuch, Abschnitt 2: nummerierte Bildschirmfotos und Tabellen neu, Absatz zum Rauschpegel. Alle Bildschirmfotos
  des Funkgeräts neu aufgenommen (Statuszeile ohne Balken).

### Hinweis

- Am Gerät ungeprüft. Der Rauschpegel kommt aus der Messung, mit der die Firmware schon die Rauschsperre steuert.
- Die Firmware ist neu, der CPS unverändert bis auf die Versionsnummer.



Die erste Version ohne Vorschau-Kennzeichen. Gegenüber v26.12b13 neu: eine Prüfrunde über alle Funktionen, zwei
Korrekturen beim Relais-Import, ein neu geschriebenes Handbuch und eine Kurzanleitung.

### Geprüft

- **Speicher- und Laufzeitprüfung.** Alle Host-Tests der Firmware laufen fehlerfrei unter AddressSanitizer und
  UndefinedBehaviorSanitizer: rund 190 Testprogramme, kein Befund. Diese Prüfer finden Pufferüberläufe, Zugriffe auf
  freigegebenen Speicher und undefiniertes Verhalten, also die typischen Ursachen für Abstürze.
- **Die N8-Bildschirme unter Last.** Startbildschirm, Zweikanal-Anzeige, Messfeld (S, BER, MIC), Icon-Menü,
  Betriebsart und Absturzprotokoll liefen zusätzlich mit denselben Prüfern in allen Displaygrößen des Simulators,
  mit den längsten Namen, höchsten IDs, Rufen auf beiden Empfängern, Senden und Leistungswechsel: kein Befund.
- **Stack.** Die tiefste Aufrufkette jeder Task passt bei beiden Chips in ihren Stack (statische Prüfung in der CI).
- **CPS.** Statische Analyse ohne Befund, alle Tests bestanden, darunter die Tests gegen den Firmware-Code
  (Codeplug lesen und schreiben, Betriebsart, Grundeinstellungen).

Diese Prüfungen laufen auf dem Rechner, nicht auf dem Funkgerät. Was am Gerät noch nicht bestätigt ist, steht im
Handbuch, Abschnitt 18.

### Behoben

- **Relais-Import: kein Relais geht mehr verloren.** Hatte ein Rufzeichen mehrere Relais am selben Ort (etwa FM auf
  2 m und 70 cm), bekamen sie denselben Kanalnamen, und das zweite fiel beim Import stillschweigend weg. Jetzt bekommt
  es die Frequenz in den Namen (`DB0XX 145.675`, bei DMR `DB0XX 438.84 T1`). Derselbe Kanal kommt weiterhin nicht
  doppelt.
- **RepeaterMap: nur Bänder, die das Funkgerät kann.** Die Suche nennt auch Relais auf 23 cm, 6 m und 10 m. Der CPS
  ließ sie durch und ordnete sie als 2 m oder 70 cm ein; jetzt lässt er sie weg.

### Dokumentation

- **Handbuch neu geschrieben** ([docs/anleitung/de](docs/anleitung/de/README.md)), in drei Teilen: das Funkgerät, der
  CPS, Pflege. Neu ist das Kapitel **„Das Display erklärt“** mit nummerierten Bildschirmfotos von Startbildschirm,
  DMR-Ruf und Zweikanal-Anzeige und einer Tabelle zu jeder Nummer, dazu das Messfeld (S, BER, MIC), die Farben, eine
  Tastentabelle und der Abschnitt „Stand der Erprobung“.
- **Kurzanleitung** ([kurzanleitung.md](docs/anleitung/de/kurzanleitung.md)): in sechs Schritten vom Original-GD-88
  zum Funkbetrieb.
- `tools/n8_annotate.py` erzeugt die nummerierten Bildschirmfotos aus den Simulator-Bildern.

### Bekannt und offen

- **Neustarts im DMR-Betrieb** wurden gemeldet. Die Prüfrunde hat keine Ursache gefunden. Nach einem Neustart bitte
  *Einstellungen › Erweitert › Absturzprotokoll* fotografieren, ohne das Gerät vorher auszuschalten.
- **PTT im DMR-Betrieb** fühlt sich träge an. Die bekannte Wartezeit ist der Sprecherlaubnis-Ton (bis zu 0,4 s);
  er lässt sich unter *Einstellungen › Ton* abschalten.
- Am Gerät noch nicht bestätigt: BER-Anzeige, MIC-Pegel, Zweikanal-Anzeige, Betriebsart und Grenzstreifen aus dem CPS.

### Seit der ersten Vorschau (v26.12b1 bis b13)

Zweikanal-Anzeige mit eigenem Messfeld je Empfänger · S-Meter in S-Stufen, BER bei DMR, MIC beim Senden · Betriebsart
Amateurfunk/Freifunk am Gerät und im CPS · PMR446 und Freenet in FM und DMR mit Leistungsgrenzen, Grenzstreifen BE/PL ·
fünf Leistungsstufen · GPS-Satelliten in der Statuszeile · Icon-Menü im N8-Design · Absturzprotokoll mit Grund des
letzten Starts · CPS: Mehrfachauswahl, Grundeinstellungen mit Vorlagen, Bandplan, Relais nach Locator, Sprechgruppen-
und DMR-ID-Listen, Bluetooth, zurück zur Original-Firmware.



Grenzstreifen für Freenet und Relais im Umkreis direkt von repeatermap.de.

### Neu

- **Grenzstreifen Belgien/Polen.** Innerhalb von 10 km zur Grenze nach Belgien oder Polen erlaubt die
  Allgemeinzuteilung für Freenet (Vfg. 45/2025) nur 0,5 W statt 1 W. Der neue Schalter **Grenzstreifen BE/PL**
  begrenzt Freenet dann auf 500 mW, in beiden Betriebsarten:
  - am Funkgerät: *Einstellungen › Sprechen & Hören › Grenzstreifen BE/PL*,
  - im CPS: *Codeplug › Grundeinstellungen › Grenzstreifen* mit An, Aus und „Gerät entscheidet“, wie die Betriebsart.
  Ein Freenet-Kanal mit 1 W sendet dann mit 500 mW, die Leistungstaste schaltet nur bis 500 mW. PMR446 bleibt bei
  500 mW. Der Schalter steht im Codeplug (Einstellungsbereich, Schlüssel 0x000B) und in den Einstellungen des Geräts
  (Bit 7 von `rs_flags`); Vorlagen (`.n8set`) nehmen ihn mit. Neue Freifunk-Kanäle legt das CPS mit eingeschaltetem
  Grenzstreifen gleich mit 500 mW an.
- **RepeaterMap nach Locator.** *Codeplug › Bandplan & Relais › RepeaterMap (Locator)* holt die FM- und DMR-Relais im
  Umkreis eines Locators von repeatermap.de (die Umkreissuche, ohne Zugangsschlüssel), nach Entfernung sortiert, mit
  Locator und Entfernung in der Liste. Der Locator wird gespeichert. Eine im Browser gespeicherte Suchseite lässt sich
  auch als Datei laden.
- **Codeplug-Editor im Browser:** das Feld „Freenet border strip“ für den neuen Schlüssel.

### Betriebsarten im Überblick

| Betriebsart | Senden |
|---|---|
| Amateurfunk (AFU) | auf allen Bändern frei; auf PMR446 und Freenet gelten deren Grenzen |
| Freifunk | nur PMR446: 16 Kanäle, FM und DMR, 100 mW oder 500 mW |
| | nur Freenet: 6 Kanäle, FM und DMR, 100 mW, 500 mW oder 1 W (im Grenzstreifen bis 500 mW) |

### Hinweise

- Bei RepeaterMap-Relais fehlen CTCSS-Ton und Color Code (die Suchseite nennt sie nicht): DMR kommt mit CC 1, FM ohne
  Ton an. Bitte im Kanal prüfen.
- Am Gerät ungeprüft. Geprüft in den Host-Tests: Schlüssel aus dem CPS, Leistungsgrenze und Leistungstaste auf Freenet,
  Schlüssel entfernt (Gerät behält seinen Wert); im CPS die Vorlage und das Lesen einer echten Suchseite.

## v26.12b12 – 06.12.2026

Betriebsart Amateurfunk/Freifunk jetzt auch im CPS, Grundeinstellungen zum Voreinstellen und Sichern, DMR auf Freenet.

### Neu

- **Betriebsart im CPS umstellbar.** *Codeplug › Grundeinstellungen › Betriebsart*: Amateurfunk (AFU), Freifunk oder
  „Gerät entscheidet“. Nach „Codeplug schreiben“ gilt sie im Funkgerät. Am Gerät schaltet weiterhin die Kachel
  **Betriebsart** um; das steht beim nächsten Lesen auch im CPS.
- **Grundeinstellungen voreinstellen.** Dieselbe Seite stellt die Hinweistöne ein: Ton am Ende eines DMR-Rufs, Warnton
  vor der Sendezeitbegrenzung, Akku-Warntöne, Ton bei abgelehntem Senden. Jede Einstellung kennt An, Aus und „Gerät
  entscheidet“ (der Codeplug sagt nichts, das Funkgerät behält seine Einstellung).
- **Grundeinstellungen sichern.** „Als Vorlage sichern“ schreibt sie in eine Datei (`.n8set`), auf Wunsch mit
  Rufzeichen, DMR-ID und Startbild; „Vorlage laden“ übernimmt sie in einen anderen Codeplug. Projekte und
  Abbild-Dateien (`.n8cp`) enthalten die Grundeinstellungen jetzt ebenfalls.
- **DMR auf Freenet.** Die sechs Freenet-Kanäle (12,5 kHz) senden jetzt FM **und DMR**, bis 1 W. Bisher war dort nur FM
  erlaubt. Grundlage: Die Allgemeinzuteilung der Bundesnetzagentur (Vfg. 45/2025) erlaubt auf den 12,5-kHz-Kanälen
  analogen und digitalen Betrieb. *Codeplug › Freifunk-Kanäle* legt sie mit „Freenet DMR dazu“ an.

### Betriebsarten im Überblick

| Betriebsart | Senden |
|---|---|
| Amateurfunk (AFU) | auf allen Bändern frei |
| Freifunk | nur PMR446: 16 Kanäle, FM und DMR, 100 mW oder 500 mW |
| | nur Freenet: 6 Kanäle, FM und DMR, 100 mW, 500 mW oder 1 W |

Die Grenzen von PMR446 und Freenet (Kanalraster, 12,5 kHz, Höchstleistung) gelten in beiden Betriebsarten. Hören geht
immer überall.

### Geändert

- **Die Betriebsart steht jetzt im Codeplug** (Einstellungsbereich, Schlüssel 0x000A). Kachel und Menü am Gerät
  schreiben sie dorthin und in die Einstellungen des Geräts. Ein Codeplug ohne diese Angabe (ältere Dateien, „Gerät
  entscheidet“) ändert die Betriebsart nicht.
- Der CPS liest und schreibt einen weiteren Bereich (4 KB, „Grundeinstellungen“).

### Schon vorhanden: Band- und Frequenzpläne, Relaislisten

- *Codeplug › Bandplan & Relais* (seit v26.12b8): Bandplan für 2 m, 70 cm, PMR446 und Freenet, Kanalvorlagen, DMR-Relais
  von RadioID.net und der N8schicht-Liste per Klick, FM- und DMR-Relais aus Dateien (CHIRP-CSV, Relais-JSON).
- Ein direkter Abruf von repeatermap.de fehlt weiterhin: Die Schnittstelle dort gibt Daten nur mit einem persönlichen
  Zugangsschlüssel heraus.

### Hinweis

- Am Gerät ungeprüft. Geprüft ist der Weg CPS ↔ Firmware im Simulator: Betriebsart schreiben, zurücklesen, und ein
  Abbild ohne Grundeinstellungen löscht die des Geräts nicht.
- Die Neustarts im DMR-Betrieb aus v26.12b11 sind weiter offen; dafür bitte das Absturzprotokoll fotografieren.



Diagnose für Neustarts im DMR-Betrieb. Diese Version behebt die Neustarts noch nicht: Sie zeigt am Gerät, warum es neu
gestartet ist, damit sich die Ursache finden lässt.

### Neu

- **Absturzprotokoll nennt den Grund für den letzten Start.** *Einstellungen › Erweitert › Absturzprotokoll* zeigt in
  der letzten Zeile, warum das Gerät zuletzt gestartet ist und wie lange es davor lief: eingeschaltet, Neustart durch
  das Gerät oder „Watchdog-Reset oder Spannungseinbruch“. Bisher stand bei einem Reset ohne Eintrag nur „Kein Absturz
  aufgezeichnet“, und ein Fehler in der Firmware war nicht von einem Spannungseinbruch beim Senden zu unterscheiden.
- **Symbole zu jedem Release.** `N8-GD-88-<Version>-symbols.zip` enthält die gelinkten Programme und Link-Maps beider
  Chips (ohne Codec). Damit lässt sich die Adresse aus dem Absturzprotokoll einer Stelle im Programm zuordnen.

### Geprüft

- **Stack-Prüfung in der CI.** Die CI rechnet jetzt für beide Chips nach, ob die tiefste Aufrufkette jeder Task in
  ihren Stack passt. Ergebnis für diese Version: alle Tasks passen (A: am knappsten die Anzeige mit 52 Byte über der
  Reserve von 128 Byte; B: 164 Byte). Ein Stack-Überlauf durch die neuen N8-Bildschirme ist damit als Ursache der
  Neustarts unwahrscheinlich.

### PTT im DMR-Betrieb

- Nichts geändert. Die größte bekannte Wartezeit zwischen PTT und Aussendung ist der **Sprecherlaubnis-Ton**: Das
  Gerät spielt ihn vor dem Senden und tastet erst danach (bis zu 0,4 s), weil der Ton bei diesem Chip sonst mit auf
  die Aussendung käme. Unter *Einstellungen › Ton › Sprecherlaubnis-Ton* lässt er sich abschalten. Am Gerät gemessen
  ist das nicht.

### So hilfst du bei der Fehlersuche

- Nach dem nächsten Neustart, ohne auszuschalten, das Absturzprotokoll öffnen und fotografieren (Handbuch, Abschnitt
  11). Dazu: Kanal (Simplex oder Relais), Empfang oder Senden, Zweikanal-Anzeige an oder aus.



Fehlerbehebung: Die Kachel „Betriebsart“ schaltet jetzt wirklich zwischen Amateurfunk und Freifunk um.

### Behoben

- **Betriebsart ließ sich am Gerät nicht umschalten.** Die Kachel **Betriebsart** im Icon-Menü zeigte nach OK zwar die
  Meldung „Freifunk: nur PMR446 und Freenet“, gab die Einstellung aber nie an den Funkteil weiter. Das Gerät blieb
  deshalb im Amateurfunk-Betrieb, die Statuszeile zeigte weiter **AFU**, und jeder weitere Druck brachte wieder dieselbe
  Meldung. Jetzt übergibt die Kachel die Betriebsart an den Funkteil, der sie auch speichert: Sie bleibt nach dem
  Aus- und Einschalten erhalten.
- **Statuszeile und Kachel folgen sofort.** **AFU** oder **FREI** in der Statuszeile sowie Symbol und Wert der Kachel
  wechseln mit dem Tastendruck, nicht erst bis zu einer Sekunde später.
- Der Schalter unter *Einstellungen › Sprechen & Hören › Freifunk-Modus* war von dem Fehler nicht betroffen.

### Intern

- Der Simulator behandelt die Betriebsart jetzt wie die Firmware: Setzen allein ändert nichts, erst die Übergabe an den
  Funkteil. Die beiden Ablauftests der Kachel („auf Freifunk“ und „zurück“) hätten den Fehler damit gefunden und
  sichern ihn jetzt ab.

### Hinweis

- Am Gerät ungeprüft sind weiterhin: BER-Anzeige, MIC-Pegel, Zweikanal-Anzeige und die Ruhe-Rauschsperre aus b7 bis b9.
  Rückmeldungen dazu sind willkommen.

## v26.12b9 – 04.12.2026

Die neue Zweikanal-Anzeige: der gewählte Kanal groß mit Frequenz und Messfeld, der zweite Empfänger klein darunter mit
eigenem Messfeld.

### Zweikanal-Anzeige im N8-Stil

- **Oben, groß: der gewählte Kanal.** Kennung A oder B auf N8-Blau, Kanalnummer und Name, rechts PTT. Darunter die
  **Frequenz in der größten Schrift**, rechts Zone und Leistung. Dann Sprechziel oder Anrufer, rechts Zeitschlitz und
  Color Code oder „Gehört vor …“. Darunter das große **Messfeld mit Skala**: S-Meter, bei einem DMR-Ruf die
  Bitfehlerrate (BER), beim Senden der Mikrofonpegel (MIC).
- **Darunter, klein: der andere Empfänger.** Kennung, Kanalnummer und Name, rechts die Frequenz, darunter Sprechziel
  oder Anrufer und ein **kompaktes S-Meter** mit Messwert.
- Kennung und Frequenz werden grün, wenn dort ein Ruf ankommt (mit RX), und rot beim Senden (mit TX). SK1 tauscht die
  beiden Kanäle; der gewählte ist immer der große. Unten stehen wie bisher die letzten Rufe.
- Ein eigener Entwurf der N8schicht nach dem Vorbild der Anzeigen von Zweiband-Handfunkgeräten, kein Nachbau einer
  bestimmten Anzeige. Auf Displays ab 300 Pixel Breite in Farbe; auf kleineren bleibt die bisherige Anzeige mit zwei
  gleich großen Feldern.
- Das Messfeld ist jetzt ein Baustein (`n8_meter`), der groß mit Skala oder kompakt in einer Zeile gezeichnet wird.
- Geprüft im Simulator: alle bisherigen Zweikanal-Abläufe (`uiFlowTest`) und die Layout-Prüfung über alle
  Displaygrößen, Themes und Sprachen laufen ohne Fehler. Am Gerät noch nicht geprüft.

### Zurück zur Original-Firmware: Symbole im Datenspeicher

- Symbole, Schriften und Startbild der Original-Firmware liegen im Datenspeicher des Geräts (SPI-NAND), nicht in der
  Firmware-Datei. Die N8-Firmware beschreibt und löscht dort nur ihren eigenen Bereich (32 Blöcke, 4 MB, ab Block 1920
  von 2048); die Werksdaten liegen alle darunter und werden nie angefasst. Nach dem Zurücksetzen sind die Symbole der
  Original-Firmware deshalb unverändert da.
- Das CPS sagt das jetzt im Block „Zurück zur Original-Firmware“, das Handbuch in Abschnitt 10. Ein Sichern und
  Zurückspielen der Symbole braucht es deshalb nicht; das CPS kann den Werksbereich auch nicht schreiben.

### Doku

- Handbuch: neuer Abschnitt „Zweikanal-Anzeige“ mit vier Screenshots, Abschnitt 10 ergänzt. Spezifikation `ui.md` 2.6.
  UI-Galerie neu erzeugt.

## v26.12b8 – 04.12.2026

Der Startbildschirm im Stil eines Funkgeräts mit Messfeld (S-Meter, BER bei DMR, Mikrofonpegel beim Senden), die
Betriebsart Freifunk/Amateurfunk als Kachel im Menü, die Satellitenzahl am GPS-Symbol. Die Leistung hat wieder ihre
fünf Stufen und ist auf den Freifunk-Kanälen frei wählbar. Das CPS erzeugt Kanäle aus Bandplan und Relaislisten, auch
nur zum Hören.

### Leistung: zurück zu fünf Stufen, im Freifunk frei wählbar

- Die 50-mW-Zwischenstufen aus b7 sind wieder weg. Es gibt die fünf Stufen der Werkskalibrierung: **100 mW, 500 mW,
  1 W, 2,5 W, 5 W**. Die Leistungstaste schaltet durch alle fünf.
- **Freifunk-Sperre je Band:** PMR446 höchstens 500 mW, **Freenet höchstens 1 W** (bisher beide 500 mW). Die Stufen
  darunter sind frei wählbar: auf PMR446 100 mW oder 500 mW, auf Freenet 100 mW, 500 mW oder 1 W. Der Gerätestandard
  (1 W) gilt auf Freenet unverändert und wird auf PMR446 zu 500 mW.
- Die Anzeige zeigt jetzt, was wirklich gesendet wird: Ein Kanal, der höher eingestellt ist, steht auf dem
  Startbildschirm mit der Grenze des Bandes. Leistungstaste und Schnellwahl laufen auf diesen Kanälen nur bis zur
  Grenze und springen dann auf 100 mW.
- **Wichtig nach b7:** Wer in b7 einem Kanal eine Zwischenstufe gegeben hat (zum Beispiel 150 mW), liest den Codeplug
  einmal mit dem CPS b8 und schreibt ihn zurück. Das CPS macht daraus die Stufe darunter. Ohne diesen Schritt sendet
  das Gerät auf diesem Kanal mit 5 W.
- CPS: fünf Stufen in Kanal-Dialog und „Leistung setzen“; Freifunk-Kanäle werden mit 500 mW (PMR446) und 1 W (Freenet)
  angelegt.

### Startbildschirm im N8-Stil

Ein eigener Entwurf nach dem Vorbild der Anzeigen von Handfunkgeräten wie dem Yaesu FT5D, in den Farben der N8schicht.
Kein Nachbau dieser Anzeige: Aufbau, Symbole und Schrift sind die der N8-Firmware.

- **Messfeld** unten auf dem Startbildschirm und im DMR-Ruf: ein Balkenmesser mit Skala und Messwert auf dunkelblauem
  Feld, die Bezeichnung als Feld in N8-Blau. Es wechselt von selbst:
  - **S**: Feldstärke in S-Stufen, im Leerlauf grau, beim Empfang grün, über S9 gelb und rot.
  - **BER** bei einem DMR-Ruf: die **Bitfehlerrate** der Sprache von 10 % bis 0,01 %, grün unter 1 %, gelb bis etwa
    5 %, rot darüber, rechts der Wert. Gemessen an der Fehlerkorrektur der Sprachrahmen (47 geschützte Bit je Rahmen),
    geglättet über etwa eine Viertelsekunde (`core/dmr/call/dmr_ber.c`, Schalter `CONFIG_DMR_BER`).
  - **MIC** beim Senden mit eigener Stimme im Einkanal-Betrieb: der **Mikrofonpegel** in dB unter Vollaussteuerung,
    blau, ab −10 dB gelb, an der Grenze rot (`radio_view_t.mic_level`, Schalter `CONFIG_MIC_METER`).
- **Abzeichen** für Ton, Bandbreite, Rauschsperre, Zeitschlitz und Color Code als Felder, wie schon die Leistung.
- **Statuszeile:** die Betriebsart **AFU** oder **FREI** hinter FM/DMR; am GPS-Symbol die **Zahl der Satelliten** (im
  Fix die genutzten, beim Suchen gelb die sichtbaren).
- BER und MIC sind im Simulator und in Host-Tests geprüft, am Gerät noch nicht.

### Betriebsart im Menü

- Neue Kachel **Betriebsart** im Icon-Menü (die elfte): Ein Druck auf OK schaltet zwischen **Amateurfunk** (alle
  Bänder) und **Freifunk** (senden nur auf PMR446 und Freenet). Eigenes Symbol je Betriebsart, eine Meldung sagt, was
  jetzt gilt. Der Schalter unter *Einstellungen › Sprechen & Hören* bleibt.
- Hören geht in beiden Betriebsarten auf allen Bändern.

### CPS: Bandplan & Relais

- Neue Seite *Codeplug › Bandplan & Relais*: erzeugt Kanäle, analog und digital.
- **Betriebsart „Nur hören“** (voreingestellt): Amateurfunk-Kanäle werden als „Nur RX“ angelegt. So lassen sich Relais
  und Simplex auch im Freifunk-Modus und ohne Zeugnis hören. „Amateurfunk“ legt sie zum Senden an, mit Ablage, CTCSS,
  Color Code und Zeitschlitz.
- **Kanalvorlagen aus dem Bandplan:** 2 m und 70 cm FM-Simplex mit Anrufkanälen, DMR-Simplex (TG 99), Relais-Raster
  2 m (−600 kHz) und 70 cm (−7,6 MHz), APRS und ISS zum Hören.
- **Relais:** DMR-Relais von RadioID.net (weltweit rund 11 000, Deutschland rund 750) mit Filter nach Land,
  Bundesland, Band und Suche; pro Relais zwei Kanäle (TS1, TS2) mit der ersten Sprechgruppe des Zeitschlitzes als
  Kontakt. Dazu die N8schicht-Liste und eigene Dateien (CHIRP-CSV für FM, JSON mit einer Liste „relais“).
- repeatermap.de gibt seine Schnittstelle nur mit einem Token auf Anfrage frei. Einen direkten Abruf hat das CPS
  deshalb nicht; FM-Relais kommen über eine Datei.
- Der Bandplan für 2 m, 70 cm, PMR446 und Freenet steht als Tabelle auf der Seite.
- Zonen je Vorlage, Relais in „Relais“, bei mehr als 80 Kanälen „Relais 2“ und so weiter.

### Tests und Doku

- Host-Tests: `dmrBerTest` (Bitfehlerrate), `powerTopTest` (Grenzen je Band), `radioFeaturesN8Test` (Leistung auf
  PMR446 und Freenet, Leistungstaste, Mikrofonpegel; die ganze Funkkern-Suite mit Freifunk-Sperre, BER und MIC an),
  `freifunkTest`, zwei neue Menü-Abläufe in `uiFlowTest`. Layout-Prüfung über alle Displaygrößen ohne Fehler.
- CPS-Tests: `bandplan_test.dart` (Vorlagen, drei Dateiformate, nur hören, Sprechgruppen, Zonen), Leistungsbytes
  samt Umsetzung der b7-Zwischenstufen.
- Übersetzungen der neuen Texte in Deutsch, Spanisch, Französisch, Italienisch und Chinesisch.
- Handbuch: Startbildschirm, Betriebsart, Bandplan & Relais, Leistung; neue Screenshots. Spezifikation: `ui.md` 2.6,
  `freifunk.md`. UI-Galerie neu erzeugt.

## v26.12b7 – 04.12.2026

Leistung in 50-mW-Schritten und gut sichtbar, S-Meter in S-Stufen, kein Rauschen mehr im Leerlauf. Im CPS
Mehrfachauswahl und Löschen in allen Listen, die Sprechgruppen-Liste der N8schicht und die DMR-ID-Datenbank von
FreeRadioID.net.

### Leistung: 100 mW bis 5 W in 50-mW-Schritten

- **99 Leistungsstufen** statt 5: 100 mW, 150 mW, 200 mW … 4,95 W, 5 W.
- Gemessen (Werkskalibrierung) sind 100 mW, 500 mW, 1 W, 2,5 W und 5 W. Jede Stufe dazwischen bekommt ihre Ansteuerung
  aus den beiden benachbarten Messpunkten, auf der dB-Skala verteilt (`tools/gd88_power_steps.py` erzeugt die Tabelle).
  Die gemessenen Stufen treffen ihren Messwert genau. **Die Zwischenstufen sind am Wattmeter noch nicht
  nachgemessen.**
- Die **Leistungstaste** (SK3) und die Schnellwahl springen weiter zwischen den fünf gemessenen Stufen; 99 Tastendrücke
  für einen Umlauf wären unbrauchbar. Jede 50-mW-Stufe gibt es im Kanal-Editor am Gerät und im CPS.
- Codeplug-Kompatibilität: Leistungsbyte 1–10 (qdmr-Skala) bedeutet dasselbe wie bisher, ab 11 steht es für eine
  Stufe genau. Codeplugs aus b6 und älter behalten ihre Leistung.
- Kern: `board_t.power_qdmr` (qdmrs 10 Schritte auf die Stufen eines Geräts mit mehr als 10 Stufen) und
  `board_t.power_stops` mit `board_power_step()` (die Stufen der Leistungstaste); Spezifikation
  `open-firmware-cps.md`, Byte 0x19.

### Startbildschirm

- **Leistungs-Abzeichen:** In der Chip-Zeile steht die Leistung als Feld mit vier Balken und der Wattzahl. Gelb mit
  Punkt, wenn vorübergehend geändert, rot auf der höchsten Stufe. Auf Schwarzweiß-Displays ohne Hintergrund.
- **S-Meter in S-Stufen** (IARU, S9 = −93 dBm, 6 dB je Stufe): neun Segmente bis S9 (ungerade höher), dahinter +10 und
  +20 dB in Gelb, +40 dB in Rot. Der Wert steht als „S7“, „S9“, „S9+22“, daneben klein „dBm“, wenn Platz ist. Bei
  DMR-Rufen und FM-Empfang.
- Schalter `CONFIG_N8_HOME` (an).

### Rauschen im Leerlauf behoben

- Nach einiger Zeit ohne Empfang schaltet das Energiesparen den Empfänger im Takt aus und ein. Dabei ging das gemeinsame
  Empfangsteil kurz aus, die Rauschsperre des zweiten Empfängers (B) öffnete auf dem Sprung, und der erste Empfänger
  kam mit seiner eigenen NF-Einstellung zurück. Das war als Rauschen im eigenen Lautsprecher zu hören, nicht auf
  Sendung; ein anderes Funkgerät hörte deshalb nichts.
- Jetzt hält der Lautsprecher die Empfänger bei jedem Schritt kurz stumm (150 ms beim Schlafen, 120 ms beim Aufwachen,
  `gd88_path_quiet`), und beim Aufwachen stellt die Firmware die NF des ersten Empfängers wieder so, wie die
  Rauschsperre sie hat. Pieptöne und DMR-Sprache laufen weiter. Host-Test in `gd88PathsTest`.
- Am Gerät noch nicht nachgeprüft. Wer es weiter hört: *Einstellungen › Energiesparen › Akkusparen* aus und bitte
  melden, ob Zweikanal an war.

### CPS: Mehrfachauswahl und Löschen

- **Kanäle, Kontakte, Zonen, RX-Gruppen** und die Kanäle einer Zone haben Kästchen zum Auswählen, darüber „Alle“,
  „Keine“ und „n löschen“. Gelöschte Kanäle verschwinden aus allen Zonen, gelöschte Kontakte aus Kanälen und
  RX-Gruppen.
- **Kanal löschen ging nicht:** Der Papierkorb stand in der letzten Tabellenspalte und lag bei normaler Fensterbreite
  rechts außerhalb. Jetzt gibt es die Auswahlleiste oben und „Kanal löschen“ im Kanal-Dialog. Bearbeiten über den Stift
  oder einen Klick auf den Namen.
- **Leistung setzen** für alle gewählten Kanäle auf einmal (Schieberegler 100 mW–5 W oder Gerätestandard), neue Spalte
  „Leistung“ in der Kanaltabelle, im Kanal-Dialog alle 99 Stufen.
- Suche in Kontakten; Suche und „Alle sichtbaren“ beim Hinzufügen von Kanälen zu Zonen und Sprechgruppen zu
  RX-Gruppen.

### CPS: Sprechgruppen und DMR-IDs

- **Sprechgruppen-Liste** (*Kontakte › Sprechgruppen-Liste*): lädt `talkgroup_ids.json` aus dem Repository
  dhartmann1979/n8schicht (1455 Sprechgruppen), offline den mitgelieferten Stand. Ohne „N/A“-Einträge, kaputte Umlaute
  (doppelt kodiertes UTF-8) repariert, Namen auf 16 Zeichen für das Funkgerät. Knopf „Deutschland (262…)“.
- **DMR-ID-Datenbank** (*Codeplug › DMR-ID-Datenbank*, neu): IDs von FreeRadioID.net, entweder nur die dort
  registrierten oder alle rund 340 000 (mit RadioID.net), dann nach Ländern gefiltert (voreingestellt D-A-CH, rund
  25 000). Geschrieben im Format N (`open-firmware-cps.md` 7.5) in beide Bereiche des GD-88, Platz für rund 26 500
  Einträge mit 24 Zeichen. Vorschau, wie es im Gerät steht.
- Geprüft gegen den Firmware-Code: Der CPS-Simulator (`tests/host/cpsSim`) liest die geschriebene Datenbank zurück,
  auch Einträge im zweiten Bereich (`cps/test/cps_sim_test.dart`).

### Tests und Doku

- Host-Tests: `codeplugPower99Test` (Leistungsbyte, Leistungstaste), `gd88CalTest` (Zwischenstufen steigen und liegen
  zwischen ihren Messpunkten), `gd88PathsTest` (Stummschaltung beim Energiesparen).
- CPS-Tests: Leistungsbytes, Sprechgruppen-Liste, FreeRadioID-JSON und -CSV, Format N, Löschen und Leistung über den
  Simulator.
- Handbuch: Mehrfachauswahl, Leistung, Sprechgruppen, DMR-ID-Datenbank, Startbildschirm, zwei Zeilen Fehlerbehebung;
  neue Screenshots. Geräte-Referenz: *GD-88 power levels*. UI-Galerie neu erzeugt.

## v26.12b6 – 04.12.2026

Display-Variante von Hand wählen, ohne Rechner.

### Display-Notschalter

- **`*` beim Einschalten gedrückt halten** schaltet zur nächsten Display-Variante: 3 (320×240) → 0 → 2 → 1
  (Register-Panel) → 3. Nach etwa 2 Sekunden loslassen; jedes weitere Einschalten mit `*` geht eine weiter.
- **`#` beim Einschalten** stellt zurück auf automatische Erkennung.
- Die Wahl bleibt in den Einstellungen gespeichert (`panel_pick`, das frühere Reservebyte `reserved11[0]`, ältere
  Einstellungen lesen „automatisch“). Werkseinstellungen stellen wieder auf automatisch.
- *Werkzeuge › Diagnose* zeigt in der Zeile `lcd` die Quelle `user`, wenn von Hand gewählt.
- Die Firmware wartet nach der Wahl, bis die Taste losgelassen ist (höchstens 5 s), damit `*` nicht zusätzlich das
  Schnellmenü öffnet.
- Umsetzung: neue optionale Display-Funktion `hal_display_t.boot_pick`, aufgerufen nach dem Laden der Einstellungen
  und vor dem Start der Oberfläche; beim GD-88 in `display_gd88.c`, die Entscheidung in `panel_pick_gd88.c` mit
  Host-Test (Reihenfolge, `#` vor `*`, gespeicherte Wahl, ungültige Werte).

### Update-Modus-Bildschirm

- Der Bildschirm im Update-Modus (IAP_A/IAP_B) gehört dem Loader des Herstellers. Die N8-Firmware ändert ihn nicht und
  schreibt nie in seinen Bereich. Er liest den Display-Eintrag im Flash und sieht auf einem Gerät mit falschem Eintrag
  aus wie vorher. Flashen geht trotzdem, das CPS führt durch jeden Schritt. Handbuch und Fehlerbehebung sagen das jetzt.

### Doku

- Handbuch: *Display-Variante von Hand wählen*, zwei Zeilen in der Fehlerbehebung.
- Geräte-Referenz: der Notschalter im Abschnitt *GD-88 display*; `docs/spec/settings-store.md`: `panel_pick`.

## v26.12b5 – 04.12.2026

Das Hauptmenü als Icon-Menü wie beim Original.

### Icon-Menü

- Das Menü (linke Softtaste) ist jetzt ein **Raster aus Kacheln**: vier Spalten auf dem 320×240-Display, drei auf
  schmaleren ab 200 Pixel Breite. Jede Kachel zeigt das Symbol in doppelter Größe (32×32), die Nummer oben links und den
  Namen darunter, bei langen Namen auf zwei ausgewogenen Zeilen („GPS &“ / „Diagnose“). Die gewählte Kachel ist in
  N8-Blau hinterlegt, Symbol und Text darauf schwarz.
- Bedienung wie bisher: ▲/▼ geht von Kachel zu Kachel, 0–9 öffnet direkt, OK öffnet die gewählte Kachel. Alle
  Tastenfolgen bleiben gleich.
- Passt ein Name nicht ungekürzt in seine Kachel (z. B. Chinesisch mit 16-Pixel-Schrift) oder ist das Display zu klein,
  bleibt das Menü die Liste mit Symbolen.
- Die Symbole sind eigene N8-Zeichnungen, keine Grafiken des Herstellers.
- Bildschirm-Schalter `SF_GRID` (an im Menü, unter `CONFIG_N8_MENU`).

### Tests und Doku

- Ablauftests, Layout-Prüfung (9925 Bildschirme, keine gekürzten Texte) und UI-Galerie mit dem Raster.
- Handbuch *Das N8-Menü* und Screenshots auf das Icon-Menü umgestellt; `docs/ux/information-architecture.md` 4.1.

## v26.12b4 – 03.12.2026

Korrektur für das Display und ein Weg zurück zur Original-Firmware direkt im CPS.

> **Wichtig für Geräte mit dem 320×240-Panel (Kennung 0x1193):** Mit v26.12b1 bis b3 stand das Bild dort klein in der
> linken oberen Ecke, auf dem Kopf und mit invertierten Farben. Ab dieser Version ist es richtig.

### Display

- **Ursache:** Die Firmware nahm die Display-Variante aus dem Hersteller-Eintrag im Flash (0x031FD000). Auf dem
  gemeldeten Gerät steht dort „lcd0“, das Panel ist aber das volle 320×240-Panel. Variante 0 ist ein 220×176-Panel mit
  anderer Ausrichtung (MADCTL 0x48 statt 0xC8) und ohne Farbinvertierung. Daraus kamen alle vier Fehler: Bild nur
  220×176 groß, senkrecht gespiegelt, Farben invertiert (Navy wurde weiß, N8-Blau orange).
- **Behoben:** Die Kennung, die das Panel selbst meldet, hat jetzt Vorrang vor dem Eintrag. 0xC505 bekommt wie bisher
  die Register-Variante, **0x1193 die 320×240-Variante**, alle anderen weiter den Eintrag.
- *Werkzeuge › Diagnose* zeigt in der Zeile `lcd` die gewählte Variante, die Quelle (`read` = Kennung, `rec` =
  Eintrag, `dflt` = Standard) und die Kennung. Sieht das Bild auf einem anderen Gerät falsch aus, bitte diese Zeile
  fotografieren und melden.
- Die Auswahl liegt in `boards/gd88/panel_pick_gd88.c`, mit eigenem Host-Test (`gd88PanelTest`).

### CPS: Zurück zur Original-Firmware (voller Flash)

- Neuer Block unten auf der Seite *Firmware*: **Original A …** und **Original B …** wählen die Hersteller-Dateien,
  **Chip A zurücksetzen** und **Chip B zurücksetzen** schreiben sie.
- **Voller Flash:** Der ganze Anwendungsbereich (1 MB ab 0x0300C000, 512 Seiten) wird gelöscht und beschrieben, die
  Datei mit 0xFF aufgefüllt. Von N8 bleibt nichts stehen, auch nicht der Codec-Bereich. Loader, Kalibrierung und
  Display-Eintrag liegen außerhalb und bleiben unverändert, der Update-Modus bleibt also immer erreichbar.
- **Prüfungen:** Die bekannten Original-Dateien (A: EHRSAB.007, EOPSAB.013/.017/.018/.021; B: EHRNAB.005/.008/.010/.012)
  erkennt das CPS an der Prüfsumme und lässt keine auf den falschen Chip. Eine unbekannte Datei mit dem richtigen
  Anfang (`2C 11 01 C0`) nur nach Rückfrage, eine N8-Datei nie. Vor dem Schreiben fragt das CPS noch einmal nach.
- Nur mit dem Kabel, wie das Flashen der N8-Firmware.
- Neue Tests: nur rohe Hersteller-Images, nie eine N8-Datei; der volle Flash schreibt genau die 512 Seiten des
  Bereichs mit passender Prüfsumme.

### Doku

- Handbuch: Abschnitt *Zurück zur Original-Firmware* neu (Schritte im CPS, was „voller Flash“ bedeutet), neue Zeile in
  der Fehlerbehebung für das falsche Display-Bild.
- Geräte-Referenz (`docs/user/23-radios.md`): Abschnitt *GD-88 display*.

## v26.12b3 – 03.12.2026

Das Menü des Funkgeräts im N8-Design: Banner mit N8-Logo über jeder Seite, ein eigenes Iconset für Menü, Einstellungen,
Werkzeuge und Aktionen, und drei neue Einträge im Hauptmenü für GPS, dAPRS und das Sprechziel.

> **Vorschau.** Wie bisher: Original-Firmware und Codeplug vorher sichern. Codeplug und Einstellungen bleiben beim
> Update von v26.12b2 erhalten; das CPS ist unverändert.

### N8-Menü am Funkgerät

- **Bannerlogo:** Die Titelzeile jeder Seite ist ein Banner in tiefem N8-Blau mit dem Mondsichel-Logo „N8“ links,
  dem Titel und einer Linie in der Markierungsfarbe darunter. Gleiche Höhe wie die alte Titelzeile, also keine Zeile
  weniger in den Listen. Passt ein langer Titel nicht neben das Logo, nimmt er die ganze Zeile.
- **Iconset:** 38 Symbole (16×16 Pixel), gezeichnet in `tools/n8_menu_icons.py`:
  - Menü: Kontakte, Nachrichten, Zuletzt, Zonen, Kanäle, Werkzeuge, Einstellungen, GPS, dAPRS, Sprechziel
  - Einstellungen: Ton, Anzeige, Sprechen & Hören, Privatsphäre, Standort, Verbindungen, Energiesparen, Tasten,
    Tastensperre, Mein Funkgerät, Signaltöne, Erweitert
  - Werkzeuge: Suchlauf, Position, Hotspot, USB-Netzwerk, Gleichwellen-Relais, Roaming, Diagnose, APRS, Satellit,
    empfangene Zonen
  - Aktionen: Sprechen, Einzelruf, Nachricht, Funkcheck, Rufton, Position, als Kontakt speichern, Status ansagen, in
    Kanal speichern, als Standard, Kurzdaten abfragen
  - Symbole in N8-Blau, auf der Markierung in deren Textfarbe, gedimmte Einträge in Grau. Im Nachtmodus bleibt alles
    rot, auch das Logo.
  - Passt ein Text neben dem Symbol nicht ganz (schmale Displays), zeigt die Liste keine Symbole, damit nichts gekürzt
    wird.
- **Hauptmenü „Menü“** mit Titel und drei neuen Einträgen hinter den bisherigen (1–7 behalten ihre Nummern):
  - **8 GPS & Diagnose:** GPS-Status (Fix, Satelliten, Position, Höhe, Tempo, Locator), Himmel, Signal und Raster.
  - **9 dAPRS im Ruf:** öffnet *Einstellungen › Standort* auf „In DMR-Rufen senden“ (Position als GPS-Info in jedem
    DMR-Ruf); rechts steht An oder Aus.
  - **0 Ziel TG/PC:** die Sprechziel-Liste (Sprechgruppe, Einzelruf, Nummer eingeben, Kontakt wählen); nur auf
    DMR-Kanälen, sonst gedimmt mit Hinweis.
  - Hinweiszeile „0-9 öffnen“.
- Übersetzt in Deutsch, Spanisch, Französisch, Italienisch und Chinesisch.
- Schalter `CONFIG_N8_MENU` (an); ohne ihn baut die Firmware das alte Menü.

### Tests

- Neue Flow-Tests: Menü 8 öffnet GPS, 9 öffnet „In DMR-Rufen senden“, 0 öffnet die Sprechziel-Liste, 0 auf FM sagt
  „nur DMR“. Zwei bestehende Tests auf die neue letzte Menüzeile angepasst.
- Layout-Prüfung über alle Displayklassen: 9925 Bildschirme, keine gekürzten Texte.
- UI-Galerie (`docs/ux/screens`) neu gerendert.

### Doku

- Handbuch: neue Abschnitte *Das N8-Menü* (Bedienung, Menübaum) und *GPS, dAPRS und Sprechziel am Gerät*.
- Neue Screenshots auf Deutsch: Menü (oben und unten), Einstellungen, Werkzeuge, GPS-Status, GPS-Himmel, dAPRS,
  Ziel TG/PC, Aktionen, Anzeige; aktualisiert: Kanäle, Kontakte, Zonen, Sprache.
- README: N8-Menü in der Funktionsliste, drei neue Bilder.
- `docs/ux/information-architecture.md` 4.1: das N8-Menü.

## v26.12b2 – 03.12.2026

Zweite Vorschau: Programmieren per Bluetooth mit dem TIDRADIO TD-BL-1, GPS und APRS im CPS (Position im DMR-Ruf,
APRS-Konfigurationen) und schnelle Sprechgruppen und Einzelrufe für BrandMeister Deutschland.

> **Vorschau.** Wie v26.12b1: Original-Firmware und Codeplug vorher sichern. Firmware-Dateien von v26.12b1 und
> v26.12b2 vertragen sich mit beiden CPS-Versionen; für Bluetooth braucht das Funkgerät die Firmware v26.12b2.

### Bluetooth: TIDRADIO TD-BL-1

- **Neu im CPS:** Block *Bluetooth (TIDRADIO TD-BL-1)* unter *Gerät › Verbindung*. Suchen, Adapter wählen (Programmier-
  adapter stehen oben), Verbindung prüfen. Lesen & Schreiben funktionieren danach wie mit dem Kabel.
- **Adapter-Einrichtung automatisch:** Das CPS fragt über den AT-Kanal des Adapters (FF22/FF21) die Baudrate ab, stellt
  sie bei Bedarf von 9600 auf 115200 (`AT+BAUD=7`, `AT+RST`), wartet den Neustart ab und verbindet sich neu. Die
  Einstellung bleibt im Adapter gespeichert.
- **Optimiert für die Funkstrecke:**
  - Jede Anfrage geht in einem Zug raus, alle Stücke direkt hintereinander, ohne Bestätigung, wo der Adapter das kann.
  - Stückgröße 20, 64, 128 oder 180 Byte (begrenzt durch die ausgehandelte MTU), wird in der Datenbank gemerkt.
  - Lesen mit anpassender Blockgröße: wächst nach sechs fehlerfreien Blöcken bis 2 KB, halbiert sich bei Fehlern bis
    64 Byte.
  - Schreiben nur der geänderten 4-KB-Sektoren. Vorher liest das CPS die Gerätekennung (Rufzeichen, DMR-ID) zurück;
    passt sie nicht zum gelesenen Codeplug, schreibt es alles. Der Abschluss meldet „Nur geänderte Teile geschrieben
    (x von y Sektoren)“.
  - Doppelt gelieferte Meldungen (BlueZ unter Linux) werden am AT-Kanal erkannt und danach verworfen.
  - Längere Wartezeiten für Antworten (8 statt 4 Sekunden) und Steuerbefehle.
  - Andere „seriell über BLE“-Adapter (HM-10/CC254x, Nordic UART, Microchip) werden an ihren Diensten erkannt.
- **Geschwindigkeit messen:** liest 8 KB und zeigt Durchsatz, Wiederholungen, erreichte Blockgröße und die Zeit für
  einen ganzen Codeplug.
- **Firmware flashen bleibt beim Kabel.** Der Update-Modus des Herstellers verträgt die Pausen einer Funkverbindung
  nicht; ein abgebrochener Vorgang ließe einen Chip leer zurück. Das CPS erklärt das, wenn ein Bluetooth-Adapter
  gewählt ist.
- **Firmware:** `CPS_STALL_MS` von 50 auf 600 ms. So lange wartet das CPS-Protokoll der Firmware auf den Rest einer
  Anfrage, die der Adapter in Stücke geteilt hat.
- **macOS:** Bluetooth-Berechtigung (`com.apple.security.device.bluetooth`) und Hinweistext für die Abfrage.
- Kopfzeile zeigt den Anschluss mit Kabel- oder Bluetooth-Symbol und dem Namen des Adapters.

### GPS, APRS und Position im DMR-Ruf

- **Neue CPS-Seite** *Codeplug › GPS & APRS*:
  - **Position in DMR-Rufen (in-band):** „Alle DMR-Kanäle einschalten“ setzt die Position für den Zeitschlitz jedes
    DMR-Kanals; „Alle ausschalten“ nimmt sie wieder weg. Die Position geht als GPS-Info im Sprachruf mit, ohne eigenes
    Datenpaket.
  - **APRS-Konfigurationen:** bis zu 8 (EEPROM 0x1588), mit Name, SSID, Symbol (Auto, Fußgänger, Lkw, Motorrad,
    Fahrrad, Haus, Station, Relais, Wohnmobil, Boot, Flugzeug, Notfall), Kommentar (23 Zeichen), Pfad 1 und 2,
    APRS-Frequenz, Positions-Unschärfe (bis ~110 km), 300 Baud, QSY-Info, Bake ohne Ton. Ältere Datensätze (Kennung
    0x4152) werden gelesen und im aktuellen Format (0x4153) geschrieben.
  - Übersicht, was am Funkgerät unter *Einstellungen › Standort* eingestellt wird.
- **Kanal-Dialog:** Schalter **TS 1** und **TS 2** für „Eigene Position in DMR-Rufen senden“ (Talker-Alias-Feld,
  APRS-Bit; die Text-Bits bleiben erhalten) und Auswahl der APRS-Konfiguration (Byte 0x2D).
- **Kanalliste:** neue Spalte *Position* (TS1, TS2, APRS-Konfiguration).
- **Firmware-Grundwerte für Deutschland** (`CONFIG_N8_APRS_DEFAULTS`): APRS über DMR an BrandMeister 262999, Region
  Europa, Senden über FM und DMR. Upstream-Grundwerte: 310999, Nordamerika, nur FM.

### Sprechgruppe und Einzelruf (TG/PC)

- **Kontakt-Dialog:** Sprechgruppe, Einzelruf oder Alle-Ruf mit einem Klick (Umschalter mit Symbolen).
- **BrandMeister DE:** legt die üblichen Ziele an – Lokal 9, Weltweit 91, Europa 92, D-A-CH 920, Deutschland 262, die
  Regionen 2621 bis 2629, Echotest 262997 und Trennen 4000 (Einzelruf). Vorhandene werden nicht doppelt angelegt.
- **TX-Kontakt im Kanal:** die Auswahl zeigt „Name · TG 262“ bzw. „Name · PC 262997“.
- Hinweis auf der Kontaktseite, was TG und PC bedeuten.

### Tests

- `cps/test/ble_test.dart`: ein nachgebauter TD-BL-1 (ab Werk 9600 Baud, AT-Kanal, 20-Byte-Stücke, doppelte
  Meldungen, Funklücken bis 300 ms) vor dem CPS-Code der Firmware (`tests/host/cpsSim`): Baudrate umstellen, lesen,
  ändern, nur geänderte Sektoren schreiben, unabhängig zurücklesen.
- `cps/test/aprs_test.dart`: Byte-Layout von Kanal (0x2D, 0x30) und APRS-Datensatz nach Spezifikation, alte Kennung
  0x4152, und was die Firmware aus den geschriebenen Bytes liest (Position TS2, APRS-Datensatz, TG 262, PC 262997).
- `tests/host/cpsSim --detail` gibt jetzt auch die APRS-Datensätze aus, so wie die Firmware sie liest.

### Doku

- Handbuch: neue Abschnitte *Bluetooth: TIDRADIO TD-BL-1* und *GPS, APRS und TG/PC*, neue Zeilen in der
  Fehlerbehebung; die folgenden Abschnitte rücken um zwei weiter.
- README: Bluetooth, GPS & APRS und TG/PC in der Funktionsliste.
- Neue Screenshots: Verbindung mit Bluetooth-Block, GPS & APRS, APRS-Konfiguration, Kontakte mit BrandMeister DE;
  aktualisiert: Kanäle, Kanal-Dialog, Kontakte, Lesen, Schreiben.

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
