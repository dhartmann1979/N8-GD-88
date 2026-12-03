// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
//
// Die Verbindung zum Funkgerät über das Programmierkabel (USB-Seriell-Wandler im Kabel, 115200 8N1). Eine Byte-Leitung
// mit Empfangspuffer; IAP-Updater und CPS-Protokoll arbeiten darauf. Für Tests gibt es eine Leitung ohne Hardware.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_libserialport/flutter_libserialport.dart';

abstract class ByteLink {
  final BytesBuilder _buf = BytesBuilder(copy: true);
  bool lost = false;

  Uint8List get buf => _buf.toBytes();
  int get length => _buf.length;
  void clear() => _buf.clear();

  /// Die ersten n Bytes aus dem Puffer nehmen
  Uint8List take(int n) {
    final all = _buf.toBytes();
    _buf.clear();
    if (n < all.length) _buf.add(all.sublist(n));
    return Uint8List.sublistView(all, 0, n < all.length ? n : all.length);
  }

  void received(List<int> data) => _buf.add(data);
  Future<void> write(List<int> data);
  Future<void> close();
}

/// Ein serieller Port (Programmierkabel)
class SerialLink extends ByteLink {
  final SerialPort port;
  SerialPortReader? _reader;
  StreamSubscription<Uint8List>? _sub;

  SerialLink._(this.port);

  /// Die seriellen Ports; N8_EXTRA_PORTS (durch : getrennt) fügt weitere hinzu, z. B. ein socat-PTY zum
  /// CPS-Simulator der Firmware (tests/host/cpsSim) für Tests ohne Funkgerät
  static List<String> ports() => [...SerialPort.availablePorts, ..._extra];

  static String describe(String name) {
    if (_extra.contains(name)) return '$name  (Simulator / PTY)';
    try {
      final p = SerialPort(name);
      final d = [p.description, p.manufacturer].whereType<String>().where((s) => s.isNotEmpty).join(' – ');
      p.dispose();
      return d.isEmpty ? name : '$name  ($d)';
    } catch (_) {
      return name;
    }
  }

  static List<String> get _extra =>
      (Platform.environment['N8_EXTRA_PORTS'] ?? '').split(':').where((p) => p.isNotEmpty).toList();

  /// Öffnet den Port; ein N8_EXTRA_PORTS-Eintrag (ein PTY, schon roh eingestellt) wird als Datei geöffnet
  static ByteLink open(String name, {int baud = 115200}) {
    if (_extra.contains(name)) return PtyLink.open(name);
    return openSerial(name, baud: baud);
  }

  static SerialLink openSerial(String name, {int baud = 115200}) {
    final port = SerialPort(name);
    if (!port.openReadWrite()) {
      final e = SerialPort.lastError;
      port.dispose();
      throw StateError('Port $name lässt sich nicht öffnen: ${e?.message ?? 'unbekannter Fehler'}');
    }
    final cfg = SerialPortConfig()
      ..baudRate = baud
      ..bits = 8
      ..parity = SerialPortParity.none
      ..stopBits = 1
      ..setFlowControl(SerialPortFlowControl.none);
    port.config = cfg;
    final link = SerialLink._(port);
    link._reader = SerialPortReader(port);
    link._sub = link._reader!.stream.listen(link.received, onError: (_) => link.lost = true, onDone: () => link.lost = true);
    return link;
  }

  @override
  Future<void> write(List<int> data) async {
    final bytes = Uint8List.fromList(data);
    var off = 0;
    while (off < bytes.length) {
      final n = port.write(Uint8List.sublistView(bytes, off), timeout: 2000);
      if (n <= 0) {
        lost = true;
        throw StateError('Schreiben auf ${port.name} fehlgeschlagen');
      }
      off += n;
    }
    port.drain();
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    _reader?.close();
    if (port.isOpen) port.close();
    port.dispose();
  }
}

Future<void> sleepMs(int ms) => Future.delayed(Duration(milliseconds: ms));

String latin(List<int> b) => String.fromCharCodes(b);

/// Ein PTY als Byte-Leitung (z. B. socat zum CPS-Simulator der Firmware)
class PtyLink extends ByteLink {
  final RandomAccessFile out;
  final StreamSubscription<List<int>> _sub;
  PtyLink._(this.out, this._sub);

  // Ein Lesevorgang auf einem Terminal lässt sich nicht abbrechen: die Leitung bleibt offen und wird wiederverwendet
  static final Map<String, PtyLink> _open = {};

  static PtyLink open(String path) {
    final had = _open[path];
    if (had != null && !had.lost) return had..clear();
    final out = File(path).openSync(mode: FileMode.writeOnly);
    late PtyLink link;
    final sub = File(path).openRead().listen((d) => link.received(d), onDone: () => link.lost = true, onError: (_) => link.lost = true);
    link = PtyLink._(out, sub);
    return _open[path] = link;
  }

  @override
  Future<void> write(List<int> data) async {
    out.writeFromSync(data); // kein flush: fsync gibt es auf einem Terminal nicht
  }

  @override
  Future<void> close() async => clear();

  Future<void> dispose() async {
    _open.removeWhere((_, l) => l == this);
    await _sub.cancel();
    out.closeSync();
  }
}
