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


## media01 – Jellyfin

### Versie en container
| Gegeven | Waarde |
| --- | --- |
| Image | `jellyfin/jellyfin:10.11.11` |
| Compose-service | `jellyfin` (container `jellyfin`) in `media01/compose.yml` |
| Poort | `10.20.27.102:8096` – alleen bereikbaar vanaf edge01 (nftables-chain `backends`) |
| Volumes | `jellyfin-config:/config`, `jellyfin-cache:/cache`, `/srv/media:/media:ro` |
| Limieten | `mem_limit: 1536m`, `cpus: 1.0` |
| Extra | `extra_hosts: auth.pixelpeak.test → 10.20.27.101` (nodig voor OIDC in week 9) |
| Publieke URL | `http://jellyfin.pixelpeak.test` (via Traefik, lab- en tailnet-entrypoint) |

### Installatie
```bash
cd ~/pixelpeak && git pull && cd media01
sudo docker compose config > /dev/null && echo OK
sudo docker compose up -d jellyfin
sudo docker compose ps jellyfin
sudo ss -tlnp | grep 8096          # 10.20.27.102:8096, niet 0.0.0.0
```

### Setup-wizard (eenmalig, via `http://jellyfin.pixelpeak.test`)
- Server name: `PixelPeak Media`
- Break-glassaccount: `pp-breakglass` (lokaal admin; wachtwoord in de teamwachtwoordmanager, niet in Git). Alleen gebruiken als Authentik niet beschikbaar is.
- Library: type Movies, naam `Films` → `/media/films` (read-only mount)

### Instellingen na de wizard
| Waar | Instelling | Waarom |
| --- | --- | --- |
| Dashboard → Networking → Known proxies | `10.20.27.101` | Jellyfin vertrouwt `X-Forwarded-For` alleen van Traefik en ziet zo het echte client-IP |
| Dashboard → Networking → LAN networks | `10.20.0.0/16, 100.64.0.0/10` | lab- en Tailscale-clients gelden als lokaal → geen internet-bitratelimiet, direct play |
| Dashboard → Playback → Transcoding | hardware acceleration: None | opdracht: geen hardware acceleration |
| Dashboard → Playback → Streaming | internet-bitratelimiet leeg | voorkomt onnodige transcoding |

Na wijzigingen in Networking: `sudo docker compose restart jellyfin`.

### Controle
```bash
# vanaf edge01: backend bereikbaar
curl -sI http://10.20.27.102:8096/health          # 200

# vanaf laptop: alleen via Traefik
curl -sI http://jellyfin.pixelpeak.test/          # 302 → web/ (Server: Kestrel)
nc -vz -w3 10.20.27.102 8096                      # time-out
```
In de browser: testbestand afspelen → Playback info → **Direct playing**.

### Bekend probleem
Eerste afspeeltest transcodeerde ("video's bitrate exceeds the limit"): Jellyfin zag de client als extern. Opgelost met de LAN networks hierboven (zie process-log, 2026-11-19, en JEL-01 rij 1a/1b).

### Week 9 (volgt)
SSO-plugin, OIDC-koppeling met Authentik, rol `pp-media-users`.
