# Procesdossier – PixelPeak Studios

> **Leeswijzer.** Eerst een overzicht per laag: bouwvolgorde, keuzes (ADR), kerncommits, tests en de controle waarmee de laag klaar was. Daarna het logboek per week. Elke sessie-entry volgt hetzelfde schema: gedaan, misliep/geleerd, volgende keer, links. Onderaan staan de ontwerpkeuzes, de bronnen, het AI-gebruik en de reflectie.
> Entries over week 2–8 zijn op 2026-12-08 en 2026-12-09 achteraf uitgeschreven op basis van de commits, de testresultaten en de documenten in de repo. De data en commits zijn uit Git gehaald.

## Overzicht per laag

| # | Laag | Week | Bouwvolgorde | Keuzes | Kerncommits | Tests | Klaar toen … |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Repo en charter | 1 | mappenstructuur → `.gitignore`/`.env.example` → resourcebudget → risicoregister → ADR-0001 | ADR-0001 | `53bd603`, `3a2f718`, `fa4fd03`, `ffde540`, `df38473`, `f3c39f5` | – | repo met structuur, geen secrets, budget en risico's op papier |
| 2 | VM's en netwerk | 2 | 3 VM's → Debian → vast IP /16 + conflictcontrole → listeners → nulmeting | budget (10,5 GB, geen ballooning) | `7082135`, `f1bb99a`, `dc5cec3` | PVE-01 (meting 1) | één vast adres per VM, alleen SSH luistert |
| 3 | Securityarchitectuur | 3 | zones → trust boundaries → toegangsmatrix (F01–F18) → identity-accessmatrix → ADR | ADR-0002 | `8779ebc`, `40b28d8`, `dce661c`, `d68d795` | test-ID per stroom | elke stroom heeft een enforcement point én een test |
| 4 | Beheer en host-firewall | 4 | SSH-sleutels + hardening → Docker via script → nftables → poortbinding + prerouting-filter → logging | ADR-0003 | `cbb57a1`, `aa23e29`, `3f70733`, `11508ee`, `c5fbe59`, `d7a30d5` | MGT-01, SEC-01 | MGT-01 en SEC-01 PASS, geen onverwachte listeners na Docker |
| 5 | VPN (Tailscale) | 5, 7 | allow-all weg → policy + tests → nodes met tags → testidentiteiten → padmetingen → aanscherping | ADR-0004 | `73cf4b0`, `c891f79`, `fe1141a`, `55b422b`, `122775a` | VPN-01..04, MGT-01 (Tailscale) | policy-tests groen, VPN-03/04 PASS, paden verklaard |
| 6 | Game en DNS | 6 | CoreDNS + Split DNS → Minecraft met limieten → whitelist/RCON uit → persistentie | – | `1652d7b`, `32078b6`, `32079e4`, `6fceb24` | DNS-01, VPN-02, VPN-03, MC-01, MC-02 | DNS-01 PASS, Minecraft alleen voor `group:mc-players` |
| 7 | Reverse proxy en diensten | 8 | Traefik (2 entrypoints, file provider) → join-pagina → Jellyfin (direct play) → kaartbackend → foutoefening | ADR-0005 | `21cdd3c`, `cb0f950`, `07816a1`, `40b60f5`, `af37d9c`, `bc72391` | PRX-01..03, WEB-01..02, MAP-03, ERR-01 | backends alleen via edge01, 504-pad aangetoond |
| 8 | Centrale identiteit | 9 | Authentik + PostgreSQL → groepen → enrollment met uitnodiging → Jellyfin-OIDC → lifecycle | ADR-0006, ADR-0007 | `e8d7098`, `5c5c957`, `6d60a57`, `a528f00`, `e6adf95` | IAM-03..06, JEL-01..06, VPN-01 | uitnodiging verplicht, pending zonder rechten, OIDC alleen voor `pp-media-users` |
| 9 | Identity-aware toegang | 10 | adminapp → proxy providers + bindings → TOTP-flow → Traefik-middlewares → spoofing- en uitvaltests | beslissing token validity `hours=1` (runbook) | `10ce25f`, `a5df8a0`, `fefd21a`, `c5c7a47` | IAM-01, IAM-02, MAP-01..03, FAIL-01, SEC-02 | geen inhoud zonder Authentik, fail closed |
| 10 | Integratie | 11 | testmatrix → poortscan → incidentrapport → procesdossier → bijdragen → slotvraag | – | `12840e4`, `99034bd` | alle 28 | zie DoD week 11 |


## Week 1 – Baseline en projectcharter

#### 2026-11-03 / 2026-11-11 – Finn Van Peteghem – GitHub-repo
- **Gedaan:** repo en mappenstructuur aangemaakt (2026-11-03), algemene issues, `.env.example`, ADR-0001 (tooling en werkwijze).
- **Misliep / geleerd:**
  1. De eerste mappenstructuur klopte niet met de opdracht; twee keer teruggedraaid met `git revert` en daarna opnieuw opgebouwd (`4f192d7` → `0d4e424` → `53bd603`). Een revert laat de fout zichtbaar in de history, wat eerlijker is dan een force-push.
  2. Wat een ADR is en hoe je een keuze met context, alternatieven en gevolgen opschrijft.
- **Volgende keer:** `scripts/install-docker.sh` schrijven; join-pagina (HTML/CSS) lokaal bouwen.
- **Links:** `53bd603` (structuur) · `3a2f718` (`.env.example`) · `f3c39f5` (ADR-0001)

#### 2026-11-11 – Delmar Ramcic – GitHub-repo en virtuele machines
- **Gedaan:** `overview.md`, `resource-budget.md`, `.gitignore` en `risk-register.md` gemaakt; de drie VM's in Proxmox aangemaakt en Debian geïnstalleerd.
- **Misliep / geleerd:** hoe je VM's binnen een (geneste) Proxmox-VM aanmaakt, opstart en Debian installeert.
- **Volgende keer:** netwerkplan opbouwen, de VM's een vast IP met labmasker geven en beginnen aan de securityarchitectuur.
- **Links:** `ffde540` (resourcebudget) · `fa4fd03` (`.gitignore`) · `df38473` (risicoregister) · `5f354bb`

**Laag klaar?** ☑ repo met structuur, `.gitignore` en `.env.example` ☑ resourcebudget, risicoregister en ADR-0001 gecommit ☑ rollen in de README (spoor A/B)

## Week 2 – VM- en netwerkbasis

#### 2026-11-12 – Delmar Ramcic – vaste IP's, adresblok en nulmeting
- **Gedaan:** Statische adressen ingesteld op de drie VM's (`10.20.27.101–103/16`, gateway `10.20.0.1`, VirtIO `ens18` op `vmbr0`) uit het blok `10.20.27.100–109` dat de docent op 2026-11-12 toewees. Vóór elk adres `ping` vanaf Proxmox en `ip neigh` (MAC vergeleken). `ip-plan.md`, `network-plan.md` en `vm-inventory.md` aangemaakt. Listeners genoteerd met `sudo ss -tulpn` (alleen SSH; op game01 ook de DHCP-clientsockets). PVE-01 meting 1 (nulmeting): RAM 8,37 / 14,5 GiB (58 %), CPU ±4 %, local-zfs 7,2 / 66,3 GiB.
- **Misliep / geleerd:**
  1. `10.20.27.3` antwoordde met een MAC die niet van ons was (`bc:24:11:44:31:15`) en is niet gebruikt. Een adres altijd eerst controleren op conflict, daarna pas toekennen.
  2. Na de Debian-installatie stond er nog een DHCP-blok in `/etc/network/interfaces`: de VM had daardoor **twee** adressen (statisch én DHCP-lease). Opgelost door het blok te verwijderen, `dhcpcd` te stoppen, het DHCP-adres te verwijderen met `ip addr del` en te herstarten. Controle: `ip -4 addr show ens18` toont één adres en `ss -tulpn` toont geen `dhcpcd` meer.
- **Volgende keer:** securityzones uitwerken (ADR, toegangsmatrix), daarna SSH en nftables per VM.
- **Links:** `docs/network/ip-plan.md` · `proxmox/network-plan.md` · `proxmox/vm-inventory.md` · test PVE-01 (meting 1)

#### 2026-11-12 – Finn Van Peteghem – IP-plan
- **Gedaan:** `docs/network/ip-plan.md`: labnet `10.20.0.0/16`, gateway `10.20.0.1`, het groepsblok `10.20.27.100–109` met de vaste adressen en reserves, plus de Tailscale-kolommen (ingevuld in week 5).
- **Misliep / geleerd:** het IP-plan is de enige bron van waarheid; netwerkplan, inventaris en firewallregels verwijzen ernaar in plaats van adressen te herhalen.
- **Links:** `7082135` · `docs/network/ip-plan.md`

**Laag klaar?** ☑ drie VM's met één vast adres uit het groepsblok ☑ conflictcontrole gedaan ☑ listeners en nulmeting vastgelegd

## Week 3 – Securityarchitectuur

#### 2026-11-12 – Delmar Ramcic – securityzones logisch afdwingen (ADR-0002)
- **Gedaan:** De zones (Staff, IT, Media services, Game, Management, Guest, DMZ/edge) uitgewerkt als **logische** zones met enforcement points op meerdere plaatsen: nftables per VM, Docker-netwerken, Tailscale-policy, Traefik, Authentik en de applicatie zelf (ADR-0002). Toegangsregelmatrix `zones-access-matrix.md` (F01–F18, elke regel met enforcement point en test-ID) en trust-boundarydiagram met grenzen a–e (`trust-boundaries.md` en `.png`).
- **Misliep / geleerd:**
  1. De opdracht verbiedt extra bridges en VLAN's en schrijft het /16-masker voor (§5.2). Een router-VM of kleinere subnetten vielen dus af: segmenteren kan alleen met identiteit en filtering op meerdere plaatsen.
  2. Alleen Tailscale-ACL's zijn onvoldoende, want lokale labclients komen niet via Tailscale binnen.
  3. Meer enforcement points betekent meer kans op een configuratiefout. Daarom krijgt elke regel een test-ID en zijn negatieve tests verplicht na elke wijziging.
- **Volgende keer:** SSH-hardening en nftables op de drie VM's, daarna testen (SEC-01, MGT-01).
- **Links:** ADR-0002 · `docs/network/zones-access-matrix.md` · `docs/architecture/trust-boundaries.md` · tests SEC-01, SEC-02, MGT-01

#### 2026-11-12 – Finn Van Peteghem – identity-accessmatrix en ADR-0002
- **Gedaan:** `identity-access-matrix.md` (welke rol welke dienst mag gebruiken, en welk systeem dat afdwingt) en de tekst van ADR-0002 uitgeschreven op basis van de zones van Delmar.
- **Misliep / geleerd:** netwerktoegang, authenticatie en autorisatie zijn drie aparte vragen (dit werd het kernidee in de README): wie de server kan bereiken, mag nog niet aanmelden, en wie kan aanmelden, mag nog niet elke dienst gebruiken.
- **Links:** `dce661c` · `d68d795` · ADR-0002

**Laag klaar?** ☑ zones en enforcement points vastgelegd (ADR-0002) ☑ toegangsmatrix met test-ID's ☑ trust boundaries getekend

## Week 4 – Beheer en baselinebeveiliging

#### 2026-11-12 – Delmar Ramcic – SSH-hardening, nftables-baseline en eerste negatieve tests
- **Gedaan:** SSH op de drie VM's alleen met sleutel: `PermitRootLogin no`, `PasswordAuthentication no`, `KbdInteractiveAuthentication no` en `AllowGroups sshadmins` (`scripts/10-pixelpeak.conf`, gecontroleerd met `sudo sshd -T`). Eén beheeraccount `ppadmin` met een eigen sleutel per teamlid (ADR-0003). Per VM een nftables-tabel `inet pp_fw` met `policy drop`: SSH alleen vanaf `ADMIN_IPS` (10.21.2.100) en via `tailscale0`, plus `udp/41641` voor Tailscale. Getest: MGT-01 via het lab (met sleutel lukt; zonder sleutel en als root `Permission denied (publickey)`) en SEC-01 rij 1–3 (SSH tussen de VM's onderling: time-out).
- **Misliep / geleerd:**
  1. Eén gedeeld beheeraccount is eenvoudig te beheren, maar geeft geen audit per persoon: in de logs staat altijd `ppadmin` en wie handelt is alleen af te leiden uit de sleutel (ADR-0003, bewust aanvaard voor een klein team).
  2. Het nftables-bestand begint met `table` en `delete table inet pp_fw`, zodat herladen geen dubbele regels geeft.
- **Volgende keer:** Docker-poorten en de firewall samen testen (SEC-01 rij 4–5), daarna Tailscale installeren.
- **Links:** ADR-0003 · `scripts/10-pixelpeak.conf` · `edge01/nftables.conf`, `media01/nftables.conf`, `game01/nftables.conf` · tests MGT-01, SEC-01 (rij 1–3)

#### 2026-11-16 – Delmar Ramcic – Docker omzeilt de input-chain (backendfilter in prerouting)
- **Gedaan:** Backendpoorten gefilterd met een eigen chain `backends` (`type filter hook prerouting priority -150`): media01 poorten 8096, 9000, 8082 en 8083, game01 poort 8081. Alleen `EDGE_IP` (10.20.27.101) komt erdoor. Poorten worden altijd aan het labadres van de VM gebonden (`docs/access/reverse-proxy.md`) en PostgreSQL krijgt geen `ports:`-regel. Getest: laptop → `10.20.27.102:8082` time-out, op media01 zelf `200 OK` (SEC-01 rij 4–5). Listeners week 4 vergeleken met week 2: alleen SSH, geen nieuwe luisteraars na de Docker-installatie; `dhcpcd` op game01 is weg.
- **Misliep / geleerd:**
  1. Docker publiceert poorten via DNAT en omzeilt daarmee de `input`-chain: regels in `input` beschermen een gepubliceerde poort niet. Oplossing: filter in `prerouting` met prioriteit -150 (vóór Docker-DNAT) én binding aan één IP. Twee lagen: valt er één uit, dan houdt de andere stand (risicoregister R3).
  2. Test altijd twee kanten: dicht vanaf de laptop én open (`200`) vanaf de bron die wél mag. Anders weet je niet of de dienst draait (SEC-01 rij 5).
- **Volgende keer:** Tailscale op de drie VM's, met tags en een policy met deny by omission.
- **Links:** ADR-0002 · `docs/access/reverse-proxy.md` · risicoregister R3 · tests SEC-01 (rij 4–5) · bewijs `SEC-01-docker-prerouting1.png`, `SEC-01-docker-prerouting2.png`, `SEC-01-nft-*.png`

#### 2026-11-12 / 2026-11-16 – Finn Van Peteghem – Docker-script, logging en poortbinding
- **Gedaan:** `scripts/install-docker.sh`: Docker Engine + Compose v2 uit de officiële Docker-apt-repository, met controles (root, Debian) en `set -euo pipefail`, op de drie VM's gebruikt. `scripts/docker-daemon.json`: logrotatie (`json-file`, 10 MB × 3 bestanden) zodat logs een kleine VM-schijf niet volschrijven. Loggingafspraken in de runbook. Afspraak poortbinding in `docs/access/reverse-proxy.md`: backends altijd aan het labadres van de VM, nooit `0.0.0.0`, PostgreSQL zonder `ports:`.
- **Misliep / geleerd:**
  1. Het script was na de eerste commit niet uitvoerbaar; Git bewaart de execute-bit, dus apart rechtgezet (`606d589`).
  2. Poortbinding en firewall zijn twee lagen voor hetzelfde doel: valt er één weg, dan houdt de andere stand.
- **Links:** `3f70733`, `606d589` (script) · `d7a30d5` (daemon.json) · `4c5e0d7` (runbook logging) · `c5fbe59` (poortbinding) · ADR-0001

**Laag klaar?** ☑ SSH alleen met sleutel en groep (MGT-01) ☑ nftables `policy drop` op alle drie de VM's ☑ backends alleen via edge01 (SEC-01) ☑ na Docker geen onverwachte listeners (`vm-inventory.md`)

## Week 5 – VPN-baseline

#### 2026-11-17 – Delmar Ramcic – Tailscale op de drie VM's, policy en Split DNS
- **Gedaan:** Tailscale op edge01, media01 en game01 via het installatiescript. Per VM een eigen one-off auth key (1 dag geldig, niet ephemeral, met de tag van de VM), ingevoerd met `read -rs` en daarna `unset`. Drie eigen nodes met `tag:edge`, `tag:media` en `tag:game`, `Expiry disabled`, geen subnetroutes en geen exit nodes (vastgelegd in ADR-0004, 2026-11-19). Policy zonder standaardregel "allow all": `autogroup:member` → `tag:edge:53,80`, `group:mc-players` → `tag:game:25565`, `group:it-admins` → SSH op de drie VM's, met policy-`tests` per identiteit. Testidentiteiten `media-test` en `player-test` naast de beheerders (`tailscale switch`). CoreDNS 1.14.7 op edge01, gebonden op `10.20.27.101` en `100.66.30.11`, met Split DNS voor `pixelpeak.test`. Tests op 2026-11-17: MGT-01 via Tailscale (Finn), DNS-01 rij 1–6, VPN-03 rij 1, VPN-04 rij 1, 5 en 6.
- **Misliep / geleerd:**
  1. VPN-01 rij 1 gaf `Connection refused` omdat Traefik nog niet draaide. "Refused" betekent dat het pad open is (er luistert alleen nog niets), een time-out betekent dat er gefilterd wordt.
  2. Dezelfde naam geeft per ingang een ander adres (lab `10.20.27.101`, tailnet `100.66.30.11`). Tailnet-clients hoeven niets in te stellen; een labclient moet `resolvectl domain <interface> ~pixelpeak.test` instellen (DNS-01 rij 4–6).
  3. Getagde nodes hebben geen key-expiry. Daarom per VM een eigen kortlevende auth key en de key nooit bewaren.
- **Volgende keer:** Minecraft op game01 met whitelist (week 6), daarna de VPN-securityanalyse.
- **Links:** ADR-0004 · `docs/access/tailscale-policy.md` · `edge01/dns/` · tests MGT-01 (Tailscale), DNS-01, VPN-03, VPN-04

#### 2026-11-17 – Finn Van Peteghem – testidentiteiten en MGT-01 via Tailscale
- **Gedaan:** testidentiteiten `media-test` en `player-test` in de policy en als profiel op de laptop (`tailscale switch`); MGT-01 via Tailscale als `admin-finn` (`ssh ppadmin@100.103.158.2` lukt).
- **Misliep / geleerd:** een test met een Tailscale-identiteit bewijst pas iets als de identiteit mee in beeld staat (`tailscale switch --list`). Dat werd een vaste regel voor het bewijs.
- **Links:** `c891f79` · `docs/access/tailscale-policy.md` · test MGT-01

**Laag klaar?** ☑ drie getagde nodes zonder subnetrouter ☑ policy met deny by omission en policy-tests ☑ Split DNS via lab en tailnet (DNS-01)

## Week 6 – Directe game access

#### 2026-11-19 – Delmar Ramcic – Minecraft op game01
- **Gedaan:** Minecraft-server (`itzg/minecraft-server:2026.10.1-java21`, vanilla 1.21.11) in `game01/compose.yml` met `network_mode: host`, zodat poort 25565 via de `input`-chain van nftables loopt en niet via Docker-DNAT. `online-mode` aan, whitelist én `ENFORCE_WHITELIST` aan, RCON uit, maximaal 5 spelers, heap 2 GB, containerlimiet 2,5 GiB en 1,5 CPU, wereld in het volume `mc-data`. Spelernamen komen uit `.env` (`MC_WHITELIST`), niet uit Git. Tests: MC-01 rij 1–5 (lab, Tailscale, join, `down` en `up -d` behoudt wereld en whitelist, `docker stats`: CPU ±12 %, RAM ±1,42 GiB), MC-02 rij 1–2 (media-test time-out, RCON 25575 `Connection refused`) en VPN-02 (playtester bereikt 25565).
- **Misliep / geleerd:**
  1. Versie 1.21.11 gekozen omdat 26.x Java 25 vraagt.
  2. In dit image staat RCON standaard **aan**. Daarom expliciet `ENABLE_RCON: "false"`, en MC-02 rij 2 test het.
  3. `mc-send-to-console` moet met `--user 1000` draaien. Een commando dat binnenkomt terwijl de server nog opstart, geeft `An unexpected error occurred`.
  4. Het testaccount heeft geen Minecraft-licentie. De echte join-test is met een eigen account gedaan dat tijdelijk in `group:mc-players` zat (zie het wijzigingslog in `tailscale-policy.md`).
- **Volgende keer:** padmetingen en de zichtbaarheidstabel voor de VPN-securityanalyse.
- **Links:** `game01/compose.yml` · `docs/access/tailscale-policy.md` (wijzigingslog) · tests MC-01, MC-02, VPN-02, PVE-01 (meting 2)

#### 2026-11-17 – Finn Van Peteghem – CoreDNS en Split DNS
- **Gedaan:** CoreDNS 1.14.7 op edge01 (host-netwerk, read-only config): twee serverblokken voor `pixelpeak.test`, één gebonden op het labadres met `lab.hosts` en één op het tailnet-adres met `tailnet.hosts`. Zo geeft dezelfde naam per ingang het juiste adres (de Split DNS-instelling in de Tailscale-console: zie de entry van Delmar in week 5).
- **Misliep / geleerd:**
  1. **`corefile` vs. `Corefile`.** Het configbestand heette eerst `corefile` (`75efc51`). De container start met `-conf /etc/coredns/Corefile` en Linux is hoofdlettergevoelig, dus CoreDNS vond zijn configuratie niet. Hernoemd naar `Corefile` (`32078b6`). Les: bij een container die niet start eerst `docker compose logs <dienst>` lezen, en bestandsnamen exact overnemen uit de documentatie.
- **Links:** `1652d7b`, `521c4e4`, `8fc34c6`, `9315557`, `75efc51` → `32078b6` · `edge01/dns/` · test DNS-01

**Laag klaar?** ☑ directe toegang via het lab (MC-01 rij 1) en via Tailscale (VPN-02) ☑ whitelist en `online-mode` aan ☑ RCON dicht ☑ wereld blijft behouden na herstart

## Week 7 – VPN-securityanalyse

#### 2026-11-19 – Delmar Ramcic – padmetingen, zichtbaarheid en geen subnetrouter
- **Gedaan:** Padmetingen op twee locaties vastgelegd in `tailscale-policy.md` §5: locatie 1 (Delmar, campus-wifi op 2026-11-17 en een ander netwerk op 2026-11-19) en locatie 2 (Finn, iPhone-hotspot met NetBird, 2026-11-19), met `tailscale status`, `tailscale ping` en `tailscale netcheck`. Verklaring van direct pad versus DERP, NAT-type en latency. Zichtbaarheidstabel (lokaal netwerk, ISP, NetBird, coördinatieserver, DERP, bestemmingsdienst, Authentik). Policy aangescherpt en alle VPN- en MC-tests opnieuw gedraaid (configuratiecontrole 2026-11-19). Keuze voor een eigen node per VM vastgelegd in ADR-0004.
- **Misliep / geleerd:**
  1. Locatie 1 gaf alleen directe paden (18–20 ms), omdat het labadres rechtstreeks bereikbaar was. Daarom volgde een tweede meting op een mobiele hotspot: `MappingVariesByDestIP: true` (moeilijke NAT), eerst DERP (Parijs of Amsterdam, 53–184 ms) en daarna direct via het labadres dankzij NetBird.
  2. Hypothese "de firewall op game01 blokkeert `udp/41641`" is verworpen: de regel staat er (teller 266 pakketten) en `tailscaled` luistert. De echte oorzaak was te weinig pings; na `tailscale ping -c 20` kwam het directe pad.
  3. Op de hotspot lopen de "directe" paden over de labadressen via NetBird (Tailscale binnen NetBird), dus direct is nauwelijks sneller dan DERP. Zonder NetBird verwachten we alleen DERP; dat is nog te verifiëren.
  4. Ook via DERP is het verkeer end-to-end versleuteld (WireGuard): een relay ziet alleen metadata.
  5. Subnetrouter verworpen: de policy werkt per tag en poort, het bron-IP blijft zichtbaar en Minecraft hoeft niet via edge01 (ADR-0004).
- **Volgende keer:** Traefik en de webdiensten via de reverse proxy (week 8).
- **Links:** ADR-0004 · `docs/access/tailscale-policy.md` (§3, §5, §6) · tests VPN-01 tot en met VPN-04

#### 2026-11-19 – Finn Van Peteghem – padmeting locatie 2 en ADR-0004
- **Gedaan:** padmeting vanaf een iPhone-hotspot met NetBird (`tailscale netcheck`, `tailscale ping`): moeilijke NAT (`MappingVariesByDestIP: true`), eerst DERP en daarna een direct pad via het labadres. ADR-0004 uitgeschreven (eigen getagde node per VM, geen subnetrouter).
- **Misliep / geleerd:** NetBird stond nog aan, waardoor het "directe" pad eigenlijk via de labadressen in de NetBird-tunnel liep. Een meting zonder NetBird (alleen DERP verwacht) staat nog open in `tailscale-policy.md` §5.
- **Links:** `55b422b`, `3deb3bd` (ADR-nummer gecorrigeerd) · `docs/access/tailscale-policy.md` §5 · ADR-0004

**Laag klaar?** ☑ padmetingen op twee locaties met verklaring ☑ zichtbaarheidstabel ☑ geen subnetrouter (ADR-0004)

## Week 8 – Diensten via reverse proxy

#### 2026-11-19 – Delmar Ramcic – kaartbackend, backendfilter en foutpoort-oefening
- **Gedaan:** Kaartcontainer op game01 (`nginx:1.28-alpine`, `10.20.27.103:8081`, map `world-map/output` read-only) met een `prerouting`-regel die poort 8081 alleen voor edge01 openlaat. De renderer voor de echte kaart wacht op goedkeuring van de docent. ADR-0005 (Traefik in host-netwerkmodus met file provider, zonder Docker-socket) samen met Finn geschreven. MAP-03 rij 1–2b: `player-test` via Tailscale en een laptop via het lab krijgen een time-out op 8081, edge01 krijgt `200 OK`. ERR-01 (foutpoort-oefening): `join`-backend in `routes.yml` tijdelijk op `:8999`, daarna `504 Gateway Timeout` (±30 s) met `ServiceURL` en `OriginStatus` in `access.log`, en hersteld via `git pull --rebase` naar `200 OK`.
- **Misliep / geleerd:**
  1. Een `504` is een nuttig signaal: de proxy werkt en de backend niet. De accesslog toont per verzoek welke backend (`ServiceURL`) en hoe lang het duurde, dus daar begin je bij een fout.
  2. Een configuratiewijziging op edge01 loopt altijd via commit en `git pull`, nooit rechtstreeks op de VM. Zo staat de herstelde situatie ook in Git.
- **Volgende keer:** Authentik-enrollmentflow en uitnodigingen (week 9, stap 7–8).
- **Links:** ADR-0005 · `game01/compose.yml` · `game01/nftables.conf` · tests MAP-03 (rij 1–2b), ERR-01, PRX-03 · bewijs `prx-504-gateway-timeout.png`, `map-03-game8081.png`

#### 2026-11-19 – Finn Van Peteghem – Traefik, join-pagina en Jellyfin
- **Gedaan:** Traefik v3 op edge01 in host-modus met file provider (ADR-0005): entrypoints `lab` (10.20.27.101:80), `tailnet` (100.66.30.11:80) en `internal` (127.0.0.1:8080, dashboard alleen via SSH-tunnel), accesslog en `secure-headers`. Op media01 de join-pagina (nginx, read-only) en Jellyfin met media read-only, beide gebonden aan `10.20.27.102`. Rechtenvrije testmedia uit de Internet Archive.
- **Misliep / geleerd:**
  1. Traefik antwoordde eerst niet (YAML-fout in `compose.yml`, zie de entry hieronder).
  2. Het eerste afspeelbestand werd **getranscodeerd** ("bitrate exceeds the limit"): via Traefik zag Jellyfin elke client als extern. Opgelost met Traefik als *known proxy* (10.20.27.101) en lab + Tailscale als *LAN networks*; daarna direct play (JEL-01 rij 1a → 1b).
- **Links:** `21cdd3c` (ADR-0005) · `cb0f950`, `3b51ede`, `042cde0`, `07816a1`, `825da7c` (Traefik) · `40b60f5` (Jellyfin + join) · tests PRX-01, PRX-02, WEB-01, WEB-02, JEL-01 (rij 1)

#### 2026-11-19 – Finn – Traefik op edge01: time-out, daarna 504

**Symptoom**
`curl -v -H "Host: join.pixelpeak.test" http://10.20.27.101/` vanaf de laptop bleef hangen bij
`Trying 10.20.27.101:80...` en gaf na 40 s `Connection timed out`.

**Verwacht**
Een HTTP-antwoord van Traefik (502 of 504, want de join-pagina draaide nog niet).

**Onderzoek (in ketenvolgorde)**
1. Hangt het vóór of na de TCP-verbinding? → vóór (`Trying...`): Traefik zelf antwoordt niet.
2. Draait Traefik op edge01? → `sudo docker compose ps traefik` gaf:
   ```
   yaml: construct errors: line 12: mapping key "services" already defined at ...
   ```
   → Compose kon het bestand niet lezen, dus Traefik draaide niet.

**Oorzaak 1**
In `edge01/compose.yml` stond de sleutel `services:` twee keer (CoreDNS en Traefik in aparte blokken). YAML staat dat niet toe.

**Oplossing 1**
Beide diensten onder één `services:` gezet, gecontroleerd met `sudo docker compose config > /dev/null`, daarna `sudo docker compose up -d`.

**Daarna: 504 Gateway Timeout**
Traefik antwoordde nu wel, maar met `504`: de route `join` wees naar `10.20.27.102:8082`, waar de join-pagina nog niet draaide. Dat was het verwachte gedrag (de keten werkt tot Traefik). Na het starten van de join-container op media01 gaf dezelfde `curl` `200 OK` (zie WEB-01; bewijs `docs/evidence/prx-504-gateway-timeout.png`).

**Geleerd**
- Eerst bepalen waar in de keten het misloopt (TCP-verbinding of HTTP-antwoord) en pas dan wijzigen.
- Altijd `docker compose config` vóór `up`: een YAML-fout geeft anders geen duidelijke melding.
- Een 504 is een nuttig signaal: de proxy werkt, de backend niet.

**Laag klaar?** ☑ Traefik routeert join, Jellyfin en Authentik (PRX-01) ☑ backends alleen via edge01 (PRX-02, PRX-03, WEB-02, MAP-03) ☑ foutpad aangetoond en hersteld (ERR-01) ☑ Split DNS naar lab- en tailnet-entrypoint (DNS-01)

## Week 9 – Centrale identiteit

#### 2026-12-03 – Finn – Authentik installeren (week 9, stap 1–6)
- **Gedaan:** Authentik 2026.8.5 met PostgreSQL 16 op media01 via Compose (zonder Redis, zonder docker.sock in de worker, database op intern netwerk). Traefik-route `auth.pixelpeak.test`. Initiële setup, embedded outpost, vijf groepen en testgebruikers aangemaakt. ADR-0006 geschreven.
- **Misliep / geleerd:**
  1. `/if/flow/initial-setup/` gaf "Request has been denied": in 2026.8 start de setup via de hoofd-URL.
  2. `docker stats` toonde de server op 77 % van zijn limiet (786 MiB / 1 GiB) in rust → limiet verhoogd naar 1536m om OOM-herstarts te vermijden.
  3. Bij die wijziging een typfout (`1436m`); opgemerkt doordat `docker stats` 1.402GiB toonde in plaats van 1.5GiB, en met `grep mem_limit` bevestigd.
- **Volgende keer:** enrollmentflow + uitnodigingen (A, stap 7–8), daarna Jellyfin-OIDC (stap 10–13).
- **Links:** ADR-0006 · tests PRX-01, PRX-03, PVE-01

#### 2026-12-03 – Delmar Ramcic – enrollmentflow `pp-enrollment` (week 9, stap 7–8)
- **Gedaan:** Flow `pp-enrollment` (Designation Enrollment, geen authenticatie vereist) gebouwd tussen 13:00 en 13:30: invitation stage (*Continue flow without invitation* uit), prompt stage (username, email, password, password_repeat), user write stage (groep `pp-pending-players`) en user login stage. Uitnodigingen zijn single use en kort geldig (`enrollment-lifecycle.md` §3). Finn testte daarna IAM-03 tot en met IAM-05 met `kandidaat1`.
- **Misliep / geleerd:**
  1. Accounts uit de flow werden **Internal** in plaats van External (bevinding IAM-03). Opgelost op 2026-12-08 om 10:16: user write stage → User type **External** en `kandidaat1` omgezet (zie IAM-06 precondities).
  2. De beveiliging van de flow zit in de invitation stage: met *Continue flow without invitation* uit komt niemand binnen zonder geldige, niet-verlopen uitnodiging (IAM-04).
- **Volgende keer:** cross-test van Jellyfin-SSO (JEL-01 tot en met JEL-06) en IAM-06 samen met Finn.
- **Links:** `docs/access/enrollment-lifecycle.md` · tests IAM-03, IAM-04, IAM-05

#### 2026-12-03 – Finn – Enrollmenttests (IAM-03, IAM-04, IAM-05)
- **Gedaan:** registratie met single-use uitnodiging (`kandidaat1` → `pp-pending-players`), vier weigeringsvarianten (hergebruik, verlopen, geen token, gewijzigd token), pending account zonder beheertoegang. Testuitnodigingen achteraf verwijderd.
- **Misliep / geleerd:**
  1. De `invitation_uuid` in de Authentik-log is het uitnodigingstoken zelf; screenshots daarom redigeren, ook de adresbalk (`?itoken=`).
  2. Een gewijzigd token in een screenshot verraadt het geldige token bijna: de geldige uitnodiging meteen verwijderen.
  3. Nieuwe gebruikers via enrollment worden standaard **Internal**; voor playtesters moet de user write stage op **External**.
  4. "No Applications available" bewijst pas iets als er applicaties bestaan → IAM-05 rij 1 herhalen na Jellyfin-OIDC.
- **Volgende keer:** user write stage op External zetten (afspreken met Delmar, die de flow `pp-enrollment` bouwde op 2026-12-03 tussen 13:00 en 13:30); Jellyfin-OIDC (stap 10–13).
- **Links:** tests IAM-03, IAM-04, IAM-05

#### 2026-12-03 – Finn – Jellyfin-OIDC (week 9, stap 10–13)
- **Gedaan:** Authentik-applicatie `Jellyfin` (slug `jellyfin`) met OAuth2/OpenID-provider (Confidential, strikte redirect-URI `http://jellyfin.pixelpeak.test/sso/OID/redirect/authentik`, scopes openid/profile/email) en binding op `pp-media-users`. SSO-plugin geïnstalleerd (K0lin 5.0.0.0, ADR-0007), provider `authentik` met rol `pp-media-users`, Scheme Override `http`. Loginknop "Log in met PixelPeak SSO" via de login disclaimer. Plugin-repository daarna verwijderd (geen automatische updates).
- **Misliep / geleerd:**
  1. De oorspronkelijke plugin (9p4) is gearchiveerd; er zijn meerdere forks. Keuze vastgelegd in ADR-0007 (goedkeuring docent nog te noteren).
  2. Discovery-test vanuit de container gaf eerst de HTML-404-pagina van Authentik: tikfout in de slug (`jellyfinn`). Een 404 in HTML betekent dat de route tot Authentik werkt maar het pad niet klopt → OpenID Configuration URL kopiëren in plaats van typen.
  3. Eerste `grep` op "Loaded plugin" kwam te vroeg (container nog aan het herstarten); de logs staan in UTC.
  4. Een IT-admin zonder `pp-media-users` wordt door Authentik geweigerd voor Jellyfin: admin van het platform ≠ toegang tot elke dienst.
- **Volgende keer:** cross-test door Delmar (JEL-01..06), daarna IAM-06.
- **Links:** ADR-0007 · tests JEL-01, JEL-02, IAM-05

#### 2026-12-04 – Delmar Ramcic – cross-test Jellyfin-SSO (JEL-01 tot en met JEL-06) en VPN-04
- **Gedaan:** JEL-01 (Authorization Code flow met PKCE S256 en strikte redirect-URI, afspelen als `t-media`), JEL-02 (`t-player` krijgt "Permission denied": groepsbinding op `pp-media-users`), JEL-03 (Jellyfin-logout beëindigt de Authentik-sessie niet), JEL-04 (deactivatie), JEL-05 (uitval van Authentik: nieuwe SSO-login faalt, bestaande sessie blijft werken) en JEL-06 (audit-events *Login*, *Failed login*, *Application authorized*, *Invitation used*). VPN-04: rij 2 (Authentik weigert de playtester) en de SSH-hertest als playtester met de identiteit in beeld.
- **Misliep / geleerd:**
  1. Een gedeactiveerde gebruiker krijgt ook met het juiste wachtwoord `Invalid password`: dezelfde melding als bij een fout wachtwoord, bewust zo (geen account-enumeratie). Het bewijs is dus de status *Active* uit plus een geslaagde login na heractivatie.
  2. Een bestaande Jellyfin-sessie blijft werken na deactivatie; de devices moeten apart worden ingetrokken (JEL-04, IAM-06, risicoregister R8).
  3. Screenshots: ook `state` en `code_challenge` in de adresbalk en in de File-kolom van DevTools zwartmaken, niet alleen in het Headers-paneel.
  4. Het eerste VPN-04-bewijs toonde de identiteit niet. Hertest met `tailscale switch --list` en een controletest naar `edge01:80`, om te bewijzen dat een time-out op SSH niet komt doordat de node offline is (`delmar-1` stond op `idle; offline` in `tailscale status`).
- **Volgende keer:** IAM-06 samen met Finn (goedkeuring en offboarding).
- **Links:** tests JEL-01 tot en met JEL-06, VPN-04 · bewijs `docs/evidence/jel-*.png`, `audit-events.png`, `vpn-04-*.png`

#### 2026-12-08 – Finn + Delmar – IAM-06 goedkeuring en offboarding
- **Gedaan:** volledige levenscyclus van `kandidaat1` (pending → `pp-media-users` → gedeactiveerd) in Authentik en Jellyfin; netwerktoegang van player-test ingetrokken in Tailscale; whitelist-weigering aangetoond (MC-02 rij 3). Taakverdeling: Delmar beheer (Authentik/Jellyfin) + speler, Finn kandidaat + netwerk (Tailscale/whitelist) + bewijs.
- **Misliep / geleerd:**
  1. External-gebruikers hebben geen Authentik-portaal → toegang aantonen met *Check access* i.p.v. de app-lijst.
  2. `mc-send-to-console` geeft geen output; het antwoord staat in `docker logs mc` (in UTC). Een te klein `--since`-venster gaf eerst een lege grep.
  3. Delmar kon als IT-admin niet spelen: de policy weigerde dat bewust (test met `deny tag:game:25565`). Spelen als admin = bewust in `group:mc-players` + test aanpassen.
  4. **Operators omzeilen de whitelist.** Delmar stond via `MC_OPS` in `ops.json`; daardoor was de whitelist voor hem geen laag. Fix: deop + `MC_OPS` leeg, gecontroleerd na herstart.
  5. `MC_WHITELIST` in `.env` zet spelers terug bij een herstart → offboarding moet ook `.env` aanpassen.
  6. Policy-tests in Tailscale moeten mee aangepast worden bij elke offboarding (player-test `accept` → `deny`); dat dwingt bewuste wijzigingen af.
  7. Precondities net vóór de test vastleggen: `kandidaat1` zat tussen 10:23 en 10:39 al in `pp-media-users` (te vroeg toegevoegd); de auditlog toonde precies wanneer en vanaf welk IP.
- **Volgende keer:** screenshots meteen redigeren (e-mailadressen in `tailscale switch --list` en Tailscale-logs, `state` in de statusbalk van de browser).
- **Links:** IAM-05, IAM-06, MC-02; `docs/access/enrollment-lifecycle.md`; `docs/testing/iam-06-stappenplan.md`
  

**Laag klaar?** ☑ Authentik en Jellyfin-OIDC met groepsbinding (JEL-01, JEL-02) ☑ enrollment: uitnodiging, pending, geen rechten (IAM-03, IAM-04, IAM-05) ☑ goedkeuring en offboarding over vier systemen (IAM-06) ☑ extra: logout, deactivatie, IdP-uitval en audit (JEL-03 tot en met JEL-06)

## Week 10 – Identity-aware toegang

#### 2026-12-08 – Finn – stap 1: adminapp
- **Gedaan:** nginx-adminapp op media01 (`10.20.27.102:8083`, read-only, 64 MB, netwerk `apps`); config in `media01/adminapp/default.conf`. De nftables-regel voor backends bevatte 8083 al (alleen edge01).
- **Getest:** edge01 bereikt de app; laptop via lab en tailnet niet (`exit=28`, PRX-03 rij 1c); een vervalste `X-authentik-username` wordt rechtstreeks getoond (voormeting IAM-02).
- **Misliep / geleerd:**
  1. `curl -s` toont bij een time-out niets → altijd `echo "exit=$?"` toevoegen als bewijs (28 = time-out, 7 = geweigerd).
  2. Een app die identiteit uit headers leest, is alleen veilig als enkel de proxy erbij kan én de proxy die headers van clients wegfiltert (`strip-identity`).
- **Volgende keer:** stap 3–6 (proxy providers, bindings, outpost, TOTP).
- **Links:** PRX-03, IAM-02 · `docs/operations/installation-runbook.md` (adminapp)

#### 2026-12-08 – Finn – stap 3–6: proxy providers, bindings, outpost en TOTP
- **Gedaan:** proxy providers `pp-admin` en `pp-map` (forward auth, single application), bindings (`pp-admin` → `pp-it-admins`; `pp-map` → `pp-map-viewers` + `pp-it-admins`), beide aan de embedded outpost gekoppeld. Authorization flow `pp-admin-authorization` met TOTP-validatie voor de adminapp.
- **Getest:** Check access voor vijf combinaties (verwachte Yes/No); outpost vanaf edge01: ping `204`, forward-auth-endpoint `302` naar Authentik voor beide hosts.
- **Misliep / geleerd:**
  1. De eerste forward-auth-test gaf `404`; even later `302`. De embedded outpost laadt nieuwe providers met vertraging → na een wijziging eerst wachten en hertesten.
  2. De TOTP-stage draait alleen bij een nieuwe autorisatie. Met de standaard token validity (`hours=24`) zou een admin maar één keer per dag een code geven → voor `pp-admin` bewust `hours=1`; de kaart houdt `hours=24`.
  3. Check access toont bij een groepsbinding geen reden bij "No" (geen policy die iets meldt): de groep ontbreekt gewoon.
- **Volgende keer:** A · stap 7–8 (Traefik-middlewares en -routers), daarna IAM-01, IAM-02, MAP-01..03.
- **Links:** `docs/operations/installation-runbook.md` (forward auth) · configuratiecontroles in `acceptance-tests.md`

#### 2026-12-08 – Delmar Ramcic – stap 7–8: Traefik-middlewares en -routers voor forward auth
- **Gedaan:** In `edge01/traefik/dynamic/routes.yml` de middlewares `strip-identity` (wist `X-authentik-*` van de client) en `authentik` (forward auth naar `http://10.20.27.102:9000/outpost.goauthentik.io/auth/traefik`, `trustForwardHeader`, vijf headers in `authResponseHeaders`) toegevoegd. Routers `admin` en `map` met `[strip-identity, authentik, secure-headers]` op de entrypoints `lab` en `tailnet`, en per host een outpost-router (`PathPrefix(/outpost.goauthentik.io/)`, `priority: 100`, zonder forward auth) naar de service `authentik`. Service `adminapp` → `10.20.27.102:8083`. De namen `admin.` en `map.` staan in `lab.hosts` en `tailnet.hosts`. Daarna getest: IAM-01 (16:37–16:42), IAM-02 (16:43, spoofing → `302`) en MAP-02 voor `t-player` (16:53).
- **Misliep / geleerd:**
  1. De volgorde van middlewares telt: eerst `strip-identity`, dan `authentik`. Zo bereiken alleen headers uit het antwoord van de outpost de backend.
  2. De outpost-router heeft een hogere prioriteit en **geen** forward-auth-middleware. Anders zou ook het outpostpad zelf weer door forward auth lopen.
  3. IAM-02 had een voormeting nodig: rechtstreeks naar de adminapp (zonder Traefik) wordt een vervalste header gewoon getoond (`Gebruiker: akadmin`). Het is alleen veilig doordat de backend enkel via edge01 bereikbaar is (PRX-03) én Traefik de headers wist.
- **Volgende keer:** samen met Finn de overige tests (MAP-01, MAP-03, FAIL-01, JEL-05) en de open BLOCKED- en DEELS-rijen afronden.
- **Links:** `edge01/traefik/dynamic/routes.yml` · tests IAM-01, IAM-02, MAP-02 · risicoregister R7

#### 2026-12-08 – Finn + Delmar – tests IAM-01, IAM-02, MAP-01..03
- **Gedaan:** adminapp en kaart getest via de echte routes (Delmar: IAM-01, IAM-02, MAP-02 `t-player`; Finn: MAP-01, MAP-02 `t-media`/`t-pending`, MAP-03).
- **Misliep / geleerd:**
  1. De kaart gaf `403 Forbidden` terwijl `index.html` op de host stond: de container zag een lege map (verouderde bind-mount). `--force-recreate map` loste het op. Les: bij een 403 eerst rechtstreeks vanaf edge01 testen (Traefik uitsluiten) en dan ín de container kijken.
  2. Eerst leek forward auth te ontbreken (geen loginscherm), maar de browser had al een Authentik-sessie van een IT-admin. Een `curl` zonder cookies (302) gaf uitsluitsel. Les: identiteitstests altijd in een nieuw incognitovenster.
  3. De kaart-placeholder was een kopie van de join-pagina → misleidend bewijs; vervangen door een duidelijke placeholder.
  4. Het Authentik-event *Application authorized* bewijst wie de kaart opende; een screenshot van de pagina zelf toont dat niet.
- **Open:** IAM-05 rij 5 (admin als `t-pending`); FAIL-01 (samen); renderer voor de echte kaart (goedkeuring docent); `mc` op game01 heeft geen compose-label (`working_dir` leeg) → nagaan of Minecraft via `docker compose` draait.
- **Links:** IAM-01, IAM-02, MAP-01..03, SEC-02 · bewijs `docs/evidence/week10/`

#### 2026-12-08 – Delmar + Finn – FAIL-01 en JEL-05 (uitval Authentik)
- **Gedaan:** Authentik-server gestopt; admin en kaart via Traefik gaven `500` zonder inhoud, de join-pagina bleef `200`. Jellyfin-SSO faalde, break-glass `pp-breakglass` werkte; na herstart lukte SSO weer.
- **Geleerd:** forward auth faalt veilig (fail closed): zonder outpost geen toegang, geen terugval naar open. Een screenshot van een Jellyfin-startpagina toont niet wie er ingelogd is; volgende keer de gebruiker (profielmenu) of het Authentik-event mee in beeld nemen.
- **Links:** FAIL-01, JEL-05 · risicoregister R4

#### 2026-12-08 – Finn – afronding week 10: open BLOCKED/DEELS-rijen
- **Gedaan:** SEC-02 rij 3 (`t-player` geweigerd op admin, 17:52); SEC-01 rij 6–7 en PRX-01 (admin en kaart als gast via lab-entrypoint en tailnet: `302` naar Authentik); VPN-01 rij 4 gekoppeld aan JEL-01 rij 2 (SSO-login via Tailscale); PVE-01 meting 5 op de Proxmox-host (18:04).
- **Geleerd:** de host gebruikt 12 van 14 GiB RAM terwijl de VM's samen 10,5 GB krijgen: Proxmox en de ZFS-cache nemen de rest. Zonder swap is 2,4 GiB beschikbaar de echte marge → geen ruimte om VM's te vergroten zonder het budget te herzien.
- **Links:** SEC-01, SEC-02, PRX-01, VPN-01, PVE-01 · risicoregister R1

**Laag klaar?** ☑ alle minimale tests van week 10 (IAM-01, IAM-02, IAM-05, MAP-01..03, FAIL-01) PASS ☑ geen BLOCKED- of DEELS-rijen meer in `acceptance-tests.md`

## Week 11 – Finale integratie

#### 2026-12-09 – Finn – incidentrapport INC-01
- **Gedaan:** `docs/operations/incident-report.md` geschreven over IAM-06 bevinding B (operator omzeilt de whitelist): symptoom, verwachte werking, hypothesen in ketenvolgorde, logs, root cause (commit `6fceb24`), herstel, postchecks, preventie en opvolging. Commentaar in `game01/compose.yml` en controle van `ops.json` in de offboarding-checklist toegevoegd.
- **Geleerd:** het incident zat over vijf lagen (ACL, host, deployment, applicatie, proces) en bleef 20 dagen verborgen doordat de ACL het maskeerde.
- **Volgende keer:** opvolgactie O1 (`OPS` uit compose halen, Delmar).
- **Links:** INC-01 · IAM-06 · MC-02 rij 3 · risicoregister R6

#### 2026-12-09 – Finn – procesdossier afgewerkt
- **Gedaan:** overzicht per laag toegevoegd (bouwvolgorde, ADR, kerncommits, tests, klaar-controle), week 1 opgeschoond, eigen entries voor week 2–8 aangevuld met commits, bronnenlijst uitgebreid, AI-gebruik en reflectie toegevoegd.
- **Geleerd:** door het logboek pas achteraf aan te vullen, moesten details uit commits en testdata gereconstrueerd worden. Een entry van drie regels direct na elke sessie had dat werk bespaard.
- **Links:** `docs/process-log.md`

**Laag klaar?** ☑ incidentrapport met alle negen onderdelen (INC-01) ☑ procesdossier per laag ☐ 28/28 tests met context en bewijs ☐ bijdragenota's ☐ slotantwoord ☐ secret-scan schoon ☐ Git-tag `week-11`

## Belangrijkste ontwerpkeuzes

| ADR | Beslissing | Week |
| --- | --- | --- |
| ADR-0001 | basistooling en werkwijze (Git + review, Debian 13, Docker Compose, nftables) | 1 |
| ADR-0002 | securityzones logisch afdwingen (nftables, ACL, Authentik) in plaats van VLAN's | 3 |
| ADR-0003 | SSH-accounts en sleutelbeheer | 4 |
| ADR-0004 | geen subnetrouter: elke VM een eigen getagde Tailscale-node | 5 |
| ADR-0005 | Traefik in host-netwerkmodus met file provider | 8 |
| ADR-0006 | Authentik afgeslankt (geen Redis, geen docker.sock, interne database) | 9 |
| ADR-0007 | Jellyfin SSO-plugin: K0lin-fork 5.0.0.0 | 9 |

## Gebruikte bronnen

| Bron | Waarvoor gebruikt |
| --- | --- |
| Opdrachttekst (§5.2, §5.3, §6.2 tot en met §6.6, hoofdstuk 9) | grenzen en eisen: labnetwerk, zones, Tailscale, Traefik, Authentik |
| Docker docs – Install Docker Engine on Debian | `scripts/install-docker.sh`, ADR-0001 |
| Tailscale-documentatie (subnet routers, tags, ACL-policy) | ADR-0004, `tailscale-policy.md` |
| Traefik v3-documentatie (entrypoints, file provider, API en dashboard) | ADR-0005 |
| Officiële Authentik Docker Compose (versie 2026.8) en release notes 2025.10 | ADR-0006 |
| Internet Archive, collectie `pdcartooncollection` | rechtenvrije testmedia voor Jellyfin |
| nftables-wiki (netfilter.org) en Docker docs "Packet filtering and firewalls" | prerouting-chain met prioriteit -150 vóór Docker-DNAT (R3, SEC-01) |
| OpenSSH-manpage `sshd_config` | SSH-hardening, controle met `sshd -T` (ADR-0003, MGT-01) |
| Tailscale-documentatie (policy-`tests`, Split DNS, `tailscale netcheck`, DERP) | policy-tests, Split DNS, padmetingen (`tailscale-policy.md` §5) |
| CoreDNS-documentatie (plugins `bind`, `hosts`, `log`) | Split-horizon DNS op edge01 |
| Documentatie `itzg/minecraft-server` en Minecraft-wiki (`server.properties`, whitelist, operators) | Minecraft-config, RCON uit, gedrag van ops bij de whitelist (INC-01) |
| Jellyfin-documentatie (networking, known proxies) | direct play via Traefik (JEL-01) |
| GitHub-repository van de SSO-plugin (K0lin-fork) | installatie en configuratie OIDC-plugin (ADR-0007) |
| Authentik-documentatie (enrollment, invitations, OAuth2-provider, proxy provider/forward auth, Traefik-integratie, authenticator validation stage) | week 9–10: enrollment, Jellyfin-OIDC, forward auth, TOTP |
| Claude (Anthropic), AI-assistent | zie "AI-gebruik" hieronder |

## AI-gebruik

We gebruikten Claude (Anthropic) als hulpmiddel bij:
- **Stappenplannen en commando's** per week (wat op welke machine uitvoeren), daarna door ons zelf uitgevoerd op de VM's en in de consoles.
- **Foutzoeken:** meedenken over hypothesen in ketenvolgorde (bv. Jellyfin-discovery-404, kaart-403, INC-01).
- **Documentatie:** omzetten van onze terminaloutput en screenshots naar testtabellen, runbook en procesdossier; controle van de repo (bewijslinks, tabellen, regeleinden, secrets) met `scripts/check-repo.sh`; redigeren van screenshots.

Afspraken: wachtwoorden, tokens, uitnodigingslinks en TOTP-gegevens zijn nooit met de AI gedeeld. Elke test is door ons uitgevoerd; de resultaten in dit dossier komen uit onze eigen output en screenshots. Voorstellen zijn nagekeken voor ze in Git kwamen, en waar de AI fout zat (bv. een verkeerd ADR-nummer, een kapotte tabel, verkeerd geplaatste redactie op een screenshot), is dat gecorrigeerd.

## Reflectie

> Ontwerp door Finn, nog na te lezen en aan te vullen door Delmar.

- **Wat ging goed:**
  - Elke laag eerst bouwen en dan pas de volgende: fouten bleven klein en lokaal, en de negatieve tests van de vorige laag konden telkens opnieuw gedraaid worden.
  - Testen buiten het eigen spoor (cross-tests): Delmar testte Jellyfin-SSO, Finn de Minecraft-whitelist. Zo kwamen fouten boven die de bouwer zelf niet zag (bevindingen IAM-03 en IAM-06).
  - Policy-tests in Tailscale en `check-repo.sh` dwongen bewuste wijzigingen af en vingen fouten op vóór ze live of in Git stonden.
- **Wat zouden we anders doen:**
  - Het procesdossier direct na elke sessie bijhouden: week 2–8 moesten achteraf gereconstrueerd worden.
  - Elke negatieve test volledig uitvoeren, met de echte poging en de foutmelding als bewijs. MC-02 rij 3 bleef in november bij de voorbereiding en daardoor zat INC-01 20 dagen in de omgeving.
  - Screenshots meteen redigeren en de bestanden meteen bewaren: een deel van het bewijs van week 9 moest opnieuw gemaakt worden.
  - `git pull` vóór elk werk en nooit committen vanaf een VM (`a5df8a0` kwam van `ppadmin`).
- **Grootste les:** defense in depth werkt alleen als je elke laag apart test terwijl de andere openstaat. Netwerk (Tailscale, nftables), proxy (Traefik), identiteit (Authentik) en applicatie (whitelist, Jellyfin-sessies) beschermen elk iets anders, en een fout in één laag blijft onzichtbaar zolang een andere laag het afdekt.
