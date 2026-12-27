# push + full build (about 2 min) + clear undo history + save the place. Log: %TEMP%/ro_build.log
HERE="$(cd "$(dirname "$0")" && pwd)"; LOG="$(cygpath -u "$TEMP")/ro_build.log"; PY="$LOCALAPPDATA/Programs/Python/Python313/python.exe"
bash "$HERE/pushit.sh" || exit 1
cd ~/Documents/ro/.worktrees/integ && "$PY" -X utf8 scripts/studio_sync.py --push --changed --build --build-mode full > "$LOG" 2>&1 < /dev/null
cd "$HERE"; grep -o '"landmarks":[0-9]*\|"baseParts":[0-9]*\|FAILS.*\|rror.*\|landmarks: .*' "$LOG" | cut -c1-400 | head -5
"$PY" -X utf8 qx.py Edit mem.lua 60
"$PY" mcp.py call save_place save.json | grep -o '"version":[0-9]*'
