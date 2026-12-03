# ADR-0007 – Jellyfin SSO-plugin: K0lin-fork 5.0.0.0

**Status:** Voorgesteld (wacht op goedkeuring docent, §6.8)
**Datum:** 2026-12-03
**Auteur:** Finn

## Context
Jellyfin 10.11.11 moet via OIDC aanmelden bij Authentik. De oorspronkelijke plugin (9p4/jellyfin-plugin-sso) is gearchiveerd. Er bestaan meerdere forks:
| Fork | Versie voor 10.11 | Status |
| --- | --- | --- |
| K0lin | 5.0.x (5.1+ enkel voor Jellyfin 12) | stabiel |
| Buco7854 | 4.0.0.7 (fix voor rolpermissies die niet bewaard worden op 10.11) | stabiel |
| Flowfin/iderex | 4.3.0-beta | beta → valt af |

## Beslissing
SSO-Auth **5.0.0.0** van de K0lin-fork.
- Repository: `https://raw.githubusercontent.com/k0lin/jellyfin-plugin-sso/manifest-release/manifest.json`
- meta.json: `owner: k0lin`, `targetAbi: 10.11.11.0`, GUID `505ce9d1-d916-42fa-86ca-673ef241d7df`
- Bewijs (media01, `docker logs jellyfin`):
  - `14:31:05 Plugin installed: SSO Authentication 5.0.0.0`
  - `14:31:50 Loaded plugin: SSO-Auth 5.0.0.0`
- Repository na installatie verwijderd → geen automatische updates (versie vastgezet).

## Gevolgen
- + Stabiele release, gebouwd voor exact onze Jellyfin-versie.
- − Fork van een gearchiveerd project: onderhoud hangt af van één persoon.
- − Mogelijk is de 10.11-bug met rolpermissies niet opgelost → controle in JEL-01 (permissies na herstart). Faalt die controle, dan stappen we over naar Buco7854 4.0.0.7. Dat kan zonder dataverlies, want de GUID en de configuratiesleutels zijn gelijk.
- Updaten = bewust: repository tijdelijk toevoegen, versie kiezen, ADR bijwerken.

## Goedkeuring
- Docent: <naam/datum invullen>
