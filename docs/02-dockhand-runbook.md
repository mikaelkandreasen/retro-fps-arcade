# Driftsvejledning: fra zip til kørende arcade i Dockhand

Gælder version 1.5.0. Alt sker i GitHub Desktop, Dockhand og browser. **Ingen SSH er nødvendig** (de gamle scripts i `host/` er kun reserve).

## Før du starter

- Fase 0 skal være kørt og læst. Gate: D-01 (dedikeret eller delt host) og D-02 (RAM) er afgjort.
- Hver spiller-container og spilserveren skal have en **reserveret IP uden for DHCP-puljen** (standard: `.240`, `.241`, `.242`; host-shim `.243`). Tjek, at de ikke svarer på ping.
- Netværkskortet til ipvlan skal være kablet. Skift `LAN_PARENT_IFACE`, hvis det ikke er `eno1` (hostprep-rapporten viser værdien; en bridge som `br0` er i orden).

## 1. GitHub (pc, GitHub Desktop)

1. Pak zip'en ud i en tom mappe (den indeholder `.git` med remote til repoet).
2. I GitHub Desktop: *File → Add local repository* og vælg mappen. Står repoet ikke som tilsluttet, så sæt *Repository → Repository settings → Remote* til `https://github.com/mikaelkandreasen/retro-fps-arcade.git`.
3. Tryk **Push origin**. Er repoet på GitHub ikke tomt (fx en automatisk README), så lav i stedet *Fetch* og *Pull* først, eller opret repoet tomt.
Repo: https://github.com/mikaelkandreasen/retro-fps-arcade (Git stack-URL i Dockhand: `https://github.com/mikaelkandreasen/retro-fps-arcade.git`, branch `main`).

4. **Imagene bygges af GitHub Actions** (`.github/workflows/release.yml`, som for Photobooth) og lægges i GHCR som `ghcr.io/mikaelkandreasen/retro-arcade-<navn>` (portal, hostprep, smb, q3server, oaserver). Dockhand henter dem (`pull_policy: always`). Første gang: efter push til `main` skal workflowen under fanen *Actions* på GitHub blive grøn, før du deployer. Pakkerne er private som standard: gør dem offentlige under GitHub → Packages → *Package settings*, eller giv Dockhand en GHCR-login (token med `read:packages`). Hører repoet til en anden GitHub-bruger end `mikaelkandreasen`, så sæt `ARCADE_REGISTRY` i Dockhand. Nødløsning uden registry: sæt `PULL_POLICY=build`, så bygger Dockhand lokalt fra repoet.

## 2. Host-forberedelse i Dockhand (erstatter Fase 0 og bootstrap)

Opret stacken `retro-hostprep` (Git-kilde, sti `stacks/hostprep/compose.yaml`). Variabler: `ARCADE_VERSION`, `PUID`, `PGID`, `PLAYER1_IP`, `PLAYER2_IP`, `GAMESERVER_IP`. Deploy den én gang.

Containeren `retro-hostprep` kører, skriver en rapport og stopper (status "Exited (0)" er korrekt). Åbn dens **log** i Dockhand (rapporten ligger også i `/opt/retro-arcade/hostprep-report.txt`):
- Oprettede mapper under `/srv/retro-arcade` og `/opt/retro-arcade` samt scripts, launchere og et startkatalog (`catalog.json`). Dine egne rettelser overskrives ikke ved gentagne kørsler.
- Kernemodulerne `uinput` og `uhid` (skrives til `modules-load.d`, så de overlever genstart) og inotify-grænser.
- **Værdier til variablerne:** `LAN_PARENT_IFACE`, `LAN_SUBNET`, `LAN_GATEWAY`, `RENDER_GID`, RAM og om `.240-.242` ser ledige ud.
- Linjer med `ADVARSEL` skal læses og løses, før du går videre. Mangler `/dev/uinput`, så er modulet ikke indlæst; kør containeren igen eller indlæs det på værten.

Når rapporten er ren og stakken i trin 4 kører, kan du **slette stacken `retro-hostprep`**: den har brede rettigheder (se sikkerhedsreview A-8) og behøves kun ved første opsætning og efter vært-ændringer.

## 3. Katalog

Første gang skriver `retro-hostprep` `/opt/retro-arcade/config/catalog.json` med IP'erne fra variablerne `PLAYER1_IP`, `PLAYER2_IP` og `GAMESERVER_IP`, så du normalt ikke skal redigere noget. Skal du senere ændre kataloget (nye spil, andre IP'er), så ændr `portal/config/catalog.json` i repoet og pak den nye standard ud ved at slette `/opt/retro-arcade/config/catalog.json` og køre hostprep igen. Hostprep gemmer altid den nyeste standard som `catalog.default.json` ved siden af, og din egen fil overskrives aldrig.

## 4. Stakken `retro-arcade`

Der er kun **to** stakke: `retro-hostprep` (engangs, trin 2) og `retro-arcade` (alt andet). Opret `retro-arcade` som Git-stack med compose-sti `stacks/arcade/compose.yaml` og indsæt variabler fra `.env.example`.

Stakken indeholder spillere, spilservere, portal og backup (og den valgfri Samba). Hvad der kører styres af `COMPOSE_PROFILES` (kommasepareret):

| Profil | Hvad den slår til |
|---|---|
| *(tom)* | spiller 1, OpenArena-server, portal, backup |
| `player2` | spiller 2 (efter Gate G1) |
| `quake3` | Quake III-server (kræver `pak0.pk3`) |
| `files` | Samba-deling til spilfiler (`SMB_PASSWORD`, `SMB_ALLOW`); slå fra igen, når filerne er lagt ind |

Portalen kræver `PORTAL_ADMIN_PASSWORD`, `PORTAL_PLAYER_PASSWORD` og `SESSION_SECRET`. Upload via Admin-siden slås til med `UPLOAD_MODE=rw`. Se `docs/05-spilfiler.md`.

**Hvis du tidligere har deployet de gamle stakke** (`retro-players`, `retro-gameservers`, `retro-portal`, `retro-files`): slet dem i Dockhand først, og slet derefter netværket `retro_lan` (Dockhand → Networks), ellers klager den nye stak over, at netværket allerede findes. Dine data på `/srv` og `/opt` påvirkes ikke.

Generér hemmeligheder: `openssl rand -hex 32` (SESSION_SECRET) og to forskellige adgangskoder på mindst 12 tegn. Portalen afviser at starte med svage værdier.

Et redeploy af stakken kan genstarte spillernes sessioner. Skift derfor ikke indstillinger midt i et spil.

## 5. Første login og Gate G1

1. Åbn `https://192.168.1.240:8483/` fra en anden PC (accepter selvsigneret certifikat, jf. D-04).
2. Gennemfør Steam Headless's førstegangsopsætning. Opret login.
3. Kør AT-03…AT-06: billede, lyd, tastatur, mus (test relativ mus i et spil), genforbindelse efter afbrudt forbindelse.
4. Notér RAM (`free -h`) og encoder-belastning (`intel_gpu_top`) i hvile og under stream.

## 6. Player 2 og Gate G2

Sæt `COMPOSE_PROFILES=player2` i stakken `retro-arcade` og redeploy (hvis Dockhand ikke læser profiler, fjern linjen `profiles: ["player2"]` i compose-filen). Test to desktops uden spil i 15 min: ≥ 2 GB ledig RAM og ingen swap-aktivitet. **Fejler det: stop** (D-02, ADR-02).
Valgfrit (skrevet til macvlan, ikke testet med ipvlan i 1.8.2): statusprobe via host-shim. Sæt `COMPOSE_PROFILES=shim` i stacken `retro-hostprep` (og `SHIM_IP`, `LAN_PARENT_IFACE`) og deploy den igen: containeren `retro-shim` holder et macvlan-interface oppe på værten, så portalen kan se spillernes status. Sæt derefter `PROBE_ENABLED=true` på portal-stacken. (Shimmen forsvinder, når containeren stoppes.)

## 7. Første spil: OpenArena (gratis), derefter Quake III

**OpenArena** (ingen originalfiler; hostprep har hentet og pakket det ud i `engines/openarena`):
1. OpenArena-serveren kører allerede i `retro-arcade`. Tjek dens logfil: serveren starter på `OPENARENA_IP:27960`.
2. Autostart launcheren i hver spillers SHUI-session: kommando `/arcade/bin/arcade-launcher.sh`. *Hvor autostart sættes i Steam Headless v2's SHUI er ikke verificeret; i v1 hed det "Session and Startup". Test, at `/srv/retro-arcade/run/player-1/launcher.log` får linjen "launcher up".*
3. Sæt `test_status` til `installed` for `openarena` i `catalog.json`, og sæt `LAUNCH_ENABLED=true` i stakken (redeploy).
4. Start OpenArena fra portalen på begge spillere og forbind til `OPENARENA_IP:27960` (Gate G3/G4).

**Quake III** (kræver dine egne filer, se `docs/05-spilfiler.md`): læg `pak0.pk3` i `/srv/retro-arcade/games/quake3/baseq3/` og en Linux-klient i `/srv/retro-arcade/engines/ioquake3/`, tilpas `launchers/quake3.sh`, sæt `COMPOSE_PROFILES=quake3` på `retro-arcade` og `test_status` til `installed`.

## 8. Nye spil

1. Tilføj et objekt i `catalog.json` (kopiér et eksisterende). Kontrollér under **Admin**, at kataloget er gyldigt.
2. Læg `launchers/<id>.sh` (ud fra `_template.sh`) i `/srv/retro-arcade/launchers/`, `chmod 755`.
3. Sæt `test_status` til `installed`, når spillet er installeret. Sæt til `tested`, når det er godkendt.

## 9. Backup og gendannelse (Fase 10)

- Container `retro-backup` skriver et arkiv dagligt (standard kl. 03) til `/opt/retro-arcade/backups/`, beholder `BACKUP_KEEP` (14).
- **Kopiér arkiverne væk fra maskinen** (anden maskine eller cloud). Samme SSD er ikke backup.
- Gendannelsesprøve (AT-12): på en ren mappe, `tar -xzf retro-arcade-<tid>.tar.gz`, sammenlign `opt-config/`, `saves/`, `launchers/` med originalerne, og start stakkene med den gendannede konfiguration.

## 10. Opdateringer og tilbagerulning

- Ny version: opdatér `VERSION`, push til `main`, vent på at GitHub Actions er grøn, sæt `ARCADE_VERSION` i Dockhand og redeploy (Dockhand henter de nye images fra GHCR).
- Tilbagerulning: sæt `ARCADE_VERSION` til forrige tag. Data ligger i `/srv` og `/opt`, ikke i containerne.
- Steam Headless: skift først `STEAM_HEADLESS_TAG` efter test på player 1. Pin til en digest, når den virker.

## 11. Fejlfinding

| Symptom | Mulig årsag |
|---|---|
| Spilleren kan ikke nå serveren | Serveren kører på hostens IP i stedet for samme ipvlan-netværk (A-02) |
| Portalens status er "Ukendt" | `PROBE_ENABLED=false` eller host-shim mangler |
| Start-knappen er grå | `launcher` mangler, `test_status` er `planned`, eller `LAUNCH_ENABLED=false` |
| `portal` stopper med CONFIG ERROR | Svag/manglende hemmelighed (se containerlog) |
| Player-container starter ikke | `/dev/uinput`/`uhid` mangler, forkert `RENDER_GID`, eller `writable-cgroups` ikke understøttet af Docker-versionen |
| Intet udgående til hosten fra spiller | Normalt for macvlan/ipvlan: værten kan ikke nå containerne på deres IP. `retro-shim` er skrevet til macvlan og er ikke testet med ipvlan |
| `retro-arcade` fejler med "no such file /dev/uinput" | Kør `retro-hostprep` igen eller indlæs modulerne på værten |
| Upload viser "Upload er slået fra" | `UPLOAD_MODE` er ikke `rw` på `retro-arcade`, eller `PUID`/`PGID` passer ikke til mappernes ejer |
| Samba-containeren stopper med fejl | Se loggen: manglende `SMB_PASSWORD`/`SMB_ALLOW`, eller port 445 er optaget (sæt `SMB_PORT`) |
| Docker opretter en *mappe* i stedet for `arcade-launcher.sh` | `retro-hostprep` er ikke kørt endnu; slet mappen og kør hostprep |
