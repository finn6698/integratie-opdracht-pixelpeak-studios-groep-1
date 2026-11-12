# PixelPeak Studios – Enterprise Networks integratieopdracht

Een kleine, afgeschermde enterprise-omgeving voor een game- en mediastudio: Proxmox, Tailscale, Traefik, Authentik, Jellyfin, Minecraft en een groepsgebonden wereldkaart.

> Kernidee: netwerktoegang, authenticatie en autorisatie zijn drie aparte controles. Wie kan verbinden, mag nog niet aanmelden; wie kan aanmelden, mag nog niet elke dienst gebruiken.

## Team

| Naam | Spoor | Hoofdtaken |
| --- | --- | --- |
| Delmar Ramcic | A – netwerk, VPN en game | Proxmox, VM's, nftables, SSH, Tailscale, DNS, Minecraft, wereldkaart |
| Finn Van Peteghem | B – platform, proxy en identiteit | Docker, Traefik, Jellyfin, uitnodigingspagina, Authentik, OIDC, forward auth, TOTP |

Elke wijziging wordt door de andere persoon gereviewd; elk teamlid test ook buiten het eigen spoor. Zie [bijdrageoverzicht](docs/contributions.md).

## Architectuur

```text
                 lab (10.20.0.0/16)  of  Tailscale
                              |
        +---------------------+----------------------+
        | web (HTTP :80)                             | Minecraft (TCP 25565)
        v                                            v
  edge01 10.20.27.101                          game01 10.20.27.103
  Traefik + CoreDNS                            Minecraft (whitelist)
        |                                            ^
        | alleen edge01 bereikt de backends          |
        +--> media01 10.20.27.102                    |
        |      Jellyfin · Authentik · PostgreSQL     |
        |      adminapp · uitnodigingspagina         |
        +--> game01 :8081 wereldkaart ---------------+
```

| VM | IP | vCPU | RAM | Disk | Rol |
| --- | --- | ---: | ---: | ---: | --- |
| edge01 | 10.20.27.101 | 1 | 1,5 GB | 10 GB | Traefik, interne DNS, Tailscale, filtering |
| media01 | 10.20.27.102 | 2 | 5,5 GB | 28 GB | Jellyfin, Authentik, PostgreSQL, adminapp, uitnodigingspagina |
| game01 | 10.20.27.103 | 2 | 3,5 GB | 12 GB | Minecraft, wereldkaart |

Volledig schema en trust boundaries: [docs/architecture/overview.md](docs/architecture/overview.md)

## Toegangspatronen

|
