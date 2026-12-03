// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
import 'package:material_ui/material_ui.dart';

import '../src/db.dart';
import '../src/state.dart';
import 'pages_device.dart';
import 'theme.dart';

class SecurityPage extends StatefulWidget {
  final AppState state;
  const SecurityPage({super.key, required this.state});
  @override
  State<SecurityPage> createState() => _SecurityPageState();
}

class _SecurityPageState extends State<SecurityPage> {
  final pw1 = TextEditingController(), pw2 = TextEditingController();

  void _rekey(bool remove) {
    final s = widget.state;
    if (!remove && (pw1.text.length < 6 || pw1.text != pw2.text)) {
      return toast(context, 'Mindestens 6 Zeichen, beide Eingaben gleich.', error: true);
    }
    s.db.rekey(s.config, remove ? '' : pw1.text);
    s.config.password = !remove;
    N8Db.saveConfig(s.dataDir, s.config);
    s.log(remove ? 'Datenbank-Passwort entfernt' : 'Datenbank-Passwort geändert');
    pw1.clear();
    pw2.clear();
    setState(() {});
    toast(context, remove ? 'Passwort entfernt.' : 'Passwort gesetzt.');
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final enc = N8Db.encryptedOnDisk(s.dataDir);
    return PageFrame(title: 'Datenbank & Sicherheit', children: [
      BlockRow(children: [
        N8Block(
          title: 'Verschlüsselung',
          icon: Icons.lock_outline,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(enc ? Icons.verified_user : Icons.gpp_bad, color: enc ? n8Good : n8Bad),
              const SizedBox(width: 8),
              Text(enc ? 'Die Datenbank ist verschlüsselt (ChaCha20-Poly1305).' : 'Die Datenbank ist NICHT verschlüsselt.'),
            ]),
            const SizedBox(height: 8),
            Text('Schlüssel: PBKDF2-HMAC-SHA256, $pbkdf2Rounds Runden, Salz aus dem Einrichtungs-Assistenten.\n'
                'Passwort: ${s.config.password ? 'gesetzt (wird beim Start abgefragt)' : 'keines'}\n'
                'Ablage: ${N8Db.dbPath(s.dataDir)}', style: const TextStyle(color: n8Dim)),
          ]),
        ),
        N8Block(
          title: s.config.password ? 'Passwort ändern' : 'Passwort setzen',
          icon: Icons.password,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextField(controller: pw1, obscureText: true, decoration: const InputDecoration(labelText: 'Neues Passwort')),
            const SizedBox(height: 8),
            TextField(controller: pw2, obscureText: true, decoration: const InputDecoration(labelText: 'Wiederholen')),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              FilledButton(onPressed: () => _rekey(false), child: const Text('Übernehmen')),
              if (s.config.password) OutlinedButton(onPressed: () => _rekey(true), child: const Text('Passwort entfernen')),
            ]),
          ]),
        ),
      ]),
    ]);
  }
}

class LogPage extends StatelessWidget {
  final AppState state;
  const LogPage({super.key, required this.state});
  @override
  Widget build(BuildContext context) {
    final lines = state.db.recentLog();
    return PageFrame(title: 'Protokoll', children: [
      N8Block(
        title: 'Letzte Ereignisse',
        icon: Icons.receipt_long_outlined,
        child: lines.isEmpty
            ? const Text('Noch nichts protokolliert.')
            : SelectableText(lines.join('\n'), style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5)),
      ),
    ]);
  }
}

class AboutPage extends StatelessWidget {
  final String version;
  const AboutPage({super.key, required this.version});
  @override
  Widget build(BuildContext context) => PageFrame(title: 'Über & Impressum', children: [
    BlockRow(children: [
      N8Block(
        title: 'N8-GD-88 CPS',
        icon: Icons.info_outline,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Image.asset('assets/n8_logo.png', height: 48),
          const SizedBox(height: 12),
          Text('Version $version\nCodeplug-Programmierung und Firmware-Flasher für das Radioddity GD-88 '
              '(Kydera DR-880UV) mit der N8-Firmware.\n\ngithub.com/dhartmann1979/N8-GD-88'),
          const SizedBox(height: 12),
          const Text('Lizenz: MIT. Die Firmware baut auf RadioFoundry (MIT, © 2026 The RadioFoundry Authors) auf; '
              'Protokolle und Codec-Einbau folgen dessen Spezifikationen. Der AMBE+2-Codec gehört DVSI und wird nie '
              'mitgeliefert: er kommt aus der Original-Firmware des Nutzers.', style: TextStyle(color: n8Dim)),
        ]),
      ),
      const N8Block(
        title: 'Impressum',
        icon: Icons.gavel_outlined,
        child: Text('Angaben gemäß § 5 DDG\n\nDennis Prohl\nDie N8schicht\n\nKontakt: info(at)auf-der-nachtschicht.de\n\n'
            'Verantwortlich für den Inhalt nach § 18 Abs. 2 MStV: Dennis Prohl'),
      ),
      const N8Block(
        title: 'Datenschutz',
        icon: Icons.privacy_tip_outlined,
        child: Text('Der N8-GD-88 CPS arbeitet lokal. Codeplugs, Einstellungen und das Protokoll liegen verschlüsselt '
            'auf diesem Rechner und werden nicht übertragen.\n\nNur wenn du „Neueste von GitHub“ wählst, ruft die App '
            'die Release-Liste und die Firmware-Dateien bei GitHub ab (github.com, api.github.com). Dabei sieht GitHub '
            'deine IP-Adresse; es gilt die Datenschutzerklärung von GitHub.\n\nEs gibt keine Telemetrie, keine Konten und '
            'keine Werbung.'),
      ),
    ]),
  ]);
}
