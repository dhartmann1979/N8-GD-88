// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht

/// Leistungsstufen des GD-88: 100 mW bis 5 W in 50-mW-Schritten (Firmware: boards/gd88/board.c).
///
/// Das Leistungsbyte im Kanal (open-firmware-cps.md, 0x19): 0 = Gerätestandard, 1-10 = qdmrs Skala auf den
/// gemessenen Stufen (1/2 = 100 mW, 3/4 = 500 mW, 5/6 = 1 W, 7/8 = 2,5 W, 9/10 = 5 W), ab 11 die Stufe n-11 genau.
library;

const powerMinMw = 100, powerMaxMw = 5000, powerStepMw = 50;
const powerQdmrMw = [100, 100, 500, 500, 1000, 1000, 2500, 2500, 5000, 5000];

/// Alle wählbaren Leistungen in mW, aufsteigend
List<int> get powerSteps => [for (var mw = powerMinMw; mw <= powerMaxMw; mw += powerStepMw) mw];

/// „100 mW“, „1,05 W“, „5 W“
String powerLabel(int mw) {
  if (mw < 1000) return '$mw mW';
  var w = (mw / 1000).toStringAsFixed(2);
  while (w.endsWith('0')) {
    w = w.substring(0, w.length - 1);
  }
  if (w.endsWith('.')) w = w.substring(0, w.length - 1);
  return '${w.replaceAll('.', ',')} W';
}

/// Leistung in mW zum Byte; null = Gerätestandard oder unbekannt
int? powerByteToMw(int b) {
  if (b >= 1 && b <= 10) return powerQdmrMw[b - 1];
  final mw = powerMinMw + powerStepMw * (b - 11);
  return b >= 11 && mw <= powerMaxMw ? mw : null;
}

/// Byte zu einer Leistung in mW; die gemessenen Stufen behalten ihr qdmr-Byte, damit ältere Firmware sie versteht
int powerMwToByte(int mw) {
  final i = powerQdmrMw.indexOf(mw);
  if (i >= 0) return i + 1;
  final c = mw.clamp(powerMinMw, powerMaxMw);
  return 11 + (c - powerMinMw) ~/ powerStepMw;
}
