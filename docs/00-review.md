# Senior review af kravspecifikation v1.0

**Gælder:** Retro FPS Arcade, kravspec v1.0 (14. december 2026). **Resultat:** kravspec v1.1 og Dockhand-stacks i denne pakke.
**Kort konklusion:** Specifikationen har en sund fasestruktur og de rigtige forbehold om RAM. Men den kan ikke implementeres som skrevet: to krav modsiger hinanden (portal uden Docker socket, men med start/stop), én netværkskonstruktion fejler i praksis (spilserver på hosten kan ikke nås fra macvlan-spillerne), og driftsmodellen (`docker compose up` i `/opt`) passer ikke til Dockhand. Alle fire blokkere er rettet i v1.1.

## Overblik

| ID | Alvor | Emne | Status i v1.1 |
|---|---|---|---|
| A-01 | Blokker | Spec antager dedikeret host, 8 GB og Ubuntu 24.04 | Fase 0 afgør; delt host håndteres med ressourcegrænser |
| A-02 | Blokker | Spilserver på host kan ikke nås fra macvlan-spillere | Spilserver på samme macvlan (egen IP) |
| S-01 | Blokker | Portal skal starte/stoppe spil, men må ikke have Docker socket | Inbox-markører + launcher med allowlist |
| D-01 | Blokker | Drift via `docker compose` i `/opt` passer ikke til Dockhand | Tre Dockhand Git-stacks, absolutte stier, images bygget fra repoet (som Photobooth) |
| R-01 | Høj | 2 × Steam Headless på 8 GB er urealistisk, og der er ingen målbar beslutningsregel | Gates med tal, hukommelsesgrænser, ADR-02 |
| S-02 | Høj | Steam Headless kræver `seccomp=unconfined` m.m., som modsiger §7.2 | Kravet omformuleret, risiko accepteret og isoleret |
| N-01 | Høj | 720p/60 FPS er ikke målbart som formuleret | Målemetode og tærskler (forslag) |
| N-02 | Medium | SHUI bruger selvsigneret TLS (port 8483), kan give browser-advarsler | Beslutning D-04, navngivne adresser og certifikat |
| G-01 | Medium | Savegames pr. spil deles af begge spillere | Saves pr. spiller |
| O-01 | Medium | `retro-monitoring` er ny container, men overvågning findes allerede | Fjernet, genbrug eksisterende værktøjer |
| O-02 | Medium | Backup uden RPO/RTO, og backup på samme disk er ikke backup | RPO/RTO, kopi uden for maskinen |
| O-03 | Medium | UID/GID: image-standard er 99:100, Ubuntu bruger typisk 1000 | `PUID`/`PGID` skal verificeres i Fase 0 |
| O-04 | Medium | BIOS og genstart: strøm-efter-udfald, ordning af start | Tilføjet til Fase 0 og runbook |
| Q-01 | Lav | Ingen krav-ID'er, ingen sporbarhed | `REQ-*` ID'er i v1.1 |
| U-01 | Lav | Ingen UX-krav (touch, sprog, tilgængelighed) | Tilføjet, se designspec |

## Blokkere

### A-01 Forudsætningerne passer måske ikke til maskinen
Spec'en beskriver en dedikeret, headless NUC14 med 8 GB RAM og Ubuntu 24.04, der "alene" håndterer Docker, drivere og backup (§3.1). Hvis det er den NUC, der allerede kører Dockhand og en række andre tjenester (overvågning, dashboards, Ollama m.fl.), er den ikke dedikeret, og RAM og Ubuntu-version må ikke antages. To Steam Headless-sessioner ovenpå en eksisterende stak kan sulte de andre tjenester.
**Rettelse:** Fase 0 udvides med et "delt host"-tjek (kørende containere, lyttende porte, ledig RAM) og en macvlan-forhåndskontrol. Spiller-containerne får `mem_limit` og `cpus`, så en løbsk session ikke tager hele maskinen. Hvis ledig RAM er under gate G2 (se kravspec §11), flyttes arcade-stakken til en dedikeret maskine eller RAM udvides.

### A-02 Spilserver og macvlan-spillere kan ikke tale sammen
Macvlan-containere kan ikke kommunikere med deres egen Docker-host (spec'en nævner det selv i §3.5). Men tabellen placerer "Multiplayer-server" på en "intern Docker/LAN-adresse". En server, der er publiceret på hostens IP (bridge + `ports:`), er derfor **uopnåelig** for begge spillere.
**Rettelse:** Spilserveren får sin egen macvlan-IP (`.242`) i samme netværk som spillerne (`stacks/gameservers/compose.yaml`). Hvis host eller bridge-containere skal kunne nå spillerne (portalens statusprobe, Uptime Kuma), installeres den valgfri host-shim (`host/macvlan-shim.sh`).

### S-01 Portalen skal starte spil uden at kunne starte noget
§7.1 og Fase 9 forbyder Docker socket og generel host-administration, men §6.2 kræver "Start og stop spil". Det kan ikke begge være sandt uden en kontrolkanal.
**Rettelse:** Portalen opretter kun **tomme markørfiler** (`launch__<spil-id>` eller `stop`) i en inbox-mappe pr. spiller. En lille launcher **inde i spiller-containeren** (`scripts/arcade-launcher.sh`) validerer navnet (`[a-z0-9-]+`), og kører kun et godkendt, read-only script `/srv/retro-arcade/launchers/<id>.sh`. Filindhold læses aldrig, og portalen sender aldrig en kommandolinje. Portalen er testet for forkerte spiller-ID'er, ukendte spil, forkerte rettigheder og fremmed `Origin`.
**Resterende risiko:** Portalens volume `run/` er skrivbar for portalen. Det er den eneste skrivning mod hosten.

### D-01 Spec'en er skrevet til `docker compose`, ikke til Dockhand
Fase 4 siger `cd /opt/retro-arcade && docker compose up -d` med én fil. Dockhand administrerer stacks (compose + miljøvariabler) og henter gerne fra Git; relative stier og lokale builds er en fejlkilde, og én stor stak betyder, at en portalændring genstarter spillerne.
**Rettelse:** Tre uafhængige stacks (`players`, `gameservers`, `portal`), kun absolutte værtstier, images bygget direkte fra repoet af Dockhand (Git stack, `pull_policy: build`), al konfiguration som miljøvariabler (`.env.example`). Rækkefølge: `players` (ejer macvlan-netværket) → `gameservers` → `portal`.

## Høj prioritet

### R-01 RAM, og hvornår stopper vi?
Spec'en citerer selv 24 GB som anbefalet minimum til to gaming-containere og 32 GB som komfortabelt. 8 GB er derfor en testkonfiguration og ikke et mål (spec'en siger det i §12), men der mangler en **beslutningsregel**. Uden den ender projektet i "det virker næsten".
**Rettelse:** Gates med tal (kravspec §11): G1 én session stabil, G2 to desktops uden spil med mindst 2 GB ledig RAM og ingen swap-aktivitet i 15 min, G3 to spil, G4 multiplayer. Fejler G2 eller G3 → stop, mål, opgradér eller flyt. `PLAYER_MEM_LIMIT` er sat til 5 GB som startpunkt og skal justeres efter måling.
**ADR-02 (åben):** Retro-titlerne (Quake III, Quake II, UT99, RTCW) er native Linux-motorer. Steam Headless's fulde KDE-desktop og Steam er tungt til dem. En lettere sessionsmodel (letvægts-compositor + WebRTC-streaming) kunne give mere plads til to spillere på samme hardware. Beslut efter Gate G2, ikke før.

### S-02 Sikkerhedskrav der ikke kan opfyldes bogstaveligt
§7.2 siger "begræns capabilities". Steam Headless v2's officielle skabelon kræver `seccomp=unconfined`, `systempaths=unconfined`, skrivbare cgroups og `SYS_ADMIN`, `SYS_PTRACE`, `NET_ADMIN`, `DAC_READ_SEARCH`, `SYS_NICE`. Det er stort set privilegeret.
**Rettelse:** Kravet omformuleres til *isolation*: disse indstillinger gives kun til de to spiller-containere, aldrig til portal, backup eller spilserver. Ingen Docker socket, ingen SSH-nøgler og ingen host-mounts ud over de dokumenterede. Netværksisolering på LAN (eget VLAN anbefales, hvis dit netværk understøtter det). Risikoen er accepteret i beslutningsloggen (D-03).

### N-01 "720p/60 FPS" kan ikke afgøres
AT-04 siger "720p / 60 FPS måles" uden metode, tærskel eller belastning.
**Rettelse (forslag, skal godkendes):** mål i 10 min pr. spiller med begge streams aktive, med encoder-belastning registreret (`intel_gpu_top`) og browserens WebRTC-statistik. Acceptér: mindst 95 % af sekunderne med ≥ 58 FPS, 1280×720, ingen frame-drops i lyd, ende-til-ende-latens (input til billede) under 80 ms på LAN. Tallene er forslag og kan justeres.

## Medium og lav

- **N-02 TLS:** SHUI svarer på `https://<ip>:8483/` med selvsigneret certifikat. Browsere kræver sikker kontekst til bl.a. pointer lock og lyd, og advarslen skal accepteres på hver klient. Beslutning D-04: giv spillerne navne (fx `player1.arcade.lan`) og et betroet certifikat, eller accepter advarslen bevidst.
- **G-01 Saves:** `saves/<spil>` deles af begge spillere og giver konflikter (samme profil, samme konfiguration). Nu: `saves/player-1/<spil>` og `saves/player-2/<spil>`.
- **O-01 Overvågning:** `retro-monitoring` som ny container er overflødig, hvis host allerede har overvågning. Portalens `/healthz`, statusprobe og eksisterende værktøjer dækker behovet. Fjernet fra containeroversigten.
- **O-02 Backup:** Mangler RPO/RTO og kopi uden for maskinen. Nu: RPO 24 timer, RTO 4 timer, 14 daglige arkiver, og en dokumenteret gendannelsesprøve (AT-12). Backup på samme SSD dækker ikke diskfejl: kopiér arkiverne til en anden maskine eller cloud.
- **O-03 UID/GID:** Billedets standard er 99:100. På Ubuntu er brugeren typisk 1000:1000. `bootstrap.sh` ejer kun de mapper, den selv opretter, og ingen rekursive `chown`.
- **O-04 Genstart:** BIOS skal sættes til "Power on after AC loss". Rækkefølge efter genstart: Docker → `players` (netværk) → `gameservers` → `portal`. `restart: unless-stopped` på alle services.
- **Q-01 Sporbarhed:** v1.1 har `REQ-*` ID'er, så accepttest og krav kan kobles.
- **U-01 UX:** Tilføjet: touch-bar menu, DA/EN, tastaturnavigation, kontrast efter SAEM-paletten (se `03-design.md`).

## Det er verificeret, og det er ikke

**Verificeret:** Steam Headless v2's parametre (image `josh5/steam-headless:2`, SHUI på 8483, devices, capabilities, shm 2 GB, macvlan-krav for flere containere) fra den officielle Unraid-skabelon; at `ioquake3-server` findes som Debian-pakke; at compose-filerne validerer (`docker compose config`); portalens login, roller, rate limit, path traversal, Q3-statusprobe; launcherens allowlist og backup-rotation (kørt lokalt).
**Ikke verificeret (kræver din NUC):** at containerne starter og streamer; Steam Headless's officielle dokumentation (blokerer automatisk hentning, så 24 GB-anbefalingen og macvlan-siden er taget fra spec'en); hvordan launcheren bedst autostartes i SHUI-sessionen i v2 (runbook trin 7); at `writable-cgroups=true` accepteres af din Docker-version; Dockhands præcise menuer; Q3-serverens image (bygges første gang af Dockhand).

## Åbne beslutninger

| ID | Beslutning | Forslag |
|---|---|---|
| D-01 | Dedikeret maskine eller delt host? | Afgør efter Fase 0 og Gate G2 |
| D-02 | RAM-opgradering? | Hvis G2 fejler: 32 GB (2 × 16 GB) |
| D-03 | Accept af udvidede container-rettigheder til spillerne | Ja, isoleret i egen stak |
| D-04 | Navne og certifikat til SHUI og portal | Interne DNS-navne og betroet certifikat |
| D-05 | Portalens standardsprog | Dansk (skifter til engelsk i menuen); én konstant i `app.js` |
| D-06 | Sprogfiler som i Photobooth (`/i18n/en.json`, `da.json`) i stedet for indlejret ordbog | Ja, ved næste større ændring |
| D-07 | Jottacloud/rclone-backup som Photobooth til saves og profiler | Valgfrit; lokal rotation dækker første version |
| D-09 | Må en engangs-container have `privileged` til at forberede værten (i stedet for SSH)? | Ja, slettes efter brug (A-8) |
| D-08 | Sikkerhedsfund A-1…A-7 og B-1…B-6 | Se `04-sikkerhedsreview.md`; B-1/B-2 først |
