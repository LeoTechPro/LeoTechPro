#!/usr/bin/env bash
set -euo pipefail

: "${FORK_URL:?Set your own fork HTTPS URL}"
target=/opt/shvirtd-example-python

if [[ -e "$target" ]]; then
  printf 'Directory already exists; inspect it before deploying: %s\n' "$target" >&2
  exit 1
fi

git clone -- "$FORK_URL" "$target"
cd "$target"
chmod 600 .env
printf 'Before startup: use only your disposable lab credentials in .env.\n'
read -r -p 'Credentials configured in .env? [y/N] ' confirmation
[[ "$confirmation" == y || "$confirmation" == Y ]]
docker compose up -d --build
docker compose ps
