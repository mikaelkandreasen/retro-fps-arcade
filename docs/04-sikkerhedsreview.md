# Sikkerhedsreview (opdateret v1.5.0)

Omfang: (A) Retro FPS Arcade-pakken (portal, launcher, stacks, host-scripts) og (B) Photobooth v0.24.0, læst fra GitHub-repoet (`src/*.js`, `compose.yaml`, `Dockerfile`, `public/assets/common.js`, `public/pages/*`, `i18n`, dele af `test/security.test.js`). Alvorlighed: **Høj** (udnytbar uden særlig adgang, stor skade), **Mellem**, **Lav**, **Info**. "Verificeret" = læst i koden eller kørt lokalt; "Ikke verificeret" = kræver din NUC/produktion.

## Sammenfatning

| # | Fund | Område | Alvor | Status |
|---|---|---|---|---|
| A-1 | Steam Headless kræver `seccomp=unconfined`, `systempaths=unconfined`, SYS_ADMIN m.fl. | Arcade | Mellem | Accepteret + afgrænset (ingen Docker-socket, eget VLAN anbefalet) |
| A-2 | Portal over HTTP på LAN: adgangskoder og cookie i klartekst | Arcade | Mellem | Afbødet (LAN-only, `COOKIE_SECURE`, valgfri reverse proxy) |
| A-3 | Launcher-mekanisme kan starte programmer | Arcade | Mellem | Afbødet (inbox-markørfiler, allowlist `launchers/<id>.sh`, id-regex, ingen shell-interpolation) |
| A-4 | Delte adgangskoder (spiller/admin), ingen 2FA | Arcade | Lav | Accepteret; 2FA kan hentes fra Photobooth senere |
| A-5 | Spilservere (Q3 UDP) uden autentificering, rcon | Arcade | Lav | `rconpassword` fra miljø, tom = rcon slået fra |
| A-6 | Supply chain: pip `markdown==3.11`, baseimages | Arcade | Lav | Version pinnet; anbefaling om digest-pinning |
| A-7 | Backup indeholder saves/config og player-profiler (Steam-login-tilstand) | Arcade | Info | Afbødet (0700, umask 077) |
| A-9 | Samba-deling med skriveadgang til spilfiler (LAN) | Arcade | Mellem | Valgfri stack; stop efter brug |
| A-10 | Upload på Admin-siden skriver til spilmapper | Arcade | Mellem | Slået fra som standard; kun admin; sti- og symlink-tjek |
| A-8 | `retro-hostprep` kører `privileged` med skriveadgang til `/etc/modules-load.d`, `/etc/sysctl.d`, `/srv`, `/opt` | Arcade | Mellem | Engangs-stack: slet efter brug |
| B-1 | `clientIp` stoler på `CF-Connecting-IP`/`X-Forwarded-For` når peer er privat; standard-bind er `0.0.0.0` | Photobooth | **Mellem** | Rettelse anbefalet |
| B-2 | Svage standardværdier: `RCLONE_RC_PASS=change-me-backup`, ingen styrkekrav til `ADMIN_PASSWORD`, `rclone/rclone:latest` | Photobooth | Mellem | Rettelse anbefalet (appen advarer allerede om rclone-koden på health-siden) |
| B-3 | Offentlige upload-endpoints uden samlet kvote pr. event | Photobooth | Mellem | Rettelse anbefalet |
| B-4 | `Secure`-flag på cookie afhænger af `X-Forwarded-Proto`/`CF-Visitor` | Photobooth | Lav | Rettelse anbefalet (`COOKIE_SECURE=1` når `PUBLIC_URL` er https) |
| B-5 | `sameOrigin` tillader manglende `Origin` og stoler på `X-Forwarded-Host` | Photobooth | Lav | Afbødet af `SameSite=Lax` + JSON-krav; ret ved lejlighed |
| B-6 | Pairing-kode er 6 tegn (31-tegns alfabet, ca. 30 bit); beskyttet af IP-limiter (som i B-1 kan omgås fra LAN) | Photobooth | Lav | Afhænger af B-1 |
| B-7 | `Content-Security-Policy` har `style-src 'unsafe-inline'`; album-siden bruger inline script (egen stram CSP) | Photobooth | Lav | Accepteret |
| B-8 | Positive fund (se nederst) | Photobooth | Info | |

## A. Arcade-pakken

### A-1 Privilegeret Steam Headless-container (Mellem)
Evidens: `stacks/players/compose.yaml` (kræves af `josh5/steam-headless:2`). Containeren får `seccomp=unconfined`, `systempaths=unconfined`, `writable-cgroups`, `SYS_ADMIN`, `SYS_PTRACE`, `NET_ADMIN`, `DAC_READ_SEARCH`, `SYS_NICE` og enhederne `/dev/dri`, `/dev/fuse`, `/dev/uinput`, `/dev/uhid`. Et kompromitteret spil eller en ondsindet mod kan derfor bryde ud af containeren med langt større sandsynlighed end fra en almindelig container.
Afbødning i pakken: **ingen** Docker-socket i nogen stack; player-containerne er adskilt fra portal og spilserver (egne stacks); macvlan giver egne IP'er, så de kan lægges på et separat VLAN uden adgang til hjemmenetværkets servere; kun nødvendige mapper er monteret (`/srv/retro-arcade/...`), ikke hele hjemmemappen eller dine Photobooth/Dockhand-data.
Anbefaling: læg player-IP'erne i et gæste-/IoT-VLAN med kun udgående internet (Steam) og adgang til spilserveren og portalen; test ikke upålidelige mods på samme NUC som produktionstjenester (Photobooth m.fl.). Ikke verificeret: præcis hvilke rettigheder tag `2` kræver ved dit kernel/Docker; fjern en rettighed ad gangen i test.

### A-2 Klartekst-HTTP på LAN (Mellem)
Portalen lytter på HTTP (`HOST_PORT`, standard 8484). Adgangskode og session-cookie kan aflyttes af en anden enhed på samme LAN (ARP-spoofing o.l.). Cookie er `HttpOnly`, `SameSite=Strict`; `Secure` sættes med `COOKIE_SECURE=true` (kun når du går via HTTPS, ellers virker login ikke).
Anbefaling: behold portalen LAN-only (**aldrig** port-forward); ønsker du HTTPS, så sæt den bag samme reverse proxy/tunnel-mønster som Photobooth (Cloudflare Tunnel, evt. Cloudflare Access) og sæt `COOKIE_SECURE=true`. Bind kun til LAN-interfacet med `BIND_ADDRESS=<NUC-LAN-IP>`.

### A-3 Launcher (Mellem, afbødet)
Portalens `/api/launch` skriver kun en tom markørfil `launch__<id>` i en indbakke (`RUN_DIR`); portalen har intet Docker-adgang og kører med `read_only`, `cap_drop: [ALL]`, `no-new-privileges`. En separat launcher i player-containeren læser indbakken og kører **kun** `/srv/retro-arcade/launchers/<id>.sh` for id'er, der matcher `^[a-z0-9][a-z0-9-]{0,40}$` og findes i kataloget. Ingen id eller input fra klienten indgår i en shell-streng. Verificeret lokalt: ugyldigt/ukendt id afvist, planlagt spil afvist (400), stop dræber proces-gruppen, path traversal 404.
Rest-risiko: den, der kan skrive til `/srv/retro-arcade/launchers/`, kan få kodekørsel i player-containeren. Mappen er `0755` (ejet af root); giv ikke skriveadgang til andre. Indbakken er `1777`, så enhver lokal proces på NUC'en kan lægge en markør; den kan dog kun udløse allerede godkendte launchere.

### A-4 Autentificering (Lav)
To roller (spiller/admin) med delte koder; HMAC-signeret `HttpOnly`-cookie, 5 forkerte forsøg pr. 5 min pr. TCP-adresse (ikke header-baseret, så ikke omgåelig med `X-Forwarded-For`), sammenligning med `hmac.compare_digest`, `Origin`- og `Content-Type`-kontrol på POST, fail-fast hvis koder/hemmelighed mangler. Verificeret med curl-tests (401, 403 rolle, 429, manipuleret cookie 401). Mangler: pr.-bruger-konti, TOTP. Hvis ønsket kan Photobooths `totp.js` (RFC 6238 uden afhængigheder) porteres.

### A-5 Spilservere (Lav)
Quake 3-serveren er UDP uden login by design. `server.cfg` har `rconPassword` tom, dvs. rcon er slået fra (sæt en kode kun via en privat override, hvis du får brug for den). Containeren er `read_only`, `cap_drop: ALL`, kører som bruger 10001 (ikke root) og har egen macvlan-IP. Sæt IKKE router-portforward for 27960/udp.

### A-6 Supply chain (Lav)
Portalen har én Python-afhængighed (`markdown==3.11`, kun til dokumentvisning); resten er standardbibliotek. Photobooth har til sammenligning nul afhængigheder. Anbefaling: pin baseimages med digest efter første vellykkede build (`python:3.13-alpine@sha256:...`, `debian:trixie-slim@sha256:...`, `alpine:3.22@sha256:...`, `josh5/steam-headless:2@sha256:...`) og slå Dependabot til på repoet (GitHub → Settings → Code security).

### A-7 Backup og hemmeligheder (Info)
`backup.sh` tar'er config, saves, launchere og player-profiler (`players/*/home`, ikke `.env`; Steam-bibliotek, caches og compatdata udelades). **Player-profilerne kan indeholde Steam-login-tilstand**, så backupfilerne er følsomme: `bootstrap.sh` sætter nu `/opt/retro-arcade/backups` til 0700 og `backup.sh` bruger `umask 077`; kopiér dem ikke til delte mapper uden kryptering. Adgangskoder og `SESSION_SECRET` ligger i Dockhands stack-miljø, ikke i Git (`.gitignore` dækker `.env`). Verificeret: rotation og cache-udelukkelse testet.

### A-8 retro-hostprep (Mellem, bevidst valgt)
Evidens: `stacks/hostprep/compose.yaml`. For at erstatte SSH-trinene kræver containeren `privileged: true`, `network_mode: host` og skriveadgang til værtens `/etc/modules-load.d` og `/etc/sysctl.d`. Den kan i princippet ændre værtens kernekonfiguration og alt under `/srv/retro-arcade` og `/opt/retro-arcade`. Koden er den, der ligger i repoet (`hostprep/hostprep.sh`), og den kører én gang og stopper.
Afbødning: `restart: "no"`, ingen Docker-socket, ingen eksterne kald, alle stier fast; **slet stacken efter brug**. Hvis du ikke vil give en container disse rettigheder, så kør to kommandoer manuelt i stedet (`modprobe uinput uhid` og skriv `modules-load.d`), og opret mapperne via Docker/Dockhand.
Hostprep henter desuden `openarena-0.8.8.zip` fra SourceForge/TuxFamily (kan slås fra med `OPENARENA_DOWNLOAD=0`) og pakker det kun ud, hvis MD5 matcher den forventede værdi (hentet fra en tredjeparts pakkeopskrift, ikke signeret af projektet). MD5 beskytter mod beskadigede filer, ikke mod en målrettet angriber; programfilerne kører senere i spillercontainerne og i den skrivebeskyttede server.
`retro-shim` (valgfri) har kun `NET_ADMIN` med host-netværk og `cap_drop: ALL`.

### A-9 Samba (Mellem)
Evidens: `stacks/files/compose.yaml`, `samba/entrypoint.sh`. Port 445 åbnes på værten. Beskyttelse: kun SMB2/3 (SMB1 slået fra), kryptering foretrukket, `hosts allow` begrænset til dit LAN (`SMB_ALLOW`, påkrævet), ingen gæsteadgang, én bruger med adgangskode på mindst 12 tegn, ingen symlinks/wide links, kun `games`, `engines` og `installers` deles. Men: **filer i `engines/` og `games/` kan senere blive kørt i spillercontainerne**, som har udvidede rettigheder (A-1). Den, der kender Samba-koden, kan altså lægge kørbar kode ind. Behandl koden som en admin-adgangskode, og stop stacken, når du er færdig. Cap-listen (CHOWN, DAC_OVERRIDE, FOWNER, SETUID, SETGID, NET_BIND_SERVICE) er ikke testet mod Samba; hvis `smbd` ikke starter, er det første sted at kigge. Ikke verificeret: selve Samba-opsætningen (kunne ikke køres her).

### A-10 Upload på Admin-siden (Mellem)
Evidens: `portal/app/filemgr.py` og `server.py` (`api_upload`, `api_files_post`). Kun rollen admin. `X-Requested-With`-header og Origin-kontrol på upload (cookien er `SameSite=Strict`). Fast liste over tre rødder. Filnavne efter streng regel (ingen `..`, ingen skjulte filer), symlink-flugt afvist, overskrivning kun med afkrydsning. Størrelsesgrænse, krav om ledig diskplads og tidsgrænse pr. læsning. Zip-udpakning uden traversal og uden symlinks, med grænser for antal filer og samlet størrelse. Alle handlinger logges. Portalen kører som din bruger (`PUID:PGID`), og mapperne er kun monteret skrivbare, hvis `UPLOAD_MODE=rw`.
Verificeret lokalt (curl): upload, dubletter, forkert Origin, manglende header, spillerrolle, uden login, sti-traversal, symlink, `launchers` som mål, ond zip, sletning og keep-alive efter afvist upload. Rest-risiko: som A-9 (kørbar kode i `engines/`). Portalen bruger HTTP på LAN (A-2), så filer sendes i klartekst, medmindre du sætter HTTPS foran.

## B. Photobooth v0.24.0

### B-1 Falsk klient-IP omgår rate limits (Mellem)
`src/util.js:clientIp` bruger `CF-Connecting-IP`, ellers første `X-Forwarded-For`, så snart TCP-peeren er en privat adresse. `compose.yaml` publicerer porten som `${BIND_ADDRESS:-0.0.0.0}:${HOST_PORT:-8085}`. En enhed på LAN'et (fx en gæst på hjemme-wifi) kan derfor sende `X-Forwarded-For: <ny tilfældig IP>` for hver forsøg og dermed omgå IP-limiterne på login (5/10 min), 2FA-kode (20/10 min), parringskode, mail m.fl. Admin-adgangskoden er derefter eneste forsvar (og TOTP, hvis slået til).
Rettelse (vælg én): (1) sæt `BIND_ADDRESS=127.0.0.1` i Dockhand hvis Cloudflare Tunnel-containeren kører på samme host og når porten via host-netværk; (2) stol kun på headeren, når peeren er en kendt proxy (`TRUSTED_PROXIES`, fx cloudflared-containerens IP); (3) tilføj en global begrænser (fx 100 mislykkede logins/time uanset IP) og en mislykket-login-notifikation. Læs også `/audit` for gentagne fejl.

### B-2 Svage standardværdier (Mellem)
`RCLONE_RC_PASS` har standard `change-me-backup` (compose og `config.js`). rclone-sidecaren er ikke publiceret på en port, men alle containere på samme Docker-netværk kan nå den, og den kan læse/slette Jottacloud-backuppen. `ADMIN_PASSWORD` accepteres i enhver længde i produktion. `rclone/rclone:latest` er ikke pinnet. Health-siden advarer allerede om svag rclone-kode (`weakPassword`).
Rettelse: gør `RCLONE_RC_PASS` obligatorisk (`${RCLONE_RC_PASS:?...}`) og afvis `ADMIN_PASSWORD` under 12 tegn ved opstart (undtagen i test); pin rclone til en versionstag.

### B-3 Offentlige uploads uden samlet kvote (Mellem)
De hemmelige uploadlinks (`/u/<token>`, 144 bit) giver alle med linket mulighed for at uploade fotos op til `maxOriginalBytes` og videoer (op til ca. 95 MB) med begrænsning kun pr. IP (600/10 min). Med IP-spoofing (B-1) eller blot flere enheder kan disken fyldes; tabes diskplads, påvirkes alle events. Der er sletning efter retention og en diskadvarsel på About-siden, men ingen hård grænse.
Rettelse: tilføj en samlet bytekvote pr. event og en minimumsfri-diskplads-grænse (afvis uploads under fx 2 GB fri); slå uploadlinket fra, når eventet er slut.

### B-4 `Secure`-cookie afhænger af headers (Lav)
`isHttps(req)` læser `X-Forwarded-Proto` / `CF-Visitor`. Hvis headeren mangler i et proxy-led, sættes admin-cookien uden `Secure`. Rettelse: hvis `PUBLIC_URL` starter med `https://`, sæt altid `Secure`.

### B-5 `sameOrigin` (Lav)
Tillader forespørgsler uden `Origin` og accepterer `X-Forwarded-Host` som tilladt vært. Da cookien er `SameSite=Lax` og API'et kræver JSON-body, er CSRF-risikoen lille. Stram: kræv `Origin` på ikke-GET fra browser-sider og tillad kun `Host` + `PUBLIC_URL`.

### B-6 Pairing-kode (Lav)
6 tegn fra 31-tegns alfabet ≈ 887 mio. kombinationer (ca. 30 bit). Begrænset af kode-limiter pr. IP (se B-1). En angriber, der gætter en kode, kan se kamera-preview (`/api/camera/:code/stream` er offentlig) eller tage kameraet over, når ejer-telefonen ikke er forbundet. Rettelse: løses i hovedsagen af B-1; evt. 8 tegn.

### B-7 CSP (Lav)
Global CSP: `default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; frame-ancestors 'none'; base-uri 'none'; form-action 'self'` — god. Event-album-siden (`/api/events/:id/album`) har inline script/style, men egen stram CSP (`default-src 'none'; img-src 'self'`), og al tekst er `escapeHtml`'et.

### B-8 Positive fund (verificeret i koden)
- Ingen npm-afhængigheder (kun `node:`-moduler); container kører som `node`, healthcheck `/healthz`.
- Adgangskode sammenlignes med `timingSafeEqual` (SHA-256); TOTP med replay-beskyttelse, hashede engangs-gendannelseskoder, 5-minutters ticket med 5 forsøg.
- Hemmelige links er 18 tilfældige bytes (144 bit); SQL er parametriseret; filsti-tjek (`photoAbs`, `safeUnlink`) mod path traversal; JPEG-magic-byte-tjek; GPS strippes fra EXIF; SVG-logoer afvises.
- Audit-log uden e-mailadresser, login-historik i 1 år, "log ud overalt" (`devices_revoked_at`), retention/automatisk sletning, privatlivs-søg/slet pr. e-mail, DB-migreringer med `.bak-vN`-kopi, nattesikkerhedskopi + ugentlig DB-backup + restore-test.
- `VACUUM INTO` bruger stier, du ikke kan påvirke (mkdtemp / datamappe).

## Ikke dækket
Jeg har ikke kørt Photobooths testsuite eller scannet dens afhængigheder dynamisk, ikke læst `public/assets/booth.js`/`camera.js` i detaljer, og ikke gennemført penetrationstest. Fundene B-1…B-6 er læst i koden og ikke udnyttet i en kørende instans. Arcade-fundene A-1 og A-2 kan først bekræftes på din NUC.

## Foreslået rækkefølge
1. B-1 (`BIND_ADDRESS=127.0.0.1` eller `TRUSTED_PROXIES`) og B-2 (stærk rclone-kode, `ADMIN_PASSWORD` ≥ 12 tegn).
2. A-1 VLAN for player-IP'erne før første spil.
3. B-3 kvote, B-4 `Secure`, så pinning af images (A-6/B-2).


## Tillæg (v1.7.3): spillercontainere uden AppArmor-profil

`stacks/players/compose.yaml` sætter `apparmor=unconfined` og tilføjer `SYS_RESOURCE`. Det svækker isolationen af spillercontainerne yderligere (de kører allerede med `seccomp=unconfined`, `systempaths=unconfined` og `SYS_ADMIN`, som Steam Headless v2 kræver). Spillercontainerne er derfor ikke en sikkerhedsgrænse mod en ondsindet spilfil: læg kun spil ind, du stoler på. Portal, spilservere og Samba er upåvirket.
