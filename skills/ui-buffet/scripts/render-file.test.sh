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

mode() { node -e 'process.stdout.write((require("fs").statSync(process.argv[1]).mode & 0o777).toString(8))' "$1"; }
[ "$(mode "$TMP/project/.agents/ai-tasks/ui-buffet")" = 700 ] || fail "output folder is not owner-only"
[ "$(mode "$out")" = 600 ] || fail "output file is not owner-only"

# A full document keeps its markup and still gets the selection script, so its cards do not throw on click.
# The output already exists with a readable mode here, as after an earlier run; it must become owner-only too.
printf '<!DOCTYPE html><html><body><div class="card" onclick="toggleSelect(this)">full</div></body></html>\n' > "$TMP/full.html"
dest="$TMP/project/.agents/ai-tasks/ui-buffet/full.html"
: > "$dest" && chmod 644 "$dest"
out=$(node "$SCRIPT_DIR/render-file.mjs" "$TMP/full.html" --project-dir "$TMP/project")
page=$(cat "$out")
[[ "$page" == '<!DOCTYPE html><html><body><div class="card" onclick="toggleSelect(this)">full</div>'* ]] || fail "full document markup changed"
[[ "$page" == *'window.toggleSelect'*'</body></html>'* ]] || fail "selection script missing before </body>"
[ "$(mode "$out")" = 600 ] || fail "existing output file kept its readable mode"
echo "render-file.test.sh: ok"
