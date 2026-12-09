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

| Dienst | Hostname | Beveiliging |
| --- | --- | --- |
| Jellyfin | `jellyfin.pixelpeak.test` | Traefik + Authentik OIDC + groep `pp-media-users` |
| Authentik | `auth.pixelpeak.test` | login- en enrollmentflows; beheer alleen IT |
| Adminapp | `admin.pixelpeak.test` | forward auth + `pp-it-admins` + TOTP |
| Uitnodigingspagina | `join.pixelpeak.test` | publiek, geen login; backend alleen via edge01 |
| Wereldkaart | `map.pixelpeak.test` | forward auth + `pp-map-viewers` |
| Minecraft | `minecraft.pixelpeak.test:25565` | lab rechtstreeks; extern alleen Tailscale-groep; whitelist |

## Repository

| Map / bestand | Inhoud |
| --- | --- |
| `docs/architecture/` | overzicht, resourcebudget, trust boundaries, beslissingen (ADR's) |
| `docs/network/` | IP-plan, zones en toegangsregelmatrix |
| `docs/access/` | Tailscale-policy, reverse proxy, identity-matrix, enrollment-lifecycle |
| `docs/operations/` | installatierunbook, incidentrapport |
| `docs/testing/` | acceptatietests, risicoregister, testplannen |
| `docs/evidence/` | geredigeerde screenshots per test |
| `docs/process-log.md` | procesdossier: hoe de oplossing stap voor stap ontstond |
| `proxmox/` | VM-inventaris en netwerkplan |
| `edge01/`, `media01/`, `game01/` | Compose-bestanden en configuratie per VM |
| `scripts/` | installatie- en hulpscripts |
| `.env.example` | alle variabelen, zonder echte waarden |

## Deployen

Per VM (voorbeeld media01):

```bash
# eenmalig: read-only deploy key (Host github-pixelpeak in ~/.ssh/config); op de VM's wordt nooit gecommit
git clone git@github-pixelpeak:finn6698/integratie-opdracht-pixelpeak-studios-groep-1.git ~/pixelpeak
cd ~/pixelpeak/media01
cp ../.env.example .env      # alleen de media01-variabelen invullen
chmod 600 .env
sudo docker compose config > /dev/null && sudo docker compose up -d
sudo docker compose ps
```

Wijzigingen gebeuren altijd op een laptop (commit + push); op de VM: `git pull`, `docker compose config`, `docker compose up -d`.

Volledige installatie vanaf een lege VM: [docs/operations/installation-runbook.md](docs/operations/installation-runbook.md)

## Waar vind ik...

| Vraag | Document |
| --- | --- |
| Welke adressen en poorten? | [ip-plan.md](docs/network/ip-plan.md) |
| Wie mag wat bereiken, en waar wordt dat afgedwongen? | [zones-access-matrix.md](docs/network/zones-access-matrix.md) |
| Welke groep krijgt welke dienst? | [identity-access-matrix.md](docs/access/identity-access-matrix.md) |
| Is alles getest? | [acceptance-tests.md](docs/testing/acceptance-tests.md) |
| Waarom deze keuze? | [decisions/](docs/architecture/decisions/) |
| Wat liep er mis en hoe losten we het op? | [process-log.md](docs/process-log.md), [incident-report.md](docs/operations/incident-report.md) |
| Welke risico's blijven er? | [risk-register.md](docs/testing/risk-register.md) |
| Staan er secrets in de history? | [secret-scan.md](docs/testing/secret-scan.md) |
| Wat is het antwoord op de slotvraag? | [final-answer.md](docs/final-answer.md) |
| Wie deed wat? | [contributions.md](docs/contributions.md) |

## Voor de beoordeling

- **Proxmox-host:** `10.20.27.2`; VM's `edge01` 10.20.27.101, `media01` 10.20.27.102, `game01` 10.20.27.103.
- **Namen opzoeken vanaf een labclient:** DNS-server `10.20.27.101` voor het domein `pixelpeak.test`, bv. `sudo resolvectl dns <interface> 10.20.27.101` en `sudo resolvectl domain <interface> ~pixelpeak.test` (zie DNS-01). Daarna werken `http://join.pixelpeak.test`, `jellyfin.`, `auth.`, `admin.` en `map.`.
- **Accounts:** testgebruikers en groepen staan in de [installatierunbook](docs/operations/installation-runbook.md) (Authentik → Gebruikers), de rechten per groep in [identity-access-matrix.md](docs/access/identity-access-matrix.md). Wachtwoorden staan **niet** in deze repo; die bezorgen we apart.
- **Startpunten:** [acceptance-tests.md](docs/testing/acceptance-tests.md) (28/28 PASS), [incident-report.md](docs/operations/incident-report.md), [process-log.md](docs/process-log.md), [final-answer.md](docs/final-answer.md).

## Secrets

Niets van het volgende staat in deze repo of in screenshots: wachtwoorden, Tailscale auth keys, Authentik-uitnodigingslinks of -tokens, OIDC client secrets, cookies, TOTP-seeds of -codes, ongeredigeerde publieke IP's, mediabestanden.
Echte waarden staan in lokale `.env`-bestanden op de VM's en in de wachtwoordmanager van het team. Belandt er toch een secret in Git: intrekken, vervangen en documenteren als incident.

## Mijlpalen

| Week | Mijlpaal | Tag | Status |
| --- | --- | --- | --- |
| 1 | baseline en projectcharter | `week-01` | ☑ |
| 2 | VM- en netwerkbasis | `week-02` | ☑ |
| 3 | securityarchitectuur | `week-03` | ☑ |
| 4 | beheer en baselinebeveiliging | `week-04` | ☑ |
| 5 | VPN-baseline | `week-05` | ☑ |
| 6 | directe game access | `week-06` | ☑ |
| 7 | VPN-securityanalyse | `week-07` | ☑ |
| 8 | diensten via reverse proxy | `week-08` | ☑ |
| 9 | centrale identiteit | `week-09` | ☑ |
| 10 | identity-aware toegang | `week-10` | ☑ |
| 11 | finale integratie | `week-11` | ☑ |
| 12 | verdediging | `final` | ☐ |

## Slotvraag

Waarom hebben de uitnodigingspagina, Jellyfin, de wereldkaart en Minecraft verschillende beveiligingslagen nodig, en hoe voorkomen we dat registratie, VPN, proxy of login te veel vertrouwen geeft? → [docs/final-answer.md](docs/final-answer.md)
