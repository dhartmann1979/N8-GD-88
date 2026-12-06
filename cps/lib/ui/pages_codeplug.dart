// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
import 'package:material_ui/material_ui.dart';

import '../src/codeplug.dart';
import '../src/kv.dart';
import '../src/power.dart';
import '../src/state.dart';
import 'pages_device.dart';
import 'pages_dmrdata.dart';
import 'theme.dart';

String mhz(int hz) => hz == 0 ? '' : (hz / 1e6).toStringAsFixed(5);
int parseMhz(String s) => ((double.tryParse(s.trim().replaceAll(',', '.')) ?? 0) * 1e6).round();

/// Ohne Codeplug: Hinweis und Weg dorthin
Widget needCodeplug(void Function(String) go) => Center(
  child: SizedBox(
    width: 460,
    child: N8Block(
      title: 'Kein Codeplug geladen',
      icon: Icons.info_outline,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Lies zuerst den Codeplug aus dem Funkgerät oder öffne ein gespeichertes Projekt.'),
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: [
          FilledButton(onPressed: () => go('transfer'), child: const Text('Codeplug lesen')),
          OutlinedButton(onPressed: () => go('projects'), child: const Text('Projekte')),
        ]),
      ]),
    ),
  ),
);

class GeneralPage extends StatelessWidget {
  final AppState state;
  final void Function(String) go;
  const GeneralPage({super.key, required this.state, required this.go});
  @override
  Widget build(BuildContext context) {
    final cp = state.codeplug;
    if (cp == null) return needCodeplug(go);
    return PageFrame(title: 'Allgemein', children: [
      BlockRow(children: [
        N8Block(
          title: 'Funkgerät',
          icon: Icons.badge_outlined,
          child: Column(children: [
            _field('Rufzeichen / Gerätename (max. 8)', cp.callsign, (v) { cp.callsign = v.toUpperCase(); state.changed(); }, max: 8),
            const SizedBox(height: 12),
            _field('DMR-ID', cp.dmrId == 0 ? '' : '${cp.dmrId}', (v) { cp.dmrId = int.tryParse(v) ?? 0; state.changed(); }, number: true),
          ]),
        ),
        N8Block(
          title: 'Startbild',
          icon: Icons.wallpaper_outlined,
          child: Column(children: [
            _field('Zeile 1 (max. 16)', cp.bootLine1, (v) { cp.bootLine1 = v; state.changed(); }, max: 16),
            const SizedBox(height: 12),
            _field('Zeile 2 (max. 16)', cp.bootLine2, (v) { cp.bootLine2 = v; state.changed(); }, max: 16),
          ]),
        ),
      ]),
      const N8Note('Die DMR-ID gibt es bei RadioID.net oder FreeRadioID.net. Ohne sie sendet das Funkgerät kein DMR.'),
    ]);
  }
}

Widget _field(String label, String value, void Function(String) onChanged, {int? max, bool number = false}) => TextFormField(
  initialValue: value,
  maxLength: max,
  keyboardType: number ? TextInputType.number : null,
  decoration: InputDecoration(labelText: label, counterText: ''),
  onChanged: onChanged,
);

/// Leiste über einer Liste mit Mehrfachauswahl: Anzahl, alle wählen, Auswahl aufheben, Ausgewählte löschen
class SelectionBar extends StatelessWidget {
  final int selected, total;
  final String noun;
  final VoidCallback onAll, onNone, onDelete;
  final List<Widget> extra;
  final String? deleteLabel; // null: kein Löschen (eine Liste nur zum Auswählen)
  const SelectionBar({super.key, required this.selected, required this.total, required this.noun, required this.onAll,
      required this.onNone, required this.onDelete, this.extra = const [], this.deleteLabel = 'löschen'});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
      Text(selected == 0 ? 'Zum Auswählen die Kästchen anklicken.' : '$selected von $total $noun ausgewählt'),
      TextButton.icon(onPressed: selected == total ? null : onAll, icon: const Icon(Icons.select_all, size: 18), label: const Text('Alle')),
      if (selected > 0) TextButton.icon(onPressed: onNone, icon: const Icon(Icons.deselect, size: 18), label: const Text('Keine')),
      ...extra,
      if (selected > 0 && deleteLabel != null)
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: n8Bad),
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline, size: 18),
          label: Text('$selected $deleteLabel'),
        ),
    ]),
  );
}

class ChannelsPage extends StatefulWidget {
  final AppState state;
  final void Function(String) go;
  const ChannelsPage({super.key, required this.state, required this.go});
  @override
  State<ChannelsPage> createState() => _ChannelsPageState();
}

class _ChannelsPageState extends State<ChannelsPage> {
  String filter = '';
  final Set<int> picked = {}; // Kanalnummern

  /// Kanäle löschen, auch aus allen Zonen
  Future<void> _delete(Iterable<Channel> list) async {
    final cp = widget.state.codeplug!;
    final del = list.toList();
    if (del.isEmpty) return;
    final what = del.length == 1 ? 'Kanal „${del.first.name}“' : '${del.length} Kanäle';
    if (!await confirm(context, '$what löschen? Sie werden auch aus allen Zonen entfernt.')) return;
    final nums = {for (final c in del) c.number};
    cp.channels.removeWhere((c) => nums.contains(c.number));
    for (final z in cp.zones) {
      z.channels.removeWhere(nums.contains);
    }
    setState(() => picked.removeAll(nums));
    widget.state.changed();
    if (mounted) toast(context, del.length == 1 ? 'Kanal gelöscht.' : '${del.length} Kanäle gelöscht.');
  }

  Future<void> _edit(Channel? c) async {
    final cp = widget.state.codeplug!;
    final ch = c ?? Channel.blank(cp.freeChannelNumber());
    if (ch.number < 0) return toast(context, 'Kein freier Kanalplatz mehr.', error: true);
    final ok = await showDialog<bool>(context: context, builder: (_) => ChannelDialog(channel: ch, codeplug: cp, canDelete: c != null));
    if (ok == null && c != null) return _delete([c]); // „Löschen“ im Dialog
    if (ok == true) {
      if (c == null) cp.channels.add(ch);
      cp.channels.sort((a, b) => a.number.compareTo(b.number));
      widget.state.changed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cp = widget.state.codeplug;
    if (cp == null) return needCodeplug(widget.go);
    final list = cp.channels.where((c) => filter.isEmpty || c.name.toLowerCase().contains(filter.toLowerCase())).toList();
    picked.removeWhere((n) => !cp.channels.any((c) => c.number == n));
    return PageFrame(title: 'Kanäle (${cp.channels.length} / $maxChannels)', actions: [
      SizedBox(width: 220, child: TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Suchen'), onChanged: (v) => setState(() => filter = v))),
      const SizedBox(width: 12),
      FilledButton.icon(onPressed: () => _edit(null), icon: const Icon(Icons.add), label: const Text('Neuer Kanal')),
    ], children: [
      SelectionBar(
        selected: picked.length,
        total: cp.channels.length,
        noun: 'Kanälen',
        onAll: () => setState(() => picked.addAll(list.map((c) => c.number))),
        onNone: () => setState(picked.clear),
        onDelete: () => _delete(cp.channels.where((c) => picked.contains(c.number))),
        extra: [
          if (picked.isNotEmpty)
            OutlinedButton.icon(
              onPressed: () async {
                final mw = await showDialog<int>(context: context, builder: (_) => const _PowerPick());
                if (mw == null) return;
                for (final c in cp.channels.where((c) => picked.contains(c.number))) {
                  c.power = mw == 0 ? 0 : powerMwToByte(mw);
                }
                widget.state.changed();
              },
              icon: const Icon(Icons.signal_cellular_alt, size: 18),
              label: const Text('Leistung setzen'),
            ),
        ],
      ),
      Card(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            showCheckboxColumn: true,
            onSelectAll: (v) => setState(() => v == true ? picked.addAll(list.map((c) => c.number)) : picked.clear()),
            columns: const [
              DataColumn(label: Text('')),
              DataColumn(label: Text('Nr.'), numeric: true),
              DataColumn(label: Text('Name')),
              DataColumn(label: Text('Art')),
              DataColumn(label: Text('RX MHz')),
              DataColumn(label: Text('TX MHz')),
              DataColumn(label: Text('Leistung')),
              DataColumn(label: Text('Ton / CC')),
              DataColumn(label: Text('TS')),
              DataColumn(label: Text('Kontakt')),
              DataColumn(label: Text('Position')),
              DataColumn(label: Text('')),
            ],
            rows: [
              for (final c in list)
                DataRow(
                    selected: picked.contains(c.number),
                    onSelectChanged: (v) => setState(() => v == true ? picked.add(c.number) : picked.remove(c.number)),
                    cells: [
                  DataCell(IconButton(tooltip: 'Bearbeiten', icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _edit(c))),
                  DataCell(Text('${c.number}')),
                  DataCell(Text(c.name), onTap: () => _edit(c)),
                  DataCell(Text(c.dmr ? 'DMR' : (c.wide ? 'FM 25' : 'FM 12,5'))),
                  DataCell(Text(mhz(c.rxHz))),
                  DataCell(Text(c.rxOnly ? 'nur RX' : mhz(c.txHz))),
                  DataCell(Text(powerByteToMw(c.power) == null ? 'Standard' : powerLabel(powerByteToMw(c.power)!))),
                  DataCell(Text(c.dmr ? 'CC ${c.colorCode}' : [c.rxTone, c.txTone].where((t) => t.isNotEmpty).toSet().join(' / '))),
                  DataCell(Text(c.dmr ? '${c.timeslot}' : '')),
                  DataCell(Text(c.dmr && c.txContact > 0
                      ? (cp.contacts.where((k) => k.number == c.txContact).firstOrNull?.name ?? '#${c.txContact}')
                      : '')),
                  DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
                    if (c.dmr && (c.posTs1 || c.posTs2)) ...[
                      const Icon(Icons.my_location, size: 16, color: n8Blue),
                      const SizedBox(width: 4),
                      Text([if (c.posTs1) 'TS1', if (c.posTs2) 'TS2'].join('+')),
                    ],
                    if (c.aprsConfig > 0) ...[
                      if (c.dmr && (c.posTs1 || c.posTs2)) const SizedBox(width: 8),
                      Text('APRS ${c.aprsConfig}'),
                    ],
                  ])),
                  DataCell(IconButton(
                    tooltip: 'Löschen',
                    icon: const Icon(Icons.delete_outline, size: 18),
                    onPressed: () => _delete([c]),
                  )),
                ]),
            ],
          ),
        ),
      ),
    ]);
  }
}

class ChannelDialog extends StatefulWidget {
  final Channel channel;
  final Codeplug codeplug;
  final bool canDelete; // „Löschen“ zeigen; der Dialog gibt dann null zurück
  const ChannelDialog({super.key, required this.channel, required this.codeplug, this.canDelete = false});
  @override
  State<ChannelDialog> createState() => _ChannelDialogState();
}

class _ChannelDialogState extends State<ChannelDialog> {
  late final c = widget.channel;
  late final name = TextEditingController(text: c.name);
  late final rx = TextEditingController(text: mhz(c.rxHz));
  late final tx = TextEditingController(text: mhz(c.txHz));
  late final rxTone = TextEditingController(text: c.rxTone);
  late final txTone = TextEditingController(text: c.txTone);
  late bool dmr = c.dmr, wide = c.wide, rxOnly = c.rxOnly, skip = c.scanSkip;
  late int cc = c.colorCode, ts = c.timeslot, contact = c.txContact, group = c.rxGroup, power = c.power;
  late bool pos1 = c.posTs1, pos2 = c.posTs2;
  late int aprsCfg = c.aprsConfig;
  String? error;


  void _save() {
    final r = parseMhz(rx.text), t = tx.text.trim().isEmpty ? r : parseMhz(tx.text);
    if (name.text.trim().isEmpty) return setState(() => error = 'Bitte einen Namen eingeben.');
    bool inBand(int hz) => (hz >= 136000000 && hz <= 174000000) || (hz >= 400000000 && hz <= 480000000);
    if (!inBand(r)) return setState(() => error = 'RX muss in 136-174 oder 400-480 MHz liegen.');
    if (!rxOnly && !inBand(t)) return setState(() => error = 'TX muss in 136-174 oder 400-480 MHz liegen.');
    c
      ..name = name.text.trim()
      ..rxHz = r
      ..txHz = t
      ..dmr = dmr
      ..wide = !dmr && wide
      ..rxOnly = rxOnly
      ..scanSkip = skip
      ..colorCode = cc
      ..timeslot = ts
      ..txContact = contact
      ..rxGroup = group
      ..power = power
      ..rxTone = dmr ? '' : rxTone.text
      ..txTone = dmr ? '' : txTone.text
      ..posTs1 = pos1
      ..posTs2 = pos2
      ..aprsConfig = aprsCfg;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final cp = widget.codeplug;
    return AlertDialog(
      title: Text('Kanal ${c.number}'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, maxLength: 16, decoration: const InputDecoration(labelText: 'Name', counterText: '')),
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              segments: const [ButtonSegment(value: false, label: Text('FM')), ButtonSegment(value: true, label: Text('DMR'))],
              selected: {dmr},
              onSelectionChanged: (v) => setState(() => dmr = v.first),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: rx, decoration: const InputDecoration(labelText: 'RX (MHz)'))),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: tx, decoration: const InputDecoration(labelText: 'TX (MHz, leer = RX)'))),
            ]),
            const SizedBox(height: 12),
            if (!dmr)
              Row(children: [
                Expanded(child: TextField(controller: rxTone, decoration: const InputDecoration(labelText: 'RX-Ton (88.5 / D023N)'))),
                const SizedBox(width: 12),
                Expanded(child: TextField(controller: txTone, decoration: const InputDecoration(labelText: 'TX-Ton'))),
                const SizedBox(width: 12),
                FilterChip(label: const Text('25 kHz'), selected: wide, onSelected: (v) => setState(() => wide = v)),
              ])
            else ...[
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: cc,
                    decoration: const InputDecoration(labelText: 'Farbcode'),
                    items: [for (var i = 0; i < 16; i++) DropdownMenuItem(value: i, child: Text('$i'))],
                    onChanged: (v) => cc = v ?? 1,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: ts,
                    decoration: const InputDecoration(labelText: 'Zeitschlitz'),
                    items: const [DropdownMenuItem(value: 1, child: Text('1')), DropdownMenuItem(value: 2, child: Text('2'))],
                    onChanged: (v) => ts = v ?? 1,
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: cp.contacts.any((k) => k.number == contact) ? contact : 0,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'TX-Kontakt'),
                    items: [
                      const DropdownMenuItem(value: 0, child: Text('keiner')),
                      for (final k in cp.contacts)
                        DropdownMenuItem(value: k.number, child: Text('${k.name} · ${const ['TG', 'PC', 'Alle'][k.callType]} ${k.id}')),
                    ],
                    onChanged: (v) => contact = v ?? 0,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: cp.groups.any((g) => g.number == group) ? group : 0,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'RX-Gruppe'),
                    items: [
                      const DropdownMenuItem(value: 0, child: Text('keine')),
                      for (final g in cp.groups) DropdownMenuItem(value: g.number, child: Text(g.name)),
                    ],
                    onChanged: (v) => group = v ?? 0,
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                const Expanded(child: Text('Eigene Position in DMR-Rufen senden (GPS-Info in-band)')),
                FilterChip(label: const Text('TS 1'), selected: pos1, onSelected: (v) => setState(() => pos1 = v)),
                const SizedBox(width: 8),
                FilterChip(label: const Text('TS 2'), selected: pos2, onSelected: (v) => setState(() => pos2 = v)),
              ]),
            ],
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: cp.aprs.any((a) => a.number == aprsCfg) ? aprsCfg : 0,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'APRS-Konfiguration für diesen Kanal'),
              items: [
                const DropdownMenuItem(value: 0, child: Text('keine')),
                for (final a in cp.aprs) DropdownMenuItem(value: a.number, child: Text('${a.number}: ${a.name} (SSID ${a.ssid})')),
              ],
              onChanged: (v) => aprsCfg = v ?? 0,
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  // In mW, 0 = Gerätestandard; gespeichert als Leistungsbyte (power.dart)
                  initialValue: powerByteToMw(power) ?? 0,
                  menuMaxHeight: 360,
                  decoration: const InputDecoration(labelText: 'Leistung'),
                  items: [
                    const DropdownMenuItem(value: 0, child: Text('Gerätestandard')),
                    for (final mw in powerSteps) DropdownMenuItem(value: mw, child: Text(powerLabel(mw))),
                  ],
                  onChanged: (v) => power = v == null || v == 0 ? 0 : powerMwToByte(v),
                ),
              ),
              const SizedBox(width: 12),
              FilterChip(label: const Text('Nur RX'), selected: rxOnly, onSelected: (v) => setState(() => rxOnly = v)),
              const SizedBox(width: 8),
              FilterChip(label: const Text('Suchlauf überspringen'), selected: skip, onSelected: (v) => setState(() => skip = v)),
            ]),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: N8Note(error!, color: n8Bad, icon: Icons.error_outline)),
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: N8Note('PMR446 und Freenet: die Firmware sendet dort nur auf den Kanälen und mit 12,5 kHz. Die Leistung ist '
                  'bis zur Grenze frei wählbar: PMR446 100 oder 500 mW, Freenet 100 mW, 500 mW oder 1 W. Höhere Stufen '
                  'sendet das Gerät mit der Grenze (Freifunk-Sperre).'),
            ),
          ]),
        ),
      ),
      actions: [
        if (widget.canDelete)
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: n8Bad),
            onPressed: () => Navigator.pop(context, null),
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text('Kanal löschen'),
          ),
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Abbrechen')),
        FilledButton(onPressed: _save, child: const Text('Übernehmen')),
      ],
    );
  }
}

/// Leistung für mehrere Kanäle wählen: mW, 0 = Gerätestandard
class _PowerPick extends StatefulWidget {
  const _PowerPick();
  @override
  State<_PowerPick> createState() => _PowerPickState();
}

class _PowerPickState extends State<_PowerPick> {
  double i = 2; // 1 W
  bool std = false;
  @override
  Widget build(BuildContext context) {
    final mw = powerSteps[i.round()];
    return AlertDialog(
      title: const Text('Leistung für die ausgewählten Kanäle'),
      content: SizedBox(
        width: 420,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(std ? 'Gerätestandard' : powerLabel(mw), style: Theme.of(context).textTheme.headlineSmall),
          Slider(
            value: i,
            min: 0,
            max: (powerSteps.length - 1).toDouble(),
            divisions: powerSteps.length - 1,
            label: powerLabel(mw),
            onChanged: std ? null : (v) => setState(() => i = v),
          ),
          CheckboxListTile(value: std, title: const Text('Gerätestandard verwenden'), onChanged: (v) => setState(() => std = v ?? false)),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Abbrechen')),
        FilledButton(onPressed: () => Navigator.pop(context, std ? 0 : mw), child: const Text('Übernehmen')),
      ],
    );
  }
}

class ZonesPage extends StatefulWidget {
  final AppState state;
  final void Function(String) go;
  const ZonesPage({super.key, required this.state, required this.go});
  @override
  State<ZonesPage> createState() => _ZonesPageState();
}

class _ZonesPageState extends State<ZonesPage> {
  Zone? sel;
  final Set<int> pickedZones = {}; // Zonen-Slots
  final Set<int> pickedRows = {}; // Positionen in der gewählten Zone

  @override
  Widget build(BuildContext context) {
    final cp = widget.state.codeplug;
    if (cp == null) return needCodeplug(widget.go);
    final z = sel != null && cp.zones.contains(sel) ? sel : (cp.zones.isEmpty ? null : cp.zones.first);
    String chName(int n) => cp.channels.where((c) => c.number == n).firstOrNull?.name ?? '#$n';
    return PageFrame(title: 'Zonen (${cp.zones.length} / $maxZones)', actions: [
      FilledButton.icon(
        onPressed: () async {
          final slot = cp.freeZoneSlot();
          if (slot < 0) return toast(context, 'Keine freie Zone mehr.', error: true);
          final name = await askText(context, 'Neue Zone', 'Name (max. 16)', 'Zone ${slot + 1}');
          if (name == null) return;
          final nz = Zone(slot, name.substring(0, name.length > 16 ? 16 : name.length), []);
          cp.zones.add(nz);
          setState(() => sel = nz);
          widget.state.changed();
        },
        icon: const Icon(Icons.add),
        label: const Text('Neue Zone'),
      ),
    ], children: [
      BlockRow(children: [
        N8Block(
          title: 'Zonen',
          icon: Icons.layers_outlined,
          child: Column(children: [
            SelectionBar(
              selected: pickedZones.length,
              total: cp.zones.length,
              noun: 'Zonen',
              onAll: () => setState(() => pickedZones.addAll(cp.zones.map((x) => x.slot))),
              onNone: () => setState(pickedZones.clear),
              onDelete: () async {
                final n = pickedZones.length;
                if (!await confirm(context, '$n Zonen löschen? Die Kanäle bleiben.')) return;
                cp.zones.removeWhere((x) => pickedZones.contains(x.slot));
                setState(pickedZones.clear);
                widget.state.changed();
              },
            ),
            for (final x in cp.zones)
              ListTile(
                dense: true,
                selected: x == z,
                selectedColor: n8Blue,
                leading: Checkbox(
                  value: pickedZones.contains(x.slot),
                  onChanged: (v) => setState(() => v == true ? pickedZones.add(x.slot) : pickedZones.remove(x.slot)),
                ),
                title: Text(x.name),
                subtitle: Text('${x.channels.length} Kanäle'),
                onTap: () => setState(() {
                  sel = x;
                  pickedRows.clear();
                }),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18),
                  onPressed: () async {
                    if (await confirm(context, 'Zone „${x.name}“ löschen? Die Kanäle bleiben.')) {
                      cp.zones.remove(x);
                      widget.state.changed();
                      setState(() {});
                    }
                  },
                ),
              ),
          ]),
        ),
        N8Block(
          title: z == null ? 'Kanäle der Zone' : 'Kanäle in „${z.name}“ (${z.channels.length} / $zoneSize)',
          icon: Icons.radio,
          actions: [
            if (z != null)
              IconButton(
                tooltip: 'Kanäle hinzufügen',
                icon: const Icon(Icons.playlist_add),
                onPressed: () async {
                  final pick = await showDialog<List<int>>(context: context, builder: (_) => _PickChannels(cp: cp, already: z.channels));
                  if (pick == null) return;
                  z.channels.addAll(pick.take(zoneSize - z.channels.length));
                  widget.state.changed();
                  setState(() {});
                },
              ),
          ],
          child: z == null
              ? const Text('Keine Zone gewählt.')
              : Column(children: [
                  if (z.channels.isNotEmpty)
                    SelectionBar(
                      selected: pickedRows.where((i) => i < z.channels.length).length,
                      total: z.channels.length,
                      noun: 'Kanälen',
                      onAll: () => setState(() => pickedRows.addAll(List.generate(z.channels.length, (i) => i))),
                      onNone: () => setState(pickedRows.clear),
                      onDelete: () => setState(() {
                        // Nur aus der Zone, die Kanäle selbst bleiben
                        final keep = [for (var i = 0; i < z.channels.length; i++) if (!pickedRows.contains(i)) z.channels[i]];
                        z.channels
                          ..clear()
                          ..addAll(keep);
                        pickedRows.clear();
                        widget.state.changed();
                      }),
                    ),
                  for (var i = 0; i < z.channels.length; i++)
                    ListTile(
                      dense: true,
                      leading: Checkbox(
                        value: pickedRows.contains(i),
                        onChanged: (v) => setState(() => v == true ? pickedRows.add(i) : pickedRows.remove(i)),
                      ),
                      title: Text('${i + 1}. ${chName(z.channels[i])}'),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(
                          tooltip: 'Nach oben',
                          icon: const Icon(Icons.arrow_upward, size: 18),
                          onPressed: i == 0 ? null : () => setState(() {
                            pickedRows.clear();
                            final v = z.channels.removeAt(i);
                            z.channels.insert(i - 1, v);
                            widget.state.changed();
                          }),
                        ),
                        IconButton(
                          tooltip: 'Nach unten',
                          icon: const Icon(Icons.arrow_downward, size: 18),
                          onPressed: i == z.channels.length - 1 ? null : () => setState(() {
                            pickedRows.clear();
                            final v = z.channels.removeAt(i);
                            z.channels.insert(i + 1, v);
                            widget.state.changed();
                          }),
                        ),
                        IconButton(
                          tooltip: 'Aus der Zone entfernen',
                          icon: const Icon(Icons.remove_circle_outline, size: 18),
                          onPressed: () => setState(() {
                            pickedRows.clear();
                            z.channels.removeAt(i);
                            widget.state.changed();
                          }),
                        ),
                      ]),
                    ),
                ]),
        ),
      ]),
    ]);
  }
}

class _PickChannels extends StatefulWidget {
  final Codeplug cp;
  final List<int> already;
  const _PickChannels({required this.cp, required this.already});
  @override
  State<_PickChannels> createState() => _PickChannelsState();
}

class _PickChannelsState extends State<_PickChannels> {
  final Set<int> pick = {};
  String f = '';
  @override
  Widget build(BuildContext context) {
    final list = widget.cp.channels
        .where((c) => !widget.already.contains(c.number))
        .where((c) => f.isEmpty || c.name.toLowerCase().contains(f) || mhz(c.rxHz).contains(f))
        .toList();
    return AlertDialog(
    title: const Text('Kanäle hinzufügen'),
    content: SizedBox(
      width: 420,
      height: 500,
      child: Column(children: [
        TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Name oder MHz'), onChanged: (v) => setState(() => f = v.toLowerCase())),
        Row(children: [
          TextButton(onPressed: () => setState(() => pick.addAll(list.map((c) => c.number))), child: const Text('Alle sichtbaren')),
          TextButton(onPressed: () => setState(pick.clear), child: const Text('Keine')),
        ]),
        Expanded(child: ListView(children: [
        for (final c in list)
          CheckboxListTile(
            dense: true,
            value: pick.contains(c.number),
            title: Text('${c.number}  ${c.name}'),
            subtitle: Text('${mhz(c.rxHz)} MHz ${c.dmr ? 'DMR' : 'FM'}'),
            onChanged: (v) => setState(() => v == true ? pick.add(c.number) : pick.remove(c.number)),
          ),
        ])),
      ]),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Abbrechen')),
      FilledButton(onPressed: () => Navigator.pop(context, pick.toList()..sort()), child: Text('${pick.length} hinzufügen')),
    ],
  );
  }
}

class ContactsPage extends StatefulWidget {
  final AppState state;
  final void Function(String) go;
  const ContactsPage({super.key, required this.state, required this.go});
  @override
  State<ContactsPage> createState() => _ContactsPageState();
}

class _ContactsPageState extends State<ContactsPage> {
  static const types = {0: 'Sprechgruppe', 1: 'Einzelruf', 2: 'Alle'};
  final Set<int> picked = {}; // Kontaktnummern
  String filter = '';

  Future<void> _delete(Iterable<Contact> list) async {
    final cp = widget.state.codeplug!;
    final del = list.toList();
    if (del.isEmpty) return;
    final what = del.length == 1 ? 'Kontakt „${del.first.name}“' : '${del.length} Kontakte';
    if (!await confirm(context, '$what löschen? Kanäle und RX-Gruppen verlieren den Verweis.')) return;
    final nums = {for (final k in del) k.number};
    cp.contacts.removeWhere((k) => nums.contains(k.number));
    for (final c in cp.channels) {
      if (nums.contains(c.txContact)) c.txContact = 0;
    }
    for (final g in cp.groups) {
      g.contacts.removeWhere(nums.contains);
    }
    setState(() => picked.removeAll(nums));
    widget.state.changed();
  }

  /// Sprechgruppen aus der N8schicht-Liste (talkgroup_ids.json) übernehmen
  Future<void> _talkgroups() async {
    final cp = widget.state.codeplug!;
    final added = await showDialog<int>(context: context, builder: (_) => TalkgroupImport(codeplug: cp));
    if (added == null || added == 0) return;
    cp.contacts.sort((a, b) => a.number.compareTo(b.number));
    widget.state.changed();
    if (mounted) toast(context, '$added Sprechgruppen hinzugefügt.');
  }

  /// Häufige BrandMeister-Ziele in Deutschland: (Name, ID, Art)
  static const bmDe = [
    ('Lokal', 9, 0), ('Weltweit', 91, 0), ('Europa', 92, 0), ('D-A-CH', 920, 0), ('Deutschland', 262, 0),
    ('Berlin/Brandenburg', 2621, 0), ('HH/Schleswig-H.', 2622, 0), ('Nds./Bremen', 2623, 0), ('NRW', 2624, 0),
    ('RLP/Saarland', 2625, 0), ('Hessen', 2626, 0), ('Baden-Württ.', 2627, 0), ('Bayern', 2628, 0),
    ('Sachsen/Thüringen', 2629, 0), ('Echotest', 262997, 1), ('Trennen', 4000, 1),
  ];

  Future<void> _templates() async {
    final cp = widget.state.codeplug!;
    final have = cp.contacts.map((k) => (k.id, k.callType)).toSet();
    final pick = {for (final t in bmDe) if (!have.contains((t.$2, t.$3))) t.$2};
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, set) => AlertDialog(
        title: const Text('BrandMeister Deutschland'),
        content: SizedBox(
          width: 440,
          child: ListView(shrinkWrap: true, children: [
            for (final t in bmDe)
              CheckboxListTile(
                dense: true,
                value: have.contains((t.$2, t.$3)) || pick.contains(t.$2),
                title: Text(t.$1),
                subtitle: Text('${types[t.$3]} ${t.$2}${have.contains((t.$2, t.$3)) ? ' · schon vorhanden' : ''}'),
                onChanged: have.contains((t.$2, t.$3)) ? null : (v) => set(() => v == true ? pick.add(t.$2) : pick.remove(t.$2)),
              ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Abbrechen')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hinzufügen')),
        ],
      )),
    );
    if (ok != true) return;
    var added = 0;
    for (final t in bmDe.where((t) => pick.contains(t.$2))) {
      final n = cp.freeContactNumber();
      if (n < 0) break;
      cp.contacts.add(Contact.blank(n)
        ..name = t.$1
        ..id = t.$2
        ..callType = t.$3);
      added++;
    }
    cp.contacts.sort((a, b) => a.number.compareTo(b.number));
    widget.state.changed();
    if (mounted) toast(context, '$added Kontakte hinzugefügt.');
  }

  Future<void> _edit(Contact? k) async {
    final cp = widget.state.codeplug!;
    final c = k ?? Contact.blank(cp.freeContactNumber());
    if (c.number < 0) return toast(context, 'Kein freier Kontaktplatz mehr.', error: true);
    final name = TextEditingController(text: c.name), id = TextEditingController(text: c.id == 0 ? '' : '${c.id}');
    var type = c.callType, ts = c.timeslot;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, set) => AlertDialog(
        title: Text(k == null ? 'Neuer Kontakt' : 'Kontakt ${c.number}'),
        content: SizedBox(
          width: 420,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, maxLength: 16, decoration: const InputDecoration(labelText: 'Name', counterText: '')),
            const SizedBox(height: 12),
            TextField(controller: id, decoration: const InputDecoration(labelText: 'Sprechgruppe oder DMR-ID')),
            const SizedBox(height: 12),
            SegmentedButton<int>(
              segments: [
                for (final e in types.entries)
                  ButtonSegment(value: e.key, label: Text(e.value), icon: Icon(const [Icons.groups, Icons.person, Icons.campaign][e.key])),
              ],
              selected: {type},
              onSelectionChanged: (v) => set(() => type = v.first),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: ts,
              decoration: const InputDecoration(labelText: 'Zeitschlitz'),
              items: const [
                DropdownMenuItem(value: 0, child: Text('wie Kanal')),
                DropdownMenuItem(value: 1, child: Text('TS 1')),
                DropdownMenuItem(value: 2, child: Text('TS 2')),
              ],
              onChanged: (v) => ts = v ?? 0,
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Abbrechen')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Übernehmen')),
        ],
      )),
    );
    if (ok != true) return;
    final v = int.tryParse(id.text.trim()) ?? 0;
    if (name.text.trim().isEmpty || v <= 0 || v > 16777215) {
      if (mounted) toast(context, 'Name und eine ID von 1 bis 16777215 eingeben.', error: true);
      return;
    }
    c
      ..name = name.text.trim()
      ..id = v
      ..callType = type
      ..timeslot = ts;
    if (k == null) cp.contacts.add(c);
    cp.contacts.sort((a, b) => a.number.compareTo(b.number));
    widget.state.changed();
  }

  @override
  Widget build(BuildContext context) {
    final cp = widget.state.codeplug;
    if (cp == null) return needCodeplug(widget.go);
    final f = filter.toLowerCase();
    final list = cp.contacts.where((k) => f.isEmpty || k.name.toLowerCase().contains(f) || '${k.id}'.contains(f)).toList();
    picked.removeWhere((n) => !cp.contacts.any((k) => k.number == n));
    return PageFrame(title: 'Kontakte (${cp.contacts.length} / $maxContacts)', actions: [
      SizedBox(width: 200, child: TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Name oder ID'), onChanged: (v) => setState(() => filter = v))),
      const SizedBox(width: 8),
      OutlinedButton.icon(onPressed: _talkgroups, icon: const Icon(Icons.travel_explore), label: const Text('Sprechgruppen-Liste')),
      const SizedBox(width: 8),
      OutlinedButton.icon(onPressed: _templates, icon: const Icon(Icons.playlist_add), label: const Text('BrandMeister DE')),
      const SizedBox(width: 8),
      FilledButton.icon(onPressed: () => _edit(null), icon: const Icon(Icons.add), label: const Text('Neuer Kontakt')),
    ], children: [
      const N8Note('Sprechgruppe (TG) ruft alle, die die Gruppe hören. Einzelruf (PC) geht an eine DMR-ID, zum Beispiel '
          'den Echotest 262997. Am Funkgerät wählst du das Ziel im DMR-Kanal aus der Kontaktliste oder gibst eine '
          'Nummer direkt ein.'),
      SelectionBar(
        selected: picked.length,
        total: cp.contacts.length,
        noun: 'Kontakten',
        onAll: () => setState(() => picked.addAll(list.map((k) => k.number))),
        onNone: () => setState(picked.clear),
        onDelete: () => _delete(cp.contacts.where((k) => picked.contains(k.number))),
      ),
      Card(
        child: DataTable(
          showCheckboxColumn: true,
          onSelectAll: (v) => setState(() => v == true ? picked.addAll(list.map((k) => k.number)) : picked.clear()),
          columns: const [
            DataColumn(label: Text('')),
            DataColumn(label: Text('Nr.'), numeric: true),
            DataColumn(label: Text('Name')),
            DataColumn(label: Text('ID'), numeric: true),
            DataColumn(label: Text('Art')),
            DataColumn(label: Text('TS')),
            DataColumn(label: Text('')),
          ],
          rows: [
            for (final k in list)
              DataRow(
                  selected: picked.contains(k.number),
                  onSelectChanged: (v) => setState(() => v == true ? picked.add(k.number) : picked.remove(k.number)),
                  cells: [
                DataCell(IconButton(tooltip: 'Bearbeiten', icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _edit(k))),
                DataCell(Text('${k.number}')),
                DataCell(Text(k.name), onTap: () => _edit(k)),
                DataCell(Text('${k.id}')),
                DataCell(Text(types[k.callType] ?? '')),
                DataCell(Text(k.timeslot == 0 ? 'Kanal' : '${k.timeslot}')),
                DataCell(IconButton(
                  tooltip: 'Löschen',
                  icon: const Icon(Icons.delete_outline, size: 18),
                  onPressed: () => _delete([k]),
                )),
              ]),
          ],
        ),
      ),
    ]);
  }
}

class GroupsPage extends StatefulWidget {
  final AppState state;
  final void Function(String) go;
  const GroupsPage({super.key, required this.state, required this.go});
  @override
  State<GroupsPage> createState() => _GroupsPageState();
}

class _GroupsPageState extends State<GroupsPage> {
  final Set<int> picked = {}; // Gruppennummern
  @override
  Widget build(BuildContext context) {
    final cp = widget.state.codeplug;
    if (cp == null) return needCodeplug(widget.go);
    String kName(int n) => cp.contacts.where((k) => k.number == n).firstOrNull?.name ?? '#$n';
    return PageFrame(title: 'RX-Gruppen (${cp.groups.length} / $maxGroups)', actions: [
      FilledButton.icon(
        onPressed: () async {
          final n = cp.freeGroupNumber();
          if (n < 0) return toast(context, 'Keine freie RX-Gruppe mehr.', error: true);
          final name = await askText(context, 'Neue RX-Gruppe', 'Name (max. 16)', 'Gruppe $n');
          if (name == null) return;
          cp.groups.add(RxGroup(n, name.length > 16 ? name.substring(0, 16) : name, []));
          widget.state.changed();
        },
        icon: const Icon(Icons.add),
        label: const Text('Neue RX-Gruppe'),
      ),
    ], children: [
      if (cp.groups.isNotEmpty)
        SelectionBar(
          selected: picked.length,
          total: cp.groups.length,
          noun: 'RX-Gruppen',
          onAll: () => setState(() => picked.addAll(cp.groups.map((g) => g.number))),
          onNone: () => setState(picked.clear),
          onDelete: () async {
            if (!await confirm(context, '${picked.length} RX-Gruppen löschen?')) return;
            for (final c in cp.channels) {
              if (picked.contains(c.rxGroup)) c.rxGroup = 0;
            }
            cp.groups.removeWhere((g) => picked.contains(g.number));
            setState(picked.clear);
            widget.state.changed();
          },
        ),
      for (final g in cp.groups)
        N8Block(
          title: '${g.name}  (${g.contacts.length} / $groupSize)',
          icon: Icons.groups_outlined,
          actions: [
            Checkbox(
              value: picked.contains(g.number),
              onChanged: (v) => setState(() => v == true ? picked.add(g.number) : picked.remove(g.number)),
            ),
            IconButton(
              tooltip: 'Mehrere Sprechgruppen hinzufügen',
              icon: const Icon(Icons.playlist_add),
              onPressed: () async {
                final have = g.contacts.toSet();
                final pick = await showDialog<List<int>>(
                  context: context,
                  builder: (_) => _PickContacts(cp: cp, already: have, room: groupSize - g.contacts.length),
                );
                if (pick == null) return;
                g.contacts.addAll(pick.take(groupSize - g.contacts.length));
                widget.state.changed();
              },
            ),
            PopupMenuButton<int>(
              tooltip: 'Kontakt hinzufügen',
              icon: const Icon(Icons.person_add_alt),
              itemBuilder: (_) => [
                for (final k in cp.contacts.where((k) => k.callType == 0 && !g.contacts.contains(k.number)))
                  PopupMenuItem(value: k.number, child: Text('${k.name} (${k.id})')),
              ],
              onSelected: (n) {
                if (g.contacts.length < groupSize) g.contacts.add(n);
                widget.state.changed();
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await confirm(context, 'RX-Gruppe „${g.name}“ löschen?')) {
                  cp.groups.remove(g);
                  for (final c in cp.channels) {
                    if (c.rxGroup == g.number) c.rxGroup = 0;
                  }
                  widget.state.changed();
                }
              },
            ),
          ],
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            if (g.contacts.isEmpty) const Text('Noch keine Sprechgruppen.'),
            for (final n in g.contacts)
              InputChip(
                label: Text(kName(n)),
                onDeleted: () {
                  g.contacts.remove(n);
                  widget.state.changed();
                },
              ),
          ]),
        ),
    ]);
  }
}

/// Sprechgruppen (Kontakte) für eine RX-Gruppe wählen, mit Suche und Mehrfachauswahl
class _PickContacts extends StatefulWidget {
  final Codeplug cp;
  final Set<int> already;
  final int room;
  const _PickContacts({required this.cp, required this.already, required this.room});
  @override
  State<_PickContacts> createState() => _PickContactsState();
}

class _PickContactsState extends State<_PickContacts> {
  final Set<int> pick = {};
  String f = '';
  @override
  Widget build(BuildContext context) {
    final list = widget.cp.contacts
        .where((k) => k.callType == 0 && !widget.already.contains(k.number))
        .where((k) => f.isEmpty || k.name.toLowerCase().contains(f) || '${k.id}'.contains(f))
        .toList();
    return AlertDialog(
      title: Text('Sprechgruppen hinzufügen (noch ${widget.room} frei)'),
      content: SizedBox(
        width: 440,
        height: 480,
        child: Column(children: [
          TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Name oder TG'), onChanged: (v) => setState(() => f = v.toLowerCase())),
          Row(children: [
            TextButton(onPressed: () => setState(() => pick.addAll(list.take(widget.room).map((k) => k.number))), child: const Text('Alle sichtbaren')),
            TextButton(onPressed: () => setState(pick.clear), child: const Text('Keine')),
          ]),
          Expanded(
            child: ListView(children: [
              for (final k in list)
                CheckboxListTile(
                  dense: true,
                  value: pick.contains(k.number),
                  title: Text(k.name),
                  subtitle: Text('TG ${k.id}'),
                  onChanged: (v) => setState(() => v == true ? pick.add(k.number) : pick.remove(k.number)),
                ),
            ]),
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Abbrechen')),
        FilledButton(
          onPressed: pick.isEmpty || pick.length > widget.room ? null : () => Navigator.pop(context, pick.toList()),
          child: Text(pick.length > widget.room ? 'Höchstens ${widget.room}' : '${pick.length} hinzufügen'),
        ),
      ],
    );
  }
}

class FreifunkPage extends StatefulWidget {
  final AppState state;
  final void Function(String) go;
  const FreifunkPage({super.key, required this.state, required this.go});
  @override
  State<FreifunkPage> createState() => _FreifunkPageState();
}

class _FreifunkPageState extends State<FreifunkPage> {
  bool dmr446 = false, dmrFreenet = false, zone = true;

  void _add() {
    final cp = widget.state.codeplug!;
    final added = <int>[];
    for (final f in freifunkChannels(dmr446: dmr446, dmrFreenet: dmrFreenet)) {
      if (cp.channels.any((c) => c.name == f.name)) continue;
      final n = cp.freeChannelNumber();
      if (n < 0) break;
      cp.channels.add(Channel.blank(n)
        ..name = f.name
        ..rxHz = f.hz
        ..txHz = f.hz
        ..dmr = f.dmr
        ..colorCode = 1
        ..timeslot = 1
        // PMR446 mit 500 mW, Freenet mit 1 W (im Grenzstreifen 500 mW): jeweils das Erlaubte; weniger ist im Kanal wählbar
        ..power = powerMwToByte(freifunkMaxMw(f.hz, border: cp.kv.getBool(KvKey.ffBorder) == true) ?? 500));
      added.add(n);
    }
    cp.channels.sort((a, b) => a.number.compareTo(b.number));
    if (zone && added.isNotEmpty) {
      final slot = cp.freeZoneSlot();
      if (slot >= 0) cp.zones.add(Zone(slot, 'Freifunk', added.take(zoneSize).toList()));
    }
    widget.state.changed();
    toast(context, '${added.length} Kanäle hinzugefügt${zone && added.isNotEmpty ? ', Zone „Freifunk“ angelegt' : ''}.');
  }

  @override
  Widget build(BuildContext context) {
    final cp = widget.state.codeplug;
    if (cp == null) return needCodeplug(widget.go);
    final list = freifunkChannels(dmr446: dmr446, dmrFreenet: dmrFreenet);
    return PageFrame(title: 'Freifunk-Kanäle', children: [
      const N8Note(
          'PMR446 (16 Kanäle, 446,00625-446,19375 MHz) und Freenet (6 Kanäle bei 149 MHz) sind anmeldefrei. Die N8-'
          'Firmware sendet dort nur auf diesen Kanälen, mit 12,5 kHz und höchstens 500 mW (PMR446) oder 1 W (Freenet), '
          'analog (FM) oder DMR. Kleinere Stufen (100 mW, bei Freenet auch 500 mW) wählst du im Kanal oder am Gerät. In '
          'der Betriebsart Freifunk (Codeplug › Grundeinstellungen, oder am Gerät die Kachel Betriebsart) sendet sie '
          'nirgends sonst.',
          icon: Icons.wifi_tethering),
      N8Block(
        title: 'Kanäle',
        icon: Icons.list,
        actions: [
          FilterChip(label: const Text('DMR446 dazu'), selected: dmr446, onSelected: (v) => setState(() => dmr446 = v)),
          const SizedBox(width: 8),
          FilterChip(label: const Text('Freenet DMR dazu'), selected: dmrFreenet, onSelected: (v) => setState(() => dmrFreenet = v)),
          const SizedBox(width: 8),
          FilterChip(label: const Text('Zone anlegen'), selected: zone, onSelected: (v) => setState(() => zone = v)),
          const SizedBox(width: 12),
          FilledButton.icon(onPressed: _add, icon: const Icon(Icons.playlist_add), label: const Text('In den Codeplug')),
        ],
        child: Wrap(spacing: 8, runSpacing: 8, children: [
          for (final f in list) Chip(label: Text('${f.name}  ${mhz(f.hz)}')),
        ]),
      ),
    ]);
  }
}
