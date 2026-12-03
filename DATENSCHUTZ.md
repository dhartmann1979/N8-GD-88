<!-- SPDX-License-Identifier: MIT -->
# Datenschutzerklärung

## Firmware

Die N8-GD-88-Firmware läuft nur auf deinem Funkgerät. Sie sendet keine Daten an Server. Was über Funk geht (Sprache,
DMR-ID, Rufzeichen, Position, Nachrichten), bestimmst du mit deinem Codeplug und deinen Einstellungen.

## N8-GD-88 CPS

- Der CPS arbeitet lokal. Codeplugs, Einstellungen und das Protokoll liegen in einer verschlüsselten Datenbank auf
  deinem Rechner und werden nicht übertragen.
- Nur wenn du „Neueste von GitHub“ wählst, ruft der CPS die Release-Liste und die Firmware-Dateien bei GitHub ab
  (api.github.com, github.com und deren Download-Server). Dabei sieht GitHub deine IP-Adresse und die angefragten
  Dateien; es gilt die [Datenschutzerklärung von GitHub](https://docs.github.com/de/site-policy/privacy-policies/github-general-privacy-statement).
- Beim Bauen lädt die Entwicklungsumgebung die SQLite-Bibliothek von GitHub; die fertige App lädt nichts nach.
- Keine Telemetrie, keine Konten, keine Werbung, keine Cookies.

## Dieses Repository

Das Repository liegt bei GitHub; beim Aufruf gelten die Bedingungen und die Datenschutzerklärung von GitHub.

Verantwortlich: Dennis Prohl, info(at)auf-der-nachtschicht.de
