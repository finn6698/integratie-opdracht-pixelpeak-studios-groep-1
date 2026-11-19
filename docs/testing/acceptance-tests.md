# Acceptatietests – PixelPeak Studios

## Inhoud

1. PVE-01 – Resourcecheck Proxmox
2. MGT-01 – SSH enkel met sleutel
3. Netwerk- & firewallvalidatie
4. SEC-01 – Docker-poort 8082
5. Week 5 – Tailscale (MGT-01, VPN-04, VPN-01, VPN-03, VPN-04 gelaagd)
6. GAME-01 – Minecraft
7. DNS-01 – Split DNS
8. Hertests na aanscherping (2026-11-19)

---

## PVE-01 – Resourcecheck Proxmox

| ID | Datum/tijd | Beschrijving | Resultaat |
|----|------------|--------------|-----------|
| PVE-01 | 2026-11-12 11:20 CET | Eerste meting: 3 VM's aan (edge01, media01, game01), nog geen diensten geïnstalleerd | RAM 8,37 / 14,5 GiB gebruikt (58%), 6,18 GiB beschikbaar; CPU ca. 4%; root-FS 4,7G van 64G gebruikt (60G vrij); local-zfs 7,2 van 66,3 GiB gebruikt (59 GiB vrij) |

### Uitleg
Dit is de nulmeting. Genoeg RAM en schijfruimte vrij om Traefik, Authentik, Jellyfin en Minecraft te draaien. Na de installaties (week 8–11) herhaal ik de meting als PVE-02 en vergelijk ik.

### Ruwe uitvoer
```
Thu Nov 12 11:20:57 AM CET 2026

Filesystem        Size  Used Avail Use% Mounted on
rpool/ROOT/pve-1   64G  4.7G   60G   8% /

Name             Type     Status     Total (KiB)      Used (KiB) Available (KiB)        %
local             dir     active        62652544          774784        61877760    1.24%
local-zfs     zfspool     active        69469464         7591624        61877840   10.93%
```

---

## MGT-01 – SSH enkel met sleutel, geen root, enkel groep sshadmins

Uitvoerder: Delmar · Datum: 2026-11-12 · Vanaf: 10.21.2.100 (ADMIN_IPS)

| ID | VM | Actie | Verwacht | Werkelijk | Status |
|----|----|-------|----------|-----------|--------|
| MGT-01 | edge01 (10.20.27.101) | `ssh -i ~/.ssh/id_ed25519_pixelpeak ppadmin@10.20.27.101` | login lukt zonder wachtwoord | login lukt | PASS |
| MGT-01 | edge01 | `ssh -o PubkeyAuthentication=no ppadmin@10.20.27.101` | Permission denied (publickey) | Permission denied (publickey) | PASS |
| MGT-01 | edge01 | `ssh root@10.20.27.101` | geweigerd | Permission denied (publickey) | PASS |
| MGT-01 | media01 (10.20.27.102) | `ssh -i ~/.ssh/id_ed25519_pixelpeak ppadmin@10.20.27.102` | login lukt zonder wachtwoord | login lukt | PASS |
| MGT-01 | media01 | `ssh -o PubkeyAuthentication=no ppadmin@10.20.27.102` | Permission denied (publickey) | Permission denied (publickey) | PASS |
| MGT-01 | media01 | `ssh root@10.20.27.102` | geweigerd | Permission denied (publickey) | PASS |
| MGT-01 | game01 (10.20.27.103) | `ssh -i ~/.ssh/id_ed25519_pixelpeak ppadmin@10.20.27.103` | login lukt zonder wachtwoord | login lukt | PASS |
| MGT-01 | game01 | `ssh -o PubkeyAuthentication=no ppadmin@10.20.27.103` | Permission denied (publickey) | Permission denied (publickey) | PASS |
| MGT-01 | game01 | `ssh root@10.20.27.103` | geweigerd | Permission denied (publickey) | PASS |

### Actieve configuratie
Controle met `sudo sshd -T | grep -Ei 'permitrootlogin|passwordauth|kbdinteractive|allowgroups'`. Op alle drie de VM's:
```
permitrootlogin no
passwordauthentication no
kbdinteractiveauthentication no
allowgroups sshadmins
```

---

## Netwerk- & firewallvalidatie

| Test # | Bron | Doel | Exacte opdracht | Exacte uitvoer | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | `edge01` | `10.20.27.102:22` | `nc -vz -w3 10.20.27.102 22` | `nc: connect to 10.20.27.102 port 22 (tcp) timed out: Operation now in progress` | Geslaagd (geblokkeerd) |
| 2 | `edge01` | `10.20.27.103:22` | `nc -vz -w3 10.20.27.103 22` | `nc: connect to 10.20.27.103 port 22 (tcp) timed out: Operation now in progress` | Geslaagd (geblokkeerd) |
| 3 | `media01` | `10.20.27.101:22` | `nc -vz -w3 10.20.27.101 22` | `10.20.27.101: inverse host lookup failed: Unknown host` <br> `(UNKNOWN) [10.20.27.101] 22 (ssh) : Connection timed out` | Geslaagd (geblokkeerd) |

---

## SEC-01 – Bereikbaarheid Docker-poort 8082 (`media01`)

Uitvoerder: Delmar · Datum: 2026-11-16 · Vanaf: Delmar & `media01` (`10.20.27.102`)

| ID | VM | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- |
| SEC-01 | media01 (10.20.27.102) | `curl -I http://10.20.27.102:8082` (lokaal op `media01`) | `HTTP/1.1 200 OK` | `HTTP/1.1 200 OK` | PASS |
| SEC-01 | media01 (10.20.27.102) | `curl -I --max-time 3 http://10.20.27.102:8082` (vanaf `Delmar`) | `Connection timed out` (geblokkeerd door firewall/ACL) | `curl: (28) Connection timed out after 3002 milliseconds` | PASS |

---

## Week 5 – Tailscale

Dit deel bevat de uitgevoerde acceptatietests voor de Tailscale-configuratie en netwerk-ACL's binnen het project.

### Overzicht van testresultaten

| Test-ID | Categorie | Actie / Testcommando | Verwacht resultaat | Status / Beslist door |
| :--- | :--- | :--- | :--- | :--- |
| **MGT-01** | Beheer | Vanaf laptop:<br>`ssh -i ~/.ssh/id_ed25519_pixelpeak ppadmin@100.103.158.2` | Succesvolle SSH-verbinding (Tailscale-ACL voor IT-admin + SSH-sleutel). | **Geslaagd** <br>*(Tailscale-ACL + SSHD)* |
| **VPN-04** <br>*(v1)* | Configuratie | Controle van het `Machines`-overzicht in de Tailscale Admin Console | Alle 3 de nodes (`edge01`, `game01`, `media01`) zijn verbonden met de juiste tags (`tag:edge`, `tag:game`, `tag:media`), key-expiry staat uit (`Expiry disabled`) en er zijn geen subnetroutes of exit nodes geconfigureerd. | **Geslaagd** <br>*(Tailscale Admin Console)* |
| **VPN-01** <br>*(v1)* | Netwerk / ACL | Vanaf laptop:<br>`nc -vz -w3 100.66.30.11 80` | Verbinding geweigerd (`refused`) en **geen time-out** (ACL staat poort 80 toe, Traefik draait nog niet). | **Geslaagd** <br>*(Tailscale-ACL)* |
| **VPN-01** <br>*(Negatief)* | Netwerk / ACL | Vanaf laptop:<br>`nc -vz -w3 100.103.158.2 8096` | Verbinding eindigt in een **time-out** (poort 8096 wordt geblokkeerd door ACL). | **Geslaagd** <br>*(Tailscale-ACL)* |

Toelichting bij VPN-04 (v1): `edge01` (`100.66.30.11`), `game01` (`100.111.224.124`) en `media01` (`100.103.158.2`) zijn zichtbaar met hun respectievelijke tags, `Expiry disabled` en zonder actieve subnetroutes of exit nodes.

---

### VPN-03 – media-only gebruiker bereikt Minecraft niet

- **Datum / uitvoerder:** 2026-11-17 / Finn
- **Identiteit:** media-test (via `tailscale switch`)
- **Preconditie:** media-test zit niet in `group:mc-players`; Minecraft draait nog niet
- **Actie:** `nc -vz -w3 <GAME_TS_IP> 25565`
- **Verwacht:** time-out (geblokkeerd door Tailscale-ACL)
- **Werkelijk:** time-out
- **Status:** PASS (herhalen in week 6 als Minecraft draait)
- **Bewijs:**
  ```
  $ tailscale status | head -1
  100.x.y.z   laptop-finn   media-test@   linux   -
  $ nc -vz -w3 100.x.y.z 25565
  Ncat: TIMEOUT.
  ```

---

### VPN-04 – gelaagde toegang voor een playtester

**Doel:** aantonen dat een playtester wel de proxy bereikt, maar geen Jellyfin-toegang krijgt en geen SSH. Elke laag weigert zelfstandig.

- **Datum / uitvoerder:** 2026-11-17 / Finn
- **Identiteiten:** player-test (lid van `group:mc-players`), eigen IT-admin-account (lid van `group:it-admins`)
- **Preconditie:** Tailscale-policy met `tests` actief; Traefik en Authentik draaien nog niet

| # | Laag | Identiteit | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Tailscale-ACL → edge01 | player-test | `nc -vz -w3 <EDGE_TS_IP> 80` | pad open | `Connection refused` (pad open, nog geen Traefik) | PASS (netwerk) |
| 2 | Authentik → Jellyfin | player-test | Jellyfin openen via `jellyfin.pixelpeak.test` | Authentik weigert ("Permission denied") | nog niet uitvoerbaar | BLOCKED (week 9) |
| 3 | Tailscale-ACL → SSH | player-test | `nc -vz -w3 <MEDIA_TS_IP> 22` | time-out | `TIMEOUT` | PASS |
| 4 | sshd → sleutel vereist | eigen account (netwerk toegelaten) | `ssh ppadmin@<MEDIA_TS_IP>` zonder `-i` | `Permission denied (publickey)` | `Permission denied (publickey)` | PASS |
| 5 | sshd → met geldige sleutel | eigen account | `ssh -i ~/.ssh/id_ed25519_pixelpeak ppadmin@<MEDIA_TS_IP>` | inloggen lukt | ingelogd als `ppadmin@media01` | PASS (controle) |

**Bewijs (geredigeerd):**
```
# 1 – player-test actief
sudo tailscale switch --list
5540  pixelpeakstudios1@gmail.com  pixelpeaktestplayer@gmail.com*
$ nc -vz -w3 100.66.30.11 80
Ncat: Connection refused.

# 3 – player-test actief
sudo tailscale switch --list
5540  pixelpeakstudios1@gmail.com  pixelpeaktestplayer@gmail.com*
$ nc -vz -w3 100.103.158.2 22
Ncat: TIMEOUT.

# 4 – eigen account actief, zonder sleutel
$ ssh ppadmin@100.103.158.2
This host key is known by the following other names/addresses:
    ~/.ssh/known_hosts:19: 10.20.27.102
ppadmin@100.103.158.2: Permission denied (publickey).

# 5 – eigen account, met sleutel
$ ssh -i ~/.ssh/id_ed25519_pixelpeak ppadmin@100.103.158.2
ppadmin@media01:~$
```

**Interpretatie:**
- Lidmaatschap van het tailnet geeft de playtester alleen het pad naar Traefik (rij 1), geen SSH (rij 3). Dat is deny by omission in de Tailscale-ACL.
- Zelfs met netwerktoegang weigert sshd zonder geldige sleutel (rij 4). SSH is dus een aparte laag, los van Tailscale en Authentik.
- Rij 2 bewijst later dat netwerktoegang tot de proxy nog geen applicatietoegang geeft.

**Algemene status:** gedeeltelijk PASS, rij 2 BLOCKED tot week 9.
**Vervolg:** "VPN-04 rij 2 uitvoeren na Jellyfin-OIDC". Rij 1 herhalen als Traefik draait (verwacht: `Connected`).

---

## GAME-01 – Minecraft Server Deploy, Netwerk, Tailscale ACL & Persistentie

Uitvoerder: Delmar & Finn · Datum: 2026-11-17 · Vanaf: `game01` (`10.20.27.103` / Tailscale `100.111.224.124`)

| ID | Testomschrijving | Actie / Commando | Verwacht | Werkelijk | Status |
|----|------------------|------------------|----------|-----------|--------|
| **MC-01** | Lab-netwerk bereikbaarheid | `nc -vz -w3 10.20.27.103 25565` (vanaf `edge01`) | Verbinding slaagt | `Connection to 10.20.27.103 25565 port [tcp/*] succeeded!` | PASS |
| **MC-02** | Tailscale bereikbaarheid (Speler) | `nc -vz -w3 100.111.224.124 25565` (ingelogd als `pixelpeaktestplayer@gmail.com`) | Verbinding slaagt | `Ncat: Connected to 100.111.224.124:25565` | PASS |
| **VPN-02** | Toegang voor geautoriseerde speler | Openen Minecraft multiplayer / Tailscale verbinding | Toegang toegestaan voor groep `mc-players` | Verbinding en inloggen op server lukt | PASS |
| **VPN-03** | Blokkade voor niet-spelers | `nc -vz -w3 100.111.224.124 25565` (ingelogd met media/admin account) | Time-out (geblokkeerd door Tailscale-ACL) | `Ncat: TIMEOUT.` | PASS |
| **RCON** | Beheerderspoort beveiliging | `nc -vz -w3 10.20.27.103 25575` (vanaf `edge01`) | Poort gesloten / geweigerd | `Connection refused` | PASS |
| **PERS** | Data persistentie na herstart | `sudo docker compose down` en `sudo docker compose up -d` | Server start met behoud van wereld en whitelist | Container start foutloos op, volume (`mc-data`) behouden | PASS |
| **RES** | Resource-meting container | `sudo docker stats --no-stream` | CPU en RAM binnen gestelde limieten (`cpus: 1.5`, `mem: 2560m`) | CPU ~12%, RAM ~1.42 GiB / 2.5 GiB | PASS |

### Uitleg
De Minecraft-server is succesvol geïsoleerd en beveiligd op `game01` via Docker Compose (`itzg/minecraft-server:2026.10.1-java21`, versie `1.21.11`). Netwerktoegang is strak afgedicht: het lab en geautoriseerde Tailscale-spelers (`group:mc-players`) hebben bereik op poort `25565`, terwijl niet-geautoriseerde accounts via Tailscale ACLs geweigerd worden. De RCON-beheerderspoort (`25575`) blijft veilig gesloten vanaf buiten. Data-persistentie en resource-limieten zijn gecontroleerd en stabiel bevonden.

---

## DNS-01 – Jellyfin, wereldkaart en Minecraft via Split DNS

**Doel:** aantonen dat `pixelpeak.test` per ingang het juiste adres geeft: labadressen voor labclients, Tailscale-adressen voor tailnet-clients.

- **Datum / uitvoerder:** 2026-11-17 / Finn
- **Preconditie:** CoreDNS 1.14.7 op edge01 (host-modus, bind op 10.20.27.101 en 100.66.30.11); Split DNS in Tailscale: `pixelpeak.test` → 100.66.30.11

| # | Ingang | Client / identiteit | Naam | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Tailscale | laptop, eigen account | jellyfin.pixelpeak.test | 100.66.30.11 | 100.66.30.11 | PASS |
| 2 | Tailscale | laptop, eigen account | map.pixelpeak.test | 100.66.30.11 | 100.66.30.11 | PASS |
| 3 | Tailscale | laptop, eigen account | minecraft.pixelpeak.test | 100.111.224.124 | 100.111.224.124 | PASS |
| 4 | Lab | laptop, Tailscale uit, `resolvectl domain wlo1 ~pixelpeak.test` | jellyfin.pixelpeak.test | 10.20.27.101 | 10.20.27.101 | PASS |
| 5 | Lab | idem | map.pixelpeak.test | 10.20.27.101 | 10.20.27.101 | PASS |
| 6 | Lab | idem | minecraft.pixelpeak.test | 10.20.27.103 | 10.20.27.103 | PASS |

**Bewijs (geredigeerd):**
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

# CoreDNS-log op edge01 (vraag van de laptop via Tailscale)
[INFO] 100.75.153.112:39508 - "A IN jellyfin.pixelpeak.test." NOERROR
[INFO] 100.75.153.112:38996 - "A IN minecraft.pixelpeak.test." NOERROR
```

**Interpretatie:**
- Dezelfde naam geeft een ander adres naargelang de ingang. Zo gaat webverkeer via Tailscale naar het Tailscale-entrypoint van Traefik, en via het lab naar het lab-entrypoint.
- Tailnet-clients hoeven niets in te stellen: Tailscale stuurt alleen `pixelpeak.test` naar CoreDNS; andere domeinen blijven bij de normale resolver.

---

## Hertests na aanscherping (2026-11-19)

Uitvoerder: Delmar · Datum: 2026-11-19 · Vanaf: externe client (laptop) & lab-VM (`edge01`)

| ID | Datum | Identiteit / Bron | Actie / Commando | Werkelijk | Status | Bewijs |
|----|-------|-------------------|------------------|-----------|--------|--------|
| **VPN-01** | 2026-11-19 | `media-user` (`pixelpeakmediatest@gmail.com`) op laptop | `nc -vz -w3 100.66.30.11 80` (na aanscherping) | `Connection refused.` (geen time-out; pad naar `edge01` open) | PASS | `../evidence/VPN-01-nc-edge80.png` |
| **VPN-01** | 2026-11-19 | `media-user` (`pixelpeakmediatest@gmail.com`) op laptop | `nc -vz -w3 100.103.158.2 8096` (na aanscherping) | `Ncat: TIMEOUT.` (geblokkeerd door Tailscale-ACL) | PASS | `../evidence/VPN-01-nc-media8096.png` |
| **VPN-02** | 2026-11-19 | `playtester` (`pixelpeaktestplayer@gmail.com`) op laptop | `nc -vz -w3 100.111.224.124 25565` (na aanscherping) | `Ncat: Connected to 100.111.224.124:25565.` | PASS | `../evidence/mc-02-tailscale-nc.png` |
| **VPN-02** | 2026-11-19 | `playtester` (`pixelpeaktestplayer@gmail.com`) op client | Minecraft / Tailscale verbinding naar `game01` (na aanscherping) | Toegang toegestaan voor speler | PASS | `../evidence/vpn-02-mc-access.png` |
| **VPN-03** | 2026-11-19 | `media-user` (`pixelpeakmediatest@gmail.com`) op laptop | `nc -vz -w3 100.111.224.124 25565` (na aanscherping) | `Ncat: TIMEOUT.` (geblokkeerd door Tailscale-ACL) | PASS | `../evidence/vpn-03-nc-game25565.png` |
| **VPN-04** | 2026-11-19 | `playtester` (`pixelpeaktestplayer@gmail.com`) op laptop | `nc -vz -w3 100.111.224.124 22` en `nc -vz -w3 100.103.158.2 22` (na aanscherping) | Beide geven `Ncat: TIMEOUT.` (geen SSH-toegang) | PASS | `../evidence/vpn-04-playtester-ssh.png` |
| **VPN-04** | 2026-11-19 | `playtester` (`pixelpeaktestplayer@gmail.com`) op laptop | `nc -vz -w3 100.103.158.2 8096` en `nc -vz -w3 100.111.224.124 8081` (na aanscherping) | Beide geven `Ncat: TIMEOUT.` (geen directe backend-toegang) | PASS | `../evidence/vpn-04-playtester-backends.png` |
| **MC-01** | 2026-11-19 | Lab-VM (`edge01`) naar `10.20.27.103:25565` | `nc -vz -w3 10.20.27.103 25565` (na aanscherping) | Verbinding met poort 25565 slaagt | PASS | `../evidence/mc-01-lab-nc.png` |
| **MC-02** | 2026-11-19 | `playtester` (`pixelpeaktestplayer@gmail.com`) op laptop | `nc -vz -w3 100.111.224.124 25565` (na aanscherping) | `Ncat: Connected to 100.111.224.124:25565.` | PASS | `../evidence/mc-02-tailscale-nc.png` |
| **RCON** | 2026-11-19 | Lab-VM (`edge01`) naar `10.20.27.103:25575` | `nc -vz -w3 10.20.27.103 25575` (na aanscherping) | Poort 25575 gesloten / geweigerd | PASS | `../evidence/mc-rcon-closed.png` |
| **PERS** | 2026-11-19 | `game01` container (`mc`) | `docker compose down` en `docker compose up -d` (na aanscherping) | Server start op met behoud van data en volume | PASS | `../evidence/mc-persistence.png` |
| **RES** | 2026-11-19 | `game01` container (`mc`) | `docker stats --no-stream` (na aanscherping) | CPU- en RAM-gebruik binnen ingestelde limieten | PASS | `../evidence/game01-docker-stats.png` |


### WEB-01 – Uitnodigingspagina zonder login, lokaal en via Tailscale

- **Datum / uitvoerder:** 2026-11-19 / Finn
- **Preconditie:** Traefik op edge01 (entrypoints `lab` en `tailnet`), join-container op media01
- **Identiteit:** geen login nodig; laptop als labclient en als tailnet-client (eigen account)

| # | Ingang | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- |
| 1 | lab | `curl -sI -H "Host: join.pixelpeak.test" http://10.20.27.101/` | 200, zonder login | 200 OK | PASS |
| 2 | Tailscale | `curl -sI http://join.pixelpeak.test/` | 200, zonder login | 200 OK | PASS |

**Bewijs:** beide antwoorden met `ETag: "6afefe02-eab"` en de Traefik-headers `Referrer-Policy`, `X-Content-Type-Options`, `X-Frame-Options`.
**Status:** PASS

---

### WEB-02 – Uitnodigingspagina draait op media01, alleen edge01 bereikt de backend

- **Datum / uitvoerder:** 2026-11-19 / Finn

| # | Bron | Actie | Verwacht | Werkelijk | Status |
| --- | --- | --- | --- | --- | --- |
| 1 | edge01 | `curl -sI http://10.20.27.102:8082` | 200 | 200 OK, `Server: nginx/1.30.6` | PASS |
| 2 | laptop | `nc -vz -w3 10.20.27.102 8082` | time-out | `Ncat: TIMEOUT.` | PASS |

**Interpretatie:** de container draait op media01 (rij 1, zelfde ETag als via Traefik). De nftables-chain `backends` op media01 dropt verkeer naar 8082 dat niet van 10.20.27.101 komt (rij 2).
**Status:** PASS

---

### PRX-01 – Traefik routeert correct (deel 1: join-pagina)

- **Datum / uitvoerder:** 2026-11-19 / Finn

| Route | Lab | Tailscale | Status |
| --- | --- | --- | --- |
| join.pixelpeak.test | 200 | 200 | PASS |
| jellyfin.pixelpeak.test | setup-wizard bereikbaar | – | gedeeltelijk |
| auth.pixelpeak.test | – | – | BLOCKED (week 9) |
| admin.pixelpeak.test | – | – | BLOCKED (week 10) |
| map.pixelpeak.test | – | – | BLOCKED (week 8, kaart / week 10, forward auth) |

**Status:** gedeeltelijk PASS. Aanvullen zodra de andere routes bestaan.

---

### PRX-02 – Jellyfin-poort 8096 niet rechtstreeks bereikbaar

- **Datum / uitvoerder:** 2026-11-19 / Finn
- **Actie:** vanaf de laptop `nc -vz -w3 10.20.27.102 8096`
- **Verwacht:** time-out
- **Werkelijk:** `Ncat: TIMEOUT.`
- **Interpretatie:** 8096 is gebonden aan 10.20.27.102 en de nftables-chain `backends` laat alleen 10.20.27.101 door. Jellyfin is alleen bereikbaar via `jellyfin.pixelpeak.test` (Traefik).
- **Status:** PASS (herhalen via Tailscale: `nc -vz -w3 100.103.158.2 8096` → time-out)
