// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:n8_gd88_cps/src/codeplug.dart';
import 'package:n8_gd88_cps/src/dmrdata.dart';
import 'package:n8_gd88_cps/src/power.dart';

void main() {
  test('Leistung: fünf Stufen, Zwischenstufen aus b7 zur Stufe darunter', () {
    expect(powerSteps, [100, 500, 1000, 2500, 5000]);
    expect([for (final mw in powerSteps) powerMwToByte(mw)], [1, 3, 5, 7, 9]);
    for (final mw in powerSteps) {
      expect(powerByteToMw(powerMwToByte(mw)), mw);
    }
    expect(powerByteToMw(0), isNull);
    expect(powerByteToMw(2), 100);
    expect(powerByteToMw(10), 5000);
    expect(powerByteToMw(12), 100); // 150 mW aus b7
    expect(powerByteToMw(11 + 28), 1000); // 1,5 W aus b7
    expect(powerByteToMw(11 + 98), 5000);
    expect(powerMwToByte(1500), 5);
    expect(powerLabel(2500), '2,5 W');
    expect(powerLabel(500), '500 mW');
    expect(freifunkMaxMw(446006250), 500);
    expect(freifunkMaxMw(149025000), 1000);
    expect(freifunkMaxMw(438500000), isNull);
    // Grenzstreifen Belgien/Polen: Freenet höchstens 500 mW, PMR446 unverändert
    expect(freifunkMaxMw(149025000, border: true), 500);
    expect(freifunkMaxMw(446006250, border: true), 500);
  });

  test('Kanal: Zwischenstufe aus b7 wird beim Lesen zur Stufe darunter', () {
    final c = Channel.blank(1)
      ..name = 'Test'
      ..rxHz = 438500000
      ..txHz = 438500000
      ..power = 11 + 28; // 1,5 W, wie b7 es schrieb
    final d = Channel.decode(1, c.encode());
    expect(d.power, 5);
    expect(powerByteToMw(d.power), 1000);
  });

  test('Sprechgruppen-Liste: N/A weg, Umlaute repariert, Namen passen', () {
    final tgs = parseTalkgroups(File('assets/talkgroup_ids.json').readAsStringSync());
    expect(tgs.length, greaterThan(1000));
    expect(tgs.any((t) => t.name == 'N/A'), isFalse);
    final bw = tgs.firstWhere((t) => t.id == 2627);
    expect(bw.name, 'BADEN-WÜRTTEMBERG');
    expect(bw.contactName, 'BADEN-WUERTTEMBE');
    expect(tgs.firstWhere((t) => t.id == 2620).contactName, 'SACHSEN-ANHALT/M');
    expect(tgs.firstWhere((t) => t.id == 262).contactName, 'DEUTSCHLAND NAT');
    expect(tgs.firstWhere((t) => t.id == 4000).name, contains('DISCONNECT'));
    for (final t in tgs) {
      expect(t.contactName.length, lessThanOrEqualTo(16));
      expect(t.contactName.codeUnits.every((c) => c >= 0x20 && c < 0x7F), isTrue);
    }
    final ids = tgs.map((t) => t.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  test('FreeRadioID.net: lesen', () {
    final u = parseUsers(File('assets/freeradioid_local.json').readAsStringSync());
    expect(u.length, greaterThan(100));
    expect(u.every((x) => x.id > 0 && x.id <= 16777215), isTrue);
    final csv = parseUsersCsv('RADIO_ID,CALLSIGN,FIRST_NAME,LAST_NAME,CITY,STATE,COUNTRY\n2621234,DL1ABC,Max,M,Melle,NI,Germany\n');
    expect(csv.single.text, 'DL1ABC Max Melle');
  });

  // Gegenprobe nach open-firmware-cps.md 7.5, wie core/codeplug/dmr_iddb.c liest
  test('ID-Datenbank Format N', () {
    final db = IdDb(textLen: 24);
    expect(db.recordSize, 21);
    final users = [
      const DmrUser(2651508, 'HP01', 'Dennis', 'Melle', 'Germany'),
      const DmrUser(100001, 'JIGEN', 'Antonio', 'Avellino', 'Italy'),
      const DmrUser(2651508, 'DUPE', 'x', '', ''),
      const DmrUser(2653379, 'EGGE01', 'Daniel', 'Nieheim', 'Germany'),
    ];
    final b = db.build(users);
    expect(b.count, 3);
    final h = b.area1;
    expect(String.fromCharCodes(h.sublist(0, 2)), 'Id');
    expect(h[2], 0x4E);
    expect(h[3] - 0x4A, 21);
    expect(ByteData.sublistView(h).getUint32(8, Endian.little), 3);
    int idAt(int i) => h[12 + i * 21] | h[13 + i * 21] << 8 | h[14 + i * 21] << 16;
    expect([idAt(0), idAt(1), idAt(2)], [100001, 2651508, 2653379]);
    expect(db.decodeText(Uint8List.sublistView(h, 12 + 21, 12 + 42)), 'HP01 Dennis Melle');
    expect(b.area2, isEmpty);
    // Platz: Bereich 1 und 2 des GD-88
    expect(db.capacity, (0x40000 - 12) ~/ 21 + 0x48000 ~/ 21);
    // Überlauf in Bereich 2
    final many = [for (var i = 1; i <= db.perArea1 + 5; i++) DmrUser(i, 'C$i', '', '', '')];
    final m = db.build(many);
    expect(m.area1.length, 12 + db.perArea1 * 21);
    expect(m.area2.length, 5 * 21);
    expect(m.area2[0] | m.area2[1] << 8 | m.area2[2] << 16, db.perArea1 + 1);
  });

  test('Umlaute und Zeichen außerhalb des Alphabets', () {
    final db = IdDb(textLen: 16);
    final u = const DmrUser(1, 'DL1ÖÄ', 'Jürgen', 'Köln-Süd', '');
    expect(u.text, 'DL1OEAE Juergen Koeln-Sued');
    expect(db.decodeText(db.record(1, u.text)), 'DL1OEAE Juergen');
  });
}
