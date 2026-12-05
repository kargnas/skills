#!/usr/bin/env bash
# Self-check for join-drafts.mjs: it publishes the joined page into screen_dir only when every
# requested draft exists, closes every div, style, and script tag it opens, and names its own card;
# otherwise it names each problem and publishes nothing. Cards follow the order given, so c10
# lands after c9, and a page name that screen_dir already holds is refused.
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

fail() { echo "join-drafts.test.sh: $1" >&2; exit 1; }
D="$TMP/drafts"
S="$TMP/content"
mkdir -p "$D" "$S"
printf '<h2>Q1</h2>\n<div class="cards">\n' > "$D/head.html"
printf '</div>\n' > "$D/tail.html"
card() {
  printf '<div class="card" data-choice="c%s"><div class="card-image"></div></div>\n<style>.c%s-root {}</style>\n<script>(() => {})();</script>\n' "$1" "$1" > "$D/c$1.html"
}
publish() { node "$SCRIPT_DIR/join-drafts.mjs" "$S" concepts.html "$@" > "$TMP/out" 2>&1; }
rejects() {
  local expected=$1
  shift
  if publish "$@"; then fail "published despite: $expected"; fi
  grep -qF "$expected" "$TMP/out" || fail "expected '$expected', got: $(cat "$TMP/out")"
  [ ! -e "$S/concepts.html" ] || fail "a page reached screen_dir after: $expected"
}

for n in 1 2 9 10; do card "$n"; done
printf '<div class="card" data-choice="c3"><div class="card-image">\n<style></style>\n<script></script>\n' > "$D/c3.html"
cp "$D/c1.html" "$D/c5.html"

rejects 'c3.html: 2 <div> opened, 0 closed' 1 2 3
rejects 'c4.html: missing' 1 2 4
rejects 'c5.html: needs exactly one data-choice="c5"' 1 5

publish 1 2 9 10 || fail "valid drafts rejected: $(cat "$TMP/out")"
order=$(grep -o 'data-choice="c[0-9]*"' "$S/concepts.html" | tr '\n' ' ')
[ "$order" = 'data-choice="c1" data-choice="c2" data-choice="c9" data-choice="c10" ' ] || fail "cards out of order: $order"
[ ! -e "$D/concepts.html" ] || fail "the joined page stayed in drafts"

before=$(cat "$S/concepts.html")
if publish 1 2; then fail "reused the name of a screen that was already shown"; fi
grep -qF 'already exists' "$TMP/out" || fail "reused name not reported: $(cat "$TMP/out")"
[ "$(cat "$S/concepts.html")" = "$before" ] || fail "the earlier screen changed"

echo "join-drafts.test.sh: ok"
