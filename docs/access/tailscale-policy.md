# Tailscale-beheer en policy

> E-mailadressen zijn in dit document vervangen door pseudoniemen (geen persoonsgegevens in Git).
> De echte policy staat in de Tailscale-admin-console.

| Pseudoniem | Rol |
| --- | --- |
| `owner` | owner-account van het tailnet (break-glass) |
| `admin-delmar` | IT-admin, eigen account Delmar |
| `admin-finn` | IT-admin, eigen account Finn |
| `media-test` | testaccount media-user |
| `player-test` | testaccount playtester |

## 1. Beheer

| Rol | Wie | Taken |
| --- | --- | --- |
| Owner (break-glass) | `owner` | niet voor dagelijks werk; alleen gebruiken als geen admin nog toegang heeft. Wachtwoord gekend door Delmar, niet gedocumenteerd. |
| Admin | Delmar Ramcic (`admin-delmar`) | policy wijzigen, gebruikers uitnodigen en verwijderen, auth keys |
| Admin (reserve) | Finn Van Peteghem (`admin-finn`) | neemt over bij afwezigheid van Delmar; kan alles behalve eigenaarschap overdragen |

## 2. Policy

Actuele policy uit de admin-console (HuJSON: commentaar en komma's na het laatste element zijn toegestaan). De standaardregel "allow all" en de standaardblokken `grants` en `ssh` zijn verwijderd. Toegang loopt alleen via de regels hieronder (deny by omission).

```hujson
{
	"groups": {
		"group:it-admins":  ["<admin-delmar>", "<admin-finn>"],
		"group:mc-players": ["<admin-delmar>"],   // sinds 2026-12-08 11:12; player-test offboarded om 11:34
	},

	"tagOwners": {
		"tag:edge":  ["group:it-admins"],
		"tag:media": ["group:it-admins"],
		"tag:game":  ["group:it-admins"],
	},

	"acls": [
		// Elk tailnetlid: DNS en Traefik op edge01; Authentik beslist verder
		{
			"action": "accept",
			"src":    ["autogroup:member"],
			"dst":    ["tag:edge:53,80"],
		},
		// Alleen de Minecraft-groep: TCP 25565 op game01
		{
			"action": "accept",
			"src":    ["group:mc-players"],
			"proto":  "tcp",
			"dst":    ["tag:game:25565"],
		},
		// IT-beheer: SSH naar de drie VM's
		{
			"action": "accept",
			"src":    ["group:it-admins"],
			"proto":  "tcp",
			"dst":    ["tag:edge:22", "tag:media:22", "tag:game:22"],
		},
	],

	"tests": [
		// Playtester (offboarded 2026-12-08, IAM-06): alleen nog Traefik (VPN-04)
		{
			"src":    "<player-test>",
			"accept": ["tag:edge:80"],
			"deny": [
				"tag:game:25565",
				"tag:edge:22", "tag:media:22", "tag:media:8096",
				"tag:game:22", "tag:game:8081", "tag:media:9000",
			],
			"proto": "tcp",
		},
		// Media-only: geen Minecraft, geen backends, geen SSH (VPN-03, MC-02)
		{
			"src":    "<media-test>",
			"accept": ["tag:edge:80"],
			"deny": [
				"tag:game:25565", "tag:media:8096", "tag:media:9000", "tag:media:22",
				"tag:game:22", "tag:game:8081", "tag:edge:22",
			],
			"proto": "tcp",
		},
		// IT-admin Finn: SSH ja, Minecraft en backends niet automatisch (MGT-01)
		{
			"src":    "<admin-finn>",
			"accept": ["tag:edge:22", "tag:media:22", "tag:game:22", "tag:edge:80"],
			"deny":   ["tag:game:25565", "tag:media:8096", "tag:game:8081"],
			"proto":  "tcp",
		},
		// IT-admin Delmar: SSH + bewust ook speler (in group:mc-players sinds 2026-12-08)
		{
			"src":    "<admin-delmar>",
			"accept": ["tag:edge:22", "tag:media:22", "tag:game:22", "tag:edge:80", "tag:game:25565"],
			"deny":   ["tag:media:8096", "tag:game:8081"],
			"proto":  "tcp",
		},
	],
}
```

**Toelichting**
- `autogroup:member`: elk tailnetlid bereikt alleen DNS (53) en HTTP (80) op `tag:edge`. Netwerktoegang tot Traefik geeft nog geen applicatierechten: Authentik beslist verder.
- `group:mc-players`: alleen TCP 25565 op `tag:game`.
- `group:it-admins`: SSH naar de drie VM's en het recht om tags toe te kennen. Minecraft en de backendpoorten krijgen ze **niet** automatisch.
- De owner zit bewust niet in `group:it-admins`.
- Het `tests`-blok draait bij elke opslag. Een opgeslagen policy betekent dat alle tests slagen. Een IT-admin krijgt Minecraft alleen door een bewuste wijziging: in `group:mc-players` én zijn test aanpassen (zo gebeurd voor Delmar op 2026-12-08).
- Nog niet getest: DNS op poort 53 via UDP (zie 3. Aanscherping).

## 3. Aanscherping (week 7)

| Wijziging | Waarom | Status |
| --- | --- | --- |
| Regel `autogroup:member` → `tag:edge:53,80` splitsen in TCP (53, 80) en UDP (53) met `proto`, plus een UDP-test voor poort 53 | geen protocol-breder pad dan nodig | ☐ nog toe te passen |
| Controleren dat er geen regel met `*` of `*:*` is en dat `grants` en `ssh` weg zijn | deny by omission | ☐ |
| Alle policy-`tests` blijven groen na opslaan | aanscherping zet niets open | ☐ |

### Wijzigingslog (tijdelijke wijzigingen)

| Datum | Wijziging | Reden | Teruggedraaid |
| --- | --- | --- | --- |
| rond 2026-11-19 (exacte datum niet meer te achterhalen) | eigen account tijdelijk in `group:mc-players` | testaccount heeft geen Minecraft-licentie; login-test (VPN-02, MC-01) met eigen account gedaan | ja; op 2026-12-08 bleek Delmars account niet in `group:mc-players` te zitten (IAM-06 bevinding A), dus de wijziging was teruggedraaid |
| 2026-12-08 11:12 | `<admin-delmar>` in `group:mc-players`; zijn test: `tag:game:25565` van `deny` naar `accept` (door Delmar) | Delmar speelt mee als playtester; de policy weigerde dat bewust (IAM-06 bevinding A) | nee, blijvend (bewuste keuze) |
| 2026-12-08 11:34 | `<player-test>` uit `group:mc-players`; zijn test: `tag:game:25565` van `accept` naar `deny` (door Finn) | offboarding-test IAM-06 | nee, bewust offboarded gelaten; terugzetten alleen als een latere test hem als speler nodig heeft |

> Zolang een IT-admin in `group:mc-players` zit terwijl zijn test `deny tag:game:25565` bevat, weigert Tailscale op te slaan. Elke wijziging aan groepen vraagt dus ook een bewuste aanpassing van de test (zie de twee wijzigingen van 2026-12-08).

## 4. Testidentiteiten

| Rol | Tailscale-identiteit | Groep | Device | Gebruikt voor |
| --- | --- | --- | --- | --- |
| IT-admin | `admin-delmar` | group:it-admins | laptop Delmar | MGT-01, SSH-tests |
| IT-admin | `admin-finn` | group:it-admins | laptop Finn | MGT-01 |
| media-user | `media-test` | – | laptop, profiel via `tailscale switch` | VPN-01, VPN-03 |
| playtester | `player-test` | group:mc-players | laptop, profiel via `tailscale switch` | VPN-02, VPN-04, MC-01 |

Bij elke test staat in het bewijs welke identiteit actief was (`tailscale switch --list` of `tailscale status`).

## 5. Padmetingen

### 5.1 Overzicht

| Meting | Datum | Netwerk | UDP | NAT | Pad naar game01 | Latency |
| --- | --- | --- | --- | --- | --- | --- |
| Locatie 1, meting 1 | 2026-11-17 | campus-wifi | false | onbekend (geen STUN) | direct via labadres | 18 ms |
| Locatie 1, meting 2 | 2026-11-19 | netwerk met gateway 10.10.0.1 | true | eenvoudig (`MappingVariesByDestIP: false`) | direct via labadres | 20 ms |
| Locatie 2 | 2026-11-19 | iPhone-hotspot + NetBird | true | moeilijk (`MappingVariesByDestIP: true`) | eerst DERP (par), daarna direct via labadres | 53–62 ms (DERP), 60 ms (direct) |

### 5.2 Locatie 1 (Delmar)

**Meting 1: 2026-11-17, campusnetwerk (wifi), identiteit `admin-delmar`**
```text
$ tailscale status
100.126.252.69   delmar   admin-delmar@    linux   -
100.66.30.11     edge01   tagged-devices   linux   -
100.111.224.124  game01   tagged-devices   linux   -
100.103.158.2    media01  tagged-devices   linux   -

$ tailscale ping game01
pong from game01 (100.111.224.124) via 10.20.27.103:41641 in 18ms

$ tailscale netcheck
        * UDP: false
        * IPv4: (no addr found)
        * IPv6: no, but OS has support
        * Nearest DERP: Amsterdam (ams: 15.8ms)
```

**Meting 2: 2026-11-19 09:01, netwerk met gateway 10.10.0.1, identiteit `player-test` (laptop `delmar-1`)**

De playtester ziet media01 niet in `tailscale status`; dat klopt met de ACL.
```text
$ tailscale status
100.79.234.59    delmar-1  player-test@     linux  -
100.66.30.11     edge01    tagged-devices   linux  -
100.84.175.32    finn-1    player-test@     linux  offline, last seen 1d ago
100.111.224.124  game01    tagged-devices   linux  -

$ tailscale ping game01
pong from game01 (100.111.224.124) via 10.20.27.103:41641 in 20ms

$ tailscale netcheck
        * UDP: true
        * IPv4: yes, 193.x.x.x:xxxxx
        * IPv6: no, but OS has support
        * MappingVariesByDestIP: false
        * PortMapping:
        * Nearest DERP: London
        * DERP latency: lhr 25.7 ms, fra 26.2 ms, ams 28.1 ms, par 28.9 ms, nue 31.5 ms (rest weggelaten)
```

**Verklaring locatie 1**
- **Pad:** in beide metingen direct, zonder DERP of peer relay, via het labadres `10.20.27.103:41641` (18 en 20 ms).
- **Waarom direct:** de laptop bereikt op beide netwerken het labadres van game01 rechtstreeks. Tailscale gebruikt dat lokale endpoint, dus hole punching via het internet is niet nodig.
- **Meting 1:** `UDP: false` en geen publiek IPv4-adres: het netwerk blokkeert waarschijnlijk uitgaand UDP naar de STUN-servers. Hole punching naar buiten zou daar niet lukken; DERP Amsterdam (15,8 ms) blijft bereikbaar als terugval.
- **Meting 2:** `UDP: true`, publiek IPv4 en `MappingVariesByDestIP: false`: een eenvoudige NAT, waarmee hole punching normaal lukt. Geen UPnP of NAT-PMP. Dichtste DERP: Londen (25,7 ms).
- **Beperking:** beide metingen hadden toegang tot het labadres; daarom volgde een meting op een mobiele hotspot (locatie 2).

### 5.3 Locatie 2 (Finn, iPhone-hotspot)

- **Datum / uitvoerder:** 2026-11-19 / Finn
- **Netwerk:** mobiele hotspot (gateway 172.20.10.1, laptop 172.20.10.7), publiek IPv4 46.x.x.x (geredigeerd)
- **Extra:** NetBird-VPN van de school actief op de laptop (geeft toegang tot het labnetwerk 10.20.0.0/16)
- **Identiteit:** `admin-finn`

**`tailscale netcheck`**

| Gegeven | Waarde | Betekenis |
| --- | --- | --- |
| UDP | true | UDP werkt; DERP en directe pogingen mogelijk |
| MappingVariesByDestIP | **true** | moeilijke NAT (endpoint-afhankelijk, typisch mobiel/CGNAT): hole punching via internet lukt slecht |
| PortMapping | geen | geen UPnP/NAT-PMP op de hotspot |
| Nearest DERP | Amsterdam (37,6 ms) | Parijs en Londen even snel |

**Paden**

| Doel | Eerste pings | Uiteindelijk pad | Latency |
| --- | --- | --- | --- |
| edge01 (100.66.30.11) | DERP (ams), 184 → 61 ms | direct via 10.20.27.101:41641 | 37 ms |
| game01 (100.111.224.124) | DERP (par), 152 → 53–62 ms; na 5 pings geen direct pad | direct via 10.20.27.103:41641 (na meer pings) | 60 ms |
| media01 (100.103.158.2) | niet gemeten | – | – |

**Hypothesen: waarom werd game01 later direct dan edge01?**
1. **Firewall op game01 blokkeert udp/41641** → verworpen. De regel `udp dport 41641 accept` is aanwezig (teller: 266 pakketten) en `tailscaled` luistert op `0.0.0.0:41641` en `[::]:41641`.
2. **Te weinig pings** → bevestigd. Met `tailscale ping -c 20 game01` kwam `via 10.20.27.103:41641` in 60 ms.

**Conclusie locatie 2**
- Tailscale start via een DERP-relay en schakelt over naar direct zodra een direct pad lukt; dat kan enkele seconden duren.
- Op de hotspot lukt een direct pad **via het internet** niet (moeilijke NAT). Beide "directe" paden lopen via de **labadressen** (10.20.27.101/103), bereikbaar dankzij de NetBird-VPN van de school: Tailscale binnen NetBird.
- Daardoor is direct (37–60 ms) nauwelijks sneller dan DERP (53–62 ms): de NetBird-tunnel voegt zelf een omweg toe.
- Zonder NetBird verwachten we op de hotspot DERP-only (nog te verifiëren door NetBird even uit te zetten).

**Bewijs (geredigeerd)**
```text
$ tailscale netcheck
        * UDP: true
        * IPv4: yes, 46.x.x.x:xxxx
        * MappingVariesByDestIP: true
        * PortMapping:
        * Nearest DERP: Amsterdam

$ tailscale ping -c 5 game01
pong from game01 (100.111.224.124) via DERP(par) in 152ms
pong from game01 (100.111.224.124) via DERP(par) in 53ms
...
direct connection not established

$ tailscale ping -c 5 edge01
pong from edge01 (100.66.30.11) via DERP(ams) in 184ms
pong from edge01 (100.66.30.11) via DERP(ams) in 61ms
pong from edge01 (100.66.30.11) via DERP(ams) in 63ms
pong from edge01 (100.66.30.11) via 10.20.27.101:41641 in 37ms

$ tailscale ping -c 20 game01
...
pong from game01 (100.111.224.124) via 10.20.27.103:41641 in 60ms

# op game01
$ sudo nft list ruleset | grep 41641
    udp dport 41641 counter packets 266 bytes 21186 accept
$ sudo ss -ulpn | grep tailscaled
UNCONN 0 0 0.0.0.0:41641 0.0.0.0:* users:(("tailscaled",...))
UNCONN 0 0    [::]:41641    [::]:* users:(("tailscaled",...))
```

### 5.4 Algemene conclusie padmetingen
- Waar het labadres bereikbaar is (campus, of via NetBird), gebruikt Tailscale dat als direct endpoint: lage latency (18–20 ms op de campus).
- Op een netwerk met moeilijke NAT (hotspot) valt Tailscale terug op DERP; het werkt, met hogere latency.
- **Gevolg voor Minecraft:** op de campus 18–20 ms; extern via DERP of NetBird ongeveer 55–60 ms. Speelbaar, maar merkbaar trager.
- **Veiligheid:** ook via DERP of NetBird blijft het Tailscale-verkeer end-to-end versleuteld (WireGuard); een relay ziet alleen versleutelde pakketten, bron/doel-node en volume.
- Waarom geen subnetrouter: zie ADR in `docs/architecture/decisions/`.

## 6. Zichtbaarheidstabel

Wie ziet wat van een Tailscale-verbinding van een client naar een PixelPeak-dienst?

| Waarnemer | Ziet wel | Ziet niet | Waarom / bewijs |
| --- | --- | --- | --- |
| **Lokaal netwerk** (campus-wifi, hotspot) | dat de laptop versleuteld UDP (WireGuard) of HTTPS naar Tailscale/DERP stuurt; doel-IP's van DERP of NetBird; volume en timing | inhoud, Tailscale-adressen (100.x), welke dienst, hostnames | WireGuard versleutelt alles binnen de tunnel |
| **ISP** (thuisprovider, mobiele operator) | publiek IP van de client, publieke IP's van DERP of NetBird, volume, timing | inhoud, tailnet-adressen, `pixelpeak.test`-namen | DNS voor `pixelpeak.test` loopt via de tunnel naar CoreDNS (Split DNS), niet via de ISP |
| **NetBird (VPN van de school)** | Tailscale-UDP (41641) van de laptop naar 10.20.27.101/103, volume, timing | inhoud van het Tailscale-verkeer | Tailscale binnen NetBird (zie 5.3) |
| **Tailscale-coördinatieserver** | gebruikers, devices, tags, policy, publieke sleutels, endpoints, wie online is | inhoud van het verkeer, private sleutels | private sleutels blijven op de nodes |
| **DERP-relay** (ams, par) | versleutelde pakketten, welke twee nodes communiceren, volume, timing | inhoud | end-to-end WireGuard; DERP stuurt alleen door (gemeten: game01 via par, edge01 via ams) |
| **Bestemmingsdienst** (Traefik, Minecraft, CoreDNS) | Tailscale-bron-IP (100.x), gevraagde hostname, applicatiedata | echt publiek IP en thuisnetwerk van de client | CoreDNS-log toont queries van 100.75.153.112 |
| **Authentik** (na login) | gebruikersnaam, groepen, logintijdstip, bron-IP zoals Traefik het doorgeeft | het netwerkpad van de client | identiteit staat los van het netwerk; audit-events |

**Conclusies**
- Buitenstaanders (lokaal netwerk, ISP, relays) zien **dat** er verkeer is, niet **wat** of **naar welke dienst**.
- De Tailscale-coördinatieserver kent de metadata (wie, welk device, welke policy), niet de inhoud.
- De bestemmingsdienst ziet het tailnet-adres, niet het echte IP.
- Zonder TLS (buiten scope) is het verkeer op het labnetwerk tussen edge01 en de backends onversleuteld HTTP. Dat staat als risico in het risicoregister.

## 7. Offboarding en opruimen

### A. Offboarding van één gebruiker (tijdens het project)
Bijvoorbeeld een playtester die stopt, of een testaccount dat niet meer nodig is.

1. **Minecraft-netwerktoegang intrekken:** account verwijderen uit `group:mc-players` in Access controls → Save (de policy-`tests` moeten nog slagen).
2. **Gebruiker verwijderen of schorsen:** admin-console → Users → ⋯ → Suspend (tijdelijk) of Remove (definitief).
3. **Devices van die gebruiker verwijderen:** Machines → device → ⋯ → Remove.
4. **Minecraft-whitelist:** op game01 `sudo docker exec --user 1000 mc mc-send-to-console whitelist remove <spelernaam>` (en `kick`, en `deop` als hij operator was); resultaat staat in `sudo docker logs mc`. Haal de naam ook uit `MC_WHITELIST`/`MC_OPS` in `game01/.env`, anders zet een herstart hem terug.
5. **Authentik:** groepen afnemen, account deactiveren, sessies verwijderen (zie `enrollment-lifecycle.md`).
6. **Controle:** als die gebruiker `nc -vz -w3 100.111.224.124 25565` → time-out; `tailscale status` toont het device niet meer.
7. **Loggen:** datum, wie en welke stappen in `process-log.md`; het Tailscale-auditlog (Logs → Configuration) bevestigt de wijziging.

### B. Opruimen na de opdracht (na de verdediging, week 12)

| # | Actie | Waar | Gedaan |
| --- | --- | --- | --- |
| 1 | Nodes edge01, media01, game01 verwijderen | admin-console → Machines → Remove | ☐ |
| 2 | Tailscale op de VM's uitloggen: `sudo tailscale logout` | elke VM | ☐ |
| 3 | Testaccounts (`media-test`, `player-test`) uit het tailnet verwijderen | Users → Remove | ☐ |
| 4 | Extra profielen op laptops verwijderen: `tailscale logout` per profiel | eigen laptop | ☐ |
| 5 | Alle auth keys intrekken | Settings → Keys → Revoke | ☐ |
| 6 | Finn en Delmar uit het project-tailnet verwijderen | Users → Remove | ☐ |
| 7 | Policy terugzetten of tailnet verwijderen | Access controls / Settings | ☐ |
| 8 | Testaccounts bij de loginprovider (Google) verwijderen | provider | ☐ |
| 9 | Owner-account: wachtwoord wijzigen of account verwijderen (door Delmar) | provider | ☐ |
| 10 | Eigen Proxmox-snapshots verwijderen: `qm listsnapshot <vmid>`, `qm delsnapshot <vmid> <naam>` | Proxmox | ☐ |

**Controle na opruimen:** `tailscale status` op de laptops toont het project-tailnet niet meer; de admin-console toont geen machines en geen keys.

### C. Bij een gelekt secret (bv. auth key in Git of chat)
1. Key meteen intrekken (Settings → Keys → Revoke).
2. Nieuwe key maken als die nog nodig is.
3. Incident documenteren in `process-log.md` zonder de key te herhalen.
