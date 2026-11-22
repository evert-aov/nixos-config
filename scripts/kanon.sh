#!/usr/bin/env bash
# Global launcher for kanon (cli-agent) managed by ~/nixos-configuration/home.nix
# Preserves caller's current working directory ($PWD) so kanon operates on whatever project you invoke it from.
set -euo pipefail

KANON_PROJECT="/mnt/datos/personal_projects/cli-agent"
KANON_BIN="${KANON_PROJECT}/.venv/bin/kanon"

if [[ -x "$KANON_BIN" ]]; then
  exec "$KANON_BIN" "$@"
elif command -v uv >/dev/null 2>&1; then
  exec uv run --project "$KANON_PROJECT" kanon "$@"
else
  echo "Error: kanon environment not found at ${KANON_PROJECT}" >&2
  exit 1
fi
