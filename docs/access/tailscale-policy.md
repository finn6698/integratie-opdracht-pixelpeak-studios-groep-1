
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
