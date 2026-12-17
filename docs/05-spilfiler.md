# Spilfiler: hvad du skal finde frem

**Søg i portalen:** menupunktet *Filer* (kun admin) viser pr. spil, hvilke filer der skal bruges, hvor de skal ligge, og om de allerede er der. Oversigten nedenfor er den samme viden i tekstform.

Alle mapper ligger på NUC'en under `/srv/retro-arcade/`. Spiloriginaler bages aldrig ind i Git eller images.
**Status i v1.4.0:** kun OpenArena og Quake III har launcher og serveropsætning i pakken. De øvrige spil står i kataloget som "planlagt"; listen nedenfor viser, hvad du skal skaffe, når vi tilføjer dem. Kun OpenArena-oplysningerne er kontrolleret (filnavn, størrelse, kontrolsum) i denne session; resten er fra min almindelige viden og bør tjekkes mod butik eller engine-projekt, før du køber eller henter.

## Sådan får du filer ind uden SSH

Der er tre veje. Brug den, der passer dig:

1. **OpenArena:** hentes og pakkes ud automatisk af `retro-hostprep` (kontrolleres med MD5).
2. **Upload i browseren (Admin-siden):** Admin → *Spilfiler*. Vælg område (`games`, `engines`, `installers`), opret mapper, vælg filer (flere ad gangen, med statuslinje), og pak `.zip`-filer ud på serveren. Funktionen er **slået fra som standard**: sæt `UPLOAD_MODE=rw` på stacken `retro-portal` og redeploy. Filer må højst være 8 GB hver (`UPLOAD_MAX_BYTES`), og der skal være mindst 2 GB ledig plads bagefter. Browseren sender store filer i ét stræk, så brug kabel og lad fanen stå åben.
3. **Samba-deling (Windows/macOS/Linux):** profilen `files` i stakken `retro-arcade` (valgfri; `COMPOSE_PROFILES=files`). Variabler: `SMB_PASSWORD` (mindst 12 tegn), `SMB_ALLOW` (dit LAN, fx `192.168.1.0/24`), evt. `SMB_PORT`. Forbind til `\\<NUC-IP>\arcade` (Windows) eller `smb://<NUC-IP>/arcade` (macOS) som bruger `arcade`. Du ser mapperne `games`, `engines`, `installers`. Det er det mest praktiske til store filer og hele spilmapper. Stop eller slet stacken, når du er færdig.

Hverken upload eller Samba kan nå `launchers/` (godkendelseslisten for hvad der må køres).

Steam-spil kan i stedet installeres inde i en spillers Steam-session (Steam Headless). Det kræver en Steam-konto med spillet og fylder i spillerens profilmappe, ikke i `games/`.

## 1. Klar i pakken

| Spil | Du skal finde | Hvor fra | Læg i | Bemærkning |
|---|---|---|---|---|
| **OpenArena** (gratis) | Intet: hostprep henter `openarena-0.8.8.zip` (ca. 425 MB). Manuelt: hent samme zip fra openarena.ws, pak **indholdet** ud | Gratis, GPL | `engines/openarena/` (så `baseoa/` ligger direkte i mappen) | Server: stack `retro-gameservers` med `COMPOSE_PROFILES=openarena`, IP `OPENARENA_IP` (.244). Kontrolleret. |
| **Quake III Arena** | `pak0.pk3` (ca. 480 MB) og helst `pak1.pk3`–`pak8.pk3` fra patch 1.32 | Din cd (`Q3Arena\baseq3\`), eller Steam/GOG (mappen `baseq3`) | `games/quake3/baseq3/` | Server: `COMPOSE_PROFILES=quake3`. **Åbent punkt:** klienten kræver en Linux x86_64-bygning af ioquake3 i `engines/ioquake3/`; jeg har ikke kontrolleret en færdig binær at hente. Jeg kan lade hostprep bygge den fra kildekode, hvis du vil. |

## 2. Planlagt, ikke sat op endnu (fra min viden, tjek før køb)

| Spil | Typiske filer du skal finde | Typisk kilde | Mappe | Motor/bemærkning |
|---|---|---|---|---|
| Quake II | `baseq2/pak0.pak` (evt. `pak1.pak`, `pak2.pak`) | Cd, Steam, GOG | `games/quake2/` | Åben motor (fx Yamagi Quake II) |
| Unreal Tournament 1999 | Hele spilmappen (GOTY) | Cd, GOG, Steam | `games/unreal-tournament/` | Fællesskabets 469-patch (OldUnreal) til Linux |
| Unreal Tournament 2004 | Hele spilmappen + patches | Cd, Steam, GOG | `games/unreal-tournament-2004/` | Tung; test sidst |
| Counter-Strike 1.5 | Spilmappen fra den gamle version | Gammel cd/installation | `games/counter-strike-15/` | Steam har 1.6, ikke 1.5; tjek, om 1.6 er nok |
| Half-Life | Via Steam i spillerens session | Steam | (Steam-bibliotek) | Linux-version findes på Steam |
| Return to Castle Wolfenstein | `main/pak0.pk3`, `mp_pak0–5.pk3`, `sp_pak1–4.pk3` | Cd, Steam, GOG | `games/rtcw/` | Åben motor (iortcw) |
| Wolfenstein: Enemy Territory (ET Legacy) | `etmain/pak0–2.pk3` | ET er gratis; ET Legacy-installationen kan hente dem (tjek) | `games/` (egen mappe) | Åben motor ET Legacy |
| Medal of Honor: Allied Assault | Spilmappen (`main/pak0–6.pk3`) | Cd, GOG | `games/medal-of-honor/` | Åben motor (OpenMoHAA) |
| Call of Duty 2 | Spilmappen (Windows-spil) | Cd, Steam | `games/call-of-duty-2/` | Kræver Proton/Wine i Steam; mest besværlig |
| Contract J.A.C.K. | Spilmappen | Cd | `games/contract-jack/` | Quake III-motor; svær at få fat i digitalt |
| Rune: Halls of Valhalla / Viking Warlord | Spilmappen | Cd, GOG, Steam | `games/rune/` | Unreal-motor |
| Serious Sam | Spildata fra Classic HD eller cd | Steam, GOG, cd | `games/` (egen mappe) | Åben kilde til motoren findes |

## Anbefalet rækkefølge
1. **OpenArena** (ingen filer, tester hele kæden).
2. **Quake III**, når du har `pak0.pk3` og en ioquake3-klient.
3. Resten ét ad gangen, efter Gate G3/G4 er bestået.


## Gratis spil der hentes automatisk (fra v1.7.0)

Retro-hostprep henter og kontrollerer disse, så du ikke skal finde noget frem. Står de som "Komplet" i *Filer*, er de klar.

| Spil | Hentes fra | Kontrol | Størrelse | Bemærkning |
|---|---|---|---|---|
| OpenArena 0.8.8 | SourceForge/TuxFamily | MD5 | 425 MB | |
| Xonotic 0.8.6 | dl.xonotic.org + 2 spejle | SHA-512 fra udgiveren | 1,2 GB | Programnavnet `xonotic-linux64-sdl` er fra min viden, ikke kontrolleret |
| Urban Terror 4.3.4 | cdn.urbanterror.info | MD5 + SHA-256 fra tredjepartskilder (SlackBuilds, Npackd) | 1,5 GB | Udgiverens egen downloadside var ikke tilgængelig for mig; programnavnet `Quake3-UrT.x86_64` er fra min viden |
| Freedoom 0.13.0 | GitHub (freedoom/freedoom) | kun filstørrelse (udgiverens CHECKSUM-fil kunne ikke hentes) | 24 MB | Kræver en Doom-motor, fx GZDoom, installeret af dig |

Slå en hentning fra med `XONOTIC_DOWNLOAD=0`, `URBANTERROR_DOWNLOAD=0` eller `FREEDOOM_DOWNLOAD=0` i hostprep-stakken.
Hvis en kontrol fejler, bruges filen ikke, og hostprep skriver en advarsel i loggen.

## Fate of the Galaxy (fra v1.9.0): gratis, men hentes i to trin

Fate of the Galaxy 2.0.4 er et gratis fanspil til FreeSpace Open: rumkamp i den originale Star Wars-trilogi, ikke en FPS. FreeSpace 2 kræves ikke (ifølge ModDB-siden). Hostprep henter det **ikke**, fordi ModDB kun har downloadsider uden faste fil-adresser og kontrolsummer, som jeg kunne bruge.

1. På ModDB (linket under Download på fateofthegalaxy.net) henter du `FOTG_Linux_2.zip` (78,66 MB, MD5 `6f3270145a39d79a2b227dd88428dabe`). Zippen indeholder kun starteren Knossos.
2. I portalens *Filer*: upload zippen og pak den ud i `games/fotg/knossos`.
3. Åbn spillerens session. Knossos kræver en .NET 6-runtime (`dotnet-runtime-6.0` eller tilsvarende), og den har jeg ikke kunnet se, om Steam Headless-imaget har. Mangler den, skal den installeres i sessionen.
4. Start Knossos (`Knossos.NET`), sæt bibliotekets placering til `/mnt/games/fotg/library`, find *Fate of the Galaxy (2)* under Explore og tryk Install (ca. 3,5 GB). Spring spørgsmålet om FreeSpace 2 over.
5. Når *Filer* viser begge poster som til stede, er spillet klar. Launcheren `fotg.sh` starter Knossos, og du trykker Play dér.

Ikke afprøvet: Knossos' programnavn (jeg leder efter `Knossos.NET`, `Knossos` og `knossos`), om det kører i Steam Headless' session, og LAN-multiplayer. Siden nævner LAN-multiplayer, men ikke internetservere, så der er ingen spilserver i stakken.
