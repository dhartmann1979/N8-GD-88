// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
//
// Der Einstellungsbereich im Codeplug (docs/spec/codeplug-settings.md): ein 4-KB-Sektor bei 0xE000 im EEPROM-Abbild mit
// Schlüssel-Wert-Einträgen. Hier stehen Grundeinstellungen des Funkgeräts, für die das Codeplug-Format kein Feld hat:
// Betriebsart (Amateurfunk/Freifunk), Grenzstreifen und die Hinweistöne. Ein Schlüssel, der fehlt, heißt „der Codeplug sagt nichts“:
// das Funkgerät behält dann seine eigene Einstellung. Unbekannte Schlüssel bleiben Byte für Byte erhalten.
import 'dart:convert';
import 'dart:typed_data';

const int kvAddr = 0xE000, kvSize = 0x1000, kvHeader = 16;

/// Die Schlüssel, die der CPS kennt (Tabelle in docs/spec/codeplug-settings.md 3)
class KvKey {
  static const int callEndTone = 0x0003, totWarnTone = 0x0004, batteryTone = 0x0005, txDenyTone = 0x0006;
  static const int freifunk = 0x000A;

  /// Grenzstreifen Belgien/Polen: Freenet höchstens 500 mW
  static const int ffBorder = 0x000B;
}

/// Zustand des Bereichs (codeplug-settings.md 2.3)
enum KvState { valid, empty, bad, newer }

int crc32(List<int> data) {
  var crc = 0xFFFFFFFF;
  for (final b in data) {
    crc ^= b;
    for (var i = 0; i < 8; i++) {
      crc = (crc & 1) != 0 ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
    }
  }
  return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}

class KvArea {
  KvState state = KvState.empty;

  /// Die Einträge in ihrer Reihenfolge; ein Schlüssel kommt höchstens einmal vor
  final List<({int key, Uint8List value})> entries = [];

  // Kopf, wie gefunden (Reservebytes und eine längere Kopflänge bleiben erhalten)
  Uint8List _head = _newHead();
  bool _dirty = false;

  static Uint8List _newHead() {
    final h = Uint8List(kvHeader);
    h.setRange(0, 4, ascii.encode('RFKV'));
    h[4] = 1;
    h[5] = kvHeader;
    return h;
  }

  /// Ob seit dem Lesen ein Schlüssel gesetzt oder entfernt wurde
  bool get dirty => _dirty;

  /// Liest den Sektor (kvSize Bytes)
  static KvArea parse(Uint8List sector) {
    final a = KvArea();
    if (sector.length < kvSize) return a;
    if (sector.sublist(0, kvSize).every((b) => b == 0xFF)) return a;
    a.state = KvState.bad;
    if (ascii.decode(sector.sublist(0, 4), allowInvalid: true) != 'RFKV') return a;
    final bd = ByteData.sublistView(sector);
    final version = sector[4], hlen = sector[5], dlen = bd.getUint16(6, Endian.little);
    if (version > 1) {
      a.state = KvState.newer;
      return a;
    }
    if (version != 1 || hlen < kvHeader || hlen + dlen > kvSize) return a;
    final data = sector.sublist(hlen, hlen + dlen);
    if (crc32(data) != bd.getUint32(8, Endian.little)) return a;
    final found = <({int key, Uint8List value})>[];
    var p = 0;
    while (p < dlen) {
      if (p + 4 > dlen) return a;
      final key = data[p] | data[p + 1] << 8, len = data[p + 2] | data[p + 3] << 8;
      if (p + 4 + len > dlen) return a;
      if (!found.any((e) => e.key == key)) found.add((key: key, value: Uint8List.fromList(data.sublist(p + 4, p + 4 + len))));
      p += 4 + len;
    }
    a.state = KvState.valid;
    a.entries.addAll(found);
    a._head = Uint8List.fromList(sector.sublist(0, hlen));
    return a;
  }

  Uint8List? get(int key) {
    for (final e in entries) {
      if (e.key == key) return e.value;
    }
    return null;
  }

  /// Ein Schalter: true/false, null wenn der Schlüssel fehlt (oder einen Wert hat, den ein Schalter nicht nimmt)
  bool? getBool(int key) {
    final v = get(key);
    if (v == null || v.isEmpty || v.length > 8) return null;
    return v.any((b) => b != 0);
  }

  /// Setzt einen Schalter; null entfernt den Schlüssel (das Funkgerät behält dann seine Einstellung)
  void setBool(int key, bool? on) {
    if (state == KvState.newer) return; // einen neueren Bereich schreibt niemand
    if (on == getBool(key) && (on != null || get(key) == null)) return;
    final i = entries.indexWhere((e) => e.key == key);
    if (on == null) {
      if (i >= 0) entries.removeAt(i);
    } else {
      final e = (key: key, value: Uint8List.fromList([on ? 1 : 0]));
      if (i >= 0) {
        entries[i] = e;
      } else {
        entries.add(e);
      }
    }
    _dirty = true;
  }

  /// Der Sektor zum Schreiben, oder null, wenn er bleiben soll, wie er ist: ein neuerer Bereich, oder ein leerer/
  /// ungültiger ohne einen gesetzten Schlüssel (dann behält das Funkgerät seinen eigenen, codeplug-settings.md 6)
  Uint8List? encode() {
    if (state == KvState.newer) return null;
    if (state != KvState.valid && entries.isEmpty) return null;
    final data = BytesBuilder();
    for (final e in entries) {
      data.add([e.key & 0xFF, e.key >> 8, e.value.length & 0xFF, e.value.length >> 8]);
      data.add(e.value);
    }
    final d = data.toBytes();
    final head = state == KvState.valid ? _head : _newHead();
    if (head.length + d.length > kvSize) throw StateError('Der Einstellungsbereich ist voll.');
    final out = Uint8List(kvSize)..fillRange(0, kvSize, 0xFF);
    out.setRange(0, head.length, head);
    final bd = ByteData.sublistView(out);
    bd.setUint16(6, d.length, Endian.little);
    bd.setUint32(8, crc32(d), Endian.little);
    out.setRange(head.length, head.length + d.length, d);
    return out;
  }
}

/// Grundeinstellungen als Vorlage (Datei .n8set, JSON): was gesetzt ist, wird beim Laden übernommen; was fehlt, bleibt
class BasicsPreset {
  static const String kind = 'n8-gd-88-grundeinstellungen';
  static const Map<String, int> keys = {
    'freifunk': KvKey.freifunk,
    'grenzstreifen': KvKey.ffBorder,
    'callEndTone': KvKey.callEndTone,
    'totWarnTone': KvKey.totWarnTone,
    'batteryTone': KvKey.batteryTone,
    'txDenyTone': KvKey.txDenyTone,
  };

  static String toJson(KvArea kv, {String? callsign, int? dmrId, String? boot1, String? boot2}) {
    final m = <String, Object?>{'kind': kind, 'version': 1};
    for (final e in keys.entries) {
      final v = kv.getBool(e.value);
      if (v != null) m[e.key] = v;
    }
    if (callsign != null) m['callsign'] = callsign;
    if (dmrId != null) m['dmrId'] = dmrId;
    if (boot1 != null) m['bootLine1'] = boot1;
    if (boot2 != null) m['bootLine2'] = boot2;
    return const JsonEncoder.withIndent('  ').convert(m);
  }

  /// Liest eine Vorlage; wirft FormatException, wenn es keine ist
  static Map<String, Object?> parse(String text) {
    final Object? j;
    try {
      j = jsonDecode(text);
    } catch (_) {
      throw const FormatException('Das ist keine Grundeinstellungs-Vorlage (.n8set).');
    }
    if (j is! Map<String, Object?> || j['kind'] != kind) {
      throw const FormatException('Das ist keine Grundeinstellungs-Vorlage (.n8set).');
    }
    return j;
  }

  /// Übernimmt die Schalter der Vorlage in den Bereich; gibt zurück, wie viele gesetzt wurden
  static int applyKeys(Map<String, Object?> preset, KvArea kv) {
    var n = 0;
    for (final e in keys.entries) {
      final v = preset[e.key];
      if (v is bool) {
        kv.setBool(e.value, v);
        n++;
      }
    }
    return n;
  }
}
