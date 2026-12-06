// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
//
// Der Einstellungsbereich im Codeplug (docs/spec/codeplug-settings.md): gleiche Bytes wie die Firmware und der
// Codeplug-Editor, unbekannte Schlüssel bleiben, ein leerer Bereich überschreibt nichts.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:n8_gd88_cps/src/codeplug.dart';
import 'package:n8_gd88_cps/src/kv.dart';

Uint8List hex(String s) => Uint8List.fromList([for (var i = 0; i < s.length; i += 2) int.parse(s.substring(i, i + 2), radix: 16)]);

// Der Bereich, wie ihn der Codeplug-Editor (site/static/js/codeplug/kv.js, encodeArea) schreibt: TX-Abweis-Ton aus,
// Freifunk an, ARS-Server 12345 und ein Kanal-Tag, das der CPS nicht kennt
const ref = '52464b5601101900006b240d0000000006000100000a00010001010004003930000007040300090807';

Uint8List sector(String h) => Uint8List(kvSize)
  ..fillRange(0, kvSize, 0xFF)
  ..setRange(0, h.length ~/ 2, hex(h));

void main() {
  test('CRC-32 wie IEEE 802.3', () {
    expect(crc32('123456789'.codeUnits), 0xCBF43926);
  });

  test('liest den Bereich des Editors', () {
    final a = KvArea.parse(sector(ref));
    expect(a.state, KvState.valid);
    expect(a.entries.map((e) => e.key), [0x0006, 0x000A, 0x0001, 0x0407]);
    expect(a.getBool(KvKey.freifunk), true);
    expect(a.getBool(KvKey.txDenyTone), false);
    expect(a.getBool(KvKey.batteryTone), null);
    expect(a.dirty, false);
  });

  test('schreibt dieselben Bytes zurück, unbekannte Schlüssel bleiben', () {
    final a = KvArea.parse(sector(ref));
    expect(a.encode(), sector(ref));
    a.setBool(KvKey.freifunk, true); // derselbe Wert: nichts ändert sich
    expect(a.dirty, false);
    a.setBool(KvKey.freifunk, false);
    expect(a.dirty, true);
    final b = KvArea.parse(a.encode()!);
    expect(b.state, KvState.valid);
    expect(b.getBool(KvKey.freifunk), false);
    expect(b.get(0x0407), [9, 8, 7]);
    expect(b.get(0x0001), [0x39, 0x30, 0, 0]);
    expect(b.entries.map((e) => e.key), [0x0006, 0x000A, 0x0001, 0x0407]); // an Ort und Stelle ersetzt
  });

  test('ein neuer Schlüssel kommt ans Ende, ein entfernter schließt die Lücke', () {
    final a = KvArea.parse(sector(ref));
    a.setBool(KvKey.batteryTone, true);
    a.setBool(KvKey.txDenyTone, null);
    final b = KvArea.parse(a.encode()!);
    expect(b.entries.map((e) => e.key), [0x000A, 0x0001, 0x0407, 0x0005]);
    expect(b.getBool(KvKey.txDenyTone), null);
  });

  test('leerer Sektor: nichts zu schreiben, bis ein Schlüssel gesetzt ist', () {
    final a = KvArea.parse(Uint8List(kvSize)..fillRange(0, kvSize, 0xFF));
    expect(a.state, KvState.empty);
    expect(a.encode(), null);
    a.setBool(KvKey.freifunk, true);
    final s = a.encode()!;
    expect(s.sublist(0, 21), hex('52464b5601100500' '${_crcHex([0x0A, 0, 1, 0, 1])}' '00000000' '0a00010001'));
    expect(KvArea.parse(s).getBool(KvKey.freifunk), true);
  });

  test('kaputter Bereich liest sich leer; ein neuerer wird nie geschrieben', () {
    final bad = sector(ref)..[20] ^= 1; // CRC passt nicht mehr
    expect(KvArea.parse(bad).state, KvState.bad);
    expect(KvArea.parse(bad).entries, isEmpty);
    expect(KvArea.parse(bad).encode(), null);
    final newer = sector(ref)..[4] = 2;
    final n = KvArea.parse(newer);
    expect(n.state, KvState.newer);
    n.setBool(KvKey.freifunk, true);
    expect(n.encode(), null);
    expect(n.dirty, false);
  });

  test('Codeplug: der Bereich wird gelesen und geschrieben, sonst bleibt der Sektor', () {
    final cp = Codeplug();
    cp.decode();
    expect(cp.kv.state, KvState.empty);
    cp.encode();
    expect(cp.get(kvAddr, kvSize).every((b) => b == 0xFF), true); // nichts gesetzt: das Gerät behält seinen Bereich
    cp.kv.setBool(KvKey.freifunk, true);
    cp.encode();
    final again = Codeplug.fromBlob(cp.toBlob());
    expect(again.kv.state, KvState.valid);
    expect(again.kv.getBool(KvKey.freifunk), true);
    expect(cpRanges.any((r) => r.start == kvAddr && r.end == kvAddr + kvSize), true);
  });

  test('Vorlage: sichern und laden', () {
    final a = KvArea()
      ..setBool(KvKey.freifunk, true)
      ..setBool(KvKey.ffBorder, true)
      ..setBool(KvKey.batteryTone, false);
    final text = BasicsPreset.toJson(a, callsign: 'DO1ABC', dmrId: 2621234);
    final p = BasicsPreset.parse(text);
    expect(p['callsign'], 'DO1ABC');
    final b = KvArea()..setBool(KvKey.txDenyTone, false);
    expect(BasicsPreset.applyKeys(p, b), 3);
    expect(b.getBool(KvKey.freifunk), true);
    expect(b.getBool(KvKey.ffBorder), true);
    expect(b.getBool(KvKey.batteryTone), false);
    expect(b.getBool(KvKey.txDenyTone), false); // nicht in der Vorlage: bleibt
    expect(() => BasicsPreset.parse('{"kind":"x"}'), throwsFormatException);
    expect(() => BasicsPreset.parse('kein json'), throwsFormatException);
  });
}

String _crcHex(List<int> data) {
  final c = crc32(data);
  return [for (var i = 0; i < 4; i++) ((c >> (8 * i)) & 0xFF).toRadixString(16).padLeft(2, '0')].join();
}
