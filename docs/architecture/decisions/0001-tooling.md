# ADR-0001: Basistooling en werkwijze

- Status: aanvaard
- Datum: 2026-11-11
- Auteurs: Delmar Ramcic, Finn Van Peteghem

## Context
We bouwen met twee personen een enterprise-labo op één Proxmox-machine
(5 vCPU, 15 GB RAM, 75 GB disk). De opdracht eist reproduceerbare
deployments, versiebeheer vanaf week 1 en traceerbaarheid van beslissingen.

## Beslissing
| Onderwerp | Keuze |
|---|---|
| Versiebeheer | Git, private repo op GitHub, projectbord met issues |
| Werkwijze | branch per taak, pull request, review door de ander |
| Besturingssysteem VM's | Debian 13.7.0, minimale installatie |
| Containers | Docker Engine via de officiële Docker apt-repo |
| Orkestratie | Docker Compose v2 (`docker compose`), één `compose.yml` per VM |
| Host-firewall | nftables met eigen tabel |
| Imageversies | altijd gepinde tags, nooit `latest` |
| Secrets | lokale `.env` per VM, `.env.example` in Git, wachtwoordmanager |

## Alternatieven
- **`docker.io` uit de Debian-repo**: eenvoudiger, maar oudere versie en
  Compose v2 niet altijd beschikbaar. Verworpen.
- **ufw i.p.v. nftables**: makkelijker, maar wordt net als INPUT-regels
  omzeild door Docker-poorten en geeft minder controle. Verworpen.
- **Portainer / handmatige `docker run`**: niet reproduceerbaar uit Git. Verworpen.

## Gevolgen
- + Elke VM is opnieuw op te bouwen met `git clone` + `.env` + `docker compose up -d`.
- + Reviews en commits vormen samen het procesdossier.
- − Wie in de `docker`-groep zit, is feitelijk root: alleen beheerders.
- − Gepinde versies moeten we zelf bijwerken (risico: verouderde images).

## Bronnen
- Docker docs: Install Docker Engine on Debian
- Opdrachttekst hoofdstuk 6.2 en 9
