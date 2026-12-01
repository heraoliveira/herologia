# Compara Forward+ e Compatibility no protótipo técnico (PD-09; protocolo em docs/TESTES.md, seção 12).
# Uso: ./tools/benchmark_renderers.ps1 [-Godot "C:\Godot\Godot_v4.7.2-stable_win64_console.exe"]
# Cada renderizador roda cerca de 50 segundos numa janela de 1920 x 1080. Não mexa no mouse durante a medição.
param(
    [string]$Godot = $(if ($env:GODOT) { $env:GODOT } else { "C:\Godot\Godot_v4.7.2-stable_win64_console.exe" })
)
$ErrorActionPreference = "Stop"
$root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$out = Join-Path $root "tests\results"
New-Item -ItemType Directory -Force -Path $out | Out-Null

& $Godot --headless --path $root --import | Out-Null

$runs = @(
    @{ Method = "forward_plus"; Driver = "vulkan" },
    @{ Method = "gl_compatibility"; Driver = "opengl3" }
)
foreach ($run in $runs) {
    $file = Join-Path $out ("benchmark_{0}.json" -f $run.Method)
    if (Test-Path $file) { Remove-Item $file }
    Write-Host ("Medindo {0}..." -f $run.Method)
    & $Godot --path $root --rendering-method $run.Method --rendering-driver $run.Driver --resolution 1920x1080 -- ("--benchmark={0}" -f $file) | Out-Null
}

$rows = foreach ($run in $runs) {
    $file = Join-Path $out ("benchmark_{0}.json" -f $run.Method)
    if (-not (Test-Path $file)) { Write-Warning ("Sem resultado para {0}" -f $run.Method); continue }
    $data = Get-Content $file -Raw | ConvertFrom-Json
    foreach ($step in $data.steps) {
        [pscustomobject]@{
            Renderizador = $data.rendering_method
            Placa = $data.adapter
            Luzes = $step.lights
            "Media (ms)" = [math]::Round($step.avg_ms, 2)
            "P95 (ms)" = [math]::Round($step.p95_ms, 2)
            "Pior (ms)" = [math]::Round($step.max_ms, 2)
            "Memoria (MB)" = [math]::Round($step.video_mem_mb, 1)
        }
    }
}
$rows | Format-Table -AutoSize
Write-Host ("Resultados em {0}" -f $out)
