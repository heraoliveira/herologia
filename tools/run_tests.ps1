# Roda a suite GUT em modo headless.
# Uso: $env:GODOT = "C:\caminho\Godot_v4.7.2-stable_win64_console.exe"; ./tools/run_tests.ps1
$ErrorActionPreference = "Stop"
$root = Resolve-Path (Join-Path $PSScriptRoot "..")
$godot = if ($env:GODOT) { $env:GODOT } else { "godot" }

if (-not (Test-Path (Join-Path $root "addons/gut/gut_cmdln.gd"))) {
    Write-Error "GUT nao encontrado em addons/gut/. Veja docs/TESTES.md."
    exit 2
}

& $godot --headless --path $root --import
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $godot --headless --path $root -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json -gexit
exit $LASTEXITCODE
