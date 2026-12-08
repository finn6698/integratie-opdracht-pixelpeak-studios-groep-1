# Netwerkplan Proxmox

Zie ook: [IP-plan](../docs/network/ip-plan.md) (adressen, hostnames, poorten) en [ADR-0002](../docs/architecture/decisions/0002-logische-zones.md) (waarom geen VLAN's).

## Topologie

```text
labnetwerk 10.20.0.0/16 (gateway + DNS 10.20.0.1)
        |
  vmbr0 (Proxmox-bridge, buitenste machine 10.20.27.2)
        |
        +-- VM 101 edge01   ens18  10.20.27.101/16
        +-- VM 102 media01  ens18  10.20.27.102/16
        +-- VM 103 game01   ens18  10.20.27.103/16

Tailscale (overlay, 100.64.0.0/10) bovenop ens18:
  edge01 100.66.30.11 (tag:edge) · media01 100.103.158.2 (tag:media) · game01 100.111.224.124 (tag:game)
```

| Gegeven | Waarde |
| --- | --- |
| Bridge | `vmbr0`, één netwerkkaart per VM (`virtio`, interface `ens18`) |
| VLAN's | geen (labnetwerk is plat; scheiding gebeurt logisch, ADR-0002) |
| Adressering | statisch, /16, uit ons blok 10.20.27.100–109 |
| Gateway / DNS | 10.20.0.1 (lab) |
| Interne namen | `*.pixelpeak.test` via CoreDNS op edge01; Split DNS in Tailscale |
| Overlay | Tailscale per VM, geen subnetrouter en geen exit node (ADR-0004) |

## Statische configuratie per VM (`/etc/network/interfaces`)

```text
auto ens18
iface ens18 inet static
    address 10.20.27.10X/16      # 101 edge01 · 102 media01 · 103 game01
    gateway 10.20.0.1
```

DNS van de VM zelf: `nameserver 10.20.0.1` in `/etc/resolv.conf`.

## Bekend probleem bij de installatie

Na de Debian-installatie stond er nog een DHCP-blok in `/etc/network/interfaces`:
```text
allow-hotplug ens18
iface ens18 inet dhcp
```
Daardoor kreeg een VM **twee** adressen (het statische en een DHCP-lease). Oplossing: het DHCP-blok verwijderen, `dhcpcd` stoppen, het DHCP-adres verwijderen met `ip addr del` en herstarten. Controle: `ip -4 addr show ens18` toont nog één adres, en `ss -tulpn` toont geen `dhcpcd` meer (zie listeners week 4 in [vm-inventory.md](vm-inventory.md)).

## Conflictcontrole

Vóór elk adres: `ping` vanaf Proxmox en `ip neigh` (MAC vergelijken). 10.20.27.3 bleek bezet door een ander toestel en werd niet gebruikt; daarna kregen we het blok .100–.109 van de docent (zie [IP-plan](../docs/network/ip-plan.md)).
