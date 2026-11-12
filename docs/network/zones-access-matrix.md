# Zones en toegangsregelmatrix

## Adressen
- edge01 (EDGE_IP): 10.20.27.101
- media01: 10.20.27.102
- game01: 10.20.27.103
- ADMIN_IPS: 10.21.2.100 (gezien door Proxmox en edge01, 2026-11-12)

## Toegangsregelmatrix
| ID | Bron | Doel | Proto/poort | Actie | Reden | Enforcement point | Test |
|----|------|------|-------------|-------|-------|-------------------|------|
| F01 | Guest (labclient) | edge01 10.20.27.101 | TCP 80 | allow | publieke uitnodigingspagina | nftables edge01 + Traefik | WEB-01 |
| F02 | Guest | admin. / map. / Jellyfin via Traefik | TCP 80 | allow netwerk, deny app | geen Authentik-account | Authentik | SEC-01 |
| F03 | Guest / Staff | media01 8096, 9000, 8082, 8083 | TCP | deny | backends alleen via proxy | nftables media01 | PRX-02, PRX-03 |
| F04 | Guest / Staff | alle VM's | TCP 22 | deny | geen beheerrol | nftables + Tailscale-ACL | SEC-01, SEC-02 |
| F05 | edge01 (10.20.27.101) | media01 8096, 9000, 8082, 8083 | TCP | allow | Traefik → backends | nftables media01 | PRX-01 |
| F06 | edge01 | game01 8081 | TCP | allow | Traefik → kaart | nftables game01 | MAP-01 |
| F07 | alles behalve edge01 | game01 8081 | TCP | deny | kaart niet rechtstreeks | nftables game01 | MAP-03 |
| F08 | Authentik server/worker | PostgreSQL 5432 | TCP | allow | IdP-database | Docker-netwerk authentik-db | PRX-03 |
| F09 | Jellyfin, adminapp, host | PostgreSQL 5432 | TCP | deny | niet op dat netwerk, poort niet gepubliceerd | Docker-netwerk | PRX-03 |
| F10 | elke tailnetgebruiker | tag:edge 53, 80 | UDP/TCP | allow | DNS + Traefik | Tailscale-ACL | VPN-01, DNS-01 |
| F11 | group:mc-players | tag:game 25565 | TCP | allow | playtest | Tailscale-ACL | VPN-02, MC-01 |
| F12 | tailnetgebruiker niet in mc-groep | tag:game 25565 | TCP | deny (omission) | geen playtester | Tailscale-ACL | VPN-03, MC-02 |
| F13 | group:mc-players | tag:game 22, tag:media * | TCP | deny (omission) | least privilege | Tailscale-ACL | VPN-04, SEC-02 |
| F14 | group:it-admins | tag:edge/media/game 22 | TCP | allow | beheer | Tailscale-ACL + sshd-sleutels | MGT-01 |
| F15 | labclient | game01 25565 | TCP | allow | lokale playtest | nftables game01 + whitelist | MC-01 |
| F16 | iedereen | game01 25575 (RCON) | TCP | deny | RCON uit | Minecraft-config + niet gepubliceerd | MC-02 |
| F17 | Staff (pp-media-users) | admin.pixelpeak.test | HTTP | deny | geen IT-rol | Authentik-binding | SEC-02 |
| F18 | ADMIN_IPS (10.21.2.100) | alle VM's | TCP 22 | allow | lokaal beheer | nftables + sshd | MGT-01 |
