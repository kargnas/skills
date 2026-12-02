#!/usr/bin/env bash
# Self-check for render-file.mjs: a fragment comes out as a framed, standalone
# page without the server's connection status, a full document comes out
# unchanged, and the output folder keeps itself out of the project's commits.
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
fail() { echo "render-file.test.sh: $1" >&2; exit 1; }

printf '<title>Duo finder</title>\n<div class="cards"><div class="card" data-choice="a" onclick="toggleSelect(this)">A</div></div>\n' > "$TMP/concepts.html"
out=$(node "$SCRIPT_DIR/render-file.mjs" "$TMP/concepts.html" --project-dir "$TMP/project")
[ "$out" = "$TMP/project/.agents/ai-tasks/ui-buffet/concepts.html" ] || fail "unexpected path: $out"
page=$(cat "$out")
[[ "$page" == *'<div class="card" data-choice="a"'* ]] || fail "fragment missing"
[[ "$page" == *'window.toggleSelect'* ]] || fail "selection script missing"
[[ "$page" != *'class="status"'* ]] || fail "server status line left in"
[[ "$page" != *'<!-- CONTENT -->'* ]] || fail "frame marker left in"
[ "$(cat "$TMP/project/.agents/ai-tasks/ui-buffet/.gitignore")" = '*' ] || fail ".gitignore missing"

printf '<!DOCTYPE html><html><body>full</body></html>\n' > "$TMP/full.html"
out=$(node "$SCRIPT_DIR/render-file.mjs" "$TMP/full.html" --project-dir "$TMP/project")
cmp -s "$TMP/full.html" "$out" || fail "full document changed"
echo "render-file.test.sh: ok"
