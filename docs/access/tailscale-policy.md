
# Tailscale-beheer en policy
 
## Beheer
- Beheerder (owner): Pixel Peak, pixelpeakstudios1@gmail.com
- Reservebeheerder: Delmar Ramcic, delmarramcic@icloud.com
- Reservebeheerder: Finn Van Peteghem, finn.vanpeteghem2006@gmail.com
## Policy (Tailscale access controls, JSON-editor)
De standaardregel "allow all" en de standaardblokken `grants` en `ssh` zijn verwijderd. Toegang loopt alleen via de regels hieronder.
 
```json
{
  "groups": {
    "group:it-admins":  ["delmarramcic@icloud.com", "finn.vanpeteghem2006@gmail.com"],
    "group:mc-players": []
  },
 
  "tagOwners": {
    "tag:edge":  ["group:it-admins"],
    "tag:media": ["group:it-admins"],
    "tag:game":  ["group:it-admins"]
  },
 
  "acls": [
    {"action": "accept", "src": ["autogroup:member"], "dst": ["tag:edge:53,80"]},
    {"action": "accept", "src": ["group:mc-players"], "proto": "tcp", "dst": ["tag:game:25565"]},
    {"action": "accept", "src": ["group:it-admins"], "proto": "tcp",
     "dst": ["tag:edge:22", "tag:media:22", "tag:game:22"]}
  ]
}
```
 
## Toelichting
- `group:it-admins`: beheerders met SSH-toegang tot de drie VM's en het recht om tags toe te kennen.
- `group:mc-players`: leeg tot de testidentiteiten bestaan (playtester).
- Het `tests`-blok volgt zodra de testidentiteiten er zijn.
- Het gedeelde account (owner) beheert het tailnet en zit bewust niet in `group:it-admins`.

 
 ## Testidentiteiten

| Rol | Tailscale-identiteit | Groep | Device | Gebruikt voor |
| --- | --- | --- | --- | --- |
| IT-admin | teamlid A (eigen account) | group:it-admins | laptop A | MGT-01, SSH-tests |
| IT-admin | teamlid B (eigen account) | group:it-admins | laptop B | MGT-01 |
| media-user | media-test (testaccount) | – | laptop A, profiel via `tailscale switch` | VPN-01, VPN-03 |
| playtester | player-test (testaccount) | group:mc-players | laptop A, profiel via `tailscale switch` | VPN-02, VPN-04, MC-01 |

- Owner-account: alleen break-glass, niet voor dagelijks werk.
- Bij elke test staat de output van `tailscale status` in het bewijs, zodat zichtbaar is welke identiteit actief was.


## Padmeting Locatie 1

### Uitvoer van meetcommando's

```text
Delmar@Delmar:~$ tailscale status
100.126.252.69   delmar   delmarramcic@   linux   -   
100.66.30.11     edge01   tagged-devices   linux   -   
100.111.224.124  game01   tagged-devices   linux   -   
100.103.158.2    media01  tagged-devices   linux   -   

Delmar@Delmar:~$ tailscale ping game01
pong from game01 (100.111.224.124) via 10.20.27.103:41641 in 18ms

Delmar@Delmar:~$ tailscale netcheck
2026/11/17 15:01:05 portmap: monitor: gateway and self IP changed: gw=10.195.224.1 self=10.195.234.136

Report:
-        Time: 2026-11-17 15:01:10.828451578+01:00
-        UDP: false
-        IPv4: (no addr found)
-        IPv6: no, but OS has support
-        Nearest DERP: Amsterdam (ams: 15.8ms)
```

## Beheer en offboarding

### Verantwoordelijken
| Rol | Wie | Taken |
| --- | --- | --- |
| Beheerder | teamlid A (eigen account, rol Admin) | policy wijzigen, gebruikers uitnodigen/verwijderen, auth keys |
| Reservebeheerder | teamlid B (eigen account, rol Admin) | neemt over bij afwezigheid van A; kan alles behalve eigenaarschap overdragen |
| Owner-account | pixelpeak-owner (break-glass) | niet voor dagelijks werk; alleen gebruiken als geen admin nog toegang heeft. Wachtwoord gekend door teamlid A, niet gedeeld en niet gedocumenteerd. |

### A. Offboarding van één gebruiker (tijdens het project)
Bijvoorbeeld een playtester die stopt, of een testaccount dat niet meer nodig is.

1. **Minecraft-netwerktoegang intrekken:** e-mailadres verwijderen uit `group:mc-players` in Access controls → Save (policy-`tests` moeten nog slagen).
2. **Gebruiker verwijderen of schorsen:** admin-console → Users → ⋯ → Suspend (tijdelijk) of Remove (definitief).
3. **Devices van die gebruiker verwijderen:** Machines → device → ⋯ → Remove.
4. **Minecraft-whitelist:** `docker exec mc mc-send-to-console whitelist remove <spelernaam>` op game01 (te testen in week 6).
5. **Authentik:** groepen afnemen, account deactiveren, sessies verwijderen (zie enrollment-lifecycle.md, volgt in week 9).
6. **Controle:** als die gebruiker `nc -vz -w3 <GAME_TS_IP> 25565` → time-out; `tailscale status` toont het device niet meer.
7. **Loggen:** datum, wie, welke stappen → process-log.md; Tailscale-auditlog (Logs → Configuration) bevestigt de wijziging.

### B. Opruimen na de opdracht
Uitvoeren na de verdediging (week 12).

| # | Actie | Waar | Gedaan |
| --- | --- | --- | --- |
| 1 | Nodes edge01, media01, game01 verwijderen | admin-console → Machines → Remove | ☐ |
| 2 | Tailscale op de VM's uitloggen: `sudo tailscale logout` | elke VM | ☐ |
| 3 | Testaccounts (media-test, player-test) uit het tailnet verwijderen | Users → Remove | ☐ |
| 4 | Extra profielen op laptops verwijderen: `tailscale logout` per profiel | eigen laptop | ☐ |
| 5 | Alle auth keys intrekken | Settings → Keys → Revoke | ☐ |
| 6 | Teamlid B en teamlid A uit het project-tailnet verwijderen | Users → Remove | ☐ |
| 7 | Policy terugzetten of tailnet verwijderen | Access controls / Settings | ☐ |
| 8 | Testaccounts bij de loginprovider (Google) verwijderen | provider | ☐ |
| 9 | Owner-account: wachtwoord wijzigen of account verwijderen (door teamlid A) | provider | ☐ |

**Controle na opruimen:** `tailscale status` op de laptops toont het project-tailnet niet meer; de admin-console toont geen machines en geen keys.

### C. Bij een gelekt secret (bv. auth key in Git)
1. Key meteen intrekken (Settings → Keys → Revoke).
2. Nieuwe key maken als die nog nodig is.
3. Incident documenteren zonder de key te herhalen (zie §10 van de opdracht).
