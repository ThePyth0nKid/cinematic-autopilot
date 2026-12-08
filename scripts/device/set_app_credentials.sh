#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Runs ON the Manifold, started by the human:
#   ssh -t dji@<manifold-ip> "bash ~/cinematic/tools/set_app_credentials.sh"
# Asks for the DJI developer app data without echoing it and writes ~/cinematic/.env.local (mode 600).
# Values never appear on screen, in arguments, in logs or in git. Only their lengths are printed.
set -euo pipefail
umask 077

target="$HOME/cinematic/.env.local"
mkdir -p "$HOME/cinematic"

ask_visible() { local v; read -r -p "$1: " v </dev/tty; printf '%s' "$v"; }
ask_hidden()  { local v; read -r -s -p "$1 (wird nicht angezeigt): " v </dev/tty; echo >&2; printf '%s' "$v"; }

echo "DJI-App-Daten aus developer.dji.com (User Center > Apps) eintragen."
name="$(ask_visible 'App Name')"
app_id="$(ask_hidden 'App ID')"
app_key="$(ask_hidden 'App Key')"
app_license="$(ask_hidden 'App License')"
account="$(ask_hidden 'Developer Account')"

for v in name app_id app_key app_license account; do
  if [[ -z "${!v}" ]]; then echo "FEHLER: $v ist leer, nichts gespeichert." >&2; exit 1; fi
done

tmp="$(mktemp "$HOME/cinematic/.env.local.XXXXXX")"
{
  printf 'PSDK_APP_NAME=%s\n' "$name"
  printf 'PSDK_APP_ID=%s\n' "$app_id"
  printf 'PSDK_APP_KEY=%s\n' "$app_key"
  printf 'PSDK_APP_LICENSE=%s\n' "$app_license"
  printf 'DEVELOPER_ACCOUNT=%s\n' "$account"
} > "$tmp"
chmod 600 "$tmp"
mv "$tmp" "$target"

echo "Gespeichert in $target (nur für dich lesbar)."
echo "Längen: Name ${#name}, ID ${#app_id}, Key ${#app_key}, License ${#app_license}, Account ${#account}"
