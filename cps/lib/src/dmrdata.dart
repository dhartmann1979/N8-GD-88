// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht

/// Sprechgruppen-Liste der N8schicht und DMR-ID-Datenbank von FreeRadioID.net.
///
/// Quellen (beide im CPS als Stand bei Auslieferung enthalten, online aktualisierbar):
/// - https://github.com/dhartmann1979/n8schicht/blob/main/talkgroup_ids.json: {"results": [{"TG-id", "callsign", "id"}]}
/// - https://freeradioid.net/api-index.html: local_subscriber_ids.json (nur FreeRadioID.net) und
///   subscriber_ids.json (alle, mit RadioID.net): {"count", "results": [{"id", "callsign", "fname", "city", "country"}]}
library;

import 'dart:convert';
import 'dart:typed_data';

const talkgroupsUrl = 'https://raw.githubusercontent.com/dhartmann1979/n8schicht/main/talkgroup_ids.json';
const freeRadioIdLocalUrl = 'https://freeradioid.net/api/local_subscriber_ids.json';
const freeRadioIdAllUrl = 'https://freeradioid.net/api/subscriber_ids.json';

// Windows-1252 0x80-0x9F: die Zeichen, die dort statt der Steuerzeichen stehen
const _cp1252 = {0x20AC: 0x80, 0x201A: 0x82, 0x0192: 0x83, 0x201E: 0x84, 0x2026: 0x85, 0x2020: 0x86, 0x2021: 0x87,
  0x02C6: 0x88, 0x2030: 0x89, 0x0160: 0x8A, 0x2039: 0x8B, 0x0152: 0x8C, 0x017D: 0x8E, 0x2018: 0x91, 0x2019: 0x92,
  0x201C: 0x93, 0x201D: 0x94, 0x2022: 0x95, 0x2013: 0x96, 0x2014: 0x97, 0x02DC: 0x98, 0x2122: 0x99, 0x0161: 0x9A,
  0x203A: 0x9B, 0x0153: 0x9C, 0x017E: 0x9E, 0x0178: 0x9F};

/// Doppelt kodiertes UTF-8 („Ã–“ oder „Ãœ“ statt „Ö“, „Ü“; als Latin-1 oder Windows-1252 gelesen) reparieren
String fixMojibake(String s) {
  if (!s.contains('Ã') && !s.contains('Â')) return s;
  final bytes = <int>[];
  for (final r in s.runes) {
    final b = r <= 0xFF ? r : _cp1252[r];
    if (b == null) return s;
    bytes.add(b);
  }
  try {
    return utf8.decode(bytes);
  } catch (_) {
    return s;
  }
}

/// Für das Funkgerät: Umlaute ausschreiben, nur druckbares ASCII
String toRadioAscii(String s) {
  const map = {'Ä': 'AE', 'Ö': 'OE', 'Ü': 'UE', 'ä': 'ae', 'ö': 'oe', 'ü': 'ue', 'ß': 'ss', 'é': 'e', 'è': 'e',
    'ê': 'e', 'á': 'a', 'à': 'a', 'â': 'a', 'å': 'a', 'ó': 'o', 'ò': 'o', 'ô': 'o', 'ø': 'o', 'í': 'i', 'ú': 'u',
    'ñ': 'n', 'ç': 'c', 'š': 's', 'ž': 'z', 'č': 'c', 'ł': 'l', 'É': 'E', 'Å': 'A', 'Ø': 'O', 'Š': 'S', 'Ž': 'Z',
    'Č': 'C', 'Ł': 'L', 'Ñ': 'N', 'Ç': 'C'};
  final b = StringBuffer();
  for (final r in s.runes) {
    final ch = String.fromCharCode(r);
    if (map.containsKey(ch)) {
      b.write(map[ch]);
    } else if (r >= 0x20 && r < 0x7F) {
      b.write(ch);
    }
  }
  return b.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

class Talkgroup {
  final int id;
  final String name;
  const Talkgroup(this.id, this.name);

  /// Kontaktname, höchstens 16 Zeichen
  String get contactName {
    var n = toRadioAscii(name).replaceAll(' / ', '/').replaceAll('NATIONAL', 'NAT');
    if (n.length > 16) n = n.substring(0, 16);
    return n.replaceAll(RegExp(r'[\s/\-]+$'), '');
  }
}

/// talkgroup_ids.json lesen: ohne „N/A“, nach TG sortiert, jede TG einmal
List<Talkgroup> parseTalkgroups(String json) {
  final d = jsonDecode(json);
  final list = d is Map ? (d['results'] as List? ?? const []) : (d as List);
  final out = <int, Talkgroup>{};
  for (final e in list) {
    if (e is! Map) continue;
    final id = int.tryParse('${e['TG-id'] ?? e['id']}'.trim());
    var name = fixMojibake('${e['callsign'] ?? ''}'.trim());
    if (id == null || id <= 0 || id > 16777215 || name.isEmpty || name == 'N/A') continue;
    if (name == '$id') name = 'TG $id';
    out.putIfAbsent(id, () => Talkgroup(id, name));
  }
  return out.values.toList()..sort((a, b) => a.id.compareTo(b.id));
}

class DmrUser {
  final int id;
  final String callsign, name, city, country;
  final bool freeRadioId; // bei FreeRadioID.net registriert (remarks), nicht nur von RadioID.net übernommen
  const DmrUser(this.id, this.callsign, this.name, this.city, this.country, {this.freeRadioId = false});

  /// Text der Datenbank: „Rufzeichen Name Ort“ (qdmrs Reihenfolge), ASCII
  String get text => toRadioAscii([callsign, name, city].where((s) => s.trim().isNotEmpty).join(' '));
}

/// FreeRadioID.net- (oder RadioID.net-) JSON lesen
List<DmrUser> parseUsers(String json) {
  final d = jsonDecode(json);
  final list = d is Map ? (d['results'] ?? d['users'] ?? const []) as List : d as List;
  final out = <DmrUser>[];
  for (final e in list) {
    if (e is! Map) continue;
    final id = int.tryParse('${e['id'] ?? e['radio_id']}');
    if (id == null || id <= 0 || id > 16777215) continue;
    final fname = '${e['fname'] ?? e['name'] ?? ''}'.trim();
    out.add(DmrUser(id, fixMojibake('${e['callsign'] ?? ''}'.trim()), fixMojibake(fname), fixMojibake('${e['city'] ?? ''}'.trim()),
        '${e['country'] ?? ''}'.trim(), freeRadioId: '${e['remarks'] ?? ''}'.contains('FreeRadioID')));
  }
  return out;
}

/// CSV (subscriber_ids.csv, RadioID-Format): RADIO_ID,CALLSIGN,FIRST_NAME,LAST_NAME,CITY,STATE,COUNTRY
List<DmrUser> parseUsersCsv(String csv) {
  final out = <DmrUser>[];
  for (final line in const LineSplitter().convert(csv)) {
    final f = line.split(',');
    final id = int.tryParse(f.first.trim());
    if (id == null || f.length < 3) continue;
    String at(int i) => i < f.length ? f[i].trim() : '';
    out.add(DmrUser(id, at(1), at(2), at(4), at(6)));
  }
  return out;
}

/// DMR-ID-Datenbank im Format N (open-firmware-cps.md 7.5): 3-Byte-IDs, Text mit 6 Bit pro Zeichen
class IdDb {
  static const area1Wire = 0x50000, area2Wire = 0xD8000; // Leitungsadressen der STM32-Familie
  static const area1Size = 0x40000, area2Size = 0x120000 - 0xD8000; // bis openfw_end des GD-88
  static const header = 12;
  static const alphabet = ' 0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz.';

  final int textLen; // Vielfaches von 4
  IdDb({this.textLen = 24}) : assert(textLen % 4 == 0 && textLen >= 8);

  int get recordSize => 3 + textLen * 3 ~/ 4;
  int get perArea1 => (area1Size - header) ~/ recordSize;
  int get capacity => perArea1 + area2Size ~/ recordSize;

  static int _code(int ch) {
    final i = alphabet.indexOf(String.fromCharCode(ch));
    return i < 0 ? 0 : i; // was das Alphabet nicht kennt, wird Leerzeichen
  }

  /// Ein Datensatz
  Uint8List record(int id, String text) {
    final r = Uint8List(recordSize);
    r[0] = id & 0xFF;
    r[1] = (id >> 8) & 0xFF;
    r[2] = (id >> 16) & 0xFF;
    final t = text.padRight(textLen).substring(0, textLen);
    for (var i = 0, o = 3; i < textLen; i += 4, o += 3) {
      final v = _code(t.codeUnitAt(i)) << 18 | _code(t.codeUnitAt(i + 1)) << 12 | _code(t.codeUnitAt(i + 2)) << 6 |
          _code(t.codeUnitAt(i + 3));
      r[o] = v >> 16;
      r[o + 1] = (v >> 8) & 0xFF;
      r[o + 2] = v & 0xFF;
    }
    return r;
  }

  /// Text eines Datensatzes zurück (für Tests und die Vorschau)
  String decodeText(Uint8List r) {
    final b = StringBuffer();
    for (var o = 3; o + 2 < recordSize + 1 && o < r.length; o += 3) {
      final v = r[o] << 16 | r[o + 1] << 8 | r[o + 2];
      for (final s in [18, 12, 6, 0]) {
        b.write(alphabet[(v >> s) & 63]);
      }
    }
    return b.toString().trimRight();
  }

  /// Die beiden Bereiche: nach ID sortiert, jede ID einmal, höchstens [capacity] Einträge.
  /// [kept] meldet, wie viele hineinpassten.
  ({Uint8List area1, Uint8List area2, int count}) build(Iterable<DmrUser> users) {
    final byId = <int, DmrUser>{};
    for (final u in users) {
      byId.putIfAbsent(u.id, () => u);
    }
    final ids = byId.keys.toList()..sort();
    final n = ids.length < capacity ? ids.length : capacity;
    final n1 = n < perArea1 ? n : perArea1;
    final a1 = Uint8List(header + n1 * recordSize);
    a1.setRange(0, 4, [0x49, 0x64, 0x4E, recordSize + 0x4A]); // "Id", 'N', Satzgröße + 0x4A
    a1.setRange(4, 8, ascii.encode('001\x00'));
    a1.buffer.asByteData().setUint32(8, n, Endian.little);
    for (var i = 0; i < n1; i++) {
      a1.setRange(header + i * recordSize, header + (i + 1) * recordSize, record(ids[i], byId[ids[i]]!.text));
    }
    final a2 = Uint8List((n - n1) * recordSize);
    for (var i = n1; i < n; i++) {
      final o = (i - n1) * recordSize;
      a2.setRange(o, o + recordSize, record(ids[i], byId[ids[i]]!.text));
    }
    return (area1: a1, area2: a2, count: n);
  }
}
