// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
//
// Der Update-Modus des Herstellers (IAP) am Programmierkabel: obere Seitentaste P2 halten und das GD-88 einschalten,
// oben steht dann „IAP_A“ (Hauptchip). Langer Druck auf P2 wechselt zu „IAP_B“ (zweiter Empfänger). Eine Dart-Umsetzung
// von site/static/js/flasher/iap.js (RadioFoundry, MIT):
//   Banner      der Loader meldet sich mit „IAPReady“
//   Erase       "Erase      " + u32 BE 0 + u32 BE N (N = Länge / 2048); Antwort Version, ~1,5 s später „Erase ok“
//   Seiten      N + 1 Seiten zu 2048 Bytes (letzte mit 0xFF aufgefüllt), jede wird bestätigt
//   ChecksumI   + u32 BE Summe aller gesendeten Bytes; danach startet der Loader die Anwendung
import 'dart:typed_data';

import 'link.dart';

class IapError implements Exception {
  final String message;
  IapError(this.message);
  @override
  String toString() => message;
}

const int iapPage = 2048;
const int iapAppMax = 0x0310C000 - 0x0300C000;

/// Die erste Stufe von RadioFoundry (board.mk BOOT_SIZE, BOOT_SIGNATURE): jedes Image beginnt damit
const int firstStageSize = 0x1000;
const List<int> firstStageHead = [0x2C, 0x11, 0x01, 0xC0];

/// Der Reset-Handler der Anwendung direkt nach der ersten Stufe (psrclr ie)
const List<int> appEntry = [0x80, 0xC0, 0x20, 0x70];

Uint8List _be32(int v) => Uint8List(4)..buffer.asByteData().setUint32(0, v & 0xFFFFFFFF, Endian.big);

Uint8List erasePacket(int n) => Uint8List.fromList([...'Erase      '.codeUnits, ..._be32(0), ..._be32(n)]);
Uint8List readPacket(int addr, int pages) => Uint8List.fromList([...'Flash Read '.codeUnits, ..._be32(addr), ..._be32(pages)]);

/// Das Image als Seiten und Summe
({int n, List<Uint8List> pages, int sum}) iapPlan(Uint8List image) {
  if (image.isEmpty || image.length > iapAppMax) {
    throw IapError('Das Image hat ${image.length} Bytes, erlaubt sind 1 bis $iapAppMax.');
  }
  final n = image.length ~/ iapPage;
  final pages = <Uint8List>[];
  var sum = 0;
  for (var i = 0; i <= n; i++) {
    final p = Uint8List(iapPage)..fillRange(0, iapPage, 0xFF);
    final end = (i + 1) * iapPage < image.length ? (i + 1) * iapPage : image.length;
    if (i * iapPage < end) p.setRange(0, end - i * iapPage, image, i * iapPage);
    for (final b in p) {
      sum = (sum + b) & 0xFFFFFFFF;
    }
    pages.add(p);
  }
  return (n: n, pages: pages, sum: sum);
}

/// Der 0xFF-Schwanz wird nicht geschrieben (auf ganze Worte gerundet)
Uint8List trimTail(Uint8List data) {
  var end = data.length;
  while (end > iapPage && data[end - 1] == 0xFF) {
    end--;
  }
  final n = (end + 3) & ~3;
  return Uint8List.sublistView(data, 0, n < data.length ? n : data.length);
}

/// Ein Install-Image: erste Stufe, dann die Anwendung mit ihrem Reset-Handler
void checkInstallImage(Uint8List image) {
  if (image.length <= firstStageSize) {
    throw IapError('Diese Datei enthält nur die erste Stufe, kein Install-Image.');
  }
  for (var i = 0; i < 4; i++) {
    if (image[i] != firstStageHead[i]) throw IapError('Das ist kein N8-GD-88-Install-Image (falscher Anfang).');
    if (image[firstStageSize + i] != appEntry[i]) {
      throw IapError('Die Anwendung nach der ersten Stufe beginnt nicht mit dem Reset-Handler.');
    }
  }
}

/// Eine Original-Firmware des Herstellers (A- oder B-Datei): ein rohes Image ab 0x0300C000, das mit dem Einsprung der
/// Hersteller-Anwendung beginnt (2C 11 01 C0). Keine N8-Datei (die hat nach der ersten Stufe den Reset-Handler)
void checkStockImage(Uint8List image) {
  if (image.length < 4 * iapPage || image.length > iapAppMax - 4) {
    throw IapError('Die Datei hat ${image.length} Bytes. Eine Original-Firmware hat zwischen ${4 * iapPage} und '
        '${iapAppMax - 4} Bytes.');
  }
  for (var i = 0; i < 4; i++) {
    if (image[i] != firstStageHead[i]) {
      throw IapError('Das ist keine Original-Firmware des GD-88 (falscher Anfang). Nimm die A- oder B-Datei aus dem '
          'Firmware-Paket von radioddity.com, kein ZIP.');
    }
  }
  var n8 = image.length > firstStageSize + 4;
  for (var i = 0; n8 && i < 4; i++) {
    n8 = image[firstStageSize + i] == appEntry[i];
  }
  if (n8) throw IapError('Das ist eine N8-GD-88-Datei, keine Original-Firmware.');
}

/// Voller Flash: der ganze Anwendungsbereich (1 MB ab 0x0300C000) wird gelöscht und beschrieben, die Datei mit 0xFF
/// aufgefüllt. So bleibt nichts von einer vorigen Firmware stehen, auch nicht der Codec-Bereich. Loader, Panel-Eintrag
/// und Kalibrierung liegen dahinter und bleiben, wie sie sind
Uint8List fullFlashImage(Uint8List stock) {
  checkStockImage(stock);
  final out = Uint8List(iapAppMax - 4)..fillRange(0, iapAppMax - 4, 0xFF);
  out.setRange(0, stock.length, stock);
  return out;
}

int _sumAt(String t, int k) =>
    ((t.codeUnitAt(k) << 24) | (t.codeUnitAt(k + 1) << 16) | (t.codeUnitAt(k + 2) << 8) | t.codeUnitAt(k + 3)) &
    0xFFFFFFFF;

class Iap {
  final ByteLink s;
  final void Function(String) log;
  Iap(this.s, {this.log = _noLog});
  static void _noLog(String _) {}

  String text() => latin(s.buf);

  /// Alles Empfangene, bis done(text) gilt und quiet ms nichts mehr kommt, oder timeout ms insgesamt
  Future<String> until(bool Function(String) done, int timeout, {int quiet = 150}) async {
    final t0 = DateTime.now().millisecondsSinceEpoch;
    var last = t0, n = s.length;
    for (;;) {
      if (s.lost) throw IapError('Die Verbindung zum Kabel ist abgerissen.');
      final now = DateTime.now().millisecondsSinceEpoch;
      if (s.length != n) {
        n = s.length;
        last = now;
      } else if ((done(text()) && now - last > quiet) || now - t0 > timeout) {
        return text();
      }
      await sleepMs(2);
    }
  }

  /// Auf das Banner des Loaders warten („IAPReady“)
  Future<void> waitBanner(int timeout, {bool Function()? stop}) async {
    s.clear();
    final until0 = DateTime.now().millisecondsSinceEpoch + timeout;
    while (DateTime.now().millisecondsSinceEpoch < until0) {
      if (stop?.call() ?? false) throw IapError('Abgebrochen.');
      if (text().contains('IAPReady')) {
        await until((_) => false, 400);
        s.clear();
        return;
      }
      if (s.length > 4096) s.take(s.length - 64);
      await sleepMs(20);
    }
    throw IapError('Das Funkgerät hat den Update-Modus nicht gemeldet.');
  }

  /// Antwortet der Loader gerade? Fragt eine Seite eines Lesevorgangs an (ändert nichts) und beendet ihn sauber.
  /// Liefert die Loader-Version oder null, wenn niemand antwortet.
  Future<String?> probe({int timeout = 1500}) async {
    s.clear();
    await s.write(readPacket(0, 1));
    final loader = RegExp(r'Read_\w+_V\d+\.\d+[A-Z]?|ChecksumR|IAPReady');
    final t = await until((t) => loader.hasMatch(t), timeout);
    if (!loader.hasMatch(t)) return null;
    final v = RegExp(r'Read_\w+_V\d+\.\d+[A-Z]?').firstMatch(t)?.group(0);
    if (v != null && !t.contains('IAPReady')) await _endRead(timeout);
    s.clear();
    return v ?? 'IAP';
  }

  Future<void> _endRead(int timeout) async {
    s.clear();
    for (var k = 0; k < 4 && !RegExp(r'ChecksumR[\s\S]{4}').hasMatch(text()); k++) {
      final n = s.length;
      await s.write('Read'.codeUnits);
      await until((t) => RegExp(r'ChecksumR[\s\S]{4}').hasMatch(t) || t.length >= n + iapPage, timeout, quiet: 50);
    }
    await until((_) => true, 300, quiet: 100);
    s.clear();
  }

  /// Löschen und Schreiben. onPage(i, gesamt). Liefert die Prüfsumme, die das Gerät gemeldet hat
  /// [stock]: eine Original-Firmware (fullFlashImage) statt eines N8-Install-Images
  Future<int> write(Uint8List image,
      {void Function(int, int)? onPage, void Function(String)? onPhase, bool Function()? stop,
      int eraseTimeout = 60000, int pageTimeout = 10000, bool stock = false}) async {
    if (stock) {
      checkStockImage(image);
    } else {
      checkInstallImage(image);
    }
    final plan = iapPlan(image);
    onPhase?.call('erase');
    s.clear();
    await s.write(erasePacket(plan.n));
    final er = await until((t) => t.contains('ok'), eraseTimeout);
    if (!er.contains('ok')) throw IapError('Das Funkgerät hat das Löschen nicht bestätigt.');
    onPhase?.call('write');
    var sent = 0;
    var reply = '';
    for (var i = 0; i < plan.pages.length; i++) {
      if (stop?.call() ?? false) throw IapError('Abgebrochen.');
      s.clear();
      await s.write(plan.pages[i]);
      for (final b in plan.pages[i]) {
        sent = (sent + b) & 0xFFFFFFFF;
      }
      final last = i == plan.pages.length - 1;
      reply = await until(
          last
              ? (t) => RegExp(r'ChecksumI[\s\S]{4}').hasMatch(t)
              : (t) => (t.contains('Write') || t.contains('d')) && !t.contains('ok'),
          pageTimeout,
          quiet: 50);
      onPage?.call(i + 1, plan.pages.length);
      if (last) break;
      if (reply.isEmpty) throw IapError('Das Funkgerät antwortet nicht mehr (Teil ${i + 1}).');
      if (!(reply.contains('Write') || reply.contains('d')) || reply.contains('ok')) {
        throw IapError('Unerwartete Antwort bei Teil ${i + 1}.');
      }
    }
    final k = reply.indexOf('ChecksumI');
    if (k < 0 || reply.length < k + 13) throw IapError('Nach der letzten Seite kam keine Prüfsumme.');
    final theirs = _sumAt(reply, k + 9);
    if (theirs != sent) {
      throw IapError('Prüfsumme des Geräts 0x${theirs.toRadixString(16)} passt nicht zur Datei '
          '0x${sent.toRadixString(16)}: bitte erneut installieren.');
    }
    if (sent != plan.sum) throw IapError('Interner Prüfsummenfehler.');
    return theirs;
  }
}
