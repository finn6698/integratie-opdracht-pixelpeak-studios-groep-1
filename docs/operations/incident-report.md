# Incidentrapport INC-01 – Offboarde speler kan Minecraft nog joinen (operator omzeilt de whitelist)

| | |
| --- | --- |
| **ID** | INC-01 |
| **Ontdekt** | 2026-12-08 12:14 (CET), tijdens acceptatietest IAM-06 stap 4.6 |
| **Opgelost** | 2026-12-08 12:22 (herstel), 2026-12-08 15:55 (documentatie en preventie, commit `f36339a`) |
| **Ontstaan** | 2026-11-18, commit `6fceb24` (`OPS: ${MC_OPS}` in `game01/compose.yml`) → ±20 dagen latent |
| **Ernst** | Middel: geen misbruik, maar offboarding was onvolledig en de toegangscontrole voor Minecraft steunde op één laag in plaats van twee |
| **Betrokken lagen** | Tailscale-ACL (netwerk) · nftables game01 (host) · Compose + `.env` (deployment) · whitelist en `ops.json` (applicatie) · offboarding-checklist en tests (proces) |
| **Behandeld door** | Delmar (speler, join-pogingen) en Finn (console, logs, diagnose, documentatie) |
| **Gerelateerd** | IAM-06 bevinding B, MC-02 rij 3, risicoregister R6, `docs/access/enrollment-lifecycle.md` §5 |

Tijden in lokale tijd (CET). De Minecraft-log staat in **UTC**: logtijd + 1 u = lokale tijd.

---

## 1. Symptoom en impact

**Symptoom.** Tijdens de offboardingtest van IAM-06 werd `DelmarRamcic` om 12:12:55 van de whitelist gehaald. Toch kon hij om 12:14:02, 12:14:30 en 12:15:40 gewoon joinen. Verwacht was de melding "You are not white-listed on this server!".

**Impact.**
- Een speler die van de whitelist verwijderd is, behoudt speltoegang zolang de Tailscale-ACL hem doorlaat. Minecraft werd dus maar door één laag beschermd (netwerk), terwijl het ontwerp twee onafhankelijke lagen vraagt (ADR-0002: netwerk + applicatie).
- `DelmarRamcic` had operatorniveau 4. Een operator kan zichzelf of anderen opnieuw toevoegen, anderen operator maken en de server stoppen. Een offboarding zonder `deop` laat dus beheerrechten achter.
- Geen echt misbruik: het ging om een teamlid in een geplande test, en alleen leden van `group:mc-players` bereiken poort 25565. Er was geen impact op Jellyfin, Authentik of de webdiensten.

## 2. Verwachte werking

Toegang tot de Minecraft-server (game01, TCP 25565) vraagt **twee onafhankelijke toelatingen** (ADR-0002, `enrollment-lifecycle.md` §4):

| Laag | Controle | Verwacht na offboarding |
| --- | --- | --- |
| Netwerk | Tailscale-ACL: alleen `group:mc-players` → `tag:game:25565` | (in deze test bewust nog open voor Delmar, om de applicatielaag apart te testen) |
| Host | nftables op game01: 25565 open voor de tailnet | open (by design) |
| Applicatie | `white-list=true` + `enforce-whitelist=true`; alleen namen in `whitelist.json` mogen joinen | Delmar geweigerd: "You are not white-listed on this server!" |

Offboarding (§5 van de lifecycle) haalt de speler uit beide lagen. Elke laag moet op zichzelf volstaan.

## 3. Voorgeschiedenis in dezelfde test (netwerklaag)

Om 11:05 kreeg Delmar eerst een **time-out** op `100.111.224.124:25565`, terwijl `tailscale ping` wel antwoordde. Dat wees op een ACL-weigering: hij zat niet in `group:mc-players`, en zijn policy-test eiste `deny` op `tag:game:25565` (IAM-06 bevinding A). Om 11:12 werd hij bewust toegevoegd en kreeg zijn test een `accept`.

Daardoor stond de netwerklaag voor Delmar open op het moment dat de applicatielaag getest werd. Precies daardoor kwam het incident aan het licht.

## 4. Hypothesen in ketenvolgorde

Het onderzoek volgde de weg van een verbinding, van client tot applicatie, en controleerde telkens één laag tegelijk.

| # | Laag | Hypothese | Controle | Resultaat | Conclusie |
| --- | --- | --- | --- | --- | --- |
| H1 | Netwerk (Tailscale) | De ACL laat Delmar door | Policy: Delmar in `group:mc-players` sinds 11:12; log toont verbinding vanaf `100.126.252.69` (Delmars tailnet-IP) | ja, by design | verklaart dat hij de server **bereikt**, niet dat hij binnen **mag** |
| H2 | Host (nftables game01) | Firewall laat 25565 door | Minecraft draait in host-netwerk; join kwam binnen | ja, by design | idem, geen oorzaak |
| H3 | Applicatie: commando | `whitelist remove` is niet uitgevoerd | `docker logs mc` | `Removed DelmarRamcic from the whitelist` (log 11:12:55 UTC = 12:12:55); een tweede remove (12:14:24) antwoordt `Player is not whitelisted` | verworpen: hij staat **niet** op de whitelist |
| H4 | Applicatie: instelling | De whitelist wordt niet afgedwongen | `server.properties` in de container | `white-list=true`, `enforce-whitelist=true` | verworpen |
| H5 | Deployment: herstart | Een herstart heeft hem via `MC_WHITELIST` teruggezet | log na 12:12:55: geen herstart en geen `Added … to the whitelist` | geen herstart | verworpen voor dit incident, maar wel een **tweede risico** (zie §6) |
| H6 | Applicatie: rechten | Delmar is operator, en ops omzeilen de whitelist | `/data/ops.json` in de container | `DelmarRamcic`, level 4 | **bevestigd** |
| H7 | Deployment: bron | `ops.json` wordt gevuld vanuit de configuratie | `game01/compose.yml` + `game01/.env` | `OPS: "${MC_OPS:-}"` met `MC_OPS=DelmarRamcic` in `.env` | **root cause** (zie §6) |

## 5. Commando's en logs

Alle commando's op **game01** (SSH als `ppadmin`):

```bash
# speler verwijderen (de console geeft geen output; het antwoord staat in de log)
sudo docker exec --user 1000 mc mc-send-to-console whitelist remove DelmarRamcic

# log nalezen (UTC)
sudo docker logs mc --since 3h | grep -E 'DelmarRamcic|whitelist'

# H4: wordt de whitelist afgedwongen?
sudo docker exec mc grep -E '^(white-list|enforce-whitelist)=' /data/server.properties

# H6: wie is operator?
sudo docker exec mc cat /data/ops.json

# H7: waar komt dat vandaan?
grep -nE 'OPS|WHITELIST' ~/integratie-opdracht-pixelpeak-studios-groep-1/game01/compose.yml
grep -c '^MC_OPS=.\+' ~/integratie-opdracht-pixelpeak-studios-groep-1/game01/.env   # 1 = ingevuld (inhoud niet in het dossier)
```

**Logverloop** (Minecraft-log in UTC, hier omgerekend):

| Lokaal | Logregel (verkort) | Betekenis |
| --- | --- | --- |
| 12:12:55 | `Removed DelmarRamcic from the whitelist` | offboarding stap 6 uitgevoerd |
| 12:14:02, 12:14:30, 12:15:40 | `DelmarRamcic joined the game` (en `left`) | **symptoom**: join lukt toch |
| 12:14:24 | `Player is not whitelisted` | antwoord op een tweede remove, geen weigering |
| 12:18:27 | `Disconnecting DelmarRamcic (/100.126.252.69:47534): You are not white-listed on this server!` | **postcheck**: whitelist weigert nu |
| ±12:22 | `[init] Enabling whitelist functionality` (herstart) | `ops.json` blijft `[]` |

Bewijs: `../evidence/iam-06/IAM-06_F4-5_mc-log-since3h_1210.png`, `../evidence/iam-06/IAM-06_fix_deop-ops-leeg_1218.png`, `../evidence/iam-06/IAM-06_fix_ops-leeg-na-herstart_1222.png`, `../evidence/iam-06/IAM-06_D4-1_not-whitelisted_1219.png`, `../evidence/iam-06/IAM-06_D4-1_mc-log-not-whitelisted_1223.png`

## 6. Root cause

**Directe oorzaak:** `DelmarRamcic` stond in `ops.json` met level 4. In vanilla Minecraft omzeilen operators de whitelist: `enforce-whitelist` weigert alleen spelers die niet op de whitelist **en** geen operator zijn.

**Waarom stond hij daar? (5× waarom)**
1. *Waarom kon hij joinen?* Hij was operator.
2. *Waarom operator?* Het image (`itzg/minecraft-server`) schrijft bij elke start de namen uit de variabele `OPS` naar `ops.json`.
3. *Waarom stond `OPS` ingevuld?* Commit `6fceb24` (2026-11-18) voegde `OPS: "${MC_OPS:-}"` toe, met als voorbeeld in de commentaar `MC_OPS=naam1`. In `game01/.env` stond `MC_OPS=DelmarRamcic`, om de server makkelijk te kunnen beheren.
4. *Waarom niet eerder gezien?* Het gedrag "ops omzeilen de whitelist" was niet gekend. MC-02 rij 3 (2026-11-19) voerde wel de `whitelist remove` uit, maar de **join-poging** zelf werd toen niet gedaan. De Tailscale-ACL verborg het probleem: alleen spelers in `group:mc-players` bereikten de poort.
5. *Waarom is dat een probleem?* Een negatieve test die alleen de voorbereiding doet, bewijst niets. En wie maar één laag test, ziet niet dat de andere laag faalt.

**Bijdragende oorzaak (gevonden bij H5):** `WHITELIST: ${MC_WHITELIST}` voegt bij elke herstart de namen uit `.env` opnieuw toe. Een offboarding die alleen de console gebruikt, wordt dus ongedaan gemaakt bij de volgende `docker compose up -d`.

## 7. Oplossing

**Direct herstel (2026-12-08, game01)**

| Tijd | Wie | Actie | Resultaat |
| --- | --- | --- | --- |
| ±12:18 | team | `sudo docker exec --user 1000 mc mc-send-to-console deop DelmarRamcic` | `ops.json` = `[]` |
| 12:18:27 | Delmar | opnieuw joinen | geweigerd: "not white-listed" ✅ |
| 12:18–12:22 | team | `MC_OPS=` leeg gemaakt in `game01/.env`, daarna de container herstart (`sudo docker compose up -d minecraft`) | log: `[init] Enabling whitelist functionality` |
| 12:22 | team | `sudo docker exec mc cat /data/ops.json` | `[]`: blijft leeg na herstart ✅ |
| ±12:25 | team | `whitelist add DelmarRamcic` (fase 5: terugzetten) | Delmar joint als **gewone speler**, zonder operatorrechten |

Beheer van de server gebeurt voortaan via de console (`mc-send-to-console` over SSH, alleen voor `sshadmins`) en niet via operatorrechten in het spel.

**Commits**

| Commit | Datum | Wijziging |
| --- | --- | --- |
| `fdb0974`, `9026464`, `e6adf95` | 2026-12-08 | IAM-06 en MC-02 rij 3 vastgelegd (symptoom, fix, hertest) |
| `a9f19ae` | 2026-12-08 | `enrollment-lifecycle.md` §5 stap 6: `deop` + naam uit `MC_WHITELIST`/`MC_OPS` in `.env` |
| `f36339a` | 2026-12-08 | `.env.example`: `MC_OPS=` met "LEEG laten: operators omzeilen de whitelist"; risico R6; offboardingstap in `tailscale-policy.md` |
| *(deze commit)* | 2026-12-09 | dit rapport; commentaar in `game01/compose.yml` verbeterd (geen `MC_OPS=naam1` meer als voorbeeld); controle van `ops.json` toegevoegd aan offboarding stap 7 |

`.env` zelf staat niet in Git; de wijziging daar is gecontroleerd via `ops.json` na de herstart.

## 8. Postchecks

| Test | Wat | Datum | Resultaat |
| --- | --- | --- | --- |
| IAM-06 4.6b | offboarde speler (geen operator meer) joint | 2026-12-08 12:18:27 | "You are not white-listed on this server!" → PASS |
| MC-02 rij 3 | idem, als test voor de applicatielaag | 2026-12-08 | PASS |
| MC-02 rij 1 / VPN-03 | netwerklaag weigert nog steeds wie niet in `group:mc-players` zit | 2026-11-19 / 2026-12-08 (IAM-06 4.3, `player-test` → `Ncat: TIMEOUT.`) | PASS |
| MC-01 | toegelaten speler kan nog joinen (geen regressie) | 2026-12-08 ±12:25 | Delmar joint als gewone speler → PASS |
| `ops.json` na herstart | config zet geen operators terug | 2026-12-08 12:22 | `[]` → PASS |

## 9. Preventieve maatregelen

| # | Maatregel | Laag | Status |
| --- | --- | --- | --- |
| P1 | `MC_OPS` leeg laten; `.env.example` zegt waarom | deployment | ✅ `f36339a` |
| P2 | Offboarding stap 6: `whitelist remove` + `kick` + `deop` + naam uit `.env` halen | proces | ✅ `a9f19ae` |
| P3 | Offboarding stap 7 (controle): `sudo docker exec mc cat /data/ops.json` moet `[]` tonen en een join-poging moet "not whitelisted" geven | proces | ✅ deze commit |
| P4 | Risico R6 in het risicoregister (eigenaar Delmar) | proces | ✅ `f36339a` |
| P5 | Commentaar in `game01/compose.yml` niet meer met `MC_OPS=naam1` als voorbeeld | deployment | ✅ deze commit |
| P6 | Regel voor tests: een negatieve test is pas uitgevoerd als de **echte toegangspoging** gedaan is, niet alleen de voorbereiding | proces | ✅ opgenomen in de lessen (§11) |
| P7 | Elke laag apart testen terwijl de andere laag open staat (zoals hier: ACL open, whitelist getest) | proces | ✅ werkwijze IAM-06 |

## 10. Opvolging

| # | Actie | Eigenaar | Tegen | Status |
| --- | --- | --- | --- | --- |
| O1 | De regel `OPS: "${MC_OPS:-}"` helemaal uit `game01/compose.yml` halen, zodat operators niet meer via de configuratie gezet kunnen worden. Daarna op game01 `sudo docker compose up -d minecraft` en `ops.json` = `[]` controleren | Delmar | week 11 | open |
| O2 | Bij de eindcontrole (week 11–12) de offboarding nog eens volledig doorlopen met een testspeler: ACL **en** whitelist, met een join-poging na elke stap | Finn + Delmar | week 12 | open |
| O3 | `game01/nftables.conf` in de repo bevat geen expliciete regel voor 25565, terwijl de live server wel bereikbaar is: live-ruleset ophalen en de repo gelijkzetten (bij het nalezen van H2 opgevallen, geen oorzaak van dit incident) | Delmar | week 11 | open |

## 11. Lessen

- **Defense in depth werkt alleen als elke laag apart getest wordt.** De ACL hield het probleem 20 dagen verborgen.
- **"Verwijderd" betekent niet "geweigerd".** Een negatieve test is pas klaar na een echte poging die geweigerd wordt, met de foutmelding als bewijs.
- **Configuratie die bij een herstart opnieuw wordt toegepast** (`OPS`, `WHITELIST` uit `.env`) gaat boven handmatige wijzigingen in de console. Offboarding moet dus ook de bron (`.env`) aanpassen.
- **Diagnose in ketenvolgorde** (netwerk → host → applicatie → configuratie) hield het onderzoek kort: na zes controles was de oorzaak bekend, zonder iets op goed geluk te wijzigen.
- **Gemak versus least privilege:** operatorrechten "om makkelijk te beheren" gaven een teamlid meer rechten dan zijn rol vraagt. Beheer gebeurt via de console over SSH, die al beperkt is tot `sshadmins`.
