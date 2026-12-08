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
   yaml: construct errors: line 12: mapping key "services" already defined at ...
   ```
   → Compose kon het bestand niet lezen, dus Traefik draaide niet.

**Oorzaak 1**
In `edge01/compose.yml` stond de sleutel `services:` twee keer (CoreDNS en Traefik in aparte blokken). YAML staat dat niet toe.

**Oplossing 1**
Beide diensten onder één `services:` gezet, gecontroleerd met `sudo docker compose config > /dev/null`, daarna `sudo docker compose up -d`.

**Daarna: 504 Gateway Timeout**
Traefik antwoordde nu wel, maar met `504`: de route `join` wees naar `10.20.27.102:8082`, waar de join-pagina nog niet draaide. Dat was het verwachte gedrag (de keten werkt tot Traefik). Na het starten van de join-container op media01 gaf dezelfde `curl` `200 OK` (zie WEB-01; bewijs `docs/evidence/prx-504-gateway-timeout.png`).

**Geleerd**
- Eerst bepalen waar in de keten het misloopt (TCP-verbinding of HTTP-antwoord) en pas dan wijzigen.
- Altijd `docker compose config` vóór `up`: een YAML-fout geeft anders geen duidelijke melding.
- Een 504 is een nuttig signaal: de proxy werkt, de backend niet.

**Laag klaar?** ☐ … ☐ …

## Week 9 – Centrale identiteit

#### 2026-12-03 – Finn – Authentik installeren (week 9, stap 1–6)
- **Gedaan:** Authentik 2026.8.5 met PostgreSQL 16 op media01 via Compose (zonder Redis, zonder docker.sock in de worker, database op intern netwerk). Traefik-route `auth.pixelpeak.test`. Initiële setup, embedded outpost, vijf groepen en testgebruikers aangemaakt. ADR-0006 geschreven.
- **Misliep / geleerd:**
  1. `/if/flow/initial-setup/` gaf "Request has been denied": in 2026.8 start de setup via de hoofd-URL.
  2. `docker stats` toonde de server op 77 % van zijn limiet (786 MiB / 1 GiB) in rust → limiet verhoogd naar 1536m om OOM-herstarts te vermijden.
  3. Bij die wijziging een typfout (`1436m`); opgemerkt doordat `docker stats` 1.402GiB toonde in plaats van 1.5GiB, en met `grep mem_limit` bevestigd.
- **Volgende keer:** enrollmentflow + uitnodigingen (A, stap 7–8), daarna Jellyfin-OIDC (stap 10–13).
- **Links:** ADR-0006 · tests PRX-01, PRX-03, PVE-01

#### 2026-12-03 – Finn – Enrollmenttests (IAM-03, IAM-04, IAM-05)
- **Gedaan:** registratie met single-use uitnodiging (`kandidaat1` → `pp-pending-players`), vier weigeringsvarianten (hergebruik, verlopen, geen token, gewijzigd token), pending account zonder beheertoegang. Testuitnodigingen achteraf verwijderd.
- **Misliep / geleerd:**
  1. De `invitation_uuid` in de Authentik-log is het uitnodigingstoken zelf; screenshots daarom redigeren, ook de adresbalk (`?itoken=`).
  2. Een gewijzigd token in een screenshot verraadt het geldige token bijna: de geldige uitnodiging meteen verwijderen.
  3. Nieuwe gebruikers via enrollment worden standaard **Internal**; voor playtesters moet de user write stage op **External**.
  4. "No Applications available" bewijst pas iets als er applicaties bestaan → IAM-05 rij 1 herhalen na Jellyfin-OIDC.
- **Volgende keer:** user write stage op External zetten (afspreken met Delmar, die de flow `pp-enrollment` bouwde op 2026-12-03 tussen 13:00 en 13:30); Jellyfin-OIDC (stap 10–13).
- **Links:** tests IAM-03, IAM-04, IAM-05

#### 2026-12-03 – Finn – Jellyfin-OIDC (week 9, stap 10–13)
- **Gedaan:** Authentik-applicatie `Jellyfin` (slug `jellyfin`) met OAuth2/OpenID-provider (Confidential, strikte redirect-URI `http://jellyfin.pixelpeak.test/sso/OID/redirect/authentik`, scopes openid/profile/email) en binding op `pp-media-users`. SSO-plugin geïnstalleerd (K0lin 5.0.0.0, ADR-0007), provider `authentik` met rol `pp-media-users`, Scheme Override `http`. Loginknop "Log in met PixelPeak SSO" via de login disclaimer. Plugin-repository daarna verwijderd (geen automatische updates).
- **Misliep / geleerd:**
  1. De oorspronkelijke plugin (9p4) is gearchiveerd; er zijn meerdere forks. Keuze vastgelegd in ADR-0007 (goedkeuring docent nog te noteren).
  2. Discovery-test vanuit de container gaf eerst de HTML-404-pagina van Authentik: tikfout in de slug (`jellyfinn`). Een 404 in HTML betekent dat de route tot Authentik werkt maar het pad niet klopt → OpenID Configuration URL kopiëren in plaats van typen.
  3. Eerste `grep` op "Loaded plugin" kwam te vroeg (container nog aan het herstarten); de logs staan in UTC.
  4. Een IT-admin zonder `pp-media-users` wordt door Authentik geweigerd voor Jellyfin: admin van het platform ≠ toegang tot elke dienst.
- **Volgende keer:** cross-test door Delmar (JEL-01..06), daarna IAM-06.
- **Links:** ADR-0007 · tests JEL-01, JEL-02, IAM-05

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

#### 2026-12-08 – Finn – stap 1: adminapp
- **Gedaan:** nginx-adminapp op media01 (`10.20.27.102:8083`, read-only, 64 MB, netwerk `apps`); config in `media01/adminapp/default.conf`. De nftables-regel voor backends bevatte 8083 al (alleen edge01).
- **Getest:** edge01 bereikt de app; laptop via lab en tailnet niet (`exit=28`, PRX-03 rij 1c); een vervalste `X-authentik-username` wordt rechtstreeks getoond (voormeting IAM-02).
- **Misliep / geleerd:**
  1. `curl -s` toont bij een time-out niets → altijd `echo "exit=$?"` toevoegen als bewijs (28 = time-out, 7 = geweigerd).
  2. Een app die identiteit uit headers leest, is alleen veilig als enkel de proxy erbij kan én de proxy die headers van clients wegfiltert (`strip-identity`).
- **Volgende keer:** stap 3–6 (proxy providers, bindings, outpost, TOTP).
- **Links:** PRX-03, IAM-02 · `docs/operations/installation-runbook.md` (adminapp)

#### 2026-12-08 – Finn – stap 3–6: proxy providers, bindings, outpost en TOTP
- **Gedaan:** proxy providers `pp-admin` en `pp-map` (forward auth, single application), bindings (`pp-admin` → `pp-it-admins`; `pp-map` → `pp-map-viewers` + `pp-it-admins`), beide aan de embedded outpost gekoppeld. Authorization flow `pp-admin-authorization` met TOTP-validatie voor de adminapp.
- **Getest:** Check access voor vijf combinaties (verwachte Yes/No); outpost vanaf edge01: ping `204`, forward-auth-endpoint `302` naar Authentik voor beide hosts.
- **Misliep / geleerd:**
  1. De eerste forward-auth-test gaf `404`; even later `302`. De embedded outpost laadt nieuwe providers met vertraging → na een wijziging eerst wachten en hertesten.
  2. De TOTP-stage draait alleen bij een nieuwe autorisatie. Met de standaard token validity (`hours=24`) zou een admin maar één keer per dag een code geven → voor `pp-admin` bewust `hours=1`; de kaart houdt `hours=24`.
  3. Check access toont bij een groepsbinding geen reden bij "No" (geen policy die iets meldt): de groep ontbreekt gewoon.
- **Volgende keer:** A · stap 7–8 (Traefik-middlewares en -routers), daarna IAM-01, IAM-02, MAP-01..03.
- **Links:** `docs/operations/installation-runbook.md` (forward auth) · configuratiecontroles in `acceptance-tests.md`

#### 2026-12-08 – Finn + Delmar – tests IAM-01, IAM-02, MAP-01..03
- **Gedaan:** adminapp en kaart getest via de echte routes (Delmar: IAM-01, IAM-02, MAP-02 `t-player`; Finn: MAP-01, MAP-02 `t-media`/`t-pending`, MAP-03).
- **Misliep / geleerd:**
  1. De kaart gaf `403 Forbidden` terwijl `index.html` op de host stond: de container zag een lege map (verouderde bind-mount). `--force-recreate map` loste het op. Les: bij een 403 eerst rechtstreeks vanaf edge01 testen (Traefik uitsluiten) en dan ín de container kijken.
  2. Eerst leek forward auth te ontbreken (geen loginscherm), maar de browser had al een Authentik-sessie van een IT-admin. Een `curl` zonder cookies (302) gaf uitsluitsel. Les: identiteitstests altijd in een nieuw incognitovenster.
  3. De kaart-placeholder was een kopie van de join-pagina → misleidend bewijs; vervangen door een duidelijke placeholder.
  4. Het Authentik-event *Application authorized* bewijst wie de kaart opende; een screenshot van de pagina zelf toont dat niet.
- **Open:** IAM-05 rij 5 (admin als `t-pending`); FAIL-01 (samen); renderer voor de echte kaart (goedkeuring docent); `mc` op game01 heeft geen compose-label (`working_dir` leeg) → nagaan of Minecraft via `docker compose` draait.
- **Links:** IAM-01, IAM-02, MAP-01..03, SEC-02 · bewijs `docs/evidence/week10/`

#### 2026-12-08 – Delmar + Finn – FAIL-01 en JEL-05 (uitval Authentik)
- **Gedaan:** Authentik-server gestopt; admin en kaart via Traefik gaven `500` zonder inhoud, de join-pagina bleef `200`. Jellyfin-SSO faalde, break-glass `pp-breakglass` werkte; na herstart lukte SSO weer.
- **Geleerd:** forward auth faalt veilig (fail closed): zonder outpost geen toegang, geen terugval naar open. Een screenshot van een Jellyfin-startpagina toont niet wie er ingelogd is; volgende keer de gebruiker (profielmenu) of het Authentik-event mee in beeld nemen.
- **Links:** FAIL-01, JEL-05 · risicoregister R4

#### 2026-12-08 – Finn – afronding week 10: open BLOCKED/DEELS-rijen
- **Gedaan:** SEC-02 rij 3 (`t-player` geweigerd op admin, 17:52); SEC-01 rij 6–7 en PRX-01 (admin en kaart als gast via lab-entrypoint en tailnet: `302` naar Authentik); VPN-01 rij 4 gekoppeld aan JEL-01 rij 2 (SSO-login via Tailscale); PVE-01 meting 5 op de Proxmox-host (18:04).
- **Geleerd:** de host gebruikt 12 van 14 GiB RAM terwijl de VM's samen 10,5 GB krijgen: Proxmox en de ZFS-cache nemen de rest. Zonder swap is 2,4 GiB beschikbaar de echte marge → geen ruimte om VM's te vergroten zonder het budget te herzien.
- **Links:** SEC-01, SEC-02, PRX-01, VPN-01, PVE-01 · risicoregister R1

**Laag klaar?** ☑ alle minimale tests van week 10 (IAM-01, IAM-02, IAM-05, MAP-01..03, FAIL-01) PASS ☑ geen BLOCKED- of DEELS-rijen meer in `acceptance-tests.md`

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
| ADR-0001 | basistooling en werkwijze (Git + review, Debian 13, Docker Compose, nftables) | 1 |
| ADR-0002 | securityzones logisch afdwingen (nftables, ACL, Authentik) in plaats van VLAN's | 3 |
| ADR-0003 | SSH-accounts en sleutelbeheer | 4 |
| ADR-0004 | geen subnetrouter: elke VM een eigen getagde Tailscale-node | 5 |
| ADR-0005 | Traefik in host-netwerkmodus met file provider | 8 |
| ADR-0006 | Authentik afgeslankt (geen Redis, geen docker.sock, interne database) | 9 |
| ADR-0007 | Jellyfin SSO-plugin: K0lin-fork 5.0.0.0 | 9 |

## Gebruikte bronnen

| Bron | Waarvoor gebruikt |
| --- | --- |
| | |

## Reflectie

- **Wat ging goed:**
- **Wat zouden we anders doen:**
- **Grootste les:**
