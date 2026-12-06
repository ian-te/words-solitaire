#!/usr/bin/env bash
# Makes the one key every APK is signed with, keeps a copy on this computer and stores
# it as GitHub Actions secrets with the gh CLI (gh auth login first). Run it once:
# from then on every build installs over the last and keeps the player's progress.
# Needs only openssl (no Java); on Nix it fetches it itself. Keep the backup: a new
# key means one more uninstall.
set -euo pipefail
REPO=${REPO:-$(cd "$(dirname "$0")" && gh repo view --json nameWithOwner -q .nameWithOwner 2>/dev/null || true)}
[ -n "$REPO" ] || { echo "error: could not tell the GitHub repository; run inside the clone or set REPO=owner/name" >&2; exit 1; }
DIR=${DIR:-$HOME/.wordpatience}
KS="$DIR/wordpatience-release.p12"

command -v gh >/dev/null || { echo "error: install the GitHub CLI (gh) and run: gh auth login" >&2; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "error: run: gh auth login" >&2; exit 1; }
if ! command -v openssl >/dev/null; then
  # NixOS and other Nix setups: run again in a shell that has it
  if [ -z "${WP_NIX_RETRY:-}" ] && command -v nix-shell >/dev/null; then
    export WP_NIX_RETRY=1
    exec nix-shell -p openssl --run "$(printf '%q ' "$0" "$@")"
  elif [ -z "${WP_NIX_RETRY:-}" ] && command -v nix >/dev/null; then
    export WP_NIX_RETRY=1
    exec nix --extra-experimental-features "nix-command flakes" shell nixpkgs#openssl -c "$0" "$@"
  fi
  echo "error: openssl is needed (on Nix: nix-shell -p openssl --run $0)" >&2
  exit 1
fi

mkdir -p "$DIR" && chmod 700 "$DIR"
if [ -f "$KS" ]; then
  echo "Using the existing key $KS"
  read -r -s -p "Its password: " PASS; echo
else
  PASS=$(openssl rand -hex 24)
  TMP=$(mktemp -d)
  openssl req -x509 -newkey rsa:4096 -sha256 -days 10000 -nodes \
    -keyout "$TMP/key.pem" -out "$TMP/cert.pem" -subj "/CN=Word Patience/O=Word Patience" 2>/dev/null
  openssl pkcs12 -export -inkey "$TMP/key.pem" -in "$TMP/cert.pem" -name wordpatience \
    -out "$KS" -passout "pass:$PASS"
  rm -rf "$TMP"
  printf '%s\n' "$PASS" > "$DIR/wordpatience-release.password"
  chmod 600 "$KS" "$DIR/wordpatience-release.password"
  echo "New key: $KS (password in $DIR/wordpatience-release.password). Back them up."
fi

base64 < "$KS" | tr -d '\n' | gh secret set ANDROID_KEYSTORE_BASE64 --repo "$REPO"
printf '%s' "$PASS" | gh secret set ANDROID_KEYSTORE_PASSWORD --repo "$REPO"
echo "Done. Secrets in $REPO:"
gh secret list --repo "$REPO"
