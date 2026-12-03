// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
//
// Die Verbindung zum Funkgerät über das Programmierkabel (USB-Seriell-Wandler im Kabel, 115200 8N1). Eine Byte-Leitung
// mit Empfangspuffer; IAP-Updater und CPS-Protokoll arbeiten darauf. Für Tests gibt es eine Leitung ohne Hardware.
import 'dart:async';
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

  static List<String> ports() => SerialPort.availablePorts;

  static String describe(String name) {
    try {
      final p = SerialPort(name);
      final d = [p.description, p.manufacturer].whereType<String>().where((s) => s.isNotEmpty).join(' – ');
      p.dispose();
      return d.isEmpty ? name : '$name  ($d)';
    } catch (_) {
      return name;
    }
  }

  static SerialLink open(String name, {int baud = 115200}) {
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
