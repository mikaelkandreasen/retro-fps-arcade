# Estimeret ressourceforbrug: 1 og 2 spillere

**Læs først:** Tallene er *estimater*, ikke målinger fra din NUC. Dele af dem bygger på Steam Headless v2's egne anbefalinger og en uafhængig måling (se Kilder); resten er min erfaringsbaserede vurdering for retro-spil og er markeret "est.". Mål selv ved Gate G1 og G2 (nederst) og ret tallene til.

## 1. Kort svar

| | Kun tjenester (ingen spillere) | **1 spiller** | **2 spillere** |
|---|---|---|---|
| RAM, arcade-containere | 0,2–0,4 GiB | ca. 3 GiB (2,5–4) | ca. 6 GiB (5–8) |
| RAM inkl. værten (OS + Docker, ca. 1 GiB) | ca. 1,5 GiB | ca. 4–5 GiB | ca. 7–9 GiB |
| CPU (retro-spil, hardwarekodning) | under 0,1 kerne | ca. 0,4–0,9 kerne | ca. 0,8–1,8 kerne |
| iGPU (render + videokodning) | 0 % | ca. 10–35 % | ca. 20–70 % |
| Netværk (LAN) | ubetydeligt | ca. 10–25 Mbit/s ud | ca. 20–50 Mbit/s ud |
| Diskplads (variabel del) | ca. 0,5 GB | + 2–5 GB profil | + 4–10 GB profiler |
| Strøm (hele NUC'en) | ca. 10–15 W i hvile | ca. 20–40 W | ca. 30–60 W |

Dine øvrige tjenester på NUC'en (Photobooth, Home Assistant, Plex osv.) er **ikke** med. Læg deres forbrug oveni (mål med `docker stats`, se afsnit 5).

## 2. Hukommelse (RAM)

| Post | Pr. enhed | Kilde/vurdering |
|---|---|---|
| Steam Headless v2-session, i hvile | 1,3–1,9 GiB | Anbefaling 1,3–1,6 GiB; uafhængig måling ca. 1,9 GiB |
| Retro-spil i gang (OpenArena/Quake III) | + 0,3–0,8 GiB | est. |
| Tungere spil (UT2004, CoD2 via Proton) | + 1,5–3 GiB | est. |
| Delt hukommelse `shm_size` | op til 2 GiB | loft, ikke forbrug; ligger i RAM, når det bruges |
| iGPU-hukommelse | 0,3 GiB i hvile; 0,3–1 GiB retro, 2–4 GiB moderne spil | NUC'ens iGPU har ikke egen VRAM: den tages fra **systemets RAM** |
| Portal + backup | 50–100 MiB | est. |
| Spilserver (OpenArena/Q3) | 30–80 MiB hver | est., 4 klienter |
| Samba (hvis tændt) | 30–60 MiB | est. |
| Hostprep | 0 (kører én gang) | |

**Regnestykke:** 1 spiller i et retro-spil ≈ 1,9 (session) + 0,5 (spil) + 0,6 (iGPU) ≈ 3 GiB. 2 spillere ≈ 6 GiB. Tunge spil på begge: 9–12 GiB.

**Grænser i pakken:** `PLAYER_MEM_LIMIT` er 5 GiB pr. spiller (altså højst 10 GiB for to), og `memswap_limit` er den samme, så en løbsk container bliver stoppet i stedet for at tømme værten. Der er rapporter om en Steam Headless-container, der vokser til mange GiB over tid, så behold grænsen.

**Anbefaling:** 16 GiB rækker til to spillere med retro-spil, hvis dine andre tjenester samlet bruger højst ca. 5–6 GiB. Skal du også køre tunge spil eller har mange tjenester, så vælg 32 GiB (beslutning D-02). Gate G2: mindst 2 GiB ledig RAM og ingen swap-aktivitet med to sessioner.

## 3. CPU, GPU og netværk

| | Pr. spiller | Bemærkning |
|---|---|---|
| Session i hvile (KDE-skrivebord, Steam) | 5–15 % af én kerne | est. |
| Videokodning med Intel iGPU (VAAPI) | 3–10 % af én kerne | skal være slået til og bekræftes (se nedenfor) |
| Videokodning i software (hvis hardware ikke virker) | 100–200 % af én kerne | skal undgås: to spillere æder da 2–4 kerner |
| Retro-spil, 720p–1080p, vsync 60 fps | 20–50 % af én kerne | spilmotoren er trådet som i 1999-2005 (est.) |
| Spilserver | under 5 % af én kerne | 4 klienter, `sv_fps 40` |
| iGPU, retro-spil | 5–25 % | est. |
| iGPU, tungere spil | 30–80 % | to tunge spil kan mætte en iGPU |
| Stream 1080p60 | 10–25 Mbit/s pr. spiller | stream-bitrate kan sættes lavere; spiltrafik er under 0,1 Mbit/s |

`PLAYER_CPUS` er 4,0 pr. spiller som loft. Det stopper én spiller i at tage hele maskinen, men sikrer ikke, at der er kerner nok til alle andre; se afsnit 4.

## 4. Diskplads

| Post | Størrelse | Bemærkning |
|---|---|---|
| Docker-images (Steam Headless, portal, servere, hostprep, Samba) | skal måles med `docker images`; Steam Headless er den største | ikke kontrolleret |
| Spillerprofil pr. session (Steam-klient, genveje, shader-cache) | 2–5 GB | est.; vokser |
| OpenArena (udpakket + zip) | ca. 0,5 GB + 0,4 GB zip (zip'en kan slettes) | zip 425 MB |
| Quake III, Quake II, RtCW, Rune, Contract J.A.C.K. | 0,2–1 GB pr. spil | est. |
| UT99, Half-Life, Serious Sam, MoH:AA | 0,5–2 GB pr. spil | est. |
| CoD2 | 3–4 GB | est. |
| UT2004 | 6–8 GB | est. |
| Xonotic 1,2 GB, Urban Terror 1,5 GB, Freedoom 24 MB | ca. 3 GB | fra download-størrelserne (zip slettes efter udpakning; midlertidigt dobbelt plads) |
| Alle 17 spil | ca. 18–28 GB | est. |
| Backup (17 arkiver af config, saves, profiler uden Steam-bibliotek) | 14 × op til flere hundrede MB | Steam-bibliotek og shader-cache udelades |

## 5. Mål selv (til Gate G1 og G2)

1. **RAM:** Dockhands containerstatistik (eller `docker stats`) for `retro-player-1/2` i hvile og i spil; `free -h` på værten. Notér spidsværdien.
2. **GPU:** `intel_gpu_top` under stream. Bekræft, at *Video*-motoren bruges (hardwarekodning), og at CPU-forbruget er lavt. Er det højt, kører kodningen i software.
3. **Netværk:** Dockhands/containerens trafiktal under stream, eller routerens/switchens måler.
4. **Disk:** `docker system df` og størrelsen af `/srv/retro-arcade`.
5. **Beslut:** Hvis ledig RAM under to sessioner er under 2 GiB, eller hvis CPU/iGPU er mættet, så skru ned (se nedenfor) eller opgradér.

## 6. Hvis det er for meget

- Lavere opløsning og bitrate (stream til 720p/10 Mbit/s).
- Begræns spillenes billedhastighed (launcherne bruger vsync).
- Sænk `PLAYER_MEM_LIMIT` og `PLAYER_CPUS` for at beskytte dine andre tjenester.
- Hold Steam-klienten lukket (`ENABLE_STEAM_SYSTEMD_SERVICE=false` er allerede sat).
- Kør kun én spiller, når der er events på Photobooth.
- Flere RAM (32 GiB) er den billigste forbedring.

## Kilder
- Anbefalet RAM, delt hukommelse og VRAM pr. Steam Headless v2-session samt en uafhængig måling (ca. 1,9 GiB RAM og ca. 300 MiB VRAM i hvile): artiklen "One Gaming PC, Three People, Zero Patience" på sumguy.com.
- Alt andet er estimater (markeret "est.") eller afledt af pakkens egne indstillinger i `stacks/*/compose.yaml`.
