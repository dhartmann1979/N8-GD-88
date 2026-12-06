// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
//
// Das Codeplug-Abbild, wie die N8-Firmware (RadioFoundry) es über das Programmierkabel zeigt: das OpenGD77-kompatible
// Format nach docs/spec/open-firmware-cps.md, Abschnitt 7 (STM32-/HR_C7000-Adressen). Unbekannte Bytes bleiben, wie
// sie gelesen wurden.
import 'dart:typed_data';
import 'kv.dart';
import 'power.dart';

/// Bereiche, die gelesen und geschrieben werden (Adressen auf der Leitung, Speicherbereich 1 „Flash“)
class CpRange {
  final String name;
  final int start, end;
  const CpRange(this.name, this.start, this.end);
  int get length => end - start;
}

const int flashOffset = 0x20000; // „128-KB-Versatz“ der STM32-Familie
const List<CpRange> cpRanges = [
  CpRange('Allgemein, Kanäle 1-128', 0x0080, 0x6060),
  CpRange('Startbild, VFO, Zonen', 0x7500, 0xB000),
  // Der Einstellungsbereich (kv.dart): ein eigener Sektor. Ein ungültiger oder leerer überschreibt im Funkgerät nichts
  CpRange('Grundeinstellungen', kvAddr, kvAddr + kvSize),
  CpRange('Kanäle 129-1024, Kontakte, RX-Gruppen', 0x7B000 + flashOffset, 0x8EE60 + flashOffset),
];

const int maxAprs = 8, aprsBase = 0x1588, aprsSize = 0x40, aprsMagic = 0x4153;
const int maxChannels = 1024, maxZones = 68, zoneSize = 80, maxContacts = 1024, maxGroups = 76, groupSize = 32;

int _bcdToInt(List<int> bytesBigEndian) {
  var v = 0;
  for (final b in bytesBigEndian) {
    final hi = b >> 4, lo = b & 15;
    if (hi > 9 || lo > 9) return 0;
    v = v * 100 + hi * 10 + lo;
  }
  return v;
}

List<int> _intToBcd(int v, int bytes) {
  final out = List<int>.filled(bytes, 0);
  for (var i = bytes - 1; i >= 0; i--) {
    final two = v % 100;
    v ~/= 100;
    out[i] = ((two ~/ 10) << 4) | (two % 10);
  }
  return out;
}

String _name(Uint8List b, int off, int len) {
  final s = StringBuffer();
  for (var i = 0; i < len; i++) {
    final c = b[off + i];
    if (c == 0xFF || c == 0) break;
    s.writeCharCode(c);
  }
  return s.toString();
}

void _putName(Uint8List b, int off, int len, String name) {
  for (var i = 0; i < len; i++) {
    b[off + i] = i < name.length ? (name.codeUnitAt(i) <= 0xFF ? name.codeUnitAt(i) : 0x3F) : 0xFF;
  }
}

/// Frequenz in Hz aus BCD (10-Hz-Einheiten, als LE-Wort)
int _freq(Uint8List b, int off) => _bcdToInt([b[off + 3], b[off + 2], b[off + 1], b[off]]) * 10;
void _putFreq(Uint8List b, int off, int hz) {
  final bcd = _intToBcd(hz ~/ 10, 4);
  b[off] = bcd[3];
  b[off + 1] = bcd[2];
  b[off + 2] = bcd[1];
  b[off + 3] = bcd[0];
}

/// CTCSS/DCS: "" keiner, "88.5" CTCSS, "D023N" / "D023I" DCS
String toneText(int v) {
  if (v == 0xFFFF || v == 0) return '';
  if (v & 0x8000 != 0) {
    return 'D${(v & 0x1FF).toRadixString(16).padLeft(3, '0')}${v & 0x4000 != 0 ? 'I' : 'N'}';
  }
  final t = _bcdToInt([v >> 8, v & 0xFF]);
  return '${t ~/ 10}.${t % 10}';
}

int toneValue(String s) {
  s = s.trim().toUpperCase().replaceAll(',', '.');
  if (s.isEmpty) return 0xFFFF;
  if (s.startsWith('D')) {
    final inv = s.endsWith('I');
    final digits = s.substring(1).replaceAll(RegExp(r'[NI]$'), '');
    final code = int.tryParse(digits, radix: 16) ?? 0;
    return 0x8000 | (inv ? 0x4000 : 0) | (code & 0x1FF);
  }
  final tenth = ((double.tryParse(s) ?? 0) * 10).round();
  final bcd = _intToBcd(tenth, 2);
  return (bcd[0] << 8) | bcd[1];
}

class Channel {
  int number; // 1..1024
  String name;
  int rxHz, txHz;
  bool dmr;
  int power; // Leistungsbyte: 0 = Gerätestandard, sonst power.dart
  String rxTone, txTone;
  int colorCode, timeslot; // 1 oder 2
  int txContact, rxGroup; // 1-basiert, 0 keiner
  bool rxOnly, wide, scanSkip;
  int squelch; // 0 Gerätestandard
  bool posTs1, posTs2; // eigene Position in DMR-Rufen auf TS1/TS2 (GPS-Info in-band; Byte 0x30, „APRS“-Bit)
  int aprsConfig; // APRS-Konfiguration 1..8, 0 keine
  Uint8List raw; // die 56 Bytes, wie gelesen (unbekannte Felder bleiben)

  Channel(this.number, this.raw,
      {this.name = '', this.rxHz = 0, this.txHz = 0, this.dmr = false, this.power = 0, this.rxTone = '',
      this.txTone = '', this.colorCode = 1, this.timeslot = 1, this.txContact = 0, this.rxGroup = 0,
      this.rxOnly = false, this.wide = false, this.scanSkip = false, this.squelch = 0, this.posTs1 = false,
      this.posTs2 = false, this.aprsConfig = 0});

  factory Channel.blank(int number) {
    final raw = Uint8List(56)..fillRange(0, 56, 0xFF);
    // Felder, die eine leere Vorlage braucht (wie die CPS sie schreibt)
    raw.fillRange(0x18, 0x38, 0);
    raw[0x20] = raw[0x21] = raw[0x22] = raw[0x23] = 0xFF;
    raw[0x27] = 0x00;
    raw[0x28] = 0x16;
    raw[0x29] = 0x00;
    raw[0x2A] = 0x00;
    return Channel(number, raw);
  }

  factory Channel.decode(int number, Uint8List b) {
    final rxt = b[0x20] | (b[0x21] << 8), txt = b[0x22] | (b[0x23] << 8);
    return Channel(number, Uint8List.fromList(b),
        name: _name(b, 0, 16),
        rxHz: _freq(b, 0x10),
        txHz: _freq(b, 0x14),
        dmr: b[0x18] == 1,
        // Bytes ab 11 (Zwischenstufen aus v26.12b7) werden zur Stufe darunter
        power: powerByteToMw(b[0x19]) == null ? 0 : (b[0x19] <= 10 ? b[0x19] : powerMwToByte(powerByteToMw(b[0x19])!)),
        rxTone: toneText(rxt),
        txTone: toneText(txt),
        colorCode: b[0x2C] & 15,
        timeslot: (b[0x31] & 0x40) != 0 ? 2 : 1,
        txContact: b[0x2E] | (b[0x2F] << 8),
        rxGroup: b[0x2B],
        rxOnly: (b[0x33] & 0x04) != 0,
        wide: (b[0x33] & 0x02) != 0,
        scanSkip: (b[0x33] & 0x30) != 0,
        squelch: b[0x37] > 21 ? 0 : b[0x37],
        posTs1: b[0x30] != 0xFF && (b[0x30] & 0x01) != 0,
        posTs2: b[0x30] != 0xFF && (b[0x30] & 0x04) != 0,
        aprsConfig: b[0x2D] > maxAprs ? 0 : b[0x2D]);
  }

  Uint8List encode() {
    final b = Uint8List.fromList(raw);
    _putName(b, 0, 16, name);
    _putFreq(b, 0x10, rxHz);
    _putFreq(b, 0x14, txHz);
    b[0x18] = dmr ? 1 : 0;
    b[0x19] = power;
    final rt = toneValue(rxTone), tt = toneValue(txTone);
    b[0x20] = rt & 0xFF;
    b[0x21] = rt >> 8;
    b[0x22] = tt & 0xFF;
    b[0x23] = tt >> 8;
    b[0x2B] = rxGroup;
    b[0x2C] = colorCode & 15;
    b[0x2E] = txContact & 0xFF;
    b[0x2F] = txContact >> 8;
    b[0x31] = timeslot == 2 ? (b[0x31] | 0x40) : (b[0x31] & ~0x40);
    var f4 = b[0x33] & ~(0x04 | 0x02 | 0x30);
    if (rxOnly) f4 |= 0x04;
    if (wide) f4 |= 0x02;
    if (scanSkip) f4 |= 0x30;
    b[0x33] = f4;
    b[0x37] = squelch;
    // Talker-Alias-Feld: nur das APRS-Bit je Zeitschlitz, das Text-Bit bleibt
    var alias = b[0x30] == 0xFF ? 0 : b[0x30];
    alias = (alias & ~0x05) | (posTs1 ? 0x01 : 0) | (posTs2 ? 0x04 : 0);
    b[0x30] = alias;
    b[0x2D] = aprsConfig;
    return b;
  }
}

class Zone {
  int slot; // 0..67
  String name;
  List<int> channels; // Kanalnummern
  Zone(this.slot, this.name, this.channels);
}

/// 0 Gruppe, 1 Einzel, 2 Alle
class Contact {
  int number; // 1..1024
  String name;
  int id, callType, timeslot; // timeslot 0 = Kanal, 1 oder 2
  Uint8List raw;
  Contact(this.number, this.raw, {this.name = '', this.id = 0, this.callType = 0, this.timeslot = 0});

  factory Contact.blank(int n) {
    final raw = Uint8List(24)..fillRange(0, 24, 0xFF);
    raw[0x15] = 0;
    raw[0x16] = 0;
    return Contact(n, raw);
  }

  factory Contact.decode(int n, Uint8List b) {
    final ts = b[0x17];
    return Contact(n, Uint8List.fromList(b),
        name: _name(b, 0, 16),
        id: _bcdToInt(b.sublist(0x10, 0x14)),
        callType: b[0x14] > 2 ? 0 : b[0x14],
        timeslot: ts == 0xFF || (ts & 1) != 0 ? 0 : ((ts >> 1) & 1) + 1);
  }

  Uint8List encode() {
    final b = Uint8List.fromList(raw);
    _putName(b, 0, 16, name);
    b.setRange(0x10, 0x14, _intToBcd(id, 4));
    b[0x14] = callType;
    b[0x17] = timeslot == 0 ? 0x01 : ((timeslot - 1) << 1);
    return b;
  }
}

/// APRS-Konfiguration (EEPROM 0x1588 + 64 x (n-1), open-firmware-cps.md 7.3.8)
class AprsConfig {
  int number; // 1..8
  String name; // max. 8
  int ssid; // 0..15
  String path1, path2; // „WIDE1-1“, leer = keiner
  String symTable, symCode; // je ein Zeichen, z. B. „/“ und „>“
  String comment; // max. 23
  int freqHz; // 0 = keine eigene APRS-Frequenz
  bool baud300, fixedPos, qsy, silent;
  int ambiguity; // 0..4
  Uint8List raw;

  AprsConfig(this.number, this.raw,
      {this.name = '', this.ssid = 9, this.path1 = 'WIDE1-1', this.path2 = 'WIDE2-1', this.symTable = '/',
      this.symCode = '>', this.comment = '', this.freqHz = 144800000, this.baud300 = false, this.fixedPos = false,
      this.qsy = false, this.silent = false, this.ambiguity = 0});

  factory AprsConfig.blank(int n) => AprsConfig(n, Uint8List(aprsSize)..fillRange(0, aprsSize, 0xFF), name: 'APRS $n');

  static String _path(Uint8List b, int off) {
    final call = StringBuffer();
    for (var i = 0; i < 6; i++) {
      final c = b[off + i];
      if (c == 0 || c == 0xFF || c == 0x20) break;
      call.writeCharCode(c);
    }
    if (call.isEmpty) return '';
    final ssid = b[off + 6];
    return ssid >= 1 && ssid <= 15 ? '$call-$ssid' : '$call';
  }

  static void _putPath(Uint8List b, int off, String text) {
    final t = text.trim().toUpperCase();
    final dash = t.indexOf('-');
    final call = dash < 0 ? t : t.substring(0, dash);
    for (var i = 0; i < 6; i++) {
      b[off + i] = i < call.length ? call.codeUnitAt(i) & 0x7F : 0x20;
    }
    final ssid = dash < 0 ? 0 : (int.tryParse(t.substring(dash + 1)) ?? 0);
    b[off + 6] = ssid >= 0 && ssid <= 15 ? ssid : 0;
  }

  /// null, wenn der Platz leer ist
  static AprsConfig? decode(int n, Uint8List b) {
    final magic = b[0x3E] | (b[0x3F] << 8);
    if (b[0] == 0xFF || b[0] == 0 || (magic != aprsMagic && magic != aprsMagic - 1)) return null;
    final flags = b[0x3D];
    final amb = magic == aprsMagic ? flags >> 5 : (flags >> 4) & 7;
    return AprsConfig(n, Uint8List.fromList(b),
        name: _name(b, 0, 8),
        ssid: b[8] <= 15 ? b[8] : 0,
        path1: _path(b, 0x0F),
        path2: _path(b, 0x16),
        symTable: b[0x1D] >= 0x21 && b[0x1D] <= 0x7E ? String.fromCharCode(b[0x1D]) : '/',
        symCode: b[0x1E] >= 0x21 && b[0x1E] <= 0x7E ? String.fromCharCode(b[0x1E]) : '>',
        comment: _name(b, 0x1F, 24),
        freqHz: _freq(b, 0x37),
        baud300: flags & 1 != 0,
        fixedPos: flags & 2 != 0,
        qsy: flags & 4 != 0,
        silent: flags & 8 != 0,
        ambiguity: amb > 4 ? 4 : amb);
  }

  Uint8List encode() {
    final b = Uint8List.fromList(raw);
    final fresh = b[0x3E] == 0xFF && b[0x3F] == 0xFF;
    if (fresh) {
      b.fillRange(0x09, 0x0F, 0); // feste Position 0
      b[0x3B] = b[0x3C] = 0;
    }
    _putName(b, 0, 8, name.isEmpty ? 'APRS$number' : name);
    b[8] = ssid & 15;
    _putPath(b, 0x0F, path1);
    _putPath(b, 0x16, path2);
    b[0x1D] = (symTable.isEmpty ? '/' : symTable).codeUnitAt(0) & 0x7F;
    b[0x1E] = (symCode.isEmpty ? '>' : symCode).codeUnitAt(0) & 0x7F;
    final cm = comment.length > 23 ? comment.substring(0, 23) : comment;
    _putName(b, 0x1F, 24, cm);
    if (cm.length < 24) b[0x1F + cm.length] = 0;
    if (freqHz > 0) {
      _putFreq(b, 0x37, freqHz);
    } else {
      b.fillRange(0x37, 0x3B, 0);
    }
    final keep = fresh ? 0 : b[0x3D] & 0x10;
    b[0x3D] = keep | (baud300 ? 1 : 0) | (fixedPos ? 2 : 0) | (qsy ? 4 : 0) | (silent ? 8 : 0) | ((ambiguity & 7) << 5);
    b[0x3E] = aprsMagic & 0xFF;
    b[0x3F] = aprsMagic >> 8;
    return b;
  }
}

class RxGroup {
  int number; // 1..76
  String name;
  List<int> contacts;
  RxGroup(this.number, this.name, this.contacts);
}

class Codeplug {
  /// Bytes der Leitungsadressen 0x0000..0xFFFF (EEPROM-Abbild) und 0x9B000..0xAEE60 (Flash-Abbild + Versatz)
  final Uint8List eeprom = Uint8List(0x10000)..fillRange(0, 0x10000, 0xFF);
  final Uint8List flash = Uint8List(0x13E60)..fillRange(0, 0x13E60, 0xFF);
  static const int flashBase = 0x7B000 + flashOffset;

  String callsign = '';
  int dmrId = 0;
  String bootLine1 = '', bootLine2 = '';
  final List<Channel> channels = [];
  final List<Zone> zones = [];
  final List<Contact> contacts = [];
  final List<RxGroup> groups = [];
  final List<AprsConfig> aprs = [];

  /// Grundeinstellungen aus dem Einstellungsbereich (Betriebsart, Hinweistöne)
  KvArea kv = KvArea();

  // Stand beim Lesen, um beim Schreiben unveränderte Sektoren zu überspringen
  Uint8List? _snapEeprom, _snapFlash;

  /// Den aktuellen Stand als „so steht es im Gerät“ merken (nach Lesen oder Schreiben)
  void snapshot() {
    _snapEeprom = Uint8List.fromList(eeprom);
    _snapFlash = Uint8List.fromList(flash);
  }

  bool get hasSnapshot => _snapEeprom != null;

  /// Bytes des gemerkten Stands (null ohne Stand)
  Uint8List? snapGet(int addr, int len) {
    final e = _snapEeprom, f = _snapFlash;
    if (e == null || f == null) return null;
    final out = Uint8List(len);
    for (var i = 0; i < len; i++) {
      final a = addr + i;
      out[i] = a < 0x10000 ? e[a] : (a >= flashBase && a < flashBase + f.length ? f[a - flashBase] : 0xFF);
    }
    return out;
  }

  /// Ob ein Bereich seit dem gemerkten Stand unverändert ist
  bool unchanged(int addr, int len) {
    final old = snapGet(addr, len);
    if (old == null) return false;
    final now = get(addr, len);
    for (var i = 0; i < len; i++) {
      if (old[i] != now[i]) return false;
    }
    return true;
  }

  /// Schreibt gelesene Bytes an ihre Leitungsadresse
  void put(int addr, List<int> data) {
    for (var i = 0; i < data.length; i++) {
      final a = addr + i;
      if (a < 0x10000) {
        eeprom[a] = data[i];
      } else if (a >= flashBase && a < flashBase + flash.length) {
        flash[a - flashBase] = data[i];
      }
    }
  }

  Uint8List get(int addr, int len) {
    final out = Uint8List(len);
    for (var i = 0; i < len; i++) {
      final a = addr + i;
      out[i] = a < 0x10000 ? eeprom[a] : (a >= flashBase && a < flashBase + flash.length ? flash[a - flashBase] : 0xFF);
    }
    return out;
  }

  /// Flash-Bildadresse (ohne Versatz) -> Leitungsadresse
  static int fl(int imageAddr) => imageAddr + flashOffset;

  // Kanal n: Adresse des Datensatzes und Belegt-Bit (Adresse des Bitmap-Bytes, Bit)
  static ({int rec, int bitmap, int bit}) channelAt(int n) {
    if (n <= 128) return (rec: 0x3790 + 56 * (n - 1), bitmap: 0x3780 + (n - 1) ~/ 8, bit: (n - 1) % 8);
    final k = n - 129, bank = k ~/ 128, inBank = k % 128;
    final bankStart = fl(0x7B1B0) + 0x1C10 * bank;
    return (rec: bankStart + 16 + 56 * inBank, bitmap: bankStart + inBank ~/ 8, bit: inBank % 8);
  }

  void decode() {
    callsign = _name(eeprom, 0xE0, 8);
    dmrId = _bcdToInt(eeprom.sublist(0xE8, 0xEC));
    bootLine1 = _name(eeprom, 0x7540, 16);
    bootLine2 = _name(eeprom, 0x7550, 16);
    channels.clear();
    for (var n = 1; n <= maxChannels; n++) {
      final at = channelAt(n);
      if (get(at.bitmap, 1)[0] & (1 << at.bit) == 0) continue;
      channels.add(Channel.decode(n, get(at.rec, 56)));
    }
    zones.clear();
    for (var z = 0; z < maxZones; z++) {
      if (eeprom[0x8010 + z ~/ 8] & (1 << (z % 8)) == 0) continue;
      final base = 0x8030 + 0xB0 * z;
      final list = <int>[];
      for (var i = 0; i < zoneSize; i++) {
        final c = eeprom[base + 16 + 2 * i] | (eeprom[base + 17 + 2 * i] << 8);
        if (c == 0 || c == 0xFFFF) break;
        list.add(c);
      }
      zones.add(Zone(z, _name(eeprom, base, 16), list));
    }
    contacts.clear();
    for (var n = 1; n <= maxContacts; n++) {
      final b = get(fl(0x87620) + 24 * (n - 1), 24);
      if (b[0] == 0xFF || b[0x14] == 0xFF) continue;
      contacts.add(Contact.decode(n, b));
    }
    groups.clear();
    for (var n = 1; n <= maxGroups; n++) {
      final count = get(fl(0x8D620) + n - 1, 1)[0];
      if (count == 0 || count == 0xFF) continue;
      final b = get(fl(0x8D6A0) + 80 * (n - 1), 80);
      final list = <int>[];
      for (var i = 0; i < groupSize; i++) {
        final c = b[16 + 2 * i] | (b[17 + 2 * i] << 8);
        if (c == 0 || c == 0xFFFF) break;
        list.add(c);
      }
      groups.add(RxGroup(n, _name(b, 0, 16), list));
    }
    aprs.clear();
    for (var n = 1; n <= maxAprs; n++) {
      final a = AprsConfig.decode(n, get(aprsBase + aprsSize * (n - 1), aprsSize));
      if (a != null) aprs.add(a);
    }
    kv = KvArea.parse(Uint8List.sublistView(eeprom, kvAddr, kvAddr + kvSize));
  }

  void encode() {
    final area = kv.encode();
    if (area != null) eeprom.setRange(kvAddr, kvAddr + kvSize, area);
    _putName(eeprom, 0xE0, 8, callsign);
    eeprom.setRange(0xE8, 0xEC, _intToBcd(dmrId, 4));
    _putName(eeprom, 0x7540, 16, bootLine1);
    _putName(eeprom, 0x7550, 16, bootLine2);
    // Kanäle: Bitmaps leeren, dann jeden belegten Kanal setzen
    for (var i = 0; i < 16; i++) {
      eeprom[0x3780 + i] = 0;
    }
    for (var bank = 0; bank < 7; bank++) {
      put(fl(0x7B1B0) + 0x1C10 * bank, Uint8List(16));
    }
    for (final c in channels) {
      final at = channelAt(c.number);
      put(at.rec, c.encode());
      final m = get(at.bitmap, 1)[0];
      put(at.bitmap, [m | (1 << at.bit)]);
    }
    // Zonen
    for (var i = 0; i < 0x20; i++) {
      eeprom[0x8010 + i] = 0;
    }
    for (final z in zones) {
      eeprom[0x8010 + z.slot ~/ 8] |= 1 << (z.slot % 8);
      final base = 0x8030 + 0xB0 * z.slot;
      _putName(eeprom, base, 16, z.name);
      for (var i = 0; i < zoneSize; i++) {
        final c = i < z.channels.length ? z.channels[i] : 0;
        eeprom[base + 16 + 2 * i] = c & 0xFF;
        eeprom[base + 17 + 2 * i] = c >> 8;
      }
    }
    // Kontakte
    final used = {for (final c in contacts) c.number: c};
    for (var n = 1; n <= maxContacts; n++) {
      final at = fl(0x87620) + 24 * (n - 1);
      final c = used[n];
      put(at, c != null ? c.encode() : (Uint8List(24)..fillRange(0, 24, 0xFF)));
    }
    // RX-Gruppen
    final g = {for (final x in groups) x.number: x};
    for (var n = 1; n <= maxGroups; n++) {
      final x = g[n];
      put(fl(0x8D620) + n - 1, [x == null ? 0 : x.contacts.length + 1]);
      final b = Uint8List(80)..fillRange(0, 80, 0xFF);
      if (x != null) {
        _putName(b, 0, 16, x.name);
        for (var i = 0; i < groupSize; i++) {
          final c = i < x.contacts.length ? x.contacts[i] : 0;
          b[16 + 2 * i] = c & 0xFF;
          b[17 + 2 * i] = c >> 8;
        }
      }
      put(fl(0x8D6A0) + 80 * (n - 1), b);
    }
    // APRS-Konfigurationen
    final ap = {for (final a in aprs) a.number: a};
    for (var n = 1; n <= maxAprs; n++) {
      final a = ap[n];
      put(aprsBase + aprsSize * (n - 1), a != null ? a.encode() : (Uint8List(aprsSize)..fillRange(0, aprsSize, 0xFF)));
    }
  }

  int freeAprsNumber() {
    final used = aprs.map((a) => a.number).toSet();
    for (var n = 1; n <= maxAprs; n++) {
      if (!used.contains(n)) return n;
    }
    return -1;
  }

  int freeChannelNumber() {
    final used = channels.map((c) => c.number).toSet();
    for (var n = 1; n <= maxChannels; n++) {
      if (!used.contains(n)) return n;
    }
    return -1;
  }

  int freeContactNumber() {
    final used = contacts.map((c) => c.number).toSet();
    for (var n = 1; n <= maxContacts; n++) {
      if (!used.contains(n)) return n;
    }
    return -1;
  }

  int freeZoneSlot() {
    final used = zones.map((z) => z.slot).toSet();
    for (var n = 0; n < maxZones; n++) {
      if (!used.contains(n)) return n;
    }
    return -1;
  }

  int freeGroupNumber() {
    final used = groups.map((g) => g.number).toSet();
    for (var n = 1; n <= maxGroups; n++) {
      if (!used.contains(n)) return n;
    }
    return -1;
  }

  /// Das ganze Abbild als ein Blob (zum Speichern in der Datenbank)
  Uint8List toBlob() => Uint8List.fromList([...eeprom, ...flash]);

  static Codeplug fromBlob(Uint8List blob) {
    final cp = Codeplug();
    cp.eeprom.setRange(0, 0x10000, blob);
    cp.flash.setRange(0, cp.flash.length, blob, 0x10000);
    cp.decode();
    return cp;
  }

  /// Ob das Abbild nach einem Codeplug aussieht (gelesen oder geladen): der erste Bereich ist nicht leer
  bool get looksRead => eeprom.sublist(0x80, 0x6060).any((b) => b != 0xFF);
}

/// Die Freifunk-Kanäle (wie die Firmware-Sperre sie kennt, docs/spec/freifunk.md)
List<({String name, int hz, bool dmr})> freifunkChannels({bool dmr446 = false, bool dmrFreenet = false}) {
  final out = <({String name, int hz, bool dmr})>[];
  for (var i = 0; i < 16; i++) {
    out.add((name: 'PMR ${i + 1}', hz: 446006250 + 12500 * i, dmr: false));
  }
  if (dmr446) {
    for (var i = 0; i < 16; i++) {
      out.add((name: 'DMR446 ${i + 1}', hz: 446006250 + 12500 * i, dmr: true));
    }
  }
  const fn = [149025000, 149037500, 149050000, 149087500, 149100000, 149112500];
  for (var i = 0; i < fn.length; i++) {
    out.add((name: 'Freenet ${i + 1}', hz: fn[i], dmr: false));
  }
  if (dmrFreenet) {
    // Die sechs 12,5-kHz-Kanäle dürfen analog und digital genutzt werden
    for (var i = 0; i < fn.length; i++) {
      out.add((name: 'Freenet D${i + 1}', hz: fn[i], dmr: true));
    }
  }
  return out;
}
