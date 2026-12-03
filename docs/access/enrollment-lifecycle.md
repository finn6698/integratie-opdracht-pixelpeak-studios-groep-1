# Enrollment en lifecycle – PixelPeak Studios

Hoe een kandidaat-playtester van uitnodiging tot (eventueel) gedeactiveerd account gaat, wie elke stap mag zetten, welk audit-event we verwachten en welke toegang er verandert.

> Registratie geeft **nooit** automatisch toegang. Authentik-groepen, de Tailscale-groep en de Minecraft-whitelist worden **apart** en **handmatig** toegekend door een IT-beheerder.

## 1. Toestandsketen

```text
uitgenodigd ──▶ pending ──▶ goedgekeurde groep(en) ──▶ gedeactiveerd
```

| Toestand | Betekenis | Authentik-groep | Tailscale | Minecraft-whitelist |
| --- | --- | --- | --- | --- |
| uitgenodigd | persoonlijke, single-use uitnodiging bestaat; nog geen account | – | – | – |
| pending | account bestaat, wacht op controle | `pp-pending-players` | geen account | nee |
| goedgekeurd | IT kende alleen de nodige rechten toe | bv. `pp-playtesters` en/of `pp-map-viewers` | eventueel lid van `group:mc-players` | eventueel ja |
| gedeactiveerd | toegang ingetrokken | geen groepen, account inactief | verwijderd uit groep/tailnet | verwijderd |

## 2. Overgangen

| # | Overgang | Wie | Hoe | Verwacht audit-event | Toegang vóór → na |
| --- | --- | --- | --- | --- | --- |
| 1 | → uitgenodigd | IT-admin (`pp-it-admins`) | Authentik → Directory → Invitations → Create: flow `pp-enrollment`, **single use**, vervaldatum ≤ 24 u. Link privé bezorgen. | Model created (Invitation) | niets → één bruikbare registratielink |
| 2 | uitgenodigd → pending | de kandidaat zelf | opent de persoonlijke link, vult de registratie in | **Invitation used**, Model created (User), User was written to, Login | link → account in `pp-pending-players`, **zonder servicerechten** |
| 3 | pending → goedgekeurd | IT-admin | controleert de aanvraag, kent **alleen** de nodige Authentik-groep(en) toe; apart: Tailscale-uitnodiging + `group:mc-players` (policy), en `whitelist add` op game01 | Model updated (Group); Tailscale-auditlog (policy file updated); Minecraft-log "Added … to the whitelist" | geen rechten → alleen de toegekende dienst(en) |
| 4 | → gedeactiveerd | IT-admin | zie §4 offboarding | User deactivated / Model updated; sessies verwijderd; Tailscale-auditlog; Minecraft-log "Removed … from the whitelist" | alle toegekende rechten → niets |

## 3. Enrollmentflow `pp-enrollment`

Gemaakt door Delmar op 2026-12-03.

| Volgorde | Stage | Instelling | Doel |
| --- | --- | --- | --- |
| 1 | Invitation stage | "Continue flow without invitation" **uit** | zonder geldige uitnodiging geen registratie |
| 2 | Prompt stage | username, e-mail, wachtwoord, wachtwoord herhalen | gegevens van de kandidaat |
| 3 | User write stage | nieuwe gebruikers in groep `pp-pending-players`; user type `<Internal → External, zie bevinding>` | account aanmaken zonder rechten |
| 4 | User login stage | – | meteen ingelogd na registratie |

Titel van de flow: "PixelPeak Studios – registratie".

**Regels voor uitnodigingen**
- Altijd **single use** en kort geldig (demo: enkele minuten tot 1 uur, normaal ≤ 24 u).
- Nooit op de join-pagina, in Git, in chat of op screenshots. Let op: bij Authentik is de `invitation_uuid` in de auditlog gelijk aan het token in de link (`?itoken=`); die moet je dus ook redigeren.
- Ongebruikte of testuitnodigingen meteen verwijderen.

**Bevinding (2026-12-03):** de user write stage maakte gebruikers aan als **Internal**. Voor externe playtesters wordt dat **External**. Status: `<open / opgelost op datum>`.

## 4. Offboarding (overgang 4) – checklist

Volgorde: eerst toegang intrekken, dan sessies opruimen, dan controleren.

| # | Actie | Waar |
| --- | --- | --- |
| 1 | alle `pp-*`-groepen afnemen | Authentik → Directory → Users → gebruiker → Groups |
| 2 | account **deactiveren** (niet verwijderen, dan blijft de audittrail) | Authentik → gebruiker → Deactivate |
| 3 | actieve Authentik-sessies verwijderen | Authentik → gebruiker → Sessions |
| 4 | Jellyfin: eventuele bestaande sessies/devices intrekken (Jellyfin heeft eigen tokens die een deactivatie in Authentik overleven) | Jellyfin → Dashboard → Devices |
| 5 | uit `group:mc-players` halen; tailnet-gebruiker en devices verwijderen | Tailscale-admin-console (zie `tailscale-policy.md` §7A) |
| 6 | van de Minecraft-whitelist halen | game01: `sudo docker exec --user 1000 mc mc-send-to-console whitelist remove <naam>` |
| 7 | controle: nieuwe login geweigerd, bestaande sessie werkt niet meer, `nc` naar 25565 → time-out | – |
| 8 | loggen in `process-log.md` met datum, wie, welke stappen | – |

## 5. Wie mag wat

| Actie | IT-admin (`pp-it-admins`) | Kandidaat | Andere gebruikers |
| --- | --- | --- | --- |
| uitnodiging aanmaken / verwijderen | ✅ | ❌ | ❌ |
| zich registreren | – | ✅ alleen met eigen, geldige uitnodiging | ❌ |
| groepen toekennen | ✅ | ❌ | ❌ |
| Tailscale-groep en whitelist beheren | ✅ | ❌ | ❌ |
| deactiveren | ✅ | ❌ | ❌ |

## 6. Testresultaten

| Overgang | Test | Datum | Resultaat | Audit-event gezien |
| --- | --- | --- | --- | --- |
| 1 → uitgenodigd | uitnodiging `test-iam03` aangemaakt door `finn` | 2026-12-03 | PASS | – |
| 2 uitgenodigd → pending | `kandidaat1` registreerde zich (IAM-03) | 2026-12-03 | PASS | Invitation used (13:34:22), Model created, User was written to (13:35:14), Login (13:35:16) |
| ongeldige uitnodigingen | hergebruik, verlopen, zonder token, gewijzigd token (IAM-04) | 2026-12-03 | PASS (4×) | – |
| pending zonder rechten | geen applicaties, geen admin interface (IAM-05) | 2026-12-03 | DEELS | – |
| 3 pending → goedgekeurd | IAM-06 | – | BLOCKED | – |
| 4 → gedeactiveerd | IAM-06 | – | BLOCKED | – |
