# SAEM Retro FPS Arcade

Repo: https://github.com/mikaelkandreasen/retro-fps-arcade

Selvhostet retro-FPS-platform: spil klassiske PC-spil i Chrome/Edge på LAN. To samtidige sessioner (Steam Headless, macvlan), dedikerede spilservere og en menustyret portal i SAEM-design. Klar til **Dockhand**.

**Version:** se `VERSION` · **Start her:** `docs/02-dockhand-runbook.md`

| Mappe | Indhold |
|---|---|
| `docs/` | `00-review` (senior review), `01-kravspec-v1.1`, `02-dockhand-runbook`, `03-design`, `04-sikkerhedsreview`, `05-spilfiler`, `06-ressourceforbrug` (portalen viser dem under Dokumenter) |
| `stacks/` | Dockhand-stacks: `hostprep` (engangs), `players`, `gameservers`, `portal`, valgfri `files` |
| `samba/` | Image til den valgfri Samba-deling (profilen `files` i stakken `retro-arcade`) |
| `hostprep/` | Image til engangsstacken, der forbereder værten uden SSH (mapper, moduler, sysctl, rapport, valgfri shim) |
| `portal/` | Portal (Python, kun standardbibliotek + `markdown`), SAEM-design, `config/catalog.json` |
| `gameservers/` | `quake3` (ioquake3) og `openarena` dedikerede servere (spilfiler mountes, bages aldrig ind) |
| `host/` | Reserve til manuel brug: `phase0-check.sh`, `bootstrap.sh`, macvlan-shim |
| `scripts/` | `arcade-launcher.sh` (kører i spiller-containeren), backup |
| `launchers/` | Godkendte launch-scripts pr. spil |

## Hurtigt overblik
1. GitHub Desktop: push repoet. 2. Dockhand: stack `retro-hostprep` (engangs, læs loggen). 3. Stacks `players` → `gameservers` → `portal`. Variabler: `.env.example`. Ingen SSH.
4. Portal: `http://<host>:8484` (to koder: spiller og administrator).

## Lokal test af portalen (uden Docker)
```bash
export WEB_DIR=$PWD/portal/web DOCS_DIR=$PWD/docs CATALOG_PATH=$PWD/portal/config/catalog.json \
  RUN_DIR=/tmp/arcade-run VERSION_FILE=$PWD/VERSION LISTEN_PORT=8484 \
  PORTAL_ADMIN_PASSWORD='choose-a-long-admin-pass' PORTAL_PLAYER_PASSWORD='choose-a-long-player-pass' \
  SESSION_SECRET="$(openssl rand -hex 32)"
python3 portal/app/server.py
```

## Regler
- Spilfiler, ISO og hemmeligheder kommer **aldrig** i Git. `.env` er ignoreret.
- Ingen Docker socket i portal. Start/stop sker via godkendte launchers.
- Kode og kommentarer er på engelsk; dokumenter og UI-standard er dansk.
