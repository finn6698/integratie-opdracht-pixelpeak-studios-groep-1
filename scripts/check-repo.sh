#!/usr/bin/env bash
# check-repo.sh – controleert de repo vóór een commit/push.
# Gebruik (vanuit de root van de repo):  bash scripts/check-repo.sh
# Exit 0 = alles in orde, exit 1 = er is iets te fixen.
set -u
cd "$(git rev-parse --show-toplevel)" || exit 1
fail=0
ok()   { printf '  \033[32mOK\033[0m   %s\n' "$1"; }
bad()  { printf '  \033[31mFOUT\033[0m %s\n' "$1"; fail=1; }
warn() { printf '  \033[33mLET OP\033[0m %s\n' "$1"; }

echo "0. Git-status: geen half afgewerkte merge of conflictmarkeringen"
if git rev-parse -q --verify MERGE_HEAD >/dev/null || [ -n "$(git ls-files -u)" ]; then
  bad "merge nog bezig of onopgeloste conflicten (git status; afronden met git add + git commit, of git merge --abort)"
fi
markers=$(git grep -nE '^(<<<<<<<|>>>>>>>)( |$)' -- . ':!scripts/check-repo.sh')
[ -z "$markers" ] && ok "geen conflictmarkeringen" || { bad "conflictmarkeringen gevonden:"; echo "$markers" | sed 's/^/     /' | cut -c1-160; }

echo "1. Bewijslinks (../evidence/...) wijzen naar bestaande bestanden"
missing=$(grep -rhoE '\.\./evidence/[A-Za-z0-9_./-]+\.(png|jpg)' docs --include='*.md' | sort -u |
  while read -r r; do [ -f "docs/${r#../}" ] || echo "     $r"; done)
[ -z "$missing" ] && ok "alle bewijslinks kloppen" || { bad "ontbrekende bestanden:"; echo "$missing"; }

echo "2. Screenshots zonder verwijzing"
unref=$(find docs/evidence -type f \( -name '*.png' -o -name '*.jpg' \) | sort |
  while read -r f; do grep -rqF "$(basename "$f")" docs --include='*.md' || echo "     ${f#docs/}"; done)
[ -z "$unref" ] && ok "elke screenshot wordt gebruikt" || { warn "niet gebruikt (koppelen of verwijderen):"; echo "$unref"; }

echo "3. Markdown-links naar andere bestanden"
badlinks=$(git ls-files '*.md' | while read -r f; do
  grep -oE '\]\([^)#[:space:]]+\)' "$f" | sed -E 's/^\]\((.*)\)$/\1/' | grep -v '^http' |
  while read -r t; do [ -e "$(dirname "$f")/$t" ] || echo "     $f -> $t"; done; done)
[ -z "$badlinks" ] && ok "geen kapotte links" || { bad "kapotte links:"; echo "$badlinks"; }

echo "4. Kapotte tabellen (twee rijen op één regel)"
merged=$(grep -rnE '^\|.*[^\\`]\|\| *[A-Za-z0-9`*]' docs --include='*.md')
[ -z "$merged" ] && ok "geen samengevoegde tabelrijen" || { bad "controleer:"; echo "$merged" | sed 's/^/     /' | cut -c1-160; }

echo "5. Regeleinden (CRLF)"
crlf=$(git ls-files --eol | awk '$1=="i/crlf"{print "     "$NF}')
wcrlf=$(git ls-files -z '*.md' '*.yml' '*.conf' '*.sh' | xargs -0 grep -l $'\r' 2>/dev/null | sed 's/^/     /')
[ -z "$crlf$wcrlf" ] && ok "alles LF" || { bad "CRLF gevonden (fix: git add --renormalize .):"; echo "$crlf$wcrlf"; }

echo "6. Persoonsgegevens en secrets in tekst"
emails=$(git grep -nIE '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[a-z]{2,}' -- . ':!*.png' |
  grep -vE '@pixelpeak\.(test|local)|@example\.(com|org)|noreply@anthropic\.com|user\.email' )
[ -z "$emails" ] && ok "geen echte e-mailadressen" || { bad "e-mailadres gevonden:"; echo "$emails" | sed 's/^/     /' | cut -c1-160; }
secrets=$(git grep -nIE 'tskey-[a-z]|BEGIN (RSA|OPENSSH|EC) PRIVATE KEY|itoken=[A-Za-z0-9]{8}|(PG_PASS|AUTHENTIK_SECRET_KEY)=[^ #$<]+' -- . ':!scripts/check-repo.sh')
[ -z "$secrets" ] && ok "geen secrets herkend" || { bad "mogelijk secret:"; echo "$secrets" | sed 's/^/     /' | cut -c1-160; }
if git ls-files --error-unmatch '.env' '*/.env' >/dev/null 2>&1; then bad ".env staat in Git!"; else ok ".env niet in Git"; fi

echo "7. Open plekhouders"
ph=$(git grep -nIE '<invullen|<datum>|<hash>|<nog te|<\.\.\.>|<…>|in te vullen' -- 'docs/*.md' 'proxmox/*.md' 'README.md' | cut -c1-140)
[ -z "$ph" ] && ok "geen plekhouders" || { warn "nog in te vullen:"; echo "$ph" | sed 's/^/     /'; }

echo "8. Compose-bestanden geldig (alleen als docker beschikbaar is)"
if command -v docker >/dev/null 2>&1; then
  for d in edge01 media01 game01; do
    if docker compose -f "$d/compose.yml" config -q 2>/dev/null; then ok "$d/compose.yml"
    else warn "$d/compose.yml: niet te valideren zonder .env (controleer op de VM met 'sudo docker compose config')"; fi
  done
else warn "docker niet gevonden; sla over"; fi

echo
if [ "$fail" -eq 0 ]; then echo "Resultaat: alles in orde."; else echo "Resultaat: er zijn FOUTEN, zie hierboven."; fi
exit "$fail"
