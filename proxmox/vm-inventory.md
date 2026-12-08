# VM-inventaris
 
_Laatst bijgewerkt: 2026-12-08 (week 10, na adminapp)_
 
## Proxmox
- Storage: local-lvm  <!-- aanpassen aan wat je in de GUI ziet -->
- ISO: debian-13.7.0-amd64-netinst (trixie)
- Proxmox-host: 10.20.27.2 (door docent ingesteld)
- Groepsblok: 10.20.27.100–109
- Lab-gateway: 10.20.0.1 · netmasker /16 · bridge `vmbr0` · geen VLAN's (logische zones, zie ADR-0002)
 
| VMID | Naam | Rol | Lab-IP | Tailscale-IP | Tag | vCPU | RAM | Disk | MAC |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 101 | edge01 | DNS + reverse proxy | 10.20.27.101/16 | 100.66.30.11 | `tag:edge` | 1 | 1536 MB | 10 GB | bc:24:11:35:84:c5 |
| 102 | media01 | Jellyfin, Authentik, join-pagina, adminapp | 10.20.27.102/16 | 100.103.158.2 | `tag:media` | 2 | 5632 MB | 28 GB | … |
| 103 | game01 | Minecraft + wereldkaart | 10.20.27.103/16 | 100.111.224.124 | `tag:game` | 2 | 3584 MB | 12 GB | … |
 
Tailscale: elke VM is een eigen node met tag, `Expiry disabled`, geen subnetroutes en geen exit node (ADR-0004).
 
## IP-conflictcontrole
- 2026-11-11: 10.20.27.3 antwoordde met MAC bc:24:11:44:31:15 (niet van ons) → niet gebruikt.
- Na toewijzing van het blok: .101–.103 gepingd vanaf Proxmox + `ip neigh` → vrij.
 
## Containers per VM
 
### edge01 (`edge01/compose.yml`)
| Container | Image | Netwerk | Luistert op | Limiet |
| --- | --- | --- | --- | --- |
| coredns | `coredns/coredns:1.14.7` | host | `10.20.27.101:53` (tcp/udp) → `lab.hosts`; `100.66.30.11:53` (tcp/udp) → `tailnet.hosts` | 64 MB |
| traefik | `traefik:v3.7.15` | host | `10.20.27.101:80` (entrypoint `lab`), `100.66.30.11:80` (`tailnet`), `127.0.0.1:8080` (`internal`: dashboard + ping, alleen via SSH-tunnel) | 256 MB |
 
### media01 (`media01/compose.yml`)
| Container | Image | Netwerk(en) | Gepubliceerd | Limiet |
| --- | --- | --- | --- | --- |
| jellyfin | `jellyfin/jellyfin:10.11.11` | `apps` | `10.20.27.102:8096` | 1536 MB, 1 CPU |
| join | `nginx:1.30.6-alpine` | `apps` | `10.20.27.102:8082` | 64 MB, read-only |
| adminapp | `nginx:1.30.6-alpine` | `apps` | `10.20.27.102:8083` | 64 MB, read-only |
| server (Authentik) | `ghcr.io/goauthentik/server:2026.8.5` | `authentik`, `authentik-db` | `10.20.27.102:9000` | 1536 MB |
| worker (Authentik) | `ghcr.io/goauthentik/server:2026.8.5` | `authentik`, `authentik-db` | – | 768 MB |
| authentik-db | `postgres:16-alpine` | `authentik-db` (`internal: true`) | – (geen hostpoort) | 512 MB |
 
Som van de geheugenlimieten op media01: 4480 MB van 5632 MB → ±1,1 GB over voor host, Docker en Tailscale.
Geen container krijgt `docker.sock` (ADR-0006).
 
### game01 (`game01/compose.yml`)
| Container | Image | Netwerk | Gepubliceerd | Limiet |
| --- | --- | --- | --- | --- |
| mc (service `minecraft`) | `itzg/minecraft-server:2026.10.1-java21` (MC 1.21.11, vanilla) | **host** | luistert rechtstreeks op de host, TCP 25565 (geen Docker-DNAT → via de `input`-chain van nftables) | 2560 MB, 1,5 CPU (Java-heap 2G) |
| map (service `map`) | `nginx:1.28-alpine` (nginx/1.28.3) | bridge | `10.20.27.103:8081` → 80 | 256 MB |
| renderer (profiel `render`) | nog te kiezen (na goedkeuring docent) | – | – (eenmalige job, wereld read-only) | 1 GB, 1 CPU |
 
RCON staat uit (`ENABLE_RCON: "false"`; MC-02 rij 2: `Connection refused` op 25575). Max. 5 spelers, `ONLINE_MODE` aan. Whitelist aan (`ENABLE_WHITELIST`, `ENFORCE_WHITELIST`); `MC_OPS` leeg (geen operators, zie IAM-06 bevinding B).
 
## Listeners week 2 – vóór installatie (`sudo ss -tulpn`)
 
### edge01
```
tcp LISTEN 0.0.0.0:22  sshd
tcp LISTEN [::]:22     sshd
```
 
### media01
```
tcp LISTEN 0.0.0.0:22  sshd
tcp LISTEN [::]:22     sshd
```
 
### game01
```
tcp LISTEN 0.0.0.0:22  sshd
tcp LISTEN [::]:22     sshd
udp 68  dhcpcd   # DHCP-client, clientsocket, geen dienst
udp 546 dhcpcd   # DHCPv6-client, clientsocket, geen dienst
```
 
Conclusie: enkel SSH (22) luistert als dienst op alle VM's. De DHCP-sockets op game01 zijn clients.
 
## Listeners week 4 – na Docker + nftables
 
| VM | Week 2 | Week 4 | Verschil / verklaring |
| --- | --- | --- | --- |
| edge01 | 22/tcp sshd | 22/tcp sshd (IPv4 + IPv6) | geen; Docker luistert alleen op een Unix-socket |
| media01 | 22/tcp sshd | 22/tcp sshd (IPv4 + IPv6) | geen; Docker luistert alleen op een Unix-socket |
| game01 | 22/tcp sshd, 68+546/udp dhcpcd | 22/tcp sshd (IPv4 + IPv6) | dhcpcd weg na overschakelen naar statisch IP |
 
Conclusie: na de Docker-installatie zijn er geen nieuwe listeners bijgekomen. Op elke VM luistert alleen SSH;
wie SSH mag bereiken, wordt beperkt door nftables (`ADMIN_IPS`, `tailscale0`) en `AllowGroups sshadmins`.
 
## Listeners week 10 – met alle diensten
 
| VM | Poort | Proto | Gebonden op | Proces | Wie mag erbij (nftables `inet pp_fw` / Tailscale-ACL) |
| --- | --- | --- | --- | --- | --- |
| alle | 22 | tcp | 0.0.0.0 / [::] | sshd | `ADMIN_IPS` + `tailscale0` (enkel `group:it-admins`), `AllowGroups sshadmins` |
| alle | 41641 | udp | 0.0.0.0 / [::] | tailscaled | Tailscale-tunnel (WireGuard) |
| edge01 | 53 | tcp/udp | 10.20.27.101, 100.66.30.11 | coredns | lab (`ens18`) en tailnet (`tailscale0`); ACL: `autogroup:member` → `tag:edge:53` |
| edge01 | 80 | tcp | 10.20.27.101, 100.66.30.11 | traefik | lab en tailnet; ACL: `autogroup:member` → `tag:edge:80` |
| edge01 | 8080 | tcp | 127.0.0.1 | traefik | alleen lokaal (SSH-tunnel) |
| media01 | 8082, 8083, 8096, 9000 | tcp | 10.20.27.102 | docker-proxy | **alleen edge01** (`10.20.27.101`): `iifname { "ens18", "tailscale0" } tcp dport { 8082, 8083, 8096, 9000 } ip saddr != 10.20.27.101 drop` (prerouting, vóór Docker-DNAT) |
| game01 | 25565 | tcp | alle adressen (host-netwerk; te bevestigen met `ss -tlnp`) | java (container `mc`) | lab: nftables `input`; tailnet: ACL `group:mc-players` → `tag:game:25565`; whitelist als tweede laag |
| game01 | 8081 | tcp | 10.20.27.103 | docker-proxy | **alleen edge01**: `iifname { "ens18", "tailscale0" } tcp dport 8081 ip saddr != $EDGE_IP drop` (prerouting) |
 
Controles:
- media01 2026-12-08: `ss -tlnp | grep 8083` → `10.20.27.102:8083` (niet `0.0.0.0`); laptop via lab en tailnet → `exit=28` (time-out); edge01 → antwoord.
- Docker-gepubliceerde poorten omzeilen de `input`-chain; daarom staat de filter in een `prerouting`-chain met prioriteit -150 (vóór Docker-DNAT).
 
## Resourcegebruik
| Datum | VM | Meting | Resultaat |
| --- | --- | --- | --- |
| 2026-11-12 | Proxmox | PVE-01 meting 1 (3 VM's, geen diensten) | RAM 8,37 / 14,5 GiB (58 %), CPU ±4 % |
| 2026-11-19 | game01 | PVE-01 meting 2 (`docker stats`) | `mc` binnen limiet 2,5 GiB |
| 2026-12-03 | media01 | PVE-01 meting 3 (`docker stats --no-stream`) | Authentik-server op 77 % van de limiet → limiet verhoogd naar 1536 MB (typfout 1436m gecorrigeerd) |
| 2026-12-08 | media01 | PVE-01 meting 4 (alle diensten, in rust) | server 470 MiB / 1,5 GiB (30,6 %); alle containers samen ±1,18 GiB |
| 2026-12-08 | Proxmox | PVE-01 meting 5 (3 VM's, alle diensten) | RAM 12 / 14 GiB gebruikt, 2,4 GiB beschikbaar, swap 0; local-zfs 20,09 %; load 1,49 |
