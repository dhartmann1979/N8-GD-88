// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
//
// Das CPS-Protokoll der N8-Firmware am Programmierkabel (OpenGD77-kompatibel, docs/spec/open-firmware-cps.md 1.2-2.3):
// R lesen, X 1/2/3 Sektor vorbereiten, Daten, festschreiben, C Steuerbefehle. Ein Auftrag ist ein Schreibvorgang;
// das Gerät nimmt ihn nach 3 ms Pause.
import 'dart:typed_data';

import 'ble.dart';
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

  /// Über Bluetooth (TD-BL-1 u. a.): kleinere Stücke, längere Wartezeiten, Leseblöcke passen sich an
  final bool slow;
  int readBlock;
  final int writePiece;
  int get _timeout => slow ? 8000 : 4000;

  Cps(this.s)
      : slow = s is BleLink,
        readBlock = s is BleLink ? 256 : 1024,
        writePiece = s is BleLink ? 256 : 1024;

  /// Lese-Statistik der letzten Übertragung (für die Anzeige)
  int retries = 0;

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
    await _reply((b) => b.contains(0x2D), slow ? 3000 : 1500);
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
    final r = await _reply((b) => b[0] == 0x2D || (b[0] == 0x52 && b.length >= 3 && b.length >= 3 + ((b[1] << 8) | b[2])), slow ? 4000 : 1500);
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
      final r = await _reply((b) => b[0] == 0x2D || (b.length >= 3 && b.length >= 3 + ((b[1] << 8) | b[2])), _timeout);
      s.clear();
      await _gap();
      if (r.length >= 3 && r[0] == 0x52) {
        final n = (r[1] << 8) | r[2];
        if (n == len && r.length >= 3 + n) return Uint8List.fromList(r.sublist(3, 3 + n));
      }
      retries++;
      if (slow) await sleepMs(300); // Reste einer abgebrochenen Antwort abklingen lassen
    }
    throw CpsError('Lesen bei 0x${addr.toRadixString(16)} fehlgeschlagen.');
  }

  Future<void> _x(List<int> req, String what) async {
    s.clear();
    await s.write([0x58, ...req]);
    final r = await _reply((b) => b[0] == 0x2D || b.length >= 2, _timeout);
    s.clear();
    await _gap();
    if (r.length < 2 || r[0] != 0x58 || r[1] != req[0]) throw CpsError('$what abgelehnt.');
  }

  /// Einen 4-KB-Sektor schreiben: vorbereiten (Gerät liest ihn), Teile hineinschreiben, festschreiben
  Future<void> writeSector(int sector, List<({int addr, Uint8List data})> parts) async {
    await _x([1, ..._be(sector, 3)], 'Sektor 0x${sector.toRadixString(16)} vorbereiten');
    for (final p in parts) {
      for (var off = 0; off < p.data.length; off += writePiece) {
        final end = off + writePiece < p.data.length ? off + writePiece : p.data.length;
        await _x([2, ..._be(p.addr + off, 4), ..._be(end - off, 2), ...p.data.sublist(off, end)],
            'Daten bei 0x${(p.addr + off).toRadixString(16)}');
      }
    }
    await _x([3], 'Sektor 0x${sector.toRadixString(16)} festschreiben');
  }

  int _okStreak = 0;

  /// Lesen mit anpassender Blockgröße: über Bluetooth wächst der Block nach fehlerfreien Lesevorgängen (bis 2048) und
  /// schrumpft nach einem Fehler (bis 64), damit der Puffer des Adapters nicht überläuft
  Future<Uint8List> readAdaptive(int addr, int len) async {
    if (!slow) return read(addr, len);
    var at = addr;
    final out = BytesBuilder(copy: false);
    while (at < addr + len) {
      final n = (addr + len - at) < readBlock ? addr + len - at : readBlock;
      try {
        out.add(await read(at, n));
        at += n;
        if (++_okStreak >= 6 && readBlock < 2048) {
          readBlock *= 2;
          _okStreak = 0;
        }
      } on CpsError {
        _okStreak = 0;
        retries++;
        if (readBlock <= 64) rethrow;
        readBlock ~/= 2;
      }
    }
    return out.toBytes();
  }

  /// Verbindungstest: liest [bytes] Byte des Codeplugs und misst Dauer, Wiederholungen und erreichte Blockgröße
  Future<({int bytes, int ms, int retries, int block})> speedTest({int bytes = 8192}) async {
    retries = 0;
    await begin('Verbindungstest');
    final sw = Stopwatch()..start();
    try {
      await readAdaptive(cpRanges.first.start, bytes);
    } finally {
      sw.stop();
      await end();
    }
    return (bytes: bytes, ms: sw.elapsedMilliseconds, retries: retries, block: readBlock);
  }

  /// Den ganzen Codeplug lesen. progress(erledigt, gesamt)
  Future<Codeplug> readCodeplug({void Function(int, int)? progress}) async {
    final cp = Codeplug();
    final total = cpRanges.fold<int>(0, (a, r) => a + r.length);
    var done = 0;
    await begin('Lese Codeplug');
    try {
      for (final r in cpRanges) {
        var a = r.start;
        while (a < r.end) {
          final n = a + readBlock < r.end ? readBlock : r.end - a;
          cp.put(a, await readAdaptive(a, n));
          a += n;
          done += n;
          progress?.call(done, total);
        }
      }
    } finally {
      await end();
    }
    cp.decode();
    cp.snapshot();
    return cp;
  }

  // Kennung des Geräts: Rufzeichen, DMR-ID und Startzeilen (Leitungsadresse 0x80, 128 Byte)
  static const int _idAddr = 0x80, _idLen = 128;

  /// Ob im Gerät noch der Codeplug steht, der gelesen wurde (sonst alles schreiben)
  Future<bool> _sameRadio(Codeplug cp) async {
    final old = cp.snapGet(_idAddr, _idLen);
    if (old == null) return false;
    try {
      final now = await readAdaptive(_idAddr, _idLen);
      if (now.length != _idLen) return false;
      for (var i = 0; i < _idLen; i++) {
        if (now[i] != old[i]) return false;
      }
      return true;
    } on CpsError {
      return false;
    }
  }

  /// Die DMR-ID-Datenbank schreiben (open-firmware-cps.md 7.5): Bereich 1 ab [a1Addr], Bereich 2 ab [a2Addr],
  /// je auf 4-KB-Sektoren verteilt. Beim Schließen liest das Funkgerät die Datenbank neu.
  Future<void> writeBlobs(String line, List<({int addr, Uint8List data})> blobs, {void Function(int, int)? progress}) async {
    final sectors = <int, List<({int addr, Uint8List data})>>{};
    for (final b in blobs) {
      var a = b.addr;
      final endAddr = b.addr + b.data.length;
      while (a < endAddr) {
        final sec = a ~/ 4096, secEnd = (sec + 1) * 4096;
        final e = secEnd < endAddr ? secEnd : endAddr;
        sectors.putIfAbsent(sec, () => []).add((addr: a, data: Uint8List.sublistView(b.data, a - b.addr, e - b.addr)));
        a = e;
      }
    }
    final keys = sectors.keys.toList()..sort();
    await begin(line, writing: true);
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

  /// Den Codeplug schreiben, Sektor für Sektor, dann speichern und neu starten
  /// [onlyChanged]: nur Sektoren schreiben, die sich seit dem Lesen geändert haben (Standard über Bluetooth).
  /// Vorher wird die Gerätekennung zurückgelesen; passt sie nicht, wird alles geschrieben.
  /// [skipped] meldet die Zahl übersprungener Sektoren.
  Future<void> writeCodeplug(Codeplug cp,
      {void Function(int, int)? progress, bool? onlyChanged, void Function(int skipped, int total)? skipped}) async {
    final diff = (onlyChanged ?? slow) && cp.hasSnapshot;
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
    var keys = sectors.keys.toList()..sort();
    await begin('Schreibe Codeplug', writing: true);
    var ok = false;
    try {
      final all = keys.length;
      if (diff && await _sameRadio(cp)) {
        keys = [for (final k in keys) if (!sectors[k]!.every((p) => cp.unchanged(p.addr, p.data.length))) k];
      }
      skipped?.call(all - keys.length, all);
      for (var i = 0; i < keys.length; i++) {
        await writeSector(keys[i], sectors[keys[i]]!);
        progress?.call(i + 1, keys.length);
      }
      ok = true;
    } finally {
      await end(reboot: ok);
    }
    cp.snapshot();
  }
}
