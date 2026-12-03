// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
// Der IAP-Updater gegen einen nachgebauten Loader (Protokoll wie site/static/js/flasher/iap.js beschreibt)
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:n8_gd88_cps/src/iap.dart';
import 'package:n8_gd88_cps/src/link.dart';

class FakeLoader extends ByteLink {
  int pagesLeft = -1, sum = 0, pending = 0;
  final List<int> got = [];
  bool corrupt;
  FakeLoader({this.corrupt = false}) {
    Future.delayed(const Duration(milliseconds: 20), () => received('IAP_A\r\nIAPReady\r\n'.codeUnits));
  }
  @override
  Future<void> write(List<int> data) async {
    if (pagesLeft < 0 && data.length == 19 && String.fromCharCodes(data.sublist(0, 5)) == 'Erase') {
      final n = ByteData.sublistView(Uint8List.fromList(data), 15).getUint32(0);
      pagesLeft = n + 1;
      received('V1.0B'.codeUnits);
      Future.delayed(const Duration(milliseconds: 30), () => received('Erase ok'.codeUnits));
      return;
    }
    pending += data.length;
    for (final b in data) {
      sum = (sum + b) & 0xFFFFFFFF;
    }
    got.addAll(data);
    while (pending >= iapPage) {
      pending -= iapPage;
      pagesLeft--;
      if (pagesLeft == 0) {
        final s = corrupt ? sum ^ 1 : sum;
        received([...'ChecksumI'.codeUnits, s >> 24 & 0xFF, s >> 16 & 0xFF, s >> 8 & 0xFF, s & 0xFF]);
      } else {
        received('kyd'.codeUnits);
      }
    }
  }

  @override
  Future<void> close() async {}
}

Uint8List image(int len) {
  final b = Uint8List(len);
  for (var i = 0; i < len; i++) {
    b[i] = (i * 7) & 0xFF;
  }
  b.setRange(0, 4, firstStageHead);
  b.setRange(firstStageSize, firstStageSize + 4, appEntry);
  return b;
}

void main() {
  test('IAP: banner, erase, pages, checksum', () async {
    final f = FakeLoader();
    final iap = Iap(f);
    await iap.waitBanner(2000);
    final img = image(5000);
    var pages = 0;
    final sum = await iap.write(img, onPage: (i, n) => pages = n);
    expect(pages, 3);
    expect(sum, iapPlan(img).sum);
    expect(f.got.sublist(0, img.length), img);
  });

  test('IAP: a wrong checksum is reported', () async {
    final iap = Iap(FakeLoader(corrupt: true));
    await iap.waitBanner(2000);
    expect(() => iap.write(image(6000)), throwsA(isA<IapError>()));
  });

  test('IAP: only install images', () {
    expect(() => checkInstallImage(Uint8List(5000)), throwsA(isA<IapError>()));
    checkInstallImage(image(5000));
  });

  // Zurück zur Original-Firmware: ein rohes Hersteller-Image (beginnt mit 2C 11 01 C0, ohne N8-Reset-Handler)
  Uint8List stockImage(int len) {
    final b = Uint8List(len);
    for (var i = 0; i < len; i++) {
      b[i] = (i * 13 + 5) & 0xFF;
    }
    b.setRange(0, 4, firstStageHead);
    if (len > firstStageSize + 4) b.setRange(firstStageSize, firstStageSize + 4, [0x12, 0x34, 0x56, 0x78]);
    return b;
  }

  test('Original firmware: only raw vendor images, never an N8 file', () {
    checkStockImage(stockImage(400000));
    expect(() => checkStockImage(image(400000)), throwsA(isA<IapError>()), reason: 'N8-Datei');
    expect(() => checkStockImage(Uint8List(400000)), throwsA(isA<IapError>()), reason: 'falscher Anfang');
    expect(() => checkStockImage(stockImage(iapAppMax)), throwsA(isA<IapError>()), reason: 'zu groß');
    expect(() => checkStockImage(stockImage(1000)), throwsA(isA<IapError>()), reason: 'zu klein');
  });

  test('Original firmware: the full flash erases and writes the whole 1 MB area', () async {
    final stock = stockImage(417292);
    final full = fullFlashImage(stock);
    expect(full.length, iapAppMax - 4);
    expect(full.sublist(0, stock.length), stock);
    expect(full.sublist(stock.length).every((b) => b == 0xFF), isTrue);
    final plan = iapPlan(full);
    expect(plan.pages.length, iapAppMax ~/ iapPage, reason: 'genau die 512 Seiten des Bereichs, keine dahinter');
    final f = FakeLoader();
    final iap = Iap(f);
    await iap.waitBanner(2000);
    expect(() => iap.write(full), throwsA(isA<IapError>()), reason: 'als N8-Image abgelehnt');
    final sum = await iap.write(full, stock: true);
    expect(sum, plan.sum);
    expect(f.got.length, iapAppMax);
    expect(f.got.sublist(0, stock.length), stock);
  });
}
