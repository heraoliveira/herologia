#!/usr/bin/env bash
# Roda a suíte GUT em modo headless. Uso: GODOT=/caminho/para/godot ./tools/run_tests.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-godot}"

if [ ! -f "$ROOT/addons/gut/gut_cmdln.gd" ]; then
    echo "GUT não encontrado em addons/gut/. Veja docs/TESTES.md." >&2
    exit 2
fi

"$GODOT" --headless --path "$ROOT" --import
"$GODOT" --headless --path "$ROOT" -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json -gexit
