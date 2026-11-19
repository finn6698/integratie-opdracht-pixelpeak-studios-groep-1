# Tailscale-beheer en policy

## Beheer

| Rol | Wie | Taken |
| --- | --- | --- |
| Owner (break-glass) | Pixel Peak, pixelpeakstudios1@gmail.com | niet voor dagelijks werk; enkel gebruiken als geen admin nog toegang heeft. Wachtwoord gekend door Delmar, niet gedocumenteerd. |
| Admin | Delmar Ramcic, delmarramcic@icloud.com | policy wijzigen, gebruikers uitnodigen en verwijderen, auth keys |
| Admin (reserve) | Finn Van Peteghem, finn.vanpeteghem2006@gmail.com | neemt over bij afwezigheid van Delmar; kan alles behalve eigenaarschap overdragen |

## Policy (Tailscale access controls)

Dit is de actuele policy uit de admin-console (HuJSON: commentaar en komma's na het laatste element zijn toegestaan). De standaardregel "allow all" en de standaardblokken `grants` en `ssh` zijn verwijderd. Toegang loopt enkel via de regels hieronder (deny by omission).

```hujson
{
	"groups": {
		"group:it-admins":  ["delmarramcic@icloud.com", "finn.vanpeteghem2006@gmail.com"],
		"group:mc-players": ["pixelpeaktestplayer@gmail.com"],
	},

	"tagOwners": {
		"tag:edge":  ["group:it-admins"],
		"tag:media": ["group:it-admins"],
		"tag:game":  ["group:it-admins"],
	},

	"acls": [
		{
			"action": "accept",
			"src":    ["autogroup:member"],
			"dst":    ["tag:edge:53,80"],
		},
		{
			"action": "accept",
			"src":    ["group:mc-players"],
			"proto":  "tcp",
			"dst":    ["tag:game:25565"],
		},
		{
			"action": "accept",
			"src":    ["group:it-admins"],
			"proto":  "tcp",
			"dst":    ["tag:edge:22", "tag:media:22", "tag:game:22"],
		},
	],

	"tests": [
		// Playtester: alleen Traefik en Minecraft (VPN-02, VPN-04)
		{
			"src":    "pixelpeaktestplayer@gmail.com",
			"accept": ["tag:edge:80", "tag:game:25565"],
			"deny": [
				"tag:edge:22", "tag:media:22", "tag:media:8096",
				"tag:game:22", "tag:game:8081", "tag:media:9000",
			],
			"proto": "tcp",
		},
		// Media-only: geen Minecraft, geen backends, geen SSH (VPN-03, MC-02)
		{
			"src":    "pixelpeakmediatest@gmail.com",
			"accept": ["tag:edge:80"],
			"deny": [
				"tag:game:25565", "tag:media:8096", "tag:media:9000", "tag:media:22",
				"tag:game:22", "tag:game:8081", "tag:edge:22",
			],
			"proto": "tcp",
		},
		// IT-admin (Finn): SSH ja, Minecraft en backends niet automatisch (MGT-01)
		{
			"src":    "finn.vanpeteghem2006@gmail.com",
			"accept": ["tag:edge:22", "tag:media:22", "tag:game:22", "tag:edge:80"],
			"deny":   ["tag:game:25565", "tag:media:8096", "tag:game:8081"],
			"proto":  "tcp",
		},
		// IT-admin (Delmar): idem
		{
			"src":    "delmarramcic@icloud.com",
			"accept": ["tag:edge:22", "tag:media:22", "tag:game:22", "tag:edge:80"],
			"deny":   ["tag:game:25565", "tag:media:8096", "tag:game:8081"],
			"proto":  "tcp",
		},
	],
}
```

Toelichting:
- `group:it-admins`: SSH naar de drie VM's en het recht om tags toe te kennen. Minecraft en de backendpoorten krijgen ze **niet** automatisch (de tests hierboven bewijzen dat).
- `group:mc-players`: de playtester; enkel TCP 25565 op `tag:game`.
- Elk tailnetlid (`autogroup:member`) bereikt enkel DNS (53) en HTTP (80) op `tag:edge`.
- Het `tests`-blok controleert bij elke opslag dat verboden toegang verboden blijft. Een opgeslagen policy betekent dus dat alle tests groen zijn, ook dat de IT-admins niet in `group:mc-players` zitten.
- De owner beheert het tailnet en zit bewust niet in `group:it-admins`.
- Nog niet getest met `proto: udp`: DNS op poort 53 via UDP (zie "Aanscherping").

## Testidentiteiten

| Rol | Tailscale-identiteit | Groep | Device | Gebruikt voor |
| --- | --- | --- | --- | --- |
| IT-admin | Delmar (eigen account) | group:it-admins | laptop Delmar | MGT-01, SSH-tests |
| IT-admin | Finn (eigen account) | group:it-admins | laptop Finn | MGT-01 |
| media-user | pixelpeakmediatest@gmail.com | – | laptop, profiel via `tailscale switch` | VPN-01, VPN-03 |
| playtester | pixelpeaktestplayer@gmail.com | group:mc-players | laptop, profiel via `tailscale switch` | VPN-02, VPN-04, MC-01 |

- Bij elke test staat de uitvoer van `tailscale status` in het bewijs, zodat zichtbaar is welke identiteit actief was.

## Padmeting locatie 1

### Meting 1: 2026-11-17, campusnetwerk (wifi)
```text
Delmar@Delmar:~$ tailscale status
100.126.252.69   delmar   delmarramcic@   linux   -
100.66.30.11     edge01   tagged-devices   linux   -
100.111.224.124  game01   tagged-devices   linux   -
100.103.158.2    media01  tagged-devices   linux   -

Delmar@Delmar:~$ tailscale ping game01
pong from game01 (100.111.224.124) via 10.20.27.103:41641 in 18ms

Delmar@Delmar:~$ tailscale netcheck
Report:
-        UDP: false
-        IPv4: (no addr found)
-        IPv6: no, but OS has support
-        Nearest DERP: Amsterdam (ams: 15.8ms)
```

### Meting 2: 2026-11-19 09:01, ander netwerk (gateway 10.10.0.1)
Identiteit: testaccount `pixelpeaktestplayer@` (laptop `delmar-1`). De playtester ziet media01 niet, wat klopt met de ACL.
```text
Delmar@Delmar:~$ tailscale status
100.79.234.59    delmar-1  pixelpeaktestplayer@  linux  -
100.66.30.11     edge01    tagged-devices        linux  -
100.84.175.32    finn-1    pixelpeaktestplayer@  linux  offline, last seen 1d ago
100.111.224.124  game01    tagged-devices        linux  -

Delmar@Delmar:~$ tailscale ping game01
pong from game01 (100.111.224.124) via 10.20.27.103:41641 in 20ms

Delmar@Delmar:~$ tailscale netcheck
Report:
        * UDP: true
        * IPv4: yes, 193.x.x.x:35965        (publiek adres geredigeerd)
        * IPv6: no, but OS has support
        * MappingVariesByDestIP: false
        * PortMapping:
        * Nearest DERP: London
        * DERP latency: lhr 25.7 ms, fra 26.2 ms, ams 28.1 ms, par 28.9 ms, nue 31.5 ms (overige regio's weggelaten)
```

### Verklaring
- **Pad:** in beide metingen **direct**, geen DERP en geen peer-relay. `tailscale ping` loopt via het labadres `10.20.27.103:41641` (18 en 20 ms).
- **Waarom direct:** de laptop kan op beide netwerken het labadres van game01 rechtstreeks bereiken. Tailscale gebruikt dan dat lokale endpoint, dus hole punching is niet nodig. Het pad zegt daarom weinig over de verbinding vanaf het internet.
- **NAT en firewall, meting 1:** `UDP: false` en geen IPv4-adres. Waarschijnlijk blokkeert dat netwerk uitgaand UDP naar de STUN-servers, zodat hole punching naar buiten daar niet zou lukken. DERP in Amsterdam (15,8 ms) blijft bereikbaar als terugval.
- **NAT en firewall, meting 2:** `UDP: true`, een publiek IPv4-adres en `MappingVariesByDestIP: false`. Dat wijst op een eenvoudige NAT (dezelfde poortmapping voor elke bestemming), waarmee hole punching normaal lukt. `PortMapping` is leeg: er is geen UPnP of NAT-PMP. De dichtstbijzijnde DERP is Londen (25,7 ms).
- **Gevolg voor Minecraft:** direct is de latency laag (18 à 20 ms). Via DERP komt er relay-latency bij, een tiental ms extra naar Londen of Amsterdam.
- **Beperking:** beide metingen liepen op netwerken met toegang tot het labadres. Meet daarom ook via een mobiele hotspot, waar het labadres onbereikbaar is. Pas daar tonen `status` en `ping` `direct <publiek-ip:poort>` of `relay "<regio>"`.

## Padmeting locatie 2

Wordt aangevuld (hotspot of andere locatie), samen met de zichtbaarheidstabel en de ADR "geen subnetrouter".

## Aanscherping van de policy (week 7)

| Wijziging | Waarom | Status |
| --- | --- | --- |
| Regel `autogroup:member` → `tag:edge:53,80` splitsen in TCP (53, 80) en UDP (53) met `proto`, en een UDP-test voor poort 53 toevoegen | geen protocol-breder pad dan nodig | ☐ nog toe te passen (de live regel heeft nog geen `proto`) |
| Controle dat er geen regel met `*` of `*:*` is en dat `grants` en `ssh` uit de template weg zijn | deny by omission | ☐ |
| Alle policy-`tests` blijven groen na opslaan | aanscherping zet niets open | ☐ (de `tests` zijn aanwezig: playtester, media-only en beide IT-admins) |

### Tijdelijke wijzigingen (wijzigingslog)

| Datum | Wijziging | Reden | Teruggedraaid |
| --- | --- | --- | --- |
| datum aanvullen | eigen account tijdelijk in `group:mc-players` | het testaccount heeft geen Minecraft-licentie; de login-test (VPN-02, MC-01) is met een eigen account gedaan | ja, daarna weer uit de groep gehaald (controleren in de admin-console) |

## Beheer en offboarding

### A. Offboarding van één gebruiker (tijdens het project)
Bijvoorbeeld een playtester die stopt, of een testaccount dat niet meer nodig is.

1. **Minecraft-netwerktoegang intrekken:** e-mailadres verwijderen uit `group:mc-players` in Access controls → Save (de policy-`tests` moeten nog slagen).
2. **Gebruiker verwijderen of schorsen:** admin-console → Users → ⋯ → Suspend (tijdelijk) of Remove (definitief).
3. **Devices van die gebruiker verwijderen:** Machines → device → ⋯ → Remove.
4. **Minecraft-whitelist:** `docker exec mc mc-send-to-console whitelist remove <spelernaam>` op game01.
5. **Authentik:** groepen afnemen, account deactiveren, sessies verwijderen (zie `enrollment-lifecycle.md`).
6. **Controle:** `nc -vz -w3 10.20.27.103 25565` → time-out; `tailscale status` toont het device niet meer.
7. **Loggen:** datum, wie en welke stappen in `process-log.md`; het Tailscale-auditlog (Logs → Configuration) bevestigt de wijziging.

### B. Opruimen na de opdracht
Uitvoeren na de verdediging (week 12).

| # | Actie | Waar | Gedaan |
| --- | --- | --- | --- |
| 1 | Nodes edge01, media01, game01 verwijderen | admin-console → Machines → Remove | ☐ |
| 2 | Tailscale op de VM's uitloggen: `sudo tailscale logout` | elke VM | ☐ |
| 3 | Testaccounts (media-test, player-test) uit het tailnet verwijderen | Users → Remove | ☐ |
| 4 | Extra profielen op laptops verwijderen: `tailscale logout` per profiel | eigen laptop | ☐ |
| 5 | Alle auth keys intrekken | Settings → Keys → Revoke | ☐ |
| 6 | Finn en Delmar uit het project-tailnet verwijderen | Users → Remove | ☐ |
| 7 | Policy terugzetten of tailnet verwijderen | Access controls / Settings | ☐ |
| 8 | Testaccounts bij de loginprovider (Google) verwijderen | provider | ☐ |
| 9 | Owner-account: wachtwoord wijzigen of account verwijderen (door Delmar) | provider | ☐ |
| 10 | Proxmox-snapshots die we zelf maakten verwijderen: `qm listsnapshot <vmid>`, `qm delsnapshot <vmid> <naam>` | Proxmox | ☐ |

**Controle na opruimen:** `tailscale status` op de laptops toont het project-tailnet niet meer; de admin-console toont geen machines en geen keys.

### C. Bij een gelekt secret (bv. auth key in Git of chat)
1. Key meteen intrekken (Settings → Keys → Revoke).
2. Nieuwe key maken als die nog nodig is.
3. Incident documenteren in `process-log.md` zonder de key te herhalen.


### Padmeting – locatie 2 (iPhone-hotspot)

- **Datum / uitvoerder:** 2026-11-19 / Finn
- **Netwerk:** mobiele hotspot (gateway 172.20.10.1, laptop 172.20.10.7), publiek IPv4 46.x.x.x (geredigeerd)
- **Extra:** NetBird-VPN van de school actief op de laptop (geeft toegang tot het labnetwerk 10.20.0.0/16)
- **Identiteit:** eigen Tailscale-account

#### `tailscale netcheck`
| Gegeven | Waarde | Betekenis |
| --- | --- | --- |
| UDP | true | UDP werkt; DERP en directe pogingen mogelijk |
| MappingVariesByDestIP | **true** | moeilijke NAT (endpoint-afhankelijk, typisch mobiel/CGNAT): hole punching via internet lukt slecht |
| PortMapping | geen | geen UPnP/NAT-PMP op de hotspot |
| Nearest DERP | Amsterdam (37,6 ms) | Parijs en Londen even snel |

#### Paden
| Doel | Eerste pings | Uiteindelijk pad | Latency |
| --- | --- | --- | --- |
| edge01 (100.66.30.11) | DERP (ams), 184 → 61 ms | direct via 10.20.27.101:41641 | 37 ms |
| game01 (100.111.224.124) | DERP (par), 152 → 53–62 ms, 5 pings zonder direct pad | direct via 10.20.27.103:41641 (na meer pings) | 60 ms |
| media01 (100.103.158.2) | niet gemeten | – | – |

#### Hypothesen: waarom werd game01 later direct dan edge01?
1. **Firewall op game01 blokkeert udp/41641** → verworpen. De regel `udp dport 41641 accept` is aanwezig (teller: 266 pakketten) en `tailscaled` luistert op `0.0.0.0:41641` en `[::]:41641`.
2. **Te weinig pings** → bevestigd. Met `tailscale ping -c 20 game01` kwam `via 10.20.27.103:41641` in 60 ms.

#### Conclusie
- Tailscale start altijd via een DERP-relay en schakelt over naar direct zodra hole punching lukt; dat kan enkele seconden duren.
- Op de hotspot lukt een direct pad **via het internet** niet (moeilijke NAT). Beide "directe" paden lopen via de **labadressen** (10.20.27.101/103), bereikbaar dankzij de NetBird-VPN van de school: Tailscale binnen NetBird.
- Daardoor is direct (37–60 ms) nauwelijks sneller dan DERP (53–62 ms): de NetBird-tunnel voegt zelf een omweg toe.
- Zonder NetBird verwachten we op de hotspot DERP-only (te verifiëren door NetBird even uit te zetten).
- **Gevolg voor Minecraft:** ±55–60 ms latency; speelbaar, maar trager dan een direct pad in het lab.
- **Veiligheid:** ook via DERP of NetBird blijft het Tailscale-verkeer end-to-end versleuteld (WireGuard); de relay ziet alleen versleutelde pakketten, bron/doel-node en volume.

#### Bewijs (geredigeerd)
```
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

# game01
$ sudo nft list ruleset | grep 41641
    udp dport 41641 counter packets 266 bytes 21186 accept
$ sudo ss -ulpn | grep tailscaled
UNCONN 0 0 0.0.0.0:41641 0.0.0.0:* users:(("tailscaled",...))
UNCONN 0 0    [::]:41641    [::]:* users:(("tailscaled",...))
```
