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

#### 2026-12-03 – Finn – Authentik installeren (week 9, stap 1–6)
- **Gedaan:** Authentik 2026.8.5 met PostgreSQL 16 op media01 via Compose (zonder Redis, zonder docker.sock in de worker, database op intern netwerk). Traefik-route `auth.pixelpeak.test`. Initiële setup, embedded outpost, vijf groepen en testgebruikers aangemaakt. ADR-0005 geschreven.
- **Misliep / geleerd:**
  1. `/if/flow/initial-setup/` gaf "Request has been denied": in 2026.8 start de setup via de hoofd-URL.
  2. `docker stats` toonde de server op 77 % van zijn limiet (786 MiB / 1 GiB) in rust → limiet verhoogd naar 1536m om OOM-herstarts te vermijden.
  3. Bij die wijziging een typfout (`1436m`); opgemerkt doordat `docker stats` 1.402GiB toonde in plaats van 1.5GiB, en met `grep mem_limit` bevestigd.
- **Volgende keer:** enrollmentflow + uitnodigingen (A, stap 7–8), daarna Jellyfin-OIDC (stap 10–13).
- **Links:** commits `<hash>` · ADR-0005 · tests PRX-01, PRX-03, PVE-01

#### 2026-12-03 – Finn – Enrollmenttests (IAM-03, IAM-04, IAM-05)
- **Gedaan:** registratie met single-use uitnodiging (`kandidaat1` → `pp-pending-players`), vier weigeringsvarianten (hergebruik, verlopen, geen token, gewijzigd token), pending account zonder beheertoegang. Testuitnodigingen achteraf verwijderd.
- **Misliep / geleerd:**
  1. De `invitation_uuid` in de Authentik-log is het uitnodigingstoken zelf; screenshots daarom redigeren, ook de adresbalk (`?itoken=`).
  2. Een gewijzigd token in een screenshot verraadt het geldige token bijna: de geldige uitnodiging meteen verwijderen.
  3. Nieuwe gebruikers via enrollment worden standaard **Internal**; voor playtesters moet de user write stage op **External**.
  4. "No Applications available" bewijst pas iets als er applicaties bestaan → IAM-05 rij 1 herhalen na Jellyfin-OIDC.
- **Volgende keer:** user write stage op External zetten (afspreken met Delmar, die de flow `pp-enrollment` bouwde op 2026-12-03 tussen 13:00 en 13:30); Jellyfin-OIDC (stap 10–13).
- **Links:** tests IAM-03, IAM-04, IAM-05

#### 2026-12-08 – Finn + Delmar – IAM-06 goedkeuring en offboarding
- **Gedaan:** volledige levenscyclus van `kandidaat1` (pending → `pp-media-users` → gedeactiveerd) in Authentik en Jellyfin; netwerktoegang van player-test ingetrokken in Tailscale; whitelist-weigering aangetoond (MC-02 rij 3). Taakverdeling: Delmar beheer (Authentik/Jellyfin) + speler, Finn kandidaat + netwerk (Tailscale/whitelist) + bewijs.
- **Misliep / geleerd:**
  1. External-gebruikers hebben geen Authentik-portaal → toegang aantonen met *Check access* i.p.v. de app-lijst.
  2. `mc-send-to-console` geeft geen output; het antwoord staat in `docker logs mc` (in UTC). Een te klein `--since`-venster gaf eerst een lege grep.
  3. Delmar kon als IT-admin niet spelen: de policy weigerde dat bewust (test met `deny tag:game:25565`). Spelen als admin = bewust in `group:mc-players` + test aanpassen.
  4. **Operators omzeilen de whitelist.** Delmar stond via `MC_OPS` in `ops.json`; daardoor was de whitelist voor hem geen laag. Fix: deop + `MC_OPS` leeg, gecontroleerd na herstart.
  5. `MC_WHITELIST` in `.env` zet spelers terug bij een herstart → offboarding moet ook `.env` aanpassen.
  6. Policy-tests in Tailscale moeten mee aangepast worden bij elke offboarding (player-test `accept` → `deny`); dat dwingt bewuste wijzigingen af.
  7. Precondities net vóór de test vastleggen: `kandidaat1` zat tussen 10:23 en 10:39 al in `pp-media-users` (te vroeg toegevoegd); de auditlog toonde precies wanneer en vanaf welk IP.
- **Volgende keer:** screenshots meteen redigeren (e-mailadressen in `tailscale switch --list` en Tailscale-logs, `state` in de statusbalk van de browser).
- **Links:** IAM-05, IAM-06, MC-02; `docs/access/enrollment-lifecycle.md`; `docs/testing/iam-06-stappenplan.md`
  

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
