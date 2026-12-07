@echo off
setlocal
pushd "%~dp0..\.."
if not exist ".tools\cloudflared.exe" (
    echo cloudflared.exe is missing from .tools. Download cloudflared-windows-amd64.exe from
    echo https://github.com/cloudflare/cloudflared/releases and save it there as cloudflared.exe.
    pause
    popd
    exit /b 1
)
start "Probe server" ".tools\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --script res://prototypes/net-probe/probe.gd -- server 8787
echo Starting the tunnel. Send testers the https://....trycloudflare.com address printed below.
".tools\cloudflared.exe" tunnel --no-autoupdate --url http://localhost:8787
popd
