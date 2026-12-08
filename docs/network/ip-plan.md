# IP-plan – PixelPeak Studios

## Labnetwerk

| Gegeven | Waarde | Bron |
| --- | --- | --- |
| Labnetwerk | 10.20.0.0/16 | opdracht §5.2 |
| Masker op de VM's | /16 (255.255.0.0) | opdracht §5.2 |
| Labgateway (`LAB_GW`) | 10.20.0.1 | DHCP-lease edge01, 2026-11-12 |
| DNS-server lab | 10.20.0.1 | `/etc/resolv.conf` |
| Gereserveerd voor het labo | 10.20.27.0/24 | opdracht §5.2 |
| **Ons groepsblok** | **10.20.27.100 – 10.20.27.109** | docent, 2026-11-12 |
| Proxmox-bridge | vmbr0 | opdracht §5.2 |

## Adrestoewijzing

| IP | Hostname | Rol | VMID | MAC | Status |
| --- | --- | --- | --- | --- | --- |
| 10.20.27.2 | Proxmox | buitenste Proxmox-machine (door docent, buiten blok – navragen) | – | – | in gebruik |
| 10.20.27.100 | – | reserve | – | – | vrij |
| 10.20.27.101 | edge01 | Traefik, CoreDNS, Tailscale | 101 | bc:24:11:35:84:c5 | in gebruik |
| 10.20.27.102 | media01 | Jellyfin, Authentik, join, adminapp | 102 | … | in gebruik |
| 10.20.27.103 | game01 | Minecraft, wereldkaart | 103 | … | in gebruik |
| 10.20.27.104–109 | – | reserve | – | – | vrij |

## Tailscale-adressen

| Node | Tag | Tailscale-IP | Naam in de documentatie |
| --- | --- | --- | --- |
| edge01 | tag:edge | 100.66.30.11 | `EDGE_TS_IP` |
| media01 | tag:media | 100.103.158.2 | `MEDIA_TS_IP` |
| game01 | tag:game | 100.111.224.124 | `GAME_TS_IP` |

Tailscale-adressen komen uit 100.64.0.0/10 (CGNAT-bereik) en zijn alleen binnen de tailnet bruikbaar; ze zijn niet geheim.

## Hostnames (pixelpeak.test)

| Naam | Lab-antwoord | Tailnet-antwoord |
| --- | --- | --- |
| jellyfin.pixelpeak.test | 10.20.27.101 | 100.66.30.11 |
| auth.pixelpeak.test | 10.20.27.101 | 100.66.30.11 |
| admin.pixelpeak.test | 10.20.27.101 | 100.66.30.11 |
| join.pixelpeak.test | 10.20.27.101 | 100.66.30.11 |
| map.pixelpeak.test | 10.20.27.101 | 100.66.30.11 |
| minecraft.pixelpeak.test | 10.20.27.103 | 100.111.224.124 |

## Poorten

| VM | Poort | Dienst | Bereikbaar vanaf |
| --- | --- | --- | --- |
| edge01 | 80/tcp | Traefik | iedereen (lab + tailnet) |
| edge01 | 53/udp+tcp | CoreDNS | iedereen (lab + tailnet) |
| media01 | 8096/tcp | Jellyfin | alleen edge01 |
| media01 | 9000/tcp | Authentik | alleen edge01 |
| media01 | 8082/tcp | uitnodigingspagina | alleen edge01 |
| media01 | 8083/tcp | adminapp | alleen edge01 |
| game01 | 8081/tcp | wereldkaart | alleen edge01 |
| game01 | 25565/tcp | Minecraft (host-netwerk) | lab + Tailscale `group:mc-players`; whitelist |
| alle | 22/tcp | SSH | alleen IT-beheer (`ADMIN_IPS` + `group:it-admins` via Tailscale) |
| alle | 41641/udp | Tailscale (WireGuard) | tunnelverkeer |
| edge01 | 8080/tcp | Traefik dashboard + ping | alleen 127.0.0.1 (SSH-tunnel) |

## Conflictcontroles

| Datum | Adres | Methode | Resultaat |
| --- | --- | --- | --- |
| 2026-11-11 | 10.20.27.3 | `ping`, `ip neigh`, `qm config 101` | bezet door ander toestel (MAC bc:24:11:44:31:15) – niet gebruikt |
| 2026-11-12 (na toewijzing blok) | 10.20.27.101–103 | `ping` vanaf Proxmox + `ip neigh` | vrij → toegewezen aan edge01, media01, game01 |
