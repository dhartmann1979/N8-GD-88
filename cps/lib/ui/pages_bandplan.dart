// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../src/bandplan.dart';
import '../src/state.dart';
import 'pages_codeplug.dart';
import 'pages_device.dart';
import 'pages_dmrdata.dart';
import 'theme.dart';

/// Bandplan, Kanalvorlagen und Relaislisten: Kanäle für den Codeplug erzeugen, zum Senden oder nur zum Hören
class BandplanPage extends StatefulWidget {
  final AppState state;
  final void Function(String) go;
  const BandplanPage({super.key, required this.state, required this.go});
  @override
  State<BandplanPage> createState() => _BandplanPageState();
}

class _BandplanPageState extends State<BandplanPage> {
  bool listenOnly = true; // ohne Amateurfunkzeugnis: alles „Nur RX“
  bool zone = true;
  final Set<String> picked = {'2m-simplex', '70cm-simplex'};

  // Relais
  List<Repeater>? reps;
  String source = '', status = '';
  bool loading = false;
  String country = 'Germany', stateName = '', band = '', kind = '', filter = '';
  final Set<int> sel = {}; // Indizes in reps

  void _addTemplates() {
    final cp = widget.state.codeplug!;
    var n = 0;
    for (final t in planTemplates().where((t) => picked.contains(t.id))) {
      n += addPlanChannels(cp, t.channels, listenOnly: listenOnly, zone: zone ? t.title : null).length;
    }
    widget.state.changed();
    toast(context, n == 0 ? 'Alle gewählten Kanäle sind schon im Codeplug.' : '$n Kanäle hinzugefügt${listenOnly ? ' (nur hören)' : ''}.');
  }

  Future<void> _load(String what) async {
    setState(() {
      loading = true;
      status = 'Lade …';
    });
    try {
      String text;
      if (what == 'file') {
        final f = await FilePicker.pickFile(dialogTitle: 'Relaisliste öffnen (CHIRP-CSV oder JSON)');
        if (f == null) {
          setState(() => loading = false);
          return;
        }
        text = utf8.decode(await f.readAsBytes(), allowMalformed: true);
        source = f.name;
      } else if (what == 'repeatermap') {
        final ask = await _askLocator();
        final pos = ask == null ? null : locatorToLatLon(ask.loc);
        if (ask == null || pos == null) {
          setState(() => loading = false);
          return;
        }
        final r = await http.get(Uri.parse(repeatermapAroundUrl(pos.lat, pos.lon, radiusKm: ask.km)),
            headers: {'User-Agent': 'N8-GD-88-CPS (github.com/dhartmann1979/N8-GD-88)'}).timeout(const Duration(seconds: 60));
        if (r.statusCode != 200) throw 'HTTP ${r.statusCode}';
        text = utf8.decode(r.bodyBytes, allowMalformed: true);
        source = 'repeatermap.de, ${ask.km} km um ${ask.loc}';
        country = '';
      } else if (what == 'n8') {
        final r = await fetchOrAsset(n8RepeatersUrl, 'assets/n8_repeaters.json');
        text = r.text;
        source = 'N8schicht-Liste${r.online ? '' : ' (offline)'}';
      } else {
        final r = await http.get(Uri.parse(radioIdRepeatersUrl)).timeout(const Duration(seconds: 90));
        if (r.statusCode != 200) throw 'HTTP ${r.statusCode}';
        text = utf8.decode(r.bodyBytes, allowMalformed: true);
        source = 'RadioID.net';
      }
      final list = parseRepeaterFile(text);
      setState(() {
        reps = list;
        sel.clear();
        if (!list.any((r) => r.country == country)) country = '';
        stateName = '';
        status = list.isEmpty ? 'In „$source“ stehen keine Relais, die das CPS lesen kann.' : '${list.length} Relais aus $source.';
      });
    } catch (e) {
      setState(() => status = 'Laden fehlgeschlagen: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<({String loc, int km})?> _askLocator() async {
    final c = TextEditingController(text: widget.state.db.setting('locator') ?? '');
    var km = repeatermapRadius(int.tryParse(widget.state.db.setting('repeatermapKm') ?? '') ?? 50);
    String? err;
    final loc = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Relais im Umkreis (repeatermap.de)'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextField(
              controller: c,
              autofocus: true,
              maxLength: 6,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(labelText: 'Locator, z. B. JO41OR', errorText: err),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              initialValue: km,
              decoration: const InputDecoration(labelText: 'Umkreis'),
              items: [for (final r in repeatermapRadii) DropdownMenuItem(value: r, child: Text('$r km'))],
              onChanged: (v) => set(() => km = v ?? km),
            ),
            const SizedBox(height: 12),
            const Text('Lädt FM- und DMR-Relais auf 2 m und 70 cm. CTCSS-Ton und Color Code übernimmt das CPS aus den '
                'Bemerkungen, wenn sie dort stehen.'),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Abbrechen')),
            FilledButton(
              onPressed: () => validLocator(c.text) ? Navigator.pop(ctx, c.text.trim().toUpperCase()) : set(() => err = '4 oder 6 Stellen, z. B. JO41 oder JO41OR'),
              child: const Text('Suchen'),
            ),
          ],
        ),
      ),
    );
    if (loc == null) return null;
    widget.state.db.setSetting('locator', loc);
    widget.state.db.setSetting('repeatermapKm', '$km');
    return (loc: loc, km: km);
  }

  List<int> get _shown {
    final r = reps ?? const <Repeater>[];
    final f = filter.toLowerCase();
    return [
      for (var i = 0; i < r.length; i++)
        if ((country.isEmpty || r[i].country == country) &&
            (stateName.isEmpty || r[i].state == stateName) &&
            (band.isEmpty || r[i].band == band) &&
            (kind.isEmpty || (kind == 'DMR') == r[i].dmr) &&
            (f.isEmpty || r[i].call.toLowerCase().contains(f) || r[i].city.toLowerCase().contains(f)))
          i,
    ];
  }

  void _addRepeaters() {
    final cp = widget.state.codeplug!;
    final r = reps!;
    final chans = [for (final i in sel.toList()..sort()) ...r[i].channels()];
    final n = addPlanChannels(cp, chans, listenOnly: listenOnly, zone: zone ? 'Relais' : null).length;
    widget.state.changed();
    setState(sel.clear);
    toast(context, n == 0 ? 'Diese Relais sind schon im Codeplug.' : '$n Kanäle hinzugefügt${listenOnly ? ' (nur hören)' : ''}.');
  }

  @override
  Widget build(BuildContext context) {
    final cp = widget.state.codeplug;
    if (cp == null) return needCodeplug(widget.go);
    final r = reps ?? const <Repeater>[];
    final shown = _shown;
    final countries = {for (final x in r) if (x.country.isNotEmpty) x.country}.toList()..sort();
    final states = {for (final x in r) if (x.state.isNotEmpty && (country.isEmpty || x.country == country)) x.state}.toList()..sort();
    return PageFrame(title: 'Bandplan & Relais', children: [
      N8Block(
        title: 'Betriebsart',
        icon: Icons.verified_user_outlined,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Nur hören (Freifunk, ohne Zeugnis)'), icon: Icon(Icons.hearing)),
              ButtonSegment(value: false, label: Text('Amateurfunk (mit Rufzeichen)'), icon: Icon(Icons.cell_tower)),
            ],
            selected: {listenOnly},
            onSelectionChanged: (v) => setState(() => listenOnly = v.first),
          ),
          const SizedBox(height: 8),
          Text(listenOnly
              ? 'Amateurfunk-Kanäle werden als „Nur RX“ angelegt: Du kannst Relais und Simplex hören, das Gerät sendet dort nicht. '
                  'Das gilt auch mit Freifunk-Modus am Gerät, denn der Empfang ist nie gesperrt.'
              : 'Kanäle werden zum Senden angelegt, mit Ablage, CTCSS, Color Code und Zeitschlitz. Dafür brauchst du ein '
                  'Amateurfunkzeugnis und ein Rufzeichen; der Freifunk-Modus am Gerät muss aus sein.'),
          const SizedBox(height: 8),
          FilterChip(label: const Text('Zonen anlegen'), selected: zone, onSelected: (v) => setState(() => zone = v)),
        ]),
      ),
      N8Block(
        title: 'Kanalvorlagen aus dem Bandplan',
        icon: Icons.auto_awesome_motion_outlined,
        actions: [
          FilledButton.icon(
            onPressed: picked.isEmpty ? null : _addTemplates,
            icon: const Icon(Icons.playlist_add),
            label: const Text('In den Codeplug'),
          ),
        ],
        child: Column(children: [
          for (final t in planTemplates())
            CheckboxListTile(
              dense: true,
              value: picked.contains(t.id),
              title: Text('${t.title}  (${t.channels.length} Kanäle)'),
              subtitle: Text(t.note),
              onChanged: (v) => setState(() => v == true ? picked.add(t.id) : picked.remove(t.id)),
            ),
        ]),
      ),
      N8Block(
        title: 'Relais',
        icon: Icons.cell_tower,
        actions: [
          OutlinedButton.icon(onPressed: loading ? null : () => _load('repeatermap'), icon: const Icon(Icons.my_location), label: const Text('RepeaterMap (Locator)')),
          const SizedBox(width: 8),
          OutlinedButton.icon(onPressed: loading ? null : () => _load('radioid'), icon: const Icon(Icons.public), label: const Text('DMR-Relais (RadioID.net)')),
          const SizedBox(width: 8),
          OutlinedButton.icon(onPressed: loading ? null : () => _load('n8'), icon: const Icon(Icons.nightlight_outlined), label: const Text('N8schicht-Liste')),
          const SizedBox(width: 8),
          OutlinedButton.icon(onPressed: loading ? null : () => _load('file'), icon: const Icon(Icons.upload_file), label: const Text('Datei (CSV/JSON)')),
        ],
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const N8Note('RepeaterMap: FM- und DMR-Relais im Umkreis eines Locators von repeatermap.de, nach Entfernung sortiert '
              '(DMR mit Color Code 1 – im Kanal prüfen). RadioID.net: DMR-Relais weltweit mit Color Code und Sprechgruppen je '
              'Zeitschlitz. Dazu Dateien: CHIRP-CSV, Relais-JSON oder eine gespeicherte Suchseite von repeatermap.de.'),
          if (status.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(status)),
          if (r.isNotEmpty) ...[
            Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              if (countries.isNotEmpty)
                SizedBox(
                  width: 200,
                  child: DropdownButtonFormField<String>(
                    initialValue: country,
                    isExpanded: true,
                    menuMaxHeight: 360,
                    decoration: const InputDecoration(labelText: 'Land'),
                    items: [const DropdownMenuItem(value: '', child: Text('Alle')), for (final c in countries) DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis))],
                    onChanged: (v) => setState(() {
                      country = v ?? '';
                      stateName = '';
                      sel.clear();
                    }),
                  ),
                ),
              if (states.isNotEmpty)
                SizedBox(
                  width: 260,
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('st-$country'),
                    initialValue: stateName,
                    isExpanded: true,
                    menuMaxHeight: 360,
                    decoration: const InputDecoration(labelText: 'Bundesland / Region'),
                    items: [const DropdownMenuItem(value: '', child: Text('Alle')), for (final c in states) DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis))],
                    onChanged: (v) => setState(() {
                      stateName = v ?? '';
                      sel.clear();
                    }),
                  ),
                ),
              SegmentedButton<String>(
                segments: const [ButtonSegment(value: '', label: Text('Alle Bänder')), ButtonSegment(value: '2 m', label: Text('2 m')), ButtonSegment(value: '70 cm', label: Text('70 cm'))],
                selected: {band},
                onSelectionChanged: (v) => setState(() => band = v.first),
              ),
              SegmentedButton<String>(
                segments: const [ButtonSegment(value: '', label: Text('FM + DMR')), ButtonSegment(value: 'FM', label: Text('FM')), ButtonSegment(value: 'DMR', label: Text('DMR'))],
                selected: {kind},
                onSelectionChanged: (v) => setState(() => kind = v.first),
              ),
              SizedBox(width: 200, child: TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Rufzeichen oder Ort'), onChanged: (v) => setState(() => filter = v))),
            ]),
            const SizedBox(height: 8),
            SelectionBar(
              selected: sel.length,
              total: shown.length,
              noun: 'Relais',
              onAll: () => setState(() => sel.addAll(shown)),
              onNone: () => setState(sel.clear),
              onDelete: () {},
              deleteLabel: null,
              extra: [
                if (sel.isNotEmpty)
                  FilledButton.icon(onPressed: _addRepeaters, icon: const Icon(Icons.playlist_add), label: Text('${sel.length} in den Codeplug')),
              ],
            ),
            SizedBox(
              height: 380,
              child: ListView.builder(
                itemCount: shown.length,
                itemBuilder: (_, k) {
                  final i = shown[k];
                  final x = r[i];
                  final shift = x.txHz - x.rxHz;
                  final tg = x.talkgroups.map((t) => 'TS${t.ts} ${t.tg}').take(6).join(', ');
                  return CheckboxListTile(
                    dense: true,
                    value: sel.contains(i),
                    title: Text('${x.call}  ${mhz(x.rxHz)}  ${shift == 0 ? 'Simplex' : '${shift > 0 ? '+' : '−'}${(shift.abs() / 1e6).toStringAsFixed(1)} MHz'}'
                        '  ${x.dmr ? 'DMR CC${x.colorCode}' : 'FM${x.tone.isEmpty ? '' : ' ${x.tone} Hz'}'}'),
                    subtitle: Text([
                      x.city,
                      x.state,
                      x.locator,
                      if (x.distanceKm != null) '${x.distanceKm!.toStringAsFixed(1).replaceAll('.', ',')} km',
                      x.network,
                      tg
                    ].where((s) => s.isNotEmpty && s != 'None').join(' · ')),
                    onChanged: (v) => setState(() => v == true ? sel.add(i) : sel.remove(i)),
                  );
                },
              ),
            ),
          ],
        ]),
      ),
      N8Block(
        title: 'Bandplan 2 m, 70 cm, PMR446, Freenet',
        icon: Icons.table_chart_outlined,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: const [
              DataColumn(label: Text('Band')),
              DataColumn(label: Text('von MHz')),
              DataColumn(label: Text('bis MHz')),
              DataColumn(label: Text('Betrieb')),
              DataColumn(label: Text('Nutzung')),
            ],
            rows: [
              for (final s in bandPlan)
                DataRow(cells: [
                  DataCell(Text(s.band)),
                  DataCell(Text((s.loHz / 1e6).toStringAsFixed(4))),
                  DataCell(Text((s.hiHz / 1e6).toStringAsFixed(4))),
                  DataCell(Text(s.mode)),
                  DataCell(Text(s.use, style: TextStyle(color: s.tx ? null : n8Warn))),
                ]),
            ],
          ),
        ),
      ),
    ]);
  }
}
