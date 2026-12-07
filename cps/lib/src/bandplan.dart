// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht

/// Bandpläne, Kanalvorlagen und Relaislisten, aus denen das CPS Kanäle erzeugt.
///
/// - Bandplan: die Nutzung von 2 m und 70 cm nach dem IARU-Region-1-Bandplan, dazu PMR446 und Freenet. Zum Nachschlagen
///   und als Quelle der Vorlagen (Simplex- und Anrufkanäle, Relais-Raster).
/// - Relais: DMR-Relais von RadioID.net (rptrs.json, weltweit), die N8schicht-Liste (repeaters.json im selben Format)
///   und eigene Dateien: CHIRP-CSV (FM) oder JSON mit einer Liste „relais“ (repeatermap.de-Export).
///
/// Wer kein Amateurfunkzeugnis hat, legt alles als „nur hören“ an: Die Kanäle bekommen „Nur RX“. Empfang ist auf allen
/// Bändern erlaubt und von der Freifunk-Sperre der Firmware nicht berührt.
library;

import 'dart:convert';

import 'codeplug.dart';
import 'dmrdata.dart';

const radioIdRepeatersUrl = 'https://radioid.net/static/rptrs.json';
const n8RepeatersUrl = 'https://raw.githubusercontent.com/dhartmann1979/n8schicht/main/repeaters.json';

/// repeatermap.de: Relais im Umkreis eines Locators, ohne Zugangs-Token (die Suchseite, eine HTML-Tabelle)
String repeatermapSearchUrl(String locator) =>
    'https://repeatermap.de/search.php?q=${Uri.encodeQueryComponent(locator.trim().toUpperCase())}';

/// Ob ein Locator (4 oder 6 Stellen, Maidenhead) gültig aussieht
bool validLocator(String s) => RegExp(r'^[A-Ra-r]{2}[0-9]{2}([A-Xa-x]{2})?$').hasMatch(s.trim());

/// Mittelpunkt eines Maidenhead-Locators (4 oder 6 Stellen), null bei einem ungültigen
({double lat, double lon})? locatorToLatLon(String loc) {
  final l = loc.trim().toUpperCase();
  if (!validLocator(l)) return null;
  var lon = (l.codeUnitAt(0) - 65) * 20.0 - 180 + (l.codeUnitAt(2) - 48) * 2.0;
  var lat = (l.codeUnitAt(1) - 65) * 10.0 - 90 + (l.codeUnitAt(3) - 48) * 1.0;
  if (l.length == 6) {
    lon += (l.codeUnitAt(4) - 65) * (2 / 24) + 1 / 24;
    lat += (l.codeUnitAt(5) - 65) * (1 / 24) + 0.5 / 24;
  } else {
    lon += 1;
    lat += 0.5;
  }
  return (lat: lat, lon: lon);
}

/// Die Radien der Umkreissuche von repeatermap.de (km)
const List<int> repeatermapRadii = [25, 50, 100, 150];

/// Kleinster angebotener Radius, der [km] abdeckt (höchstens 150 km)
int repeatermapRadius(num km) => repeatermapRadii.firstWhere((r) => r >= km, orElse: () => repeatermapRadii.last);

/// Umkreissuche von repeatermap.de (aroundme.php), ohne Zugangsschlüssel: Relais um eine Position, nach Entfernung
/// sortiert, mit Bemerkungen. [modes] und [bands] wie auf der Seite; das GD-88 kann FM und DMR auf 2 m und 70 cm
String repeatermapAroundUrl(double lat, double lon,
    {num radiusKm = 50, Iterable<String> modes = const ['FM', 'DMR'], Iterable<String> bands = const ['2m', '70cm']}) {
  final q = [
    'step=2',
    'lat=${lat.toStringAsFixed(6)}',
    'lon=${lon.toStringAsFixed(6)}',
    'radius_km=${repeatermapRadius(radiusKm)}',
    for (final m in modes) 'modes%5B%5D=${Uri.encodeQueryComponent(m)}',
    for (final b in bands) 'bands%5B%5D=${Uri.encodeQueryComponent(b)}',
  ];
  return 'https://repeatermap.de/aroundme.php?${q.join('&')}';
}

/// Die 50 üblichen CTCSS-Töne (Hz)
const List<double> ctcssTones = [
  67.0, 69.3, 71.9, 74.4, 77.0, 79.7, 82.5, 85.4, 88.5, 91.5, 94.8, 97.4, 100.0, 103.5, 107.2, 110.9, 114.8, 118.8,
  123.0, 127.3, 131.8, 136.5, 141.3, 146.2, 150.0, 151.4, 156.7, 159.8, 162.2, 165.5, 167.9, 171.3, 173.8, 177.3,
  179.9, 183.5, 186.2, 189.9, 192.8, 196.6, 199.5, 203.5, 206.5, 210.7, 218.1, 225.7, 229.1, 233.6, 241.8, 250.3,
  254.1,
];

/// CTCSS-Ton aus einer Bemerkung („CTCSS 88,5 Hz“, „Subton 67Hz“, „123 Hz“) als „88.5“, leer ohne. Der Rufton
/// 1750 Hz zählt nicht
String ctcssFromText(String t) {
  final candidates = [
    ...RegExp(r'(?<![\d.,])(\d{2,3}(?:[.,]\d)?)\s*Hz', caseSensitive: false).allMatches(t),
    ...RegExp(r'(?:ctcss|subton|pl-?ton)\D{0,12}?(?<![\d.,])(\d{2,3}(?:[.,]\d)?)(?![\d])', caseSensitive: false)
        .allMatches(t),
  ];
  for (final m in candidates) {
    final v = double.tryParse(m.group(1)!.replaceAll(',', '.'));
    if (v == null) continue;
    for (final tone in ctcssTones) {
      if ((tone - v).abs() < 0.05) return tone.toStringAsFixed(1);
    }
  }
  return '';
}

/// DMR-Color-Code aus einer Bemerkung („CC1“, „Color Code 3“, „Farbcode: 7“), null ohne
int? colorCodeFromText(String t) {
  final m = RegExp(r'(?:\bCC|colou?r\s*code|farbcode)\s*:?\s*(\d{1,2})\b', caseSensitive: false).firstMatch(t);
  final v = m == null ? null : int.tryParse(m.group(1)!);
  return v != null && v <= 15 ? v : null;
}

/// Ein Abschnitt eines Bandplans
class BandSegment {
  final String band; // „2 m“, „70 cm“, „PMR446“, „Freenet“
  final int loHz, hiHz;
  final String use; // wofür
  final String mode; // „FM“, „DMR“, „alle“, „CW/SSB“ …
  final bool tx; // mit dem GD-88 sinnvoll nutzbar (FM oder DMR)
  const BandSegment(this.band, this.loHz, this.hiHz, this.use, this.mode, {this.tx = true});
}

/// Bandplan 2 m und 70 cm (IARU Region 1, Stand der Nutzung in DL), PMR446 und Freenet. Nur die Abschnitte, die für
/// ein FM-/DMR-Handfunkgerät eine Rolle spielen, und was darum liegt.
const bandPlan = <BandSegment>[
  BandSegment('2 m', 144000000, 144400000, 'CW, SSB, Baken, EME: nicht für FM', 'CW/SSB', tx: false),
  BandSegment('2 m', 144794000, 144806000, 'APRS 144,800 MHz', 'FM-Daten'),
  BandSegment('2 m', 144975000, 145194000, 'Relais-Eingaben (Ablage −600 kHz)', 'FM/DV', tx: false),
  BandSegment('2 m', 145206000, 145594000, 'Simplex, 12,5-kHz-Raster; Anruf 145,500; DV-Anruf 145,375', 'FM/DV'),
  BandSegment('2 m', 145594000, 145793500, 'Relais-Ausgaben 145,600–145,7875 (Ablage −600 kHz)', 'FM/DV'),
  BandSegment('2 m', 145794000, 146000000, 'Satelliten, ISS 145,800: nur hören', 'alle', tx: false),
  BandSegment('70 cm', 430000000, 431975000, 'Relais-Eingaben, Digital, Links', 'alle', tx: false),
  BandSegment('70 cm', 432000000, 432500000, 'CW, SSB, Baken: nicht für FM', 'CW/SSB', tx: false),
  BandSegment('70 cm', 433000000, 433375000, 'Relais-Eingaben und Simplex international', 'FM'),
  BandSegment('70 cm', 433400000, 433587500, 'Simplex, Anruf 433,500; DV-Anruf 433,450', 'FM/DV'),
  BandSegment('70 cm', 433600000, 434000000, 'Digital, DMR-Simplex 433,6125–433,6875', 'DV/Daten'),
  BandSegment('70 cm', 435000000, 438000000, 'Satelliten: nur hören', 'alle', tx: false),
  BandSegment('70 cm', 438650000, 439425000, 'Relais-Ausgaben (Ablage −7,6 MHz)', 'FM/DV'),
  BandSegment('70 cm', 439800000, 439975000, 'Relais-Ausgaben digital (Ablage −9,4 MHz)', 'DV'),
  BandSegment('PMR446', 446000000, 446200000, '16 Kanäle, 12,5 kHz, 500 mW, anmeldefrei', 'FM/DMR'),
  BandSegment('Freenet', 149018750, 149118750, '6 Kanäle, 12,5 kHz, 1 W, anmeldefrei', 'FM'),
];

/// Ein Kanal, wie Vorlage oder Relaisliste ihn liefern
class PlanChannel {
  final String name;
  final int rxHz, txHz; // txHz == 0: nur hören
  final bool dmr;
  final int colorCode, timeslot;
  final String tone; // CTCSS zum Senden, '' keiner
  final int talkgroup; // DMR: 0 keine
  final String talkgroupName;
  final bool amateur; // Amateurfunk: ohne Zeugnis nur hören
  const PlanChannel(this.name, this.rxHz, this.txHz, {this.dmr = false, this.colorCode = 1, this.timeslot = 1,
      this.tone = '', this.talkgroup = 0, this.talkgroupName = '', this.amateur = true});
}

/// Eine Vorlage: ein Name und ihre Kanäle
class PlanTemplate {
  final String id, title, note;
  final List<PlanChannel> channels;
  const PlanTemplate(this.id, this.title, this.note, this.channels);
}

String _mhz3(int hz) {
  final s = (hz / 1e6).toStringAsFixed(4);
  return s.endsWith('0') ? s.substring(0, s.length - 1) : s;
}

List<PlanChannel> _raster(String prefix, int from, int to, int step, {int shift = 0, bool dmr = false, int? call}) => [
  for (var hz = from; hz <= to; hz += step)
    PlanChannel('${hz == call ? 'Anruf' : prefix} ${_mhz3(hz)}', hz, hz + shift, dmr: dmr),
];

/// Die Kanalvorlagen aus dem Bandplan
List<PlanTemplate> planTemplates() => [
  PlanTemplate('2m-simplex', '2 m FM-Simplex', '145,2125–145,5875 MHz im 12,5-kHz-Raster, Anruf 145,500',
      _raster('2m', 145212500, 145587500, 12500, call: 145500000)),
  PlanTemplate('70cm-simplex', '70 cm FM-Simplex', '433,400–433,5875 MHz im 12,5-kHz-Raster, Anruf 433,500',
      _raster('70cm', 433400000, 433587500, 12500, call: 433500000)),
  PlanTemplate('dmr-simplex', 'DMR-Simplex', 'DV-Anruf 145,375 und 433,450, DMR-Simplex 433,6125–433,6875 (TG 99, CC 1, TS 1)', [
    const PlanChannel('DV 145.375', 145375000, 145375000, dmr: true, talkgroup: 99, talkgroupName: 'Simplex'),
    const PlanChannel('DV 433.450', 433450000, 433450000, dmr: true, talkgroup: 99, talkgroupName: 'Simplex'),
    for (var hz = 433612500; hz <= 433687500; hz += 12500)
      PlanChannel('DMR ${_mhz3(hz)}', hz, hz, dmr: true, talkgroup: 99, talkgroupName: 'Simplex'),
  ]),
  PlanTemplate('2m-relais', '2 m Relais-Raster', '145,600–145,7875 MHz, Ablage −600 kHz. Zum Suchen und Hören; echte Relais stehen in der Relaisliste',
      _raster('R2m', 145600000, 145787500, 12500, shift: -600000)),
  PlanTemplate('70cm-relais', '70 cm Relais-Raster', '438,650–439,425 MHz im 25-kHz-Raster, Ablage −7,6 MHz',
      _raster('R70', 438650000, 439425000, 25000, shift: -7600000)),
  const PlanTemplate('hoeren', 'Nur hören: APRS und ISS', '144,800 APRS und 145,800 ISS-Downlink, beide ohne Senden', [
    PlanChannel('APRS 144.800', 144800000, 0),
    PlanChannel('ISS 145.800', 145800000, 0),
  ]),
];

/// Ein Relais aus einer Liste
class Repeater {
  final String call, city, state, country, network;
  final int rxHz, txHz; // aus Sicht des Handfunkgeräts: rx = Ausgabe des Relais
  final bool dmr;
  final int colorCode;
  final String tone; // FM: CTCSS
  final List<({int tg, int ts, String name})> talkgroups;
  final String locator; // repeatermap.de
  final double? distanceKm; // repeatermap.de-Umkreissuche: Entfernung zum gesuchten Locator
  const Repeater({required this.call, required this.rxHz, required this.txHz, this.city = '', this.state = '',
      this.country = '', this.network = '', this.dmr = false, this.colorCode = 1, this.tone = '',
      this.talkgroups = const [], this.locator = '', this.distanceKm});

  String get band => rxHz < 300000000 ? '2 m' : '70 cm';

  /// Kanäle für den Codeplug. DMR: je Zeitschlitz einer, mit der ersten Sprechgruppe des Schlitzes als Ziel
  List<PlanChannel> channels() {
    final c = toRadioAscii(call);
    if (!dmr) return [PlanChannel(_fit('$c ${toRadioAscii(city)}'), rxHz, txHz, tone: tone)];
    return [
      for (final ts in [1, 2])
        () {
          final tg = talkgroups.where((t) => t.ts == ts).firstOrNull;
          return PlanChannel(_fit('$c TS$ts'), rxHz, txHz, dmr: true, colorCode: colorCode, timeslot: ts,
              talkgroup: tg?.tg ?? (ts == 1 ? 0 : 9), talkgroupName: tg?.name ?? (ts == 1 ? '' : 'Lokal'));
        }(),
    ];
  }
}

String _fit(String s) => (s.length > 16 ? s.substring(0, 16) : s).trim();

int _hz(Object? v) => ((double.tryParse('$v'.trim().replaceAll(',', '.')) ?? 0) * 1e6).round();

/// RadioID.net rptrs.json und die N8schicht-Liste: {"rptrs": [{callsign, city, state, country, frequency, offset,
/// color_code, ipsc_network, talkgroups: [{talkgroup, timeslot, description}]}]}
List<Repeater> parseRptrs(String json) {
  final d = jsonDecode(json);
  final list = d is Map ? (d['rptrs'] ?? d['results'] ?? const []) as List : d as List;
  final out = <Repeater>[];
  for (final e in list) {
    if (e is! Map) continue;
    final rx = _hz(e['frequency']);
    if (rx <= 0) continue;
    final off = _hz(e['offset']);
    final tgs = <({int tg, int ts, String name})>[];
    final t = e['talkgroups'];
    if (t is List) {
      for (final x in t) {
        if (x is! Map) continue;
        final tg = int.tryParse('${x['talkgroup']}') ?? 0, ts = int.tryParse('${x['timeslot']}') ?? 0;
        if (tg > 0 && (ts == 1 || ts == 2)) tgs.add((tg: tg, ts: ts, name: fixMojibake('${x['description'] ?? ''}'.trim())));
      }
    }
    out.add(Repeater(
      call: '${e['callsign'] ?? ''}'.trim(),
      city: fixMojibake('${e['city'] ?? ''}'.trim()),
      state: fixMojibake('${e['state'] ?? ''}'.trim()),
      country: '${e['country'] ?? ''}'.trim(),
      network: '${e['ipsc_network'] ?? ''}'.trim(),
      rxHz: rx,
      txHz: rx + off,
      dmr: true,
      colorCode: (int.tryParse('${e['color_code']}') ?? 1).clamp(0, 15),
      talkgroups: tgs,
    ));
  }
  return out;
}

/// JSON mit einer Liste „relais“ (repeatermap.de): call, qth, tx (Ausgabe des Relais), rx (Eingabe), mode, ctcss
List<Repeater> parseRelaisJson(String json) {
  final d = jsonDecode(json);
  final list = d is Map ? (d['relais'] ?? d['repeaters'] ?? const []) as List : d as List;
  final out = <Repeater>[];
  for (final e in list) {
    if (e is! Map) continue;
    // In dieser Liste ist „tx“ die Sendefrequenz des Relais, also unsere Empfangsfrequenz
    final rx = _hz(e['tx']), tx = _hz(e['rx']);
    if (rx <= 0) continue;
    final mode = '${e['mode'] ?? 'FM'}'.toUpperCase();
    if (mode != 'FM' && mode != 'DMR') continue;
    final ct = '${e['ctcss'] ?? ''}'.trim();
    out.add(Repeater(
      call: '${e['call'] ?? ''}'.trim(),
      city: fixMojibake('${e['qth'] ?? e['city'] ?? ''}'.trim()),
      country: '${e['country'] ?? ''}'.trim(),
      rxHz: rx,
      txHz: tx > 0 ? tx : rx,
      dmr: mode == 'DMR',
      colorCode: (int.tryParse('${e['cc'] ?? e['color_code'] ?? 1}') ?? 1).clamp(0, 15),
      tone: (double.tryParse(ct) ?? 0) > 0 ? ct : '',
    ));
  }
  return out;
}

/// CHIRP-CSV (FM): Location,Name,Frequency,Duplex,Offset,Tone,rToneFreq,cToneFreq,…,Mode,…,Comment
List<Repeater> parseChirpCsv(String csv) {
  final lines = const LineSplitter().convert(csv).where((l) => l.trim().isNotEmpty).toList();
  if (lines.isEmpty) return [];
  final head = lines.first.split(',').map((s) => s.trim().toLowerCase()).toList();
  int col(String n) => head.indexOf(n);
  final iName = col('name'), iFreq = col('frequency'), iDup = col('duplex'), iOff = col('offset'), iTone = col('tone'),
      iR = col('rtonefreq'), iMode = col('mode'), iCom = col('comment');
  if (iName < 0 || iFreq < 0) return [];
  final out = <Repeater>[];
  for (final l in lines.skip(1)) {
    final f = l.split(',');
    String at(int i) => i >= 0 && i < f.length ? f[i].trim() : '';
    final rx = _hz(at(iFreq));
    if (rx <= 0) continue;
    final mode = at(iMode).toUpperCase();
    if (mode.isNotEmpty && mode != 'FM' && mode != 'NFM') continue;
    final off = _hz(at(iOff));
    final dup = at(iDup);
    final tx = dup == '-' ? rx - off : dup == '+' ? rx + off : dup.toLowerCase() == 'off' ? 0 : rx;
    final tone = at(iTone).toLowerCase();
    out.add(Repeater(
      call: at(iName),
      city: at(iCom),
      rxHz: rx,
      txHz: tx,
      tone: (tone == 'tone' || tone == 'tsql') ? at(iR) : '',
    ));
  }
  return out;
}

String _cellText(String html) => html
    .replaceAll(RegExp(r'<[^>]*>'), '')
    .replaceAll('&amp;', '&')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#039;', "'")
    .replaceAll('&nbsp;', ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Die Tabellen von repeatermap.de: Suche (search.php) und Umkreissuche (aroundme.php). Die Spalten werden über die
/// Kopfzeile gefunden: Rufzeichen, RX (Eingabe des Relais), TX (Ausgabe des Relais), Mode, QTH, Locator, Bemerkungen,
/// Entfernung. Nur FM und DMR, die anderen Betriebsarten kann das GD-88 nicht. CTCSS und Color Code stehen nur in den
/// Bemerkungen der Umkreissuche; fehlen sie, gilt kein Ton und CC 1 (im Kanal zu prüfen)
List<Repeater> parseRepeatermapTable(String html) {
  final head = [
    for (final m in RegExp(r'<th[^>]*>(.*?)</th>', dotAll: true).allMatches(html)) _cellText(m.group(1)!).toLowerCase()
  ];
  int col(String start, int fallback) => head.isEmpty ? fallback : head.indexWhere((h) => h.startsWith(start));
  final iCall = col('rufzeichen', 0), iRx = col('rx', 1), iTx = col('tx', 2), iMode = col('mode', 3);
  final iQth = col('qth', 4), iLoc = col('locator', 5), iKm = col('entfernung', 6), iRem = col('bemerk', -1);
  String at(List<String> c, int i) => i >= 0 && i < c.length ? c[i] : '';
  final out = <Repeater>[];
  final body = RegExp(r'<tbody>(.*?)</tbody>', dotAll: true).firstMatch(html)?.group(1) ?? html;
  for (final row in RegExp(r'<tr[^>]*>(.*?)</tr>', dotAll: true).allMatches(body)) {
    final cells = [for (final c in RegExp(r'<td[^>]*>(.*?)</td>', dotAll: true).allMatches(row.group(1)!)) _cellText(c.group(1)!)];
    if (cells.length < 4) continue;
    final input = _hz(at(cells, iRx)), output = _hz(at(cells, iTx));
    final mode = at(cells, iMode).toUpperCase();
    if (output <= 0 || (mode != 'FM' && mode != 'DMR')) continue;
    // Nur was das Funkgerät empfangen kann (136–174 und 400–480 MHz): die Suche nennt auch 23 cm, 6 m und 10 m
    if (!((output >= 136000000 && output <= 174000000) || (output >= 400000000 && output <= 480000000))) continue;
    final remark = at(cells, iRem);
    out.add(Repeater(
      call: at(cells, iCall),
      city: at(cells, iQth),
      locator: at(cells, iLoc).toUpperCase(),
      distanceKm: double.tryParse(at(cells, iKm).replaceAll(',', '.')),
      rxHz: output,
      txHz: input > 0 ? input : output,
      dmr: mode == 'DMR',
      tone: mode == 'FM' ? ctcssFromText(remark) : '',
      colorCode: mode == 'DMR' ? (colorCodeFromText(remark) ?? 1) : 1,
      network: remark,
    ));
  }
  return out;
}

/// Die Suchseite (search.php): derselbe Parser wie [parseRepeatermapTable]
List<Repeater> parseRepeatermapSearch(String html) => parseRepeatermapTable(html);

/// Eine Relaisdatei nach ihrem Inhalt lesen
List<Repeater> parseRepeaterFile(String text) {
  final t = text.trimLeft();
  if (t.startsWith('<')) return parseRepeatermapTable(t);
  if (t.startsWith('{') || t.startsWith('[')) {
    final r = parseRptrs(t);
    return r.isNotEmpty ? r : parseRelaisJson(t);
  }
  return parseChirpCsv(text);
}

/// Kanäle in den Codeplug schreiben. [listenOnly]: Amateurfunk-Kanäle als „Nur RX“. Sprechgruppen werden als Kontakte
/// angelegt oder wiederverwendet. Vorhandene Kanäle (gleicher Name) bleiben. Gibt die neuen Kanalnummern zurück.
List<int> addPlanChannels(Codeplug cp, Iterable<PlanChannel> list, {required bool listenOnly, String? zone}) {
  final added = <int>[];
  for (final p in list) {
    var name = p.name;
    final same = cp.channels.where((c) => c.name == name).firstOrNull;
    if (same != null) {
      // Derselbe Kanal ist schon da: bleibt. Ein anderer mit demselben Namen (ein Rufzeichen mit mehreren Relais am
      // selben Ort) bekommt die Frequenz in den Namen, statt stillschweigend wegzufallen
      if (same.rxHz == p.rxHz && same.dmr == p.dmr && (!p.dmr || same.timeslot == p.timeslot)) continue;
      final call = name.split(' ').first;
      final mhz = (p.rxHz / 1e6).toStringAsFixed(4).replaceFirst(RegExp(r'0+$'), '');
      name = _fit(p.dmr ? '$call ${(p.rxHz / 1e6).toStringAsFixed(2)} T${p.timeslot}' : '$call $mhz');
      if (cp.channels.any((c) => c.name == name)) continue;
    }
    final n = cp.freeChannelNumber();
    if (n < 0) break;
    final rxOnly = p.txHz == 0 || (listenOnly && p.amateur);
    var contact = 0;
    if (p.dmr && p.talkgroup > 0) {
      final have = cp.contacts.where((k) => k.callType == 0 && k.id == p.talkgroup).firstOrNull;
      if (have != null) {
        contact = have.number;
      } else {
        final kn = cp.freeContactNumber();
        if (kn > 0) {
          final nm = toRadioAscii(p.talkgroupName.isEmpty ? 'TG ${p.talkgroup}' : p.talkgroupName);
          cp.contacts.add(Contact.blank(kn)
            ..name = _fit(nm)
            ..id = p.talkgroup
            ..callType = 0);
          contact = kn;
        }
      }
    }
    cp.channels.add(Channel.blank(n)
      ..name = name
      ..rxHz = p.rxHz
      ..txHz = rxOnly ? p.rxHz : p.txHz
      ..rxOnly = rxOnly
      ..dmr = p.dmr
      ..colorCode = p.colorCode
      ..timeslot = p.timeslot
      ..txTone = p.dmr ? '' : p.tone
      ..txContact = contact);
    added.add(n);
  }
  cp.channels.sort((a, b) => a.number.compareTo(b.number));
  cp.contacts.sort((a, b) => a.number.compareTo(b.number));
  if (zone != null && zone.isNotEmpty && added.isNotEmpty) {
    // In eine vorhandene Zone dieses Namens, sonst eine neue; was nicht passt, in „Name 2“, „Name 3“
    var rest = added.toList(), k = 1;
    while (rest.isNotEmpty) {
      final name = _fit(k == 1 ? zone : '$zone $k');
      var z = cp.zones.where((x) => x.name == name).firstOrNull;
      if (z == null) {
        final slot = cp.freeZoneSlot();
        if (slot < 0) break;
        z = Zone(slot, name, []);
        cp.zones.add(z);
      }
      final room = zoneSize - z.channels.length;
      z.channels.addAll(rest.take(room));
      rest = rest.skip(room < 0 ? 0 : room).toList();
      k++;
      if (k > maxZones) break;
    }
  }
  return added;
}
