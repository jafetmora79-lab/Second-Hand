#!/usr/bin/env bash
# Runs the named suites in tests/ at once, headless and silent, each with its own save folder.
#   bash tools/run_tests.sh smoke layout bench          (GODOT=path/to/godot_console if it isn't the default)
# Logs: build/tests/<name>.log. Exit code 1 if any suite failed.
cd "$(dirname "$0")/.." || exit 2
G="${GODOT:-C:/Users/Themo/Documents/godot43/Godot_v4.3-stable_win64_console.exe}"
OUT="build/tests"; rm -rf "$OUT"; mkdir -p "$OUT"; : > build/.gdignore
run() { mkdir -p "$OUT/home/$1"; ( APPDATA="$(cygpath -w "$PWD/$OUT/home/$1" 2>/dev/null || echo "$PWD/$OUT/home/$1")" timeout 560 "$G" --headless --audio-driver Dummy --path . -s "tests/$1.gd" > "$OUT/$1.log" 2>&1; echo $? > "$OUT/$1.done" ) & }
for t in "$@"; do run "$t"; done
wait
bad=0
for t in "$@"; do code=$(cat "$OUT/$t.done"); echo "== $t exit $code"; grep -E "^FAIL|RESULT|^FAILS|SCRIPT ERROR" "$OUT/$t.log" | head -12; [ "$code" = 0 ] || bad=1; done
exit $bad
