// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
//
// Bluetooth-LE-Programmieradapter am K1-Stecker, vor allem der TIDRADIO TD-BL-1, als Byte-Leitung für das CPS-Protokoll.
//
// TD-BL-1 (am Gerät gemessen, siehe N8-Baofeng-K5Plus): Dienst FF00, Daten FF02 (schreiben) und FF01 (melden),
// AT-Befehle an den Adapter selbst über FF22 und FF21. Der Adapter merkt sich seine UART-Baudrate (ab Werk oft 9600):
// sie wird mit AT+BAUD? geprüft und bei Bedarf mit AT+BAUD=7 und AT+RST auf 115200 gestellt. Andere Adapter: bekannte
// Belegungen „seriell über BLE“, sonst ein Dienst mit Schreib- und Melde-Merkmal.
//
// Optimierungen gegenüber einem einfachen Durchreichen:
//  - eine Anfrage geht in einem Zug: alle Stücke ohne Wartezeit dazwischen, ohne Bestätigung wo der Adapter das kann;
//  - die Stückgröße folgt der ausgehandelten MTU (begrenzt, Standard 20 Byte, im CPS einstellbar und messbar);
//  - doppelt gemeldete Pakete (BlueZ) werden erkannt und verworfen;
//  - das CPS liest über Bluetooth in Blöcken, die sich der Verbindung anpassen (lib/src/cps.dart), und die Firmware
//    wartet auf zerstückelte Anfragen bis zu 600 ms (CPS_STALL_MS).
import 'dart:async';
import 'dart:typed_data';

import 'package:universal_ble/universal_ble.dart';

import 'link.dart';

String _u16(String short) => '0000$short-0000-1000-8000-00805f9b34fb';

final String tdSvc = _u16('ff00'), tdWrite = _u16('ff02'), tdNotify = _u16('ff01');
final String atWrite = _u16('ff22'), atNotify = _u16('ff21');
const Map<int, int> atBaudCodes = {9600: 2, 38400: 5, 57600: 6, 115200: 7};

/// Bekannte Belegungen „serielle Schnittstelle über BLE“: (Dienst, Schreiben, Melden)
final List<(String, String, String)> knownChannels = [
  (tdSvc, tdWrite, tdNotify), // TIDRADIO TD-BL-1
  (_u16('ffe0'), _u16('ffe1'), _u16('ffe1')), // HM-10 / CC254x
  (_u16('ffe0'), _u16('ffe2'), _u16('ffe1')),
  ('6e400001-b5a3-f393-e0a9-e50e24dcca9e', '6e400002-b5a3-f393-e0a9-e50e24dcca9e', '6e400003-b5a3-f393-e0a9-e50e24dcca9e'),
  (_u16('fff0'), _u16('fff2'), _u16('fff1')),
  ('49535343-fe7d-4ae5-8fa9-9fafd205e455', '49535343-8841-43f4-a8d4-ecbe34729bb3', '49535343-1e4d-4bd9-ba61-23c647249616'),
];
const skipServices = {'00001800', '00001801', '0000180a', '0000180f'};
const nameHints = ['TIDRADIO', 'TD-BL', 'BL-1', 'KIT', 'BT-1'];

/// Ein Merkmal, wie der Transport es meldet
class BleChar {
  final String service, uuid;
  final bool write, writeNoResponse, notify;
  BleChar(this.service, this.uuid, {this.write = false, this.writeNoResponse = false, this.notify = false});
}

/// Der Zugriff auf einen BLE-Adapter; im Programm universal_ble, in Tests ein nachgebauter Adapter
abstract class BleTransport {
  String get deviceId;
  Future<void> connect();
  Future<void> disconnect();
  Future<List<BleChar>> characteristics();
  Future<int> requestMtu(int mtu);
  Future<void> subscribe(String service, String char, void Function(Uint8List) onData);
  Future<void> write(String service, String char, Uint8List data, {required bool withoutResponse});
}

class UniversalBleTransport implements BleTransport {
  @override
  final String deviceId;
  final List<StreamSubscription<Uint8List>> _subs = [];
  UniversalBleTransport(this.deviceId);

  @override
  Future<void> connect() => UniversalBle.connect(deviceId, timeout: const Duration(seconds: 20));

  @override
  Future<void> disconnect() async {
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    try {
      await UniversalBle.disconnect(deviceId);
    } catch (_) {}
  }

  @override
  Future<List<BleChar>> characteristics() async {
    final out = <BleChar>[];
    for (final s in await UniversalBle.discoverServices(deviceId)) {
      for (final c in s.characteristics) {
        final p = c.properties;
        out.add(BleChar(s.uuid.toLowerCase(), c.uuid.toLowerCase(),
            write: p.contains(CharacteristicProperty.write),
            writeNoResponse: p.contains(CharacteristicProperty.writeWithoutResponse),
            notify: p.contains(CharacteristicProperty.notify) || p.contains(CharacteristicProperty.indicate)));
      }
    }
    return out;
  }

  @override
  Future<int> requestMtu(int mtu) async {
    try {
      return await UniversalBle.requestMtu(deviceId, mtu);
    } catch (_) {
      return 23;
    }
  }

  @override
  Future<void> subscribe(String service, String char, void Function(Uint8List) onData) async {
    _subs.add(UniversalBle.characteristicValueStream(deviceId, char, serviceId: service).listen(onData));
    await UniversalBle.subscribeNotifications(deviceId, service, char);
  }

  @override
  Future<void> write(String service, String char, Uint8List data, {required bool withoutResponse}) =>
      UniversalBle.write(deviceId, service, char, data, withoutResponse: withoutResponse);
}

/// Ein gefundener Adapter
class BleFound {
  final String id, name;
  final int? rssi;
  BleFound(this.id, this.name, this.rssi);
  bool get likelyAdapter => nameHints.any((h) => name.toUpperCase().contains(h));
}

/// Adapter in der Nähe suchen (Name mit TIDRADIO, TD-BL … zuerst)
Future<List<BleFound>> bleScan({Duration time = const Duration(seconds: 6)}) async {
  final found = <String, BleFound>{};
  final sub = UniversalBle.scanStream.listen((d) {
    final name = d.name ?? d.rawName ?? '';
    found[d.deviceId] = BleFound(d.deviceId, name.isEmpty ? '(ohne Namen)' : name, d.rssi);
  });
  try {
    await UniversalBle.startScan();
    await Future.delayed(time);
  } finally {
    try {
      await UniversalBle.stopScan();
    } catch (_) {}
    await sub.cancel();
  }
  final list = found.values.toList()
    ..sort((a, b) => (b.likelyAdapter ? 1 : 0) - (a.likelyAdapter ? 1 : 0) != 0
        ? (b.likelyAdapter ? 1 : 0) - (a.likelyAdapter ? 1 : 0)
        : (b.rssi ?? -200) - (a.rssi ?? -200));
  return list;
}

/// Bluetooth-Adapter als Byte-Leitung. Anschlussname im CPS: `ble:<Geräte-ID>`
class BleLink extends ByteLink {
  static const prefix = 'ble:';
  final BleTransport t;
  late String _svc, _wr, _nt;
  bool _noResponse = false;
  int chunk = 20;
  int mtu = 23;
  String adapter = '';
  String channel = '';
  bool _dedup = false;
  Uint8List? _last;
  final List<Uint8List> _at = [];
  int rxTotal = 0, txTotal = 0;
  String _atSvc = tdSvc;

  BleLink._(this.t);

  static bool isBle(String port) => port.startsWith(prefix);

  /// Verbinden, TD-BL-1 einrichten (Baudrate), Datenkanal wählen, MTU aushandeln
  static Future<BleLink> open(BleTransport t, {int baud = 115200, int chunk = 20, bool allowNoResponse = true}) async {
    final l = BleLink._(t);
    await l._connect();
    try {
      var chars = await t.characteristics();
      bool has(String u) => chars.any((c) => c.uuid == u);
      if (has(atWrite) && has(atNotify)) {
        await l._setupTidradio(baud);
        chars = await t.characteristics();
      }
      l._chooseChannel(chars, allowNoResponse);
      await t.subscribe(l._svc, l._nt, l._onData);
      l.mtu = await t.requestMtu(247);
      l.chunk = chunk.clamp(20, (l.mtu - 3).clamp(20, 244));
    } catch (_) {
      await t.disconnect();
      rethrow;
    }
    return l;
  }

  Future<void> _connect() async {
    Object? last;
    for (var i = 0; i < 4; i++) {
      try {
        await t.connect();
        return;
      } catch (e) {
        last = e;
        await sleepMs(1500);
      }
    }
    throw StateError('Keine Verbindung zum Bluetooth-Adapter – eingeschaltet, nicht mit einer anderen App '
        'verbunden? ($last)');
  }

  void _chooseChannel(List<BleChar> chars, bool allowNoResponse) {
    BleChar? find(String u) => chars.where((c) => c.uuid == u).firstOrNull;
    for (final (s, w, n) in knownChannels) {
      final wc = find(w), nc = find(n);
      if (wc != null && nc != null && (wc.write || wc.writeNoResponse) && nc.notify) {
        _set(s, wc, n, 'bekannte Belegung', allowNoResponse);
        return;
      }
    }
    for (final w in chars.where((c) => (c.write || c.writeNoResponse) && !skipServices.contains(c.service.substring(0, 8)))) {
      final n = chars.where((c) => c.service == w.service && c.notify).firstOrNull;
      if (n != null) {
        _set(w.service, w, n.uuid, 'automatisch gewählt', allowNoResponse);
        return;
      }
    }
    throw StateError('Dieser Bluetooth-Adapter hat keinen seriellen Datenkanal.');
  }

  void _set(String svc, BleChar w, String n, String why, bool allowNoResponse) {
    _svc = svc;
    _wr = w.uuid;
    _nt = n;
    _noResponse = allowNoResponse && w.writeNoResponse;
    channel = 'Dienst ${svc.substring(4, 8)}, schreiben ${w.uuid.substring(4, 8)}, melden ${n.substring(4, 8)} ($why)';
  }

  // --- TIDRADIO: AT-Kanal des Adapters ---

  Future<String> at(String command, {int waitMs = 2000}) async {
    _at.clear();
    await t.write(_atSvc, atWrite, Uint8List.fromList('$command\r\n'.codeUnits), withoutResponse: false);
    final until = DateTime.now().millisecondsSinceEpoch + waitMs;
    while (DateTime.now().millisecondsSinceEpoch < until) {
      final text = latin(_at.expand((p) => p).toList());
      if (text.contains('OK') || text.contains('ERROR') || (text.startsWith('+') && text.endsWith('\n'))) break;
      await sleepMs(20);
    }
    await sleepMs(150); // doppelte Meldungen abwarten
    var packets = List<Uint8List>.from(_at);
    if (packets.length >= 2 && packets.length.isEven) {
      var doubled = true;
      for (var i = 0; i < packets.length; i += 2) {
        if (!_eq(packets[i], packets[i + 1])) doubled = false;
      }
      if (doubled) {
        _dedup = true;
        packets = [for (var i = 0; i < packets.length; i += 2) packets[i]];
      }
    }
    return latin(packets.expand((p) => p).toList()).trim();
  }


  Future<int?> _adapterBaud() async {
    final m = RegExp(r'BAUD:\s*(\d+)').firstMatch(await at('AT+BAUD?'));
    return m == null ? null : int.parse(m.group(1)!);
  }

  Future<void> _setupTidradio(int baud) async {
    final chars = await t.characteristics();
    _atSvc = chars.firstWhere((c) => c.uuid == atWrite).service;
    await t.subscribe(_atSvc, atNotify, (d) => _at.add(d));
    final name = (await at('AT+NAME?')).replaceAll('+NAME:', '').replaceAll('OK', '').trim();
    var have = await _adapterBaud();
    var note = '';
    if (have != baud && atBaudCodes.containsKey(baud)) {
      await at('AT+BAUD=${atBaudCodes[baud]}');
      try {
        await at('AT+RST', waitMs: 800);
      } catch (_) {} // der Adapter trennt beim Neustart
      await t.disconnect();
      await sleepMs(3000);
      await _connect();
      final c2 = await t.characteristics();
      _atSvc = c2.firstWhere((c) => c.uuid == atWrite).service;
      await t.subscribe(_atSvc, atNotify, (d) => _at.add(d));
      final now = await _adapterBaud();
      if (now != baud) throw StateError('Die Adapter-Baudrate ließ sich nicht auf $baud stellen (meldet $now).');
      note = ', umgestellt von $have';
      have = now;
    }
    adapter = '${name.isEmpty ? 'TIDRADIO' : name}, Adapter-Baudrate $have$note';
  }

  static bool _eq(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _onData(Uint8List d) {
    if (_dedup) {
      if (_last != null && _eq(d, _last!)) {
        _last = null; // zweite Hälfte eines doppelt gelieferten Pakets
        return;
      }
      _last = d;
    }
    rxTotal += d.length;
    received(d);
  }

  /// Eine Anfrage in einem Zug: alle Stücke direkt hintereinander
  @override
  Future<void> write(List<int> data) async {
    final b = Uint8List.fromList(data);
    for (var i = 0; i < b.length; i += chunk) {
      final end = i + chunk < b.length ? i + chunk : b.length;
      try {
        await t.write(_svc, _wr, Uint8List.sublistView(b, i, end), withoutResponse: _noResponse);
      } catch (e) {
        lost = true;
        throw StateError('Bluetooth: Senden fehlgeschlagen ($e)');
      }
    }
    txTotal += b.length;
  }

  String describe() => 'Bluetooth $channel; MTU $mtu, Stücke $chunk Byte, '
      '${_noResponse ? 'ohne' : 'mit'} Bestätigung${adapter.isEmpty ? '' : '; $adapter'}'
      '${_dedup ? ', doppelte Meldungen gefiltert' : ''}';

  @override
  Future<void> close() => t.disconnect();
}

/// Öffnet einen Anschluss: `ble:<ID>` über Bluetooth, sonst seriell (Kabel) oder ein Test-PTY
Future<ByteLink> openLink(String port, {int bleChunk = 20}) async {
  if (BleLink.isBle(port)) {
    return BleLink.open(UniversalBleTransport(port.substring(BleLink.prefix.length)), chunk: bleChunk);
  }
  return SerialLink.open(port);
}
