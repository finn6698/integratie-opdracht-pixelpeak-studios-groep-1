# VM-inventaris

## Proxmox
- Storage: local-lvm  <!-- aanpassen aan wat je in de GUI ziet -->
- ISO: debian-13 (trixie)  <!-- aanpassen -->
- IP-conflictcheck: adressen van mijn blok gepingd vanaf Proxmox, geen antwoord = vrij

## Listeners vóór installatie (`sudo ss -tulpn`)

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

