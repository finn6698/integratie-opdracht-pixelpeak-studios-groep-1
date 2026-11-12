# Testmatrix – PVE-01 (resourcecheck Proxmox)

| ID | Datum/tijd | Beschrijving | Resultaat | Bewijs |
|----|------------|--------------|-----------|--------|
| PVE-01 | 2026-11-12 11:20 CET | Eerste meting: 3 VM's aan (edge01, media01, game01), nog geen diensten geïnstalleerd | RAM 8,37 / 14,5 GiB gebruikt (58%), 6,18 GiB beschikbaar; CPU ca. 4%; root-FS 4,7G van 64G gebruikt (60G vrij); local-zfs 7,2 van 66,3 GiB gebruikt (59 GiB vrij) | docs/evidence/PVE-01.png (btop), docs/evidence/PVE-01b.png (df/pvesm) |

## Uitleg
Dit is de nulmeting. Genoeg RAM en schijfruimte vrij om Traefik, Authentik, Jellyfin en Minecraft te draaien. Na de installaties (week 8–11) herhaal ik de meting als PVE-02 en vergelijk ik.

## Ruwe uitvoer
```
Thu Nov 12 11:20:57 AM CET 2026

Filesystem        Size  Used Avail Use% Mounted on
rpool/ROOT/pve-1   64G  4.7G   60G   8% /

Name             Type     Status     Total (KiB)      Used (KiB) Available (KiB)        %
local             dir     active        62652544          774784        61877760    1.24%
local-zfs     zfspool     active        69469464         7591624        61877840   10.93%
```
