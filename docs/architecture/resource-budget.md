# Resourcebudget

## Grenzen van de buitenste Proxmox-machine

5 processorkernen, 15 GB RAM, 75 GB opslag.

## VM-verdeling

| VM | Rol | vCPU | RAM | Disk |
|---|---|---:|---:|---:|
| `edge01` | filtering, Tailscale, interne DNS, Traefik | 1 | 1,5 GB (1536 MB) | 10 GB |
| `media01` | Tailscale, Jellyfin, Authentik, PostgreSQL, worker, adminapp, uitnodigingspagina | 2 | 5,5 GB (5632 MB) | 28 GB |
| `game01` | Tailscale, Minecraft Java-server, beperkte wereldkaartservice | 2 | 3,5 GB (3584 MB) | 12 GB |
| **Totaal** | | **5** | **10,5 GB** | **50 GB** |

## Afspraken

- **Geen ballooning:** elke VM heeft vast RAM (`--balloon 0`).
- **Geen overcommit:** de VM's gebruiken samen 10,5 GB van de 15 GB. De rest is voor de Proxmox-host, overhead en logs, zodat de host niet swapt.
- **Snapshots:** maximaal één tijdelijke snapshot per VM, die na de test wordt verwijderd.
- **Vrije opslag:** minstens 15 GB vrij op Proxmox. Er is 50 GB toegewezen, dus ongeveer 25 GB blijft vrij. Controle met `pvesm status`.
