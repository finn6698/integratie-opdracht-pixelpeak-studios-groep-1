# ADR-0002: Securityzones logisch afdwingen in plaats van met VLAN's

- Status: aanvaard
- Datum: 2026-11-12
- Auteurs: Delmar Ramcic, Finn Van Peteghem

## Context
De opdracht vraagt minstens zeven securityzones: Staff, IT, Media services, Game,
Management, Guest en DMZ/edge. Klassiek maak je zulke zones met aparte VLAN's of
subnetten en een firewall ertussen.

In deze opdracht kan dat niet:
- Elke VM moet met één VirtIO-netwerkkaart rechtstreeks op de bestaande bridge `vmbr0`.
- Extra bridges of VLAN's zijn uitdrukkelijk verboden (opdracht §5.2).
- Alle VM's zitten in hetzelfde labnetwerk `10.20.0.0/16`, met een blok van tien adressen
  (10.20.27.100–109) en het labmasker /16.
- Campusrouters en centrale firewalls mogen we niet aanpassen (§14).

De drie VM's delen dus één laag-2-netwerk. Zonder extra maatregelen kan elk toestel
in het lab elke poort op elke VM proberen te bereiken.

## Beslissing
We maken de zones **logisch**: niet met netwerksegmenten, maar met identiteit en
filtering op meerdere enforcement points.

| Enforcement point | Wat het afdwingt |
| --- | --- |
| nftables per VM | backendpoorten alleen vanaf `EDGE_IP`; SSH alleen voor IT |
| Docker-netwerken | PostgreSQL alleen bereikbaar voor Authentik; geen DB-poort op de host |
| Tailscale-policy | per gebruiker/groep welke node en poort; deny by omission |
| Traefik op edge01 | enige webingang; host-based routing; identity-headers wissen |
| Authentik | wie je bent (authenticatie), welke groep (autorisatie), TOTP, sessies |
| Applicatie | Jellyfin-rollen, Minecraft-whitelist en `online-mode` |

Zo vertalen de zones zich:

| Zone | Hoe ze bestaat |
| --- | --- |
| Guest | labclient zonder tailnet- en Authentik-account: bereikt alleen edge01:80 en ziet alleen de join-pagina |
| Staff | tailnetgebruiker + Authentik `pp-media-users` |
| IT | Tailscale `group:it-admins` + Authentik `pp-it-admins` + SSH-sleutel, of beheerlaptop in `ADMIN_IPS` |
| Media services | media01: poorten alleen open voor `EDGE_IP` |
| Game | game01: 25565 open (lab + mc-groep), 8081 alleen voor `EDGE_IP` |
| Management | SSH, Proxmox-GUI, Authentik-admin en Traefik-dashboard (dit laatste alleen via SSH-tunnel) |
| DMZ/edge | edge01: Traefik en DNS, de trust boundary voor webverkeer |

## Alternatieven
- **VLAN's per zone op `vmbr0`**: klassieke segmentatie, maar verboden door de opdracht
  en niet mogelijk zonder aanpassingen aan het campusnetwerk. Verworpen.
- **Extra Proxmox-bridge met edge01 als router/NAT**: echte L3-scheiding, maar ook verboden
  (geen extra bridge; edge01 mag geen default gateway zijn). Verworpen.
- **Kleinere subnetmaskers (/28, /29) per VM**: lijkt segmentatie, maar breekt de
  labconnectiviteit en is in strijd met het verplichte /16-masker. Verworpen.
- **Alleen vertrouwen op Tailscale-ACL's**: dekt lokaal labverkeer niet, want lokale
  clients komen niet via Tailscale binnen. Onvoldoende als enige maatregel.

## Gevolgen
- \+ Voldoet aan de opdracht zonder het labnetwerk te wijzigen.
- \+ Toegang hangt af van identiteit, niet van netwerklocatie (zero-trust-gedachte):
  netwerkbereikbaarheid alleen geeft nog geen toegang.
- \+ Elke regel is testbaar met een test-ID (zie toegangsregelmatrix).
- − Geen L2-isolatie: een toestel in het lab kan ARP- en broadcastverkeer van onze VM's zien
  en poorten proberen. De host-firewall moet dus op elke VM kloppen.
- − Meer enforcement points betekent meer kans op een configuratiefout; negatieve tests
  zijn daarom verplicht na elke wijziging.
- − Een fout in nftables (bv. Docker die INPUT-regels omzeilt) maakt een backend meteen
  bereikbaar voor het hele lab. Daarom staat de backendfilter in een eigen `prerouting`-chain (prioriteit -150, vóór Docker-DNAT) en worden poorten aan één IP gebonden; zie `docs/access/reverse-proxy.md` en SEC-01.

## Verificatie
`SEC-01`, `SEC-02`, `PRX-02`, `PRX-03`, `WEB-02`, `MAP-03`, `VPN-03`, `VPN-04`, `MC-02`

## Bronnen
- Opdrachttekst §5.2 (labnetwerk), §6.3 (zones en minimale policy), §14 (buiten scope)
- docs/network/zones-access-matrix.md
