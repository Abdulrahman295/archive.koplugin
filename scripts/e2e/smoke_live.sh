#!/usr/bin/env bash
# Runs scripts/e2e/smoke_live.lua inside the KOReader Flatpak's runtime, so the
# plugin's real Transport (KOReader's HTTP stack, TLS, redirects) is used.
set -euo pipefail
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
mkdir -p "$repo_root/build"
work_dir="$(mktemp -d "$repo_root/build/tmp.XXXXXX")"
trap 'rm -rf "$work_dir"' EXIT
flatpak run --command=sh rocks.koreader.KOReader -c \
    "cd /app/lib/koreader && SDL_VIDEODRIVER=dummy ./luajit '$repo_root/scripts/e2e/smoke_live.lua' '$repo_root/archive.koplugin' '$work_dir'"
