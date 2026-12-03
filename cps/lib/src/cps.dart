// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
//
// Das CPS-Protokoll der N8-Firmware am Programmierkabel (OpenGD77-kompatibel, docs/spec/open-firmware-cps.md 1.2-2.3):
// R lesen, X 1/2/3 Sektor vorbereiten, Daten, festschreiben, C Steuerbefehle. Ein Auftrag ist ein Schreibvorgang;
// das Gerät nimmt ihn nach 3 ms Pause.
import 'dart:typed_data';

import 'codeplug.dart';
import 'link.dart';

class CpsError implements Exception {
  final String message;
  CpsError(this.message);
  @override
  String toString() => message;
}

Uint8List _be(int v, int n) {
  final b = Uint8List(n);
  for (var i = n - 1; i >= 0; i--) {
    b[i] = v & 0xFF;
    v >>= 8;
  }
  return b;
}

class Cps {
  final ByteLink s;
  Cps(this.s);

  Future<Uint8List> _reply(bool Function(Uint8List) done, int timeout) async {
    final t0 = DateTime.now().millisecondsSinceEpoch;
    while (DateTime.now().millisecondsSinceEpoch - t0 < timeout) {
      if (s.lost) throw CpsError('Die Verbindung zum Kabel ist abgerissen.');
      final b = s.buf;
      if (b.isNotEmpty && done(b)) return b;
      await sleepMs(2);
    }
    return s.buf;
  }

  Future<void> _gap() => sleepMs(6); // mehr als 3 ms Ruhe: Auftragsgrenze

  /// Steuerbefehl; Antwort ist ein einzelnes '-' (heißt „erledigt“)
  Future<void> control(List<int> args) async {
    s.clear();
    await s.write([0x43, ...args]);
    await _reply((b) => b.contains(0x2D), 1500);
    s.clear();
    await _gap();
  }

  Future<void> screenLine(int y, String text, {int font = 2}) =>
      control([2, 0, y, font, 1, 0, ...text.codeUnits.take(16), 0]);

  /// Programmiermodus mit Text auf dem Display
  Future<void> begin(String line, {bool writing = false}) async {
    await control([0]);
    await control([1]);
    await screenLine(8, 'N8-GD-88 CPS', font: 3);
    await screenLine(40, line);
    await control([3]);
    await control([6, writing ? 4 : 3]);
    await control([6, 2]); // Einstellungen und VFOs ins Abbild sichern
  }

  Future<void> end({bool reboot = false}) async {
    await control([5]);
    if (reboot) await control([6, 0]);
  }

  /// Funkgerät da? Liest die Geräteinfo (Bereich 9)
  Future<({int radioType, String git, String date})?> info() async {
    s.clear();
    await s.write([0x52, 9, ..._be(0, 4), ..._be(46, 2)]);
    final r = await _reply((b) => b[0] == 0x2D || (b[0] == 0x52 && b.length >= 3 && b.length >= 3 + ((b[1] << 8) | b[2])), 1500);
    s.clear();
    await _gap();
    if (r.length < 3 + 44 || r[0] != 0x52) return null;
    final d = ByteData.sublistView(r, 3);
    String str(int off, int len) => String.fromCharCodes(r.sublist(3 + off, 3 + off + len).takeWhile((c) => c != 0));
    return (radioType: d.getUint32(4, Endian.little), git: str(8, 16), date: str(24, 16));
  }

  /// Lesen (Bereich 1, Flash; Leitungsadresse)
  Future<Uint8List> read(int addr, int len) async {
    for (var attempt = 0; attempt < 3; attempt++) {
      s.clear();
      await s.write([0x52, 1, ..._be(addr, 4), ..._be(len, 2)]);
      final r = await _reply((b) => b[0] == 0x2D || (b.length >= 3 && b.length >= 3 + ((b[1] << 8) | b[2])), 4000);
      s.clear();
      await _gap();
      if (r.length >= 3 && r[0] == 0x52) {
        final n = (r[1] << 8) | r[2];
        if (n == len && r.length >= 3 + n) return Uint8List.fromList(r.sublist(3, 3 + n));
      }
    }
    throw CpsError('Lesen bei 0x${addr.toRadixString(16)} fehlgeschlagen.');
  }

  Future<void> _x(List<int> req, String what) async {
    s.clear();
    await s.write([0x58, ...req]);
    final r = await _reply((b) => b[0] == 0x2D || b.length >= 2, 4000);
    s.clear();
    await _gap();
    if (r.length < 2 || r[0] != 0x58 || r[1] != req[0]) throw CpsError('$what abgelehnt.');
  }

  /// Einen 4-KB-Sektor schreiben: vorbereiten (Gerät liest ihn), Teile hineinschreiben, festschreiben
  Future<void> writeSector(int sector, List<({int addr, Uint8List data})> parts) async {
    await _x([1, ..._be(sector, 3)], 'Sektor 0x${sector.toRadixString(16)} vorbereiten');
    for (final p in parts) {
      for (var off = 0; off < p.data.length; off += 1024) {
        final end = off + 1024 < p.data.length ? off + 1024 : p.data.length;
        await _x([2, ..._be(p.addr + off, 4), ..._be(end - off, 2), ...p.data.sublist(off, end)],
            'Daten bei 0x${(p.addr + off).toRadixString(16)}');
      }
    }
    await _x([3], 'Sektor 0x${sector.toRadixString(16)} festschreiben');
  }

  /// Den ganzen Codeplug lesen. progress(erledigt, gesamt)
  Future<Codeplug> readCodeplug({void Function(int, int)? progress}) async {
    final cp = Codeplug();
    final total = cpRanges.fold<int>(0, (a, r) => a + r.length);
    var done = 0;
    await begin('Lese Codeplug');
    try {
      for (final r in cpRanges) {
        for (var a = r.start; a < r.end; a += 1024) {
          final n = a + 1024 < r.end ? 1024 : r.end - a;
          cp.put(a, await read(a, n));
          done += n;
          progress?.call(done, total);
        }
      }
    } finally {
      await end();
    }
    cp.decode();
    return cp;
  }

  /// Den Codeplug schreiben, Sektor für Sektor, dann speichern und neu starten
  Future<void> writeCodeplug(Codeplug cp, {void Function(int, int)? progress}) async {
    cp.encode();
    // Sektoren mit ihren Teilen aus den Bereichen
    final sectors = <int, List<({int addr, Uint8List data})>>{};
    for (final r in cpRanges) {
      var a = r.start;
      while (a < r.end) {
        final sec = a ~/ 4096, secEnd = (sec + 1) * 4096;
        final e = secEnd < r.end ? secEnd : r.end;
        sectors.putIfAbsent(sec, () => []).add((addr: a, data: cp.get(a, e - a)));
        a = e;
      }
    }
    final keys = sectors.keys.toList()..sort();
    await begin('Schreibe Codeplug', writing: true);
    var ok = false;
    try {
      for (var i = 0; i < keys.length; i++) {
        await writeSector(keys[i], sectors[keys[i]]!);
        progress?.call(i + 1, keys.length);
      }
      ok = true;
    } finally {
      await end(reboot: ok);
    }
  }
}
