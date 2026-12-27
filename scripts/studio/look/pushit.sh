# ff integ to director and push changed files, only when Studio is in Edit mode
PY="$LOCALAPPDATA/Programs/Python/Python313/python.exe"; cd "$(dirname "$0")"
timeout 15 "$PY" mcp.py call get_studio_state park.json | grep -q 'Mode: Edit' || { echo NOT-EDIT; exit 1; }
cd ~/Documents/ro/.worktrees/integ && git merge -q --ff-only scene1/director && sleep 4 && "$PY" -X utf8 scripts/studio_sync.py --push --changed --build-mode none 2>&1 | grep FAILS || echo "nothing new to push"
