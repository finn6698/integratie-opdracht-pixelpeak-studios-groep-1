# Acceptatietests – PixelPeak Studios

> **Conventies**
> - Identiteiten staan als pseudoniem: `admin-delmar`, `admin-finn`, `media-test`, `player-test`, `owner` (zie `docs/access/tailscale-policy.md`). Geen e-mailadressen in Git.
> - Labadressen: edge01 10.20.27.101, media01 10.20.27.102, game01 10.20.27.103.
>   Tailscale: edge01 100.66.30.11, media01 100.103.158.2, game01 100.111.224.124.
> - Status: **PASS**, **FAIL**, **BLOCKED** (nog niet uitvoerbaar), **DEELS** (deel uitgevoerd, rest open).
> - Bewijs: geredigeerde terminaluitvoer in dit document; screenshots in `../evidence/`.

## Overzicht

| ID | Minimale test (opdracht) | Status | Laatst getest |
| --- | --- | --- | --- |
| PVE-01 | VM's samen binnen CPU-, RAM- en diskbudget | DEELS (meting na alle diensten open) | 2026-11-19 |
| SEC-01 | Guest bereikt geen interne of managementzone | PASS (netwerk); webdeel na week 9 | 2026-11-16 |
| SEC-02 | Staff of playtester bereikt geen beheerinterface | DEELS (SSH ok; adminapp week 10) | 2026-11-19 |
| MGT-01 | IT-beheerder bereikt de VM via SSH | PASS | 2026-11-17 |
| VPN-01 | media-user bereikt Jellyfin extern via Traefik over Tailscale, nog altijd via Authentik | DEELS (Jellyfin via Traefik ok; Authentik week 9) | 2026-11-19 |
| VPN-02 | playtester bereikt game01 op TCP/25565 via Tailscale | PASS | 2026-11-19 |
| VPN-03 | media-only gebruiker bereikt Minecraft niet | PASS | 2026-11-19 |
| VPN-04 | playtester bereikt proxy, Authentik weigert Jellyfin; SSH weigert zonder account en sleutel | PASS | 2026-12-04 |
| DNS-01 | Jellyfin, kaart en Minecraft via Split DNS | PASS | 2026-11-17 |
| PRX-01 | Traefik routeert Jellyfin, Authentik, admin, uitnodiging en kaart | DEELS (join + Jellyfin ok; auth, admin, map open) | 2026-11-19 |
| PRX-02 | Jellyfin-poort 8096 niet rechtstreeks bereikbaar | PASS | 2026-11-19 |
| PRX-03 | database-, uitnodigings-, kaartbackend en dashboard niet breed bereikbaar | DEELS (8082, 5432, 9000 ok; kaart 8081 lab en dashboard open) | 2026-12-03 |
| WEB-01 | uitnodigingspagina zonder login, lokaal en via Tailscale | PASS | 2026-11-19 |
| WEB-02 | uitnodigingspagina op media01, alleen edge01 bereikt de backend | PASS | 2026-11-19 |
| JEL-01 | toegelaten gebruiker meldt aan via OIDC en speelt testbestand af | PASS | 2026-12-04 |
| JEL-02 | playtester zonder mediagroep krijgt geen Jellyfin-toegang | PASS | 2026-12-04 |
| JEL-03 | extra: Jellyfin-logout beëindigt de Authentik-sessie niet (bekend gedrag) | PASS (gedrag vastgelegd) | 2026-12-04 |
| JEL-04 | extra: deactivatie blokkeert nieuwe login; bestaande Jellyfin-sessie blijft | DEELS (devices intrekken open) | 2026-12-04 |
| JEL-05 | extra: IdP-uitval: nieuwe login faalt, bestaande sessie werkt | DEELS (break-glass en SSO-herstel open) | 2026-12-04 |
| JEL-06 | extra: audit-events in Authentik | PASS | 2026-12-04 |
| IAM-01 | adminapp vereist IT-groep en TOTP | BLOCKED (week 10) | – |
| IAM-02 | aangeleverde identity-header omzeilt forward auth niet | BLOCKED (week 10) | – |
| IAM-03 | geldige uitnodiging maakt account in `pp-pending-players` | PASS (bevinding: type Internal) | 2026-12-03 |
| IAM-04 | ongeldige, verlopen of hergebruikte uitnodiging geweigerd | PASS | 2026-12-03 |
| IAM-05 | pending account krijgt geen rechten | DEELS (rij 1–4 PASS; rij 5 kaart/admin na week 10) | 2026-12-08 |
| IAM-06 | goedkeuring en offboarding wijzigen alleen bedoelde rechten | PASS (3 bevindingen, opgelost) | 2026-12-08 |
| MAP-01 | `pp-map-viewers` ziet de kaart via Traefik | BLOCKED (week 10) | – |
| MAP-02 | aangemelde gebruiker zonder `pp-map-viewers` geweigerd | BLOCKED (week 10) | – |
| MAP-03 | kaartbackend niet rechtstreeks bereikbaar, vertrouwt geen identity-header | DEELS (Tailscale-pad ok) | 2026-11-19 |
| FAIL-01 | veilig gedrag bij IdP/outpost-uitval; join-pagina blijft werken | BLOCKED (week 10) | – |
| MC-01 | toegelaten, gewhiteliste playtester kan joinen | PASS | 2026-11-19 |
| MC-02 | niet-toegelaten externe gebruiker bereikt Minecraft niet; RCON dicht | PASS | 2026-12-08 |

---

## PVE-01 – Resourcebudget Proxmox

| Meting | Datum | Situatie | Resultaat | Status |
| --- | --- | --- | --- | --- |
| 1 | 2026-11-12 11:20 | 3 VM's aan, nog geen diensten | RAM 8,37 / 14,5 GiB (58 %), CPU ±4 %, root-FS 4,7 G / 64 G, local-zfs 7,2 / 66,3 GiB | PASS |
| 2 | 2026-11-19 | Minecraft-container op game01 actief | `mc`: CPU ±12 %, RAM ±1,42 GiB van limiet 2,5 GiB | PASS |
| 3 | 2026-12-03 | media01: Authentik + PostgreSQL + Jellyfin + join actief, in rust (Minecraft-sessie liep op game01) | server 786 MiB / 1 GiB (77 %), worker 306 MiB / 768 MiB (40 %), db 81 MiB / 512 MiB (16 %), jellyfin 280 MiB / 1,5 GiB (18 %), join 9 MiB / 64 MiB (14 %) | PASS, maar server-limiet te krap → verhoogd naar 1536m |
| 4 | 2026-12-03 | na verhoging limiet server | server `... / 1.5GiB` (in te vullen na 5 min draaien) | in te vullen |

**Ruwe uitvoer meting 1**
```
Thu Nov 12 11:20:57 AM CET 2026

Filesystem        Size  Used Avail Use% Mounted on
rpool/ROOT/pve-1   64G  4.7G   60G   8% /

Name             Type     Status     Total (KiB)      Used (KiB) Available (KiB)        %
local             dir     active        62652544          774784        61877760    1.24%
local-zfs     zfspool     active        69469464         7591624        61877840   10.93%
```
Bewijs meting 2: `../evidence/game01-docker-stats.png`

**Interpretatie:** nulmeting met ruim voldoende RAM en schijf vrij. Meting 3 na week 9–10 vergelijkt met deze nulmeting.

**Ruwe uitvoer meting 3:**
```
CONTAINER ID   NAME               CPU %     MEM USAGE / LIMIT   MEM %
4c455792f52e   authentik-server   2.62%     786.1MiB / 1GiB     76.77%
8f2221945265   authentik-worker   0.46%     305.5MiB / 768MiB   39.78%
f2bb2fb3a161   authentik-db       0.00%     80.83MiB / 512MiB   15.79%
73d7c80eb430   join               0.00%     8.723MiB / 64MiB    13.63%
4c15bfa40e4c   jellyfin           0.32%     279.6MiB / 1.5GiB   18.20%
```

---

## SEC-01 – Guest bereikt geen interne of managementzone

- **Uitvoerders:** Delmar
- **Precondities:** nftables actief op de drie VM's; bron buiten `ADMIN_IPS`

| # | Datum | Bron | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-12 | edge01 (geen admin-bron) | `nc -vz -w3 10.20.27.102 22` | time-out | `timed out: Operation now in progress` | PASS |
| 2 | 2026-11-12 | edge01 | `nc -vz -w3 10.20.27.103 22` | time-out | `timed out: Operation now in progress` | PASS |
| 3 | 2026-11-12 | media01 | `nc -vz -w3 10.20.27.101 22` | time-out | `Connection timed out` | PASS |
| 4 | 2026-11-16 | laptop Delmar (lab) | `curl -I --max-time 3 http://10.20.27.102:8082` | time-out | `curl: (28) Connection timed out after 3002 milliseconds` | PASS |
| 5 | 2026-11-16 | media01 zelf | `curl -I http://10.20.27.102:8082` | 200 (controle: dienst draait) | `HTTP/1.1 200 OK` | PASS |

**Interpretatie:** SSH-management is alleen bereikbaar vanaf `ADMIN_IPS` en via Tailscale voor `group:it-admins`; zelfs de VM's onderling niet. Een backendpoort is niet bereikbaar voor een gewone labclient, terwijl de dienst wel draait (rij 5).
**Open:** guest zonder Authentik-account op `admin.` en `map.` → week 10.

---

## SEC-02 – Staff of playtester bereikt geen beheerinterface

| # | Datum | Identiteit | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-19 | `player-test` | `nc -vz -w3 100.111.224.124 22` en `nc -vz -w3 100.103.158.2 22` | time-out | beide `Ncat: TIMEOUT.` | PASS |
| 2 | – | `media-test` | `admin.pixelpeak.test` openen | Authentik weigert | – | BLOCKED (week 10) |

Bewijs rij 1: `../evidence/vpn-04-playtester-ssh.png`

---

## MGT-01 – IT-beheerder bereikt de VM via SSH

- **Precondities:** `sshd -T` toont op de drie VM's `permitrootlogin no`, `passwordauthentication no`, `kbdinteractiveauthentication no`, `allowgroups sshadmins`

**Via het lab** (Delmar, 2026-11-12, vanaf 10.21.2.100 in `ADMIN_IPS`)

| VM | Met sleutel | Zonder sleutel (`-o PubkeyAuthentication=no`) | Als root | Status |
| --- | --- | --- | --- | --- |
| edge01 | login lukt | `Permission denied (publickey)` | `Permission denied (publickey)` | PASS |
| media01 | login lukt | `Permission denied (publickey)` | `Permission denied (publickey)` | PASS |
| game01 | login lukt | `Permission denied (publickey)` | `Permission denied (publickey)` | PASS |

**Via Tailscale** (Finn, 2026-11-17, identiteit `admin-finn`)

| Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- |
| `ssh -i ~/.ssh/id_ed25519_pixelpeak ppadmin@100.103.158.2` | login lukt | `ppadmin@media01:~$` | PASS |

---

## VPN-01 – media-user bereikt Jellyfin via Traefik over Tailscale, nog altijd via Authentik

- **Identiteit:** `media-test` (niet in `group:mc-players`)

| # | Datum | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-19 | `nc -vz -w3 100.66.30.11 80` | pad open | `Connection refused.` (vóór Traefik draaide) | PASS (netwerk) |
| 2 | 2026-11-19 | `nc -vz -w3 100.103.158.2 8096` | time-out | `Ncat: TIMEOUT.` | PASS |
| 3 | 2026-11-19 | `curl -sI http://jellyfin.pixelpeak.test/` | antwoord van Jellyfin via Traefik | `302 Found`, `Location: web/`, `Server: Kestrel` + Traefik-headers | PASS |
| 4 | – | Jellyfin-login | doorverwezen naar Authentik | – | BLOCKED (week 9) |

```
# rij 3 – media-test actief
$ curl -sI http://jellyfin.pixelpeak.test/
HTTP/1.1 302 Found
Location: web/
Referrer-Policy: same-origin
Server: Kestrel
X-Content-Type-Options: nosniff
X-Frame-Options: SAMEORIGIN
```
Bewijs: `../evidence/VPN-01-nc-edge80.png`, `../evidence/VPN-01-nc-media8096.png`

**Interpretatie rij 3:** de naam lost via Split DNS op naar het tailnet-entrypoint, Traefik routeert naar Jellyfin (`Server: Kestrel` is de webserver van Jellyfin) en voegt de security headers toe. De media-user bereikt Jellyfin dus alleen via Traefik (rechtstreeks 8096: time-out, rij 2). Rij 4 moet nog tonen dat Authentik daarna de login afdwingt.

---

## VPN-02 – Playtester bereikt game01 op TCP/25565 via Tailscale

- **Identiteit:** `player-test` (lid van `group:mc-players`)

| # | Datum | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-19 | `nc -vz -w3 100.111.224.124 25565` | verbonden | `Ncat: Connected to 100.111.224.124:25565.` | PASS |
| 2 | 2026-11-19 | Minecraft-client → `minecraft.pixelpeak.test` | binnen | verbinding en login lukken | PASS |

Bewijs: `../evidence/mc-02-tailscale-nc.png`, `../evidence/vpn-02-mc-access.png`
**Opmerking:** de echte login (rij 2) gebeurde met een eigen account dat tijdelijk in `group:mc-players` zat, omdat het testaccount geen Minecraft-licentie heeft (zie wijzigingslog in `tailscale-policy.md`).

---

## VPN-03 – Media-only gebruiker bereikt Minecraft niet

- **Identiteit:** `media-test`

| # | Datum | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-17 | `nc -vz -w3 100.111.224.124 25565` (Minecraft nog niet actief) | time-out | `Ncat: TIMEOUT.` | PASS |
| 2 | 2026-11-19 | idem, Minecraft actief | time-out | `Ncat: TIMEOUT.` | PASS |

```
$ tailscale switch --list
...  media-test*
$ nc -vz -w3 100.111.224.124 25565
Ncat: TIMEOUT.
```
Bewijs: `../evidence/vpn-03-nc-game25565.png`

**Interpretatie:** de server draait en is bereikbaar voor de playtester (VPN-02), maar de Tailscale-ACL laat de media-user niet door (deny by omission).

---

## VPN-04 – Gelaagde toegang voor een playtester

**Doel:** de playtester bereikt de proxy, maar krijgt geen Jellyfin-toegang en geen SSH; elke laag weigert zelfstandig.

| # | Datum | Laag | Identiteit | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-17 | Tailscale-ACL → edge01 | `player-test` | `nc -vz -w3 100.66.30.11 80` | pad open | `Connection refused` (vóór Traefik) | PASS |
| 1b | 2026-11-19 | Tailscale-ACL → Traefik | `player-test` | `nc -vz -w3 100.66.30.11 80` en `curl -sI http://join.pixelpeak.test/` | verbonden, 200 | `Connected to 100.66.30.11:80`, `200 OK` (ETag `6afefe02-eab`) | PASS |
| 2 | 2026-12-04 | Authentik → Jellyfin | `t-player` (Authentik-account van de playtester) | `jellyfin.pixelpeak.test` openen via SSO | "Permission denied" | "Permission denied – Request has been denied." | PASS |
| 3 | 2026-11-19 | Tailscale-ACL → SSH | `player-test` | `nc -vz -w3` naar 22 op game01 en media01 | time-out | beide `Ncat: TIMEOUT.` | PASS |
| 3b | 2026-12-04 | Tailscale-ACL → SSH (hertest met identiteit in beeld) | `player-test` | `tailscale switch --list`, `nc -vz -w3 100.66.30.11 80` (controle), `nc -vz -w3` naar 22 op game01 en media01 | controle verbonden; beide SSH-poorten time-out | `Connected` (80); beide `Ncat: TIMEOUT.` | PASS |
| 4 | 2026-11-19 | Tailscale-ACL → backends | `player-test` | `nc -vz -w3 100.103.158.2 8096`, `nc -vz -w3 100.111.224.124 8081` | time-out | beide `Ncat: TIMEOUT.` | PASS |
| 5 | 2026-11-17 | sshd → sleutel vereist | `admin-finn` | `ssh ppadmin@100.103.158.2` zonder `-i` | `Permission denied (publickey)` | idem | PASS |
| 6 | 2026-11-17 | sshd → met sleutel (controle) | `admin-finn` | `ssh -i ~/.ssh/id_ed25519_pixelpeak ppadmin@100.103.158.2` | login lukt | `ppadmin@media01:~$` | PASS |

**Bewijs (geredigeerd)**
```
# rij 1 en 3 – player-test actief
$ tailscale switch --list
...  player-test*
$ nc -vz -w3 100.66.30.11 80
Ncat: Connection refused.
$ nc -vz -w3 100.103.158.2 22
Ncat: TIMEOUT.

# rij 3b – player-test actief (2026-12-04)
$ tailscale switch --list
...  player-test*
$ nc -vz -w3 100.66.30.11 80
Ncat: Connected to 100.66.30.11:80.
$ nc -vz -w3 100.111.224.124 22
Ncat: TIMEOUT.
$ nc -vz -w3 100.103.158.2 22
Ncat: TIMEOUT.

# rij 5 – admin-finn, zonder sleutel
$ ssh ppadmin@100.103.158.2
This host key is known by the following other names/addresses:
    ~/.ssh/known_hosts:19: 10.20.27.102
ppadmin@100.103.158.2: Permission denied (publickey).
```
Bewijs rij 2: `../evidence/jel-02-permission-denied.png` (`state` en `code_challenge` in de adresbalk zwartgemaakt)
Extra bewijs: `../evidence/vpn-04-playtester-ssh.png` (versie 2026-12-04, met `tailscale switch --list` en `tailscale status`), `../evidence/vpn-04-playtester-backends.png`

**Interpretatie:** tailnet-lidmaatschap geeft de playtester alleen het pad naar Traefik en Minecraft. SSH is een aparte laag (sleutel + `sshadmins`). Rij 2 toont dat netwerktoegang tot de proxy geen applicatietoegang geeft: Authentik weigert `t-player` voor Jellyfin. In `tailscale status` van `player-test` staat `media01` niet eens in de lijst.
```
# rij 1b – player-test actief, Traefik draait
$ nc -vz -w3 100.66.30.11 80
Ncat: Connected to 100.66.30.11:80.
$ curl -sI http://join.pixelpeak.test/
HTTP/1.1 200 OK
Etag: "6afefe02-eab"
Server: nginx/1.30.6
```

---

## DNS-01 – Jellyfin, wereldkaart en Minecraft via Split DNS

- **Datum / uitvoerder:** 2026-11-17 / Finn
- **Precondities:** CoreDNS 1.14.7 op edge01 (bind op 10.20.27.101 en 100.66.30.11); Split DNS `pixelpeak.test` → 100.66.30.11

| # | Ingang | Client | Naam | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Tailscale | laptop, `admin-finn` | jellyfin.pixelpeak.test | 100.66.30.11 | 100.66.30.11 | PASS |
| 2 | Tailscale | idem | map.pixelpeak.test | 100.66.30.11 | 100.66.30.11 | PASS |
| 3 | Tailscale | idem | minecraft.pixelpeak.test | 100.111.224.124 | 100.111.224.124 | PASS |
| 4 | Lab | laptop, Tailscale uit, `resolvectl domain wlo1 ~pixelpeak.test` | jellyfin.pixelpeak.test | 10.20.27.101 | 10.20.27.101 | PASS |
| 5 | Lab | idem | map.pixelpeak.test | 10.20.27.101 | 10.20.27.101 | PASS |
| 6 | Lab | idem | minecraft.pixelpeak.test | 10.20.27.103 | 10.20.27.103 | PASS |

```
# Tailscale aan – zonder @, dus via Split DNS
$ dig jellyfin.pixelpeak.test +short
100.66.30.11
$ dig minecraft.pixelpeak.test +short
100.111.224.124

# Tailscale uit – labclient
$ sudo resolvectl dns wlo1 10.20.27.101
$ sudo resolvectl domain wlo1 '~pixelpeak.test'
$ dig jellyfin.pixelpeak.test +short
10.20.27.101
$ dig minecraft.pixelpeak.test +short
10.20.27.103
$ dig map.pixelpeak.test +short
10.20.27.101

# CoreDNS-log op edge01 (vragen van de laptop via Tailscale)
[INFO] 100.75.153.112:39508 - "A IN jellyfin.pixelpeak.test." NOERROR
[INFO] 100.75.153.112:38996 - "A IN minecraft.pixelpeak.test." NOERROR
```

**Interpretatie:** dezelfde naam geeft per ingang een ander adres; webverkeer via Tailscale gaat naar het tailnet-entrypoint van Traefik, via het lab naar het lab-entrypoint. Tailnet-clients hoeven niets in te stellen.

---

## PRX-01 – Traefik routeert correct

- **Datum / uitvoerder:** 2026-11-19 / Finn

| Route | Lab | Tailscale | Status |
| --- | --- | --- | --- |
| join.pixelpeak.test | 200 | 200 | PASS |
| jellyfin.pixelpeak.test | setup-wizard bereikbaar | `302 Found` → `web/` (Kestrel), als `media-test` | PASS |
| auth.pixelpeak.test | `302` → `/flows/-/default/authentication/?next=/` (`X-Powered-By: authentik`, Traefik-headers) | – | PASS (lab) |
| admin.pixelpeak.test | – | – | BLOCKED (week 10) |
| map.pixelpeak.test | – | – | BLOCKED (kaart week 8, forward auth week 10) |

**auth.pixelpeak.test (2026-12-03, laptop):**
```
$ curl -sI http://auth.pixelpeak.test/
HTTP/1.1 302 Found
Location: /flows/-/default/authentication/?next=/
Referrer-Policy: same-origin
Server: uvicorn
X-Content-Type-Options: nosniff
X-Frame-Options: SAMEORIGIN
X-Powered-By: authentik
```

Zie WEB-01 voor de volledige uitvoer van de join-route.

---

## PRX-02 – Jellyfin-poort 8096 niet rechtstreeks bereikbaar

| # | Datum | Bron | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-19 | laptop (lab) | `nc -vz -w3 10.20.27.102 8096` | time-out | `Ncat: TIMEOUT.` | PASS |
| 2 | 2026-11-19 | laptop, `media-test` (Tailscale) | `nc -vz -w3 100.103.158.2 8096` | time-out | `Ncat: TIMEOUT.` | PASS |

**Interpretatie:** 8096 is gebonden aan 10.20.27.102 en de nftables-chain `backends` laat alleen 10.20.27.101 door; via Tailscale blokkeert de ACL. Jellyfin is alleen bereikbaar via `jellyfin.pixelpeak.test`.

---

## PRX-03 – Database, backends en dashboard niet breed bereikbaar

| # | Datum | Doel | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-19 | join-backend 8082 | `nc -vz -w3 10.20.27.102 8082` vanaf laptop | time-out | `Ncat: TIMEOUT.` | PASS |
| 1b | 2026-11-19 | media01-backends 9000 en 8083 | `nc -vz -w3 10.20.27.102 9000` en `nc -vz -w3 10.20.27.102 8083` vanaf laptop | time-out | beide `Ncat: TIMEOUT.` | PASS |
| 2 | 2026-12-03 | PostgreSQL 5432 | `sudo ss -tlnp \| grep 5432` op media01; `docker network inspect media01_authentik-db` | geen listener; netwerk intern | geen uitvoer; `"Internal": true`; Jellyfin alleen op `media01_apps` | PASS |
| 2b | 2026-12-03 | Authentik 9000 | `nc -vz -w3 10.20.27.102 9000` vanaf laptop | time-out | `Ncat: TIMEOUT.` | PASS |
| 2c | 2026-12-03 | Authentik-worker zonder docker.sock | `sudo docker inspect authentik-worker --format '{{json .Mounts}}'` op media01 | geen docker.sock | `[]` | PASS |
| 3 | 2026-11-19 | kaartbackend 8081 (lab) | `nc -vz -w3 10.20.27.103 8081` vanaf laptop | time-out | `Ncat: TIMEOUT.` | PASS |
| 4 | 2026-11-19 | Traefik-dashboard | `curl -sI --max-time 3 http://10.20.27.101:8080/` en `nc -vz -w3 10.20.27.101 8080` vanaf laptop | geen verbinding / time-out | `Ncat: TIMEOUT.` | PASS |

```
# media01
$ sudo ss -tlnp | grep 5432
(geen uitvoer)

$ sudo docker network inspect media01_authentik-db | grep -i internal
        "Internal": true,

$ sudo docker inspect jellyfin --format '{{json .NetworkSettings.Networks}}'
{"media01_apps":{ ... "IPAddress":"172.18.0.3" ... }}

$ sudo docker inspect authentik-worker --format '{{json .Mounts}}'
[]

# laptop
$ nc -vz -w3 10.20.27.102 9000
Ncat: TIMEOUT.
```

---

## WEB-01 – Uitnodigingspagina zonder login, lokaal en via Tailscale

- **Datum / uitvoerder:** 2026-11-19 / Finn

| # | Ingang | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- |
| 1 | lab | `curl -sI -H "Host: join.pixelpeak.test" http://10.20.27.101/` | 200, zonder login | 200 OK | PASS |
| 2 | Tailscale | `curl -sI http://join.pixelpeak.test/` | 200, zonder login | 200 OK | PASS |

```
HTTP/1.1 200 OK
Content-Length: 3755
Content-Type: text/html
Etag: "6afefe02-eab"
Referrer-Policy: same-origin
Server: nginx/1.30.6
X-Content-Type-Options: nosniff
X-Frame-Options: SAMEORIGIN
```
**Interpretatie:** zelfde ETag via beide ingangen; de security headers komen van de Traefik-middleware `secure-headers`.

---

## WEB-02 – Uitnodigingspagina op media01, alleen edge01 bereikt de backend

- **Datum / uitvoerder:** 2026-11-19 / Finn

| # | Bron | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- |
| 1 | edge01 | `curl -sI http://10.20.27.102:8082` | 200 | 200 OK, ETag `6afefe02-eab` | PASS |
| 2 | laptop | `nc -vz -w3 10.20.27.102 8082` | time-out | `Ncat: TIMEOUT.` | PASS |

**Interpretatie:** de container draait op media01 (zelfde ETag als via Traefik); de nftables-chain `backends` dropt verkeer naar 8082 dat niet van 10.20.27.101 komt.

---

## JEL-01 – Toegelaten gebruiker meldt aan via OIDC en speelt een testbestand af

| # | Datum | Identiteit | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1a | 2026-11-19 | `pp-breakglass` (lokaal) | testbestand afspelen via `jellyfin.pixelpeak.test` | Direct playing | Transcoding: "bitrate exceeds the limit" | FAIL → opgelost |
| 1b | 2026-11-19 | idem | na LAN networks 10.20.0.0/16 + 100.64.0.0/10 | Direct playing | Direct playing | PASS |
| 2 | 2026-12-04 | `t-media` via Authentik | `jellyfin.pixelpeak.test` → "Log in met PixelPeak SSO" → inloggen → afspelen | Authorization Code flow, afspelen lukt | authorize-request met `response_type=code`, `code_challenge_method=S256`, `scope=openid profile` en `redirect_uri=http://jellyfin.pixelpeak.test/sso/OID/redirect/authentik`; redirect terug naar Jellyfin met `code` en `state` (200 OK); "The Brementown Musicians (1935)" speelt af | PASS |

Bewijs: `../evidence/jel-01-transcoding.png`, `../evidence/jel-01-direct-play.png`
Bewijs rij 2 (geredigeerd): `../evidence/jel-01-authorize-request.png`, `../evidence/jel-01-redirect-code.png`

**Interpretatie:** via Traefik zag Jellyfin de client als externe gebruiker en paste de internet-bitratelimiet toe. Met Traefik als known proxy (10.20.27.101) leest Jellyfin het echte client-IP uit `X-Forwarded-For`; met lab en Tailscale als LAN-netwerken valt dat binnen het lokale netwerk en speelt het bestand direct.

**Interpretatie rij 2:** Jellyfin gebruikt de Authorization Code flow met PKCE (S256). De redirect-URI is strikt en er verschijnt geen token in de browser, alleen een eenmalige `code`.
**Opmerking rij 2:** de twee screenshots komen uit twee aparte logins (08:45 en 12:25), dus `state` en `code` verschillen. De gebruiker `t-media` blijkt uit de audit (zie JEL-06, *Application authorized*).

---

## JEL-02 – Playtester zonder mediagroep krijgt geen Jellyfin-toegang

- **Datum / uitvoerder:** 2026-12-04 / Delmar
- **Identiteit:** `t-player` (lid van `pp-playtesters`, niet van `pp-media-users`)

| # | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- |
| 1 | SSO-login via Jellyfin als `t-player` | Authentik weigert | "Permission denied – Request has been denied." voor Test Player; geen Jellyfin-sessie | PASS |

Bewijs: `../evidence/jel-02-permission-denied.png` (`state` en `code_challenge` in de adresbalk zwartgemaakt)

**Interpretatie:** de groepsbinding van de Jellyfin-applicatie in Authentik weigert elke gebruiker buiten `pp-media-users`, ook als die correct is ingelogd.

---

## JEL-03 – SSO-logout (extra)

- **Datum / uitvoerder:** 2026-12-04 / Delmar
- **Identiteit:** `t-media`

| # | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- |
| 1 | via SSO inloggen, uitloggen in Jellyfin, daarna `auth.pixelpeak.test` openen | Authentik-sessie blijft actief | Jellyfin toont de loginpagina; Authentik toont de Application Dashboard (app `jellyfin`) nog ingelogd | PASS (gedrag bevestigd) |

Bewijs: `../evidence/sso-logout-authentik-session-active.png`

**Interpretatie:** uitloggen in Jellyfin beëindigt de Authentik-sessie niet. Op een gedeeld toestel moet de gebruiker ook bij Authentik uitloggen. Een nieuwe klik op de SSO-knop zou zonder wachtwoord inloggen (niet apart getest).

---

## JEL-04 – Deactivatie (extra)

- **Datum / uitvoerder:** 2026-12-04 / Delmar
- **Identiteit:** `t-media`

| # | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- |
| 1 | `t-media` ingelogd in Jellyfin, video speelt | sessie loopt | sessie loopt | PASS |
| 2 | Authentik → Directory → Users → Test Media → *Active* uit | account inactief | account inactief | PASS |
| 3 | nieuwe SSO-login met het juiste wachtwoord | geweigerd | `Invalid password` | PASS |
| 4 | bestaande Jellyfin-sessie | blijft werken | video speelt door | PASS (verwacht gedrag) |
| 5 | Jellyfin Dashboard → Devices: device van `t-media` intrekken | sessie weg | niet uitgevoerd | open |
| 6 | `t-media` weer op *Active* | login lukt weer | *Active: Yes*, laatste login 12:25 | PASS |

Bewijs: `../evidence/deactivation-t-media-inactive.png`, `../evidence/deactivation-login-rejected-session-persists.png`, `../evidence/deactivation-t-media-active-again.png`

**Interpretatie:**
- Authentik toont voor een gedeactiveerde gebruiker dezelfde melding als bij een fout wachtwoord. Dat is bewust zo, zodat niemand kan afleiden of een account bestaat of actief is.
- Deactivatie stopt nieuwe logins, maar een bestaande Jellyfin-sessie heeft een eigen token en blijft werken. Offboarding vraagt dus ook het intrekken van de Jellyfin-devices (zie risicoregister en IAM-06).

---

## JEL-05 – IdP-uitval (extra)

- **Datum / uitvoerder:** 2026-12-04 / Delmar
- **Identiteit:** `t-media`; acties op media01

| # | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- |
| 1 | `docker compose stop server worker`, dan `docker compose ps` | alleen db, jellyfin en join draaien | `authentik-server` en `authentik-worker` ontbreken | PASS |
| 2 | nieuwe SSO-login | faalt | "Response returned an error code" | PASS |
| 3 | bestaande Jellyfin-sessie | blijft werken | video speelt door | PASS |
| 4 | break-glass `pp-breakglass` (lokaal in Jellyfin) | login lukt | – | open |
| 5 | `docker compose start server worker` | beide gestart | `Started`; na 9–10 s `health: starting` | PASS |
| 6 | SSO-login na herstel | lukt weer | – | open |

Bewijs: `../evidence/idp-outage-compose-ps-stopped.png`, `../evidence/idp-outage-sso-fails-session-works.png`

**Interpretatie:** bij uitval van Authentik faalt een nieuwe login (geen omweg via een andere route) terwijl bestaande Jellyfin-sessies doorlopen. Authentik is een single point of failure (risicoregister). `FAIL-01` (week 10) test hetzelfde voor adminapp en kaart.

---

## JEL-06 – Audit-events (extra)

- **Datum / uitvoerder:** 2026-12-04 / Delmar
- **Bron:** Authentik → Events → Logs

| Verwacht event | Gevonden (Authentik) | Gebruiker | Tijd | IP | Status |
| --- | --- | --- | --- | --- | --- |
| `login` | Login | Test Media | 2026-12-04 11:49:11 | 100.79.234.59 | PASS |
| `login_failed` | Failed login | Test Media | 2026-12-04 11:49:00 | 100.79.234.59 | PASS |
| `authorize_application` | Application authorized | Test Media | 2026-12-04 11:48:13 | 100.79.234.59 | PASS |
| `invitation_used` | Invitation used | Anonymous user | 2026-12-03 13:34:22 | 100.75.153.112 | PASS |

Bewijs: `../evidence/audit-events.png`

**Interpretatie:** het IP is het Tailscale-IP van de testlaptop. Bij *Invitation used* is de gebruiker anoniem, omdat het account dan nog niet bestaat. Op dezelfde seconde staat een *Model deleted* voor de uitnodiging: het bewijs dat die single use was (zie IAM-04).

---

## MAP-03 – Kaartbackend niet rechtstreeks bereikbaar, vertrouwt geen identity-header

| # | Datum | Bron | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-19 | `player-test` (Tailscale) | `nc -vz -w3 100.111.224.124 8081` | time-out | `Ncat: TIMEOUT.` | PASS |
| 2 | 2026-11-19 | laptop (lab) | `nc -vz -w3 10.20.27.103 8081` | time-out | `Ncat: TIMEOUT.` | PASS |
| 2b | 2026-11-19 | `edge01` (lab) | `curl -sI http://10.20.27.103:8081/` | `200 OK` (`map`-container op `game01` met `index.html`) | `HTTP/1.1 200 OK` (`nginx/1.28.3`, `Content-Length: 1209`) | PASS |
| 3 | – | laptop | spoofing-curl met `X-authentik-*` op `map.pixelpeak.test` | 302 naar Authentik | – | BLOCKED (week 10) |

---

## MC-01 – Toegelaten en gewhiteliste playtester kan joinen

- **Server:** `itzg/minecraft-server:2026.10.1-java21`, Minecraft 1.21.11, whitelist aan, `online-mode` aan
- **Uitvoerders:** Delmar & Finn

| # | Datum | Bron / identiteit | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-19 | edge01 (lab) | `nc -vz -w3 10.20.27.103 25565` | verbonden | `succeeded!` | PASS |
| 2 | 2026-11-19 | `player-test` (Tailscale) | `nc -vz -w3 100.111.224.124 25565` | verbonden | `Connected` | PASS |
| 3 | 2026-11-19 | gewhiteliste speler | joinen via Minecraft-client | binnen | lukt | PASS |
| 4 | 2026-11-19 | game01 | `docker compose down` + `up -d` | wereld en whitelist behouden | volume `mc-data` behouden, start foutloos | PASS |
| 5 | 2026-11-19 | game01 | `docker stats --no-stream` | binnen limiet (1,5 CPU, 2,5 GiB) | CPU ±12 %, RAM ±1,42 GiB | PASS |

Bewijs: `../evidence/mc-01-lab-nc.png`, `../evidence/vpn-02-mc-access.png`, `../evidence/mc-persistence.png`, `../evidence/game01-docker-stats.png`

---

## MC-02 – Niet-toegelaten externe gebruiker bereikt Minecraft niet; RCON dicht

| # | Datum | Bron / identiteit | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-19 | `media-test` (Tailscale) | `nc -vz -w3 100.111.224.124 25565` | time-out | `Ncat: TIMEOUT.` | PASS |
| 2 | 2026-11-19 | edge01 (lab) | `nc -vz -w3 10.20.27.103 25575` | geweigerd | `Connection refused` | PASS |
| 3 | gepland | `DelmarRamcic` tijdelijk van de whitelist, joinen via lab (10.20.27.103) | joinen | "You are not white-listed on this server" | voorbereiding ok (zie hieronder), join-poging nog uit te voeren | open |

Bewijs: `../evidence/vpn-03-nc-game25565.png`, `../evidence/mc-rcon-closed.png`

**Voorbereiding rij 3 (2026-11-19, game01):**
```
$ sudo docker exec --user 1000 mc mc-send-to-console whitelist remove DelmarRamcic
$ sudo docker logs mc --tail 2
[14:11:15] [Server thread/INFO]: Server empty for 60 seconds, pausing
[14:11:46] [Server thread/INFO]: Removed DelmarRamcic from the whitelist
```
Opmerking: `mc-send-to-console` moet met `--user 1000` draaien; een commando dat binnenkomt terwijl de server nog opstart, geeft `An unexpected error occurred`.

**Interpretatie:** netwerk (Tailscale-ACL) en applicatie (RCON uit) weigeren elk apart. Rij 3 toont nog de whitelist als tweede, applicatiespecifieke controle.

---

## Configuratiecontroles (zonder test-ID)

| Datum | Controle | Resultaat |
| --- | --- | --- |
| 2026-11-17 | Tailscale admin-console → Machines | edge01, game01, media01 verbonden met `tag:edge`, `tag:game`, `tag:media`; `Expiry disabled`; geen subnetroutes of exit nodes (zie ADR-0003) |
| 2026-11-12 | `sudo sshd -T` op de drie VM's | `permitrootlogin no`, `passwordauthentication no`, `kbdinteractiveauthentication no`, `allowgroups sshadmins` |
| 2026-11-19 | Policy aangescherpt; alle VPN- en MC-tests opnieuw gedraaid | resultaten opgenomen in de tabellen hierboven (datum 2026-11-19) |

## ERR-01 – Foutpoort-oefening en herstel op Traefik-backend

- **Datum / uitvoerder:** 2026-11-19 / Delmar
- **Precondities:** `edge01` (`10.20.27.101`) met Traefik en dynamic config `routes.yml` (`join` → `http://10.20.27.102:8082`); logging naar `access.log` actief

| # | Datum | Bron | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-19 | `edge01` | `join`-backend in `routes.yml` tijdelijk op `:8999` gezet en `curl -i -H "Host: join.pixelpeak.test" http://10.20.27.101/` | `502` / `504` gateway-fout | `HTTP/1.1 504 Gateway Timeout` (met `secure-headers`) | PASS |
| 2 | 2026-11-19 | `edge01` | `access.log` (`edge01_traefik-logs`) gecontroleerd | foutstatus en `join@file` zichtbaar in log | `DownstreamStatus`/`OriginStatus`: `504`, `ServiceURL`: `http://10.20.27.102:8999`, duur ~30 s | PASS |
| 3 | 2026-11-19 | `edge01` | `join`-backend hersteld naar `:8082` (`git pull --rebase`) en `curl -sI -H "Host: join.pixelpeak.test" http://10.20.27.101/` | `200 OK` | `HTTP/1.1 200 OK` (`Etag: "6afefe02-eab"`, `nginx/1.30.6`) | PASS |

Bewijs: `../evidence/prx-504-gateway-timeout.png`

## IAM-03 – Geldige, tijdsgebonden uitnodiging maakt een account in pp-pending-players

- **Datum / uitvoerder:** 2026-12-03 / Finn
- **Precondities:** flow `pp-enrollment` (gemaakt door Delmar op 2026-12-03, tussen 13:00 en 13:30) met invitation stage ("continue flow without invitation" uit), prompt stage, user write stage → groep `pp-pending-players`, user login stage
- **Identiteiten:** `finn` (IT-admin, maakt de uitnodiging), `kandidaat1` (nieuwe kandidaat, privévenster)

| # | Tijd | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- |
| 1 | – | uitnodiging `test-iam03` aanmaken: single use, verloopt na 1 u, flow `pp-enrollment` | uitnodiging bestaat | aangemaakt | PASS |
| 2 | 13:34:22 | link openen in privévenster | registratieformulier "PixelPeak Studios – registratie" | event **Invitation used** (Anonymous user, 100.75.153.112) | PASS |
| 3 | 13:35:14 | registreren als `kandidaat1` (`kandidaat1@pixelpeak.test`) | account aangemaakt | events Model created, Model updated, User was written to | PASS |
| 4 | 13:35:16 | automatische login | ingelogd, geen applicaties | Application Dashboard: "No Applications available" | PASS |
| 5 | 13:42 (controle) | admin interface → Directory → Users → `kandidaat1` → Groups | alleen `pp-pending-players`, geen superuser | alleen `pp-pending-players`, Superuser privileges: No | PASS |

**Bewijs (geredigeerd):**
- `../evidence/iam-03-dashboard-kandidaat1.png`
- `../evidence/iam-03-groups-kandidaat1.png`
- `../evidence/iam-03-user-events.png`
- `../evidence/iam-03-invitation-used.png` (`invitation_uuid` zwartgemaakt: dat is het token)

Uittreksel van het event (Events → Logs):
```
Invitation used · Anonymous user · 2026-12-03 13:34:22 · 100.75.153.112
"http_request": {
    "args": { "itoken": "********************" },
    "path": "/api/v3/flows/executor/pp-enrollment/",
    "method": "GET"
},
"invitation_uuid": "<geredigeerd>"
```

**Interpretatie:**
- Een kandidaat kan alleen registreren met een persoonlijke uitnodiging; het nieuwe account komt automatisch en uitsluitend in `pp-pending-players`.
- Authentik maskeert het token zelf in de auditlog (`itoken: ****`). De `invitation_uuid` is wel zichtbaar en is bij Authentik gelijk aan het token, dus die is in de screenshot zwartgemaakt.
- Het client-IP in de log is het Tailscale-IP van de laptop (100.75.153.112), niet dat van edge01: Authentik krijgt het echte client-IP van Traefik via `X-Forwarded-For`.

**Bevinding:** `kandidaat1` werd aangemaakt als type **Internal**. Voor externe playtesters is **External** de bedoeling (least privilege voor buitenstaanders). Dit hoort bij de opdracht (account in pending, geen servicerechten), dus geen FAIL. Actie: user write stage van `pp-enrollment` → User type **External**; `kandidaat1` aanpassen of hertesten met `kandidaat2`. Status: `<open / opgelost op datum>`.

---

## IAM-04 – Ongeldige, verlopen of hergebruikte uitnodiging wordt geweigerd

- **Datum / uitvoerder:** 2026-12-03 / Finn
- **Identiteit:** geen (anoniem, telkens nieuw privévenster)

| # | Variant | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- |
| a | hergebruik | link van IAM-03 (al gebruikt) opnieuw openen | geweigerd | "Request has been denied. Invalid invite/invite not found" | PASS |
| b | verlopen | uitnodiging `test-iam04b` (aangemaakt ±13:40, geldig 2 minuten → verlopen ±13:42), geopend om ±13:49, dus ±7 min na de vervaltijd | geweigerd | "Request has been denied. Invalid invite/invite not found" | PASS |
| c | zonder token | `http://auth.pixelpeak.test/if/flow/pp-enrollment/` | geweigerd | "Request has been denied. Invalid invite/invite not found" | PASS |
| d | gewijzigd token | geldige link van `test-iam04d`, één teken van het token aangepast | geweigerd | "Request has been denied. Invalid invite/invite not found" | PASS |

**Bewijs (adresbalk met token zwartgemaakt):**
- `../evidence/iam-04a-reuse.png`
- `../evidence/iam-04b-expired.png`
- `../evidence/iam-04c-no-token.png`
- `../evidence/iam-04d-modified-token.png`

**Interpretatie:**
- Single use werkt: na gebruik wordt de uitnodiging verwijderd, hergebruik is onmogelijk (a).
- Een verlopen uitnodiging is niet meer bruikbaar (b).
- Zonder uitnodiging kan niemand registreren: "continue flow without invitation" staat uit (c).
- Een geraden of aangepast token wordt geweigerd (d).
- Authentik geeft in alle gevallen dezelfde melding. Een aanvaller leert er dus niet uit of een token ooit bestond of alleen verlopen is.

**Opruimen:** alle testuitnodigingen (`test-iam04b`, `test-iam04d`) zijn na de test verwijderd (Directory → Invitations).

---

## IAM-05 – Pending account krijgt geen Jellyfin-, kaart-, Minecraft- of beheerrechten

- **Datum / uitvoerder:** 2026-12-03 / Finn
- **Identiteit:** `kandidaat1` (alleen `pp-pending-players`)

| # | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- |
| 1 | `kandidaat1` (External, enkel `pp-pending-players`): Authentik-portaal + Check access op app Jellyfin | geen toegang tot apps | portaal: "Interface can only be accessed by internal users" (10:34); Check access Jellyfin → Passing **No** (10:40) | PASS (2026-12-08) |
| 2 | ingelogd `http://auth.pixelpeak.test/if/admin/` openen | geen toegang tot beheer | doorgestuurd naar `/if/user/#/library` | PASS |
| 3 | Minecraft via Tailscale | geen netwerktoegang | `kandidaat1` heeft geen tailnet-account en zit niet in `group:mc-players`; zie VPN-03 voor de ACL-weigering | PASS (argument) |
| 4 | Jellyfin via SSO als `kandidaat1` | Authentik weigert | "Permission denied – Request has been denied" (10:41); authorize-URL toont `response_type=code` + `code_challenge` (PKCE) | PASS (2026-12-08) || 5 | `map.pixelpeak.test`, `admin.pixelpeak.test` | geweigerd | – | BLOCKED (week 10) |

**Bewijs:**
- `../evidence/iam-05-dashboard.png`
- `../evidence/iam-05-admin-redirect.png`

- **Hertest 2026-12-08 (rij 1 en 4):** `kandidaat1` is sinds 2026-12-08 een **External**-gebruiker (bevinding IAM-03 opgelost). External-gebruikers krijgen geen Authentik-gebruikersportaal, dus de app-lijst bestaat voor hen niet; de toegang tot Jellyfin is daarom aangetoond met *Applications → Jellyfin → Check access*.
Bewijs: `../evidence/IAM-06_D1-1_check-access-jellyfin-voor_1040.png`, `../evidence/IAM-06_F1-2_jellyfin-sso-pending-geweigerd_1041.png`

**Opmerking rij 1:** op het moment van de test bestonden er nog geen applicaties in Authentik. "No Applications available" bewijst dus nog niet dat `kandidaat1` geweigerd wordt voor een bestaande app. Herhalen na het aanmaken van de Jellyfin-applicatie.

**Opmerking rij 2:** een eerste poging gaf "Not Found" door een foutieve URL (`/next=/if/admin/` als pad). Die poging telt niet; de hertest met de correcte URL staat hierboven.
