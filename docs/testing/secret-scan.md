# Secret-scan – volledige Git-history

- **Datum:** 2026-12-09
- **Gescand:** alle commits op alle branches tot en met `3642bec` (`git log -p --all`)
- **Doel:** controleren dat er geen secrets in de repo of de history staan voordat de repo publiek wordt (risicoregister R2)

## 1. Brede scan (stappenplan week 11)

```bash
git log -p | grep -iE "password|secret|token|itoken|tskey|BEGIN .*KEY"
```

Resultaat: 204 regels. Alle treffers zijn **woorden in de documentatie**, geen echte waarden. Voorbeelden: `PasswordAuthentication no`, "Invalid password", `token validity`, `code_challenge`, `AUTHENTIK_SECRET_KEY=` zonder waarde en de regex van `check-repo.sh`. Ze zijn regel per regel nagekeken.

## 2. Gerichte scan op echte waarden

| Wat | Commando (op de history) | Resultaat |
| --- | --- | --- |
| Tailscale auth keys | `git log -p --all \| grep -E '^[+-].*tskey-'` | alleen het patroon in `check-repo.sh`, geen key |
| Uitnodigingstokens | `… grep -E '^[+-].*itoken=[A-Za-z0-9]'` | geen |
| Private keys | `… grep -E 'BEGIN [A-Z ]*PRIVATE KEY'` | geen |
| `.env`-waarden | `… grep -E '(PG_PASS\|AUTHENTIK_SECRET_KEY)=[^ #<$]'` | geen; `.env` is nooit gecommit (`git log --all -- '*.env'` is leeg) |
| OIDC client secret | `git log --all -S'JELLYFIN_OIDC_CLIENT_SECRET'` | alleen de plekhouder `changeme` in een oude `.env.example` (`cb1db04`, verwijderd in `f36339a`) |

**Conclusie:** geen wachtwoorden, keys, tokens of client secrets in de history. R2 → beperkt.

## 3. Bevinding: e-mailadressen in oude versies

Het huidige `main` bevat geen echte e-mailadressen (`check-repo.sh` controle 6). Oudere versies bevatten ze wel:

| Waar | Commits | Inhoud |
| --- | --- | --- |
| `docs/access/tailscale-policy.md` (policy, beheerderstabel) | `3f52430`, `73cf4b0`, `01a443f` → verwijderd in `122775a` | e-mailadressen van de beheerders en de Tailscale-testaccounts |
| `docs/testing/acceptance-tests.md` (VPN-tests) | `9ceb054`, `36dd738`, `5fa2c43` → verwijderd in `ed82d7f` | e-mailadressen van de Tailscale-testaccounts |
| screenshots `VPN-04-policy.png` en de eerste versies van `vpn-04-*.png` | o.a. `132de33` → vervangen/verwijderd in `837164e` | e-mailadressen in de afbeelding |

Daarnaast staat het e-mailadres van elke auteur in de commitmetadata, zoals bij elke publieke Git-repo.

**Beoordeling:** e-mailadressen zijn geen secrets: ze geven geen toegang zonder wachtwoord en tweede factor. Wel kunnen ze misbruikt worden voor phishing, vooral het adres van de tailnet-eigenaar.
**Maatregel:** de testaccounts en de tailnet worden na de verdediging opgeruimd volgens `tailscale-policy.md` (offboarding project). De history herschrijven (`git filter-repo`) hebben we afgewogen, maar niet gedaan: dat vraagt een force-push en verandert alle commit-hashes waarnaar de documentatie verwijst.
