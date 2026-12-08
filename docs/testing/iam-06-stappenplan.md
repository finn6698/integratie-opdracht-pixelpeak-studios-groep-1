# IAM-06 – Goedkeuring en offboarding: stappenplan per persoon

**Doel:** aantonen dat een IT-admin een pending kandidaat kan goedkeuren en daarna volledig kan offboarden in Authentik, Jellyfin, Tailscale en de Minecraft-whitelist.

**Rollen:** wie goedkeurt of offboardt, test niet zelf als gebruiker.
- **Delmar (A):** IT-admin in Authentik en Jellyfin, Minecraft-speler
- **Finn (B):** kandidaat (`kandidaat1`), netwerkbeheer (Tailscale, whitelist), bundelt het bewijs

**Duur:** ±45 min samen (elk ±20 min werk).

**Regels voor bewijs**
- Noteer bij elke stap het tijdstip (UU:MM).
- Op screenshots `code=` en `state=` in de adresbalk wegwerken. Geen wachtwoorden, geen QR-codes.
- Wachtwoorden (o.a. `pp-breakglass`) alleen uit de wachtwoordmanager, nooit via chat.
- Delmar stuurt zijn screenshots naar Finn; Finn bundelt alles.

**Wachtpunten** (🔁 in de lijsten)
| # | Wie wacht | Op wat |
| --- | --- | --- |
| W1 | Finn | Delmar klaar met fase 0 |
| W2 | Finn | Delmar klaar met D2.1 (goedkeuring) |
| W3 | Delmar | Finn klaar met F2.3 (whitelist add) |
| W4 | beiden | beiden klaar met fase 3 |

---

## Stappenplan Delmar (A)

### Fase 0 – Voorbereiding
- [ ] **D0.1** · Authentik admin → Flows and Stages → Stages → user write stage van `pp-enrollment` → User type **External** → Update
  - Verwacht: opgeslagen · Bewijs: screenshot van de stage-instelling
- [ ] **D0.2** · Authentik admin → Directory → Users → `kandidaat1` → Edit → type **External** → Update
  - Controleer bij Groups: enkel `pp-pending-players`
  - Verwacht: External, 1 groep · Bewijs: screenshot
- [ ] Laat Finn weten: "fase 0 klaar" (→ W1)

### Fase 1 – Vóór goedkeuring
- [ ] **D1.1** · Authentik admin → Applications → Jellyfin → **Check access** → user `kandidaat1` → Check
  - Verwacht: ❌ (niet geslaagd, `kandidaat1` zit niet in `pp-media-users`) · Bewijs: screenshot · Tijdstip!
  - Waarom: External-gebruikers hebben geen app-lijst (zie F1.1), dus dit is het bewijs voor IAM-05 rij 1.

### Fase 2 – Goedkeuring
- [ ] **D2.1** · Authentik admin → `kandidaat1` → Groups: `pp-pending-players` **eraf**, `pp-media-users` **erbij**
  - Verwacht: enkel `pp-media-users` · Bewijs: screenshot van de groepen · Tijdstip!
- [ ] **D2.1b** · Applications → Jellyfin → **Check access** → `kandidaat1`
  - Verwacht: ✅ (passing) · Bewijs: screenshot
- [ ] Laat Finn weten: "goedgekeurd" (→ W2)
- [ ] 🔁 **W3** – wacht tot Finn "whitelist add gedaan" meldt
- [ ] **D2.2** · Minecraft (via Tailscale) → joinen op de server
  - Verwacht: joint ✅ · Bewijs: screenshot in-game
- [ ] **D2.3** · Authentik admin → Events → Logs → filter op `kandidaat1`
  - Verwacht: Model updated (groepswijziging), authorize_application (na Finns login) · Bewijs: screenshot

### Fase 3 – Offboarding (in deze volgorde)
- [ ] **D3.1** · Authentik → `kandidaat1` → **Deactivate**
  - Verwacht: status Inactive · Bewijs: screenshot · Tijdstip!
- [ ] **D3.2** · `kandidaat1` → Groups → `pp-media-users` eraf
- [ ] **D3.3** · `kandidaat1` → Sessions → alles **Delete**
- [ ] **D3.4** · Jellyfin als `pp-breakglass` (gewoon venster, niet de SSO-knop) → Dashboard → Devices → toestellen van `kandidaat1` verwijderen
  - Bewijs: screenshot vóór/na
- [ ] **D3.5** · Jellyfin → Dashboard → Users → `kandidaat1` → "Disable this user" → Save
  - Bewijs: screenshot
- [ ] Laat Finn weten: "fase 3 klaar" (→ W4)

### Fase 4 – Controles
- [ ] 🔁 **W4** – wacht tot Finn ook fase 3 af heeft
- [ ] **D4.1** · Minecraft → opnieuw joinen
  - Verwacht: "You are not whitelisted on this server!" · Bewijs: screenshot
- [ ] **D4.2** · Authentik admin → Events → Logs → filter op `kandidaat1`
  - Verwacht: Model updated (`is_active: false`), Session deleted · Bewijs: screenshot

### Fase 5 – Terugzetten
- [ ] **D5.1** · Vraag Finn om DelmarRamcic terug op de whitelist te zetten (of doe het zelf via SSH naar game01):
  ```bash
  sudo docker exec --user 1000 mc mc-send-to-console whitelist add DelmarRamcic
  ```
- [ ] `kandidaat1` blijft **gedeactiveerd** (bewijs van de offboarding).

### Documentatie
- [ ] Alle screenshots + tijdstippen naar Finn
- [ ] Process-log-entry voor jouw deel (Authentik/Jellyfin): wat gedaan, wat misliep, wat geleerd
- [ ] Bevinding "enrollment maakt Internal-accounts" → status **opgelost op 2026-12-08** (stap D0.1)

---

## Stappenplan Finn (B)

### Fase 0 – Voorbereiding
- [ ] **F0.1** · Laptop:
  ```bash
  tailscale switch --list
  ```
  - Verwacht: het player-test-account staat in de lijst · Bewijs: output (e-mailadressen pseudonimiseren)
- [ ] **F0.2** · game01:
  ```bash
  sudo docker exec --user 1000 mc mc-send-to-console whitelist list
  ```
  - Het antwoord verschijnt in de log: `sudo docker logs mc --since 1m | grep -i whitelist`
  - Verwacht: DelmarRamcic staat er **niet** op (verwijderd op 2026-12-03) · Bewijs: output van de log
- [ ] 🔁 **W1** – wacht tot Delmar "fase 0 klaar" meldt

### Fase 1 – Vóór goedkeuring (`kandidaat1` = pending; telt ook als IAM-05 rij 1 en 4)
- [ ] **F1.1** · Incognito → `http://auth.pixelpeak.test` → inloggen als `kandidaat1`
  - Verwacht: "Permission denied – Interface can only be accessed by internal users." · Bewijs: screenshot · Tijdstip!
  - Betekenis: `kandidaat1` is nu **External** (D0.2) en krijgt geen gebruikersportaal. Welke apps hij mag, bewijst Delmar met Check access (D1.1).
- [ ] **F1.2** · Zelfde venster → `http://jellyfin.pixelpeak.test` → "Log in met PixelPeak SSO"
  - Verwacht: Authentik "Permission denied" · Bewijs: screenshot (`state=` weg)
- [ ] Incognitovenster sluiten.
- [ ] **F1.3** · Laptop:
  ```bash
  tailscale switch <player-test>
  nc -vz -w3 100.111.224.124 25565
  ```
  - Verwacht: `succeeded` (player-test zit nog in `group:mc-players`) · Bewijs: output

### Fase 2 – Goedkeuring
- [ ] **F2.1** · Laptop: terug naar eigen account
  ```bash
  tailscale switch <eigen account>
  ```
- [ ] 🔁 **W2** – wacht tot Delmar "goedgekeurd" meldt
- [ ] **F2.2** · (vervalt: External-gebruikers hebben geen app-lijst; Delmar bewijst de toegang met Check access in D2.1b)
- [ ] **F2.3** · Nieuw incognitovenster → `http://jellyfin.pixelpeak.test` → SSO-knop → inloggen als `kandidaat1` → film afspelen
  - Verwacht: ingelogd, film speelt · Bewijs: screenshot · **Dit tabblad open laten** (nodig in F4.1)
- [ ] **F2.4** · game01:
  ```bash
  sudo docker exec --user 1000 mc mc-send-to-console whitelist add DelmarRamcic
  ```
  - `mc-send-to-console` geeft zelf **geen output** (het commando gaat naar de serverconsole). Controleer het antwoord in de log:
    ```bash
    sudo docker logs mc --since 2m | grep -i whitelist
    ```
  - Verwacht: "Added DelmarRamcic to the whitelist" · Bewijs: output van de log
- [ ] Laat Delmar weten: "whitelist add gedaan" (→ W3)
- [ ] **F2.5** · Na Delmars join, game01:
  ```bash
  sudo docker logs mc --since 5m | grep -i joined
  ```
  - Verwacht: "DelmarRamcic joined the game" · Bewijs: output

### Fase 3 – Offboarding (tegelijk met Delmar)
- [ ] **F3.1** · game01:
  ```bash
  sudo docker exec --user 1000 mc mc-send-to-console whitelist remove DelmarRamcic
  sudo docker exec --user 1000 mc mc-send-to-console kick DelmarRamcic
  ```
  - Geen output in de terminal: controleer in de log
    ```bash
    sudo docker logs mc --since 2m | grep -iE "whitelist|kick"
    ```
  - Verwacht: "Removed DelmarRamcic from the whitelist", "Kicked DelmarRamcic" · Bewijs: output van de log · Tijdstip!
- [ ] **F3.2** · Tailscale admin console → Access controls → player-test uit `group:mc-players` → Save
  - De policy-tests moeten nog slagen. Faalt de test van player-test op 25565, pas die test aan naar `deny` (en noteer dat).
  - Bewijs: screenshot van de policy-diff
- [ ] Laat Delmar weten: "fase 3 klaar" (→ W4)

### Fase 4 – Controles
- [ ] 🔁 **W4** – wacht tot Delmar ook fase 3 af heeft
- [ ] **F4.1** · Het open tabblad van F2.3 herladen en de film opnieuw starten
  - Verwacht: uitgelogd of fout, **geen** toegang · Bewijs: screenshot · Tijdstip!
  - Werkt het nog? Dat is een bevinding: noteer het en stuur het door.
- [ ] **F4.2** · Nieuw incognitovenster → Jellyfin → SSO-knop → inloggen als `kandidaat1`
  - Verwacht: Authentik weigert (account inactief) · Bewijs: screenshot
- [ ] **F4.3** · Laptop:
  ```bash
  tailscale switch <player-test>
  nc -vz -w3 100.111.224.124 25565
  ```
  - Verwacht: **time-out** · Bewijs: output
- [ ] **F4.4** · Tailscale admin console → Logs → Configuration
  - Verwacht: de policywijziging met tijdstip en wie · Bewijs: screenshot
- [ ] **F4.5** · game01:
  ```bash
  sudo docker logs mc --since 15m | grep -iE "whitelist|kick|not white"
  ```
  - Verwacht: remove, kick en de geweigerde join van Delmar · Bewijs: output

### Fase 5 – Terugzetten
- [ ] **F5.1** · Laptop:
  ```bash
  tailscale switch <eigen account>
  ```
- [ ] **F5.2** · Tailscale → player-test terug in `group:mc-players` (alleen als jullie hem nog nodig hebben); policy-test terug naar `accept`
- [ ] **F5.3** · DelmarRamcic terug op de whitelist (zie D5.1)

### Documentatie
- [ ] Process-log-entry voor jouw deel (netwerk/whitelist)
- [ ] Alle output, screenshots en tijdstippen (ook die van Delmar) bundelen en naar Claude sturen → IAM-06, IAM-05 rij 1/4, MC-02 rij 3, lifecycle §8

---

## Overzicht: verwacht resultaat

| Controle | Vóór goedkeuring | Na goedkeuring | Na offboarding |
| --- | --- | --- | --- |
| Authentik-portaal `kandidaat1` (External) | geweigerd ("internal users only") | geweigerd | geweigerd |
| Check access Jellyfin → `kandidaat1` | ❌ | ✅ | ❌ |
| Jellyfin-SSO `kandidaat1` | geweigerd | ✅ | geweigerd |
| Lopende Jellyfin-sessie | – | ✅ | ❌ |
| Delmar joint Minecraft | ❌ (niet op whitelist) | ✅ | ❌ "not whitelisted" |
| player-test → 25565 | succeeded | succeeded | time-out |
