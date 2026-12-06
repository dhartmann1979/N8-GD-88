// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../src/kv.dart';
import '../src/state.dart';
import 'pages_codeplug.dart';
import 'pages_device.dart';
import 'theme.dart';

/// Grundeinstellungen des Funkgeräts im Codeplug: Betriebsart (Amateurfunk/Freifunk) und Hinweistöne. Sie stehen im
/// Einstellungsbereich des Codeplugs (kv.dart) und gelten nach „Codeplug schreiben“. Als Vorlage sichern und laden.
class BasicsPage extends StatefulWidget {
  final AppState state;
  final void Function(String) go;
  const BasicsPage({super.key, required this.state, required this.go});
  @override
  State<BasicsPage> createState() => _BasicsPageState();
}

class _BasicsPageState extends State<BasicsPage> {
  bool withIdentity = true;

  void _set(int key, bool? v) {
    widget.state.codeplug!.kv.setBool(key, v);
    widget.state.changed();
    setState(() {});
  }

  Future<void> _save() async {
    final cp = widget.state.codeplug!;
    final text = withIdentity
        ? BasicsPreset.toJson(cp.kv, callsign: cp.callsign, dmrId: cp.dmrId, boot1: cp.bootLine1, boot2: cp.bootLine2)
        : BasicsPreset.toJson(cp.kv);
    final uri = await FilePicker.saveFile(
        dialogTitle: 'Grundeinstellungen als Vorlage sichern',
        fileName: 'gd88-grundeinstellungen.n8set',
        bytes: Uint8List.fromList(utf8.encode(text)));
    if (uri == null) return;
    if (mounted) toast(context, 'Vorlage gesichert: ${uri.toFilePath()}');
  }

  Future<void> _load() async {
    final f = await FilePicker.pickFile(dialogTitle: 'Vorlage öffnen (.n8set)');
    if (f == null) return;
    final Map<String, Object?> p;
    try {
      p = BasicsPreset.parse(utf8.decode(await f.readAsBytes(), allowMalformed: true));
    } on FormatException catch (e) {
      if (mounted) toast(context, e.message, error: true);
      return;
    }
    final cp = widget.state.codeplug!;
    final n = BasicsPreset.applyKeys(p, cp.kv);
    var id = false;
    if (withIdentity) {
      final cs = p['callsign'], dmr = p['dmrId'], b1 = p['bootLine1'], b2 = p['bootLine2'];
      if (cs is String) {
        cp.callsign = cs.length > 8 ? cs.substring(0, 8) : cs;
        id = true;
      }
      if (dmr is int && dmr >= 0 && dmr <= 16777215) {
        cp.dmrId = dmr;
        id = true;
      }
      if (b1 is String) cp.bootLine1 = b1.length > 16 ? b1.substring(0, 16) : b1;
      if (b2 is String) cp.bootLine2 = b2.length > 16 ? b2.substring(0, 16) : b2;
    }
    widget.state.changed();
    setState(() {});
    if (mounted) {
      toast(context, 'Vorlage geladen: $n Einstellungen${id ? ', Rufzeichen und DMR-ID' : ''} übernommen. '
          'Mit „Codeplug schreiben“ kommen sie ins Funkgerät.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cp = widget.state.codeplug;
    if (cp == null) return needCodeplug(widget.go);
    final kv = cp.kv;
    final locked = kv.state == KvState.newer;
    final mode = kv.getBool(KvKey.freifunk);
    final border = kv.getBool(KvKey.ffBorder);
    return PageFrame(title: 'Grundeinstellungen', children: [
      if (locked)
        const N8Note(
            'Dieses Funkgerät hat einen neueren Einstellungsbereich, als dieser CPS kennt. Die Grundeinstellungen bleiben, '
            'wie sie im Gerät stehen. Bitte den CPS aktualisieren.',
            color: n8Warn, icon: Icons.warning_amber_outlined)
      else
        const N8Note(
            'Diese Einstellungen stehen im Codeplug und gelten nach „Codeplug schreiben“. „Gerät entscheidet“ lässt eine '
            'Einstellung aus dem Codeplug weg: Das Funkgerät behält dann, was am Gerät eingestellt ist. Alles andere '
            'setzt der Codeplug bei jedem Schreiben neu, auch wenn am Gerät inzwischen umgeschaltet wurde.'),
      N8Block(
        title: 'Betriebsart',
        icon: Icons.swap_horiz,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('Amateurfunk (AFU)'), icon: Icon(Icons.cell_tower)),
              ButtonSegment(value: 1, label: Text('Freifunk'), icon: Icon(Icons.wifi_tethering)),
              ButtonSegment(value: 2, label: Text('Gerät entscheidet'), icon: Icon(Icons.settings_remote_outlined)),
            ],
            selected: {mode == null ? 2 : (mode ? 1 : 0)},
            onSelectionChanged: locked ? null : (s) => _set(KvKey.freifunk, s.first == 2 ? null : s.first == 1),
          ),
          const SizedBox(height: 12),
          Text(switch (mode) {
            false => 'Amateurfunk: Senden auf allen Bändern frei. Auf den PMR446- und Freenet-Kanälen gelten trotzdem '
                'deren Grenzen (500 mW und 1 W, 12,5 kHz).',
            true => 'Freifunk: Senden nur auf den 16 PMR446-Kanälen (FM und DMR, bis 500 mW) und den 6 Freenet-Kanälen '
                '(FM und DMR, bis ${border == true ? '500 mW im Grenzstreifen' : '1 W'}). Kleinere Stufen sind frei wählbar. '
                'Hören geht überall, auch im Amateurfunk.',
            null => 'Der Codeplug legt die Betriebsart nicht fest. Am Gerät schaltet die Kachel „Betriebsart“ im Menü um.',
          }),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 12),
          _tone('Grenzstreifen Belgien/Polen (10 km): Freenet höchstens 500 mW', KvKey.ffBorder, kv, locked),
          Text(switch (border) {
            true => 'Grenzstreifen an: Auf Freenet sendet das Gerät höchstens mit 500 mW, in beiden Betriebsarten. '
                'Am Gerät: Einstellungen › Sprechen & Hören › Grenzstreifen BE/PL.',
            false => 'Grenzstreifen aus: Freenet bis 1 W (Vfg. 45/2025).',
            null => 'Der Codeplug legt den Grenzstreifen nicht fest. Am Gerät: Einstellungen › Sprechen & Hören › '
                'Grenzstreifen BE/PL.',
          }, style: const TextStyle(color: n8Dim)),
        ]),
      ),
      BlockRow(children: [
        N8Block(
          title: 'Hinweistöne',
          icon: Icons.volume_up_outlined,
          child: Column(children: [
            _tone('Ton am Ende eines gehörten DMR-Rufs', KvKey.callEndTone, kv, locked),
            _tone('Warnton vor der Sendezeitbegrenzung', KvKey.totWarnTone, kv, locked),
            _tone('Akku-Warntöne', KvKey.batteryTone, kv, locked),
            _tone('Ton bei abgelehntem Senden', KvKey.txDenyTone, kv, locked),
          ]),
        ),
        N8Block(
          title: 'Vorlage',
          icon: Icons.bookmark_border,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Grundeinstellungen in eine Datei sichern und in einen anderen Codeplug laden, zum Beispiel um '
                'mehrere Geräte gleich voreinzustellen.'),
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: withIdentity,
              onChanged: (v) => setState(() => withIdentity = v ?? true),
              title: const Text('Rufzeichen, DMR-ID und Startbild mit sichern und laden'),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton.icon(onPressed: _save, icon: const Icon(Icons.save_alt), label: const Text('Als Vorlage sichern')),
              OutlinedButton.icon(
                  onPressed: locked ? null : _load, icon: const Icon(Icons.file_open_outlined), label: const Text('Vorlage laden')),
            ]),
          ]),
        ),
      ]),
      const N8Note(
          'Rufzeichen, DMR-ID und Startbild stehen unter Codeplug › Allgemein. Den ganzen Codeplug mit allen Kanälen '
          'sicherst du unter Gerät › Projekte oder als Abbild-Datei.'),
    ]);
  }

  Widget _tone(String label, int key, KvArea kv, bool locked) {
    final v = kv.getBool(key);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 12),
        DropdownButton<int>(
          value: v == null ? 2 : (v ? 1 : 0),
          onChanged: locked ? null : (x) => _set(key, x == 2 ? null : x == 1),
          items: const [
            DropdownMenuItem(value: 1, child: Text('An')),
            DropdownMenuItem(value: 0, child: Text('Aus')),
            DropdownMenuItem(value: 2, child: Text('Gerät entscheidet')),
          ],
        ),
      ]),
    );
  }
}
