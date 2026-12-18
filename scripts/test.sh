#!/usr/bin/env bash
# Runs the busted specs in spec/.
#
# Uses busted when it is installed. Otherwise runs scripts/lib/busted_lite.lua
# with KOReader's own LuaJIT, so no Lua install is needed.
#
# The Catalog decodes JSON with dkjson, which KOReader ships. Outside
# KOReader it is found in KOREADER_LIB/common, or in a luarocks install.
#
# Usage: scripts/test.sh [spec/some_spec.lua ...]
#
# Environment overrides:
#   KOREADER_LIB  KOReader's lib folder (default: the rocks.koreader.KOReader
#                 Flatpak's, if installed)
#   LUA           Lua interpreter for busted_lite (default: luajit on PATH,
#                 else KOReader's)

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

if [[ -z "${KOREADER_LIB:-}" ]]; then
    flatpak_lib="$HOME/.local/share/flatpak/app/rocks.koreader.KOReader/current/active/files/lib/koreader"
    system_flatpak_lib="/var/lib/flatpak/app/rocks.koreader.KOReader/current/active/files/lib/koreader"
    for candidate in "$flatpak_lib" "$system_flatpak_lib"; do
        if [[ -d "$candidate" ]]; then KOREADER_LIB="$candidate"; break; fi
    done
fi

lua_path="$repo_root/archive.koplugin/?.lua;$repo_root/spec/?.lua"
if [[ -n "${KOREADER_LIB:-}" ]]; then
    lua_path="$lua_path;$KOREADER_LIB/common/?.lua"
fi
export LUA_PATH="$lua_path;${LUA_PATH:-;}"

if [[ $# -gt 0 ]]; then
    specs=("$@")
else
    mapfile -t specs < <(find spec -name '*_spec.lua' | sort)
fi

if command -v busted >/dev/null 2>&1; then
    exec busted "${specs[@]}"
fi

lua="${LUA:-}"
if [[ -z "$lua" ]]; then
    if command -v luajit >/dev/null 2>&1; then
        lua="luajit"
    elif [[ -n "${KOREADER_LIB:-}" && -x "$KOREADER_LIB/luajit" ]]; then
        lua="$KOREADER_LIB/luajit"
    else
        echo "No busted or LuaJIT found. Install busted, or set LUA or KOREADER_LIB." >&2
        exit 1
    fi
fi

exec "$lua" scripts/lib/busted_lite.lua "${specs[@]}"
