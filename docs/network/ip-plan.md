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
| 10.20.27.102 | media01 | Jellyfin, Authentik, join, admin | 102 | … | gepland |
| 10.20.27.103 | game01 | Minecraft, wereldkaart | 103 | … | gepland |
| 10.20.27.104–109 | – | reserve | – | – | vrij |

## Tailscale-adressen

| Node | Tag | Tailscale-IP | Variabele |
| --- | --- | --- | --- |
| edge01 | tag:edge | 100.x.y.z | 100.66.30.11 |
| media01 | tag:media | 100.x.y.z | 100.103.158.2 |
| game01 | tag:game | 100.x.y.z | 100.111.224.124 |

## Hostnames (pixelpeak.test)

| Naam | Lab-antwoord | Tailnet-antwoord |
| --- | --- | --- |
| jellyfin.pixelpeak.test | 10.20.27.101 | EDGE_TS_IP |
| auth.pixelpeak.test | 10.20.27.101 | EDGE_TS_IP |
| admin.pixelpeak.test | 10.20.27.101 | EDGE_TS_IP |
| join.pixelpeak.test | 10.20.27.101 | EDGE_TS_IP |
| map.pixelpeak.test | 10.20.27.101 | EDGE_TS_IP |
| minecraft.pixelpeak.test | 10.20.27.103 | GAME_TS_IP |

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
| game01 | 25565/tcp | Minecraft | lab + Tailscale mc-groep |
| alle | 22/tcp | SSH | alleen IT-beheer |

## Conflictcontroles

| Datum | Adres | Methode | Resultaat |
| --- | --- | --- | --- |
| 2026-11-11 | 10.20.27.3 | `ping`, `ip neigh`, `qm config 101` | bezet door ander toestel (MAC bc:24:11:44:31:15) – niet gebruikt |
| … | 10.20.27.101–103 | `ping`, `ip neigh` | … |
