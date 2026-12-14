# Designspecifikation: Retro FPS Arcade

Grundlaget er SAEM-startpakken (brandguide, logo, fonte, grafik, hjemmesidens navigation) og de krav, der gælder for photobooth-appen (SAEM-standard, touch, rund primær knap, dansk/engelsk). *Afstemt mod Photobooth v0.24.0 (`public/assets/style.css`, `common.js`, `pages/*.html`, `i18n/*.json`) i v1.2.0.*

## 1. Farver (fra brandguiden)

| Token | Hex | Brug |
|---|---|---|
| `--navy` | `#0B1F3A` | Menulinje, hero, login, brødtekst-overskrifter |
| `--gold` | `#C9A66B` | Accent, primær handling, aktiv menu. Tekst kun på navy |
| `--gold-dk` | `#8A6A2F` | Accenttekst på lys baggrund |
| `--stone` | `#F7F6F2` | Sidebaggrund |
| `--sand` | `#EDEBE3` | Sekundære flader, deaktiverede knapper |
| `--slate` | `#33445E` | Brødtekst |
| `--muted` | `#5A6B85` | Etiketter, metadata |
| `--line` | `#CFCBBD` | Kanter |

Navy og sten fylder det meste, guld bruges sparsomt. Status: grøn `#2F7D5B`, gul = mørk guld, rød `#A33A3A` (kun badges og prikker).

## 2. Skrifter

| Brug | Skrift | Regel |
|---|---|---|
| Sidetitel (hero), login-titel | **SAEM Hand** | Kun store, korte tekster (≥ 44 px). Ingen fed/kursiv |
| Overskrifter, kortitler, dokumenter | **SAEM Normal** (Regular/Bold/Italic) | Samme bredde som Georgia (fallback) |
| Brødtekst, menu, knapper, formularer | System-sans (`system-ui`) | Som på saem-hjemmesiden |
| Etiketter | System-sans, 12-13 px, versaler, 0.18 em spatiering, guld/mørk guld | |

Fontene er selvhostede som WOFF (`/assets/fonts`), konverteret fra TTF i startpakken, licens SIL OFL 1.1 (`OFL.txt` ligger ved). Ingen kald til eksterne servere.

## 3. Menustyring

- **Placering:** Fast navy-linje øverst med logo (`SAEM_logo_reverse.svg`, aldrig strakt eller farveændret), mærkat "Retro FPS Arcade", menupunkter, sprogskift (`DA | EN`) og guld **Log ud**-knap. Samme opbygning som hjemmesidens navigation.
- **Punkter:** Spil · Sessioner · Servere (alle) · Dokumenter · Admin (kun administrator, skjules for spillere).
- **Aktivt punkt:** hvid tekst og guld understregning (`aria-current="page"`). Routing med `#/games`-hash, så browserens tilbage-knap virker.
- **Touch:** alle menupunkter og knapper ≥ 48 px høje. Under 900 px kollapser menuen til en burger-knap (`aria-expanded`), lukker ved valg og med `Esc`.
- **Tastatur:** tab-rækkefølge fra "Spring til indhold" gennem menu til indhold; fokusring 3 px guld, 3 px forskudt.
- **Sprog:** dansk som standard, engelsk via skift; valg huskes pr. browser. Standard sættes i `DEFAULT_LANG` i `app.js`.

## 4. Komponenter

| Komponent | Regel |
|---|---|
| Hero | Navy, guld eyebrow, titel i SAEM Hand, håndtegnet understreg (`understreg.svg`), ledetekst i `#C5D0E0` |
| Kort | Hvid, 1 px `--line`, 22 px padding; ikon 48 px i navy-felt (SAEM-ikon, mørk variant), titel i SAEM Normal 22 px |
| **Rund start-knap** | 64 px cirkel, guld, play-symbol, svag guld-glorie (som den runde "tag billede"-knap i photobooth). Grå og låst, når spillet ikke kan startes. Titel/tooltip forklarer hvorfor |
| Knapper | Guld (primær), navy (sekundær), omrids (tertiær); 2 px radius |
| Badges | Pille, 12 px, kun status: Planlagt (sand), Installeret (gul), Testet (grøn), Fejlet (rød) |
| Spillervælger | Dialog med to store knapper (64 px) |
| Toast | Navy med guld venstrekant; fejl med rød kant |
| Ikoner | SAEM-ikoner fra `08_Grafik`: mål (arena), ur (klassikere), sikkerhed (taktisk), risiko (action), team (sessioner), globus (servere). Ét ikon pr. kort, sparsomt |

## 5. Indhold og tone
Præcis, rolig, uden udråbstegn (brandguiden §4). Statusser siger, hvad der er sket, og hvad der kan gøres: "Kan ikke startes endnu".

## 6. Tilgængelighed
Kontrast mindst AA på de brugte kombinationer (guld kun på navy, mørk guld på lys). Respekterer `prefers-reduced-motion`. Alle knapper har tekstetiket eller `aria-label`. Intet afhænger af farve alene (badges har tekst).

## 7. Aktiver i pakken
`portal/web/assets/`: `fonts/` (WOFF + OFL), `img/` (logo reverse/primary, favicon, understreg), `icons/` (16 ikoner, mørk og lys). Kilde: SAEM_startpakke_3.

## 8. Afstemning mod Photobooth (v1.2.0)

| Emne | Photobooth | Arcade-portal |
|---|---|---|
| Tokens | `--navy #0B1F3A`, `--gold #C9A66B`, `--gold-dark #8A6A2F`, `--stone`, `--sand`, `--slate`, `--muted`, `--line`, `--danger #A62A22`, `--ok #2E6B3A`, radius 2 px | Samme værdier (status-farverne er rettet til Photobooths) |
| Topbar | Navy med 3 px guld underkant, reverse-logo 36 px, "produkt"-mærkat i versaler guld, nav, sprogvælger, log ud | Samme opbygning (sticky, 48 px touch, burger under 900 px) |
| Skrifter | `SAEM Hand` (store korte tekster), `SAEM Normal` (overskrifter), system-sans (brødtekst); WOFF selvhostet i `/fonts` | Samme, WOFF i `/assets/fonts`, OFL.txt ligger ved |
| Knapper | Guld primær, hvid/linje sekundær, rund guld "tag billede"-knap i booth | Guld/navy/omrids + rund 64 px start-knap |
| Sprog | `/i18n/en.json` + `da.json`, `data-i18n`, valg i `localStorage`, standard EN (`DEFAULT_LANG`) | Indlejret ordbog i `app.js`, standard DA (`DEFAULT_LANG`), samme sprogvælger. Beslutning D-06: flyt til `/i18n/*.json`, hvis fil-konventionen skal være ens |
| Version | Footer `Photobooth vX`, `/api/version`, `CHANGELOG.md` vises under Om | Footer `Retro FPS Arcade vX`, `/api/version` (version + git-sha); CHANGELOG ligger i imaget |
| Drift | `/healthz`, health-side, audit-log, nattelig backup 07:50 til Jottacloud | `/healthz`, Servere-side; backup via `retro-backup` (lokalt, rotation). Jottacloud/rclone kan kobles på som i Photobooth (D-07) |
| Deploy | Dockhand **Git stack**, image bygget af GitHub Actions til GHCR | Samme: Git-stacks, images bygget af Actions (`release.yml`) og hentet fra GHCR |
