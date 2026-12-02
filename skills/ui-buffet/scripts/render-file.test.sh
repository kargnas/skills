#!/usr/bin/env bash
# Self-check for render-file.mjs: a fragment comes out as a framed, standalone
# page without the server's connection status, a full document keeps its markup,
# local assets go into the page, a second run never overwrites the first file,
# and the output folder keeps itself out of the project's commits.
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
fail() { echo "render-file.test.sh: $1" >&2; exit 1; }
render() { node "$SCRIPT_DIR/render-file.mjs" "$1" --project-dir "$TMP/project"; }
mode() { node -e 'process.stdout.write((require("fs").statSync(process.argv[1]).mode & 0o777).toString(8))' "$1"; }
OUT_DIR="$TMP/project/.agents/ai-tasks/ui-buffet"

printf '<title>Duo finder</title>\n<div class="cards"><div class="card" data-choice="a" onclick="toggleSelect(this)">A</div></div>\n' > "$TMP/concepts.html"
out=$(render "$TMP/concepts.html")
[ "$out" = "$OUT_DIR/concepts.html" ] || fail "unexpected path: $out"
page=$(cat "$out")
[[ "$page" == *'<div class="card" data-choice="a"'* ]] || fail "fragment missing"
[[ "$page" == *'window.toggleSelect'* ]] || fail "selection script missing"
[[ "$page" != *'class="status"'* ]] || fail "server status line left in"
[[ "$page" != *'<!-- CONTENT -->'* ]] || fail "frame marker left in"
[ "$(cat "$OUT_DIR/.gitignore")" = '*' ] || fail ".gitignore missing"
[ "$(mode "$OUT_DIR")" = 700 ] || fail "output folder is not owner-only"
[ "$(mode "$out")" = 600 ] || fail "output file is not owner-only"

# Another session with the same file name gets a new path; the first path keeps its concepts.
printf '<div class="card" data-choice="b">B</div>\n' > "$TMP/concepts.html"
second=$(render "$TMP/concepts.html")
[ "$second" = "$OUT_DIR/concepts-2.html" ] || fail "second run did not get a new path: $second"
[[ "$(cat "$out")" == *'data-choice="a"'* ]] || fail "second run overwrote the first file"
[[ "$(cat "$second")" == *'data-choice="b"'* ]] || fail "second file is missing its concepts"
[ "$(mode "$second")" = 600 ] || fail "second file is not owner-only"

# A full document keeps its markup and still gets the selection script, so its cards do not throw on click.
printf '<!DOCTYPE html><html><body><div class="card" onclick="toggleSelect(this)">full</div></body></html>\n' > "$TMP/full.html"
page=$(cat "$(render "$TMP/full.html")")
[[ "$page" == '<!DOCTYPE html><html><body><div class="card" onclick="toggleSelect(this)">full</div>'* ]] || fail "full document markup changed"
[[ "$page" == *'window.toggleSelect'*'</body></html>'* ]] || fail "selection script missing before </body>"

# Local images and fonts go into the page; remote and in-page references stay as they are.
printf 'PNG' > "$TMP/hero.png"
printf 'PNG2' > "$TMP/hero@2x.png"
printf 'FONT' > "$TMP/brand.woff2"
printf '<style>@font-face{font-family:B;src:url("brand.woff2")}</style><img src="hero.png"><img srcset="hero.png 1x,\n hero@2x.png 2x"><img src="https://example.com/x.png"><svg><rect fill="url(#g)"/></svg>\n' > "$TMP/assets.html"
page=$(cat "$(render "$TMP/assets.html")")
png=$(printf PNG | base64)
[[ "$page" == *"src=\"data:image/png;base64,$png\""* ]] || fail "image not embedded"
[[ "$page" == *"srcset=\"data:image/png;base64,$png 1x,"$'\n'" data:image/png;base64,$(printf PNG2 | base64) 2x\""* ]] || fail "srcset not embedded"
[[ "$page" == *"url(\"data:font/woff2;base64,$(printf FONT | base64)\")"* ]] || fail "font not embedded"
[[ "$page" == *'src="https://example.com/x.png"'* && "$page" == *'url(#g)'* ]] || fail "remote or in-page reference changed"

# A reference with no file, such as a server-mode /files/ path, stops the build.
printf '<img src="/files/hero.png">\n' > "$TMP/broken.html"
if render "$TMP/broken.html" 2>/dev/null; then fail "missing asset accepted"; fi
[ ! -e "$OUT_DIR/broken.html" ] || fail "file built despite a missing asset"
echo "render-file.test.sh: ok"
