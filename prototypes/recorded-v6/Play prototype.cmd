@echo off
setlocal
pushd "%~dp0..\.."
".tools\Godot_v4.7.2-stable_win64.exe" --path . --script res://prototypes/recorded-v6/prototype.gd
popd
