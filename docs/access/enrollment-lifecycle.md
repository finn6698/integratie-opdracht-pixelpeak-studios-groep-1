# Enrollment-lifecycle – PixelPeak Studios
 
Hoe een externe kandidaat binnenkomt, rechten krijgt en weer vertrekt. Het document beschrijft drie systemen die **niet** automatisch gekoppeld zijn: Authentik (identiteit en groepen), Tailscale (netwerktoegang) en de Minecraft-whitelist. Daarom werken we met een vaste checklist per overgang.
 
> Geen uitnodigingslinks, tokens, wachtwoorden of echte e-mailadressen in dit document. Testaccounts gebruiken `<naam>@pixelpeak.test`.
 
---
 
## 1. Toestandsketen
 
```
(niets) ──uitnodiging──▶ UITGENODIGD ──registratie──▶ PENDING ──goedkeuring──▶ GOEDGEKEURD ──offboarding──▶ GEDEACTIVEERD
                          eenmalige link              pp-pending-players       pp-playtesters /         geen groepen,
                                                      geen rechten             pp-media-users /         account inactief
                                                                               pp-map-viewers
```
 
| Toestand | Authentik | Tailscale | Minecraft-whitelist | Toegang |
| --- | --- | --- | --- | --- |
| Uitgenodigd | geen account; uitnodiging bestaat (single use, verloopt) | – | – | niets, alleen de registratielink |
| Pending | account in `pp-pending-players` | geen account / niet in `group:mc-players` | niet | geen enkele dienst |
| Goedgekeurd | in de groep(en) van de toegekende dienst(en) | in `group:mc-players` (alleen voor Minecraft) | op de whitelist (alleen voor Minecraft) | enkel de toegekende dienst(en) |
| Gedeactiveerd | account inactief, groepen weg, sessies weg | uit `group:mc-players` / user verwijderd | verwijderd + gekickt | niets |
 
---
 
## 2. Overgangen
 
| Overgang | Wie | Waar / hoe | Audit-event | Toegang voor → na |
| --- | --- | --- | --- | --- |
| → uitgenodigd | IT-admin (`pp-it-admins`) | Authentik → Directory → Invitations → Create (flow `pp-enrollment`, single use, verloopt ≤ 24 u) | Model created (Invitation) | niets → eenmalige link |
| uitgenodigd → pending | kandidaat | opent de link, vult het formulier in | Invitation used, Model created (User), User was written to, Login | link → account zonder rechten |
| pending → goedgekeurd | IT-admin | Authentik: `pp-pending-players` eraf, dienstgroep erbij. Minecraft apart: Tailscale (`group:mc-players`) + whitelist add | Model updated (Group membership); Tailscale: Logs → Configuration | geen → enkel toegekende dienst(en) |
| → gedeactiveerd | IT-admin | checklist §5 (Authentik + Jellyfin + Tailscale + whitelist) | Model updated (`is_active: false`), Session deleted; Tailscale-audit; MC-log | alles → niets |
 
---
 
## 3. Flow `pp-enrollment` (Authentik)
 
Gebouwd door Delmar op 2026-12-03 (13:00–13:30).
 
| # | Stage | Instelling | Waarom |
| --- | --- | --- | --- |
| 1 | Invitation stage | "Continue flow without invitation" **uit** | registreren kan alleen met een geldige uitnodiging |
| 2 | Prompt stage | username, email, password, password_repeat | minimale gegevens |
| 3 | User write stage | groep `pp-pending-players`; user type **External** (zie bevinding §7) | nieuw account krijgt nooit meteen rechten |
| 4 | User login stage | – | kandidaat is na registratie meteen ingelogd |
 
**Regels voor uitnodigingen**
- Altijd single use en kort geldig (≤ 24 u).
- Persoonlijk bezorgen, nooit op de join-pagina, in Git, in chatgroepen of op screenshots.
- De `invitation_uuid` in de Authentik-log is het token zelf → redigeren.
- Ongebruikte uitnodigingen na de deadline verwijderen.
 
---
 
## 4. Goedkeuring (pending → goedgekeurd)
 
Alleen een IT-admin keurt goed, en alleen voor de dienst(en) die de kandidaat nodig heeft.
 
| Dienst | Authentik-groep | Extra stappen buiten Authentik |
| --- | --- | --- |
| Jellyfin | `pp-media-users` | geen; de SSO-plugin (K0lin 5.0.0.0, ADR-0007) maakt de Jellyfin-gebruiker aan bij de eerste login |
| Wereldkaart | `pp-map-viewers` | geen (forward auth, week 10) |
| Minecraft | `pp-playtesters` | 1. Tailscale-account uitnodigen in de tailnet en toevoegen aan `group:mc-players` (Access controls → Save, policy-tests moeten slagen)<br>2. `sudo docker exec --user 1000 mc mc-send-to-console whitelist add <mc-naam>` (game01) en de naam toevoegen aan `MC_WHITELIST` in `game01/.env`<br>3. **Nooit** operator maken: ops omzeilen de whitelist; beheer gebeurt via de console (SSH) |
 
**Checklist**
- [ ] `pp-pending-players` verwijderd
- [ ] alleen de nodige dienstgroep(en) toegevoegd
- [ ] (Minecraft) Tailscale-groep + whitelist
- [ ] controle: de kandidaat ziet in `http://auth.pixelpeak.test/if/user/` alleen de toegekende app(s)
- [ ] in `process-log.md`: datum, wie keurde goed, welke dienst
 
---
 
## 5. Offboarding (→ gedeactiveerd)
 
Volgorde: eerst identiteit, dan bestaande sessies, dan netwerk.
 
| # | Systeem | Actie | Waar |
| --- | --- | --- | --- |
| 1 | Authentik | account **deactiveren** (niet verwijderen: de auditlog blijft koppelbaar) | Directory → Users → gebruiker → Deactivate |
| 2 | Authentik | alle groepen afnemen | gebruiker → Groups |
| 3 | Authentik | sessies verwijderen | gebruiker → Sessions → Delete |
| 4 | Jellyfin | bestaande sessie intrekken: een deactivatie in Authentik stopt een lopende Jellyfin-sessie **niet** | Dashboard → Devices → toestellen van de gebruiker verwijderen; en Dashboard → Users → gebruiker → "Disable this user" |
| 5 | Tailscale | uit `group:mc-players` halen of de user verwijderen | admin console → Access controls / Users |
| 6 | Minecraft | `whitelist remove <mc-naam>`, `kick <mc-naam>` en, als de speler operator was, `deop <mc-naam>` (ops omzeilen de whitelist). Daarna de naam ook uit `MC_WHITELIST`/`MC_OPS` in `game01/.env` halen, anders zet een herstart hem terug | game01, `mc-send-to-console` met `--user 1000` |
| 7 | Controle | nieuwe SSO-login faalt; Jellyfin-sessie werkt niet meer; `nc -vz -w3 100.111.224.124 25565` → time-out; joinen → "not whitelisted" | client |
| 8 | Loggen | datum, wie, welke stappen; screenshot Authentik-events + Tailscale-configuratielog | `process-log.md` |
 
---
 
## 6. Wie mag wat
 
| Actie | Wie | Hoe afgedwongen |
| --- | --- | --- |
| uitnodiging maken, goedkeuren, offboarden | IT-admins (`pp-it-admins`, superuser in Authentik) | Authentik-rechten; geen andere groep ziet de admin interface (IAM-05 rij 2) |
| Tailscale-policy wijzigen | IT-admins (Admin-rol in de tailnet) | Tailscale-rollen; policy-tests blokkeren een foute save |
| whitelist wijzigen | IT-admins | alleen wie SSH-toegang tot game01 heeft (tag:game, enkel `group:it-admins`) |
| break-glass | `akadmin` (Authentik), `pp-breakglass` (Jellyfin) | wachtwoorden alleen in de wachtwoordmanager; gebruik loggen |
 
---
 
## 7. Bekende beperkingen en bevindingen
 
- **Drie losse systemen.** Authentik, Tailscale en de whitelist weten niets van elkaar. Vergeet je één stap, dan blijft er toegang over. De checklists in §4 en §5 vangen dat op; IAM-06 test ze.
- **Jellyfin-sessies overleven een deactivatie.** De plugin controleert Authentik alleen bij het inloggen. Daarom stap 4 in §5.
- **Jellyfin-logout ≠ Authentik-logout.** Na uitloggen in Jellyfin is de Authentik-sessie nog geldig; op een gedeeld toestel ook in Authentik uitloggen.
- **Bevinding IAM-03:** accounts uit `pp-enrollment` werden aangemaakt als **Internal**. Externe playtesters horen **External** te zijn (geen toegang tot de interne interfaces). Actie: user write stage → User type External. Status: **opgelost op 2026-12-08 door Delmar** (user write stage → External; `kandidaat1` omgezet).
- **Bevinding IAM-06 (2026-12-08): operators omzeilen de whitelist.** `DelmarRamcic` stond in `ops.json` (level 4, via `MC_OPS` in `.env`) en kon na `whitelist remove` gewoon joinen, ondanks `white-list=true` en `enforce-whitelist=true`. Fix: deop + `MC_OPS` leeg; spelers zijn geen operators.
- **Whitelist staat ook in `.env`.** `WHITELIST: ${MC_WHITELIST}` vult de whitelist bij het starten aan. Een `whitelist remove` zonder `.env`-aanpassing wordt bij een herstart teruggedraaid.
- **IT-admins zonder mediarol** worden door Authentik geweigerd voor Jellyfin (JEL-02b). Admin zijn van het platform betekent niet automatisch toegang tot elke dienst.
 
---
 
## 8. Testresultaten
 
| Overgang | Test | Datum | Resultaat | Audit-event gezien |
| --- | --- | --- | --- | --- |
| → uitgenodigd | IAM-03 stap 1 (`test-iam03` door `finn`) | 2026-12-03 | PASS | Model created (Invitation) |
| uitgenodigd → pending | IAM-03 (`kandidaat1`) | 2026-12-03 | PASS (bevinding Internal) | Invitation used 13:34:22, Model created 13:35:14, Login 13:35:16 |
| ongeldige uitnodiging | IAM-04 a–d | 2026-12-03 | PASS | – (geweigerd vóór registratie) |
| pending heeft geen rechten | IAM-05 | 2026-12-03 / 2026-12-08 | DEELS: rij 1–4 PASS; rij 5 (kaart, admin) BLOCKED tot week 10 | Check access No (10:40), Permission denied (10:41) |
| pending → goedgekeurd | IAM-06 fase 2 | 2026-12-08 | PASS | Model updated `pp-media-users` 10:44:02; Application authorized; Minecraft-join 11:12/11:16 |
| → gedeactiveerd | IAM-06 fase 3–4 | 2026-12-08 | PASS (na fix bevinding B) | Model updated 11:25:48 + 11:26:40, Failed login 11:41:04; Tailscale policy update 11:34; whitelist-weigering 
