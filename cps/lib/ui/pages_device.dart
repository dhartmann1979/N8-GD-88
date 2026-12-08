// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../src/ble.dart';
import '../src/codeplug.dart';
import '../src/cps.dart';
import '../src/link.dart';
import '../src/state.dart';
import 'theme.dart';

class PageFrame extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final List<Widget> actions;
  const PageFrame({super.key, required this.title, required this.children, this.actions = const []});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Row(children: [
        Expanded(child: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
        ...actions,
      ]),
      const SizedBox(height: 12),
      ...children.expand((w) => [w, const SizedBox(height: 12)]),
    ],
  );
}

/// Zwei gleich hohe Blöcke nebeneinander (auf schmalen Fenstern untereinander)
class BlockRow extends StatelessWidget {
  final List<Widget> children;
  const BlockRow({super.key, required this.children});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
    if (c.maxWidth < 800) {
      return Column(children: children.expand((w) => [w, const SizedBox(height: 12)]).toList()..removeLast());
    }
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(child: children[i]),
        ],
      ]),
    );
  });
}

class HomePage extends StatelessWidget {
  final AppState state;
  final void Function(String) go;
  const HomePage({super.key, required this.state, required this.go});
  @override
  Widget build(BuildContext context) {
    final cp = state.codeplug;
    return PageFrame(title: 'Übersicht', children: [
      BlockRow(children: [
        N8Block(
          title: 'Funkgerät',
          icon: Icons.usb,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(state.port == null ? 'Noch kein Anschluss gewählt.' : 'Anschluss: ${state.portLabel}'),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton.icon(onPressed: () => go('connect'), icon: const Icon(Icons.usb), label: const Text('Verbindung')),
              OutlinedButton.icon(onPressed: () => go('transfer'), icon: const Icon(Icons.sync_alt), label: const Text('Lesen & Schreiben')),
            ]),
          ]),
        ),
        N8Block(
          title: 'Codeplug',
          icon: Icons.list_alt,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (cp == null)
              const Text('Noch kein Codeplug geladen. Lies ihn aus dem Funkgerät oder öffne ein Projekt.')
            else
              Text('${state.projectName}\n${cp.channels.length} Kanäle · ${cp.zones.length} Zonen · '
                  '${cp.contacts.length} Kontakte · ${cp.groups.length} RX-Gruppen\n'
                  'Rufzeichen ${cp.callsign.isEmpty ? '–' : cp.callsign} · DMR-ID ${cp.dmrId == 0 ? '–' : cp.dmrId}'),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton.icon(onPressed: () => go('projects'), icon: const Icon(Icons.folder_outlined), label: const Text('Projekte')),
              if (cp != null) OutlinedButton.icon(onPressed: () => go('channels'), icon: const Icon(Icons.radio), label: const Text('Kanäle')),
            ]),
          ]),
        ),
        N8Block(
          title: 'Firmware',
          icon: Icons.memory,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('N8-GD-88 auf beide Chips (A und B) flashen. Der Sprach-Codec kommt aus deiner Original-Firmware.'),
            const SizedBox(height: 12),
            FilledButton.icon(onPressed: () => go('flash'), icon: const Icon(Icons.system_update_alt), label: const Text('Firmware flashen')),
          ]),
        ),
      ]),
      const N8Note(
          'Reihenfolge beim ersten Mal: 1. Firmware flashen (Chip A, dann Chip B). 2. Codeplug lesen. 3. Kanäle, Zonen '
          'und Kontakte bearbeiten. 4. Codeplug schreiben. Freifunk-Kanäle (PMR446, Freenet) gibt es fertig unter '
          'Codeplug › Freifunk-Kanäle.'),
    ]);
  }
}

class ConnectPage extends StatefulWidget {
  final AppState state;
  const ConnectPage({super.key, required this.state});
  @override
  State<ConnectPage> createState() => _ConnectPageState();
}

class _ConnectPageState extends State<ConnectPage> {
  List<String> ports = [];
  List<BleFound> adapters = [];
  bool scanning = false;
  String? result;

  @override
  void initState() {
    super.initState();
    _scan();
  }

  void _scan() {
    try {
      setState(() => ports = SerialLink.ports());
    } catch (e) {
      setState(() => result = 'Ports nicht lesbar: $e');
    }
  }

  Future<void> _scanBle() async {
    setState(() {
      scanning = true;
      result = null;
    });
    try {
      final found = await bleScan();
      setState(() => adapters = found);
      if (found.isEmpty) {
        setState(() => result = 'Kein Bluetooth-Gerät gefunden. Stecke den Adapter in die K1-Buchse, schalte das '
            'Funkgerät ein und suche erneut.');
      }
    } catch (e) {
      setState(() => result = 'Bluetooth ist nicht verfügbar: $e');
    } finally {
      setState(() => scanning = false);
    }
  }

  Future<void> _test({bool speed = false}) async {
    final s = widget.state;
    if (s.port == null) return;
    s.setBusy(true);
    setState(() => result = s.isBle ? 'Verbinde mit dem Bluetooth-Adapter …' : 'Frage das Funkgerät …');
    ByteLink? link;
    try {
      link = await openLink(s.port!, bleChunk: s.bleChunk);
      final how = link is BleLink ? '${link.describe()}\n' : '';
      final cps = Cps(link);
      final info = await cps.info();
      if (info == null) {
        setState(() => result = '${how}Keine Antwort. Ist das Funkgerät eingeschaltet, läuft die N8-Firmware und steckt '
            '${s.isBle ? 'der Adapter' : 'das Kabel'} fest in der K1-Buchse?');
        return;
      }
      var text = '${how}Verbunden: Gerätetyp ${info.radioType}, Firmware ${info.git}, gebaut ${info.date}';
      if (speed) {
        setState(() => result = '$text\nMesse die Geschwindigkeit …');
        final t = await cps.speedTest();
        final kbs = t.bytes / 1024 / ((t.ms < 1 ? 1 : t.ms) / 1000);
        final full = (cpRanges.fold<int>(0, (a, r) => a + r.length) / 1024 / kbs).round();
        text += '\nTest: ${t.bytes ~/ 1024} KB in ${(t.ms / 1000).toStringAsFixed(1)} s (${kbs.toStringAsFixed(1)} KB/s)';
        if (cps.slow) {
          text += ', Leseblock zuletzt ${t.block} Byte, '
              '${t.retries == 0 ? 'keine Wiederholung' : '${t.retries} Wiederholungen'}';
        }
        text += '. Den ganzen Codeplug zu lesen dauert damit '
            '${full < 2 ? 'etwa eine Sekunde' : full < 90 ? 'etwa $full Sekunden' : 'etwa ${(full / 60).round()} Minuten'}.';
        if (t.retries > 2 && s.bleChunk > 20) text += '\nViele Wiederholungen: stelle die Stückgröße kleiner.';
      }
      setState(() => result = text);
      s.setRadioFw(info.git);
      s.log('Verbindung geprüft (${s.portLabel}): ${info.git}');
    } catch (e) {
      setState(() => result = '$e');
    } finally {
      await link?.close();
      s.setBusy(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    return PageFrame(title: 'Verbindung', children: [
      RadioGroup<String>(
        groupValue: s.port,
        onChanged: (v) {
          final a = adapters.where((a) => '${BleLink.prefix}${a.id}' == v).firstOrNull;
          s.setPort(v, bleName: a?.name);
        },
        child: BlockRow(children: [
          N8Block(
            title: 'Programmierkabel',
            icon: Icons.usb,
            actions: [IconButton(onPressed: _scan, icon: const Icon(Icons.refresh), tooltip: 'Neu suchen')],
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (ports.isEmpty) const Text('Kein serieller Port gefunden. Kabel einstecken und neu suchen.'),
              for (final p in ports) RadioListTile<String>(value: p, title: Text(SerialLink.describe(p)), dense: true),
            ]),
          ),
          N8Block(
            title: 'Bluetooth (TIDRADIO TD-BL-1)',
            icon: Icons.bluetooth,
            actions: [
              IconButton(
                  onPressed: scanning || s.busy ? null : _scanBle,
                  icon: scanning
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.bluetooth_searching),
                  tooltip: 'Adapter suchen'),
            ],
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (adapters.isEmpty && !(s.isBle))
                const Text('Adapter in die K1-Buchse stecken, Funkgerät einschalten und oben rechts suchen.'),
              if (s.isBle && !adapters.any((a) => '${BleLink.prefix}${a.id}' == s.port))
                RadioListTile<String>(value: s.port!, title: Text(s.portLabel), subtitle: const Text('zuletzt benutzt'), dense: true),
              for (final a in adapters)
                RadioListTile<String>(
                  value: '${BleLink.prefix}${a.id}',
                  title: Text(a.name),
                  subtitle: Text('${a.id}${a.rssi == null ? '' : ' · ${a.rssi} dBm'}${a.likelyAdapter ? ' · Programmieradapter' : ''}'),
                  dense: true,
                ),
              const SizedBox(height: 8),
              Row(children: [
                const Text('Stückgröße'),
                const SizedBox(width: 12),
                SegmentedButton<int>(
                  segments: [for (final n in const [20, 64, 128, 180]) ButtonSegment(value: n, label: Text('$n'))],
                  selected: {s.bleChunk},
                  onSelectionChanged: s.busy ? null : (v) => s.setBleChunk(v.first),
                ),
                const SizedBox(width: 8),
                const Text('Byte'),
              ]),
            ]),
          ),
        ]),
      ),
      N8Block(
        title: 'Prüfen',
        icon: Icons.wifi_tethering,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(s.port == null ? 'Wähle oben ein Kabel oder einen Bluetooth-Adapter.' : 'Gewählt: ${s.portLabel}'),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.icon(
                onPressed: s.port == null || s.busy ? null : () => _test(),
                icon: const Icon(Icons.wifi_tethering),
                label: const Text('Verbindung prüfen')),
            OutlinedButton.icon(
                onPressed: s.port == null || s.busy ? null : () => _test(speed: true),
                icon: const Icon(Icons.speed),
                label: const Text('Geschwindigkeit messen')),
          ]),
          if (result != null) Padding(padding: const EdgeInsets.only(top: 12), child: N8Note(result!)),
        ]),
      ),
      const N8Note(
          'Das GD-88 hat keine USB-Buchse. Das Programmierkabel steckt in der K1-Buchse an der rechten Seite und meldet '
          'sich am PC als serieller Port (115200 Baud). Unter Linux braucht dein Benutzer Zugriff auf /dev/ttyUSB* '
          '(Gruppe „dialout“ oder „uucp“).'),
      const N8Note(
          'Bluetooth: Der TIDRADIO TD-BL-1 steckt ebenfalls in der K1-Buchse. Beim ersten Verbinden stellt das CPS den '
          'Adapter auf 115200 Baud um und verbindet sich neu. Lesen und Schreiben des Codeplugs gehen per Bluetooth, '
          'geschrieben werden dabei nur die geänderten Teile. 20 Byte Stückgröße funktionieren immer; größere Stücke '
          'sind schneller, wenn Adapter und Rechner sie schaffen. Prüfe das mit „Geschwindigkeit messen“. Die Firmware '
          'flashst du aus Sicherheitsgründen nur mit dem Kabel.'),
    ]);
  }
}

class TransferPage extends StatefulWidget {
  final AppState state;
  final void Function(String) go;
  const TransferPage({super.key, required this.state, required this.go});
  @override
  State<TransferPage> createState() => _TransferPageState();
}

class _TransferPageState extends State<TransferPage> {
  double? progress;
  String? status;

  Future<void> _run(bool write) async {
    final s = widget.state;
    if (s.port == null) return toast(context, 'Wähle zuerst unter Verbindung ein Kabel oder einen Bluetooth-Adapter.', error: true);
    if (write && s.codeplug == null) return toast(context, 'Kein Codeplug zum Schreiben.', error: true);
    if (write && !s.codeplug!.looksRead) {
      return toast(context, 'Bitte zuerst den Codeplug aus dem Funkgerät lesen: geschrieben wird nur ein vollständiges '
          'Abbild.', error: true);
    }
    s.setBusy(true);
    setState(() {
      progress = 0;
      status = write ? 'Schreibe …' : 'Lese …';
    });
    ByteLink? link;
    try {
      link = await openLink(s.port!, bleChunk: s.bleChunk);
      final cps = Cps(link);
      if (write) {
        var note = '';
        await cps.writeCodeplug(s.codeplug!, progress: (d, t) => setState(() => progress = d / t), skipped: (n, all) {
          if (n > 0) note = ' Nur geänderte Teile geschrieben (${all - n} von $all Sektoren).';
        });
        s.log('Codeplug geschrieben (${s.codeplug!.channels.length} Kanäle)$note');
        setState(() => status = 'Geschrieben. Das Funkgerät startet neu.$note');
      } else {
        final cp = await cps.readCodeplug(progress: (d, t) => setState(() => progress = d / t));
        s.setCodeplug(cp, name: 'GD-88 ${DateTime.now().toString().substring(0, 16)}');
        s.log('Codeplug gelesen (${cp.channels.length} Kanäle)');
        setState(() => status = 'Gelesen: ${cp.channels.length} Kanäle, ${cp.zones.length} Zonen, ${cp.contacts.length} Kontakte.');
      }
    } catch (e) {
      setState(() => status = 'Fehler: $e');
      s.log('Fehler beim ${write ? 'Schreiben' : 'Lesen'}: $e');
    } finally {
      await link?.close();
      s.setBusy(false);
    }
  }

  Future<void> _export() async {
    final cp = widget.state.codeplug;
    if (cp == null) return;
    cp.encode();
    final uri = await FilePicker.saveFile(dialogTitle: 'Codeplug-Abbild speichern', fileName: 'gd88-codeplug.n8cp', bytes: cp.toBlob());
    if (uri == null) return;
    if (mounted) toast(context, 'Gespeichert: ${uri.toFilePath()}');
  }

  Future<void> _import() async {
    final f = await FilePicker.pickFile(dialogTitle: 'Codeplug-Abbild öffnen');
    if (f == null) return;
    final b = await f.readAsBytes();
    if (b.length != 0x10000 + 0x13E60) {
      if (mounted) toast(context, 'Das ist kein N8-Codeplug-Abbild (.n8cp).', error: true);
      return;
    }
    widget.state.setCodeplug(Codeplug.fromBlob(Uint8List.fromList(b)), name: f.name);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    return PageFrame(title: 'Lesen & Schreiben', children: [
      BlockRow(children: [
        N8Block(
          title: 'Aus dem Funkgerät lesen',
          icon: Icons.download,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Liest Kanäle, Zonen, Kontakte, RX-Gruppen und die allgemeinen Einstellungen.'),
            const SizedBox(height: 12),
            FilledButton.icon(onPressed: s.busy ? null : () => _run(false), icon: const Icon(Icons.download), label: const Text('Codeplug lesen')),
          ]),
        ),
        N8Block(
          title: 'In das Funkgerät schreiben',
          icon: Icons.upload,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Schreibt den bearbeiteten Codeplug sektorweise, über Bluetooth nur die geänderten Teile. Danach startet das Funkgerät neu.'),
            const SizedBox(height: 12),
            FilledButton.icon(onPressed: s.busy || s.codeplug == null ? null : () => _run(true), icon: const Icon(Icons.upload), label: const Text('Codeplug schreiben')),
          ]),
        ),
        N8Block(
          title: 'Datei',
          icon: Icons.save_alt,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Ein Abbild als Datei sichern oder öffnen (.n8cp).'),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton.icon(onPressed: s.codeplug == null ? null : _export, icon: const Icon(Icons.save_alt), label: const Text('Exportieren')),
              OutlinedButton.icon(onPressed: _import, icon: const Icon(Icons.file_open_outlined), label: const Text('Importieren')),
            ]),
          ]),
        ),
      ]),
      if (progress != null) LinearProgressIndicator(value: progress, minHeight: 6, color: n8Blue, backgroundColor: n8Line),
      if (status != null) N8Note(status!, color: status!.startsWith('Fehler') ? n8Bad : n8Blue),
    ]);
  }
}

class ProjectsPage extends StatefulWidget {
  final AppState state;
  final void Function(String) go;
  const ProjectsPage({super.key, required this.state, required this.go});
  @override
  State<ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends State<ProjectsPage> {
  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final list = s.db.projects();
    return PageFrame(title: 'Projekte', actions: [
      if (s.codeplug != null)
        FilledButton.icon(
          onPressed: () async {
            final name = await askText(context, 'Projekt speichern', 'Name', s.projectName);
            if (name == null) return;
            s.saveProject(name: name);
            setState(() {});
          },
          icon: const Icon(Icons.save_outlined),
          label: const Text('Aktuellen Codeplug speichern'),
        ),
    ], children: [
      N8Block(
        title: 'Gespeicherte Codeplugs',
        icon: Icons.folder_outlined,
        child: list.isEmpty
            ? const Text('Noch keine Projekte. Lies einen Codeplug und speichere ihn hier.')
            : Column(children: [
                for (final p in list)
                  ListTile(
                    leading: Icon(Icons.description_outlined, color: p.id == s.projectId ? n8Blue : n8Dim),
                    title: Text(p.name),
                    subtitle: Text('Geändert ${p.updated.toString().substring(0, 16)}'),
                    onTap: () {
                      s.loadProject(p);
                      widget.go('channels');
                    },
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        if (await confirm(context, 'Projekt „${p.name}“ löschen?')) {
                          s.db.deleteProject(p.id);
                          setState(() {});
                        }
                      },
                    ),
                  ),
              ]),
      ),
    ]);
  }
}

Future<String?> askText(BuildContext context, String title, String label, String initial) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: TextField(controller: c, autofocus: true, decoration: InputDecoration(labelText: label),
          onSubmitted: (v) => Navigator.pop(context, v)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Abbrechen')),
        FilledButton(onPressed: () => Navigator.pop(context, c.text), child: const Text('OK')),
      ],
    ),
  );
}

Future<bool> confirm(BuildContext context, String text) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(text),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Abbrechen')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Ja')),
        ],
      ),
    ) ??
    false;
