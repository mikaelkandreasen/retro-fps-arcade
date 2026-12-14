# Kravspecifikation v1.1: Retro FPS Arcade

**Version:** 1.1.0 (erstatter v1.0 af 14. december 2026) · **Driftsmodel:** Docker via Dockhand, browser-gaming på LAN
**Ændringer siden v1.0:** se afsnit 14 og `00-review.md`. Krav har ID'er (`REQ-…`) og kan spores til accepttest (AT-xx).

## 1. Formål og afgrænsning

- **REQ-GEN-01** Selvhostet retro-FPS-platform: spil klassiske PC-spil i en almindelig browser (Chrome/Edge) uden klientinstallation.
- **REQ-GEN-02** To samtidige spillere, hver med egen streaming-session, eget input og egne savegames, og mulighed for at spille sammen i samme multiplayer-spil.
- **REQ-GEN-03** Modulært: nye spil tilføjes via kataloget uden ændring af infrastrukturen.
- **REQ-GEN-04** Headless drift, automatisk opstart, persistent lagring.
- **Uden for scope:** offentlig tjeneste, internet-eksponering, distribution af ophavsretligt beskyttede spilfiler, klient-software, krav om Steam-konto til alle spil.

## 2. Hardware og ressourcer

| Punkt | Krav |
|---|---|
| Computer | ASUS NUC14, Intel Core Ultra 5, integreret Intel GPU, SSD, kablet Gigabit (**REQ-HW-01**) |
| RAM | Startpunkt: det der er installeret. Anbefaling for to Steam Headless-sessioner: 24 GB, komfortabelt 32 GB (**REQ-HW-02**) |
| Delt host | Hvis maskinen også kører andre tjenester, skal spiller-containerne have `mem_limit` og `cpus` (**REQ-HW-03**) |
| BIOS | "Power on after AC loss" aktiveret; ingen skærm-/tastaturkrav ved boot (**REQ-HW-04**) |

Swap beskytter mod OOM, men erstatter ikke fysisk RAM.

## 3. Arkitektur

### 3.1 Host
Ubuntu Server (LTS), Docker Engine fra Dockers officielle apt-repo (ikke Snap), Compose-plugin, cgroups v2, Intel GPU-drivere, kernemodulerne `uinput` og `uhid`, `fs.inotify.max_user_instances ≥ 1024` (**REQ-ARC-01**). Ingen fuld desktop på hosten. Alt applikationsdrift sker i Dockhand.

### 3.2 Stacks (**REQ-ARC-02**)

| Stack | Services | Formål | Rettigheder |
|---|---|---|---|
| `retro-arcade` (spillere) | `retro-player-1`, `retro-player-2` | Gaming-sessioner (Steam Headless v2) | Udvidede (se §9), kun her |
| `retro-arcade` (servere) | `retro-q3-server` (flere senere) | Dedikerede multiplayer-servere | Ingen ekstra |
| `retro-arcade` (portal) | `retro-portal`, `retro-backup` | Portal, backup | Ingen devices, ingen Docker socket |

Stakkene må ikke have unødvendige afhængigheder. Spilservere og portal kan genstartes uden at afbryde spillerne. `retro-monitoring` udgår: overvågning sker med eksisterende værktøjer og portalens statussider.

### 3.3 Streaming (**REQ-STR-01**)
Steam Headless UI (SHUI) via WebRTC, Sunshine i containeren. Krav: billede, lyd, tastatur, mus (relativ musebevægelse til FPS), individuel input-isolation, individuel session. Mål: 1280×720 ved 60 FPS pr. spiller. Intel hardware-encoding (VAAPI) bruges, når driver og GPU understøtter det.

### 3.4 Netværk (**REQ-NET-01…04**)
- **REQ-NET-01** Macvlan på kablet NIC; hver container får egen reserveret LAN-IP uden for DHCP-puljen. Eksempel: host `.235`, player 1 `.240`, player 2 `.241`, **spilserver `.242`**, OpenArena-server `.244` (shim `.243`).
- **REQ-NET-02** Spilservere ligger på **samme macvlan** som spillerne. En server på hostens IP er uopnåelig for macvlan-containere.
- **REQ-NET-03** Hvis host eller bridge-containere skal nå spillerne (statusprobe, overvågning), installeres host-shim (`arcade-shim`, `.243`).
- **REQ-NET-04** Ingen port forwarding, ingen eksponering mod internettet. Administration kun fra betroede enheder. Firewall-regler dokumenteres.

Forudsætninger: kablet Ethernet, Docker rootful, switch og router tillader flere MAC-adresser på porten, faste MAC-adresser på containerne.

## 4. Spilbibliotek

**REQ-LIB-01** Alle spil står i `catalog.json` med: id, titel, kategori, genre, engine, installationsmetode, krav til originale filer, launcher, multiplayer-status, config-mappe, save-mappe, teststatus, fase. Kataloget valideres ved indlæsning og i Admin.

| Fase | Spil | Teknologi |
|---|---|---|
| MVP | Quake III Arena | ioquake3 |
| 1 | Quake II · Unreal Tournament 1999 · Counter-Strike 1.5 · Return to Castle Wolfenstein | Yamagi Quake II · OldUnreal · GoldSrc/Wine · ioRTCW |
| 1 (kompatibilitet) | Contract J.A.C.K. · Rune: Viking Warlord | Wine / Proton |
| 2 | UT2004 · Half-Life · Medal of Honor: AA · Call of Duty 2 · Serious Sam · Enemy Territory | Afklares / ET: Legacy |

- **REQ-LIB-02** Spilfiler er lovlige, brugeranskaffede kopier eller officielle distributioner. De ligger aldrig i Git-repoet eller i et image (**REQ-LIB-03**).
- **REQ-LIB-04** Originale filer opbevares adskilt fra engine-filer; en engine kan geninstalleres uden datatab.
- **REQ-LIB-05** Multiplayer: to spillere, LAN, private spil, automatisk serverstart, valg af bane, genstart af runde. Counter-Strike 1.5 testes med LAN/direct IP; WON-infrastruktur forudsættes ikke.
- **REQ-LIB-06** Et spil kan først startes fra portalen, når `launcher` er sat, og `test_status` ikke er `planned`.

## 5. Lagring (**REQ-STO-01…04**)

```
/opt/retro-arcade/   config/{catalog.json, gameservers/…}  scripts/  backups/
/srv/retro-arcade/   games/<spil>/   engines/   iso/   installers/   launchers/   logs/
                     players/player-N/{home,state,journal}
                     saves/player-N/<spil>/
                     run/player-N/inbox/
```
- Intet vigtigt i containerens writable layer. Savegames og konfiguration overlever image-opdateringer.
- **Saves er pr. spiller** (ikke pr. spil).
- ISO-filer adskilles fra installerede spil. Bibliotek kan udvides uden ændring af Docker-arkitekturen.

## 6. Portal (**REQ-PORT-01…08**)

- **REQ-PORT-01** Menustyret webportal i SAEM-design: Spil, Sessioner, Servere (alle roller), Dokumenter og Admin (kun administrator).
- **REQ-PORT-02** Spil: oversigt, søgning, kategorier, favoritter, beskrivelser, status, start/stop. Sessioner: spiller 1 og 2 med direkte link til streamen. Servere: status, bane, spillere, joinadresse.
- **REQ-PORT-03** To roller med hver sin adgangskode: *Spiller* (se, starte, favoritter) og *Administrator* (også dokumenter, katalog, systemstatus).
- **REQ-PORT-04** Nye spil tilføjes ved at redigere `catalog.json`; fejl vises i Admin.
- **REQ-PORT-05** Start/stop sker kun via inbox-markører og godkendte launcher-scripts. Ingen Docker socket, ingen kommando fra klienten.
- **REQ-PORT-06** Brugerfladen er touch-venlig (mål ≥ 48 px), tastaturbetjent, dansk og engelsk, og følger SAEMs brandguide (se `03-design.md`).
- **REQ-PORT-07** Portalen nægter at starte med svage eller manglende hemmeligheder.
- **REQ-PORT-08** `/healthz` til Dockhand og overvågning.

## 7. Drift med Dockhand

- **REQ-OPS-01** Tre stacks, absolutte værtstier, miljøvariabler i Dockhand, ingen hemmeligheder i Git.
- **REQ-OPS-04** Hele installationen kan gennemføres fra GitHub og Dockhand uden SSH (stack `retro-hostprep`); de manuelle scripts er reserve.
- **REQ-OPS-02** Images bygges af GitHub Actions og lægges i GHCR (som Photobooth); Dockhand henter dem (`pull_policy: always`) og de tagges med `ARCADE_VERSION`. `PULL_POLICY=build` bygger lokalt som nødløsning. Steam Headless pinnes til tag/digest efter første vellykkede test.
- **REQ-OPS-03** Versionsnummer i `VERSION`, i hver leveret zip og i Admin. Ændringer logges i `CHANGELOG.md`.
- **REQ-OPS-04** Automatisk opstart efter genstart: `restart: unless-stopped`, Docker aktiveret ved boot, rækkefølge players → gameservers → portal.
- **REQ-OPS-05** Backup: dagligt, 14 arkiver, **RPO 24 t, RTO 4 t**; omfatter compose/konfiguration, katalog, launchers, savegames og spillerprofiler (uden caches). Original-installationer og ISO sikres separat. Arkiver kopieres uden for maskinen.

## 8. Ydeevne og kvalitet

- **REQ-PERF-01** Pr. spiller 1280×720 @ 60 FPS (forslag til tærskel: ≥ 95 % af sekunderne ≥ 58 FPS i 10 min med begge streams aktive).
- **REQ-PERF-02** Ende-til-ende-latens under 80 ms på LAN (forslag).
- **REQ-PERF-03** Registrér ved to streams: CPU, RAM, swap, GPU, encoder, FPS, netværk, latens.

## 9. Sikkerhed

- **REQ-SEC-01** Ingen offentlig adgang; portal og SHUI beskyttes med login; stærke adgangskoder; ingen standardkonti.
- **REQ-SEC-02** Steam Headless kræver udvidede container-rettigheder (`seccomp=unconfined`, `systempaths=unconfined`, skrivbare cgroups, `SYS_ADMIN`, `SYS_PTRACE`, `NET_ADMIN`, `DAC_READ_SEARCH`, `SYS_NICE`, adgang til `/dev/dri`, `/dev/uinput`, `/dev/uhid`, `/dev/fuse`). De gives **kun** til spiller-containerne. Risikoen er accepteret (D-03).
- **REQ-SEC-03** Portal, spilservere og backup kører med `cap_drop: ALL`, `no-new-privileges`, skrivebeskyttet rod (hvor muligt) og uden Docker socket.
- **REQ-SEC-04** Images fra officielle/verificerede kilder; versioner pinnes; alle mounts dokumenteres; ingen adgang til værtens SSH-nøgler.
- **REQ-SEC-05** Portalens login: signeret HttpOnly-cookie (SameSite=Strict), rate limit (5 fejl/5 min/IP), kontrol af `Origin` og `Content-Type` på ændringer.
- **REQ-SEC-06** Anbefaling: eget VLAN til spiller-containerne.

## 10. Netværksporte (reference)

| Tjeneste | Adresse | Port |
|---|---|---|
| Portal | host | 8484/tcp (`HOST_PORT`) |
| SHUI player 1 / 2 | .240 / .241 | 8483/tcp (https) |
| Sunshine (pr. spiller, Sunshine-standard, verificér i v2) | .240 / .241 | 47984-47990, 48010/tcp · 47998-48000/udp |
| Q3-server | .242 | 27960/udp |
| OpenArena-server | .244 | 27960/udp |

## 11. Faser og gates

Der fortsættes kun, når gaten er opfyldt.

| Fase | Indhold | Gate |
|---|---|---|
| 0 | `host/phase0-check.sh`, ingen ændringer | Rapport gennemgået; D-01 og D-02 afgjort |
| 1 | Docker (apt-repo), Compose, kernel/cgroups | `docker info` ok, cgroup2fs |
| 2 | `host/bootstrap.sh`: moduler, sysctl, mapper | `/dev/uinput`, `/dev/uhid`, `/dev/fuse` findes; VAAPI testet |
| 3 | Mappestruktur og ejerskab | UID/GID verificeret før `chown` |
| 4 | Stak `retro-arcade` med **kun player 1** | **G1:** SHUI åbner, login, billede, lyd, input |
| 5 | Browserstreaming-test | AT-03…AT-06 bestået, reconnect virker |
| 6 | Player 2, macvlan | **G2:** to desktops uden spil, ≥ 2 GB ledig RAM, ingen swap-aktivitet i 15 min |
| 7 | Quake III (profilen `quake3`) | **G3:** to spil samtidig · **G4:** begge i samme server |
| 8 | Resterende spil i rækkefølge | Pr. spil: guide, launcher, config, saves, MP, testresultat |
| 9 | Portal, `LAUNCH_ENABLED`, `PROBE_ENABLED` | AT-14 |
| 10 | Backup, gendannelse, genstartstest | AT-12, AT-13 |

Fejler G2 eller G3: stop, mål, og beslut D-02/ADR-02 (opgradér RAM, flyt til dedikeret maskine eller lettere sessionsmodel).

## 12. Accepttest

| ID | Test | Acceptkriterium | Krav |
|---|---|---|---|
| AT-01 | Headless boot | Server starter uden skærm | REQ-HW-04 |
| AT-02 | Docker | Alle stacks starter automatisk | REQ-OPS-04 |
| AT-03 | Browser | Adgang fra Chrome og Edge | REQ-STR-01 |
| AT-04 | Streaming | 720p/60 måles efter REQ-PERF-01/02 | REQ-PERF-01 |
| AT-05 | Input | Tastatur og mus (relativ mus, pointer lock) virker | REQ-STR-01 |
| AT-06 | Lyd | Lyd til begge klienter | REQ-STR-01 |
| AT-07 | Session 1 | Første spil startes | REQ-GEN-01 |
| AT-08 | Session 2 | Anden spilklient startes | REQ-GEN-02 |
| AT-09 | Multiplayer | To spillere spiller sammen | REQ-LIB-05 |
| AT-10 | Isolering | Input og saves er adskilt | REQ-GEN-02 |
| AT-11 | Persistence | Savegames overlever containerrestart og image-opdatering | REQ-STO-01 |
| AT-12 | Backup | Konfiguration og savegames gendannes på ren maskine inden for RTO | REQ-OPS-05 |
| AT-13 | Recovery | Fuld genstart giver kørende platform uden indgreb | REQ-OPS-04 |
| AT-14 | Udvidelse | Nyt spil tilføjes via kataloget og vises i portalen | REQ-PORT-04 |
| AT-15 | Portalsikkerhed | Forkert kode afvist, rate limit, spiller ser ikke Admin, start af ukendt spil afvises | REQ-SEC-05 |
| AT-16 | Delt host | Andre tjenester påvirkes ikke under to streams | REQ-HW-03 |

## 13. Risici

| Risiko | Konsekvens | Håndtering |
|---|---|---|
| RAM for lille | Ustabil drift | Gates G2/G3, `mem_limit`, opgradering |
| Delt host | Andre tjenester påvirkes | `mem_limit`/`cpus`, AT-16 |
| Intel GPU-driver | Ingen acceleration | VAAPI-test i Fase 2 |
| Macvlan | Netværksfejl, host kan ikke nå containere | IP- og switchkontrol, host-shim |
| Udvidede rettigheder | Større angrebsflade | Isolation, VLAN, D-03 |
| Selvsigneret TLS | Browser-advarsler, begrænsede funktioner | D-04 |
| Gamle spil | Kompatibilitet | Test pr. spil, fasevis |
| CS 1.5 | WON mangler | LAN/direct IP |
| Browserinput | Mus/tastatur | Tidlig test (AT-05) |
| Opdateringer | Datatab, uventede ændringer | Persistente volumes, pinnede tags, `CHANGELOG` |
| To streams | Encoder-flaskehals | Belastningstest (AT-04) |
| Backup på samme disk | Ingen dækning ved diskfejl | Kopi uden for maskinen |

## 14. Definition of Done

1. Maskinen kører uden skærm. 2. Platformen styres via Dockhand-stacks. 3. To brugere åbner hver sin browserstream. 4. Begge spiller samtidigt. 5. Begge deltager i samme multiplayer-spil. 6. 720p/60 er dokumenteret under belastning (AT-04). 7. Biblioteket udvides uden ændring af host-arkitekturen (AT-14). 8. Savegames og konfiguration er persistente (AT-11). 9. Backup og gendannelse er testet (AT-12). 10. Automatisk opstart er verificeret (AT-13). 11. Andre tjenester på hosten er upåvirkede (AT-16).

**Vigtigste forbehold:** Stabil multiplayerdrift har forrang over at fastholde hardwarebegrænsningen. En konfiguration med 8 GB er en test, ikke en produktionskonfiguration.

## 15. Beslutninger og ændringer

Åbne beslutninger D-01…D-05 står i `00-review.md`. Ændringer v1.0 → v1.1: spilserver flyttet til macvlan (A-02); portal-start via launcher (S-01); tre Dockhand-stacks (D-01); målbare gates og AT-kriterier (R-01, N-01); sikkerhedskrav omformuleret til isolation (S-02); saves pr. spiller (G-01); `retro-monitoring` fjernet (O-01); RPO/RTO (O-02); krav-ID'er (Q-01).

## 16. Referencer
Steam Headless (docs og GitHub), Docker Engine (apt-installation), ioquake3, Yamagi Quake II, OldUnreal UT-patches, ioRTCW, Sunshine. Links fra v1.0 §13 gælder uændret.
