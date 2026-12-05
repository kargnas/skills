#!/usr/bin/env bash
# Self-check for join-drafts.mjs: it publishes the joined page into screen_dir only when every
# requested draft exists, closes its div, style, and script tags in order, and holds its own
# card with a card-image and a card-body; otherwise it names each problem and publishes nothing.
# Markup inside a script does not count as tags. Cards follow the order given, so c10 lands
# after c9, and a page name that screen_dir already holds is refused.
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
  printf '<div class="card selected" data-choice="c%s" onclick="toggleSelect(this, event)"><div class="card-image"><!-- <div> --></div><div class="card-body"></div></div>\n<style>.c%s-root {}</style>\n<script>(() => { const html = "<div>"; })();</script>\n' "$1" "$1" > "$D/c$1.html"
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
printf '<div class="card" data-choice="c3"><div class="card-image"><div class="card-body">\n' > "$D/c3.html"
cp "$D/c1.html" "$D/c5.html"
: > "$D/c6.html"
printf '<div class="card" data-choice="c7"><div class="card-image"><style></div></style></div><div class="card-body"></div>\n' > "$D/c7.html"
printf '<div class="card" data-choice="c8"><div class="card-image"></div><div class="card-body"></div></div></div>\n' > "$D/c8.html"
printf '<span data-choice="c11"><div class="card-image"></div><div class="card-body"></div></span>\n' > "$D/c11.html"
printf '<div class="card" data-choice="c12"><div class="card-image"></div></div>\n' > "$D/c12.html"

rejects 'c3.html: 3 <div> never closed' 1 2 3
rejects 'c4.html: missing' 1 2 4
rejects 'c5.html: needs exactly one <div class="card" data-choice="c5">' 1 5
rejects 'c6.html: needs exactly one <div class="card" data-choice="c6">' 1 6
rejects 'c7.html: 1 <div> never closed' 1 7
rejects 'c8.html: </div> closes a tag outside the card' 1 8
rejects 'c11.html: needs exactly one <div class="card" data-choice="c11">' 1 11
rejects 'c12.html: needs a card-body' 1 12

publish 1 2 9 10 || fail "valid drafts rejected: $(cat "$TMP/out")"
order=$(grep -o 'data-choice="c[0-9]*"' "$S/concepts.html" | tr '\n' ' ')
[ "$order" = 'data-choice="c1" data-choice="c2" data-choice="c9" data-choice="c10" ' ] || fail "cards out of order: $order"
[ ! -e "$D/concepts.html" ] || fail "the joined page stayed in drafts"

before=$(cat "$S/concepts.html")
if publish 1 2; then fail "reused the name of a screen that was already shown"; fi
grep -qF 'already exists' "$TMP/out" || fail "reused name not reported: $(cat "$TMP/out")"
[ "$(cat "$S/concepts.html")" = "$before" ] || fail "the earlier screen changed"

echo "join-drafts.test.sh: ok"
