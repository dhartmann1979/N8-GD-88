// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
//
// Firmware flashen und zurück zur Original-Firmware. Die Seite passt ohne Scrollen ins Fenster: links ein Display im
// Stil der N8-Firmware mit allem, was beim Flashen zählt (Anschluss, Version alt/neu, Chip A/B, Fortschritt, nächster
// Schritt), rechts die wenigen Knöpfe. Die ausführlichen Erklärungen stehen hinter „Hilfe“.
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import '../src/ble.dart';
import '../src/codec.dart';
import '../src/cps.dart';
import '../src/iap.dart';
import '../src/link.dart';
import '../src/state.dart';
import 'pages_device.dart';
import 'theme.dart';

const repo = 'dhartmann1979/N8-GD-88';

/// Version aus dem Dateinamen eines Release-Images (N8-GD-88-A-v26.12.3-nocodec.bin → v26.12.3)
String? versionFromName(String name) => RegExp(r'^N8-GD-88-[AB]-(.+?)-nocodec\.bin$').firstMatch(name)?.group(1);

/// Release-Tags nach Commit: die Firmware meldet ihren Commit (8 Hex-Zeichen, ggf. „-dirty“), das Display zeigt
/// dazu das Release. Einmal je Programmlauf von GitHub geholt, ohne Netz bleibt es beim Commit
Map<String, String>? _tagsBySha;

Future<void> loadReleaseTags() async {
  if (_tagsBySha != null) return;
  try {
    final r = await http.get(
      Uri.parse('https://api.github.com/repos/$repo/tags?per_page=100'),
      headers: {'Accept': 'application/vnd.github+json'},
    );
    if (r.statusCode != 200) return;
    _tagsBySha = {
      for (final t in (jsonDecode(r.body) as List).cast<Map<String, dynamic>>())
        (t['commit'] as Map<String, dynamic>)['sha'] as String: t['name'] as String,
    };
  } catch (_) {
    // Ohne Netz zeigt das Display den Commit
  }
}

/// Die Firmware-Angabe des Geräts lesbar: „v26.12.2“ für den Commit eines Releases, sonst der Commit selbst
String firmwareLabel(String fw, [Map<String, String>? tags]) {
  tags ??= _tagsBySha;
  final head = RegExp(r'^[0-9a-f]{7,40}').firstMatch(fw)?.group(0);
  if (head == null || tags == null) return fw;
  for (final e in tags.entries) {
    if (e.key.startsWith(head)) return fw.endsWith('-dirty') ? '${e.value}+' : e.value;
  }
  return fw;
}

/// Zustand eines Chips auf dem Display
enum ChipState { open, ready, waiting, erasing, writing, done, error }

class FlashPage extends StatefulWidget {
  final AppState state;
  const FlashPage({super.key, required this.state});
  @override
  State<FlashPage> createState() => _FlashPageState();
}

class _FlashPageState extends State<FlashPage> {
  CodecData? codec;
  Uint8List? imgA, imgB, stock;
  String? nameA, nameB, stockName, release, verA, verB;
  // Zurück zur Original-Firmware: die Hersteller-Dateien für A und B
  Uint8List? origA, origB;
  String? origNameA, origNameB;
  CodecProfile? profile;
  String? status, loader;
  bool statusError = false;
  bool restoreMode = false;
  String? activeChip;
  final Map<String, double> progress = {};
  final Set<String> failed = {};
  bool running = false, querying = false, stopFlag = false;
  final Set<String> done = {};

  @override
  void initState() {
    super.initState();
    rootBundle.loadString('assets/codec_gd88.json').then((t) {
      if (mounted) setState(() => codec = CodecData.fromJson(t));
    });
    if (widget.state.radioFw != null) _tags();
  }

  Future<void> _tags() async {
    await loadReleaseTags();
    if (mounted) setState(() {});
  }

  void _status(String? text, {bool error = false}) => setState(() {
    status = text;
    statusError = error;
  });

  Future<void> _download() async {
    _status('Suche das neueste Release auf GitHub …');
    try {
      final r = await http.get(
        Uri.parse('https://api.github.com/repos/$repo/releases?per_page=5'),
        headers: {'Accept': 'application/vnd.github+json'},
      );
      if (r.statusCode != 200) throw 'GitHub antwortet mit ${r.statusCode}';
      final list = jsonDecode(r.body) as List;
      if (list.isEmpty) throw 'Noch kein Release veröffentlicht';
      final rel = list.first as Map<String, dynamic>;
      final assets = (rel['assets'] as List).cast<Map<String, dynamic>>();
      Future<(String, Uint8List)> get(String chip) async {
        final a = assets.firstWhere(
          (a) => RegExp('^N8-GD-88-$chip-.*-nocodec\\.bin\$').hasMatch(a['name']),
          orElse: () => throw 'Release ${rel['tag_name']} hat keine Datei für Chip $chip',
        );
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
        verA = verB = release;
        done.removeAll(['A', 'B']);
      });
      _status('Release $release geladen.');
      _tags();
      widget.state.log('Firmware $release von GitHub geladen');
    } catch (e) {
      _status('Fehler: $e', error: true);
    }
  }

  Future<(String, Uint8List)?> _pick(String title) async {
    final f = await FilePicker.pickFile(dialogTitle: title);
    return f == null ? null : (f.name, await f.readAsBytes());
  }

  Future<void> _pickImage(bool a) async {
    final f = await _pick('N8-GD-88-${a ? 'A' : 'B'}-…-nocodec.bin wählen');
    if (f == null) return;
    try {
      checkInstallImage(f.$2);
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
      return;
    }
    final v = versionFromName(f.$1);
    setState(() {
      release = null;
      if (a) {
        imgA = f.$2;
        nameA = f.$1;
        verA = v ?? 'Datei';
        done.remove('A');
      } else {
        imgB = f.$2;
        nameB = f.$1;
        verB = v ?? 'Datei';
        done.remove('B');
      }
    });
  }

  Future<void> _pickStock() async {
    final f = await _pick('Original-Firmware des GD-88 (A-Datei, B49E.D64.…) wählen');
    if (f == null || codec == null) return;
    final p = codec!.identify(f.$2, 'gd88');
    setState(() {
      stock = p == null ? null : f.$2;
      profile = p;
      stockName = p?.name;
    });
    _status(
      p == null
          ? 'Diese Datei ist keine unterstützte A-Datei. Unterstützt: '
                '${codec!.supportedNames('gd88').where((n) => n.contains(' A ')).join(', ')}'
          : 'Codec-Spender erkannt: ${p.name}',
      error: p == null,
    );
  }

  bool _cableOk() {
    final s = widget.state;
    if (s.port == null) {
      toast(context, 'Wähle zuerst unter Verbindung das Programmierkabel.', error: true);
      return false;
    }
    if (s.isBle) {
      toast(
        context,
        'Die Firmware flashst du nur mit dem Programmierkabel. Der Update-Modus des Geräts verträgt '
        'die Pausen einer Bluetooth-Verbindung nicht, und ein abgebrochener Flash-Vorgang lässt Chip A oder B leer '
        'zurück. Wähle unter Verbindung das Kabel.',
        error: true,
      );
      return false;
    }
    return true;
  }

  /// Welche Firmware läuft im Funkgerät? Fragt die N8-Firmware nach ihrer Version (wie „Verbindung prüfen“)
  Future<void> _query() async {
    final s = widget.state;
    if (s.port == null || s.busy) return;
    s.setBusy(true);
    setState(() => querying = true);
    ByteLink? link;
    try {
      link = await openLink(s.port!, bleChunk: s.bleChunk);
      final info = await Cps(link).info();
      s.setRadioFw(info?.git);
      if (info != null) await loadReleaseTags();
      _status(
        info == null
            ? 'Keine Antwort von einer N8-Firmware. Läuft die Original-Firmware oder schon der Update-Modus, ist das '
                  'in Ordnung.'
            : 'Im Funkgerät läuft N8 ${firmwareLabel(info.git)}.',
      );
    } catch (e) {
      _status('Fehler: $e', error: true);
    } finally {
      await link?.close();
      s.setBusy(false);
      if (mounted) setState(() => querying = false);
    }
  }

  Future<void> _flash(String chip) async {
    final img = chip == 'A' ? imgA : imgB;
    if (img == null || stock == null || codec == null) return;
    if (!_cableOk()) return;
    final Uint8List merged;
    try {
      merged = trimTail(mergeFromStock(codec!, chip == 'A' ? 'gd88' : 'gd88b', img, stock!));
    } catch (e) {
      return _status('Fehler beim Codec-Einbau: $e', error: true);
    }
    final ver = chip == 'A' ? verA : verB;
    await _write(
      chip,
      merged,
      stockFile: false,
      logText: 'Chip $chip mit N8-GD-88${ver != null ? ' $ver' : ''} geflasht (Codec: ${profile?.name})',
      doneText: chip == 'A'
          ? 'Chip A ist fertig. Jetzt P2 lange drücken, bis oben IAP_B steht, und Chip B flashen.'
          : 'Chip B ist fertig. Schalte das Funkgerät aus und wieder ein, damit die N8-Firmware startet. Lies danach '
                'den Codeplug.',
    );
  }

  /// Original-Firmware für einen Chip wählen: an der Prüfsumme erkannt (A- oder B-Datei des Herstellers), eine
  /// unbekannte Datei mit dem richtigen Anfang nur nach Rückfrage
  Future<void> _pickOriginal(String chip) async {
    final f = await _pick('Original-Firmware für Chip $chip wählen (${chip == 'A' ? 'B49E' : 'B49C'}.D64.…)');
    if (f == null || codec == null) return;
    final b = f.$2;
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
      final ok = await confirm(
        context,
        'Diese Datei kennt das CPS nicht (${b.length} Bytes). Sie beginnt wie eine Original-Firmware, aber ob sie für '
        'Chip $chip passt, lässt sich nicht prüfen. Nur schreiben, wenn sie sicher die $chip-Datei aus dem '
        'Radioddity-Paket ist. Trotzdem verwenden?',
      );
      if (!ok) return;
      name = 'unbekannte Datei (${b.length} Bytes, ${sha256Hex(b).substring(0, 12)}…)';
    }
    setState(() {
      if (chip == 'A') {
        origA = b;
        origNameA = name;
        done.remove('origA');
      } else {
        origB = b;
        origNameB = name;
        done.remove('origB');
      }
    });
  }

  Future<void> _restore(String chip) async {
    final img = chip == 'A' ? origA : origB;
    if (img == null || !_cableOk()) return;
    final ok = await confirm(
      context,
      'Chip $chip wird komplett gelöscht und mit der Original-Firmware beschrieben (voller Flash, 1 MB). Die '
      'N8-Firmware und ihr Codec-Bereich auf diesem Chip sind danach weg. Weiter?',
    );
    if (!ok) return;
    final Uint8List full;
    try {
      full = fullFlashImage(img);
    } catch (e) {
      return _status('Fehler: $e', error: true);
    }
    await _write(
      chip,
      full,
      stockFile: true,
      logText: 'Chip $chip auf Original-Firmware zurückgesetzt (${chip == 'A' ? origNameA : origNameB})',
      doneText: chip == 'A'
          ? 'Chip A trägt wieder die Original-Firmware. Jetzt P2 lange drücken, bis oben IAP_B steht, und Chip B '
                'zurücksetzen.'
          : 'Chip B trägt wieder die Original-Firmware. Schalte das Funkgerät aus und wieder ein und schreibe dann '
                'den gesicherten Codeplug mit der Radioddity-CPS zurück.',
    );
  }

  Future<void> _write(
    String chip,
    Uint8List image, {
    required bool stockFile,
    required String logText,
    required String doneText,
  }) async {
    final s = widget.state;
    final key = stockFile ? 'orig$chip' : chip;
    setState(() {
      running = true;
      stopFlag = false;
      activeChip = chip;
      phase = ChipState.waiting;
      progress.remove(key);
      failed.remove(key);
      done.remove(key);
    });
    _status('Warte auf den Update-Modus IAP_$chip …');
    s.setBusy(true);
    ByteLink? link;
    try {
      link = SerialLink.open(s.port!);
      final iap = Iap(link);
      // Schon im Update-Modus? Sonst auf das Banner warten (P2 halten und einschalten)
      final v = await iap.probe();
      if (v != null && v != 'IAP') setState(() => loader = v);
      if (v == null) await iap.waitBanner(120000, stop: () => stopFlag);
      setState(() => phase = ChipState.erasing);
      _status('Chip $chip: lösche …');
      await iap.write(
        image,
        stock: stockFile,
        stop: () => stopFlag,
        onPhase: (ph) {
          setState(() => phase = ph == 'erase' ? ChipState.erasing : ChipState.writing);
          _status(ph == 'erase' ? 'Chip $chip: lösche …' : 'Chip $chip: schreibe …');
        },
        onPage: (i, n) => setState(() => progress[key] = i / n),
      );
      done.add(key);
      progress[key] = 1;
      // Was jetzt im Funkgerät steckt, steht fest; die alte Angabe gilt nicht mehr
      s.setRadioFw(null);
      s.log(logText);
      _status(doneText);
    } catch (e) {
      failed.add(key);
      _status('Fehler: $e', error: true);
      s.log('Flashen Chip $chip fehlgeschlagen: $e');
    } finally {
      await link?.close();
      s.setBusy(false);
      if (mounted) {
        setState(() {
          running = false;
          activeChip = null;
        });
      }
    }
  }

  ChipState phase = ChipState.waiting;

  ChipState _chipState(String chip) {
    final key = restoreMode ? 'orig$chip' : chip;
    if (running && activeChip == chip) return phase;
    if (failed.contains(key)) return ChipState.error;
    if (done.contains(key)) return ChipState.done;
    return _canFlash(chip) ? ChipState.ready : ChipState.open;
  }

  bool _canFlash(String chip) => restoreMode
      ? (chip == 'A' ? origA : origB) != null
      : (chip == 'A' ? imgA : imgB) != null && stock != null && codec != null;

  /// Der nächste Schritt, wenn gerade keine Meldung ansteht
  String _nextStep() {
    final s = widget.state;
    if (s.port == null) return 'Wähle unter Gerät › Verbindung das Programmierkabel.';
    if (s.isBle) return 'Die Firmware flashst du nur mit dem Programmierkabel. Wähle unter Verbindung das Kabel.';
    final key = restoreMode ? 'orig' : '';
    if (restoreMode) {
      if (origA == null && origB == null) {
        return 'Wähle die Original-Dateien für Chip A und B aus dem Radioddity-Paket.';
      }
    } else {
      if (imgA == null || imgB == null) return 'Lade die Firmware von GitHub oder wähle die Dateien A und B.';
      if (stock == null) return 'Wähle die A-Datei der Original-Firmware als Codec-Spender.';
    }
    if (!done.contains('${key}A')) {
      return 'Schalte das Funkgerät aus, halte P2 und schalte es wieder ein, bis oben IAP_A steht. Wähle dann '
          '„Chip A ${restoreMode ? 'zurücksetzen' : 'flashen'}“.';
    }
    if (!done.contains('${key}B')) {
      return 'Drücke P2 lange, bis oben IAP_B steht, und wähle dann „Chip B ${restoreMode ? 'zurücksetzen' : 'flashen'}“.';
    }
    return restoreMode
        ? 'Beide Chips sind fertig. Schalte das Funkgerät aus und wieder ein und schreibe dann den gesicherten '
              'Codeplug zurück.'
        : 'Beide Chips sind fertig. Schalte das Funkgerät aus und wieder ein und lies dann den Codeplug.';
  }

  void _help() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Firmware flashen: Hilfe'),
      content: const SizedBox(
        width: 640,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              N8Note(
                'Sichere vor dem ersten Flashen die Original-Firmware und den Codeplug mit der Hersteller-Software. '
                'Zurück zur Original-Firmware geht jederzeit über denselben Update-Modus, auf dieser Seite unter '
                '„Original“ oder mit dem Radioddity-Updater.',
                color: n8Warn,
                icon: Icons.warning_amber,
              ),
              SizedBox(height: 12),
              _HelpItem(
                '1. N8-Firmware',
                'Lädt die Dateien für Chip A und B aus dem neuesten Release auf GitHub. Alternativ wählst du die '
                    'Dateien N8-GD-88-A-…-nocodec.bin und N8-GD-88-B-…-nocodec.bin selbst.',
              ),
              _HelpItem(
                '2. Codec-Spender',
                'Die A-Datei (B49E.D64.…) aus dem Firmware-Paket von radioddity.com. Das CPS setzt den Sprach-Codec '
                    'daraus auf diesem Rechner in die N8-Firmware ein, für beide Chips.',
              ),
              _HelpItem(
                '3. Chip A (Hauptchip)',
                'Schalte das Funkgerät aus und stecke das Kabel in die K1-Buchse. Halte die obere Seitentaste P2 und '
                    'schalte mit dem Lautstärkeknopf ein, bis die LED rot leuchtet und oben „IAP_A“ steht. Lass P2 dann '
                    'los.',
              ),
              _HelpItem(
                '4. Chip B (zweiter Empfänger)',
                'Drücke im Update-Modus P2 lange, bis oben „IAP_B“ steht. Es kann mehr als einen Versuch brauchen.',
              ),
              _HelpItem(
                'Zurück zur Original-Firmware',
                'Schreibt die Original-Firmware des Herstellers zurück. Der ganze Anwendungsbereich des Chips (1 MB) '
                    'wird gelöscht und neu beschrieben, so bleibt nichts von N8 stehen. Loader, Kalibrierung und '
                    'Display-Eintrag bleiben erhalten. Die Dateien stammen aus dem Firmware-Paket von radioddity.com: '
                    'B49E.D64.… für Chip A, B49C.D64.… für Chip B. Das CPS erkennt sie an der Prüfsumme. Schreibe danach '
                    'den gesicherten Codeplug mit der Radioddity-CPS zurück.',
              ),
              _HelpItem(
                'Symbole und Startbild',
                'Symbole, Schriften und Startbild der Original-Firmware liegen im Datenspeicher des Geräts, nicht in '
                    'der Firmware-Datei. Die N8-Firmware schreibt dort nur in ihren eigenen Bereich (4 MB am oberen Ende) '
                    'und lässt die Werksdaten unberührt. Nach dem Zurücksetzen findet die Original-Firmware ihre Symbole '
                    'deshalb so vor, wie sie waren, und du musst sie nicht neu aufspielen.',
              ),
            ],
          ),
        ),
      ),
      actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Schließen'))],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final fw = s.radioFw == null ? null : firmwareLabel(s.radioFw!);
    final display = FlashDisplay(
      port: s.port == null ? null : s.portLabel,
      ble: s.isBle,
      restore: restoreMode,
      radioFw: fw == null || fw == s.radioFw ? s.radioFw : '$fw · ${s.radioFw}',
      loader: loader,
      querying: querying,
      onQuery: s.port == null || s.busy ? null : _query,
      chips: [
        for (final c in const ['A', 'B'])
          ChipLine(
            chip: c,
            label: c == 'A' ? 'Hauptchip' : 'Empfänger',
            from: restoreMode && fw != null ? 'N8 $fw' : fw,
            to: restoreMode ? (c == 'A' ? origNameA : origNameB) : (c == 'A' ? verA : verB),
            state: _chipState(c),
            progress: progress[restoreMode ? 'orig$c' : c],
          ),
      ],
      codec: restoreMode ? null : (stockName ?? ''),
      message: running || statusError ? status! : _nextStep(),
      note: running || statusError ? null : status,
      error: statusError,
      running: running,
      onStop: running ? () => stopFlag = true : null,
      onHelp: _help,
    );
    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= 900;
        final actions = restoreMode ? _restoreActions(!wide) : _flashActions(!wide);
        final body = wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: display),
                  const SizedBox(width: 12),
                  SizedBox(width: 290, child: actions),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: display),
                  const SizedBox(height: 12),
                  actions,
                ],
              );
        final page = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Firmware flashen', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                ),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      label: Text('N8 installieren'),
                      icon: Icon(Icons.system_update_alt, size: 18),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text('Original'),
                      icon: Icon(Icons.settings_backup_restore, size: 18),
                    ),
                  ],
                  selected: {restoreMode},
                  showSelectedIcon: false,
                  onSelectionChanged: running
                      ? null
                      : (v) => setState(() {
                          restoreMode = v.first;
                          status = null;
                        }),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (wide || c.maxHeight >= 560) Expanded(child: body) else SizedBox(height: 520, child: body),
          ],
        );
        // Nur ein winziges Fenster bekommt einen Rollbalken
        return Padding(
          padding: const EdgeInsets.all(16),
          child: c.maxHeight >= 420 && (wide || c.maxHeight >= 560)
              ? page
              : SingleChildScrollView(child: SizedBox(height: 600, child: page)),
        );
      },
    );
  }

  Widget _flashActions(bool grid) {
    final s = widget.state;
    final cable = s.port != null && !s.isBle;
    return _ActionPanel(
      grid: grid,
      footer: const _Backup(),
      children: [
        _ActionStep(
          n: 1,
          title: 'Firmware',
          ok: imgA != null && imgB != null,
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              FilledButton.icon(
                onPressed: running ? null : _download,
                icon: const Icon(Icons.cloud_download_outlined, size: 18),
                label: const Text('Neueste von GitHub'),
              ),
              OutlinedButton(onPressed: running ? null : () => _pickImage(true), child: const Text('Datei A …')),
              OutlinedButton(onPressed: running ? null : () => _pickImage(false), child: const Text('Datei B …')),
            ],
          ),
        ),
        _ActionStep(
          n: 2,
          title: 'Codec-Spender',
          ok: stock != null,
          child: OutlinedButton.icon(
            onPressed: running ? null : _pickStock,
            icon: const Icon(Icons.file_open_outlined, size: 18),
            label: const Text('A-Datei (B49E.D64.…)'),
          ),
        ),
        _ActionStep(
          n: 3,
          title: 'Chip A  ·  IAP_A',
          ok: done.contains('A'),
          child: FilledButton.icon(
            onPressed: !_canFlash('A') || !cable || running ? null : () => _flash('A'),
            icon: const Icon(Icons.system_update_alt, size: 18),
            label: const Text('Chip A flashen'),
          ),
        ),
        _ActionStep(
          n: 4,
          title: 'Chip B  ·  IAP_B',
          ok: done.contains('B'),
          child: FilledButton.icon(
            onPressed: !_canFlash('B') || !cable || running ? null : () => _flash('B'),
            icon: const Icon(Icons.system_update_alt, size: 18),
            label: const Text('Chip B flashen'),
          ),
        ),
      ],
    );
  }

  Widget _restoreActions(bool grid) {
    final s = widget.state;
    final cable = s.port != null && !s.isBle;
    return _ActionPanel(
      grid: grid,
      footer: const _Backup(
        text:
            'Schreibe danach den gesicherten Codeplug mit der Radioddity-CPS zurück. Symbole und Startbild '
            'bleiben erhalten.',
      ),
      children: [
        _ActionStep(
          n: 1,
          title: 'Original-Dateien',
          ok: origA != null && origB != null,
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              OutlinedButton(onPressed: running ? null : () => _pickOriginal('A'), child: const Text('Original A …')),
              OutlinedButton(onPressed: running ? null : () => _pickOriginal('B'), child: const Text('Original B …')),
            ],
          ),
        ),
        _ActionStep(
          n: 2,
          title: 'Chip A  ·  IAP_A',
          ok: done.contains('origA'),
          child: FilledButton.icon(
            onPressed: !_canFlash('A') || !cable || running ? null : () => _restore('A'),
            icon: const Icon(Icons.settings_backup_restore, size: 18),
            label: const Text('Chip A zurücksetzen'),
          ),
        ),
        _ActionStep(
          n: 3,
          title: 'Chip B  ·  IAP_B',
          ok: done.contains('origB'),
          child: FilledButton.icon(
            onPressed: !_canFlash('B') || !cable || running ? null : () => _restore('B'),
            icon: const Icon(Icons.settings_backup_restore, size: 18),
            label: const Text('Chip B zurücksetzen'),
          ),
        ),
      ],
    );
  }
}

class _Backup extends StatelessWidget {
  final String text;
  const _Backup({
    this.text =
        'Sichere vor dem ersten Flashen die Original-Firmware und den Codeplug mit der '
        'Hersteller-Software.',
  });
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Icon(Icons.warning_amber, size: 16, color: n8Warn),
      const SizedBox(width: 6),
      Expanded(
        child: Text(text, style: const TextStyle(fontSize: 12, color: n8Dim)),
      ),
    ],
  );
}

class _HelpItem extends StatelessWidget {
  final String title, text;
  const _HelpItem(this.title, this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600, color: n8Blue),
        ),
        const SizedBox(height: 2),
        Text(text),
      ],
    ),
  );
}

/// Die Schritte rechts neben dem Display, auf schmalen Fenstern darunter in zwei Spalten
class _ActionPanel extends StatelessWidget {
  final List<Widget> children;
  final bool grid;
  final Widget? footer;
  const _ActionPanel({required this.children, this.grid = false, this.footer});
  @override
  Widget build(BuildContext context) {
    final List<Widget> rows;
    if (grid) {
      rows = [
        for (var i = 0; i < children.length; i += 2)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: children[i]),
              const SizedBox(width: 12),
              Expanded(child: i + 1 < children.length ? children[i + 1] : const SizedBox()),
            ],
          ),
      ];
    } else {
      rows = children;
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: grid ? MainAxisSize.min : MainAxisSize.max,
          children: [
            ...rows.expand((w) => [w, const SizedBox(height: 10)]).toList()..removeLast(),
            // Der Hinweis unten füllt nur die freie Höhe neben dem Display; unter dem Display entfällt er
            if (footer != null && !grid) ...[const Spacer(), footer!],
          ],
        ),
      ),
    );
  }
}

class _ActionStep extends StatelessWidget {
  final int n;
  final String title;
  final bool ok;
  final Widget child;
  const _ActionStep({required this.n, required this.title, required this.ok, required this.child});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Icon(ok ? Icons.check_circle : Icons.radio_button_unchecked, size: 16, color: ok ? n8Good : n8Dim),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '$n. $title',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      const SizedBox(height: 6),
      child,
    ],
  );
}

/// Eine Chip-Zeile auf dem Display
class ChipLine {
  final String chip, label;
  final String? from, to;
  final ChipState state;
  final double? progress;
  const ChipLine({required this.chip, required this.label, this.from, this.to, required this.state, this.progress});
}

// Farben des Displays, wie auf dem Funkgerät
const _lcdBg = Color(0xFF060A14);
const _lcdText = Color(0xFFE6EEF8);
const _lcdGreen = Color(0xFF30C860);
const _lcdSeg = Color(0xFF1C2A3D);
const _mono = TextStyle(fontFamily: 'monospace', fontFamilyFallback: ['Consolas', 'Menlo', 'DejaVu Sans Mono']);

/// Alles, was beim Flashen zählt, auf einem Display im Stil der N8-Firmware: Statuszeile, Gerät, zwei Chip-Zeilen mit
/// Version alt → neu und Balken, Codec, Meldung und Softkey-Zeile. Eigenständig gezeichnet, keine Kopie eines Geräts.
class FlashDisplay extends StatelessWidget {
  final String? port, radioFw, loader, codec;
  final bool ble, restore, querying, running, error;
  final VoidCallback? onQuery, onStop, onHelp;
  final List<ChipLine> chips;
  final String message;

  /// Die letzte Meldung (z. B. „Release geladen“), klein über dem nächsten Schritt
  final String? note;
  const FlashDisplay({
    super.key,
    required this.port,
    required this.ble,
    required this.restore,
    required this.radioFw,
    required this.loader,
    required this.querying,
    required this.onQuery,
    required this.chips,
    required this.codec,
    required this.message,
    this.note,
    required this.error,
    required this.running,
    required this.onStop,
    required this.onHelp,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      // Die Schrift wächst mit dem Display, damit es auf großen Fenstern wie ein Display wirkt und auf kleinen passt
      final f = (c.maxHeight / 24 < c.maxWidth / 34 ? c.maxHeight / 24 : c.maxWidth / 34).clamp(12.0, 26.0);
      return Container(
        decoration: BoxDecoration(
          color: _lcdBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: n8Line, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: DefaultTextStyle(
          style: _mono.copyWith(color: _lcdText, fontSize: f),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _statusBar(f),
              Padding(padding: EdgeInsets.fromLTRB(f * 0.7, f * 0.5, f * 0.7, 0), child: _deviceLine(f)),
              // Die Chip-Zeilen verteilen sich über die freie Höhe, wie die Kanalzeilen auf dem Funkgerät
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final ch in chips) ...[
                      Divider(height: f * 0.9, thickness: 1, color: n8Line),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: f * 0.7),
                        child: _chip(ch, f),
                      ),
                    ],
                    Divider(height: f * 0.9, thickness: 1, color: n8Line),
                    if (codec != null)
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: f * 0.7),
                        child: _kv(
                          'CODEC',
                          codec!.isEmpty ? '– A-Datei fehlt' : codec!,
                          f,
                          color: codec!.isEmpty ? n8Warn : _lcdGreen,
                        ),
                      ),
                  ],
                ),
              ),
              if (note != null)
                Padding(
                  padding: EdgeInsets.fromLTRB(f * 0.7, 0, f * 0.7, f * 0.3),
                  child: Text(
                    '› $note',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: f * 0.7, color: n8Dim),
                  ),
                ),
              _message(f),
              _softkeys(f),
            ],
          ),
        ),
      );
    },
  );

  Widget _statusBar(double f) {
    final String state;
    final Color sc;
    final busy = chips.any((c) => c.state.index >= ChipState.waiting.index && c.state.index <= ChipState.writing.index);
    if (error) {
      (state, sc) = ('FEHLER', n8Bad);
    } else if (busy) {
      (state, sc) = ('IAP', n8Warn);
    } else if (chips.every((c) => c.state == ChipState.done)) {
      (state, sc) = ('FERTIG', _lcdGreen);
    } else {
      (state, sc) = ('BEREIT', _lcdGreen);
    }
    final conn = port == null ? 'KEIN ANSCHLUSS' : (ble ? 'BT · NUR KABEL' : port!);
    return Container(
      color: n8Blue,
      padding: EdgeInsets.symmetric(horizontal: f * 0.4, vertical: f * 0.15),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: Colors.black, fontWeight: FontWeight.w700, fontSize: f * 0.85),
        child: Row(
          children: [
            _badge(state, sc, f * 0.85, fg: Colors.black),
            SizedBox(width: f * 0.5),
            Icon(ble ? Icons.bluetooth : Icons.usb, size: f, color: port == null || ble ? n8Bad : Colors.black),
            SizedBox(width: f * 0.2),
            Expanded(
              child: Text(
                conn,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: port == null || ble ? n8Bad : Colors.black),
              ),
            ),
            Text(restore ? 'ORIGINAL' : 'N8'),
          ],
        ),
      ),
    );
  }

  Widget _deviceLine(double f) => Row(
    children: [
      Text(
        'GERÄT ',
        style: TextStyle(color: n8Dim, fontSize: f * 0.8),
      ),
      Expanded(
        child: Text(
          radioFw != null ? 'N8 $radioFw' : (loader != null ? 'Update-Modus $loader' : 'unbekannt'),
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: radioFw != null ? _lcdText : n8Dim),
        ),
      ),
      SizedBox(
        height: f * 1.4,
        child: TextButton.icon(
          onPressed: running || querying ? null : onQuery,
          style: TextButton.styleFrom(
            padding: EdgeInsets.symmetric(horizontal: f * 0.4),
            visualDensity: VisualDensity.compact,
          ),
          icon: querying
              ? SizedBox(width: f * 0.8, height: f * 0.8, child: const CircularProgressIndicator(strokeWidth: 2))
              : Icon(Icons.refresh, size: f),
          label: Text('Abfragen', style: TextStyle(fontSize: f * 0.7)),
        ),
      ),
    ],
  );

  Widget _chip(ChipLine ch, double f) {
    final (label, color) = switch (ch.state) {
      ChipState.open => ('OFFEN', n8Dim),
      ChipState.ready => ('BEREIT', n8Blue),
      ChipState.waiting => ('WARTE', n8Warn),
      ChipState.erasing => ('LÖSCHT', n8Warn),
      ChipState.writing => ('SCHREIBT', n8Warn),
      ChipState.done => ('FERTIG', _lcdGreen),
      ChipState.error => ('FEHLER', n8Bad),
    };
    final active = ch.state.index >= ChipState.waiting.index && ch.state.index <= ChipState.writing.index;
    final p = ch.state == ChipState.done ? 1.0 : (ch.progress ?? 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: f * 1.5,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: ch.state == ChipState.done ? _lcdGreen : (active ? n8Warn : null),
                border: Border.all(color: ch.state == ChipState.done ? _lcdGreen : (active ? n8Warn : n8Dim)),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Text(
                ch.chip,
                style: TextStyle(
                  fontSize: f * 1.2,
                  fontWeight: FontWeight.w700,
                  color: ch.state == ChipState.done || active ? Colors.black : _lcdText,
                ),
              ),
            ),
            SizedBox(width: f * 0.5),
            Text(
              ch.label,
              style: TextStyle(fontSize: f * 1.05, fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            _badge(label, color, f * 0.8),
          ],
        ),
        SizedBox(height: f * 0.3),
        Row(
          children: [
            Text(
              'ALT ',
              style: TextStyle(color: n8Dim, fontSize: f * 0.75),
            ),
            Flexible(
              child: Text(
                ch.from ?? '–',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: n8Dim, fontSize: f * 0.9),
              ),
            ),
            Text(
              '  →  ',
              style: TextStyle(color: n8Dim, fontSize: f * 0.9),
            ),
            Text(
              'NEU ',
              style: TextStyle(color: n8Dim, fontSize: f * 0.75),
            ),
            Flexible(
              flex: 2,
              child: Text(
                ch.to ?? '–',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: ch.to == null ? n8Dim : _lcdGreen,
                  fontSize: f * 0.9,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: f * 0.35),
        Row(
          children: [
            Expanded(
              child: SegmentBar(
                value: p,
                height: f * 0.8,
                color: ch.state == ChipState.error ? n8Bad : (p >= 1 ? _lcdGreen : n8Blue),
              ),
            ),
            SizedBox(
              width: f * 3.2,
              child: Text(
                active || p > 0 ? '${(p * 100).round()} %' : '',
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: f * 0.85),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Der nächste Schritt oder die letzte Meldung, unten über den Softkeys
  Widget _message(double f) {
    final color = error ? n8Bad : n8Blue;
    return Container(
      margin: EdgeInsets.fromLTRB(f * 0.7, 0, f * 0.7, f * 0.6),
      padding: EdgeInsets.fromLTRB(f * 0.6, f * 0.4, f * 0.6, f * 0.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        border: Border(left: BorderSide(color: color, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            error ? 'FEHLER' : (running ? 'LÄUFT' : 'NÄCHSTER SCHRITT'),
            style: TextStyle(fontSize: f * 0.65, color: n8Dim, letterSpacing: 1),
          ),
          SizedBox(height: f * 0.2),
          Text(
            message,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: f * 0.85, color: color, height: 1.3),
          ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v, double f, {Color color = _lcdText}) => Row(
    children: [
      Text(
        '$k ',
        style: TextStyle(color: n8Dim, fontSize: f * 0.8),
      ),
      Expanded(
        child: Text(
          v,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: color, fontSize: f * 0.9),
        ),
      ),
    ],
  );

  Widget _softkeys(double f) => Container(
    color: n8Panel2,
    padding: EdgeInsets.symmetric(horizontal: f * 0.3),
    child: Row(
      children: [
        TextButton.icon(
          onPressed: onHelp,
          icon: Icon(Icons.help_outline, size: f),
          label: Text('Hilfe', style: _mono.copyWith(fontSize: f * 0.8)),
        ),
        const Spacer(),
        if (onStop != null)
          TextButton.icon(
            onPressed: onStop,
            style: TextButton.styleFrom(foregroundColor: n8Bad),
            icon: Icon(Icons.stop, size: f),
            label: Text('Abbrechen', style: _mono.copyWith(fontSize: f * 0.8)),
          ),
      ],
    ),
  );

  Widget _badge(String text, Color color, double size, {Color? fg}) => Container(
    padding: EdgeInsets.symmetric(horizontal: size * 0.35, vertical: size * 0.05),
    decoration: BoxDecoration(
      color: fg == null ? null : color,
      border: Border.all(color: fg == null ? color : Colors.black.withValues(alpha: 0.4)),
      borderRadius: BorderRadius.circular(3),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: fg ?? color),
    ),
  );
}

/// Ein Balken aus Segmenten wie das S-Meter der N8-Firmware
class SegmentBar extends StatelessWidget {
  final double value;
  final double height;
  final Color color;
  final int segments;
  const SegmentBar({super.key, required this.value, required this.height, required this.color, this.segments = 24});
  @override
  Widget build(BuildContext context) {
    final lit = (value.clamp(0.0, 1.0) * segments).ceil();
    return SizedBox(
      height: height,
      child: Row(
        children: [
          for (var i = 0; i < segments; i++) ...[
            if (i > 0) const SizedBox(width: 2),
            Expanded(child: Container(color: i < lit ? color : _lcdSeg)),
          ],
        ],
      ),
    );
  }
}
