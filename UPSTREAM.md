<!-- SPDX-License-Identifier: MIT -->
<!-- Copyright (c) 2026 Die N8schicht -->
# Herkunft

| | |
|---|---|
| Upstream | [RadioFoundry](https://github.com/RadioFoundry/RadioFoundry), MIT, © 2026 The RadioFoundry Authors |
| Stand | Pull Request #183 „GD-88: bring-up“, Commit `95870482450f18813d45a6ee76b1a524c99e7433` (02.12.2026) |
| Import | erster Commit dieses Repositorys, unverändert (`git show --stat HEAD~N` des Commits „Import: RadioFoundry …“) |

Nach [FORKING.md](FORKING.md) bleiben `LICENSE`, `AUTHORS`, `CONTRIBUTORS` und jede SPDX- und Copyright-Zeile
erhalten. Geänderte und neue Dateien tragen zusätzlich `Copyright (c) 2026 Die N8schicht`. Die Über-Seite des
Funkgeräts behält RadioFoundrys Lizenzzeile; die Betreuer kommen aus `MAINTAINERS.n8`.

## N8-Änderungen

| Bereich | Dateien |
|---|---|
| N8-Theme, Startbild | `core/ui/ui_screens.c` |
| Deutsch | `core/ui/lang/de.po`, `config/features.mk`, `core/config.h` |
| Freifunk-Sperre | `core/radio/freifunk.[ch]`, `core/radio/radio_sm.c`, `core/radio/radio.h`, `core/settings/settings.h`, `core/ui/ui_svc*.c`, `core/ui/ui_menus.c`, `docs/spec/freifunk.md`, `tests/host/freifunkTest.c` |
| Über-Seite | `core/ui/ui_menus.c`, `MAINTAINERS.n8`, `Makefile` |
| CPS | `cps/`, `tools/n8_cps_assets.py`, `packaging/` |
| Icons | `tools/n8_icons.py`, `docs/icons/`, App-Icons in `cps/` |
| CI | `.github/workflows/` (die Workflows von RadioFoundry sind entfernt) |

## Upstream nachziehen

```sh
git remote add radiofoundry https://github.com/RadioFoundry/RadioFoundry.git
git fetch radiofoundry pull/183/head:rf-gd88      # oder main, sobald das GD-88 dort ist
git merge rf-gd88                                  # Konflikte meist in ui_screens.c, ui_menus.c, radio_sm.c
python3 tools/i18n.py --sync                       # neue Texte in de.po übersetzen
make -C tests/host                                 # alles grün?
```

`SETTINGS_RS_FREIFUNK` belegt Bit 6 von `settings_t.rs_flags`. Nutzt RadioFoundry dieses Bit später selbst, muss die
Freifunk-Einstellung umziehen.
