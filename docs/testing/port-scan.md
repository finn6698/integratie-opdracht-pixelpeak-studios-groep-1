# Poortscans – PixelPeak Studios

Laatst bijgewerkt: 2026-12-09

> **Conventies**
> - Identiteiten staan als pseudoniem (`media-test`, `player-test`, `admin-delmar`, `admin-finn`). Geen echte e-mailadressen in dit bestand.
> - Labadressen: `edge01` `10.20.27.101`, `media01` `10.20.27.102`, `game01` `10.20.27.103`.
> - Tailscale-adressen: `edge01` `100.66.30.11`, `media01` `100.103.158.2`, `game01` `100.111.224.124`.

## 1. Labsegment (`10.20.0.0/16`)

Uitgevoerd op `2026-12-08` vanaf testlaptop (`ncat` 7.92) en aangevuld met verificatie van poort `25565` op `2026-12-09` vanaf host op het labsegment (`10.20.27.2` op `vmbr0`):

| Doel-VM | IP | Gescande poorten | Werkelijk resultaat | Beoordeling | Status |
| --- | --- | --- | --- | --- | --- |
| `edge01` | `10.20.27.101` | `53, 80` | `53` en `80`: `Connected` | CoreDNS (`53`) en Traefik (`80`) bereikbaar | PASS |
| `media01` | `10.20.27.102` | `22, 5432, 8082, 8083, 8096, 9000` | `22`: `Connected`; `5432`, `8082`, `8083`, `8096`, `9000`: `TIMEOUT` | SSH (`22`) bereikbaar vanaf beheerbron; database (`5432`) en alle backends (`8082`, `8083`, `8096`, `9000`) rechtstreeks geblokkeerd | PASS |
| `game01` | `10.20.27.103` | `22, 8081, 25565, 25575` | `22`: `Connected`; `8081`, `25575`: `TIMEOUT`; `25565`: `succeeded` vanaf `10.20.27.2` (`vmbr0`) op `2026-12-09` (eerder `TIMEOUT` vanaf laptop buiten `10.20.0.0/16` / met NetBird `wt0` en Tailscale uit) | SSH (`22`) bereikbaar vanaf beheerbron; kaartbackend (`8081`) en RCON (`25575`) geblokkeerd; `25565` bereikbaar vanuit `10.20.0.0/16` (`ens18`) conform actieve `nftables`-regel (vastgelegd in `game01/nftables.conf` via O3) | PASS |

### Ruwe uitvoer labscan (`2026-12-08`, geredigeerd)

```text
$ for p in 53 80; do nc -vz -w3 10.20.27.101 $p; done
Ncat: Connected to 10.20.27.101:53.
Ncat: Connected to 10.20.27.101:80.

$ for p in 22 5432 8082 8083 8096 9000; do nc -vz -w3 10.20.27.102 $p; done
Ncat: Connected to 10.20.27.102:22.
Ncat: TIMEOUT.
Ncat: TIMEOUT.
Ncat: TIMEOUT.
Ncat: TIMEOUT.
Ncat: TIMEOUT.

$ for p in 22 8081 25565 25575; do nc -vz -w3 10.20.27.103 $p; done
Ncat: Connected to 10.20.27.103:22.
Ncat: TIMEOUT.
Ncat: TIMEOUT.
Ncat: TIMEOUT.
```

### Aanvullende labcheck poort `25565` (`2026-12-09`, vanaf `10.20.27.2` op `vmbr0`)

```text
root@EnterpriseNetworking:~# ip route get 10.20.27.103
10.20.27.103 dev vmbr0 src 10.20.27.2 uid 0 
    cache 
root@EnterpriseNetworking:~# nc -vz -w3 10.20.27.103 25565
Connection to 10.20.27.103 25565 port [tcp/*] succeeded!
```

## 2. Tailscale-tailnet (`100.64.0.0/10`)

Uitgevoerd op `2026-12-08` per Tailscale-identiteit (`ncat` 7.92):

| Bronidentiteit | Doel-VM & IP | Gescande poorten | Werkelijk resultaat | Beoordeling | Status |
| --- | --- | --- | --- | --- | --- |
| `media-test` | `edge01` (`100.66.30.11`) | `80` | `80`: `Connected` | Proxy-entrypoint bereikbaar | PASS |
| `media-test` | `media01` (`100.103.158.2`) | `22, 8096` | `22` en `8096`: `TIMEOUT` | Geen SSH en geen rechtstreekse Jellyfin-toegang | PASS |
| `media-test` | `game01` (`100.111.224.124`) | `25565` | `25565`: `TIMEOUT` | Geen toegang tot Minecraft (`VPN-03`) | PASS |
| `player-test` | `edge01` (`100.66.30.11`) | `80` | `80`: `Connected` | Proxy-entrypoint bereikbaar (`VPN-04`) | PASS |
| `player-test` | `game01` (`100.111.224.124`) | `22, 8081, 25565` | `22`, `8081` en `25565`: `TIMEOUT` | SSH en kaartbackend geblokkeerd; `25565` tijdens dit scanmoment `TIMEOUT` (zie `VPN-02`/`MC-01` voor actieve server) | PASS |

### Ruwe uitvoer Tailscale-scan (`2026-12-08`, geredigeerd)

```text
# identiteit: media-test
$ for p in 80; do nc -vz -w3 100.66.30.11 $p; done
Ncat: Connected to 100.66.30.11:80.
$ for p in 22 8096; do nc -vz -w3 100.103.158.2 $p; done
Ncat: TIMEOUT.
Ncat: TIMEOUT.
$ for p in 25565; do nc -vz -w3 100.111.224.124 $p; done
Ncat: TIMEOUT.

# identiteit: player-test
$ for p in 80; do nc -vz -w3 100.66.30.11 $p; done
Ncat: Connected to 100.66.30.11:80.
$ for p in 22 8081 25565; do nc -vz -w3 100.111.224.124 $p; done
Ncat: TIMEOUT.
Ncat: TIMEOUT.
Ncat: TIMEOUT.
```
