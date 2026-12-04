// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../src/ble.dart';
import '../src/codeplug.dart';
import '../src/cps.dart';
import '../src/dmrdata.dart';
import '../src/link.dart';
import '../src/state.dart';
import 'pages_device.dart';
import 'theme.dart';

/// Text aus dem Netz, sonst der Stand bei Auslieferung (Asset)
Future<({String text, bool online})> fetchOrAsset(String url, String asset) async {
  try {
    final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 60));
    if (r.statusCode == 200 && r.bodyBytes.isNotEmpty) return (text: r.body, online: true);
  } catch (_) {}
  return (text: await rootBundle.loadString(asset), online: false);
}

/// Sprechgruppen aus der N8schicht-Liste als Kontakte übernehmen. Gibt die Zahl der neuen Kontakte zurück.
class TalkgroupImport extends StatefulWidget {
  final Codeplug codeplug;
  const TalkgroupImport({super.key, required this.codeplug});
  @override
  State<TalkgroupImport> createState() => _TalkgroupImportState();
}

class _TalkgroupImportState extends State<TalkgroupImport> {
  List<Talkgroup>? all;
  bool online = false;
  String f = '';
  final Set<int> pick = {};

  @override
  void initState() {
    super.initState();
    fetchOrAsset(talkgroupsUrl, 'assets/talkgroup_ids.json').then((r) {
      if (!mounted) return;
      setState(() {
        all = parseTalkgroups(r.text);
        online = r.online;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final cp = widget.codeplug;
    final have = {for (final k in cp.contacts) if (k.callType == 0) k.id};
    final room = maxContacts - cp.contacts.length;
    final list = (all ?? const <Talkgroup>[])
        .where((t) => f.isEmpty || t.name.toLowerCase().contains(f) || '${t.id}'.startsWith(f))
        .toList();
    return AlertDialog(
      title: const Text('Sprechgruppen der N8schicht-Liste'),
      content: SizedBox(
        width: 520,
        height: 540,
        child: all == null
            ? const Center(child: CircularProgressIndicator())
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${all!.length} Sprechgruppen, ${online ? 'aktuell von GitHub' : 'Stand dieser CPS-Version (offline)'}. '
                    'Noch $room Kontaktplätze frei.'),
                const SizedBox(height: 8),
                TextField(
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Name oder TG-Nummer'),
                  onChanged: (v) => setState(() => f = v.toLowerCase()),
                ),
                Row(children: [
                  TextButton(
                    onPressed: () => setState(() => pick.addAll(list.where((t) => !have.contains(t.id)).map((t) => t.id))),
                    child: const Text('Alle sichtbaren'),
                  ),
                  TextButton(
                    onPressed: () => setState(() => pick.addAll(all!.where((t) => !have.contains(t.id) && '${t.id}'.startsWith('262')).map((t) => t.id))),
                    child: const Text('Deutschland (262…)'),
                  ),
                  TextButton(onPressed: () => setState(pick.clear), child: const Text('Keine')),
                ]),
                Expanded(
                  child: ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final t = list[i];
                      final there = have.contains(t.id);
                      return CheckboxListTile(
                        dense: true,
                        value: there || pick.contains(t.id),
                        title: Text(t.name),
                        subtitle: Text('TG ${t.id}${there ? ' · schon vorhanden' : ''}'),
                        onChanged: there ? null : (v) => setState(() => v == true ? pick.add(t.id) : pick.remove(t.id)),
                      );
                    },
                  ),
                ),
              ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Abbrechen')),
        FilledButton(
          onPressed: pick.isEmpty || pick.length > room
              ? null
              : () {
                  var added = 0;
                  for (final t in all!.where((t) => pick.contains(t.id))) {
                    final n = cp.freeContactNumber();
                    if (n < 0) break;
                    cp.contacts.add(Contact.blank(n)
                      ..name = t.contactName
                      ..id = t.id
                      ..callType = 0);
                    added++;
                  }
                  Navigator.pop(context, added);
                },
          child: Text(pick.length > room ? 'Höchstens $room' : '${pick.length} hinzufügen'),
        ),
      ],
    );
  }
}

/// DMR-ID-Datenbank: Namen zu DMR-IDs auf dem Funkgerät, aus FreeRadioID.net
class IdDbPage extends StatefulWidget {
  final AppState state;
  const IdDbPage({super.key, required this.state});
  @override
  State<IdDbPage> createState() => _IdDbPageState();
}

class _IdDbPageState extends State<IdDbPage> {
  bool everyone = false; // auch RadioID.net-IDs (über FreeRadioID.net)
  final Set<String> countries = {'Germany', 'Austria', 'Switzerland'};
  int textLen = 24;
  List<DmrUser>? users;
  bool online = false, loading = false;
  double? progress;
  String? status;

  Future<void> _load() async {
    setState(() {
      loading = true;
      status = everyone ? 'Lade alle IDs von FreeRadioID.net (einige MB) …' : 'Lade die IDs von FreeRadioID.net …';
    });
    try {
      final r = everyone
          ? await fetchOrAsset(freeRadioIdAllUrl, 'assets/freeradioid_local.json')
          : await fetchOrAsset(freeRadioIdLocalUrl, 'assets/freeradioid_local.json');
      final u = parseUsers(r.text);
      setState(() {
        users = u;
        online = r.online;
        status = '${u.length} IDs geladen${r.online ? '' : ' (offline: Stand dieser CPS-Version, nur FreeRadioID.net)'}.';
      });
    } catch (e) {
      setState(() => status = 'Laden fehlgeschlagen: $e');
    } finally {
      setState(() => loading = false);
    }
  }

  List<DmrUser> get _chosen {
    final u = users ?? const <DmrUser>[];
    // FreeRadioID.net-eigene IDs (remarks) immer, die übrigen nach Land
    if (!everyone || countries.isEmpty) return u;
    return u.where((x) => x.freeRadioId || countries.contains(x.country)).toList();
  }

  Future<void> _write() async {
    final s = widget.state;
    if (s.port == null) return toast(context, 'Wähle zuerst unter Verbindung ein Kabel oder einen Bluetooth-Adapter.', error: true);
    final db = IdDb(textLen: textLen);
    final built = db.build(_chosen);
    s.setBusy(true);
    setState(() {
      progress = 0;
      status = 'Schreibe ${built.count} IDs …';
    });
    ByteLink? link;
    try {
      link = await openLink(s.port!, bleChunk: s.bleChunk);
      await Cps(link).writeBlobs('Schreibe DMR-IDs', [
        (addr: IdDb.area1Wire, data: built.area1),
        if (built.area2.isNotEmpty) (addr: IdDb.area2Wire, data: built.area2),
      ], progress: (d, t) => setState(() => progress = d / t));
      s.log('DMR-ID-Datenbank geschrieben (${built.count} IDs, FreeRadioID.net)');
      setState(() => status = '${built.count} IDs geschrieben. Das Funkgerät startet neu und zeigt bei Rufen Rufzeichen und Namen.');
    } catch (e) {
      setState(() => status = 'Fehler: $e');
      s.log('Fehler beim Schreiben der DMR-IDs: $e');
    } finally {
      await link?.close();
      s.setBusy(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = IdDb(textLen: textLen);
    final chosen = _chosen;
    final fits = chosen.length <= db.capacity;
    final allCountries = {for (final u in users ?? const <DmrUser>[]) if (u.country.isNotEmpty) u.country}.toList()..sort();
    return PageFrame(title: 'DMR-ID-Datenbank', children: [
      const N8Note('Das Funkgerät zeigt bei einem DMR-Ruf Rufzeichen und Namen, wenn die DMR-ID in dieser Datenbank steht. '
          'Die IDs kommen von FreeRadioID.net; dort sind auf Wunsch auch alle RadioID.net-IDs enthalten.'),
      BlockRow(children: [
        N8Block(
          title: 'Quelle',
          icon: Icons.travel_explore,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Nur FreeRadioID.net'), icon: Icon(Icons.verified_outlined)),
                ButtonSegment(value: true, label: Text('Alle IDs (mit RadioID.net)'), icon: Icon(Icons.public)),
              ],
              selected: {everyone},
              onSelectionChanged: loading ? null : (v) => setState(() {
                everyone = v.first;
                users = null;
              }),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: loading ? null : _load,
              icon: const Icon(Icons.download),
              label: Text(users == null ? 'IDs laden' : 'Neu laden'),
            ),
            if (status != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(status!)),
            if (progress != null) Padding(padding: const EdgeInsets.only(top: 8), child: LinearProgressIndicator(value: progress)),
          ]),
        ),
        N8Block(
          title: 'Auswahl und Platz',
          icon: Icons.tune,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            DropdownButtonFormField<int>(
              initialValue: textLen,
              decoration: const InputDecoration(labelText: 'Textlänge pro Eintrag'),
              items: const [
                DropdownMenuItem(value: 16, child: Text('16 Zeichen (Rufzeichen und Vorname)')),
                DropdownMenuItem(value: 24, child: Text('24 Zeichen (mit Ort, empfohlen)')),
                DropdownMenuItem(value: 32, child: Text('32 Zeichen (lang)')),
              ],
              onChanged: (v) => setState(() => textLen = v ?? 24),
            ),
            const SizedBox(height: 12),
            if (everyone && users != null) ...[
              const Text('Länder (leer = alle; FreeRadioID.net-IDs sind immer dabei):'),
              const SizedBox(height: 4),
              SizedBox(
                height: 160,
                child: SingleChildScrollView(
                  child: Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final c in allCountries)
                      FilterChip(
                        label: Text(c),
                        selected: countries.contains(c),
                        onSelected: (v) => setState(() => v ? countries.add(c) : countries.remove(c)),
                      ),
                  ]),
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text('${chosen.length} IDs gewählt, Platz für ${db.capacity}.'),
            if (!fits)
              N8Note('Es passen nur die ersten ${db.capacity} (nach ID). Wähle weniger Länder oder eine kürzere Textlänge.',
                  color: n8Warn, icon: Icons.warning_amber),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: users == null || chosen.isEmpty || loading || progress != null && progress! < 1 ? null : _write,
              icon: const Icon(Icons.upload),
              label: const Text('Ins Funkgerät schreiben'),
            ),
          ]),
        ),
      ]),
      if (users != null && chosen.isNotEmpty)
        N8Block(
          title: 'Vorschau (so steht es im Funkgerät)',
          icon: Icons.visibility_outlined,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final u in chosen.take(8))
              Text('${u.id}  ${db.decodeText(db.record(u.id, u.text))}', style: const TextStyle(fontFamily: 'monospace')),
          ]),
        ),
    ]);
  }
}
