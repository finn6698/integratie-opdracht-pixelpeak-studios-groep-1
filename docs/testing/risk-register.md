# Risicoregister

Laatst bijgewerkt: 2026-11-11

Schaal voor kans en impact: **L** = laag, **M** = gemiddeld, **H** = hoog.

| ID | Risico | Kans | Impact | Maatregel | Test-ID | Resterend risico | Eigenaar | Status |
|---|---|---|---|---|---|---|---|---|
| R1 | RAM-tekort op `media01` door Authentik (server, worker, PostgreSQL) plus Jellyfin | M | H | Containerlimieten (Authentik server 1 GB, worker 768 MB, PostgreSQL 512 MB, Jellyfin 1,5 GB), meten met `docker stats`, geen ballooning of overcommit | PVE-01 | Laag: bij extra diensten moet het budget opnieuw worden gecontroleerd | `<naam>` | Open |
| R2 | Secret per ongeluk in Git (wachtwoord, Tailscale-key, client secret, uitnodigingslink) | M | H | `.gitignore` vanaf de eerste commit, `.env.example`, secrets-scan voor elke commit | repo-scan week 11 | Laag: een gecommit secret blijft in de history tot het is ingetrokken | `<naam>` | Open |
| R3 | Docker omzeilt de host-firewall (ufw), waardoor backendpoorten open staan | H | H | Poorten binden op één IP plus `DOCKER-USER`-regels | PRX-02, PRX-03 | Laag: nieuwe containerpoorten moeten telkens in de regelset worden opgenomen | `<naam>` | Open |
| R4 | IdP-uitval (Authentik of PostgreSQL) blokkeert nieuwe logins | M | H | Beschermde routes sluiten veilig (fail closed), lokale break-glassaccounts, back-up van de database | FAIL-01 | Hoog: één Authentik en één PostgreSQL, geen hoge beschikbaarheid | `<naam>` | Open |
| R5 | Tailscale-gebruikerslimiet van het gratis plan, of maar één beheerder | M | M | Overleg met de docent over testidentiteiten, reservebeheerder aanduiden | VPN-01 | Laag | `<naam>` | Open |
