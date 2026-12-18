#!/usr/bin/env bash
# Syntax-checks every Lua file in the plugin, specs and scripts.
set -euo pipefail
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"
lua="${LUA:-$(command -v luajit || echo "$HOME/.local/share/flatpak/app/rocks.koreader.KOReader/current/active/files/lib/koreader/luajit")}"
mapfile -t files < <(find archive.koplugin spec scripts -name '*.lua' | sort)
"$lua" scripts/lib/check_syntax.lua "${files[@]}"
