# Risicoregister

Laatst bijgewerkt: 2026-12-08

Schaal voor kans en impact: **L** = laag, **M** = gemiddeld, **H** = hoog.

| ID | Risico | Kans | Impact | Maatregel | Test-ID | Resterend risico | Eigenaar | Status |
|---|---|---|---|---|---|---|---|---|
| R1 | RAM-tekort op `media01` door Authentik (server, worker, PostgreSQL) plus Jellyfin | M | H | Containerlimieten (Authentik server 1,5 GB na meting 2026-12-03, worker 768 MB, PostgreSQL 512 MB, Jellyfin 1,5 GB, join en adminapp elk 64 MB; samen 4,48 van 5,5 GB), meten met `docker stats`, geen ballooning of overcommit | PVE-01 | Laag: bij extra diensten moet het budget opnieuw worden gecontroleerd | Finn | Beperkt (meting 4 op 2026-12-08: alle containers ruim binnen hun limiet) |
| R2 | Secret per ongeluk in Git (wachtwoord, Tailscale-key, client secret, uitnodigingslink) | M | H | `.gitignore` vanaf de eerste commit, `.env.example`, secrets-scan voor elke commit; screenshots redigeren vóór commit | repo-scan week 11 | Laag: een gecommit secret blijft in de history tot het is ingetrokken | Finn | Open |
| R3 | Docker omzeilt de `input`-chain van nftables (DNAT), waardoor gepubliceerde backendpoorten open staan | H | H | Poorten binden op één IP plus een eigen `prerouting`-chain (prioriteit -150, vóór Docker-DNAT) die alleen edge01 doorlaat | SEC-01, PRX-02, PRX-03 | Laag: nieuwe containerpoorten moeten telkens in de regelset worden opgenomen (8083 zat er al in, PRX-03 rij 1c) | Delmar | Beperkt |
| R4 | IdP-uitval (Authentik of PostgreSQL) blokkeert nieuwe logins | M | H | Beschermde routes sluiten veilig (fail closed), lokale break-glassaccounts, back-up van de database | JEL-05, FAIL-01 (beide PASS op 2026-12-08: fail closed, join blijft werken, break-glass werkt) | Hoog: één Authentik en één PostgreSQL, geen hoge beschikbaarheid | Finn | Aanvaard |
| R5 | Tailscale-gebruikerslimiet van het gratis plan, of maar één beheerder | M | M | Overleg met de docent over testidentiteiten, reservebeheerder aanduiden | VPN-01 | Laag | Delmar | Open |
| R6 | Minecraft-operators omzeilen de whitelist, waardoor een verwijderde speler toch binnenkomt | M | H | `MC_OPS` leeg, beheer via de console (SSH) i.p.v. operatorrechten; offboarding-checklist met deop + `.env` | IAM-06 (bevinding B), MC-02 rij 3 | Laag | Delmar | Beperkt (2026-12-08) |
| R7 | Adminapp en kaart vertrouwen `X-authentik-*`-headers; een client die zo'n header meestuurt, zou zich als iemand anders kunnen voordoen | M | H | Backends alleen bereikbaar vanaf edge01 (nftables); Traefik verwijdert client-headers (`strip-identity`) vóór forward auth | IAM-02, MAP-03, PRX-03 rij 1c | Laag: `strip-identity` actief en getest (IAM-02, MAP-03 rij 3) | Finn | Beperkt (2026-12-08) |
| R8 | Een bestaande Jellyfin-sessie blijft werken na deactivatie in Authentik | M | M | Offboarding-checklist: Jellyfin-devices verwijderen en gebruiker disablen | JEL-04, IAM-06 | Laag | Finn | Beperkt |
| R9 | Verkeer tussen client, edge01 en de backends is onversleuteld HTTP (geen TLS, buiten scope) | M | M | Extern verkeer loopt door de WireGuard-tunnel van Tailscale; backends alleen bereikbaar vanaf edge01; geen tokens in URL-logs (Traefik `RequestPath: drop`) | PRX-02, PRX-03 | Middel: op het labnetwerk kan wie meeluistert HTTP-verkeer en cookies zien | Finn | Aanvaard (buiten scope) |
