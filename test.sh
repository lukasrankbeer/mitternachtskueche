#!/bin/bash
# Importiert neue Dateien und startet jede Testdatei als eigenen Prozess (höchstens 6 zugleich).
# ./test.sh [name ...]
cd "$(dirname "$0")"
mkdir -p .superpowers/tests
# Die Fassungen zum Aussuchen liegen nicht im Archiv, sie lassen sich jederzeit neu erzeugen.
[ -d game/sound/auswahl ] || python tools_src/klangwahl.py
tools/godot/Godot_v4.8-stable_win64_console.exe --headless --path game --import > .superpowers/import.log 2>&1 || echo "Import fehlgeschlagen"
[ $# -gt 0 ] || set -- $(ls game/tests/test_*.gd | sed 's#.*/test_##; s#\.gd##' | grep -v '^case$')
# Die langsamsten zuerst, damit am Ende keiner allein nachläuft.
set -- $(for n in durchspielen vorratsschrank room raetsel; do printf '%s\n' "$@" | grep -x "$n"; done; printf '%s\n' "$@" | grep -vxE 'durchspielen|vorratsschrank|room|raetsel')
printf '%s\n' "$@" | xargs -P 6 -I{} sh -c 'tools/godot/Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -s res://tests/run_tests.gd -- {} > .superpowers/tests/{}.log 2>&1'
result=$?
sum=0
for n in "$@"; do
  log=.superpowers/tests/$n.log
  echo "$n: $(grep -E '^(OK|FAIL|[0-9]+ bestanden)' $log | cut -c1-600)"
  grep -E '^(ERROR|WARNING)' $log | sort | uniq -c | head -5
  sum=$((sum + $(awk '/^OK /{print $2}' $log | grep . || echo 0)))
done
[ $result -eq 0 ] && echo "ALLES OK: $sum Tests"
exit $result
