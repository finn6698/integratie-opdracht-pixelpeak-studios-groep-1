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


## Tailscale installeren op edge01, media01 en game01

### Installatiemethode
Gekozen methode: **installatiescript van Tailscale** (`curl -fsSL https://tailscale.com/install.sh | sh`).
<!-- Heb je de apt-repo gebruikt? Pas deze regel aan en noteer de repo-stappen. -->

Reden:
- Eén commando, dezelfde stappen op alle drie de VM's.
- Het script detecteert Debian en voegt zelf de officiële Tailscale-repository toe, dus latere updates verlopen via `apt`.
- Geen losse handmatige configuratie nodig in een labomgeving.

### Authenticatie
- Per VM een **eigen auth key**, aangemaakt in de admin-console (Settings → Keys).
- Instellingen van elke key: **one-off** (niet herbruikbaar), **verloopt na 1 dag**, **niet ephemeral**, met de **tag** van de VM.
- De key is **direct gebruikt** bij `tailscale up` en daarna `unset` uit de shell.
- De key is ingevoerd met `read -rs`, zodat hij niet in de shell-history of op het scherm terechtkwam.
- De key zelf staat **nergens** in de repo, in screenshots of in dit dossier.
- Getagde nodes hebben geen node-key-expiry.

### Per VM

| VM | Hostname | Tag |
|----|----------|-----|
| edge01 | `edge01` | `tag:edge` |
| media01 | `media01` | `tag:media` |
| game01 | `game01` | `tag:game` |

```bash
curl -fsSL https://tailscale.com/install.sh | sh
read -rs TSKEY        # plak de key, Enter (er verschijnt niets)
sudo tailscale up --auth-key="$TSKEY" --hostname=<hostname> --advertise-tags=<tag>
unset TSKEY
```

Er is **geen** `--advertise-routes` en **geen** `--advertise-exit-node` gebruikt: elke VM is een eigen node.

### Controle
- `tailscale status` toont de node.
- In de admin-console staat elke machine met de juiste tag.
- `tailscale ip -4` geeft het Tailscale-IP (genoteerd in `docs/network/ip-plan.md`).

## media01 – Testmedia voor Jellyfin

| Gegeven | Waarde |
| --- | --- |
| Bestand | `/srv/media/films/brementown-musicians.mp4` |
| Titel | *The Brementown Musicians* (Ub Iwerks, ComiColor, 1935) |
| Bron | Internet Archive, collectie `pdcartooncollection` |
| URL | https://archive.org/download/pdcartooncollection/Brementown%20Musicians%20UB%20Iwerks%20ComiColor.mp4 |
| Licentie | publiek domein (door de docent voorgesteld als testbestand) |
| Grootte | `<uit ls -lh>` (max. 1 GB toegestaan) |
| SHA-256 | `<uit sha256sum>` |
| Gedownload op | 2026-11-19, door Finn |
| In Git | **nee**: mediabestanden staan alleen op media01 (`*.mp4` in `.gitignore`) |
|
