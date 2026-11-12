# Trust boundaries

![Trust boundaries](trust-bounderies.png)

| ID | Grens | Enforcement point |
|----|-------|-------------------|
| a | labnetwerk → edge01 | nftables edge01 + Traefik |
| b | edge01 → backends | nftables media01/game01 |
| c | tailnet → nodes | Tailscale-ACL |
| d | Authentik-sessie → applicatie | Authentik |
| e | Docker-netwerk → PostgreSQL | Docker-netwerk authentik-db |
