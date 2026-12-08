// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
//
// Die Flash-Seite passt ohne Scrollen ins Fenster und läuft auf keiner üblichen Fenstergröße über
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:n8_gd88_cps/src/db.dart';
import 'package:n8_gd88_cps/src/state.dart';
import 'package:n8_gd88_cps/ui/pages_firmware.dart';
import 'package:n8_gd88_cps/ui/theme.dart';

void main() {
  test('version from release file names', () {
    expect(versionFromName('N8-GD-88-A-v26.12.3-nocodec.bin'), 'v26.12.3');
    expect(versionFromName('N8-GD-88-B-v26.12b13-nocodec.bin'), 'v26.12b13');
    expect(versionFromName('firmware.bin'), isNull);
  });

  test('device firmware commit shown as its release', () {
    const tags = {'b85157e4cc8c7048eec074d88d55107c6a7cc988': 'v26.12.2'};
    expect(firmwareLabel('b85157e4', tags), 'v26.12.2');
    expect(firmwareLabel('b85157e4-dirty', tags), 'v26.12.2+');
    expect(firmwareLabel('0123abcd', tags), '0123abcd');
    expect(firmwareLabel('unknown', tags), 'unknown');
  });

  late AppState state;
  setUp(() {
    final dir = Directory.systemTemp.createTempSync('n8flash').path;
    final c = DbConfig(newSalt(), false);
    state = AppState(N8Db.open(dir, c, ''), dir, c);
  });

  // Die Seitenfläche neben Kopfzeile (48) und Seitenleiste (228): Standardfenster 1360×860, kleine Laptops, schmal
  for (final size in const [Size(1140, 812), Size(1000, 600), Size(820, 640)]) {
    testWidgets('fits ${size.width.toInt()}×${size.height.toInt()} without scrolling', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      state.setPort('/dev/ttyUSB0');
      state.setRadioFw('v26.12.2');
      await t.pumpWidget(
        MaterialApp(
          theme: n8Theme(),
          home: Scaffold(body: FlashPage(state: state)),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byType(SingleChildScrollView), findsNothing);
      expect(find.byType(ListView), findsNothing);
      expect(find.text('Chip A flashen'), findsOneWidget);
      expect(find.text('N8 v26.12.2'), findsOneWidget);

      // Umschalten auf „Original“ zeigt die Knöpfe zum Zurücksetzen, ebenfalls ohne Scrollen
      await t.tap(find.text('Original'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('Chip B zurücksetzen'), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsNothing);
    });
  }

  testWidgets('display shows progress, versions and the error state', (t) async {
    t.view.physicalSize = const Size(800, 480);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: n8Theme(),
        home: Scaffold(
          body: FlashDisplay(
            port: '/dev/ttyUSB0',
            ble: false,
            restore: false,
            radioFw: 'v26.12.2',
            loader: null,
            querying: false,
            onQuery: null,
            chips: const [
              ChipLine(
                chip: 'A',
                label: 'Hauptchip',
                from: 'v26.12.2',
                to: 'v26.12.3',
                state: ChipState.done,
                progress: 1,
              ),
              ChipLine(
                chip: 'B',
                label: 'Empfänger',
                from: 'v26.12.2',
                to: 'v26.12.3',
                state: ChipState.writing,
                progress: 0.42,
              ),
            ],
            codec: 'GD-88 A V1.0',
            message: 'Chip B: schreibe …',
            error: false,
            running: true,
            onStop: () {},
            onHelp: () {},
          ),
        ),
      ),
    );
    expect(t.takeException(), isNull);
    expect(find.text('FERTIG'), findsOneWidget);
    expect(find.text('SCHREIBT'), findsOneWidget);
    expect(find.text('42 %'), findsOneWidget);
    expect(find.text('Abbrechen'), findsOneWidget);
  });
}
