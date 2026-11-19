# Procesdossier – PixelPeak Studios

## Week 1 – Baseline en projectcharter

#### 2026-11-11 – Finn Van Peteghem – github repo
- **Gedaan:**
    algemene issues aangemaakt, .env.example aangemaakt, algemene repo structuur, 0001-tooling.md gemaakt, 
- **Misliep / geleerd:**
    Wat een tooling.md is en hoe het er uit ziet.
- **Volgende keer:**
  scripts/install-docker.sh schrijven; join-pagina (HTML/CSS) lokaal bouwen
- **Links:** commit … · issue #… · test …
  /

  #### 2026-11-11 – Delmar Ramcic – github repo en virtual machines
- **Gedaan:**
      overview.md gemaakt, resource-budget.md gemaakt, .gitignore aangemaakt en gemaakt, risk-register.md gemaakt en de 3 vm's aangemaakt op de proxmox vm en debian geinstalleerd op ze alle 3.
- **Misliep / geleerd:**
      Hoe ik vm's op een andere vm installeer, opstart en debian op installeers
- **Volgende keer:**
      Het netwerk plan opbouwen en de vm's een vast ip met labmasker geven en beginnen aan de securityarchitectuur
- **Links:** commit … · issue #… · test …

## Week 2 – VM- en netwerkbasis

#### JJJJ-MM-DD – naam – onderwerp
- **Gedaan:**
- **Misliep / geleerd:**
- **Volgende keer:**
- **Links:** commit … · issue #… · test …

**Laag klaar?** ☐ … ☐ …

## Week 3 – Securityarchitectuur

#### JJJJ-MM-DD – naam – onderwerp
- **Gedaan:**
- **Misliep / geleerd:**
- **Volgende keer:**
- **Links:** commit … · issue #… · test …

**Laag klaar?** ☐ … ☐ …

## Week 4 – Beheer en baselinebeveiliging

#### JJJJ-MM-DD – naam – onderwerp
- **Gedaan:**
- **Misliep / geleerd:**
- **Volgende keer:**
- **Links:** commit … · issue #… · test …

**Laag klaar?** ☐ … ☐ …

## Week 5 – VPN-baseline

#### JJJJ-MM-DD – naam – onderwerp
- **Gedaan:**
- **Misliep / geleerd:**
- **Volgende keer:**
- **Links:** commit … · issue #… · test …

**Laag klaar?** ☐ … ☐ …

## Week 6 – Directe game access

#### JJJJ-MM-DD – naam – onderwerp
- **Gedaan:**
- **Misliep / geleerd:**
- **Volgende keer:**
- **Links:** commit … · issue #… · test …

**Laag klaar?** ☐ … ☐ …

## Week 7 – VPN-securityanalyse

#### JJJJ-MM-DD – naam – onderwerp
- **Gedaan:**
- **Misliep / geleerd:**
- **Volgende keer:**
- **Links:** commit … · issue #… · test …

**Laag klaar?** ☐ … ☐ …

## Week 8 – Diensten via reverse proxy

#### JJJJ-MM-DD – naam – onderwerp
- **Gedaan:**
- **Misliep / geleerd:**
- **Volgende keer:**
- **Links:** commit … · issue #… · test …

  #### 2026-11-19 – Finn – Traefik op edge01: time-out, daarna 504

**Symptoom**
`curl -v -H "Host: join.pixelpeak.test" http://10.20.27.101/` vanaf de laptop bleef hangen bij
`Trying 10.20.27.101:80...` en gaf na 40 s `Connection timed out`.

**Verwacht**
Een HTTP-antwoord van Traefik (502 of 504, want de join-pagina draaide nog niet).

**Onderzoek (in ketenvolgorde)**
1. Hangt het vóór of na de TCP-verbinding? → vóór (`Trying...`): Traefik zelf antwoordt niet.
2. Draait Traefik op edge01? → `sudo docker compose ps traefik` gaf:
   ```
   yaml: construct errors: line 12: mapping key "services" already defined at

**Laag klaar?** ☐ … ☐ …

## Week 9 – Centrale identiteit

#### JJJJ-MM-DD – naam – onderwerp
- **Gedaan:**
- **Misliep / geleerd:**
- **Volgende keer:**
- **Links:** commit … · issue #… · test …

**Laag klaar?** ☐ … ☐ …

## Week 10 – Identity-aware toegang

#### JJJJ-MM-DD – naam – onderwerp
- **Gedaan:**
- **Misliep / geleerd:**
- **Volgende keer:**
- **Links:** commit … · issue #… · test …

**Laag klaar?** ☐ … ☐ …

## Week 11 – Finale integratie

#### JJJJ-MM-DD – naam – onderwerp
- **Gedaan:**
- **Misliep / geleerd:**
- **Volgende keer:**
- **Links:** commit … · issue #… · test …

**Laag klaar?** ☐ … ☐ …


## Belangrijkste ontwerpkeuzes

| ADR | Beslissing | Week |
| --- | --- | --- |
| ADR-0001 | | |

## Gebruikte bronnen

| Bron | Waarvoor gebruikt |
| --- | --- |
| | |

## Reflectie

- **Wat ging goed:**
- **Wat zouden we anders doen:**
- **Grootste les:**
