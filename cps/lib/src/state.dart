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

  AppState(this.db, this.dataDir, this.config) {
    port = db.setting('port');
  }

  void setPort(String? p) {
    port = p;
    if (p != null) db.setSetting('port', p);
    notifyListeners();
  }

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
