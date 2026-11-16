## Afspraak poortbinding
- Backendpoorten worden altijd gebonden aan het labadres van de VM, nooit aan 0.0.0.0.
- media01: "10.20.27.102:<poort>:<poort>" (8096, 9000, 8082, 8083)
- game01: "10.20.27.103:8081:80" (kaart); Minecraft 25565 is de enige uitzondering (lab + Tailscale)
- PostgreSQL krijgt géén ports:-regel.
- Reden: laag 1 = binding, laag 2 = nftables. Faalt één laag, dan houdt de andere nog stand.
