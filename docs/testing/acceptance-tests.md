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
| PVE-01 | VM's samen binnen CPU-, RAM- en diskbudget | PASS (RAM-marge host krap: 2,4 GiB beschikbaar) | 2026-12-08 |
| SEC-01 | Guest bereikt geen interne of managementzone | PASS | 2026-12-08 |
| SEC-02 | Staff of playtester bereikt geen beheerinterface | PASS | 2026-12-08 |
| MGT-01 | IT-beheerder bereikt de VM via SSH | PASS | 2026-11-17 |
| VPN-01 | media-user bereikt Jellyfin extern via Traefik over Tailscale, nog altijd via Authentik | PASS | 2026-12-04 |
| VPN-02 | playtester bereikt game01 op TCP/25565 via Tailscale | PASS | 2026-11-19 |
| VPN-03 | media-only gebruiker bereikt Minecraft niet | PASS | 2026-11-19 |
| VPN-04 | playtester bereikt proxy, Authentik weigert Jellyfin; SSH weigert zonder account en sleutel | PASS | 2026-12-04 |
| DNS-01 | Jellyfin, kaart en Minecraft via Split DNS | PASS | 2026-11-17 |
| PRX-01 | Traefik routeert Jellyfin, Authentik, admin, uitnodiging en kaart | PASS | 2026-12-08 |
| PRX-02 | Jellyfin-poort 8096 niet rechtstreeks bereikbaar | PASS | 2026-11-19 |
| PRX-03 | database-, uitnodigings-, kaartbackend en dashboard niet breed bereikbaar | PASS | 2026-12-08 |
| WEB-01 | uitnodigingspagina zonder login, lokaal en via Tailscale | PASS | 2026-11-19 |
| WEB-02 | uitnodigingspagina op media01, alleen edge01 bereikt de backend | PASS | 2026-11-19 |
| JEL-01 | toegelaten gebruiker meldt aan via OIDC en speelt testbestand af | PASS | 2026-12-04 |
| JEL-02 | playtester zonder mediagroep krijgt geen Jellyfin-toegang | PASS | 2026-12-04 |
| JEL-03 | extra: Jellyfin-logout beëindigt de Authentik-sessie niet (bekend gedrag) | PASS (gedrag vastgelegd) | 2026-12-04 |
| JEL-04 | extra: deactivatie blokkeert nieuwe login; bestaande Jellyfin-sessie blijft | PASS (devices intrekken: zie IAM-06) | 2026-12-08 |
| JEL-05 | extra: IdP-uitval: nieuwe login faalt, bestaande sessie werkt | PASS | 2026-12-08 |
| JEL-06 | extra: audit-events in Authentik | PASS | 2026-12-04 |
| IAM-01 | adminapp vereist IT-groep en TOTP | PASS | 2026-12-08 |
| IAM-02 | aangeleverde identity-header omzeilt forward auth niet | PASS | 2026-12-08 |
| IAM-03 | geldige uitnodiging maakt account in `pp-pending-players` | PASS (bevinding: type Internal) | 2026-12-03 |
| IAM-04 | ongeldige, verlopen of hergebruikte uitnodiging geweigerd | PASS | 2026-12-03 |
| IAM-05 | pending account krijgt geen rechten | PASS | 2026-12-08 |
| IAM-06 | goedkeuring en offboarding wijzigen alleen bedoelde rechten | PASS (3 bevindingen, opgelost) | 2026-12-08 |
| MAP-01 | `pp-map-viewers` ziet de kaart via Traefik | PASS (bevindingen A en B) | 2026-12-08 |
| MAP-02 | aangemelde gebruiker zonder `pp-map-viewers` geweigerd | PASS | 2026-12-08 |
| MAP-03 | kaartbackend niet rechtstreeks bereikbaar, vertrouwt geen identity-header | PASS | 2026-12-08 |
| FAIL-01 | veilig gedrag bij IdP/outpost-uitval; join-pagina blijft werken | PASS | 2026-12-08 |
| MC-01 | toegelaten, gewhiteliste playtester kan joinen | PASS | 2026-12-08 |
| MC-02 | niet-toegelaten externe gebruiker bereikt Minecraft niet; RCON dicht | PASS | 2026-12-08 |

---

## PVE-01 – Resourcebudget Proxmox

| Meting | Datum | Situatie | Resultaat | Status |
| --- | --- | --- | --- | --- |
| 1 | 2026-11-12 11:20 | 3 VM's aan, nog geen diensten | RAM 8,37 / 14,5 GiB (58 %), CPU ±4 %, root-FS 4,7 G / 64 G, local-zfs 7,2 / 66,3 GiB | PASS |
| 2 | 2026-11-19 | Minecraft-container op game01 actief | `mc`: CPU ±12 %, RAM ±1,42 GiB van limiet 2,5 GiB | PASS |
| 3 | 2026-12-03 | media01: Authentik + PostgreSQL + Jellyfin + join actief, in rust (Minecraft-sessie liep op game01) | server 786 MiB / 1 GiB (77 %), worker 306 MiB / 768 MiB (40 %), db 81 MiB / 512 MiB (16 %), jellyfin 280 MiB / 1,5 GiB (18 %), join 9 MiB / 64 MiB (14 %) | PASS, maar server-limiet te krap → verhoogd naar 1536m |
| 4 | 2026-12-08 17:43 | media01 met alle diensten (Jellyfin, Authentik server/worker/db, join, adminapp), in rust | server 470 MiB / 1,5 GiB (30,6 %), worker 279 MiB / 768 MiB (36,3 %), db 107 MiB / 512 MiB (20,9 %), jellyfin 314 MiB / 1,5 GiB (20,5 %), join 8,7 MiB / 64 MiB (13,6 %), adminapp 3,5 MiB / 64 MiB (5,5 %); samen ±1,18 GiB van 4,38 GiB aan limieten | PASS (server ruim onder de nieuwe limiet) |
| 5 | 2026-12-08 18:04 | Proxmox-host, 3 VM's met alle diensten (week 10) | `qm list`: edge01 1536 MB / 10 GB, media01 5632 MB / 28 GB, game01 3584 MB / 12 GB (= budget 10,5 GB / 50 GB); host RAM 12 / 14 GiB gebruikt, 2,4 GiB beschikbaar, swap 0; local-zfs 20,09 % (±13,3 / 66,2 GiB), ±52,9 GiB vrij; load 1,49 / 0,75 / 0,68 op 5 kernen | PASS |

**Ruwe uitvoer meting 1**
```
Thu Nov 12 11:20:57 AM CET 2026

Filesystem        Size  Used Avail Use% Mounted on
rpool/ROOT/pve-1   64G  4.7G   60G   8% /

Name             Type     Status     Total (KiB)      Used (KiB) Available (KiB)        %
local             dir     active        62652544          774784        61877760    1.24%
local-zfs     zfspool     active        69469464         7591624        61877840   10.93%
```
Bewijs meting 1: `../evidence/PVE-01a.png`, `../evidence/PVE-01b.png`, `../evidence/PVE-01c.png` · meting 2: `../evidence/game01-docker-stats.png` · meting 5: `../evidence/PVE-01d.png`

**Interpretatie:** nulmeting met ruim voldoende RAM en schijf vrij. Meting 3 na week 9–10 vergelijkt met deze nulmeting.

**Interpretatie meting 5:** de VM's krijgen exact het afgesproken budget (10,5 GB RAM, 50 GB disk, geen ballooning). Schijf ruim binnen de afspraak (≥ 15 GB vrij: ±52,9 GiB). CPU-load blijft ver onder 5 kernen. Het host-RAM steeg van 8,37 GiB (nulmeting) naar 12 GiB, omdat de VM's hun vaste geheugen nu echt gebruiken; het verschil met 10,5 GB is Proxmox zelf en de ZFS-cache (ARC), die krimpt bij geheugendruk. Er is geen swap, dus 2,4 GiB beschikbaar is de echte marge: genoeg voor de huidige diensten, maar geen ruimte om een VM te vergroten of een vierde VM toe te voegen zonder het budget te herzien (risico R1).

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
| 6 | 2026-12-08 | laptop Finn, gast zonder sessie (lab-entrypoint en tailnet) | `http://admin.pixelpeak.test/` | doorverwezen naar Authentik, geen inhoud | `302` → `auth.pixelpeak.test/application/o/authorize/` (beide ingangen) | PASS |
| 7 | 2026-12-08 | idem | `http://map.pixelpeak.test/` | doorverwezen naar Authentik, geen inhoud | `302` → `auth.pixelpeak.test/application/o/authorize/` (beide ingangen) | PASS |

Bewijs: `../evidence/SEC-01-nft-edge01.1.png`, `../evidence/SEC-01-nft-edge01.2.png`, `../evidence/SEC-01-nft-edge01.3.png`, `../evidence/SEC-01-nft-media01.png`, `../evidence/SEC-01-nft-game01.png` (regelsets), `../evidence/SEC-01-docker-prerouting1.png`, `../evidence/SEC-01-docker-prerouting2.png` (rij 4–5)

**Interpretatie:** SSH-management is alleen bereikbaar vanaf `ADMIN_IPS` en via Tailscale voor `group:it-admins`; zelfs de VM's onderling niet. Een backendpoort is niet bereikbaar voor een gewone labclient, terwijl de dienst wel draait (rij 5).
```
# 2026-12-08 ±18:05 – laptop Finn, zonder cookies (gast); query-string (client_id, state) afgeknipt
admin tailnet: 302 http://auth.pixelpeak.test/application/o/authorize/
admin lab:     302 http://auth.pixelpeak.test/application/o/authorize/
map tailnet: 302 http://auth.pixelpeak.test/application/o/authorize/
map lab:     302 http://auth.pixelpeak.test/application/o/authorize/
```
Commando: `curl -s -o /dev/null --max-time 5 -w "%{http_code} %{redirect_url}\n" http://<host>.pixelpeak.test/ | cut -d'?' -f1`; voor het lab-entrypoint met `--resolve <host>.pixelpeak.test:80:10.20.27.101`.

**Interpretatie rij 6–7:** een gast zonder Authentik-sessie krijgt van de beheerinterface en de kaart geen inhoud, alleen een doorverwijzing naar de login; zonder account of zonder de juiste groep weigert Authentik daarna (SEC-02, MAP-02).

---

## SEC-02 – Staff of playtester bereikt geen beheerinterface

| # | Datum | Identiteit | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-19 | `player-test` | `nc -vz -w3 100.111.224.124 22` en `nc -vz -w3 100.103.158.2 22` | time-out | beide `Ncat: TIMEOUT.` | PASS |
| 2 | 2026-12-08 | `t-media` (Authentik, `pp-media-users`) | `http://admin.pixelpeak.test` openen en inloggen | Authentik weigert | "Permission denied – Request has been denied." (16:37) | PASS (zie IAM-01 rij 1) |
| 3 | 2026-12-08 | `t-player` (Authentik, `pp-playtesters`) | `http://admin.pixelpeak.test` openen en inloggen | Authentik weigert | "Permission denied – Request has been denied." (17:52) | PASS |

Bewijs rij 1: `../evidence/vpn-04-playtester-ssh.png`
Bewijs rij 3: `../evidence/week10/sec-02-t-player-admin-denied_1752.png`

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

Bewijs: `../evidence/MGT-01-sshd-T-edge01.png`, `../evidence/MGT-01-sshd-T-media01.png`, `../evidence/MGT-01-sshd-T-game01.png` (precondities), `../evidence/MGT-01-edge01.png`, `../evidence/MGT-01-media01.png`, `../evidence/MGT-01-game01.png` (lab), `../evidence/MGT-01-ts-media.png`, `../evidence/vpn-04-admin-ssh.png` (Tailscale)

---

## VPN-01 – media-user bereikt Jellyfin via Traefik over Tailscale, nog altijd via Authentik

- **Identiteit:** `media-test` (niet in `group:mc-players`)

| # | Datum | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-19 | `nc -vz -w3 100.66.30.11 80` | pad open | `Connection refused.` (vóór Traefik draaide) | PASS (netwerk) |
| 2 | 2026-11-19 | `nc -vz -w3 100.103.158.2 8096` | time-out | `Ncat: TIMEOUT.` | PASS |
| 3 | 2026-11-19 | `curl -sI http://jellyfin.pixelpeak.test/` | antwoord van Jellyfin via Traefik | `302 Found`, `Location: web/`, `Server: Kestrel` + Traefik-headers | PASS |
| 4 | 2026-12-04 | Jellyfin-login via Tailscale (`t-media`, Authentik) | doorverwezen naar Authentik | Authorization Code flow via `auth.pixelpeak.test`, afspelen lukt (JEL-01 rij 2, uitgevoerd via Tailscale) | PASS |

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
Bewijs rij 4: `../evidence/jel-01-authorize-request.png`, `../evidence/jel-01-redirect-code.png` (zelfde test als JEL-01 rij 2)

**Interpretatie rij 3:** de naam lost via Split DNS op naar het tailnet-entrypoint, Traefik routeert naar Jellyfin (`Server: Kestrel` is de webserver van Jellyfin) en voegt de security headers toe. De media-user bereikt Jellyfin dus alleen via Traefik (rechtstreeks 8096: time-out, rij 2). Rij 4: de login verloopt via Authentik (OIDC, JEL-01 rij 2), ook over Tailscale; een gebruiker zonder `pp-media-users` wordt geweigerd (JEL-02).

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
Bewijs: `../evidence/vpn-03-nc-game25565.png`; extra: `../evidence/vpn-03-media-blocked.png` (ook media01 zelf bereikt game01:25565 niet via Tailscale)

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
| auth.pixelpeak.test | `302` → `/flows/-/default/authentication/?next=/` (`X-Powered-By: authentik`, Traefik-headers) | gebruikt in de SSO-flow via Tailscale (JEL-01 rij 2, VPN-01 rij 4) | PASS |
| admin.pixelpeak.test | `302` → Authentik (2026-12-08) | `302` → Authentik (2026-12-08) | PASS (na login: IAM-01) |
| map.pixelpeak.test | `302` → Authentik (2026-12-08) | `302` → Authentik (2026-12-08) | PASS (na login: MAP-01) |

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

**admin en map (2026-12-08):** zie SEC-01 rij 6–7 voor de uitvoer. Zonder sessie stuurt Traefik (forward auth) door naar Authentik; na login tonen IAM-01 en MAP-01 dat de route bij de juiste backend uitkomt.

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
| 1c | 2026-12-08 | adminapp 8083 (draait sinds 2026-12-08) | `curl -s --max-time 3 http://10.20.27.102:8083; echo "exit=$?"` en idem op `100.103.158.2` vanaf laptop; controle vanaf edge01 | laptop: time-out; edge01: antwoord | laptop: `exit=28` (lab en tailnet); edge01: `PixelPeak adminapp` | PASS |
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
Bewijs: `../evidence/prx-03-media-backends.png` (rij 1b), `../evidence/prx-03-traefik-8080.png` (rij 4)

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
(De screenshot van rij 1b is op 2026-12-08 17:39 opnieuw gemaakt via SSO, omdat het origineel van 2026-11-19 niet bewaard was; de instellingen zijn sindsdien ongewijzigd: Play method **Direct playing**.)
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
| 5 | Jellyfin Dashboard → Devices: device intrekken | sessie weg | uitgevoerd in IAM-06 met `kandidaat1` (2026-12-08): devices verwijderd 11:30–11:31, open tabblad herladen om 11:37 → loginscherm | PASS (zie IAM-06 fase 3–4) |
| 6 | `t-media` weer op *Active* | login lukt weer | *Active: Yes*, laatste login 12:25 | PASS |

Bewijs: `../evidence/deactivation-login-rejected-session-persists.png` (rij 3 en 4: geweigerde login naast de doorlopende video)
De screenshots van rij 2 (account inactief) en rij 6 (weer actief) zijn niet bewaard. Dezelfde stappen (deactiveren, login geweigerd, sessie intrekken) zijn op 2026-12-08 wel met screenshots vastgelegd in IAM-06: `../evidence/iam-06/IAM-06_D3-1_kandidaat1-inactive_1125.png`, `../evidence/iam-06/IAM-06_F4-2_sso-login-inactive-geweigerd_1143.png`.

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
| 4 | break-glass `pp-breakglass` (lokaal in Jellyfin, gewoon loginformulier) | login lukt | 2026-12-08 17:22, Authentik gestopt: Jellyfin-home met bibliotheek `films` | PASS (2026-12-08) |
| 5 | `docker compose start server worker` | beide gestart | `Started`; na 9–10 s `health: starting` | PASS |
| 6 | SSO-login na herstel | lukt weer | 2026-12-08 17:25: via "Log in met PixelPeak SSO" weer in Jellyfin-home | PASS (2026-12-08) |

Bewijs: `../evidence/idp-outage-compose-ps.png`, `../evidence/idp-outage-sso-fails-session-works.png`
Bewijs rij 4 en 6 (2026-12-08, uitgevoerd samen met FAIL-01): `../evidence/week10/jel-05-break-glass-works.png`, `../evidence/week10/jel-05-sso-restored.png`. Op de screenshots zelf is de gebruiker niet zichtbaar; rij 4 gebeurde via het lokale loginformulier terwijl Authentik uit stond (zie FAIL-01 rij 3), rij 6 via de SSO-knop na het herstarten.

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

## MAP-01 – `pp-map-viewers` ziet de kaart via Traefik

- **Datum / uitvoerders:** 2026-12-08 / Finn (en Delmar, 16:58)
- **Configuratie:** app `pp-map` (proxy provider, forward auth), bindings `pp-map-viewers` en `pp-it-admins`, geen TOTP, token validity `hours=24`. Traefik-router `map` met `strip-identity`, `authentik`, `secure-headers` → `http://10.20.27.103:8081`.

| # | Tijd | Identiteit / pad | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 16:52 | Finn (browser) | `http://map.pixelpeak.test` | kaartpagina | `403 Forbidden` (`nginx/1.28.3`) | FAIL → bevinding A |
| 2 | 16:58 | na fix A (Delmar) | idem, na login | kaartpagina | pagina zichtbaar, maar inhoud = kopie van de join-pagina | FAIL → bevinding B |
| 3 | 17:06 | `t-map` via Tailscale (client-IP 100.71.215.39) | login op `map.pixelpeak.test` | toegestaan | Authentik-event *Application authorized* · Test Map · `pp-map` (17:06:14) | PASS |
| 4 | 17:09 | idem | kaartpagina | "PixelPeak wereldkaart" | "PixelPeak wereldkaart" (placeholder, geen TOTP gevraagd) | PASS |

Voorcontrole (Finn, 16:35): Check access `pp-map` → `t-map` Yes, `t-admin` Yes.

Bewijs: `../evidence/week10/map-01-viewer-allowed.png` (16:58, vóór fix B), `../evidence/week10/map-01-event-application-authorized-t-map_1706.png`, `../evidence/week10/map-01-viewer-allowed-placeholder_1709.png`, `../evidence/week10/W10_check-access_pp-map_t-map_yes.png`, `../evidence/week10/W10_check-access_pp-map_t-admin_yes.png`

**Bevinding A – 403 door een verouderde bind-mount (16:52–16:57)**
- Ook rechtstreeks vanaf edge01 gaf de backend `403` → niet Traefik of Authentik, maar de `map`-container.
- nginx-log: `directory index of "/usr/share/nginx/html/" is forbidden`. Op de host stond `world-map/output/index.html` (1209 bytes, leesbaar), maar in de container was `/usr/share/nginx/html` leeg (`total 0`).
- `docker inspect map` toonde het juiste bronpad en er is maar één kopie van de repo op game01 → de container hield nog een oude (vervangen) map vast. Op 2026-11-19 gaf de backend nog `200 OK` (MAP-03 rij 2b).
- Fix: `sudo docker compose up -d --force-recreate map` (alleen de kaart; Minecraft bleef draaien).
- Les: na git-acties op een bind-mounted map ook ín de container controleren (`docker exec map ls`); een 403 met "directory index forbidden" betekent "geen index gevonden", niet "geen rechten".

**Bevinding B – placeholder was een kopie van de join-pagina (16:58)**
- `game01/world-map/output/index.html` bevatte de tekst van de uitnodigingspagina ("Word PixelPeak-playtester"). De route werkte, maar de screenshot suggereerde dat `map.` de join-pagina toont.
- Fix: duidelijke placeholder "PixelPeak wereldkaart" (commit op laptop, `git pull` op game01, geen herstart nodig); hertest rij 4.
- De echte gerenderde kaart volgt na goedkeuring van de renderer door de docent.

**Interpretatie:** de keten lab/tailnet → Split DNS → Traefik → forward auth → game01 werkt; de kaart vraagt geen TOTP (alleen de adminapp). Een `pp-map-viewers`-gebruiker ziet de kaart, verder niets.

---

## MAP-02 – Aangemelde gebruiker zonder `pp-map-viewers` wordt geweigerd

| # | Tijd | Identiteit (groep) | Verwacht | Werkelijk | Uitvoerder | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 16:53 | `t-player` (`pp-playtesters`) | "Permission denied" | "Permission denied – Request has been denied." | Delmar | PASS |
| 2 | 17:13 | `t-media` (`pp-media-users`) | idem | idem | Finn | PASS |
| 3 | 17:13 | `t-pending` (`pp-pending-players`, External) | idem | idem | Finn | PASS |

Voorcontrole (Finn, 16:36): Check access `pp-map` → `t-player` No.

Bewijs: `../evidence/week10/map-02-unauthorized-denied.png`, `../evidence/week10/map-02-t-media-denied_1713.png`, `../evidence/week10/map-02-t-pending-denied_1713.png`, `../evidence/week10/W10_check-access_pp-map_t-player_no.png`

**Interpretatie:** alle drie kunnen inloggen (authenticatie lukt), maar de groepsbinding van `pp-map` weigert de autorisatie. Inloggen ≠ toegang.

---

## MAP-03 – Kaartbackend niet rechtstreeks bereikbaar, vertrouwt geen identity-header

| # | Datum | Bron | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-19 | `player-test` (Tailscale) | `nc -vz -w3 100.111.224.124 8081` | time-out | `Ncat: TIMEOUT.` | PASS |
| 2 | 2026-11-19 | laptop (lab) | `nc -vz -w3 10.20.27.103 8081` | time-out | `Ncat: TIMEOUT.` | PASS |
| 2b | 2026-11-19 | `edge01` (lab) | `curl -sI http://10.20.27.103:8081/` | `200 OK` (`map`-container op `game01` met `index.html`) | `HTTP/1.1 200 OK` (`nginx/1.28.3`, `Content-Length: 1209`) | PASS |
| 3 | 2026-12-08 16:43 | laptop Delmar (lab → Traefik) | spoofing-curl met `X-authentik-username: t-map` en `X-authentik-groups: pp-map-viewers` op `map.pixelpeak.test` | 302 naar Authentik | `HTTP/1.1 302 Found`, `Content-Length: 0` | PASS |
| 4 | 2026-12-08 17:15 | laptop Finn | `curl -s --max-time 3 http://10.20.27.103:8081; echo "exit=$?"` | time-out | `exit=28` | PASS |
| 5 | 2026-12-08 17:15 | edge01 | `sudo docker ps --format '{{.Names}}'; sudo ss -tlnp \| grep 8081` | geen kaart op edge01 | alleen `traefik` en `coredns`; geen listener op 8081 | PASS |

Bewijs rij 2b: `../evidence/map-03-game8081.png`
Bewijs rij 3: `../evidence/week10/iam-02-spoof-map-302.png`

---

## FAIL-01 – Veilig gedrag bij uitval van Authentik (IdP en embedded outpost); join-pagina blijft werken

- **Datum / uitvoerders:** 2026-12-08 / Delmar en Finn
- **Situatie:** Authentik-server op media01 gestopt (de embedded outpost draait in dezelfde container, dus IdP én outpost zijn weg); volgens de tijdstippen gestopt vóór 17:17 en weer gestart vóór 17:25.

| # | Tijd | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- |
| 1 | 17:17:11 | `curl -si -H "Host: admin.pixelpeak.test" http://10.20.27.101/ \| head -5` | fout, geen inhoud van de adminapp | `HTTP/1.1 500 Internal Server Error`, `Content-Length: 0` | PASS |
| 2 | 17:18:01 | idem met `Host: map.pixelpeak.test` | fout, geen kaart | `HTTP/1.1 500 Internal Server Error`, `Content-Length: 0` | PASS |
| 3 | ±17:18 | `curl -sI http://join.pixelpeak.test/ \| head -3` | join-pagina blijft werken | `HTTP/1.1 200 OK`, `Content-Length: 3755` | PASS |
| 4 | 17:22 | Jellyfin → "Log in met PixelPeak SSO" | nieuwe SSO-login faalt | `/sso/OID/start/authentik` → "Error processing request." | PASS |
| 5 | 17:22 | break-glass `pp-breakglass` via het lokale loginformulier van Jellyfin | lukt | Jellyfin-home (zie JEL-05 rij 4) | PASS |
| 6 | 17:25 | na herstart van Authentik: SSO-login | lukt weer | Jellyfin-home via SSO (zie JEL-05 rij 6) | PASS |

Bewijs: `../evidence/week10/fail-01-fail-closed-curl.png` (rij 1–3, tijden in GMT: 16:17/16:18), `../evidence/week10/fail-01-jellyfin-sso-fails.png` (rij 4), `../evidence/week10/jel-05-break-glass-works.png` (rij 5), `../evidence/week10/jel-05-sso-restored.png` (rij 6)

**Interpretatie:**
- **Fail closed:** zonder bereikbare outpost kan Traefik de forward-auth-controle niet uitvoeren en geeft het een fout (`500`, lege body). De adminapp en de kaart tonen dan niets; er is geen terugval naar "open".
- De publieke join-pagina hangt niet af van Authentik en blijft bereikbaar.
- Nieuwe Jellyfin-logins via SSO falen; de lokale break-glassaccount werkt nog (JEL-05). Bestaande sessies lopen door (JEL-05 rij 3).
- Authentik blijft een single point of failure (risicoregister R4): beschikbaarheid gaat verloren, vertrouwelijkheid niet.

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
| 6 | 2026-12-08 | `DelmarRamcic` (whitelist, **geen** operator) | joinen via Minecraft-client | binnen | lukt (±12:25), na `deop` en `MC_OPS` leeg | PASS |

Bewijs: `../evidence/mc-01-lab-nc.png`, `../evidence/vpn-02-mc-access.png`, `../evidence/mc-persistence.png`, `../evidence/game01-docker-stats.png`

**Opmerking rij 3:** de speler was op dat moment operator (`MC_OPS`). Operators omzeilen de whitelist, dus rij 3 bewees de whitelist nog niet. Rij 6 herhaalt de join zonder operatorrechten (zie IAM-06 bevinding B en MC-02 rij 3).

---

## MC-02 – Niet-toegelaten externe gebruiker bereikt Minecraft niet; RCON dicht

| # | Datum | Bron / identiteit | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-19 | `media-test` (Tailscale) | `nc -vz -w3 100.111.224.124 25565` | time-out | `Ncat: TIMEOUT.` | PASS |
| 2 | 2026-11-19 | edge01 (lab) | `nc -vz -w3 10.20.27.103 25575` | geweigerd | `Connection refused` | PASS |
| 3 | 2026-12-08 | `DelmarRamcic` (Tailscale, in `group:mc-players`) van de whitelist, operatorrechten afgenomen | joinen | "You are not white-listed on this server" | log 12:18:27: `Disconnecting DelmarRamcic (/100.126.252.69:47534): You are not white-listed on this server!` | PASS (na fix, zie IAM-06 bevinding B) |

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

**Aanvulling 2026-12-08:** een eerste poging (12:14) slaagde ondanks `white-list=true`, omdat `DelmarRamcic` operator was (ops omzeilen de whitelist). Na `deop` en `MC_OPS` leeg in `.env` weigert de whitelist hem wel. Daarmee zijn er nu twee onafhankelijke lagen: Tailscale-ACL (rij 1) en whitelist (rij 3).
Bewijs: `../evidence/iam-06/IAM-06_D4-1_not-whitelisted_1219.png`, `../evidence/iam-06/IAM-06_D4-1_mc-log-not-whitelisted_1223.png`, `../evidence/iam-06/IAM-06_fix_deop-ops-leeg_1218.png`

---

## Configuratiecontroles (zonder test-ID)

| Datum | Controle | Resultaat |
| --- | --- | --- |
| 2026-11-12 | `sudo sshd -T` op de drie VM's | `permitrootlogin no`, `passwordauthentication no`, `kbdinteractiveauthentication no`, `allowgroups sshadmins` |
| 2026-11-17 | Tailscale admin-console → Machines | edge01, game01, media01 verbonden met `tag:edge`, `tag:game`, `tag:media`; `Expiry disabled`; geen subnetroutes of exit nodes (zie ADR-0004) |
| 2026-11-19 | Policy aangescherpt; alle VPN- en MC-tests opnieuw gedraaid | resultaten opgenomen in de tabellen hierboven (datum 2026-11-19) |
| 2026-12-08 | Authentik forward auth: providers `pp-admin` en `pp-map` (Forward auth, single application) in de embedded outpost; test vanaf edge01 zonder Traefik | `…/outpost.goauthentik.io/ping` → `204`; `…/auth/traefik` met `X-Forwarded-Host: admin.pixelpeak.test` en `map.pixelpeak.test` → `302` naar `http://auth.pixelpeak.test/application/o/authorize/?…response_type=code…` (eerste poging `404`: outpost had de nieuwe providers nog niet geladen) |
| 2026-12-08 | Authentik Check access (voorcontrole IAM-01, MAP-01, MAP-02) | `pp-admin`: `t-admin` Yes, `t-map` No · `pp-map`: `t-map` Yes, `t-admin` Yes, `t-player` No |
| 2026-12-08 | TOTP-stap adminapp | flow `pp-admin-authorization` met Authenticator Validation stage (alleen TOTP, `seconds=0`, niet geconfigureerd → registratie afdwingen); token validity `pp-admin` = `hours=1` |

Bewijs machines (2026-11-17): `../evidence/VPN-04-machines.png`

Bewijs week 10 (configuratie): `../evidence/week10/W10_check-access_pp-admin_t-admin_yes.png`, `../evidence/week10/W10_check-access_pp-admin_t-map_no.png`, `../evidence/week10/W10_check-access_pp-map_t-map_yes.png`, `../evidence/week10/W10_check-access_pp-map_t-admin_yes.png`, `../evidence/week10/W10_check-access_pp-map_t-player_no.png`, `../evidence/week10/W10_flow-pp-admin-authorization_stage-binding.png`, `../evidence/week10/W10_stage-pp-admin-totp-validate.png`, `../evidence/week10/W10_stage-pp-admin-totp-validate_not-configured.png`, `../evidence/week10/W10_provider-pp-admin_authorization-flow.png`, `../evidence/week10/W10_provider-pp-admin_token-validity-1h.png`

---

## ERR-01 – Foutpoort-oefening en herstel op Traefik-backend

- **Datum / uitvoerder:** 2026-11-19 / Delmar
- **Precondities:** `edge01` (`10.20.27.101`) met Traefik en dynamic config `routes.yml` (`join` → `http://10.20.27.102:8082`); logging naar `access.log` actief

| # | Datum | Bron | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-19 | `edge01` | `join`-backend in `routes.yml` tijdelijk op `:8999` gezet en `curl -i -H "Host: join.pixelpeak.test" http://10.20.27.101/` | `502` / `504` gateway-fout | `HTTP/1.1 504 Gateway Timeout` (met `secure-headers`) | PASS |
| 2 | 2026-11-19 | `edge01` | `access.log` (`edge01_traefik-logs`) gecontroleerd | foutstatus en `join@file` zichtbaar in log | `DownstreamStatus`/`OriginStatus`: `504`, `ServiceURL`: `http://10.20.27.102:8999`, duur ~30 s | PASS |
| 3 | 2026-11-19 | `edge01` | `join`-backend hersteld naar `:8082` (`git pull --rebase`) en `curl -sI -H "Host: join.pixelpeak.test" http://10.20.27.101/` | `200 OK` | `HTTP/1.1 200 OK` (`Etag: "6afefe02-eab"`, `nginx/1.30.6`) | PASS |

Bewijs: `../evidence/prx-504-gateway-timeout.png`

---

## IAM-01 – Adminapp vereist IT-groep en TOTP

- **Datum / uitvoerder:** 2026-12-08 / Delmar
- **Configuratie:** app `pp-admin` (proxy provider, forward auth), binding `pp-it-admins`, authorization flow `pp-admin-authorization` met TOTP-validatie (`seconds=0`, niet geconfigureerd → registratie afdwingen), token validity `hours=1`. Traefik-router `admin` met `strip-identity`, `authentik`, `secure-headers`.

| # | Tijd | Identiteit | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 16:37 | `t-media` (geen IT-groep) | `http://admin.pixelpeak.test` → inloggen | geweigerd | "Permission denied – Request has been denied." | PASS |
| 2 | 16:39 | `t-admin` (`pp-it-admins`, nog geen TOTP-toestel) | idem | gedwongen TOTP te configureren | flow "Bevestig met je authenticator-code" met QR-code en TOTP-veld (QR zwartgemaakt) | PASS |
| 3 | 16:42 | `t-admin` (na registratie + geldige code) | idem | adminapp toont naam en groepen | `PixelPeak adminapp` · `Gebruiker: Test Admin` · `Groepen: pp-it-admins` | PASS |

Voorcontrole (Finn, 16:34): Check access `pp-admin` → `t-admin` Yes, `t-map` No.

Bewijs: `../evidence/week10/iam-01-media-admin-denied.png`, `../evidence/week10/iam-01-admin-totp-prompt.png` (QR-code en client_id zwartgemaakt), `../evidence/week10/iam-01-admin-adminapp.png`, `../evidence/week10/W10_check-access_pp-admin_t-admin_yes.png`, `../evidence/week10/W10_check-access_pp-admin_t-map_no.png`

**Interpretatie:** drie lagen beslissen apart: Authentik weigert wie niet in `pp-it-admins` zit (rij 1); een IT-admin komt pas binnen na een tweede factor (rij 2–3); de adminapp zelf heeft geen login en toont alleen wat de outpost na een geslaagde controle meestuurt. De seed en QR-code zijn nergens bewaard of gefotografeerd.

---

## IAM-02 – Aangeleverde identity-header omzeilt forward auth niet

**Voormeting 2026-12-08 (edge01 → adminapp rechtstreeks, zonder Traefik):**
```
$ curl -s -H "X-authentik-username: akadmin" http://10.20.27.102:8083
PixelPeak adminapp
Gebruiker: akadmin
Groepen:
```
**Interpretatie voormeting:** de adminapp neemt een vervalste identiteitsheader blind over. Dat is alleen aanvaardbaar zolang (1) uitsluitend edge01 de backend bereikt (PRX-03 rij 1c: laptop via lab en tailnet `exit=28`) en (2) Traefik inkomende `X-authentik-*`-headers van clients verwijdert vóór forward auth. Punt 2 wordt in week 10 getest met dezelfde header via `http://admin.pixelpeak.test` (verwacht: doorverwezen naar Authentik, nooit "Gebruiker: akadmin").

**Hoofdtest 2026-12-08 (Delmar, laptop via lab → Traefik op edge01):**

| # | Tijd | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- |
| 1 | 16:43:21 | `curl -si -H "Host: admin.pixelpeak.test" -H "X-authentik-username: t-admin" -H "X-authentik-groups: pp-it-admins" http://10.20.27.101/ \| head -10` | 302 naar Authentik, geen inhoud | `HTTP/1.1 302 Found`, `Content-Length: 0` | PASS |
| 2 | 16:43:23 | idem met `Host: map.pixelpeak.test`, `X-authentik-username: t-map`, `X-authentik-groups: pp-map-viewers` | idem | `HTTP/1.1 302 Found`, `Content-Length: 0` | PASS |

Bewijs: `../evidence/week10/iam-02-spoof-admin-302.png`, `../evidence/week10/iam-02-spoof-map-302.png`

**Interpretatie hoofdtest:** dezelfde vervalste header die de adminapp rechtstreeks blind overnam (voormeting), levert via Traefik niets op: `strip-identity` wist de `X-authentik-*`-headers van de client en forward auth stuurt zonder geldige sessie door naar Authentik. Samen met PRX-03 rij 1c (backend 8083 alleen vanaf edge01) is de spoofing-route dicht.

---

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

**Bevinding:** `kandidaat1` werd aangemaakt als type **Internal**. Voor externe playtesters is **External** de bedoeling (least privilege voor buitenstaanders). Dit hoort bij de opdracht (account in pending, geen servicerechten), dus geen FAIL. Actie: user write stage van `pp-enrollment` → User type **External**; `kandidaat1` aanpassen of hertesten met `kandidaat2`. Status: **opgelost op 2026-12-08** door Delmar (user write stage → External, `kandidaat1` omgezet; zie IAM-06 precondities). Bewijs: `../evidence/iam-03-bevinding-internal.png` (type Internal op 2026-12-03).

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

In alle screenshots is de token-waarde in de adresbalk zwartgemaakt. Variant a is herkend aan de token van IAM-03; b en d zijn toegewezen op basis van de testvolgorde (beide tonen dezelfde weigering).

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
| 4 | Jellyfin via SSO als `kandidaat1` | Authentik weigert | "Permission denied – Request has been denied" (10:41); authorize-URL toont `response_type=code` + `code_challenge` (PKCE) | PASS (2026-12-08) |
| 5 | `map.pixelpeak.test` en `admin.pixelpeak.test` als pending gebruiker (`t-pending`, `pp-pending-players`) | geweigerd | kaart: "Permission denied" (2026-12-08 17:13); admin: "Permission denied", `redirect_uri` = `admin.pixelpeak.test` (2026-12-08 17:47) | PASS (2026-12-08) |

**Bewijs:**
- `../evidence/iam-05-dashboard.png`
- `../evidence/iam-05-admin-redirect.png`
- `../evidence/week10/map-02-t-pending-denied_1713.png` (rij 5, kaart)
- `../evidence/week10/iam-05-t-pending-admin-denied_1747.png` (rij 5, admin)

Opmerking: deze twee screenshots dateren van 2026-12-03 (rij 1 en 2), toen er nog geen applicaties bestonden.

- **Hertest 2026-12-08 (rij 1 en 4):** `kandidaat1` is sinds 2026-12-08 een **External**-gebruiker (bevinding IAM-03 opgelost). External-gebruikers krijgen geen Authentik-gebruikersportaal, dus de app-lijst bestaat voor hen niet; de toegang tot Jellyfin is daarom aangetoond met *Applications → Jellyfin → Check access*.
Bewijs: `../evidence/iam-06/IAM-06_D1-1_check-access-jellyfin-voor_1040.png`, `../evidence/iam-06/IAM-06_F1-2_jellyfin-sso-pending-geweigerd_1041.png`

**Opmerking rij 1:** op 2026-12-03 bestonden er nog geen applicaties in Authentik, dus "No Applications available" bewees toen nog niets. Rij 1 is daarom op 2026-12-08 herhaald met de Jellyfin-applicatie (zie hertest hierboven).

**Opmerking rij 2:** een eerste poging gaf "Not Found" door een foutieve URL (`/next=/if/admin/` als pad). Die poging telt niet; de hertest met de correcte URL staat hierboven.

---

## IAM-06 – Goedkeuring en offboarding wijzigen alleen de bedoelde rechten

- **Datum:** 2026-12-08, 10:14–12:35
- **Uitvoerders:** Delmar (IT-admin in Authentik en Jellyfin, Minecraft-speler), Finn (kandidaat, Tailscale, whitelist, bewijs bundelen). Wie goedkeurt of offboardt, test niet zelf als gebruiker.
- **Identiteiten:** `kandidaat1` (Authentik/Jellyfin), `player-test` (Tailscale), `DelmarRamcic` (whitelist)
- **Stappenplan:** `docs/testing/iam-06-stappenplan.md`

### Precondities
| Tijd | Controle | Resultaat |
| --- | --- | --- |
| 10:14 | `tailscale switch --list` | media-test, player-test, finn (actief) |
| 10:16 | user write stage `pp-enrollment-write` → User type **External** | opgeslagen (lost bevinding IAM-03 op) |
| 10:19 | `kandidaat1` → External, actief, enkel `pp-pending-players` | OK |
| 10:16 (log) | `whitelist list` | DelmarRamcic stond **al** op de whitelist (na 03/12 teruggezet) |

### Fase 1 – vóór goedkeuring
| # | Tijd | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- |
| 1.1 | 10:34 | `kandidaat1` → Authentik-portaal | geen apps | "Interface can only be accessed by internal users" | PASS |
| 1.2 | 10:40 | Check access Jellyfin → `kandidaat1` | No | Passing **No** | PASS |
| 1.3 | 10:41 | Jellyfin-SSO als `kandidaat1` | Authentik weigert | "Permission denied" | PASS |
| 1.4 | 10:50 | player-test → `nc -vz -w3 100.111.224.124 25565` | verbonden (zit nog in `group:mc-players`) | `Connected to 100.111.224.124:25565` | PASS |

### Fase 2 – goedkeuring
| # | Tijd | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- |
| 2.1 | 10:44:02 | Delmar: `kandidaat1` → `pp-pending-players` eraf, `pp-media-users` erbij | enkel `pp-media-users`, geen superuser | idem; event *Model updated* (group `pp-media-users`) | PASS |
| 2.2 | 10:45 | Check access Jellyfin → `kandidaat1` | Yes | Passing **Yes** | PASS |
| 2.3 | 10:56–10:57 | `kandidaat1` via SSO in Jellyfin | bibliotheek zichtbaar | Jellyfin-home met bibliotheek `films` | PASS |
| 2.4 | 11:12:59, 11:16:23 | Delmar joint Minecraft via Tailscale | joint | log: `DelmarRamcic joined the game` | PASS (na bevinding A) |

### Fase 3 – offboarding
| # | Tijd | Systeem | Actie | Resultaat |
| --- | --- | --- | --- | --- |
| 3.1 | 11:25:31 | Minecraft | `whitelist remove DelmarRamcic` (+ `kick`; Delmar was al offline sinds 11:18) | log: `Removed DelmarRamcic from the whitelist` |
| 3.2 | 11:25:48 | Authentik | `kandidaat1` → Deactivate | Active: No |
| 3.3 | 11:26:40 | Authentik | groepen afgenomen | "No objects found" |
| 3.4 | ±11:26 | Authentik | sessies verwijderd | gedaan (bevestigd door Delmar, geen screenshot) |
| 3.5 | 11:30 → 11:31 | Jellyfin | devices van `kandidaat1` (10:38, 10:56) verwijderd | 11 → 9 devices |
| 3.6 | 11:34 | Jellyfin | `kandidaat1` → "Disable this user" | aangevinkt |
| 3.7 | 11:34 | Tailscale | player-test uit `group:mc-players`; zijn policy-test `accept` → `deny` | *Update policy file for tailnet* |

### Fase 4 – controles
| # | Tijd | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- |
| 4.1 | 11:37 | open Jellyfin-tabblad van `kandidaat1` herladen | geen toegang | loginscherm, sessie weg | PASS |
| 4.2 | 11:41:04 / 11:43 | nieuwe SSO-login `kandidaat1` | geweigerd | "Invalid password"; event *Failed login* | PASS |
| 4.3 | 11:46 | player-test → `nc -vz -w3 100.111.224.124 25565` | time-out | `Ncat: TIMEOUT.` | PASS |
| 4.4 | 11:34 | Tailscale Logs → Configuration | wijziging gelogd | *Update policy file for tailnet* (actor Finn) | PASS |
| 4.5 | 11:51 | Authentik-events | deactivatie gelogd | *Model updated* 11:25:48 + 11:26:40, *Failed login* 11:41:04 | PASS |
| 4.6 | 12:14 | Delmar joint na whitelist remove | "not white-listed" | joint **toch** | FAIL → bevinding B |
| 4.6b | 12:18:27 | hertest na `deop` | "not white-listed" | log: `Disconnecting DelmarRamcic (/100.126.252.69:47534): You are not white-listed on this server!` + melding in de client | PASS |

### Fase 5 – terugzetten
- DelmarRamcic terug op de whitelist (±12:25) en joint als gewone speler, **zonder** operatorrechten → PASS.
- Finn terug op het eigen Tailscale-account.
- player-test bewust offboarded gelaten (uit `group:mc-players`, policy-test `deny`); terugzetten alleen als een latere test hem als speler nodig heeft.
- `kandidaat1` blijft gedeactiveerd (bewijs van de offboarding).

### Bevindingen
**A – Delmar (IT-admin) had geen speltoegang (11:05).** Time-out op `100.111.224.124:25565`, terwijl `tailscale ping` wel antwoordde → ACL-weigering. Oorzaak (Logs → Configuration): Delmar zat nooit in `group:mc-players` en zijn policy-test eiste expliciet `"deny": ["tag:game:25565", ...]`. Geen regressie: de policy deed wat ze moest doen (IT-admin ≠ speler). Fix om 11:12 (Delmar): toegevoegd aan `group:mc-players`, `tag:game:25565` van zijn `deny`- naar zijn `accept`-lijst. `tag:media:8096` en `tag:game:8081` blijven geweigerd.

**B – Operator omzeilt de whitelist (12:12–12:18).** Na `whitelist remove` (12:12:55) kon Delmar toch joinen, ondanks `white-list=true` en `enforce-whitelist=true`. Oorzaak: `ops.json` bevatte `DelmarRamcic` (level 4), gevuld via `OPS: ${MC_OPS}` uit `game01/.env`. Operators omzeilen de whitelist. Tot dan hing zijn toegang dus alleen van de Tailscale-ACL af. Fix: `deop DelmarRamcic` → `ops.json` = `[]` (12:18), `MC_OPS` leeg in `.env`, na herstart blijft `ops.json` `[]` (12:22). Hertest 4.6b PASS. Daarbij vastgesteld: `WHITELIST: ${MC_WHITELIST}` zet een verwijderde speler bij een herstart terug → offboarding moet ook `.env` aanpassen (opgenomen in `enrollment-lifecycle.md` §5).

**C – Precondities fase 1 tijdelijk niet geldig (10:23–10:39).** Delmar voegde `kandidaat1` om 10:23:24 te vroeg toe aan `pp-media-users`; om 10:38:52 lukte daardoor een SSO-login (event *Application authorized*, client-IP van Finns laptop, Jellyfin-device 10:38). Om 10:39:46 teruggedraaid (bevestigd door Delmar). Fase 1 (10:40, 10:41) gebeurde ná het herstel en blijft geldig. De auditlog maakte de afwijking volledig reconstrueerbaar.

### Interpretatie
- Goedkeuring en offboarding raken drie losse systemen (Authentik, Tailscale, whitelist) plus de Jellyfin-sessies. Elk systeem moest apart aangepast worden; de checklist in `enrollment-lifecycle.md` vangt dat op.
- Twee onafhankelijke lagen voor Minecraft werken pas sinds bevinding B: Tailscale-ACL (netwerk) en whitelist (applicatie).
- De policy-tests van Tailscale dwingen bewuste wijzigingen af: zowel bij het offboarden van player-test (3.7) als bij Delmars speltoegang (bevinding A) moest de test mee aangepast worden.
- Authentik verraadt niet dat een account gedeactiveerd is ("Invalid password") → geen user-enumeratie; de auditlog registreert de poging wel.
- Niet apart getest: of een lopende Jellyfin-sessie een Authentik-deactivatie alléén overleeft (devices werden vóór de hertest verwijderd).

### Bewijs (`../evidence/iam-06/`)
| Stap | Bestand |
| --- | --- |
| precondities | `IAM-06_F0-1_tailscale-switch-list_1014.png`, `IAM-06_F0-2_whitelist-list-geen-output_1018.png` (geen terminaloutput: antwoord staat in de log, zie F4-5), `IAM-06_D0-1_user-write-stage-external_1016.png`, `IAM-06_D0-2_kandidaat1-external_1019.png` |
| fase 1 | `IAM-06_D1-1_check-access-jellyfin-voor_1040.png`, `IAM-06_F1-2_jellyfin-sso-pending-geweigerd_1041.png`, `IAM-06_F1-3_nc-player-test-ok_1050.png` |
| fase 2 | `IAM-06_D2-1_kandidaat1-groep-media-users_1044.png`, `IAM-06_D2-1b_check-access-jellyfin-na_1045.png`, `IAM-06_F2-3_jellyfin-kandidaat1-ok_1057.png`, `IAM-06_D2-2_minecraft-join-ok.png`, `IAM-06_F2-5_mc-log-joined_1116.png`, `IAM-06_D2-3_authentik-events-goedkeuring_1124.png` |
| fase 3 | `IAM-06_F3-1_whitelist-remove-kick_1125.png`, `IAM-06_D3-1_kandidaat1-inactive_1125.png`, `IAM-06_D3-2_kandidaat1-groepen-leeg_1126.png`, `IAM-06_D3-4_jellyfin-devices-voor_1130.png`, `IAM-06_D3-4_jellyfin-devices-na_1131.png`, `IAM-06_D3-5_jellyfin-user-disabled_1134.png`, `IAM-06_F3-2_tailscale-policy-update_1134.png` |
| fase 4 | `IAM-06_F4-1_jellyfin-sessie-weg_1137.png`, `IAM-06_F4-2_sso-login-inactive-geweigerd_1143.png`, `IAM-06_F4-3_nc-player-test-timeout_1146.png`, `IAM-06_D4-2_authentik-events-offboarding_1151.png`, `IAM-06_F4-5_mc-log-leeg-since15m_1154.png` (lege grep: venster te klein), `IAM-06_F4-5_mc-log-since3h_1210.png`, `IAM-06_D4-1_not-whitelisted_1219.png`, `IAM-06_D4-1_mc-log-not-whitelisted_1223.png` |
| bevindingen | `IAM-06_bevinding_minecraft-timeout-acl.png`, `IAM-06_bevinding_acl-oorzaak-policy-diff_1112.png`, `IAM-06_fix_deop-ops-leeg_1218.png`, `IAM-06_fix_ops-leeg-na-herstart_1222.png`, `IAM-06_afwijking_app-authorized-kandidaat1_1038.png` |

E-mailadressen zijn vervangen door pseudoniemen; `state`/`code_challenge` zijn zwartgemaakt.
