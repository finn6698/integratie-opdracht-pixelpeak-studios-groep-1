# VM-inventaris

## Proxmox
- Storage: local-lvm  <!-- aanpassen aan wat je in de GUI ziet -->
- ISO: debian-13.7.0-amd64-netinst (trixie)
- Proxmox-host: 10.20.27.2 (door docent ingesteld)
- Groepsblok: 10.20.27.100–109

| VMID | Naam | IP | vCPU | RAM | Disk | MAC |
| --- | --- | --- | --- | --- | --- | --- |
| 101 | edge01 | 10.20.27.101/16 | 1 | 1536 MB | 10 GB | bc:24:11:35:84:c5 |
| 102 | media01 | 10.20.27.102/16 | 2 | 5632 MB | 28 GB | … |
| 103 | game01 | 10.20.27.103/16 | 2 | 3584 MB | 12 GB | … |

## IP-conflictcontrole
- 2026-11-11: 10.20.27.3 antwoordde met MAC bc:24:11:44:31:15 (niet van ons) → niet gebruikt.
- Na toewijzing van het blok: .101–.103 gepingd vanaf Proxmox + `ip neigh` → vrij.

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
