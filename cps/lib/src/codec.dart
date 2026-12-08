// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
//
// Der AMBE+2-Codec des GD-88 kommt aus der Original-Firmware des Nutzers (der A-Datei aus dem Radioddity-Paket) und
// wird hier, auf seinem Rechner, in das N8-Install-Image eingesetzt. Eine Dart-Umsetzung von tools/hrc7000_codec.py
// (merge, slot_bytes) und tools/rfoundry/rfoundry/codecmap.py (move_code, relocations) für das GD-88; die Daten
// (Profile, Layouts, Codec-Karten) erzeugt tools/n8_cps_assets.py nach assets/codec_gd88.json. Der Codec selbst wird
// nie mitgeliefert.
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha256;

class CodecError implements Exception {
  final String message;
  CodecError(this.message);
  @override
  String toString() => message;
}

String sha256Hex(List<int> data) => sha256.convert(data).toString();

/// Ein Stock-Firmware-Profil: wo die Datei den Codec ablegt
class CodecProfile {
  final String name, board;
  final int tag, size, hdr;
  final List<int> code; // Flash-Adresse, Länge, Laufadresse
  final List<int> tables; // Flash-Adresse, Länge, Modem-SRAM-Adresse
  final String codeSha, tablesSha;
  final List<int> entries; // decode, encode, dec_init, dec_set, enc_init, enc_set, fec_init

  CodecProfile({
    required this.name,
    required this.board,
    required this.tag,
    required this.size,
    required this.hdr,
    required this.code,
    required this.tables,
    required this.codeSha,
    required this.tablesSha,
    required this.entries,
  });

  factory CodecProfile.fromJson(Map<String, dynamic> j) => CodecProfile(
    name: j['name'] ?? '',
    board: j['board'] ?? '',
    tag: j['tag'],
    size: j['size'] ?? 0,
    hdr: j['hdr'] ?? 0,
    code: List<int>.from(j['code']),
    tables: List<int>.from(j['tables']),
    codeSha: j['code_sha256'] ?? '',
    tablesSha: j['tables_sha256'] ?? '',
    entries: List<int>.from(j['entries']),
  );
}

class BoardLayout {
  final List<int> slot, run, tables;
  final int appBase;
  final List<String> codecBoards;
  BoardLayout(this.slot, this.run, this.tables, this.appBase, this.codecBoards);
  factory BoardLayout.fromJson(Map<String, dynamic> j) => BoardLayout(
    List<int>.from(j['slot']),
    List<int>.from(j['run']),
    List<int>.from(j['tables']),
    j['app_base'],
    List<String>.from(j['codec_boards']),
  );
}

/// Eine Codec-Karte: welche Worte im Code Adressen in den Code halten (self refs)
class CodecMap {
  final String profile, codeSha;
  final int run, len, moveAlignment;
  final List<List<int>> selfRefs; // [Offset, Wert]
  CodecMap(this.profile, this.codeSha, this.run, this.len, this.moveAlignment, this.selfRefs);
  factory CodecMap.fromJson(Map<String, dynamic> j) => CodecMap(
    j['profile'],
    j['code_sha256'],
    j['run'],
    j['len'],
    j['move_alignment'] ?? 4,
    (j['self_refs'] as List).map((e) => List<int>.from(e)).toList(),
  );
}

class CodecData {
  final int appBase, slotMagic, slotVersion, headerLen;
  final List<int> signature;
  final Map<String, BoardLayout> boards;
  final Map<String, CodecProfile> profiles; // nach SHA-256 der ganzen Datei
  final List<CodecMap> maps;

  CodecData(this.appBase, this.slotMagic, this.slotVersion, this.headerLen, this.signature, this.boards, this.profiles,
      this.maps);

  factory CodecData.fromJson(String text) {
    final j = jsonDecode(text) as Map<String, dynamic>;
    if (j['format'] != 'n8-gd88-codec/1') throw CodecError('Unbekanntes Codec-Datenformat');
    return CodecData(
      j['app_base'],
      j['slot_magic'],
      j['slot_version'],
      j['header_len'],
      List<int>.from(j['signature']),
      (j['boards'] as Map).map((k, v) => MapEntry(k as String, BoardLayout.fromJson(v))),
      (j['profiles'] as Map).map((k, v) => MapEntry(k as String, CodecProfile.fromJson(v))),
      (j['maps'] as List).map((e) => CodecMap.fromJson(e)).toList(),
    );
  }

  /// Das Profil, zu dem eine Stock-Datei passt (SHA-256 der ganzen Datei) und das den Codec für [board] liefern darf
  CodecProfile? identify(Uint8List stock, String board) {
    final p = profiles[sha256Hex(stock)];
    if (p == null) return null;
    return boards[board]!.codecBoards.contains(p.board) ? p : null;
  }

  List<String> supportedNames(String board) =>
      profiles.values.where((p) => boards[board]!.codecBoards.contains(p.board)).map((p) => p.name).toList();
}

int _u32(Uint8List b, int off) => ByteData.sublistView(b).getUint32(off, Endian.little);
void _put32(Uint8List b, int off, int v) => ByteData.sublistView(b).setUint32(off, v & 0xFFFFFFFF, Endian.little);

/// Code und Tabellen aus der Stock-Datei schneiden und prüfen
({Uint8List code, Uint8List tables}) extractCodec(CodecData d, Uint8List stock, CodecProfile p) {
  Uint8List win(List<int> w, String what) {
    final off = w[0] - d.appBase + p.hdr;
    if (off < p.hdr || off + w[1] > stock.length) throw CodecError('$what-Fenster liegt außerhalb der Datei');
    return Uint8List.fromList(stock.sublist(off, off + w[1]));
  }

  final code = win(p.code, 'Code'), tables = win(p.tables, 'Tabellen');
  if (_u32(code, 0) != d.signature[0] || _u32(code, 4) != d.signature[1]) {
    throw CodecError('Codec-Signatur im Code-Fenster nicht gefunden');
  }
  if (sha256Hex(code) != p.codeSha || sha256Hex(tables) != p.tablesSha) {
    throw CodecError('Codec-Fenster passen nicht zu ${p.name}');
  }
  return (code: code, tables: tables);
}

/// move_code: jede self ref um (newRun - run der Karte) verschieben, vorher jeden Eintrag prüfen
Uint8List moveCode(Uint8List code, CodecMap m, int newRun) {
  if (code.length != m.len) throw CodecError('${m.profile}: Code ist ${code.length} Bytes, die Karte sagt ${m.len}');
  if (m.codeSha.isNotEmpty && sha256Hex(code) != m.codeSha) {
    throw CodecError('${m.profile}: der Code ist nicht der Stand dieser Karte');
  }
  final delta = newRun - m.run;
  if (delta % m.moveAlignment != 0) throw CodecError('${m.profile}: Verschiebung bricht die Ausrichtung');
  final out = Uint8List.fromList(code);
  for (final r in m.selfRefs) {
    if (_u32(out, r[0]) != r[1]) {
      throw CodecError('${m.profile}: Stelle +0x${r[0].toRadixString(16)} passt nicht zur Karte');
    }
  }
  for (final r in m.selfRefs) {
    _put32(out, r[0], r[1] + delta);
  }
  return out;
}

int _crc(List<int> data, [int crc = 0]) => crc32(data, crc);

/// CRC-32 (IEEE 802.3, wie zlib), fortsetzbar über [crc]. Eigene Umsetzung statt des archive-Pakets, das nur dafür
/// eingebunden war
int crc32(List<int> data, [int crc = 0]) {
  var c = crc ^ 0xFFFFFFFF;
  for (final b in data) {
    c = _crcTable[(c ^ b) & 0xFF] ^ (c >>> 8);
  }
  return c ^ 0xFFFFFFFF;
}

final List<int> _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? 0xEDB88320 ^ (c >>> 1) : c >>> 1;
  }
  return c;
}, growable: false);

/// slot_bytes: Kopf (128 Bytes), Code (auf die Laufadresse des Boards verschoben), Tabellen, Relokationsliste
Uint8List slotBytes(CodecData d, String board, CodecProfile p, Uint8List code, Uint8List tables, {List<CodecMap>? maps}) {
  final lay = d.boards[board]!;
  const codeOff = 128;
  final tabOff = codeOff + ((code.length + 3) & ~3);
  final run = p.code[2], tabRam = p.tables[2];
  if (!(lay.tables[0] <= tabRam && tabRam + tables.length <= lay.tables[1])) {
    throw CodecError('Tabellenadresse außerhalb des Modem-SRAM-Fensters');
  }
  final sha = sha256Hex(code);
  final m = (maps ?? d.maps).where((m) => m.codeSha == sha).firstOrNull;
  if (m == null) throw CodecError('Keine Codec-Karte für diesen Firmware-Stand');
  if (m.run != run || m.len != code.length) throw CodecError('Die Codec-Karte passt nicht zum Profil ${p.name}');
  if (code.length > lay.run[1] - lay.run[0]) throw CodecError('Der Codec ist größer als das Codec-Fenster');
  if ((lay.run[0] - run) % 4 != 0) throw CodecError('Das Codec-Fenster würde die Ausrichtung ändern');
  moveCode(code, m, lay.run[0]); // prüft jede Stelle; der Slot trägt den Stock-Code, die Firmware verschiebt ihn
  final rels = m.selfRefs.map((r) => r[0]).toList()..sort();
  final relOff = tabOff + ((tables.length + 3) & ~3);
  final relBytes = Uint8List(4 * rels.length);
  for (var i = 0; i < rels.length; i++) {
    _put32(relBytes, 4 * i, rels[i]);
  }
  final crc = _crc(relBytes, _crc(tables, _crc(code)));
  final header = Uint8List(128);
  final words = <int>[
    d.slotMagic, d.slotVersion, codeOff, code.length, run, tabOff, tables.length, tabRam,
    ...p.entries, p.tag, crc, relOff, rels.length,
  ];
  for (var i = 0; i < words.length; i++) {
    _put32(header, 4 * i, words[i]);
  }
  final body = BytesBuilder(copy: false)
    ..add(header)
    ..add(code)
    ..add(Uint8List(tabOff - codeOff - code.length)..fillRange(0, tabOff - codeOff - code.length, 0xFF))
    ..add(tables);
  final pad = relOff - body.length;
  body.add(Uint8List(pad)..fillRange(0, pad, 0xFF));
  body.add(relBytes);
  final out = body.toBytes();
  if (out.length > lay.slot[1] - lay.slot[0]) throw CodecError('Der Codec passt nicht in den Slot');
  return out;
}

/// merge: Install-Image, 0xFF bis zum Codec-Slot, dann der Slot
Uint8List mergeCodec(CodecData d, String board, Uint8List image, CodecProfile p, Uint8List code, Uint8List tables,
    {List<CodecMap>? maps}) {
  final lay = d.boards[board]!;
  final slotOff = lay.slot[0] - lay.appBase;
  if (image.length > slotOff) {
    throw CodecError('Das Image (${image.length} Bytes) reicht in den Codec-Slot bei +0x${slotOff.toRadixString(16)}');
  }
  final slot = slotBytes(d, board, p, code, tables, maps: maps);
  final out = Uint8List(slotOff + slot.length)..fillRange(0, slotOff, 0xFF);
  out.setRange(0, image.length, image);
  out.setRange(slotOff, out.length, slot);
  return out;
}

/// Bequem: Stock-Datei prüfen, Codec ausschneiden und in das Image setzen
Uint8List mergeFromStock(CodecData d, String board, Uint8List image, Uint8List stock) {
  final p = d.identify(stock, board);
  if (p == null) {
    throw CodecError('Diese Original-Firmware wird nicht unterstützt. Bitte die A-Datei aus dem Radioddity-Paket '
        'wählen: ${d.supportedNames(board).where((n) => n.contains(' A ')).join(', ')}');
  }
  final c = extractCodec(d, stock, p);
  return mergeCodec(d, board, image, p, c.code, c.tables);
}
