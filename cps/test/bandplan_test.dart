// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:n8_gd88_cps/src/bandplan.dart';
import 'package:n8_gd88_cps/src/codeplug.dart';

Codeplug empty() => Codeplug();

void main() {
  test('Vorlagen: Raster und Anrufkanäle', () {
    final t = {for (final x in planTemplates()) x.id: x};
    final s2 = t['2m-simplex']!.channels;
    expect(s2.first.rxHz, 145212500);
    expect(s2.last.rxHz, 145587500);
    expect(s2.length, 31);
    expect(s2.firstWhere((c) => c.rxHz == 145500000).name, 'Anruf 145.500');
    expect(s2.every((c) => c.txHz == c.rxHz && !c.dmr), isTrue);
    final r2 = t['2m-relais']!.channels;
    expect(r2.first.rxHz, 145600000);
    expect(r2.first.txHz, 145000000);
    expect(r2.length, 16);
    final r70 = t['70cm-relais']!.channels;
    expect(r70.first.txHz, 438650000 - 7600000);
    expect(r70.last.rxHz, 439425000);
    final dv = t['dmr-simplex']!.channels;
    expect(dv.every((c) => c.dmr && c.talkgroup == 99 && c.colorCode == 1), isTrue);
    expect(t['hoeren']!.channels.every((c) => c.txHz == 0), isTrue);
    for (final x in planTemplates()) {
      for (final c in x.channels) {
        expect(c.name.length, lessThanOrEqualTo(16), reason: c.name);
      }
    }
    // Bandplan: jeder Abschnitt in sich richtig
    for (final s in bandPlan) {
      expect(s.loHz, lessThan(s.hiHz));
    }
  });

  test('RadioID-Format und N8schicht-Liste', () {
    const json = '{"rptrs":[{"callsign":"DB0BRO","city":"Brocken","state":"Sachsen-Anhalt","country":"Germany",'
        '"frequency":"439.13750","color_code":1,"offset":"-7.600","ipsc_network":"BM","talkgroups":['
        '{"talkgroup":920,"description":"DL, OE, HB9","timeslot":1},{"talkgroup":2620,"description":"Sachsen-Anhalt","timeslot":2}]}]}';
    final r = parseRepeaterFile(json).single;
    expect(r.call, 'DB0BRO');
    expect(r.rxHz, 439137500);
    expect(r.txHz, 431537500);
    expect(r.dmr, isTrue);
    expect(r.band, '70 cm');
    final ch = r.channels();
    expect(ch.map((c) => c.name), ['DB0BRO TS1', 'DB0BRO TS2']);
    expect(ch[0].talkgroup, 920);
    expect(ch[1].talkgroup, 2620);
    expect(ch[1].timeslot, 2);
    final n8 = parseRptrs(File('assets/n8_repeaters.json').readAsStringSync());
    expect(n8, isNotEmpty);
    expect(n8.every((x) => x.rxHz > 100000000), isTrue);
  });

  test('CHIRP-CSV und Relais-JSON', () {
    const csv = 'Location,Name,Frequency,Duplex,Offset,Tone,rToneFreq,cToneFreq,DtcsCode,DtcsPolarity,Mode,TStep,Skip,Comment\n'
        '0,DB0XYZ,145.750000,-,0.600000,Tone,123.0,88.5,023,NN,FM,12.50,,Melle\n'
        '1,DB0ABC,438.950000,-,7.600000,,88.5,88.5,023,NN,FM,25.00,,\n'
        '2,DSTAR,439.500000,-,7.600000,,88.5,88.5,023,NN,DV,25.00,,\n';
    final r = parseRepeaterFile(csv);
    expect(r.length, 2);
    expect(r[0].rxHz, 145750000);
    expect(r[0].txHz, 145150000);
    expect(r[0].tone, '123.0');
    expect(r[1].tone, '');
    expect(r[0].channels().single.name, 'DB0XYZ Melle');
    const j = '{"relais":[{"call":"DB0MEL","qth":"Melle","tx":145.6375,"rx":145.0375,"mode":"FM","ctcss":"88.5"},'
        '{"call":"DB0ATV","qth":"x","tx":1291.0,"rx":1276.0,"mode":"ATV"}]}';
    final m = parseRepeaterFile(j).single;
    expect(m.rxHz, 145637500);
    expect(m.txHz, 145037500);
    expect(m.tone, '88.5');
  });

  test('In den Codeplug: nur hören, Sprechgruppen, Zonen', () {
    final cp = empty();
    final t = {for (final x in planTemplates()) x.id: x};
    final a = addPlanChannels(cp, t['dmr-simplex']!.channels, listenOnly: true, zone: 'DMR-Simplex');
    expect(a.length, 9);
    expect(cp.channels.every((c) => c.rxOnly && c.dmr), isTrue);
    expect(cp.contacts.single.id, 99); // eine Sprechgruppe, einmal angelegt
    expect(cp.channels.every((c) => c.txContact == cp.contacts.single.number), isTrue);
    expect(cp.zones.single.channels.length, 9);
    // Noch einmal: nichts doppelt
    expect(addPlanChannels(cp, t['dmr-simplex']!.channels, listenOnly: true, zone: 'DMR-Simplex'), isEmpty);
    // Mit Zeugnis: zum Senden, mit Ablage; „nur hören“-Kanäle bleiben es
    final b = addPlanChannels(cp, t['2m-relais']!.channels, listenOnly: false);
    final c0 = cp.channels.firstWhere((c) => c.number == b.first);
    expect(c0.rxOnly, isFalse);
    expect(c0.txHz, c0.rxHz - 600000);
    addPlanChannels(cp, t['hoeren']!.channels, listenOnly: false);
    expect(cp.channels.firstWhere((c) => c.name == 'ISS 145.800').rxOnly, isTrue);
    // Mehr als eine Zone voll: die Fortsetzung heißt „Name 2“
    final many = [for (var i = 0; i < 100; i++) PlanChannel('K$i', 438000000 + 12500 * i, 438000000 + 12500 * i)];
    addPlanChannels(cp, many, listenOnly: true, zone: 'Viele');
    expect(cp.zones.firstWhere((z) => z.name == 'Viele').channels.length, 80);
    expect(cp.zones.firstWhere((z) => z.name == 'Viele 2').channels.length, 20);
  });

  test('repeatermap.de: Umkreissuche nach Locator (HTML-Tabelle)', () {
    // Aufbau wie search.php?q=JO41OR: Rufzeichen, RX (Eingabe), TX (Ausgabe), Mode, QTH, Locator, Entfernung, Karte
    String row(String call, String rx, String tx, String mode, String qth, String loc, String km) =>
        '<tr><td><a href="detail.php?callsign=$call">$call</a></td><td><a href="index.php?qrg=$rx">$rx</a></td>'
        '<td><a href="index.php?qrg=$tx">$tx</a></td><td>$mode</td><td>$qth</td><td>$loc</td><td>$km</td>'
        '<td class="text-center"><a href="index.php#12/51.7/9.3"><span class="glyphicon"></span></a></td></tr>';
    final html = '<html><body><table class="table"><thead><tr><th>Rufzeichen</th><th>RX (MHz)</th><th>TX (MHz)</th>'
        '<th>Mode</th><th>QTH</th><th>Locator</th><th>Entfernung (km)</th><th>Karte</th></tr></thead><tbody>'
        '${row('DB0AA', '431.68750', '439.28750', 'FM', 'Höxter &amp; Umgebung', 'JO41QS', '11.8')}'
        '${row('DB0AA', '430.41250', '439.81250', 'DMR', 'Höxter', 'JO41QS', '11.8')}'
        '${row('DB0AA', '430.41250', '439.81250', 'C4FM', 'Höxter', 'JO41QS', '11.8')}'
        '${row('DB0BB', '145.00000', '145.60000', 'FM', 'Testberg', 'JO41PU', '16.2')}'
        '</tbody></table></body></html>';
    final r = parseRepeaterFile(html);
    expect(r.length, 3); // C4FM fällt weg
    expect(r[0].call, 'DB0AA');
    expect(r[0].rxHz, 439287500); // Ausgabe des Relais = Empfang
    expect(r[0].txHz, 431687500);
    expect(r[0].dmr, isFalse);
    expect(r[0].city, 'Höxter & Umgebung');
    expect(r[0].locator, 'JO41QS');
    expect(r[0].distanceKm, 11.8);
    expect(r[1].dmr, isTrue);
    expect(r[1].colorCode, 1);
    expect(r[2].band, '2 m');
    expect(repeatermapSearchUrl(' jo41or'), 'https://repeatermap.de/search.php?q=JO41OR');
    expect(validLocator('JO41OR') && validLocator('jo41') && !validLocator('JO4') && !validLocator('ZZ41AA'), isTrue);
    // Bänder, die das Funkgerät nicht empfängt, fallen weg
    final other = '<table><tbody>${row('DB0CC', '1270.00000', '1298.00000', 'FM', 'x', 'JO41AA', '30.0')}'
        '${row('DB0CC', '29.59000', '29.69000', 'FM', 'x', 'JO41AA', '30.0')}</tbody></table>';
    expect(parseRepeaterFile(other), isEmpty);
  });

  test('repeatermap.de: Umkreissuche (aroundme.php), echte Seite um JO41OR', () {
    final r = parseRepeaterFile(File('test/repeatermap_aroundme.html').readAsStringSync());
    // 51 Einträge: ohne C4FM, D-Star, TETRA, ATV, 10 m und 23 cm
    expect(r.every((x) => x.band == '2 m' || x.band == '70 cm'), isTrue);
    final hx = r.firstWhere((x) => x.call == 'DB0HX' && !x.dmr);
    expect(hx.rxHz, 439287500);
    expect(hx.txHz, 431687500);
    expect(hx.locator, 'JO41QS');
    expect(hx.distanceKm, 7.3);
    expect(hx.network, 'Echolink #438372');
    expect(r.firstWhere((x) => x.call == 'DB0HOL' && !x.dmr).tone, '88.5');
    expect(r.firstWhere((x) => x.call == 'DB0PBS' && !x.dmr).tone, '136.5');
    expect(r.firstWhere((x) => x.call == 'DB0XE').tone, '67.0');
    expect(r.firstWhere((x) => x.call == 'DB0KB').tone, '', reason: 'Rufton 1750 Hz ist kein CTCSS');
    expect(r.firstWhere((x) => x.call == 'DB0NHM' && !x.dmr).tone, '');
    expect(r.firstWhere((x) => x.call == 'DB0HOL' && x.dmr).colorCode, 1);
    expect(r.where((x) => x.band == '2 m'), isNotEmpty);
  });

  test('repeatermap.de: Adresse der Umkreissuche, Locator, Radius, Bemerkungen', () {
    final p = locatorToLatLon('JO41OR')!;
    expect(p.lat, closeTo(51.729, 0.001));
    expect(p.lon, closeTo(9.2083, 0.001));
    final u = repeatermapAroundUrl(p.lat, p.lon, radiusKm: 60);
    expect(Uri.parse(u).queryParameters['radius_km'], '100');
    expect(Uri.parse(u).queryParametersAll['bands[]'], ['2m', '70cm']);
    expect(Uri.parse(u).queryParametersAll['modes[]'], ['FM', 'DMR']);
    expect(repeatermapRadius(10), 25);
    expect(repeatermapRadius(500), 150);
    expect(ctcssFromText('FM CTCSS 88,5 Hz + FM, 1750Hz  + DMR CC1'), '88.5');
    expect(ctcssFromText('ID: 262370 / BM262 mit D+ als TG9262'), '');
    expect(colorCodeFromText('DMRplus Netz, Color Code CC3'), 3);
    expect(colorCodeFromText('BM TS2 TG26345'), isNull);
  });

  test('Relais mit gleichem Namen: das zweite bekommt die Frequenz in den Namen', () {
    final cp = empty();
    const a = Repeater(call: 'DB0AA', city: 'Berg', rxHz: 439287500, txHz: 431687500);
    const b = Repeater(call: 'DB0AA', city: 'Berg', rxHz: 145675000, txHz: 145075000);
    const d1 = Repeater(call: 'DB0AA', city: 'Berg', rxHz: 439812500, txHz: 430412500, dmr: true);
    const d2 = Repeater(call: 'DB0AA', city: 'Berg', rxHz: 438837500, txHz: 431237500, dmr: true);
    final all = [...a.channels(), ...b.channels(), ...d1.channels(), ...d2.channels()];
    expect(addPlanChannels(cp, all, listenOnly: false).length, 6);
    expect(cp.channels.map((c) => c.name),
        ['DB0AA Berg', 'DB0AA 145.675', 'DB0AA TS1', 'DB0AA TS2', 'DB0AA 438.84 T1', 'DB0AA 438.84 T2']);
    // Noch einmal dieselben: nichts kommt doppelt
    expect(addPlanChannels(cp, all, listenOnly: false), isEmpty);
    expect(cp.channels.length, 6);
  });
}
