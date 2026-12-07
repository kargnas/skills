#!/usr/bin/env bash
# Self-check for join-drafts.mjs: it publishes the joined page into screen_dir only when every
# requested draft exists, closes its div, style, and script tags in order, holds one card root with one
# data-choice, a card-image and a card-body, and keeps its CSS, scripts, inline handlers, and page-level
# resources inside that card; otherwise it names each problem and publishes nothing. Markup inside a
# script does not count as tags. Cards follow the order given, so c10 lands after c9, and a page name
# that screen_dir already holds is refused, as are bad arguments.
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
  local n=$1
  printf '<div class="card selected" data-choice="c%s" onclick="toggleSelect(this, event)"><div class="card-image"><!-- <div> --></div><div class="card-body"></div></div>\n' "$n" > "$D/c$n.html"
  printf '<style>.c%s-root {} .c%s-root button, .c%s-tab:hover {} @media (max-width: 400px) { .c%s-root {} } @keyframes c%s-pulse { from {} 50%% {} }</style>\n' "$n" "$n" "$n" "$n" "$n" >> "$D/c$n.html"
  printf '<script>(() => { const root = document.querySelector(".c%s-root"); const tag = "p"; root.append(document.createElement(tag), document.createTextNode(tag)); root.querySelector("li").parentElement.dataset.x = "1"; root.querySelector("li").closest("[data-act]"); const html = "<div>"; })();</script>\n' "$n" >> "$D/c$n.html"
}
isolated() { card "$1"; printf '%s\n' "$2" >> "$D/c$1.html"; }
publish() { node "$SCRIPT_DIR/join-drafts.mjs" "$S" concepts.html "$@" > "$TMP/out" 2>&1; }
refuses() {
  local status=$1 expected=$2 code=0
  shift 2
  node "$SCRIPT_DIR/join-drafts.mjs" "$S" "$@" > "$TMP/out" 2>&1 || code=$?
  [ "$code" -eq "$status" ] || fail "expected exit $status for '$expected', got $code: $(cat "$TMP/out")"
  grep -qF "$expected" "$TMP/out" || fail "expected '$expected', got: $(cat "$TMP/out")"
  [ -z "$(ls -A "$S")" ] || fail "a page reached screen_dir after: $expected"
}
rejects() { local expected=$1; shift; refuses 1 "$expected" concepts.html "$@"; }

for n in 1 2 9 10; do card "$n"; done
printf '<div class="card" data-choice="c3"><div class="card-image"><div class="card-body">\n' > "$D/c3.html"
cp "$D/c1.html" "$D/c5.html"
: > "$D/c6.html"
printf '<div class="card" data-choice="c7"><div class="card-image"><style></div></style></div><div class="card-body"></div>\n' > "$D/c7.html"
printf '<div class="card" data-choice="c8"><div class="card-image"></div><div class="card-body"></div></div></div>\n' > "$D/c8.html"
printf '<span data-choice="c11"><div class="card-image"></div><div class="card-body"></div></span>\n' > "$D/c11.html"
printf '<span class="card" data-choice="c32" onclick="toggleSelect(this, event)"><div class="card-image"></div><div class="card-body"></div></span>\n' > "$D/c32.html"
printf '<div class="card" data-choice="c12"><div class="card-image"></div></div>\n' > "$D/c12.html"
printf '<div class="card" data-choice="c26" onclick="toggleSelect(this)"><div class="card-image"></div><div class="card-body"></div></div>\n' > "$D/c26.html"
printf '<div class="card" data-choice="c27" onclick="toggleSelect(this, event)"><div class="card-image"></div><div class="card-body"></div><div class="card" data-choice="c3"><div class="card-image"></div><div class="card-body"></div></div></div>\n' > "$D/c27.html"
printf '<div class="card" data-choice="c28" onclick="toggleSelect(this, event)"><div class="card-image"></div><div class="card-body"></div><div data-choice="c3"></div></div>\n' > "$D/c28.html"
printf '<div class="card" data-choice="c4" onclick="toggleSelect(this, event)"><div class="card-image"></div><div class="card-body"></div></div>\n' > "$D/c29.html"
printf '<div class="card" data-choice="c30" onclick="toggleSelect(this, event)"><div class="card-image"></div><div class="card-body"></div><div class="card"></div></div>\n' > "$D/c30.html"
printf '<div class="card" onclick="toggleSelect(this, event)"><div class="card-image"></div><div class="card-body"></div></div>\n' > "$D/c31.html"
card 33
printf "<script>const sample = '<div class=\"card\" data-choice=\"c3\">';</script>\n" >> "$D/c33.html"
isolated 34 "<div onclick=\"document.querySelectorAll('.card')\">x</div>"
isolated 35 "<div onclick=\"this.parentElement.parentElement.querySelectorAll('.card')\">x</div>"
isolated 36 '<link rel="stylesheet" href="https://example.com/x.css">'
isolated 37 '<style>@import url("https://example.com/x.css");</style>'
isolated 38 '<div onmouseover=document.body.remove()>x</div>'
isolated 39 '<div onclick=showHelp()>x</div>'
printf '<div class="card" data-choice="c40" onclick="toggleSelect(this, event)"><div class="tokens c40-root"></div></div><div class="card-image"></div><div class="card-body"></div>\n' > "$D/c40.html"

isolated 13 '<style>.card { color: red }</style>'
isolated 14 '<style>.c14-root a, button {}</style>'
isolated 15 "<script>document.querySelectorAll('.card').forEach((card) => card.remove());</script>"
isolated 16 "<script>document.querySelector('.c16-root, .card');</script>"
isolated 17 '<script>document.addEventListener("keydown", () => {});</script>'
isolated 18 '<!DOCTYPE html>'
isolated 19 '<script src="https://example.com/x.js"></script>'
isolated 20 "<script>const d = document; d.querySelectorAll('.card');</script>"
isolated 21 "<script>document['querySelectorAll']('.card');</script>"
isolated 22 '<script>document.body.append("x");</script>'
isolated 23 "<script>const root = document.querySelector('.c23-root'); root.parentElement.parentElement.querySelectorAll('.card');</script>"
isolated 24 "<script>const root = document.querySelector('.c24-root'); root.closest('.cards').remove();</script>"
isolated 25 "<script>const root = document.querySelector('.c25-root'); root.ownerDocument.title = 'x';</script>"

rejects 'c3.html: 3 <div> never closed' 1 2 3
rejects 'c4.html: missing' 1 2 4
rejects 'c5.html: the card holds data-choice="c1" instead of "c5"' 1 5
rejects 'c6.html: needs one <div class="card" data-choice="c6">' 1 6
rejects 'c7.html: 1 <div> never closed' 1 7
rejects 'c8.html: </div> closes a tag outside the card' 1 8
rejects 'c11.html: needs one <div class="card" data-choice="c11">' 1 11
rejects 'c12.html: needs a card-body inside the card' 1 12
rejects 'c26.html: the card needs onclick="toggleSelect(this, event)"' 1 26
rejects 'c27.html: needs exactly one card root, and it holds other card elements' 1 27
rejects 'c28.html: needs exactly one data-choice, and it holds others' 1 28
rejects 'c29.html: the card holds data-choice="c4" instead of "c29"' 1 29
rejects 'c30.html: needs exactly one card root, and it holds other card elements' 1 30
rejects 'c31.html: the card has no data-choice="c31"' 1 31
rejects 'c32.html: needs one <div class="card" data-choice="c32">' 1 32
rejects "c34.html: inline handler reaches outside .c34-root: document.querySelectorAll('.card'" 1 34
rejects 'c35.html: inline handler climbs above .c35-root: .parentElement.parentElement' 1 35
rejects 'c36.html: holds <link, which only a whole page may hold' 1 36
rejects 'c37.html: style holds @import url("https://example.com/x.css"), which loads a page-level stylesheet' 1 37
rejects 'c38.html: inline handler reaches outside .c38-root: document.body' 1 38
rejects 'c40.html: needs a card-image inside the card' 1 40
rejects 'c13.html: selector ".card" does not start with .c13-' 1 13
rejects 'c14.html: selector "button" does not start with .c14-' 1 14
rejects "c15.html: script reaches outside .c15-root: document.querySelectorAll('.card'" 1 15
rejects "c16.html: script reaches outside .c16-root: document.querySelector('.c16-root, .card'" 1 16
rejects 'c17.html: script reaches outside .c17-root: document.addEventListener' 1 17
rejects 'c18.html: holds <!DOCTYPE, which only a whole page may hold' 1 18
rejects 'c19.html: holds <script src=, which only a whole page may hold' 1 19
rejects 'c20.html: script reaches outside .c20-root: document' 1 20
rejects "c21.html: script reaches outside .c21-root: document" 1 21
rejects 'c22.html: script reaches outside .c22-root: document.body' 1 22
rejects 'c23.html: script climbs above .c23-root: .parentElement.parentElement' 1 23
rejects "c24.html: script climbs above .c24-root: .closest('.cards'" 1 24
rejects 'c25.html: script climbs above .c25-root: .ownerDocument' 1 25

mv "$D/head.html" "$D/head.saved"
rejects 'head.html: missing' 1 2
mv "$D/head.saved" "$D/head.html"
mv "$D/tail.html" "$D/tail.saved"
rejects 'tail.html: missing' 1 2
mv "$D/tail.saved" "$D/tail.html"

refuses 2 'page name must look like concepts.html' ../concepts.html 1 2
refuses 2 'page name must look like concepts.html' concepts 1 2
refuses 2 'concept numbers must be distinct positive integers' concepts.html 1 1
refuses 2 'concept numbers must be distinct positive integers' concepts.html 0 1
refuses 2 'missing arguments' concepts.html

node "$SCRIPT_DIR/join-drafts.mjs" "$S" snippet.html 33 39 > "$TMP/out" 2>&1 || fail "a script string or a benign unquoted handler counted as a card: $(cat "$TMP/out")"

publish 1 2 9 10 || fail "valid drafts rejected: $(cat "$TMP/out")"
order=$(grep -o 'data-choice="c[0-9]*"' "$S/concepts.html" | tr '\n' ' ')
[ "$order" = 'data-choice="c1" data-choice="c2" data-choice="c9" data-choice="c10" ' ] || fail "cards out of order: $order"
[ ! -e "$D/concepts.html" ] || fail "the joined page stayed in drafts"

before=$(cat "$S/concepts.html")
if publish 1 2; then fail "reused the name of a screen that was already shown"; fi
grep -qF 'already exists' "$TMP/out" || fail "reused name not reported: $(cat "$TMP/out")"
[ "$(cat "$S/concepts.html")" = "$before" ] || fail "the earlier screen changed"

echo "join-drafts.test.sh: ok"
