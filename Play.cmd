@echo off
setlocal
set "racer_engine=%~dp0.tools\Godot_v4.7.2-stable_win64.exe"
if exist "%racer_engine%" (
    start "" "%racer_engine%" --path "%~dp0."
    exit /b
)
where godot.exe >nul 2>nul
if not errorlevel 1 (
    start "" godot.exe --path "%~dp0."
    exit /b
)
echo Open project.godot in Godot 4.7.2 to play.
pause
