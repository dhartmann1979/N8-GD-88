// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht

/// Leistungsstufen des GD-88: 100 mW, 500 mW, 1 W, 2,5 W und 5 W (Firmware: boards/gd88/board.c).
///
/// Das Leistungsbyte im Kanal (open-firmware-cps.md, 0x19): 0 = Gerätestandard, 1-10 = qdmrs Skala auf den fünf
/// Stufen (1/2 = 100 mW, 3/4 = 500 mW, 5/6 = 1 W, 7/8 = 2,5 W, 9/10 = 5 W). v26.12b7 schrieb für 50-mW-Zwischenstufen
/// Bytes ab 11 (Stufe n-11); die liest das CPS als die Stufe darunter, weil die Firmware sie sonst als 5 W nähme.
library;

const powerQdmrMw = [100, 100, 500, 500, 1000, 1000, 2500, 2500, 5000, 5000];

/// Alle wählbaren Leistungen in mW, aufsteigend
const powerSteps = [100, 500, 1000, 2500, 5000];

/// Freifunk-Sperre der Firmware (docs/spec/freifunk.md): höchstens so viel auf PMR446 und Freenet, sonst null.
/// [border]: Grenzstreifen (10 km zu Belgien und Polen), dort Freenet höchstens 500 mW (Vfg. 45/2025)
int? freifunkMaxMw(int txHz, {bool border = false}) {
  if (txHz >= 446000000 && txHz <= 446200000) return 500;
  if (txHz >= 149018750 && txHz <= 149118750) return border ? 500 : 1000;
  return null;
}

/// „100 mW“, „2,5 W“, „5 W“
String powerLabel(int mw) {
  if (mw < 1000) return '$mw mW';
  var w = (mw / 1000).toStringAsFixed(2);
  while (w.endsWith('0')) {
    w = w.substring(0, w.length - 1);
  }
  if (w.endsWith('.')) w = w.substring(0, w.length - 1);
  return '${w.replaceAll('.', ',')} W';
}

/// Leistung in mW zum Byte; null = Gerätestandard
int? powerByteToMw(int b) {
  if (b >= 1 && b <= 10) return powerQdmrMw[b - 1];
  if (b < 11) return null;
  final fine = 100 + 50 * (b - 11); // Zwischenstufe aus v26.12b7
  return powerSteps.lastWhere((mw) => mw <= fine, orElse: () => powerSteps.first);
}

/// Byte zu einer Leistung in mW (die nächste Stufe darunter, wenn es keine der fünf ist)
int powerMwToByte(int mw) {
  final step = powerSteps.lastWhere((s) => s <= mw, orElse: () => powerSteps.first);
  return powerQdmrMw.indexOf(step) + 1;
}
