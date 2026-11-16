## Logging
| Bron | Waar | Commando | Bewaard |
| --- | --- | --- | --- |
| Host (SSH, systeem) | journald | `journalctl -u ssh --since today` | persistent, /var/log/journal |
| Firewall | journald (kernel) | `journalctl -k \| grep nft` | idem |
| Containers | Docker json-file | `docker compose logs -f <dienst>` | max 3 × 10 MB per container |
| Traefik-access | edge01, volume traefik-logs | `docker compose exec traefik tail -f /var/log/traefik/access.log` | geen headers/paden met tokens |
| Authentik | Admin → Events → Logs | via GUI | in PostgreSQL |
| Tailscale | admin-console → Logs | via GUI | door Tailscale |

Afspraken:
- Geen wachtwoorden, tokens of cookies in logs of screenshots; altijd redigeren.
- Bij een fout eerst logs bekijken, dan pas wijzigen; bevindingen in process-log.md.
