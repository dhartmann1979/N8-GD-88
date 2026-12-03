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
}
