// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Die N8schicht
//
// Der Zustand der App: Datenbank, aktueller Codeplug, gewählter Port, Protokoll
import 'package:flutter/foundation.dart';

import 'codeplug.dart';
import 'db.dart';

class AppState extends ChangeNotifier {
  final N8Db db;
  final String dataDir;
  final DbConfig config;
  Codeplug? codeplug;
  int? projectId;
  String projectName = 'Neuer Codeplug';
  bool dirty = false;
  String? port;
  bool busy = false;

  /// Bluetooth: Stückgröße beim Senden (20 Byte passt immer, größer ist schneller, wenn der Adapter mitmacht)
  int bleChunk = 20;

  /// Bluetooth: Name des gewählten Adapters (zur Anzeige)
  String? bleName;

  /// Firmware im Funkgerät, zuletzt über „Verbindung prüfen“ oder die Flash-Seite abgefragt (null: unbekannt)
  String? radioFw;

  /// Gewählter Anschluss ist Bluetooth
  bool get isBle => port?.startsWith('ble:') ?? false;

  AppState(this.db, this.dataDir, this.config) {
    port = db.setting('port');
    bleChunk = int.tryParse(db.setting('ble_chunk') ?? '') ?? 20;
    bleName = db.setting('ble_name');
  }

  void setPort(String? p, {String? bleName}) {
    if (p != port) radioFw = null;
    port = p;
    if (p != null) db.setSetting('port', p);
    if (bleName != null) {
      this.bleName = bleName;
      db.setSetting('ble_name', bleName);
    }
    notifyListeners();
  }

  void setRadioFw(String? fw) {
    radioFw = fw;
    notifyListeners();
  }

  void setBleChunk(int n) {
    bleChunk = n;
    db.setSetting('ble_chunk', '$n');
    notifyListeners();
  }

  /// Anzeigename des Anschlusses
  String get portLabel => port == null ? '–' : (isBle ? 'Bluetooth ${bleName ?? port!.substring(4)}' : port!);

  void setCodeplug(Codeplug cp, {String? name, int? id}) {
    codeplug = cp;
    projectId = id;
    if (name != null) projectName = name;
    dirty = id == null;
    notifyListeners();
  }

  void changed() {
    dirty = true;
    notifyListeners();
  }

  void setBusy(bool b) {
    busy = b;
    notifyListeners();
  }

  void log(String text) {
    db.addLog(text);
    notifyListeners();
  }

  void saveProject({String? name}) {
    final cp = codeplug;
    if (cp == null) return;
    cp.encode();
    projectName = name ?? projectName;
    projectId = db.saveProject(projectName, cp.toBlob(), id: projectId);
    dirty = false;
    log('Projekt „$projectName“ gespeichert');
  }

  void loadProject(Project p) {
    final img = db.projectImage(p.id);
    if (img == null) return;
    setCodeplug(Codeplug.fromBlob(img), name: p.name, id: p.id);
    log('Projekt „${p.name}“ geladen');
  }
}
