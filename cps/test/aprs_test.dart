// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
// GPS, DMR-APRS in-band und TG/PC im Codeplug: Byte-Layout nach open-firmware-cps.md 7.3.3/7.3.5/7.3.8 und das, was die
// Firmware daraus liest (tests/host/cpsSim --detail).
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:n8_gd88_cps/src/codeplug.dart';
import 'package:n8_gd88_cps/src/cps.dart';

import 'cps_sim_test.dart' show ProcessLink;

void main() {
  test('channel: position in DMR calls per timeslot keeps the text bits, APRS index at 0x2D', () {
    final raw = Channel.blank(1).raw..[0x30] = 0x0A; // Text auf TS1 und TS2
    final c = Channel.decode(1, raw)
      ..posTs1 = true
      ..aprsConfig = 3;
    final b = c.encode();
    expect(b[0x30], 0x0B);
    expect(b[0x2D], 3);
    final d = Channel.decode(1, b);
    expect(d.posTs1, isTrue);
    expect(d.posTs2, isFalse);
    d.posTs1 = false;
    d.posTs2 = true;
    expect(d.encode()[0x30], 0x0E);
  });

  test('APRS record layout and the older 0x4152 magic', () {
    final a = AprsConfig.blank(2)
      ..name = 'DN8'
      ..ssid = 9
      ..path1 = 'wide1-1'
      ..path2 = ''
      ..symTable = '/'
      ..symCode = '['
      ..comment = 'N8-GD-88'
      ..freqHz = 144800000
      ..ambiguity = 2
      ..qsy = true;
    final b = a.encode();
    expect(String.fromCharCodes(b.sublist(0x0F, 0x16)), 'WIDE1 \x01');
    expect(b.sublist(0x16, 0x1D), [0x20, 0x20, 0x20, 0x20, 0x20, 0x20, 0]);
    expect(b.sublist(0x37, 0x3B), [0x00, 0x00, 0x48, 0x14]); // 144,800 MHz = 14480000 x 10 Hz, BCD 14 48 00 00 als LE
    expect(b[0x3D], 4 | (2 << 5));
    expect(b.sublist(0x3E), [0x53, 0x41]);
    final back = AprsConfig.decode(2, b)!;
    expect([back.name, back.path1, back.path2, back.symCode, back.comment, back.freqHz, back.ambiguity],
        ['DN8', 'WIDE1-1', '', '[', 'N8-GD-88', 144800000, 2]);
    final old = Uint8List.fromList(b)
      ..[0x3D] = 3 << 4
      ..[0x3E] = 0x52;
    expect(AprsConfig.decode(2, old)!.ambiguity, 3);
    expect(AprsConfig.decode(2, Uint8List(64)..fillRange(0, 64, 0xFF)), isNull);
  });

  test('the firmware reads what the CPS wrote: positions, APRS records, TG and PC', () async {
    const sim = '../tests/host/cpsSim';
    final img = '${Directory.systemTemp.path}/n8aprs_$pid.bin';
    final link = ProcessLink(await Process.start(sim, ['--populate', '--dump', img]));
    final cps = Cps(link);
    final cp = await cps.readCodeplug();
    cp.aprs.add(AprsConfig.blank(1)
      ..name = 'N8'
      ..ssid = 7
      ..symCode = '['
      ..comment = 'Die N8schicht'
      ..ambiguity = 1);
    final ch = cp.channels.firstWhere((c) => c.dmr)
      ..posTs2 = true
      ..aprsConfig = 1;
    cp.contacts.add(Contact.blank(cp.freeContactNumber())
      ..name = 'Deutschland'
      ..id = 262
      ..callType = 0);
    cp.contacts.add(Contact.blank(cp.freeContactNumber())
      ..name = 'Echotest'
      ..id = 262997
      ..callType = 1);
    await cps.writeCodeplug(cp);
    await link.close();

    final r = await Process.run(sim, ['--image', img, '--detail']);
    final out = r.stdout as String;
    File(img).deleteSync();
    expect(out, contains('aprs 1 ssid 7 path "WIDE1-1" "WIDE2-1" sym /[ comment "Die N8schicht" amb 1 freq 144800000'));
    expect(RegExp('channel ${ch.number} .* alias 8\\b').hasMatch(out), isTrue, reason: 'TS2 GPS = CODEPLUG_ALIAS_TS2_GPS');
    expect(out, contains('"Deutschland" id 262 type 0'));
    expect(out, contains('"Echotest" id 262997 type 1'));
  }, skip: File('../tests/host/cpsSim').existsSync() ? false : 'cpsSim not built');
}
