# Testmatrix – PVE-01 (resourcecheck Proxmox)

| ID | Datum/tijd | Beschrijving | Resultaat | Bewijs |
|----|------------|--------------|-----------|--------|
| PVE-01 | 2026-11-12 11:20 CET | Eerste meting: 3 VM's aan (edge01, media01, game01), nog geen diensten geïnstalleerd | RAM 8,37 / 14,5 GiB gebruikt (58%), 6,18 GiB beschikbaar; CPU ca. 4%; root-FS 4,7G van 64G gebruikt (60G vrij); local-zfs 7,2 van 66,3 GiB gebruikt (59 GiB vrij) | docs/evidence/PVE-01.png (btop), docs/evidence/PVE-01b.png (df/pvesm) |

## Uitleg
Dit is de nulmeting. Genoeg RAM en schijfruimte vrij om Traefik, Authentik, Jellyfin en Minecraft te draaien. Na de installaties (week 8–11) herhaal ik de meting als PVE-02 en vergelijk ik.

## Ruwe uitvoer
```
Thu Nov 12 11:20:57 AM CET 2026

Filesystem        Size  Used Avail Use% Mounted on
rpool/ROOT/pve-1   64G  4.7G   60G   8% /

Name             Type     Status     Total (KiB)      Used (KiB) Available (KiB)        %
local             dir     active        62652544          774784        61877760    1.24%
local-zfs     zfspool     active        69469464         7591624        61877840   10.93%
```


# MGT-01: SSH enkel met sleutel, geen root, enkel groep sshadmins

Uitvoerder: Delmar · Datum: 2026-11-12 · Vanaf: 10.21.2.100 (ADMIN_IPS)

| ID | VM | Actie | Verwacht | Werkelijk | Status | Bewijs |
|----|----|-------|----------|-----------|--------|--------|
| MGT-01 | edge01 (10.20.27.101) | `ssh -i ~/.ssh/id_ed25519_pixelpeak ppadmin@10.20.27.101` | login lukt zonder wachtwoord | login lukt | PASS | ../evidence/MGT-01-edge01.png |
| MGT-01 | edge01 | `ssh -o PubkeyAuthentication=no ppadmin@10.20.27.101` | Permission denied (publickey) | Permission denied (publickey) | PASS | ../evidence/MGT-01-edge01.png |
| MGT-01 | edge01 | `ssh root@10.20.27.101` | geweigerd | Permission denied (publickey) | PASS | ../evidence/MGT-01-edge01.png |
| MGT-01 | media01 (10.20.27.102) | `ssh -i ~/.ssh/id_ed25519_pixelpeak ppadmin@10.20.27.102` | login lukt zonder wachtwoord | login lukt | PASS | ../evidence/MGT-01-media01.png |
| MGT-01 | media01 | `ssh -o PubkeyAuthentication=no ppadmin@10.20.27.102` | Permission denied (publickey) | Permission denied (publickey) | PASS | ../evidence/MGT-01-media01.png |
| MGT-01 | media01 | `ssh root@10.20.27.102` | geweigerd | Permission denied (publickey) | PASS | ../evidence/MGT-01-media01.png |
| MGT-01 | game01 (10.20.27.103) | `ssh -i ~/.ssh/id_ed25519_pixelpeak ppadmin@10.20.27.103` | login lukt zonder wachtwoord | login lukt | PASS | ../evidence/MGT-01-game01.png |
| MGT-01 | game01 | `ssh -o PubkeyAuthentication=no ppadmin@10.20.27.103` | Permission denied (publickey) | Permission denied (publickey) | PASS | ../evidence/MGT-01-game01.png |
| MGT-01 | game01 | `ssh root@10.20.27.103` | geweigerd | Permission denied (publickey) | PASS | ../evidence/MGT-01-game01.png |

## Bewijs: SSH-tests per VM

### edge01
![MGT-01 edge01](../evidence/MGT-01-edge01.png)

### media01
![MGT-01 media01](../evidence/MGT-01-media01.png)

### game01
![MGT-01 game01](../evidence/MGT-01-game01.png)

## Actieve configuratie
Controle met `sudo sshd -T | grep -Ei 'permitrootlogin|passwordauth|kbdinteractive|allowgroups'`. Op alle drie de VM's:
```
permitrootlogin no
passwordauthentication no
kbdinteractiveauthentication no
allowgroups sshadmins
```

### edge01
![sshd -T edge01](../evidence/MGT-01-sshd-T-edge01.png)

### media01
![sshd -T media01](../evidence/MGT-01-sshd-T-media01.png)

### game01
![sshd -T game01](../evidence/MGT-01-sshd-T-game01.png)




# Acceptatietests – Netwerk- & Firewallvalidatie

| Test # | Bron | Doel | Exacte opdracht | Exacte uitvoer | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | `edge01` | `10.20.27.102:22` | `nc -vz -w3 10.20.27.102 22` | `nc: connect to 10.20.27.102 port 22 (tcp) timed out: Operation now in progress` | Geslaagd (geblokkeerd) |
| 2 | `edge01` | `10.20.27.103:22` | `nc -vz -w3 10.20.27.103 22` | `nc: connect to 10.20.27.103 port 22 (tcp) timed out: Operation now in progress` | Geslaagd (geblokkeerd) |
| 3 | `media01` | `10.20.27.101:22` | `nc -vz -w3 10.20.27.101 22` | `10.20.27.101: inverse host lookup failed: Unknown host` <br> `(UNKNOWN) [10.20.27.101] 22 (ssh) : Connection timed out` | Geslaagd (geblokkeerd) |


### SEC-01: Bereikbaarheid Docker-poort 8082 (`media01`)

Uitvoerder: Delmar · Datum: 2026-11-16 · Vanaf: Delmar & `media01` (`10.20.27.102`)

| ID | VM | Actie | Verwacht | Werkelijk | Status | Bewijs |
| --- | --- | --- | --- | --- | --- | --- |
| SEC-01 | media01 (10.20.27.102) | `curl -I http://10.20.27.102:8082` (lokaal op `media01`) | `HTTP/1.1 200 OK` | `HTTP/1.1 200 OK` | PASS | `../evidence/SEC-01-docker-prerouting1.png` |
| SEC-01 | media01 (10.20.27.102) | `curl -I --max-time 3 http://10.20.27.102:8082` (vanaf `Delmar`) | `Connection timed out` (geblokkeerd door firewall/ACL) | `curl: (28) Connection timed out after 3002 milliseconds` | PASS | `../evidence/SEC-01-docker-prerouting2.png` |

![SEC-01-docker-prerouting1](../evidence/SEC-01-docker-prerouting1.png)
![SEC-01-docker-prerouting2](../evidence/SEC-01-docker-prerouting2.png)



# Acceptance Tests - Week 5 (Tailscale)

Dit document bevat de uitgevoerde acceptatietests en het visuele bewijs voor de Tailscale-configuratie en netwerk-ACL's binnen het project.

## Overzicht van Testresultaten

| Test-ID | Categorie | Actie / Testcommando | Verwacht Resultaat | Status / Beslist door | Bewijsbestand |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **MGT-01** | Beheer | Vanaf laptop:<br>`ssh -i ~/.ssh/id_ed25519_pixelpeak ppadmin@100.103.158.2` | Succesvolle SSH-verbinding (Tailscale-ACL voor IT-admin + SSH-sleutel). | **Geslaagd** <br>*(Tailscale-ACL + SSHD)* | `../evidence/MGT-01-ts-media.png` |
| **VPN-04** <br>*(v1)* | Configuratie | Controle van het `Machines`-overzicht in de Tailscale Admin Console | Alle 3 de nodes (`edge01`, `game01`, `media01`) zijn verbonden met de juiste tags (`tag:edge`, `tag:game`, `tag:media`), key-expiry staat uit (`Expiry disabled`) en er zijn geen subnetroutes of exit nodes geconfigureerd. | **Geslaagd** <br>*(Tailscale Admin Console)* | `../evidence/VPN-04-machines.png` |
| **VPN-01** <br>*(v1)* | Netwerk / ACL | Vanaf laptop:<br>`nc -vz -w3 100.66.30.11 80` | Verbinding geweigerd (`refused`) en **geen time-out** (ACL staat poort 80 toe, Traefik draait nog niet). | **Geslaagd** <br>*(Tailscale-ACL)* | `../evidence/VPN-01-nc-edge80.png` |
| **VPN-01** <br>*(Negatief)* | Netwerk / ACL | Vanaf laptop:<br>`nc -vz -w3 100.103.158.2 8096` | Verbinding eindigt in een **time-out** (poort 8096 wordt geblokkeerd door ACL). | **Geslaagd** <br>*(Tailscale-ACL)* | `../evidence/VPN-01-nc-media8096.png` |

---

## Bewijsmateriaal (Screenshots)

### 1. MGT-01: SSH toegang tot media01 (`100.103.158.2`)
![MGT-01 SSH media01](../evidence/MGT-01-ts-media.png)

### 2. VPN-04 (v1): Overzicht van alle getagde machines in de Tailscale Admin Console
*Op deze screenshot zijn `edge01` (`100.66.30.11`), `game01` (`100.111.224.124`) en `media01` (`100.103.158.2`) zichtbaar met hun respectievelijke tags, `Expiry disabled` en zonder actieve subnetroutes of exit nodes[cite: 1].*

![VPN-04 Machines in Tailscale Admin Console](../evidence/VPN-04-machines.png)

### 3. VPN-01 (v1): Netcat test op edge01 (`100.66.30.11:80`)
![VPN-01 Netcat Edge 80](../evidence/VPN-01-nc-edge80.png)

### 4. VPN-01 (Negatief): Netcat test op media01 (`100.103.158.2:8096`)
![VPN-01 Netcat Media 8096](../evidence/VPN-01-nc-media8096.png)

---

### VPN-03 – media-only gebruiker bereikt Minecraft niet

- Datum / uitvoerder: 2026-11-17 / Finn
- Identiteit: media-test (via `tailscale switch`)
- Preconditie: media-test zit niet in `group:mc-players`; Minecraft draait nog niet
- Actie: `nc -vz -w3 <GAME_TS_IP> 25565`
- Verwacht: time-out (geblokkeerd door Tailscale-ACL)
- Werkelijk: time-out
- Status: PASS (herhalen in week 6 als Minecraft draait)
- Bewijs:
  ```
  $ tailscale status | head -1
  100.x.y.z   laptop-finn   media-test@   linux   -
  $ nc -vz -w3 100.x.y.z 25565
  Ncat: TIMEOUT.
  ```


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
**Vervolg:** issue #… "VPN-04 rij 2 uitvoeren na Jellyfin-OIDC". Rij 1 herhalen als Traefik draait (verwacht: `Connected`).
