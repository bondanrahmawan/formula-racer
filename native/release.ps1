# Build the playable Windows release with the same engine as the full-grid tests.
# Use a fresh staging project so exporting cannot overwrite source import metadata.
param([string]$Godot, [string]$Template, [switch]$Benchmark)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
if (!$Godot) { $Godot = Join-Path $root ".tools/Godot_v4.7.2-stable_win64_console.exe" }
$engine = (Get-Command $Godot).Source
if (!$Template) { $Template = Join-Path $root ".tools/templates/windows_release_x86_64.exe" }
$templatePath = (Resolve-Path -LiteralPath $Template).Path.Replace('\','/')
if (!(Test-Path -LiteralPath "$PSScriptRoot/bin/formula_wheels.dll")) {
    throw "Build the wheel extension first with native/build.ps1 -Only wheels"
}
$stage = Join-Path $root (".godot/release-" + [guid]::NewGuid().ToString("N"))
$out = Join-Path $root "build"
New-Item -ItemType Directory -Force -Path $stage,"$stage/native",$out | Out-Null
foreach ($item in "assets","src","project.godot") {
    Copy-Item -LiteralPath "$root/$item" -Destination $stage -Recurse
}
Copy-Item -LiteralPath "$PSScriptRoot/bin","$PSScriptRoot/wheel_layout.gd" -Destination "$stage/native" -Recurse
function Write-Utf8($path, $text) {
    [System.IO.File]::WriteAllText($path, $text, [System.Text.UTF8Encoding]::new($false))
}
$preset = Get-Content -LiteralPath "$root/export_presets.cfg" -Raw
if ($Benchmark) {
    # Release templates cannot run -s. Adapt only the SceneTree entry points
    # in the temporary project. Measurement and race setup stay identical.
    $out = Join-Path $out "benchmark"
    New-Item -ItemType Directory -Force -Path $out | Out-Null
    $runner = Get-Content "$root/tests/scenery_performance.gd" -Raw
    $runner = $runner.Replace('extends SceneTree', "extends Node`n@onready var root := get_tree().root`nfunc quit(code := 0) -> void:`n`tget_tree().quit(code)")
    $runner = $runner.Replace('func _initialize()', 'func _ready()').Replace('await process_frame','await get_tree().process_frame')
    Write-Utf8 "$stage/benchmark.gd" ($runner.Replace('paused = true','get_tree().paused = true'))
    $scene = Get-Content "$stage/src/race/race.tscn" -Raw
    Write-Utf8 "$stage/benchmark.tscn" ($scene.Replace('res://src/race/race.gd','res://benchmark.gd'))
    $config = Get-Content "$stage/project.godot" -Raw
    Write-Utf8 "$stage/project.godot" ($config.Replace('res://src/race/race.tscn', 'res://benchmark.tscn'))
}
Write-Utf8 "$stage/export_presets.cfg" ($preset.Replace('custom_template/release=""','custom_template/release="' + $templatePath + '"'))
& $engine --headless --path $stage --quit-after 1200 --log-file "$stage/export.log" --export-release "Windows Desktop" "$out/FormulaRacer.exe"
if ($LASTEXITCODE -or !(Test-Path "$out/FormulaRacer.exe") -or !(Test-Path "$out/formula_wheels.dll")) {
    throw "Export failed. See $stage/export.log"
}
if ((Get-FileHash "$out/formula_wheels.dll").Hash -ne (Get-FileHash "$PSScriptRoot/bin/formula_wheels.dll").Hash) {
    throw "Export did not include the current solver."
}
Write-Output "Windows release in $out"
