# Changelog

## 1.9.0 (2026-12-17)
- **Nyt spil: Fate of the Galaxy 2.0.4** (gratis FreeSpace Open-fanspil, rumkamp). Ny kategori *Rumkamp* i portalen, katalogindslag `fotg`, launcher `fotg.sh` og mapperne `games/fotg/knossos` og `games/fotg/library`.
- Hentes ikke automatisk: ModDB har ingen faste fil-adresser. Se `docs/05-spilfiler.md` for de fem trin (Linux-zippen er kun starteren Knossos; spillet, ca. 3,5 GB, hentes af Knossos).
- Ikke afprøvet: Knossos' programnavn, .NET 6 i Steam Headless-imaget og at spillet kører i sessionen.
- Eksisterende installationer beholder deres eget `catalog.json`. For at få det nye spil med: slet `/opt/retro-arcade/config/catalog.json` på NUC'en og kør `retro-hostprep` igen (se runbooken, afsnittet om kataloget). Rettelser, du selv har lavet i kataloget, går tabt; hostprep gemmer den nye standard som `catalog.default.json` ved siden af.

## 1.8.2 (2026-12-14)
- **Netværk: macvlan er skiftet til ipvlan (L2).** På en NUC, hvor LAN-kortet er en bridge (`br0`), nåede pakker til containerne ikke frem: værten forsøgte selv at ARP'e efter `192.168.1.240` og svarede "host unreachable" til klienterne. Ipvlan deler værtens MAC-adresse og virker oven på en bridge.
- `mac_address`-linjerne og variablerne `PLAYER1_MAC`, `PLAYER2_MAC`, `GAMESERVER_MAC` og `OPENARENA_MAC` er fjernet (ipvlan har ingen egne MAC-adresser).
- Har du deployet 1.8.0/1.8.1: slet stakken `retro-arcade` og netværket `retro_lan` i Dockhand, før du deployer igen (netværkets driver kan ikke ændres på stedet).
- Ikke bekræftet på din NUC. Værten kan som før ikke selv nå containerne på deres IP-adresser (gælder både macvlan og ipvlan).

## 1.8.1 (2026-12-14)
- OpenArena-serveren fandt ikke sine filer. Sandsynlig årsag (ikke bekræftet): udpakningen kan have givet `engines/openarena` rettigheder, så serverens bruger (uid 10001) ikke kunne læse mappen. Hostprep sætter nu hver gang læserettigheder på `engines/` (`chmod -R u=rwX,go=rX`) og efter hver udpakning.
- Serveren skriver nu, hvem den kører som og hvad `/data` indeholder, og venter 60 sekunder før den stopper, i stedet for at genstarte i en hurtig løkke.
- Samba-variablerne `SMB_PASSWORD` og `SMB_ALLOW` er ikke længere påkrævede for at deploye stakken; Samba afviser selv tomme værdier, når profilen `files` er slået til.

## 1.8.0 (2026-12-14)
- **Kun to stakke:** `retro-hostprep` (engangs) og den nye `retro-arcade` (`stacks/arcade/compose.yaml`), som samler spillere, spilservere, portal, backup og den valgfri Samba. Én variabelblok, ingen rækkefølge at huske.
- Profiler (`COMPOSE_PROFILES`): `player2`, `quake3`, `files`. OpenArena-serveren kører nu altid (gratis spil); før krævede den profilen `openarena`.
- De gamle stakke `players`, `gameservers`, `portal` og `files` er fjernet. Har du deployet dem, så slet dem og netværket `retro_lan` i Dockhand før du deployer `retro-arcade`.
- Prisen: et redeploy kan genstarte spillernes sessioner, og en fejl i spillerne kan forhindre portalen i at starte (portalen har dog ingen afhængighed af dem).

## 1.7.3 (2026-12-14)
- Spillercontainerne fik fejlen `runuser: cannot open session: Permission denied` ved start. Rettelser i `stacks/players/compose.yaml`: `apparmor=unconfined` (systemd i container kan ikke køre under Docker's standard-AppArmor-profil), `SYS_RESOURCE` (PAM-grænser) og `/dev/input` som tmpfs med `dev` (som i Steam Headless' egen skabelon; uden `dev` kan virtuelle inputenheder ikke oprettes).
- Årsagen til selve fejlen er ikke bekræftet; rettelserne er min bedste vurdering ud fra forskellen mellem vores opsætning og den officielle skabelon.

## 1.7.2 (2026-12-14)
- Rettet: Urban Terror blev afvist i den første rigtige kørsel, fordi den SHA-256, jeg havde fra en tredjepartskilde, ikke passede, mens MD5 passede. SHA-256 er nu den værdi, der blev målt ved den hentning. Kontrollen er derfor MD5 fra SlackBuilds plus den målte SHA-256; ingen af dem er fra udgiveren.
- Hostprep-stakken sender nu også `*_URLS`, `*_MD5`, `*_SHA256`, `*_SHA512` og `FREEDOOM_SIZE` videre, så en kontrolsum kan rettes i Dockhand uden ny version.

## 1.7.1 (2026-12-14)
- Images bygges nu af **GitHub Actions** og lægges i GHCR, som for Photobooth: `.github/workflows/release.yml` tjekker syntaks/katalog/compose og bygger portal, hostprep, smb, q3server og oaserver ved hvert push til `main`.
- Stakkene henter `ghcr.io/mikaelkandreasen/retro-arcade-<navn>:<version>` (`pull_policy: always`). `ARCADE_REGISTRY` ændrer ejeren, og `PULL_POLICY=build` bygger lokalt som nødløsning.
- Workflowen er ikke kørt endnu: den kører første gang, når du pusher til GitHub.

## 1.7.0 (2026-12-14)
- Tre nye gratis spil i kataloget, hentet og kontrolleret automatisk af retro-hostprep: **Xonotic 0.8.6** (SHA-512), **Urban Terror 4.3.4** (MD5 + SHA-256) og **Freedoom 0.13.0** (filstørrelse). Zip-filerne slettes efter udpakning (`KEEP_ZIPS=1` beholder dem). Hver kan slås fra med `XONOTIC_DOWNLOAD=0` osv.
- Nye launchere: `xonotic.sh`, `urbanterror.sh`, `freedoom.sh`. Freedoom kræver desuden en Doom-motor (GZDoom m.fl.), som ikke hentes automatisk.
- Ingen dedikerede servere til de tre spil endnu; klienterne kører i spillersessionerne.
- Eksisterende installationer beholder deres egen `catalog.json`: kopiér de tre nye spil fra `catalog.default.json`, eller slet din `catalog.json` hvis du ikke har rettet i den.
- Ikke testet mod de rigtige downloads eller på NUC'en; download-logikken er testet med falske zip-filer.

## 1.6.0 (2026-12-14)
- Ny side **Filer** i portalen (kun admin): søg i alle spil og se, hvilke filer der skal bruges, hvilken mappe de skal i, hvor de kommer fra og om de allerede ligger der (tjekkes automatisk, uafhængigt af store/små bogstaver). Filter: alle, mangler filer, komplet.
- Kataloget har fået en `files`-liste pr. spil (`portal/config/catalog.json`).
- Ny `docs/06-ressourceforbrug.md`: estimeret RAM, CPU, GPU, netværk, disk og strøm for 1 og 2 spillere samt målemetode.
- Hostprep opretter mapper til ET Legacy og Serious Sam.

## 1.5.0 (2026-12-14)
- Upload af spilfiler på Admin-siden (`UPLOAD_MODE=rw`): flere filer med statuslinje, mapper, zip-udpakning på serveren, sletning. Stram validering, kun admin, logget.
- Ny valgfri stack `retro-files`: Samba-deling af `games`, `engines`, `installers` (kun LAN, krævet adgangskode).
- Portalen kører som `PUID:PGID` og får spilmapperne monteret (skrivebeskyttet som standard).
- Hostprep giver ejer til spilmapper og motormapper, så upload/Samba kan skrive.
- Sikkerhedsreview A-9 og A-10; `docs/05-spilfiler.md` beskriver de tre veje ind.

## 1.4.0 (2026-12-14)
- OpenArena (gratis, ingen originalfiler): katalogpost, launcher, dedikeret server (`retro-oa-server`, profil `openarena`, egen macvlan-IP `.244`) og automatisk hentning med MD5-kontrol i `retro-hostprep`.
- Quake III-serveren ligger nu bag profilen `quake3` (kræver dine egne filer), så den ikke genstarter i en løkke uden dem.
- Ny `docs/05-spilfiler.md`: hvad der skal findes frem til hvert spil og hvor det skal ligge.

## 1.3.0 (2026-12-14)
Alt kan køre via Dockhand og GitHub; SSH er ikke længere nødvendig.
- Ny stack `retro-hostprep` (`stacks/hostprep`, `hostprep/`): engangs-container, der opretter mapper, seeder scripts/launchere/katalog (bevarer dine rettelser), skriver `modules-load.d`/`sysctl.d` for `uinput`/`uhid`/inotify og skriver en rapport (RAM, NIC, subnet, gateway, `RENDER_GID`, IP'er ledige?).
- Host-shim er nu en valgfri container (`retro-shim`, profil `shim`, kun `NET_ADMIN`).
- Runbook uden SSH-trin; `host/*.sh` bevares som reserve.
- Sikkerhedsreview A-8 (hostprep-rettigheder).

## 1.2.0 (2026-12-14)
Afstemt mod Photobooth v0.24.0 (hele repoet gennemlæst) + sikkerhedsreview.
- Deploy som Photobooth: Dockhand **Git stack**, images bygges fra repoet (`build:` + `pull_policy: build`). GHCR/GitHub Actions og `compose.build.yaml` fjernet; ingen registry-login nødvendig.
- Miljønavne som Photobooth: `HOST_PORT`, `BIND_ADDRESS`, `TZ`, `GIT_SHA`.
- Portal: `/api/version`, versionsfod, status-farver og topbar (3 px guld underkant) som Photobooth.
- Sikkerhedsreview (`docs/04-sikkerhedsreview.md`): 7 arcade-fund og 7 Photobooth-fund med anbefalede rettelser.
- Backup: `umask 077` og `/opt/retro-arcade/backups` med mode 0700 (player-profiler kan indeholde Steam-login-tilstand).
- Design (`docs/03-design.md` §8) og review/runbook opdateret.

## 1.1.0 (2026-12-14)
Første Dockhand-klare version, baseret på senior review af kravspec v1.0.
- Kravspec v1.1 med krav-ID'er, gates, accepttest og beslutningslog (`docs/01-kravspec-v1.1.md`).
- Review med 15 fund, fire blokkere rettet (`docs/00-review.md`).
- Tre Dockhand-stacks: `players`, `gameservers`, `portal` (+ backup).
- Spilserver på macvlan (A-02), launcher med allowlist (S-01).
- Portal med menustyring, SAEM-design (SAEM Hand/Normal, logo, ikoner), DA/EN, to roller, rate limit.
- Host-scripts: Fase 0-tjek, bootstrap, valgfri macvlan-shim. Backup med rotation.
- GitHub Actions bygger images til GHCR.

## 1.0 (2026-12-14)
Kravspecifikation (udgangspunkt, ikke i dette repo).
