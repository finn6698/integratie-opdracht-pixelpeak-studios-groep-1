# ADR-0003: Geen subnetrouter, elke VM een eigen Tailscale-node

- Status: aanvaard
- Datum: 2026-11-19
- Auteurs: Finn Van Peteghem, Delmar Ramcic

## Context
Externe gebruikers (medewerkers, playtesters, beheerders) moeten via Tailscale bij de
diensten op edge01, media01 en game01 kunnen. Tailscale biedt daarvoor twee manieren:

1. **Subnetrouter:** één node adverteert een route naar het labnetwerk (bv. 10.20.27.100/29
   of 10.20.0.0/16). Tailnet-clients bereiken dan de labadressen via die node.
2. **Elke VM een eigen node:** Tailscale op edge01, media01 en game01 apart, elk met een
   eigen Tailscale-IP en tag.

De opdracht (§6.4) vraagt expliciet de tweede manier: "Gebruik geen subnetrouter en
adverteer geen routes naar het groepsblok of labnetwerk." We leggen hier vast waarom dat
ook technisch de betere keuze is.

## Beslissing
Elke VM is een eigen tailnet-node met een herkenbare hostname en een eigen tag:

| VM | Tag | Tailscale-IP |
| --- | --- | --- |
| edge01 | `tag:edge` | 100.66.30.11 |
| media01 | `tag:media` | 100.103.158.2 |
| game01 | `tag:game` | 100.111.224.124 |

Er is geen `--advertise-routes`, geen exit node en geen regel naar een labsubnet in de policy.

## Alternatieven
- **Subnetrouter op edge01 voor het groepsblok:** één node, eenvoudiger op te zetten.
  Verworpen:
  - De policy kan dan alleen op labadressen filteren, niet op tags. "Playtester mag alleen
    TCP 25565 op game01" wordt een regel op een IP, en elke IP-wijziging breekt de policy.
  - Al het externe verkeer gaat door edge01, ook Minecraft. Dat strookt niet met het ontwerp
    (Minecraft gaat rechtstreeks naar game01) en maakt edge01 een extra single point of failure.
  - Het bron-IP dat de backend ziet, wordt dat van de subnetrouter (SNAT), niet dat van de
    tailnet-gebruiker. Logs op game01 tonen dan niet meer wie verbond.
  - Een route naar het labnetwerk geeft tailnet-gebruikers mogelijk zicht op andere toestellen
    in het lab, ook die van andere groepen.
  - Verboden door de opdracht.
- **Subnetrouter voor het volledige labnetwerk (10.20.0.0/16):** nog breder. Verworpen om
  dezelfde redenen, en een schending van least privilege.
- **Exit node:** stuurt al het internetverkeer van de client via het lab. Niet nodig en
  verboden. Verworpen.

## Gevolgen
- \+ **Fijnmazige policy per node en per poort:** `group:mc-players` → alleen
  `tag:game:25565`; IT → `tag:*:22`. De policy-`tests` controleren dat bij elke opslag.
- \+ **Deny by omission werkt per node:** media01 is onzichtbaar voor een playtester; in
  `tailscale status` van `player-test` staat media01 niet eens (padmeting locatie 1, meting 2).
- \+ **Identiteit blijft zichtbaar:** de backend ziet het Tailscale-IP van de echte client
  (CoreDNS-log: queries van 100.75.153.112), niet dat van een router.
- \+ **Geen extra hop:** Minecraft-verkeer gaat rechtstreeks naar game01, niet via edge01.
- \+ **Tags zijn stabiel:** wijzigt een labadres, dan blijft de policy kloppen.
- − Drie nodes beheren in plaats van één: drie installaties, drie auth keys, drie keer
  offboarden (zie offboarding in `tailscale-policy.md`).
- − Tailscale moet op elke VM draaien, en de host-firewall moet op elke VM udp/41641 toelaten
  voor directe paden.
- − Clients moeten de Tailscale-IP's kennen; dat lossen we op met Split DNS
  (`pixelpeak.test` → CoreDNS op 100.66.30.11).

## Verificatie
- Geen routes geadverteerd: admin-console → Machines → geen "Subnets" bij edge01, media01 of game01.
- Op elke VM: `tailscale status --self` toont geen advertised routes.
- Policy-`tests`: playtester `deny tag:media:22`, `tag:media:8096`; media-user `deny tag:game:25565`.
- Test-ID's: `VPN-02`, `VPN-03`, `VPN-04`, `MC-02`, `DNS-01`.

## Bronnen
- Opdrachttekst §6.4 (Tailscale-routing en Minecraft-policy)
- docs/access/tailscale-policy.md (policy, padmetingen, zichtbaarheidstabel)
- Tailscale-documentatie: subnet routers, tags, ACL-policy
