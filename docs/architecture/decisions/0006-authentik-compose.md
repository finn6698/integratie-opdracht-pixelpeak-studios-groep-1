# ADR-0006: Authentik afgeslankt ten opzichte van de officiële Docker Compose

- Status: aanvaard
- Datum: 2026-12-03
- Auteurs: Finn Van Peteghem, Delmar Ramcic

## Context
Authentik is de centrale identity provider voor Jellyfin (OIDC), de adminapp en de wereldkaart
(forward auth). We installeren het op media01 via Docker Compose, vertrekkend van de officiële
compose van goauthentik.io (hergebruik vermeld in het procesdossier).

Sinds release 2025.10 heeft Authentik geen Redis meer nodig: de stack bestaat uit PostgreSQL,
een server en een worker. Wij gebruiken versie 2026.8.5.

De opdracht stelt eisen die de officiële compose niet standaard volgt:
- "geen privileged containers zonder expliciete, goedgekeurde motivatie" (§6.2);
- "de database hoort niet op hetzelfde onbeperkte netwerk als alle applicatiecontainers;
  publiceer geen databasepoort op de VM-host" (§5.3);
- media01 heeft maar 5,5 GB RAM voor Jellyfin, Authentik, PostgreSQL, adminapp en join-pagina.

## Beslissing
We nemen de officiële compose als basis, met drie bewuste afwijkingen:

| # | Officiële compose | Onze compose | Reden |
| --- | --- | --- | --- |
| 1 | worker mount `/var/run/docker.sock` en draait als `root` | geen docker.sock, worker draait als standaardgebruiker | de socket is alleen nodig om outposts als aparte containers te laten beheren; wij gebruiken de **embedded outpost** in de server. Wie de socket heeft, heeft root op media01. |
| 2 | PostgreSQL op het standaardnetwerk van de stack | PostgreSQL alleen op `authentik-db` (`internal: true`), geen `ports:` | alleen server en worker bereiken de database; Jellyfin, join en adminapp niet; geen DB-poort op de host; geen internettoegang vanuit dat netwerk |
| 3 | geen resourcelimieten | `mem_limit`: PostgreSQL 512 MB, server 1,5 GB, worker 768 MB | media01 blijft binnen het RAM-budget van 5,5 GB naast Jellyfin (1,5 GB) |

Verder:
- Versies gepind: `ghcr.io/goauthentik/server:2026.8.5`, `postgres:16-alpine`.
- Secrets (`AUTHENTIK_SECRET_KEY`, `PG_PASS`) staan in `media01/.env` (chmod 600, niet in Git);
  `.env.example` bevat alleen lege variabelen.
- De server publiceert alleen `10.20.27.102:9000`; de nftables-chain `backends` laat alleen
  10.20.27.101 (Traefik) door.

## Alternatieven
- **Officiële compose ongewijzigd:** snelst, maar een root-worker met docker.sock en een
  database zonder netwerkscheiding. In strijd met §5.3 en §6.2. Verworpen.
- **Aparte outpost-container (proxy outpost) i.p.v. embedded:** nodig met docker.sock voor
  automatisch beheer, of handmatig met een extra container en token. Meer RAM en meer
  secrets, zonder voordeel voor één forward-auth-setup. Verworpen.
- **PostgreSQL op een aparte VM:** sterkere scheiding, maar een vierde VM past niet in het
  resourcebudget en de opdracht vraagt drie VM's. Verworpen.
- **Redis behouden:** niet meer nodig sinds 2025.10; een extra container zonder functie. Verworpen.

## Gevolgen
- \+ Geen root-equivalente toegang tot de Docker-daemon vanuit een applicatiecontainer.
- \+ Database onbereikbaar voor andere containers en voor het netwerk; `internal: true`
  blokkeert ook uitgaand verkeer vanuit dat netwerk.
- \+ Voorspelbaar RAM-gebruik op media01.
- − Outposts kunnen niet automatisch als containers uitgerold worden; voor deze opdracht
  volstaat de embedded outpost.
- − Bij een upgrade vergelijken we de nieuwe officiële compose handmatig met de onze.
- − Te krappe geheugenlimieten kunnen Authentik laten herstarten (OOM); opvolgen met
  `docker stats` en de limieten zo nodig bijstellen.
- - Wijziging 2026-12-03: server-limiet van 1 GB naar 1,5 GB. Meting in rust gaf 786 MiB / 1 GiB (77 %); onder     belasting (OIDC, forward auth) dreigde een OOM-herstart. Totaal op media01 blijft ±4,4 GB        van 5,5 GB.

## Verificatie
```bash
# op media01
sudo docker inspect authentik-worker --format '{{json .Mounts}}'           # geen docker.sock
sudo ss -tlnp | grep 5432                                                    # leeg
sudo docker network inspect media01_authentik-db --format '{{.Internal}}'   # true
sudo docker inspect jellyfin --format '{{json .NetworkSettings.Networks}}'  # alleen apps
sudo docker stats --no-stream                                               # binnen de limieten
```
Test-ID's: `PRX-03` (database niet bereikbaar), `PVE-01` (resources).

## Bronnen
- Officiële Authentik Docker Compose (goauthentik.io), versie 2026.8
- Authentik release notes 2025.10 (Redis verwijderd)
- Opdrachttekst §5.3, §6.2, §6.6
