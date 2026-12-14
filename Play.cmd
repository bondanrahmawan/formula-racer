@echo off
setlocal
set "racer_root=%~dp0."
set "racer_script=%~f0"
set "racer_engine=%~dp0.tools\Godot_v4.7.2-stable_win64.exe"
if not exist "%racer_engine%" (
    where godot.exe >nul 2>nul
    if errorlevel 1 (
        echo Open project.godot in Godot 4.7.2 to play.
        pause
        exit /b
    )
    set "racer_engine=godot.exe"
)
rem Started this way, Godot loads images, sounds and fonts only from .godot\imported,
rem which only the editor, an export or an import run fills. .godot is not in git,
rem so a fresh clone or a pull that adds or changes such a file needs an import run first.
powershell -NoProfile -ExecutionPolicy Bypass -Command "iex ((Get-Content -LiteralPath $env:racer_script -Raw) -split ('#import' + '-check#'))[1]"
if errorlevel 1 (
    echo Preparing new game files...
    start "" /wait /b "%racer_engine%" --headless --path "%racer_root%" --import
)
start "" "%racer_engine%" --path "%racer_root%"
exit /b

#import-check#
# Exits 1 when Godot's import cache is missing or older than a source file, so Play.cmd
# runs an import first. Follows Godot's own rules: folders starting with a dot or
# holding .gdignore are skipped, and an import is current when every file in its
# dest_files exists and the source still matches source_md5 in the import record.
$root = $env:racer_root
$importable = '.png', '.jpg', '.jpeg', '.webp', '.bmp', '.tga', '.svg', '.exr', '.hdr', '.ogg', '.wav', '.mp3', '.ttf', '.otf', '.woff', '.woff2', '.glb', '.gltf', '.obj', '.fbx', '.blend'
function Find-ProjectFiles($dir) {
    foreach ($item in Get-ChildItem -LiteralPath $dir -Force) {
        if ($item.PSIsContainer) {
            if (-not $item.Name.StartsWith('.') -and -not (Test-Path -LiteralPath (Join-Path $item.FullName '.gdignore'))) {
                Find-ProjectFiles $item.FullName
            }
        } else {
            $item
        }
    }
}
foreach ($file in Find-ProjectFiles $root) {
    if ($importable -contains $file.Extension.ToLower()) {
        if (-not (Test-Path -LiteralPath ($file.FullName + '.import'))) { exit 1 }
        continue
    }
    if ($file.Extension -ne '.import') { continue }
    $line = [regex]::Match((Get-Content -LiteralPath $file.FullName -Raw), '(?m)^dest_files=(.*)$').Groups[1].Value
    foreach ($dest in [regex]::Matches($line, 'res://([^"]+)')) {
        if (-not (Test-Path -LiteralPath (Join-Path $root $dest.Groups[1].Value))) { exit 1 }
    }
    $base = [regex]::Match($line, 'res://([^"]+-[0-9a-f]{32})').Groups[1].Value
    if (-not $base) { continue }
    $record = Join-Path $root ($base + '.md5')
    if (-not (Test-Path -LiteralPath $record)) { exit 1 }
    $saved = [regex]::Match((Get-Content -LiteralPath $record -Raw), 'source_md5="([0-9a-f]+)"').Groups[1].Value
    $source = $file.FullName.Substring(0, $file.FullName.Length - '.import'.Length)
    if ((Get-FileHash -LiteralPath $source -Algorithm MD5).Hash.ToLower() -ne $saved) { exit 1 }
}
exit 0
