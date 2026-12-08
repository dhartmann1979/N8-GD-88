// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
//
// N8-GD-88 CPS: Codeplug-Programmierung und Firmware-Flasher für das Radioddity GD-88 mit N8-Firmware
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'src/db.dart';
import 'src/state.dart';
import 'ui/pages_aprs.dart';
import 'ui/pages_bandplan.dart';
import 'ui/pages_basics.dart';
import 'ui/pages_codeplug.dart';
import 'ui/pages_dmrdata.dart';
import 'ui/pages_device.dart';
import 'ui/pages_firmware.dart';
import 'ui/pages_system.dart';
import 'ui/theme.dart';

const appVersion = '26.12.3';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dir = p.join((await getApplicationSupportDirectory()).path, 'N8-GD-88');
  Directory(dir).createSync(recursive: true);
  runApp(N8App(dataDir: dir));
}

class N8App extends StatefulWidget {
  final String dataDir;
  const N8App({super.key, required this.dataDir});
  @override
  State<N8App> createState() => _N8AppState();
}

class _N8AppState extends State<N8App> {
  AppState? state;
  DbConfig? config;

  @override
  void initState() {
    super.initState();
    config = N8Db.loadConfig(widget.dataDir);
    if (config != null && !config!.password) _open('');
  }

  String? _open(String password) {
    try {
      final db = N8Db.open(widget.dataDir, config!, password);
      setState(() => state = AppState(db, widget.dataDir, config!));
      return null;
    } catch (e) {
      return '$e';
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget home;
    if (config == null) {
      home = SetupWizard(onDone: (c, pw) {
        N8Db.saveConfig(widget.dataDir, c);
        config = c;
        _open(pw);
      });
    } else if (state == null) {
      home = UnlockPage(onUnlock: _open);
    } else {
      home = Shell(state: state!);
    }
    return MaterialApp(
      title: 'N8-GD-88 CPS',
      debugShowCheckedModeBanner: false,
      theme: n8Theme(),
      home: home,
    );
  }
}

/// Schritt-für-Schritt-Assistent: Salz für die Verschlüsselung der Datenbank, optionales Passwort
class SetupWizard extends StatefulWidget {
  final void Function(DbConfig, String) onDone;
  const SetupWizard({super.key, required this.onDone});
  @override
  State<SetupWizard> createState() => _SetupWizardState();
}

class _SetupWizardState extends State<SetupWizard> {
  int step = 0;
  final salt = TextEditingController(text: newSalt());
  final pw1 = TextEditingController(), pw2 = TextEditingController();
  bool usePassword = false;
  String? error;

  @override
  Widget build(BuildContext context) {
    final steps = <Step>[
      Step(
        title: const Text('Willkommen'),
        isActive: step >= 0,
        content: const Text(
            'Der N8-GD-88 CPS speichert Codeplugs, Einstellungen und das Protokoll in einer verschlüsselten Datenbank '
            '(SQLite3MultipleCiphers, ChaCha20-Poly1305). Dieser Assistent richtet den Schlüssel ein.'),
      ),
      Step(
        title: const Text('Salz'),
        isActive: step >= 1,
        content: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Das Salz macht den Schlüssel einmalig. Es wurde zufällig erzeugt; du kannst auch ein eigenes '
              'eintragen (Base64, mindestens 16 Bytes). Es wird neben der Datenbank gespeichert.'),
          const SizedBox(height: 12),
          TextField(controller: salt, decoration: const InputDecoration(labelText: 'Salz (Base64)')),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.casino_outlined),
              label: const Text('Neu erzeugen'),
              onPressed: () => setState(() => salt.text = newSalt()),
            ),
          ),
        ]),
      ),
      Step(
        title: const Text('Passwort (optional)'),
        isActive: step >= 2,
        content: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: usePassword,
            onChanged: (v) => setState(() => usePassword = v),
            title: const Text('Datenbank zusätzlich mit Passwort schützen'),
            subtitle: const Text('Dann wird das Passwort bei jedem Start abgefragt. Ohne Passwort bleibt die Datei '
                'verschlüsselt, der Schlüssel hängt aber nur am Salz.'),
          ),
          if (usePassword) ...[
            TextField(controller: pw1, obscureText: true, decoration: const InputDecoration(labelText: 'Passwort')),
            const SizedBox(height: 8),
            TextField(controller: pw2, obscureText: true, decoration: const InputDecoration(labelText: 'Wiederholen')),
          ],
          if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: const TextStyle(color: n8Bad))),
        ]),
      ),
      Step(
        title: const Text('Fertig'),
        isActive: step >= 3,
        content: const Text('Die Datenbank wird jetzt angelegt. Danach geht es mit der Verbindung zum Funkgerät weiter.'),
      ),
    ];
    return Scaffold(
      body: Column(children: [
        const N8Header(subtitle: 'Einrichtung'),
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Stepper(
                currentStep: step,
                steps: steps,
                onStepTapped: (i) => setState(() => step = i < step ? i : step),
                onStepCancel: step == 0 ? null : () => setState(() => step--),
                onStepContinue: () {
                  setState(() => error = null);
                  if (step == 1) {
                    try {
                      if (base64Decoded(salt.text.trim()).length < 16) throw const FormatException();
                    } catch (_) {
                      toast(context, 'Das Salz muss Base64 mit mindestens 16 Bytes sein.', error: true);
                      return;
                    }
                  }
                  if (step == 2 && usePassword) {
                    if (pw1.text.length < 6) return setState(() => error = 'Mindestens 6 Zeichen.');
                    if (pw1.text != pw2.text) return setState(() => error = 'Die Passwörter sind verschieden.');
                  }
                  if (step < 3) return setState(() => step++);
                  widget.onDone(DbConfig(salt.text.trim(), usePassword), usePassword ? pw1.text : '');
                },
                controlsBuilder: (context, d) => Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Row(children: [
                    FilledButton(onPressed: d.onStepContinue, child: Text(step == 3 ? 'Datenbank anlegen' : 'Weiter')),
                    const SizedBox(width: 12),
                    if (step > 0) TextButton(onPressed: d.onStepCancel, child: const Text('Zurück')),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

List<int> base64Decoded(String s) => base64Decode(s);

class UnlockPage extends StatefulWidget {
  final String? Function(String) onUnlock;
  const UnlockPage({super.key, required this.onUnlock});
  @override
  State<UnlockPage> createState() => _UnlockPageState();
}

class _UnlockPageState extends State<UnlockPage> {
  final pw = TextEditingController();
  String? error;
  void _go() => setState(() => error = widget.onUnlock(pw.text));
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(children: [
      const N8Header(subtitle: 'Anmelden'),
      Expanded(
        child: Center(
          child: SizedBox(
            width: 380,
            child: N8Block(
              title: 'Datenbank entsperren',
              icon: Icons.lock_outline,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                TextField(controller: pw, obscureText: true, autofocus: true, onSubmitted: (_) => _go(),
                    decoration: InputDecoration(labelText: 'Passwort', errorText: error)),
                const SizedBox(height: 12),
                FilledButton(onPressed: _go, child: const Text('Entsperren')),
              ]),
            ),
          ),
        ),
      ),
    ]),
  );
}

/// Die Kopfzeile wie beim ADN-FRN-Server: Logo, Titel, rechts Status
class N8Header extends StatelessWidget {
  final String subtitle;
  final List<Widget> trailing;
  const N8Header({super.key, this.subtitle = '', this.trailing = const []});
  @override
  Widget build(BuildContext context) => Container(
    height: 48,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: const BoxDecoration(
      color: Color(0xFF0E1424),
      border: Border(bottom: BorderSide(color: n8Blue, width: 2)),
    ),
    child: Row(children: [
      Image.asset('assets/n8_logo.png', height: 26, filterQuality: FilterQuality.medium),
      const SizedBox(width: 14),
      const Text('GD-88 CPS', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
      if (subtitle.isNotEmpty) ...[
        const SizedBox(width: 12),
        Text('·  $subtitle', style: const TextStyle(color: n8Dim)),
      ],
      const Spacer(),
      ...trailing,
    ]),
  );
}

class NavItem {
  final String id, label;
  final IconData icon;
  const NavItem(this.id, this.label, this.icon);
}

class NavGroup {
  final String label;
  final IconData icon;
  final List<NavItem> items;
  const NavGroup(this.label, this.icon, this.items);
}

const navTree = [
  NavGroup('Übersicht', Icons.dashboard_outlined, [NavItem('home', 'Übersicht', Icons.dashboard_outlined)]),
  NavGroup('Gerät', Icons.settings_input_component_outlined, [
    NavItem('connect', 'Verbindung', Icons.usb),
    NavItem('transfer', 'Lesen & Schreiben', Icons.sync_alt),
    NavItem('projects', 'Projekte', Icons.folder_outlined),
  ]),
  NavGroup('Codeplug', Icons.list_alt, [
    NavItem('general', 'Allgemein', Icons.badge_outlined),
    NavItem('basics', 'Grundeinstellungen', Icons.tune),
    NavItem('channels', 'Kanäle', Icons.radio),
    NavItem('zones', 'Zonen', Icons.layers_outlined),
    NavItem('contacts', 'Kontakte', Icons.contacts_outlined),
    NavItem('groups', 'RX-Gruppen', Icons.groups_outlined),
    NavItem('iddb', 'DMR-ID-Datenbank', Icons.badge),
    NavItem('aprs', 'GPS & APRS', Icons.location_on_outlined),
    NavItem('freifunk', 'Freifunk-Kanäle', Icons.wifi_tethering),
    NavItem('bandplan', 'Bandplan & Relais', Icons.cell_tower),
  ]),
  NavGroup('Firmware', Icons.memory, [NavItem('flash', 'Firmware flashen', Icons.system_update_alt)]),
  NavGroup('System', Icons.tune, [
    NavItem('security', 'Datenbank & Sicherheit', Icons.lock_outline),
    NavItem('log', 'Protokoll', Icons.receipt_long_outlined),
    NavItem('about', 'Über & Impressum', Icons.info_outline),
  ]),
];

class Shell extends StatefulWidget {
  final AppState state;
  const Shell({super.key, required this.state});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  String page = 'home';
  final Set<String> open = {}; // Gruppen standardmäßig zugeklappt

  @override
  void initState() {
    super.initState();
    // Für die Screenshots der Doku: N8_START_PAGE=basics öffnet die Seite, N8_START_PROJEKT=<Name> ein Projekt
    final proj = Platform.environment['N8_START_PROJEKT'];
    if (proj != null) {
      final p = widget.state.db.projects().where((x) => x.name == proj).firstOrNull;
      if (p != null) widget.state.loadProject(p);
    }
    final start = Platform.environment['N8_START_PAGE'];
    if (start != null) {
      page = start;
      for (final g in navTree) {
        if (g.items.any((i) => i.id == start)) open.add(g.label);
      }
    }
  }

  void go(String id) => setState(() {
    page = id;
    for (final g in navTree) {
      if (g.items.any((i) => i.id == id)) open.add(g.label);
    }
  });

  Widget _page(AppState s) {
    switch (page) {
      case 'connect':
        return ConnectPage(state: s);
      case 'transfer':
        return TransferPage(state: s, go: go);
      case 'projects':
        return ProjectsPage(state: s, go: go);
      case 'general':
        return GeneralPage(state: s, go: go);
      case 'channels':
        return ChannelsPage(state: s, go: go);
      case 'zones':
        return ZonesPage(state: s, go: go);
      case 'contacts':
        return ContactsPage(state: s, go: go);
      case 'groups':
        return GroupsPage(state: s, go: go);
      case 'basics':
        return BasicsPage(state: s, go: go);
      case 'iddb':
        return IdDbPage(state: s);
      case 'bandplan':
        return BandplanPage(state: s, go: go);
      case 'aprs':
        return AprsPage(state: s, go: go);
      case 'freifunk':
        return FreifunkPage(state: s, go: go);
      case 'flash':
        return FlashPage(state: s);
      case 'security':
        return SecurityPage(state: s);
      case 'log':
        return LogPage(state: s);
      case 'about':
        return const AboutPage(version: appVersion);
      default:
        return HomePage(state: s, go: go);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => Scaffold(
        body: Column(children: [
          N8Header(subtitle: s.projectName + (s.dirty ? ' •' : ''), trailing: [
            if (s.busy) const Padding(padding: EdgeInsets.only(right: 12), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))),
            Icon(s.isBle ? Icons.bluetooth : Icons.usb, size: 18, color: s.port == null ? n8Dim : n8Blue),
            const SizedBox(width: 6),
            Text(s.port == null ? 'kein Anschluss' : s.portLabel, style: const TextStyle(color: n8Dim)),
            const SizedBox(width: 16),
            Tooltip(
              message: 'Projekt speichern (Strg+S)',
              child: IconButton(
                icon: const Icon(Icons.save_outlined),
                onPressed: s.codeplug == null ? null : () {
                  s.saveProject();
                  toast(context, 'Gespeichert');
                },
              ),
            ),
          ]),
          Expanded(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(
                width: 228,
                decoration: const BoxDecoration(color: Color(0xFF0E1424), border: Border(right: BorderSide(color: n8Line))),
                child: ListView(padding: const EdgeInsets.symmetric(vertical: 6), children: [
                  for (final g in navTree)
                    if (g.items.length == 1)
                      _leaf(g.items.first, 0)
                    else ...[
                      ListTile(
                        dense: true,
                        leading: Icon(g.icon, size: 20, color: n8Dim),
                        title: Text(g.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                        trailing: Icon(open.contains(g.label) ? Icons.expand_more : Icons.chevron_right, size: 18),
                        onTap: () => setState(() => open.contains(g.label) ? open.remove(g.label) : open.add(g.label)),
                      ),
                      if (open.contains(g.label)) for (final i in g.items) _leaf(i, 1),
                    ],
                ]),
              ),
              Expanded(
                child: CallbackShortcuts(
                  bindings: {
                    const SingleActivator(LogicalKeyboardKey.keyS, control: true): () {
                      if (s.codeplug != null) s.saveProject();
                    },
                  },
                  child: Focus(autofocus: true, child: _page(s)),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _leaf(NavItem i, int depth) {
    final sel = page == i.id;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(
        color: sel ? n8Blue.withValues(alpha: 0.15) : null,
        borderRadius: BorderRadius.circular(6),
        border: sel ? const Border(left: BorderSide(color: n8Blue, width: 3)) : null,
      ),
      child: ListTile(
        dense: true,
        contentPadding: EdgeInsets.only(left: 12.0 + depth * 14, right: 8),
        horizontalTitleGap: 10,
        minLeadingWidth: 20,
        leading: Icon(i.icon, size: 18, color: sel ? n8Blue : n8Dim),
        title: Text(i.label, style: TextStyle(color: sel ? n8Blue : null)),
        onTap: () => go(i.id),
      ),
    );
  }
}
