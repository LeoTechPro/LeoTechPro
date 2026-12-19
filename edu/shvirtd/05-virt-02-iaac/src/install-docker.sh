#!/usr/bin/env bash
set -euo pipefail

if (( EUID != 0 )); then
  printf '%s\n' 'Run this provisioner as root inside a disposable guest.' >&2
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive
. /etc/os-release
case "${ID:-}:${VERSION_CODENAME:-}" in
  debian:bookworm|ubuntu:noble) ;;
  *) printf 'Unsupported guest: %s %s\n' "${ID:-unknown}" "${VERSION_CODENAME:-unknown}" >&2; exit 1 ;;
esac

apt-get update
apt-get install -y --no-install-recommends ca-certificates curl htop tmux
install -m 0755 -d /etc/apt/keyrings
curl -fsSL "https://download.docker.com/linux/${ID}/gpg" -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc

cat > /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/${ID}
Suites: ${VERSION_CODENAME}
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF

apt-get update
apt-get install -y --no-install-recommends \
  docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl enable --now docker
docker version
docker compose version
htop --version
tmux -V
