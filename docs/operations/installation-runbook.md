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

### SSO met Authentik (week 9)
**Authentik (als IT-admin):** Applications → Create with provider
| Veld | Waarde |
| --- | --- |
| Application / slug | `Jellyfin` / `jellyfin` |
| Provider | OAuth2/OpenID, Confidential, flow `default-provider-authorization-implicit-consent` |
| Redirect URI (strict) | `http://jellyfin.pixelpeak.test/sso/OID/redirect/authentik` |
| Scopes | `openid`, `profile`, `email` |
| Binding | groep `pp-media-users` |
| Client secret | alleen in de wachtwoordmanager |

**Controle vanuit de container (media01):**
```bash
sudo docker exec jellyfin getent hosts auth.pixelpeak.test     # 10.20.27.101 (extra_hosts)
sudo docker exec jellyfin curl -s http://auth.pixelpeak.test/application/o/jellyfin/.well-known/openid-configuration | head -c 200
# → JSON met "issuer": "http://auth.pixelpeak.test/application/o/jellyfin/"  (HTML = 404 → slug fout)
```

**Plugin (Jellyfin als `pp-breakglass`):** SSO-Auth **5.0.0.0** van de K0lin-fork (ADR-0007).
1. Dashboard → Plugins → Manage Repositories → `https://raw.githubusercontent.com/k0lin/jellyfin-plugin-sso/manifest-release/manifest.json`
2. SSO-Auth installeren → `sudo docker compose restart jellyfin` → `sudo docker logs jellyfin 2>&1 | grep -i "Loaded plugin: SSO-Auth"`
3. Repository daarna weer verwijderen (vaste versie, geen automatische updates).
4. Provider: naam `authentik`, OID endpoint `http://auth.pixelpeak.test/application/o/jellyfin/`, client ID/secret, Enabled, Enable Authorization by Plugin, alle mappen (of `Films`), Roles `pp-media-users`, Admin Roles leeg, Role Claim `groups`, Scheme Override `http`.
5. Dashboard → General → Branding → Login disclaimer:
   ```html
   <form action="/sso/OID/start/authentik">
     <button class="raised block emby-button button-submit">Log in met PixelPeak SSO</button>
   </form>
   ```
Break-glass: `pp-breakglass` logt in via het gewone formulier (niet de SSO-knop) en werkt ook als Authentik uitvalt (JEL-05).

## media01 – Authentik

### Versie en containers
| Gegeven | Waarde |
| --- | --- |
| Image server/worker | `ghcr.io/goauthentik/server:2026.8.5` |
| Database | `postgres:16-alpine` (container `authentik-db`) |
| Redis | niet meer nodig sinds Authentik 2025.10 |
| Compose-services | `postgresql`, `server`, `worker` in `media01/compose.yml` |
| Poort | `10.20.27.102:9000` (server) – alleen bereikbaar vanaf edge01 |
| Netwerken | `authentik` (server, worker); `authentik-db` (`internal: true`: postgresql, server, worker) |
| Limieten | server 1536m, worker 768m, postgresql 512m |
| Publieke URL | `http://auth.pixelpeak.test` (Traefik-router `authentik`) |
| Afwijkingen van de officiële compose | zie ADR-0006 |

### Secrets
In `media01/.env` (chmod 600, niet in Git):
```bash
echo "PG_PASS=$(openssl rand -base64 36 | tr -d '\n')" >> .env
echo "AUTHENTIK_SECRET_KEY=$(openssl rand -base64 60 | tr -d '\n')" >> .env
chmod 600 .env
```

### Installatie
```bash
cd ~/pixelpeak && git pull && cd media01
sudo docker compose config > /dev/null && echo OK
sudo docker compose up -d
sudo docker compose ps                    # server en worker na ±1 min healthy
sudo docker compose logs -f server        # wacht op /health/live/ status 200
```
De eerste start duurt enkele minuten (databasemigraties).

### Initiële setup
- Start via `http://auth.pixelpeak.test/` (niet rechtstreeks via `/if/flow/initial-setup/`: dat geeft "Request has been denied" in 2026.8).
- Break-glassaccount: `akadmin`, e-mail `akadmin@pixelpeak.test`, wachtwoord in de teamwachtwoordmanager. Niet voor dagelijks gebruik.
- Herstel als het wachtwoord kwijt is (op media01):
  ```bash
  sudo docker compose exec worker ak create_recovery_key 10 akadmin
  ```
  De herstel-URL is 10 minuten geldig en wordt als secret behandeld.

### Embedded outpost
Applications → Outposts → authentik Embedded Outpost → Advanced settings:
```yaml
authentik_host: http://auth.pixelpeak.test/
```

### Groepen
| Groep | Bijzonderheid |
| --- | --- |
| `pp-pending-players` | nieuwe kandidaten via enrollment, geen rechten |
| `pp-playtesters` | goedgekeurde playtesters |
| `pp-map-viewers` | toegang wereldkaart |
| `pp-media-users` | toegang Jellyfin |
| `pp-it-admins` | Is superuser (IT beheert uitnodigingen en groepen) |

### Gebruikers
| Username | Type | Groep | Doel |
| --- | --- | --- | --- |
| `finn` | Internal | `pp-it-admins` | dagelijks beheer |
| `delmar` | Internal | `pp-it-admins` | dagelijks beheer |
| `t-admin` | Internal | `pp-it-admins` | test IAM-01 (TOTP) |
| `t-media` | Internal | `pp-media-users` | test JEL-01, VPN-01 |
| `t-map` | Internal | `pp-map-viewers` | test MAP-01 |
| `t-player` | External | `pp-playtesters` | test JEL-02, VPN-04, MAP-02 |
| `t-pending` | External | `pp-pending-players` | test IAM-05 |

E-mailadressen: `<username>@pixelpeak.test` (fictief; geen mailserver). Wachtwoorden: labowachtwoorden in de wachtwoordmanager, nergens anders gebruikt, niet in Git.

### Controle
```bash
# media01
sudo ss -tlnp | grep -E '9000|5432'          # alleen 10.20.27.102:9000
sudo docker inspect authentik-worker --format '{{json .Mounts}}'   # []
sudo docker stats --no-stream

# laptop
curl -sI http://auth.pixelpeak.test/          # 302 → /flows/-/default/authentication/
nc -vz -w3 10.20.27.102 9000                  # time-out
```

## media01 – Adminapp (week 10)

| Gegeven | Waarde |
| --- | --- |
| Wat | statische nginx-pagina die `X-authentik-username` en `X-authentik-groups` toont; geen eigen login |
| Bestanden | `media01/adminapp/default.conf`, service `adminapp` in `media01/compose.yml` |
| Image | `nginx:1.30.6-alpine`, `read_only` + tmpfs, `mem_limit: 64m`, netwerk `apps` |
| Poort | `10.20.27.102:8083` – alleen bereikbaar vanaf edge01 (nftables-chain `backends`) |
| Publieke URL | `http://admin.pixelpeak.test` (forward auth + `pp-it-admins` + TOTP, week 10 stap 3–8) |

```bash
cd ~/pixelpeak && git pull && cd media01
sudo docker compose config > /dev/null && sudo docker compose up -d adminapp
sudo ss -tlnp | grep 8083                      # 10.20.27.102:8083, niet 0.0.0.0
# vanaf edge01
curl -s http://10.20.27.102:8083               # PixelPeak adminapp
# vanaf laptop
curl -s --max-time 3 http://10.20.27.102:8083; echo "exit=$?"   # exit=28
```
**Waarschuwing:** de app gelooft elke `X-authentik-*`-header. Poort 8083 nooit openzetten voor andere bronnen; Traefik moet client-headers met die namen verwijderen (`strip-identity`, IAM-02).

## media01 – Authentik forward auth (week 10)

### Providers en apps
| App / slug | Provider | External host | Authorization flow | Token validity | Bindings |
| --- | --- | --- | --- | --- | --- |
| `pp-admin` | Proxy, Forward auth (single application) | `http://admin.pixelpeak.test` | `pp-admin-authorization` (TOTP) | `hours=1` | `pp-it-admins` |
| `pp-map` | Proxy, Forward auth (single application) | `http://map.pixelpeak.test` | `default-provider-authorization-implicit-consent` | `hours=24` | `pp-map-viewers`, `pp-it-admins` |

Beide apps zijn gekoppeld aan de **authentik Embedded Outpost** (`authentik_host` = `http://auth.pixelpeak.test/`).

### TOTP-flow `pp-admin-authorization`
- Designation: Authorization · Authentication: Require authentication · Title: "Bevestig met je authenticator-code"
- Stage `pp-admin-totp-validate` (Authenticator Validation, order 10): device classes alleen TOTP, last validation threshold `seconds=0`, not configured action **Force the user to configure an authenticator** met `default-authenticator-totp-setup`.
- TOTP-toestel registreren buiten beeld: geen QR-code, seed of code op screenshots of in Git.

### Controle vanaf edge01
```bash
curl -s -o /dev/null -w "%{http_code}\n" -H "Host: admin.pixelpeak.test" \
  http://10.20.27.102:9000/outpost.goauthentik.io/ping                         # 204
curl -sI -H "X-Forwarded-Host: admin.pixelpeak.test" -H "X-Forwarded-Proto: http" -H "X-Forwarded-Uri: /" \
  http://10.20.27.102:9000/outpost.goauthentik.io/auth/traefik | grep -iE "^HTTP"   # 302 (idem map.)
```
`404` = app niet (of nog niet) in de outpost: 30 s wachten en opnieuw testen.
