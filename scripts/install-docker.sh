#!/usr/bin/env bash
# install-docker.sh
# Installeert Docker Engine + Docker Compose v2 via de officiele Docker apt-repository.
# Doel: reproduceerbare installatie op edge01, media01 en game01 (Debian).
# Gebruik: sudo ./scripts/install-docker.sh
# Bron: Docker docs - "Install Docker Engine on Debian"

set -euo pipefail

if [[ ${EUID} -ne 0 ]]; then
  echo "Voer dit script uit als root: sudo $0" >&2
  exit 1
fi

# shellcheck source=/dev/null
. /etc/os-release
if [[ "${ID}" != "debian" ]]; then
  echo "Dit script is alleen voor Debian (gevonden: ${ID})." >&2
  exit 1
fi

echo "[1/5] Conflicterende pakketten verwijderen (indien aanwezig)"
for pkg in docker.io docker-doc docker-compose podman-docker containerd runc; do
  if dpkg -s "${pkg}" >/dev/null 2>&1; then
    apt-get remove -y "${pkg}"
  fi
done

echo "[2/5] Vereisten installeren"
apt-get update
apt-get install -y ca-certificates curl

echo "[3/5] Docker GPG-sleutel en repository toevoegen (${VERSION_CODENAME})"
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian ${VERSION_CODENAME} stable" \
  > /etc/apt/sources.list.d/docker.list

echo "[4/5] Docker Engine en Compose v2 installeren"
apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl enable --now docker

echo "[5/5] Controle"
docker version --format 'Docker Engine: {{.Server.Version}}'
docker compose version
echo "docker.service: $(systemctl is-active docker)"

cat <<'EOF'

Klaar.
Let op: leden van de groep 'docker' hebben feitelijk root-rechten.
Voeg alleen beheerders toe:
  sudo usermod -aG docker <gebruiker>   # daarna opnieuw inloggen
Noteer de geinstalleerde versies in docs/operations/installation-runbook.md.
EOF
