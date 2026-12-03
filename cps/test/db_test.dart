// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:n8_gd88_cps/src/db.dart';

String hex(List<int> b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

void main() {
  test('PBKDF2-HMAC-SHA256 test vector', () {
    expect(hex(pbkdf2(utf8.encode('password'), utf8.encode('salt'), 1, 32)),
        '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b');
    expect(hex(pbkdf2(utf8.encode('password'), utf8.encode('salt'), 2, 32)),
        'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43');
  });

  test('the database is encrypted and needs the right password', () {
    final dir = Directory.systemTemp.createTempSync('n8db').path;
    final c = DbConfig(newSalt(), true);
    N8Db.saveConfig(dir, c);
    final db = N8Db.open(dir, c, 'geheim');
    final id = db.saveProject('Test', Uint8List.fromList([1, 2, 3]));
    db.setSetting('port', '/dev/ttyUSB0');
    db.close();
    expect(N8Db.encryptedOnDisk(dir), isTrue);
    expect(File(N8Db.dbPath(dir)).readAsBytesSync().length, greaterThan(0));
    expect(() => N8Db.open(dir, c, 'falsch'), throwsStateError);
    final again = N8Db.open(dir, N8Db.loadConfig(dir)!, 'geheim');
    expect(again.projectImage(id), [1, 2, 3]);
    expect(again.setting('port'), '/dev/ttyUSB0');
    again.close();
  });
}
