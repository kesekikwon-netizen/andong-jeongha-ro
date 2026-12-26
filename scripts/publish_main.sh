#!/usr/bin/env bash
# Publishes local `main` to the PUBLIC repository as one commit on top of origin/main.
# The local history holds road view captures and private notes, so `git push origin main` must not be used:
# only a filtered tree goes out. Never forces. Usage: scripts/publish_main.sh "message" [--push]
set -euo pipefail
msg="$1"
git fetch -q origin
export GIT_INDEX_FILE; GIT_INDEX_FILE="$(mktemp -u)"
idx="$GIT_INDEX_FILE"; trap 'rm -f "$idx"' EXIT
git read-tree main
git ls-files -z 'data/**/*.webp' 'data/**/*.jpg' 'data/**/*.jpeg' 'data/**/*.png' \
	docs/HANDOVER.md data/observations/roadview_full_audit.json scripts/audit/road_coverage.py |
	xargs -0 -r git update-index --force-remove --
# phone numbers read off signs stay local
git grep --cached -lIE '0(10|54|70|2)[-. ][0-9]{3,4}[-. ][0-9]{4}' -- data docs scripts | while IFS= read -r f; do
	blob="$(git show ":$f" | sed -E 's/0(10|54|70|2)[-. ][0-9]{3,4}[-. ][0-9]{4}/0\1-****-****/g' | git hash-object -w --stdin)"
	git update-index --cacheinfo "100644,$blob,$f"
done
tree="$(git write-tree)"
if git ls-tree -r --name-only "$tree" data | grep -iE '\.(webp|jpe?g|png)$'; then echo "photo left, stop"; exit 1; fi
# identity already public on origin/main
export GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL
GIT_AUTHOR_NAME="$(git log -1 --format=%an origin/main)"; GIT_AUTHOR_EMAIL="$(git log -1 --format=%ae origin/main)"
GIT_COMMITTER_NAME="$GIT_AUTHOR_NAME"; GIT_COMMITTER_EMAIL="$GIT_AUTHOR_EMAIL"
commit="$(printf '%s\n\nCo-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>\n' "$msg" | git commit-tree "$tree" -p origin/main)"
unset GIT_INDEX_FILE
echo "commit $commit"; git diff --shortstat origin/main "$commit"
# The repository belongs to another signed-in gh account than the active one: use it for this push only.
if [ "${2:-}" = "--push" ]; then
	owner="$(git remote get-url origin | sed -E 's#.*github.com[:/]([^/]+)/.*#\1#')"
	export GH_OWNER="$owner"
	git -c credential.helper= \
		-c credential.helper='!f() { echo "username=$GH_OWNER"; echo "password=$(gh auth token --user "$GH_OWNER")"; }; f' \
		push origin "$commit:refs/heads/main"
fi
