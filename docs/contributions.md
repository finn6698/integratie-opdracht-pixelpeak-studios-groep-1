# Bijdrageoverzicht – PixelPeak Studios

## Delmar Ramcic

| Onderdeel | Gebouwd | Getest | Gereviewd |
| --- | --- | --- | --- |
| Proxmox, VM's, nftables, SSH | 3 VM's (`edge01`, `media01`, `game01`) ingericht op Proxmox (`proxmox/vm-inventory.md`, `proxmox/network-plan.md`, `docs/architecture/resource-budget.md`, ADR-0001/0002/0003), SSH-hardening en `nftables` met `prerouting`-chain vóór Docker-DNAT | `PVE-01` (baseline VM's & budget), `SEC-01`, `SEC-02`, `MGT-01` | Docker- en reverse-proxy-wijzigingen van Finn |
| Tailscale (policy, tags, tests) | Tailscale-nodes met tags (`tag:edge`, `tag:media`, `tag:game`), ACL-policy en policy-tests (`docs/access/tailscale-policy.md`, ADR-0004) | `VPN-01`, `VPN-02`, `VPN-03`, `VPN-04` (incl. rij 2), eindpoortscans (`nmap`) | Authentik-groeps- en forward-auth-configuratie van Finn |
| CoreDNS / Split DNS | CoreDNS op `edge01` met `Corefile`, `lab.hosts`, `tailnet.hosts` en Split DNS voor `*.pixelpeak.test` | `DNS-01` en DNS-resolutie over lab en Tailscale | Traefik-routes en hostnames op `edge01` |
| Minecraft, wereldkaart | Minecraft-server op `game01` (`online-mode=true`, whitelist, `MC_OPS` leeg, RCON dicht) en wereldkaart (`:8081`) achter Traefik | `MC-01`, `MC-02`, `MAP-01`, `MAP-02`, `MAP-03` | Join-pagina, Jellyfin-OIDC en `enrollment-lifecycle.md` |
| Authentik-enrollmentflow (`pp-enrollment`) | Meegewerkt aan de opzet en controle van de enrollment-flow en rollenstructuur | `IAM-03`, `IAM-04`, `IAM-05` | Enrollment-, TOTP- en offboarding-documentatie van Finn |

## Finn Van Peteghem

| Onderdeel | Gebouwd | Getest | Gereviewd |
| --- | --- | --- | --- |
| Docker, Traefik | Docker Compose-stacks (`edge01`, `media01`) met geheugenlimieten (`docs/architecture/decisions/0006-authentik-compose.md`, `0005-traefik-hostmode-fileprovider.md`), Traefik-entrypoints, `secure-headers`, `strip-identity` en log-redactie (`RequestPath: drop`) | `PVE-01` (incl. metingen 4 & 5), `PRX-01`, `PRX-02`, `PRX-03`, `ERR-01`, `FAIL-01`, `IAM-02`, eindpoortscans (`nmap`) | Proxmox/VM-opzet, `nftables`-regels en Tailscale-policy van Delmar |
| Join-pagina, Jellyfin | Statische uitnodigingspagina (`media01/join-page/`) en Jellyfin (`:8096`) met OIDC/SSO (`0007-jellyfin-sso-plugin.md`), `Known Proxies`, LAN-netwerken en break-glassaccount | `WEB-01`, `WEB-02`, `JEL-01` t/m `JEL-06` (incl. sessiegedrag bij deactivatie) | Minecraft-configuratie en wereldkaart-integratie van Delmar |
| Authentik, Jellyfin-OIDC | Authentik (`server`, `worker`, interne `PostgreSQL`), single-use enrollment-flow (`pp-enrollment` met `External`-users), groepen en Jellyfin-OIDC met PKCE | `IAM-03`, `IAM-04`, `IAM-05`, `JEL-01` t/m `JEL-06` | CoreDNS/Split DNS-zones en Tailscale-tags/`tests` |
| Adminapp, forward auth, TOTP | `admin.pixelpeak.test` (`media01/adminapp/`) beveiligd via Traefik forward auth, verplichte TOTP (token validity 1 uur) en offboarding-checklist (`docs/access/enrollment-lifecycle.md`) | `IAM-01`, `IAM-02`, `FAIL-01` | `nftables`-poortscans (`SEC-01`, `PRX-03`) en game-/whitelist-gedrag |

## Samen

| Onderdeel | Wie deed wat |
| --- | --- |
| IAM-06 (goedkeuring en offboarding) | Delmar: beheer Authentik/Jellyfin + speler · Finn: kandidaat, Tailscale, whitelist, bewijs (plus gezamenlijke analyse van bevindingen A/B/C en `enrollment-lifecycle.md` §5) |
| Documentatie, slotvraag en demo | Finn: `acceptance-tests.md`, `risk-register.md`, `README.md`, secret-scan en bijdrageoverzicht · Delmar: `port-scan.md`, incidentrapport (`docs/operations/incident-report.md`) en procesdossier (`docs/process-log.md`) · Samen: `docs/final-answer.md` en demo-oefening met timer |

## Bijdragenota – Delmar Ramcic

Binnen PixelPeak Studios heb ik gewerkt aan de infrastructuur-, netwerk-, VPN- en gamediensten. Ik heb de drie Debian-VM's (`edge01`, `media01` en `game01`) op Proxmox ingericht binnen het afgesproken resourcebudget, SSH gehard (`sshadmins` en sleutelauthenticatie) en de `nftables`-firewall opgezet inclusief een `prerouting`-chain vóór Docker-DNAT zodat backendpoorten niet ongewenst openstaan. Daarnaast heb ik Tailscale (tags, ACL-beleid en policy-tests) en CoreDNS met Split DNS (`*.pixelpeak.test`) ingericht voor zowel het labnetwerk als het tailnet, en op `game01` de Minecraft-server en wereldkaart (`:8081`) draaiend gezet met whitelist- en operator-controles.

Een belangrijk leerpunt was dat netwerk- en applicatielaag elkaar moeten aanvullen: zo bleek tijdens `IAM-06` dat een speler met operatorrechten (`ops.json` via `MC_OPS`) de whitelist kon omzeilen, wat is opgelost met `deop`, het legen van `MC_OPS` en het vastleggen van die stap in de offboarding-procedure. Ook de samenwerking met Finn bij reviews en gezamenlijke tests (zoals `IAM-06` en de eindpoortscans) hielp om fouten snel te vinden en te documenteren.

## Bijdragenota – Finn Van Peteghem

Binnen PixelPeak Studios heb ik de Docker-stacks op `media01` en `edge01`, de Traefik reverse proxy (inclusief `strip-identity`, `secure-headers` en log-redactie) en Authentik (enrollment-flow met `External`-gebruikers, groepen, Jellyfin-OIDC met PKCE en TOTP met 1 uur token validity op `adminapp`) opgezet. Daarnaast heb ik gewerkt aan de `join`-pagina, `enrollment-lifecycle.md`, `acceptance-tests.md`, `risk-register.md`, `README.md` en de secret-scan. Belangrijke leerpunten waren het verhogen van het geheugenlimiet voor `authentik-server` naar `1,5 GiB` (`PVE-01`), het blokkeren van header-spoofing (`IAM-02`), het corrigeren van het user type naar `External` (`IAM-03`) en het meenemen van Jellyfin-device-intrekking bij offboarding (`JEL-04`, `IAM-06`). Tijdens `IAM-06` heb ik bewust vanuit de rol van kandidaat en met Tailscale- en whitelist-controles getest naast Delmars beheeracties.
