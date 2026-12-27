#!/bin/bash
# Importiert neue Dateien und startet die Tests: ./test.sh [name ...]
cd "$(dirname "$0")"
G=tools/godot/Godot_v4.8-stable_win64_console.exe
$G --headless --path game --import > .superpowers/import.log 2>&1
grep -E 'SCRIPT ERROR|Parse Error|crash' -A2 .superpowers/import.log
$G --headless --fixed-fps 60 --path game -s res://tests/run_tests.gd -- "$@" 2>&1 | grep -v '^Godot Engine\|^$'
exit ${PIPESTATUS[0]}
