# Build the Windows x64 Godot 4.7 extensions with MSYS2 UCRT64 g++: the wheel solver and the
# replay video writer. -Only builds one of them.
param([string]$Godot, [string]$Compiler = "g++", [ValidateSet("all","wheels","video")][string]$Only = "all")
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
if (!$Godot) { $Godot = Join-Path $root ".tools/Godot_v4.7.2-stable_win64_console.exe" }
$engine = (Get-Command $Godot).Source
$work = Join-Path $root ".godot/wheel_headers"
$Compiler = (Get-Command $Compiler -ErrorAction Stop).Source
$zig = (Split-Path -Leaf $Compiler) -eq "zig.exe"
if ($zig -and $Only -ne "wheels") { throw "Use -Only wheels with Zig" }
$bin = Join-Path $PSScriptRoot "bin"
New-Item -ItemType Directory -Force -Path $work,$bin | Out-Null
Push-Location $work
try {
    & $engine --headless --quit-after 2 --dump-gdextension-interface --log-file "$work/header.log"
    if ($LASTEXITCODE) { throw "Godot interface generation failed" }
    if ($Only -ne "video") {
        $layout = Get-Content -Raw -LiteralPath "$PSScriptRoot/wheel_layout.gd"
        $header = foreach ($name in "Suspension","Tyre","Traffic","Scan","GridProjection","WheelRays","Corner","TrackFrame") {
            if ($layout -notmatch "(?s)enum $name\s*(\{[^}]+\})") { throw "Missing $name layout" }
            "namespace $name { enum Field $($Matches[1].Replace('Traffic.CAPACITY','Traffic::CAPACITY')); }"
        }
        Set-Content -Encoding Ascii -Path layout.hpp -Value (@("#pragma once") + $header)
        $flags = if ($zig) { "c++", "-target", "x86_64-windows-gnu" } else { "-static" }
        & $Compiler @flags -std=c++17 -O3 -ffp-contract=off -fno-fast-math -Wall -Wextra -shared -s -I. "$PSScriptRoot/extension.cpp" -o "$bin/formula_wheels.dll"
        if ($LASTEXITCODE) { throw "Wheel extension compilation failed" }
        Copy-Item "$PSScriptRoot/wheels.gdextension.in" "$bin/wheels.gdextension" -Force
    }
    if ($Only -ne "wheels") {
        & $Compiler -std=c++17 -O3 -Wall -Wextra -shared -static -s -I. "$PSScriptRoot/video.cpp" -o "$bin/formula_video.dll" -lole32 -luuid -lmfuuid -lopengl32
        if ($LASTEXITCODE) { throw "Video extension compilation failed" }
        Copy-Item "$PSScriptRoot/video.gdextension.in" "$bin/video.gdextension" -Force
    }
} finally {
    Pop-Location
}
