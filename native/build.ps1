# Build the Windows x64 Godot 4.7 extension with MSYS2 UCRT64 g++.
param([string]$Godot, [string]$Compiler = "g++")
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
if (!$Godot) { $Godot = Join-Path $root ".tools/Godot_v4.7.2-stable_win64_console.exe" }
$engine = (Get-Command $Godot).Source
$work = Join-Path $root ".godot/wheel_headers"
$bin = Join-Path $PSScriptRoot "bin"
New-Item -ItemType Directory -Force -Path $work,$bin | Out-Null
Push-Location $work
try {
    & $engine --headless --quit-after 2 --dump-gdextension-interface --log-file "$work/header.log"
    if ($LASTEXITCODE) { throw "Godot interface generation failed" }
    $layout = Get-Content -Raw -LiteralPath "$PSScriptRoot/wheel_layout.gd"
    $header = foreach ($name in "Suspension","Tyre") {
        if ($layout -notmatch "(?s)enum $name\s*(\{[^}]+\})") { throw "Missing $name layout" }
        "namespace $name { enum Field $($Matches[1]); }"
    }
    Set-Content -Encoding Ascii -Path layout.hpp -Value $header
    & $Compiler -std=c++17 -O3 -ffp-contract=off -fno-fast-math -Wall -Wextra -shared -static -s -I. "$PSScriptRoot/extension.cpp" -o "$bin/formula_wheels.dll"
    if ($LASTEXITCODE) { throw "Wheel extension compilation failed" }
    Copy-Item "$PSScriptRoot/wheels.gdextension.in" "$bin/wheels.gdextension" -Force
} finally {
    Pop-Location
}
