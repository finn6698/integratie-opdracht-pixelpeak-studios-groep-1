# ADR-0005: Traefik in host-netwerkmodus met file provider

- Status: aanvaard
- Datum: 2026-11-19
- Auteurs: Finn Van Peteghem, Delmar Ramcic

## Context
Traefik op edge01 is het enige normale toegangspunt voor de webdiensten. De opdracht vraagt:
- een **lokaal** en een **Tailscale-entrypoint** met dezelfde webroutes (§6.5);
- routing naar backends op **andere VM's**: Jellyfin, Authentik, adminapp en join-pagina
  op media01 (10.20.27.102), de wereldkaart op game01 (10.20.27.103);
- een dashboard dat **niet onbeveiligd bereikbaar** is;
- duidelijk gescheiden static en dynamic config.

Twee keuzes liggen open: hoe Traefik netwerkmatig draait (bridge of host) en waar Traefik
zijn routes vandaan haalt (Docker-labels of bestanden).

## Beslissing
1. **Host-netwerkmodus** (`network_mode: host`). Traefik bindt rechtstreeks op:
   - `10.20.27.101:80` → entrypoint `lab`
   - `100.66.30.11:80` → entrypoint `tailnet`
   - `127.0.0.1:8080` → entrypoint `internal` (dashboard en ping)
2. **File provider:** alle routers, services en middlewares staan in
   `edge01/traefik/dynamic/*.yml`, in Git. De static config staat apart in
   `edge01/traefik/traefik.yml`.
3. **Geen Docker-socket** gemount in de Traefik-container.
4. **Dashboard alleen via SSH-tunnel:** `ssh -L 8080:127.0.0.1:8080 edge01`.

## Alternatieven
- **Bridge-netwerk met gepubliceerde poorten** (`10.20.27.101:80:80` en `100.66.30.11:80:81`):
  werkt ook, maar Docker publiceert dan via DNAT en de FORWARD-chain, waardoor de host-firewall
  moeilijker te volgen is (zie de nftables-valkuil). Binden op het Tailscale-adres faalt bovendien
  als Docker vóór Tailscale start. Verworpen.
- **Eén entrypoint op `:80` (alle interfaces):** eenvoudiger, maar dan luistert Traefik ook op
  interfaces die we niet bedoelen (bv. Docker-bridges), en kunnen we lab- en tailnet-verkeer
  niet apart routeren of loggen. Verworpen.
- **Docker-provider met labels:** de gebruikelijke manier, maar:
  - vereist `/var/run/docker.sock` in de container: wie Traefik overneemt, heeft root op edge01;
  - labels werken alleen voor containers op dezelfde host, terwijl onze backends op media01 en
    game01 draaien, dus we zouden toch bestanden nodig hebben.
  Verworpen.
- **Dashboard met `api.insecure: true`:** zet het dashboard open op poort 8080 voor iedereen.
  In strijd met §6.5. Verworpen.

## Gevolgen
- \+ Lab- en tailnet-verkeer komen binnen op aparte entrypoints, met dezelfde routes
  (`entryPoints: [lab, tailnet]`); in de accesslog is per verzoek zichtbaar via welke ingang.
- \+ Geen Docker-socket: minder aanvalsoppervlak en geen root-equivalent in de proxy.
- \+ Alle routing staat leesbaar in Git; een wijziging is een commit en een review.
- \+ De host-firewall is eenvoudig: input-chain `tcp dport 80` op `ens18` en `tailscale0`.
- − Traefik start pas correct als Tailscale op is (bind op 100.66.30.11). Opgevangen met
  `restart: unless-stopped`.
- − Nieuwe dienst = handmatig een router en service toevoegen in `routes.yml` (geen
  automatische detectie). Voor vijf diensten aanvaardbaar.
- − In host-modus deelt Traefik het netwerk van de host; een fout in een entrypoint-adres
  kan op een verkeerde interface luisteren. Controle: `sudo ss -tlnp | grep traefik`.

## Verificatie
- `sudo ss -tlnp | grep traefik` → alleen `10.20.27.101:80`, `100.66.30.11:80`, `127.0.0.1:8080`
- `docker inspect traefik` → geen mount van `docker.sock`
- `curl -sI http://10.20.27.101:8080/` vanaf de laptop → geen verbinding
- Test-ID's: `PRX-01`, `PRX-03`, `WEB-01`

## Bronnen
- Opdrachttekst §5.3, §6.5
- Traefik v3-documentatie: entrypoints, file provider, API & dashboard
- ADR-0004 (geen subnetrouter): verklaart het Tailscale-adres 100.66.30.11
