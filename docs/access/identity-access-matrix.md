# Identity-accessmatrix

| Authentik-groep | join | Jellyfin | map | admin | Minecraft (apart!) |
| --- | --- | --- | --- | --- | --- |
| geen account | ja | nee | nee | nee | nee |
| `pp-pending-players` | ja | nee | nee | nee | nee |
| `pp-playtesters` | ja | nee | nee | nee | alleen via Tailscale-groep + whitelist |
| `pp-map-viewers` | ja | nee | ja | nee | nee |
| `pp-media-users` | ja | ja | nee | nee | nee |
| `pp-it-admins` | ja | optioneel | ja | ja + TOTP | nee, tenzij apart toegekend |
