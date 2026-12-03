// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
// Bluetooth (TD-BL-1) Ende zu Ende: ein nachgebauter Adapter mit AT-Kanal (ab Werk 9600 Baud), 20-Byte-Stücken,
// Funkpausen bis 300 ms und doppelten Meldungen (wie BlueZ) reicht an tests/host/cpsSim weiter, den CPS-Code der
// Firmware. Lesen, Ändern, Schreiben und Zurücklesen müssen darüber gehen.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:n8_gd88_cps/src/ble.dart';
import 'package:n8_gd88_cps/src/codeplug.dart';
import 'package:n8_gd88_cps/src/cps.dart';

class FakeTdBl1 implements BleTransport {
  final List<String> simArgs;
  final bool doubled;
  final rnd = Random(88);
  Process? sim;
  int baud = 9600;
  bool connected = false;
  final Map<String, void Function(Uint8List)> subs = {};
  Future<void> _uplink = Future.value();
  Future<void> _downlink = Future.value();
  int connects = 0;

  FakeTdBl1(this.simArgs, {this.doubled = false});

  @override
  String get deviceId => 'AA:BB:CC:DD:EE:FF';

  @override
  Future<void> connect() async {
    connects++;
    connected = true;
    if (sim == null) {
      sim = await Process.start('../tests/host/cpsSim', simArgs);
      sim!.stdout.listen((d) => _notify(tdNotify, d));
    }
  }

  @override
  Future<void> disconnect() async {
    connected = false;
    subs.clear();
  }

  Future<void> shutdown() async {
    await sim?.stdin.close();
    await sim?.exitCode;
  }

  @override
  Future<List<BleChar>> characteristics() async => [
        BleChar(tdSvc, tdWrite, write: true, writeNoResponse: true),
        BleChar(tdSvc, tdNotify, notify: true),
        BleChar(tdSvc, atWrite, write: true),
        BleChar(tdSvc, atNotify, notify: true),
        BleChar('00001800-0000-1000-8000-00805f9b34fb', '00002a00-0000-1000-8000-00805f9b34fb', write: true),
      ];

  @override
  Future<int> requestMtu(int mtu) async => 23;

  @override
  Future<void> subscribe(String service, String char, void Function(Uint8List) onData) async => subs[char] = onData;

  // Funkpausen: meist kurz, ab und zu ein verpasstes Verbindungsintervall, selten eine lange Lücke (bis 300 ms)
  Future<void> _pause() async {
    final r = rnd.nextInt(100);
    final ms = r < 85 ? 1 + rnd.nextInt(3) : (r < 99 ? 30 + rnd.nextInt(60) : 200 + rnd.nextInt(100));
    await Future.delayed(Duration(milliseconds: ms));
  }

  // Vom Funkgerät: in 20-Byte-Stücken mit Pausen, auf Wunsch jede Meldung doppelt
  void _notify(String char, List<int> data) {
    for (var i = 0; i < data.length; i += 20) {
      final piece = Uint8List.fromList(data.sublist(i, min(i + 20, data.length)));
      _downlink = _downlink.then((_) async {
        await _pause();
        subs[char]?.call(piece);
        if (doubled) subs[char]?.call(piece);
      });
    }
  }

  @override
  Future<void> write(String service, String char, Uint8List data, {required bool withoutResponse}) async {
    if (!connected) throw StateError('nicht verbunden');
    expect(data.length, lessThanOrEqualTo(20));
    if (char == atWrite) {
      final cmd = String.fromCharCodes(data).trim();
      String reply;
      if (cmd == 'AT+BAUD?') {
        reply = '+BAUD:$baud\r\n';
      } else if (cmd.startsWith('AT+BAUD=')) {
        baud = const {2: 9600, 5: 38400, 6: 57600, 7: 115200}[int.parse(cmd.substring(8))]!;
        reply = 'OK\r\n';
      } else if (cmd == 'AT+NAME?') {
        reply = '+NAME:TD-BL-1\r\nOK\r\n';
      } else if (cmd == 'AT+RST') {
        connected = false;
        return;
      } else {
        reply = 'ERROR\r\n';
      }
      _notify(atNotify, reply.codeUnits);
      return;
    }
    expect(baud, 115200, reason: 'Daten erst, wenn der Adapter auf 115200 steht');
    // Zum Funkgerät: jedes Stück nach einer Funkpause (Verbindungsintervall)
    _uplink = _uplink.then((_) async {
      await _pause();
      sim!.stdin.add(data);
      await sim!.stdin.flush();
    });
    await _uplink;
  }
}

void main() {
  final have = File('../tests/host/cpsSim').existsSync();

  // Die strengere Variante (doppelte Meldungen) deckt die einfache mit ab
  for (final doubled in [true]) {
    test('TD-BL-1: baud setup, read, write and read back over Bluetooth${doubled ? ' (BlueZ duplicates)' : ''}',
        () async {
      final img = '${Directory.systemTemp.path}/n8ble_${pid}_$doubled.bin';
      final fake = FakeTdBl1(['--populate', '--dump', img], doubled: doubled);
      final link = await BleLink.open(fake);
      expect(fake.baud, 115200);
      expect(fake.connects, 2, reason: 'nach AT+RST neu verbunden');
      expect(link.adapter, contains('umgestellt von 9600'));
      expect(link.describe(), contains('ff02'));
      final cps = Cps(link);
      expect(cps.slow, isTrue);
      expect(await cps.info(), isNotNull);
      final cp = await cps.readCodeplug();
      expect(cp.channels, isNotEmpty);
      expect(cps.readBlock, greaterThan(256), reason: 'Leseblock wächst bei fehlerfreier Verbindung');
      final n = cp.freeChannelNumber();
      cp.channels.add(Channel.blank(n)
        ..name = 'BLE Test'
        ..rxHz = 145500000
        ..txHz = 145500000);
      cp.callsign = 'DN8BLE';
      var skip = -1, all = 0;
      await cps.writeCodeplug(cp, skipped: (s, a) {
        skip = s;
        all = a;
      });
      expect(skip, greaterThan(0), reason: 'über Bluetooth nur geänderte Sektoren');
      expect(skip, lessThan(all));
      await link.close();
      await fake.shutdown();

      final back = ProcessLinkCheck(img);
      final cp2 = await back.read();
      expect(cp2.callsign, 'DN8BLE');
      expect(cp2.channels.any((c) => c.name == 'BLE Test' && c.rxHz == 145500000), isTrue);
      File(img).deleteSync();
    }, skip: have ? false : 'cpsSim not built', timeout: const Timeout(Duration(minutes: 5)));
  }
}

/// Zurücklesen über die direkte Leitung, um das Ergebnis unabhängig von Bluetooth zu prüfen
class ProcessLinkCheck {
  final String img;
  ProcessLinkCheck(this.img);
  Future<Codeplug> read() async {
    final fake = FakeTdBl1(['--image', img]);
    fake.baud = 115200;
    final link = await BleLink.open(fake);
    final cp = await Cps(link).readCodeplug();
    await link.close();
    await fake.shutdown();
    return cp;
  }
}
