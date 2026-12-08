// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
// Der Dart-Codec-Einbau muss byte-genau das liefern, was tools/hrc7000_codec.py liefert (codec_vectors.json, erzeugt mit
// tools/n8_cps_assets.py --vectors aus einem synthetischen Codec)
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:n8_gd88_cps/src/codec.dart';

Uint8List hex(String s) => Uint8List.fromList([for (var i = 0; i < s.length; i += 2) int.parse(s.substring(i, i + 2), radix: 16)]);

void main() {
  final data = CodecData.fromJson(File('assets/codec_gd88.json').readAsStringSync());
  final vectors = jsonDecode(File('test/codec_vectors.json').readAsStringSync()) as List;

  test('crc32 matches zlib (check value and continuation)', () {
    final msg = ascii.encode('123456789');
    expect(crc32(msg), 0xCBF43926);
    expect(crc32([]), 0);
    expect(crc32(msg.sublist(4), crc32(msg.sublist(0, 4))), 0xCBF43926);
  });

  test('codec data: GD-88 A and B layouts, 9 stock files, 9 maps', () {
    expect(data.boards.keys, containsAll(['gd88', 'gd88b']));
    expect(data.profiles.length, 9);
    expect(data.maps.length, 9);
    expect(data.boards['gd88b']!.codecBoards, ['gd88', 'gd88b']);
  });

  for (final v in vectors) {
    test('merge like hrc7000_codec.py: ${v['board']}', () {
      final p = v['profile'];
      final prof = CodecProfile(
        name: 'synthetic', board: v['board'], tag: p['tag'], size: 0, hdr: 0,
        code: List<int>.from(p['code']), tables: List<int>.from(p['tables']),
        codeSha: '', tablesSha: '', entries: List<int>.from(p['entries']),
      );
      final merged = mergeCodec(data, v['board'], hex(v['image']), prof, hex(v['code']), hex(v['tables']),
          maps: [CodecMap.fromJson(v['map'])]);
      expect(merged.length, v['merged_len']);
      expect(sha256Hex(merged), v['merged_sha256']);
    });
  }

  test('an unknown stock file is refused', () {
    expect(data.identify(Uint8List(100), 'gd88'), isNull);
    expect(() => mergeFromStock(data, 'gd88', Uint8List(16), Uint8List(100)), throwsA(isA<CodecError>()));
  });
}
