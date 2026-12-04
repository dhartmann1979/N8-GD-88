// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import '../src/codec.dart';
import '../src/iap.dart';
import '../src/link.dart';
import '../src/state.dart';
import 'pages_device.dart';
import 'theme.dart';

const repo = 'dhartmann1979/N8-GD-88';

class FlashPage extends StatefulWidget {
  final AppState state;
  const FlashPage({super.key, required this.state});
  @override
  State<FlashPage> createState() => _FlashPageState();
}

class _FlashPageState extends State<FlashPage> {
  CodecData? codec;
  Uint8List? imgA, imgB, stock;
  String? nameA, nameB, stockName, release;
  // Zurück zur Original-Firmware: die Hersteller-Dateien für A und B
  Uint8List? origA, origB;
  String? origNameA, origNameB;
  CodecProfile? profile;
  String? status;
  double? progress;
  bool running = false, stopFlag = false;
  final Set<String> done = {};

  @override
  void initState() {
    super.initState();
    rootBundle.loadString('assets/codec_gd88.json').then((t) => setState(() => codec = CodecData.fromJson(t)));
  }

  Future<void> _download() async {
    setState(() => status = 'Suche das neueste Release auf GitHub …');
    try {
      final r = await http.get(Uri.parse('https://api.github.com/repos/$repo/releases?per_page=5'),
          headers: {'Accept': 'application/vnd.github+json'});
      if (r.statusCode != 200) throw 'GitHub antwortet mit ${r.statusCode}';
      final list = jsonDecode(r.body) as List;
      if (list.isEmpty) throw 'Noch kein Release veröffentlicht';
      final rel = list.first as Map<String, dynamic>;
      final assets = (rel['assets'] as List).cast<Map<String, dynamic>>();
      Future<(String, Uint8List)> get(String chip) async {
        final a = assets.firstWhere((a) => RegExp('^N8-GD-88-$chip-.*-nocodec\\.bin\$').hasMatch(a['name']),
            orElse: () => throw 'Release ${rel['tag_name']} hat keine Datei für Chip $chip');
        final d = await http.get(Uri.parse(a['browser_download_url']));
        if (d.statusCode != 200) throw 'Download von ${a['name']} fehlgeschlagen (${d.statusCode})';
        return (a['name'] as String, d.bodyBytes);
      }

      final a = await get('A'), b = await get('B');
      checkInstallImage(a.$2);
      checkInstallImage(b.$2);
      setState(() {
        nameA = a.$1;
        imgA = a.$2;
        nameB = b.$1;
        imgB = b.$2;
        release = rel['tag_name'];
        status = 'Release ${rel['tag_name']} geladen.';
      });
      widget.state.log('Firmware ${rel['tag_name']} von GitHub geladen');
    } catch (e) {
      setState(() => status = 'Fehler: $e');
    }
  }

  Future<Uint8List?> _pick(String title) async {
    final f = await FilePicker.pickFile(dialogTitle: title);
    return f == null ? null : await f.readAsBytes();
  }

  Future<void> _pickImage(bool a) async {
    final b = await _pick('N8-GD-88-${a ? 'A' : 'B'}-…-nocodec.bin wählen');
    if (b == null) return;
    try {
      checkInstallImage(b);
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
      return;
    }
    setState(() {
      if (a) {
        imgA = b;
        nameA = 'lokale Datei (${b.length} Bytes)';
      } else {
        imgB = b;
        nameB = 'lokale Datei (${b.length} Bytes)';
      }
    });
  }

  Future<void> _pickStock() async {
    final b = await _pick('Original-Firmware des GD-88 (A-Datei, B49E.D64.…) wählen');
    if (b == null || codec == null) return;
    final p = codec!.identify(b, 'gd88');
    setState(() {
      stock = p == null ? null : b;
      profile = p;
      stockName = p?.name;
      status = p == null
          ? 'Diese Datei ist keine unterstützte A-Datei. Unterstützt: ${codec!.supportedNames('gd88').where((n) => n.contains(' A ')).join(', ')}'
          : 'Codec-Spender erkannt: ${p.name}';
    });
  }

  bool _cableOk() {
    final s = widget.state;
    if (s.port == null) {
      toast(context, 'Wähle zuerst unter Verbindung das Programmierkabel.', error: true);
      return false;
    }
    if (s.isBle) {
      toast(context, 'Die Firmware flashst du nur mit dem Programmierkabel. Der Update-Modus des Geräts verträgt '
          'die Pausen einer Bluetooth-Verbindung nicht, und ein abgebrochener Flash-Vorgang lässt Chip A oder B leer '
          'zurück. Wähle unter Verbindung das Kabel.', error: true);
      return false;
    }
    return true;
  }

  Future<void> _flash(String chip) async {
    final img = chip == 'A' ? imgA : imgB;
    if (img == null || stock == null || codec == null) return;
    if (!_cableOk()) return;
    final Uint8List merged;
    try {
      merged = trimTail(mergeFromStock(codec!, chip == 'A' ? 'gd88' : 'gd88b', img, stock!));
    } catch (e) {
      return setState(() => status = 'Fehler beim Codec-Einbau: $e');
    }
    await _write(chip, merged, stockFile: false,
        logText: 'Chip $chip mit N8-GD-88${release != null ? ' $release' : ''} geflasht (Codec: ${profile?.name})',
        doneText: chip == 'A'
            ? 'Chip A ist fertig. Jetzt P2 lange drücken, bis oben IAP_B steht, und Chip B flashen.'
            : 'Chip B ist fertig. Funkgerät aus- und wieder einschalten: die N8-Firmware startet. Danach den Codeplug lesen.');
  }

  /// Original-Firmware für einen Chip wählen: an der Prüfsumme erkannt (A- oder B-Datei des Herstellers), eine
  /// unbekannte Datei mit dem richtigen Anfang nur nach Rückfrage
  Future<void> _pickOriginal(String chip) async {
    final b = await _pick('Original-Firmware für Chip $chip wählen (${chip == 'A' ? 'B49E' : 'B49C'}.D64.…)');
    if (b == null || codec == null) return;
    try {
      checkStockImage(b);
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
      return;
    }
    final p = codec!.profiles[sha256Hex(b)];
    final want = chip == 'A' ? 'gd88' : 'gd88b';
    String name;
    if (p != null && p.board != want) {
      if (mounted) {
        toast(context, '${p.name} gehört auf Chip ${chip == 'A' ? 'B' : 'A'}, nicht auf Chip $chip.', error: true);
      }
      return;
    } else if (p != null) {
      name = p.name;
    } else {
      if (!mounted) return;
      final ok = await confirm(context,
          'Diese Datei kennt das CPS nicht (${b.length} Bytes). Sie beginnt wie eine Original-Firmware, aber ob sie für '
          'Chip $chip passt, lässt sich nicht prüfen. Nur schreiben, wenn sie sicher die $chip-Datei aus dem '
          'Radioddity-Paket ist. Trotzdem verwenden?');
      if (!ok) return;
      name = 'unbekannte Datei (${b.length} Bytes, ${sha256Hex(b).substring(0, 12)}…)';
    }
    setState(() {
      if (chip == 'A') {
        origA = b;
        origNameA = name;
      } else {
        origB = b;
        origNameB = name;
      }
    });
  }

  Future<void> _restore(String chip) async {
    final img = chip == 'A' ? origA : origB;
    if (img == null || !_cableOk()) return;
    final ok = await confirm(context,
        'Chip $chip wird komplett gelöscht und mit der Original-Firmware beschrieben (voller Flash, 1 MB). Die '
        'N8-Firmware und ihr Codec-Bereich auf diesem Chip sind danach weg. Weiter?');
    if (!ok) return;
    final Uint8List full;
    try {
      full = fullFlashImage(img);
    } catch (e) {
      return setState(() => status = 'Fehler: $e');
    }
    await _write(chip, full, stockFile: true,
        logText: 'Chip $chip auf Original-Firmware zurückgesetzt (${chip == 'A' ? origNameA : origNameB})',
        doneText: chip == 'A'
            ? 'Chip A trägt wieder die Original-Firmware. Jetzt P2 lange drücken, bis oben IAP_B steht, und Chip B '
                'zurücksetzen.'
            : 'Chip B trägt wieder die Original-Firmware. Funkgerät aus- und wieder einschalten, dann den gesicherten '
                'Codeplug mit der Radioddity-CPS zurückschreiben.');
  }

  Future<void> _write(String chip, Uint8List image,
      {required bool stockFile, required String logText, required String doneText}) async {
    final s = widget.state;
    setState(() {
      running = true;
      stopFlag = false;
      progress = null;
      status = 'Warte auf den Update-Modus IAP_$chip …';
    });
    s.setBusy(true);
    ByteLink? link;
    try {
      link = SerialLink.open(s.port!);
      final iap = Iap(link);
      // Schon im Update-Modus? Sonst auf das Banner warten (P2 halten und einschalten)
      if (await iap.probe() == null) await iap.waitBanner(120000, stop: () => stopFlag);
      setState(() => status = 'Chip $chip: lösche …');
      await iap.write(image,
          stock: stockFile,
          stop: () => stopFlag,
          onPhase: (ph) => setState(() => status = ph == 'erase' ? 'Chip $chip: lösche …' : 'Chip $chip: schreibe …'),
          onPage: (i, n) => setState(() => progress = i / n));
      done.add(stockFile ? 'orig$chip' : chip);
      s.log(logText);
      setState(() => status = doneText);
    } catch (e) {
      setState(() => status = 'Fehler: $e');
      s.log('Flashen Chip $chip fehlgeschlagen: $e');
    } finally {
      await link?.close();
      s.setBusy(false);
      setState(() => running = false);
    }
  }

  Widget _step(int n, String title, bool ok, Widget child) => N8Block(
    title: '$n. $title',
    icon: ok ? Icons.check_circle : Icons.radio_button_unchecked,
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final ready = imgA != null && imgB != null && stock != null;
    return PageFrame(title: 'Firmware flashen', children: [
      const N8Note(
          'Vor dem ersten Flashen die Original-Firmware und den Codeplug mit der Hersteller-Software sichern. '
          'Zurück zur Original-Firmware geht jederzeit über denselben Update-Modus, unten auf dieser Seite oder mit dem '
          'Radioddity-Updater.',
          color: n8Warn,
          icon: Icons.warning_amber),
      BlockRow(children: [
        _step(1, 'N8-Firmware', imgA != null && imgB != null, Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Chip A: ${nameA ?? '–'}\nChip B: ${nameB ?? '–'}'),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.icon(onPressed: running ? null : _download, icon: const Icon(Icons.cloud_download_outlined), label: const Text('Neueste von GitHub')),
            OutlinedButton(onPressed: running ? null : () => _pickImage(true), child: const Text('Datei A …')),
            OutlinedButton(onPressed: running ? null : () => _pickImage(false), child: const Text('Datei B …')),
          ]),
        ])),
        _step(2, 'Codec-Spender', stock != null, Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(stockName ?? 'Die A-Datei (B49E.D64.…) aus dem Firmware-Paket von radioddity.com. Der Sprach-Codec wird '
              'daraus auf diesem Rechner in die N8-Firmware gesetzt, für beide Chips.'),
          const SizedBox(height: 12),
          OutlinedButton.icon(onPressed: running ? null : _pickStock, icon: const Icon(Icons.file_open_outlined), label: const Text('A-Datei wählen …')),
        ])),
      ]),
      BlockRow(children: [
        _step(3, 'Chip A (Hauptchip)', done.contains('A'), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Funkgerät aus, Kabel in die K1-Buchse. Obere Seitentaste P2 halten und mit dem Lautstärkeknopf '
              'einschalten, bis die LED rot leuchtet und oben „IAP_A“ steht. P2 loslassen.'),
          const SizedBox(height: 12),
          FilledButton.icon(onPressed: !ready || running ? null : () => _flash('A'), icon: const Icon(Icons.system_update_alt), label: const Text('Chip A flashen')),
        ])),
        _step(4, 'Chip B (zweiter Empfänger)', done.contains('B'), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Im Update-Modus P2 lange drücken, bis oben „IAP_B“ steht. Es kann mehr als einen Versuch brauchen.'),
          const SizedBox(height: 12),
          FilledButton.icon(onPressed: !ready || running ? null : () => _flash('B'), icon: const Icon(Icons.system_update_alt), label: const Text('Chip B flashen')),
        ])),
      ]),
      BlockRow(children: [
        N8Block(
          title: 'Zurück zur Original-Firmware (voller Flash)',
          icon: Icons.settings_backup_restore,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Schreibt die Original-Firmware des Herstellers zurück. Der ganze Anwendungsbereich des Chips '
                '(1 MB) wird gelöscht und neu beschrieben, so bleibt nichts von N8 stehen. Loader, Kalibrierung und '
                'Display-Eintrag bleiben erhalten. Die Dateien stammen aus dem Firmware-Paket von radioddity.com: '
                'B49E.D64.… für Chip A, B49C.D64.… für Chip B. Das CPS erkennt sie an der Prüfsumme. Danach den '
                'gesicherten Codeplug mit der Radioddity-CPS zurückschreiben.'),
            const SizedBox(height: 8),
            const N8Note('Symbole, Schriften und Startbild der Original-Firmware liegen im Datenspeicher des Geräts, '
                'nicht in der Firmware-Datei. Die N8-Firmware schreibt dort nur in ihren eigenen Bereich (4 MB am oberen '
                'Ende) und lässt die Werksdaten unberührt. Nach dem Zurücksetzen findet die Original-Firmware ihre Symbole '
                'deshalb so vor, wie sie waren; neu aufspielen musst du sie nicht.'),
            const SizedBox(height: 12),
            Text('Chip A: ${origNameA ?? '–'}\nChip B: ${origNameB ?? '–'}'),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton(onPressed: running ? null : () => _pickOriginal('A'), child: const Text('Original A …')),
              OutlinedButton(onPressed: running ? null : () => _pickOriginal('B'), child: const Text('Original B …')),
              FilledButton.icon(
                  onPressed: origA == null || running ? null : () => _restore('A'),
                  icon: Icon(done.contains('origA') ? Icons.check_circle : Icons.settings_backup_restore),
                  label: const Text('Chip A zurücksetzen')),
              FilledButton.icon(
                  onPressed: origB == null || running ? null : () => _restore('B'),
                  icon: Icon(done.contains('origB') ? Icons.check_circle : Icons.settings_backup_restore),
                  label: const Text('Chip B zurücksetzen')),
            ]),
            const SizedBox(height: 8),
            const Text('Update-Modus wie oben: P2 beim Einschalten halten (IAP_A), für Chip B danach P2 lange (IAP_B).',
                style: TextStyle(color: n8Dim)),
          ]),
        ),
      ]),
      if (running || progress != null) LinearProgressIndicator(value: progress, minHeight: 6, color: n8Blue, backgroundColor: n8Line),
      if (status != null) N8Note(status!, color: status!.startsWith('Fehler') ? n8Bad : n8Blue),
      if (running) Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: () => stopFlag = true, icon: const Icon(Icons.stop), label: const Text('Abbrechen'))),
    ]);
  }
}
