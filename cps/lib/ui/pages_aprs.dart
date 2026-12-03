// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
//
// GPS & APRS: die APRS-Konfigurationen des Codeplugs (8 Plätze), die Kanäle mit Position im DMR-Ruf und die
// Einstellungen, die am Gerät selbst stehen.
import 'package:material_ui/material_ui.dart';

import '../src/codeplug.dart';
import '../src/state.dart';
import 'pages_codeplug.dart';
import 'pages_device.dart';
import 'theme.dart';

class AprsPage extends StatefulWidget {
  final AppState state;
  final void Function(String) go;
  const AprsPage({super.key, required this.state, required this.go});
  @override
  State<AprsPage> createState() => _AprsPageState();
}

class _AprsPageState extends State<AprsPage> {
  static const symbols = {
    '/>': 'Auto', '/[': 'Fußgänger', '/k': 'Lkw', '/<': 'Motorrad', '/b': 'Fahrrad', '/-': 'Haus', '/y': 'Yagi / Station',
    '/r': 'Relais', '/v': 'Wohnmobil', '/s': 'Boot', '/\'': 'Flugzeug', r'\n': 'Notfall',
  };

  Future<void> _edit(AprsConfig? old) async {
    final cp = widget.state.codeplug!;
    final a = old ?? AprsConfig.blank(cp.freeAprsNumber());
    if (a.number < 0) return toast(context, 'Alle 8 APRS-Plätze sind belegt.', error: true);
    final name = TextEditingController(text: a.name), comment = TextEditingController(text: a.comment);
    final p1 = TextEditingController(text: a.path1), p2 = TextEditingController(text: a.path2);
    final freq = TextEditingController(text: mhz(a.freqHz));
    var ssid = a.ssid, sym = '${a.symTable}${a.symCode}', amb = a.ambiguity, b300 = a.baud300, qsy = a.qsy, quiet = a.silent;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, set) => AlertDialog(
        title: Text('APRS-Konfiguration ${a.number}'),
        content: SizedBox(
          width: 540,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Expanded(child: TextField(controller: name, maxLength: 8, decoration: const InputDecoration(labelText: 'Name', counterText: ''))),
                const SizedBox(width: 12),
                SizedBox(
                  width: 140,
                  child: DropdownButtonFormField<int>(
                    initialValue: ssid,
                    decoration: const InputDecoration(labelText: 'SSID'),
                    items: [for (var i = 0; i < 16; i++) DropdownMenuItem(value: i, child: Text(i == 0 ? 'keine' : '-$i'))],
                    onChanged: (v) => ssid = v ?? 0,
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: symbols.containsKey(sym) ? sym : null,
                isExpanded: true,
                decoration: InputDecoration(labelText: 'Symbol${symbols.containsKey(sym) ? '' : ' (eigenes: $sym)'}'),
                items: [for (final e in symbols.entries) DropdownMenuItem(value: e.key, child: Text('${e.value}  ${e.key}'))],
                onChanged: (v) => sym = v ?? sym,
              ),
              const SizedBox(height: 12),
              TextField(controller: comment, maxLength: 23, decoration: const InputDecoration(labelText: 'Kommentar')),
              Row(children: [
                Expanded(child: TextField(controller: p1, decoration: const InputDecoration(labelText: 'Pfad 1 (z. B. WIDE1-1)'))),
                const SizedBox(width: 12),
                Expanded(child: TextField(controller: p2, decoration: const InputDecoration(labelText: 'Pfad 2 (z. B. WIDE2-1)'))),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: TextField(controller: freq, decoration: const InputDecoration(labelText: 'APRS-Frequenz FM (MHz, leer = Kanal)'))),
                const SizedBox(width: 12),
                SizedBox(
                  width: 190,
                  child: DropdownButtonFormField<int>(
                    initialValue: amb,
                    decoration: const InputDecoration(labelText: 'Position ungenauer'),
                    items: const [
                      DropdownMenuItem(value: 0, child: Text('genau')),
                      DropdownMenuItem(value: 1, child: Text('~ 185 m')),
                      DropdownMenuItem(value: 2, child: Text('~ 1,8 km')),
                      DropdownMenuItem(value: 3, child: Text('~ 18 km')),
                      DropdownMenuItem(value: 4, child: Text('~ 110 km')),
                    ],
                    onChanged: (v) => amb = v ?? 0,
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                FilterChip(label: const Text('300 Baud (KW)'), selected: b300, onSelected: (v) => set(() => b300 = v)),
                FilterChip(label: const Text('QSY-Info senden'), selected: qsy, onSelected: (v) => set(() => qsy = v)),
                FilterChip(label: const Text('Bake ohne Ton'), selected: quiet, onSelected: (v) => set(() => quiet = v)),
              ]),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Abbrechen')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Übernehmen')),
        ],
      )),
    );
    if (ok != true) return;
    final f = freq.text.trim().isEmpty ? 0 : parseMhz(freq.text);
    if (f != 0 && !((f >= 136000000 && f <= 174000000) || (f >= 400000000 && f <= 480000000))) {
      if (mounted) toast(context, 'Die APRS-Frequenz muss in 136-174 oder 400-480 MHz liegen.', error: true);
      return;
    }
    a
      ..name = name.text.trim()
      ..ssid = ssid
      ..symTable = sym.substring(0, 1)
      ..symCode = sym.substring(1, 2)
      ..comment = comment.text
      ..path1 = p1.text
      ..path2 = p2.text
      ..freqHz = f
      ..ambiguity = amb
      ..baud300 = b300
      ..qsy = qsy
      ..silent = quiet;
    if (old == null) cp.aprs.add(a);
    cp.aprs.sort((x, y) => x.number.compareTo(y.number));
    widget.state.changed();
  }

  void _allDmrPos(bool on) {
    final cp = widget.state.codeplug!;
    for (final c in cp.channels.where((c) => c.dmr)) {
      c.posTs1 = on && c.timeslot == 1 ? true : (on ? c.posTs1 : false);
      c.posTs2 = on && c.timeslot == 2 ? true : (on ? c.posTs2 : false);
    }
    widget.state.changed();
  }

  @override
  Widget build(BuildContext context) {
    final cp = widget.state.codeplug;
    if (cp == null) return needCodeplug(widget.go);
    final dmrCh = cp.channels.where((c) => c.dmr).toList();
    final withPos = dmrCh.where((c) => c.posTs1 || c.posTs2).length;
    return PageFrame(title: 'GPS & APRS', actions: [
      FilledButton.icon(onPressed: () => _edit(null), icon: const Icon(Icons.add), label: const Text('Neue APRS-Konfiguration')),
    ], children: [
      BlockRow(children: [
        N8Block(
          title: 'Position in DMR-Rufen (in-band)',
          icon: Icons.my_location,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Bei jedem Ruf auf diesen Kanälen sendet das Funkgerät seine Position als GPS-Info mit, ohne eigenes '
                'Datenpaket. Funkgeräte, die GPS-Info auswerten, zeigen sie an.\n$withPos von ${dmrCh.length} DMR-Kanälen '
                'senden die Position.'),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton.tonal(onPressed: dmrCh.isEmpty ? null : () => _allDmrPos(true), child: const Text('Alle DMR-Kanäle einschalten')),
              OutlinedButton(onPressed: withPos == 0 ? null : () => _allDmrPos(false), child: const Text('Alle ausschalten')),
            ]),
          ]),
        ),
        const N8Block(
          title: 'Am Funkgerät einstellen',
          icon: Icons.settings_outlined,
          child: Text('Einstellungen › Standort:\n'
              '• GPS ein\n'
              '• Positionsquelle: GPS, fest oder automatisch\n'
              '• Feste Position, falls kein GPS-Empfang\n'
              '• In DMR-Rufen senden: Position in allen DMR-Rufen\n'
              '• GPS-Abfragen beantworten (LRRP)\n\n'
              'Die N8-Firmware sendet APRS ab Werk über FM und DMR, über DMR an die BrandMeister-ID 262999 (Region Europa).'),
        ),
      ]),
      N8Block(
        title: 'APRS-Konfigurationen (${cp.aprs.length} / $maxAprs)',
        icon: Icons.location_on_outlined,
        child: cp.aprs.isEmpty
            ? const Text('Noch keine APRS-Konfiguration. Lege eine an und wähle sie im Kanal aus.')
            : DataTable(
                showCheckboxColumn: false,
                columns: const [
                  DataColumn(label: Text('Nr.'), numeric: true),
                  DataColumn(label: Text('Name')),
                  DataColumn(label: Text('SSID')),
                  DataColumn(label: Text('Pfad')),
                  DataColumn(label: Text('Frequenz')),
                  DataColumn(label: Text('Kanäle'), numeric: true),
                  DataColumn(label: Text('')),
                ],
                rows: [
                  for (final a in cp.aprs)
                    DataRow(onSelectChanged: (_) => _edit(a), cells: [
                      DataCell(Text('${a.number}')),
                      DataCell(Text(a.name)),
                      DataCell(Text(a.ssid == 0 ? '–' : '-${a.ssid}')),
                      DataCell(Text([a.path1, a.path2].where((p) => p.isNotEmpty).join(', '))),
                      DataCell(Text(a.freqHz == 0 ? 'Kanal' : '${mhz(a.freqHz)} MHz')),
                      DataCell(Text('${cp.channels.where((c) => c.aprsConfig == a.number).length}')),
                      DataCell(IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18),
                        onPressed: () async {
                          if (await confirm(context, 'APRS-Konfiguration „${a.name}“ löschen?')) {
                            cp.aprs.remove(a);
                            for (final c in cp.channels) {
                              if (c.aprsConfig == a.number) c.aprsConfig = 0;
                            }
                            widget.state.changed();
                          }
                        },
                      )),
                    ]),
                ],
              ),
      ),
    ]);
  }
}
