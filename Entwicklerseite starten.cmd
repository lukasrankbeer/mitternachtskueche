@echo off
cd /d "%~dp0"
set SDL_JOYSTICK_HIDAPI_COMBINE_JOY_CONS=0
start "" "tools\godot\Godot_v4.8-stable_win64.exe" --path game res://dev/start.tscn
