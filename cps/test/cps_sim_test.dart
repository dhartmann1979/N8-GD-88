// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
// Das CPS-Protokoll gegen den echten Firmware-Code: tests/host/cpsSim (die CPS-Schnittstelle der Firmware auf einem
// simulierten Flash, über stdin/stdout). Wird übersprungen, wenn cpsSim nicht gebaut ist (make -C tests/host cpsSim).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:n8_gd88_cps/src/codeplug.dart';
import 'package:n8_gd88_cps/src/cps.dart';
import 'package:n8_gd88_cps/src/link.dart';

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
    final img = '${Directory.systemTemp.path}/n8cps_${pid}.bin';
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
}
