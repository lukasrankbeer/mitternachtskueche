#!/bin/bash
# Baut das fertige Spiel nach fertig/Mitternachtskueche. Braucht die Windows-Vorlagen in tools/vorlagen/windows.
cd "$(dirname "$0")" || exit 1
ziel=fertig/Mitternachtskueche
mkdir -p "$ziel/musik"
# Die Fassungen zum Aussuchen liegen nicht im Archiv, sie lassen sich jederzeit neu erzeugen.
[ -d game/sound/auswahl ] || python tools_src/klangwahl.py
godot=tools/godot/Godot_v4.8-stable_win64_console.exe
"$godot" --headless --path game --import > .superpowers/import.log 2>&1
"$godot" --headless --path game --export-release Windows "$(cygpath -m "$PWD")/$ziel/Mitternachtskueche.exe" > .superpowers/export.log 2>&1 || { tail -20 .superpowers/export.log; exit 1; }
grep -E '^(ERROR|WARNING)' .superpowers/export.log | sort | uniq -c | head
cp game/sound/musik/*.mp3 "$ziel/musik/"
cp game/addons/effekseer/LICENSE "$ziel/Lizenz Effekseer.txt"
"$godot" --headless --path game -s "$(cygpath -m "$PWD")/tools_src/lizenzen.gd" -- "$(cygpath -m "$PWD")/$ziel/Lizenzen Godot und Jolt.txt" > /dev/null 2>&1
[ -f tools_src/anleitung.txt ] && cp tools_src/anleitung.txt "$ziel/Anleitung.txt"
du -sh "$ziel"; ls -l "$ziel"
