// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
// Das CPS-Protokoll gegen den echten Firmware-Code: tests/host/cpsSim (die CPS-Schnittstelle der Firmware auf einem
// simulierten Flash, über stdin/stdout). Wird übersprungen, wenn cpsSim nicht gebaut ist (make -C tests/host cpsSim).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:n8_gd88_cps/src/codeplug.dart';
import 'package:n8_gd88_cps/src/cps.dart';
import 'package:n8_gd88_cps/src/dmrdata.dart';
import 'package:n8_gd88_cps/src/link.dart';
import 'package:n8_gd88_cps/src/kv.dart';
import 'package:n8_gd88_cps/src/power.dart';

class ProcessLink extends ByteLink {
  final Process p;
  ProcessLink(this.p) {
    p.stdout.listen(received, onDone: () => lost = true);
  }
  @override
  Future<void> write(List<int> data) async {
    p.stdin.add(data);
    await p.stdin.flush();
  }

  @override
  Future<void> close() async {
    await p.stdin.close();
    await p.exitCode;
  }
}

void main() {
  const sim = '../tests/host/cpsSim';
  final have = File(sim).existsSync();

  test('read, change and write a codeplug through the firmware CPS shim', () async {
    final img = '${Directory.systemTemp.path}/n8cps_$pid.bin';
    var link = ProcessLink(await Process.start(sim, ['--populate', '--dump', img]));
    var cps = Cps(link);
    final info = await cps.info();
    expect(info, isNotNull);
    final cp = await cps.readCodeplug();
    expect(cp.looksRead, isTrue);
    expect(cp.channels, isNotEmpty);
    final before = cp.channels.length;
    final n = cp.freeChannelNumber();
    cp.channels.add(Channel.blank(n)
      ..name = 'PMR 1'
      ..rxHz = 446006250
      ..txHz = 446006250
      ..power = 3);
    cp.callsign = 'DN8TEST';
    cp.dmrId = 2629999;
    final c = cp.freeContactNumber();
    cp.contacts.add(Contact.blank(c)
      ..name = 'N8 TG'
      ..id = 26298
      ..callType = 0);
    cp.zones.add(Zone(cp.freeZoneSlot(), 'Freifunk', [n]));
    await cps.writeCodeplug(cp);
    await link.close();

    // Mit dem geschriebenen Flash neu starten und zurücklesen
    link = ProcessLink(await Process.start(sim, ['--image', img]));
    cps = Cps(link);
    final back = await cps.readCodeplug();
    await link.close();
    expect(back.channels.length, before + 1);
    final pmr = back.channels.firstWhere((x) => x.number == n);
    expect(pmr.name, 'PMR 1');
    expect(pmr.rxHz, 446006250);
    expect(back.callsign, 'DN8TEST');
    expect(back.dmrId, 2629999);
    expect(back.contacts.any((x) => x.name == 'N8 TG' && x.id == 26298), isTrue);
    expect(back.zones.any((z) => z.name == 'Freifunk' && z.channels.contains(n)), isTrue);
    File(img).deleteSync();
  }, skip: have ? false : 'cpsSim not built', timeout: const Timeout(Duration(minutes: 3)));

  // N8: Kanäle mehrfach löschen, Leistung, DMR-ID-Datenbank (Format N) – die Firmware liest es zurück
  // Grundeinstellungen (kv.dart): die Firmware nimmt den Einstellungsbereich des CPS an, und ein Abbild ohne Bereich
  // (0xFF, wie von einem älteren CPS) löscht ihn nicht (docs/spec/codeplug-settings.md 6)
  test('basic settings: the operating mode key goes in, and an image without the area keeps it', () async {
    final img = '${Directory.systemTemp.path}/n8cps_kv_$pid.bin';
    var link = ProcessLink(await Process.start(sim, ['--populate', '--dump', img]));
    var cps = Cps(link);
    final cp = await cps.readCodeplug();
    expect(cp.kv.getBool(KvKey.freifunk), isNull);
    cp.kv.setBool(KvKey.freifunk, true);
    cp.kv.setBool(KvKey.batteryTone, false);
    await cps.writeCodeplug(cp);
    await link.close();

    link = ProcessLink(await Process.start(sim, ['--image', img, '--dump', img]));
    cps = Cps(link);
    final back = await cps.readCodeplug();
    expect(back.kv.state, KvState.valid);
    expect(back.kv.getBool(KvKey.freifunk), isTrue);
    expect(back.kv.getBool(KvKey.batteryTone), isFalse);
    // Ein Abbild, dessen Bereich leer ist: der Sektor wird geschrieben, das Funkgerät behält seinen
    back.put(kvAddr, List<int>.filled(kvSize, 0xFF));
    back.decode();
    expect(back.kv.state, KvState.empty);
    back.callsign = 'DN8KV';
    await cps.writeCodeplug(back, onlyChanged: false);
    await link.close();

    link = ProcessLink(await Process.start(sim, ['--image', img]));
    cps = Cps(link);
    final kept = await cps.readCodeplug();
    await link.close();
    expect(kept.callsign, 'DN8KV');
    expect(kept.kv.getBool(KvKey.freifunk), isTrue);
    File(img).deleteSync();
  }, skip: have ? false : 'cpsSim not built', timeout: const Timeout(Duration(minutes: 3)));

  test('delete several channels, power, ID database through the firmware shim', () async {
    final img = '${Directory.systemTemp.path}/n8cps_ids_$pid.bin';
    var link = ProcessLink(await Process.start(sim, ['--populate', '--dump', img]));
    var cps = Cps(link);
    final cp = await cps.readCodeplug();
    final gone = {cp.channels[3].number, cp.channels[4].number};
    final keep = cp.channels[2].number;
    cp.channels.removeWhere((c) => gone.contains(c.number));
    for (final z in cp.zones) {
      z.channels.removeWhere(gone.contains);
    }
    cp.channels.firstWhere((c) => c.number == keep).power = powerMwToByte(2500);
    await cps.writeCodeplug(cp);
    final db = IdDb(textLen: 24);
    final users = [
      const DmrUser(2651508, 'HP01', 'Dennis', 'Melle', 'Germany'),
      const DmrUser(2653379, 'EGGE01', 'Daniel', 'Nieheim', 'Germany'),
      for (var i = 0; i < db.perArea1 + 20; i++) DmrUser(3000000 + i, 'X$i', 'Name', '', ''),
    ];
    final built = db.build(users);
    expect(built.area2, isNotEmpty);
    await cps.writeBlobs('IDs', [
      (addr: IdDb.area1Wire, data: built.area1),
      (addr: IdDb.area2Wire, data: built.area2),
    ]);
    await link.close();

    link = ProcessLink(await Process.start(sim, ['--image', img]));
    cps = Cps(link);
    final back = await cps.readCodeplug();
    await link.close();
    expect(back.channels.any((c) => gone.contains(c.number)), isFalse);
    expect(powerByteToMw(back.channels.firstWhere((c) => c.number == keep).power), 2500);

    final last = 3000000 + db.perArea1 + 19;
    final r = await Process.run(sim, ['--image', img, '--detail', '--iddb', '2651508', '--iddb', '2653379', '--iddb', '$last', '--iddb', '1']);
    final out = r.stdout as String;
    expect(out, contains('iddb count ${built.count}'));
    expect(out, contains('iddb 2651508 "HP01 Dennis Melle"'));
    expect(out, contains('iddb 2653379 "EGGE01 Daniel Nieheim"'));
    expect(out, contains('iddb $last "X${db.perArea1 + 19} Name"'));
    expect(out, contains('iddb 1 -'));
    File(img).deleteSync();
  }, skip: have ? false : 'cpsSim not built', timeout: const Timeout(Duration(minutes: 5)));
}
