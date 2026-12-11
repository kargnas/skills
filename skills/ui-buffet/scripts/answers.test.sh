#!/usr/bin/env bash
# Self-check for the answer path: the served page names its screen (file name and content hash),
# and every page hears on connect which screen is shown now; the 'submit' event that the page's
# send button sends over the WebSocket lands in state/events; only the sending page gets the
# acknowledgement; and wait-answers.mjs prints the answers for the screen shown now. The waiter
# ignores files that the server never shows, keeps the answers when the same content is written
# again, and does not count them once the content changes or a new screen appears (exit 3 at
# --timeout). Once the server is gone it exits 2 instead of waiting forever, but it first reads
# the answers that the server stored right before it stopped. A submission from an older screen is
# neither stored nor acknowledged. Last comes the documented restart: the new session starts empty,
# a page that reconnects before the screen is copied back hears no screen and resends its answers,
# the copy names the same screen, a waiter left running exits 4 once the waiting screen shows, and
# a waiter left on the old session exits 2.
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
TMP=$(mktemp -d)
SESSION_DIR=""
cleanup() {
  [ -n "$SESSION_DIR" ] && bash "$SCRIPT_DIR/stop-server.sh" "$SESSION_DIR" >/dev/null 2>&1 || true
  rm -rf "$TMP"
}
trap cleanup EXIT

fail() { echo "answers.test.sh: $1" >&2; exit 1; }
field() { node -e 'process.stdout.write(String(JSON.parse(process.argv[1])[process.argv[2]]))' "$started" "$1"; }
start() {
  started=$(bash "$SCRIPT_DIR/start-server.sh" --project-dir "$TMP" --background) || fail "start failed: $started"
  STATE_DIR=$(field state_dir)
  SCREEN_DIR=$(field screen_dir)
  URL=$(field url)
  SESSION_DIR=$(dirname "$STATE_DIR")
}
waiter() { node "$SCRIPT_DIR/wait-answers.mjs" "$STATE_DIR" "$@"; }

# What the preview page does over the WebSocket, without a browser.
cat > "$TMP/page.mjs" <<'NODE'
import crypto from 'node:crypto';
import http from 'node:http';

export const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

export function connect(pageUrl) {
  const url = new URL(pageUrl);
  return new Promise((resolve, reject) => {
    const req = http.request({
      hostname: '127.0.0.1', port: url.port, path: '/?key=' + url.searchParams.get('key'),
      headers: {
        Connection: 'Upgrade', Upgrade: 'websocket', 'Sec-WebSocket-Version': '13',
        'Sec-WebSocket-Key': crypto.randomBytes(16).toString('base64'),
      },
    });
    req.on('upgrade', (res, socket, head) => {
      const frames = [];
      // The first frame can arrive with the handshake, in `head`. Server frames are unmasked;
      // a payload under 126 bytes has a 7-bit length, a longer one a 16-bit length.
      let pending = head;
      const read = (chunk) => {
        pending = Buffer.concat([pending, chunk]);
        while (pending.length >= 2) {
          let length = pending[1] & 0x7f;
          let offset = 2;
          if (length === 126) {
            if (pending.length < 4) return;
            length = pending.readUInt16BE(2);
            offset = 4;
          }
          if (pending.length < offset + length) return;
          frames.push(JSON.parse(pending.subarray(offset, offset + length).toString()));
          pending = pending.subarray(offset + length);
        }
      };
      read(Buffer.alloc(0));
      socket.on('data', read);
      // A browser masks every frame it sends; payloads from 126 bytes on carry a 16-bit length.
      const send = (message) => {
        const payload = Buffer.from(JSON.stringify(message));
        const length = payload.length < 126 ? [0x80 | payload.length] : [0x80 | 126, payload.length >> 8, payload.length & 0xff];
        const mask = crypto.randomBytes(4);
        socket.write(Buffer.concat([Buffer.from([0x81, ...length]), mask, payload.map((byte, i) => byte ^ mask[i % 4])]));
      };
      resolve({ frames, send });
    });
    req.on('error', reject);
    req.end();
  });
}
NODE

# Two open pages, as with the preview on a desktop and a phone. Page A sends what the send
# button sends; only A may hear the acknowledgement, and only for its own id. Each script exits
# explicitly, because the open sockets would keep node running.
cat > "$TMP/ack.mjs" <<'NODE'
import { connect, sleep } from './page.mjs';

const a = await connect(process.argv[2]);
const b = await connect(process.argv[2]);
await sleep(200);
const screen = a.frames.find((f) => f.type === 'screen')?.screen ?? '';
if (!screen.startsWith('concepts.html#')) {
  console.error('a connecting page did not hear the screen shown now: ' + JSON.stringify(a.frames));
  process.exit(1);
}
a.send({
  type: 'submit', id: 'a1', screen, timestamp: Date.now(),
  answers: [{ question: 'concept', choices: ['recommended'], note: '답변 메모' }],
});
await sleep(500);
const acked = a.frames.some((f) => f.type === 'answers-received' && f.id === 'a1');
const leaked = b.frames.some((f) => f.type === 'answers-received');
if (!acked || leaked) console.error('the acknowledgement did not reach only the sending page');
process.exit(acked && !leaked ? 0 : 1);
NODE

# The documented restart: the new session starts empty, and the agent copies the screen back
# afterwards. A page that reconnects before the copy must hear an empty screen, which it does not
# reload for, and its resent answers must be received. The copy must then name the page's own
# screen, so the page keeps its picks.
cat > "$TMP/restart.mjs" <<'NODE'
import { copyFileSync } from 'node:fs';
import { connect, sleep } from './page.mjs';

const [url, shown, from, to] = process.argv.slice(2);
const page = await connect(url);
const fail = (message) => {
  console.error(message + ': ' + JSON.stringify(page.frames));
  process.exit(1);
};
await sleep(200);
if (!page.frames.some((f) => f.type === 'screen' && f.screen === '')) fail('the restarted server did not say that it has no screen yet');
page.send({
  type: 'submit', id: 'r1', screen: shown, timestamp: Date.now(),
  answers: [{ question: 'concept', choices: ['restarted'], note: '' }],
});
await sleep(300);
if (!page.frames.some((f) => f.type === 'answers-received' && f.id === 'r1')) fail('the resent answers were not received');
copyFileSync(from, to);
// The server hears of the copy from its file watcher, which took up to 1.6 s on macOS.
for (let i = 0; i < 100 && !page.frames.some((f) => f.type === 'screen' && f.screen); i++) await sleep(50);
const named = page.frames.filter((f) => f.type === 'screen').map((f) => f.screen);
if (named.at(-1) !== shown || named.some((s) => s && s !== shown)) {
  fail('the copy did not name the same screen');
}
process.exit(0);
NODE

# A page that has not heard of a screen change yet sends from an older screen. The server must not
# acknowledge answers that will never count; it tells that page which screen is shown now instead.
cat > "$TMP/stale.mjs" <<'NODE'
import { connect, sleep } from './page.mjs';

const [url, stale] = process.argv.slice(2);
const page = await connect(url);
await sleep(200);
const shown = page.frames.find((f) => f.type === 'screen')?.screen;
const before = page.frames.length;
page.send({ type: 'submit', id: 's1', screen: stale, timestamp: Date.now(), answers: [] });
await sleep(500);
const acked = page.frames.some((f) => f.type === 'answers-received');
const told = page.frames.slice(before).some((f) => f.type === 'screen' && f.screen === shown);
if (!shown || shown === stale || acked || !told) {
  console.error('answers from an older screen were acknowledged: ' + JSON.stringify(page.frames));
  process.exit(1);
}
process.exit(0);
NODE

# The server stores answers before it acknowledges them and can stop right after. This fake server
# stores a submission when the waiter checks on it and then drops the connection, so the waiter
# sees a dead server; it must still print the answers instead of exiting 2 without them.
cat > "$TMP/late.mjs" <<'NODE'
import { spawn } from 'node:child_process';
import { appendFileSync, mkdirSync, writeFileSync } from 'node:fs';
import http from 'node:http';
import { createRequire } from 'node:module';

const [scripts, dir] = process.argv.slice(2);
const { currentScreen } = createRequire(import.meta.url)(`${scripts}/screen.cjs`);
mkdirSync(`${dir}/content`, { recursive: true });
mkdirSync(`${dir}/state`, { recursive: true });
writeFileSync(`${dir}/content/late.html`, '<p>late</p>');
const screen = currentScreen(`${dir}/content`).id;
const server = http.createServer((req) => {
  appendFileSync(`${dir}/state/events`, JSON.stringify({ type: 'submit', id: 'late1', screen, answers: [] }) + '\n');
  req.socket.destroy();
});
server.listen(0, '127.0.0.1', () => {
  writeFileSync(`${dir}/state/server-info`, JSON.stringify({ url: `http://127.0.0.1:${server.address().port}/?key=k` }));
  const waiter = spawn(process.execPath, [`${scripts}/wait-answers.mjs`, `${dir}/state`, '--timeout', '5'], { stdio: ['ignore', 'pipe', 'inherit'] });
  let out = '';
  waiter.stdout.on('data', (chunk) => { out += chunk; });
  waiter.on('exit', (code) => {
    const ok = code === 0 && out.includes('"id":"late1"');
    if (!ok) console.error(`the waiter exited ${code} without the answers stored before the server stopped`);
    process.exit(ok ? 0 : 1);
  });
});
NODE
node "$TMP/late.mjs" "$SCRIPT_DIR" "$TMP/late" || fail "answers stored right before the server stopped were lost"

start
# A screen can contain the text </body> before its end, here in a comment. The helper must still come
# after the whole screen, or it lands in the comment and the page gets no send button.
echo '<!-- an earlier </body> --><section data-question="concept"><div class="cards"></div></section>' > "$SCREEN_DIR/concepts.html"
sleep 0.5 # the server notices a new screen after a 100 ms debounce

jar="$TMP/cookies"
curl -s -o /dev/null -c "$jar" "$URL"
page=$(curl -s -b "$jar" "${URL%%\?*}")
case "$page" in
  *'data-question="concept"'*'<script data-screen="concepts.html#'*'</script>') ;;
  *) fail "the page does not end with the helper that names its screen" ;;
esac

status=0
waiter --timeout 1 >/dev/null || status=$?
[ "$status" = 3 ] || fail "expected exit 3 before any answer, got $status"

node "$TMP/ack.mjs" "$URL" || fail "the acknowledgement check failed"

answers=$(waiter --timeout 5) || fail "expected the waiter to print the answers"
case "$answers" in
  *'"type":"submit"'*'"screen":"concepts.html#'*'"question":"concept"'*'"choices":["recommended"]'*'"note":"답변 메모"'*) ;;
  *) fail "unexpected answers: $answers" ;;
esac

# The server never shows a directory or a symlink, so a newer one must not become the waiter's screen.
mkdir "$SCREEN_DIR/folder.html"
echo '<p>outside</p>' > "$TMP/outside.html"
ln -s "$TMP/outside.html" "$SCREEN_DIR/link.html"
waiter --timeout 2 >/dev/null || fail "a newer directory or symlink replaced the screen for the waiter"

# The same content written again, as a restart copies the screen, is still the same screen.
cp "$SCREEN_DIR/concepts.html" "$TMP/copy.html"
cp "$TMP/copy.html" "$SCREEN_DIR/concepts.html"
waiter --timeout 2 >/dev/null || fail "writing the same content again dropped the answers"

# Changed content under the same name is a new screen, so the earlier answers must not count.
echo '<section data-question="concept"><div class="cards"></div></section><p>edited</p>' > "$SCREEN_DIR/concepts.html"
status=0
waiter --timeout 1 >/dev/null || status=$?
[ "$status" = 3 ] || fail "expected exit 3 after the screen changed in place, got $status"

# A new screen file: the previous screen's answers stay in the events file and must not count.
echo '<section data-question="concept"><div class="cards"></div></section>' > "$SCREEN_DIR/concepts-v2.html"
status=0
waiter --timeout 1 >/dev/null || status=$?
[ "$status" = 3 ] || fail "expected exit 3 for a new screen without answers, got $status"
SHOWN=$(curl -s -b "$jar" "${URL%%\?*}" | grep -o 'data-screen="[^"]*"' | cut -d'"' -f2 || true)
case "$SHOWN" in concepts-v2.html#*) ;; *) fail "unexpected screen before the restart: $SHOWN" ;; esac
node "$TMP/stale.mjs" "$URL" "concepts.html#000000000000" || fail "the older-screen check failed"
if grep -q '"id":"s1"' "$STATE_DIR/events"; then fail "answers from an older screen were stored"; fi
# stop-server.sh deletes a session under /tmp, as on Linux CI, so keep the screen to copy back.
cp "$SCREEN_DIR/concepts-v2.html" "$TMP/shown.html"

bash "$SCRIPT_DIR/stop-server.sh" "$SESSION_DIR" >/dev/null
SESSION_DIR=""
status=0
waiter --timeout 30 >/dev/null 2>&1 || status=$?
[ "$status" = 2 ] || fail "expected exit 2 after the server stopped, got $status"

OLD_URL=$URL
start
[ "$URL" = "$OLD_URL" ] || fail "the restart did not reuse the port and key"
node "$TMP/restart.mjs" "$URL" "$SHOWN" "$TMP/shown.html" "$SCREEN_DIR/concepts-v2.html" || fail "the restart check failed"
answers=$(waiter --timeout 5) || fail "expected the waiter to print the answers resent after the restart"
case "$answers" in
  *'"id":"r1"'*) ;;
  *) fail "unexpected answers after the restart: $answers" ;;
esac

# A screen asks a question only through a data-question attribute in a start tag of its HTML, in any
# letter case. A word in CSS does not count, so the waiter ends there with exit 4.
echo '<style>[data-question] textarea { color: red; }</style><p>done</p>' > "$SCREEN_DIR/styled.html"
status=0
waiter --timeout 3 >/dev/null 2>&1 || status=$?
[ "$status" = 4 ] || fail "a screen that mentions data-question only in CSS did not end the waiter, exit $status"
echo '<SECTION DATA-QUESTION="concept"><div class="cards"></div></SECTION>' > "$SCREEN_DIR/upper.html"
status=0
waiter --timeout 2 >/dev/null 2>&1 || status=$?
[ "$status" = 3 ] || fail "an upper-case data-question attribute was not read as a question, exit $status"
echo '<section title="a > b" data-question="concept"><div class="cards"></div></section>' > "$SCREEN_DIR/quoted.html"
status=0
waiter --timeout 2 >/dev/null 2>&1 || status=$?
[ "$status" = 3 ] || fail "a '>' in an earlier quoted attribute value hid the data-question attribute, exit $status"
# A tag without its '>' must not make the scan take time that grows with the square of the screen.
node -e '
const { asksQuestions } = require(process.argv[1]);
const started = Date.now();
asksQuestions("<a ".repeat(20000));
process.exit(Date.now() - started < 1000 ? 0 : 1);
' "$SCRIPT_DIR/screen.cjs" || fail "the question scan is slow on unclosed tags"

# A file can be read halfway through its writing, so one check of a screen without questions must
# not end the waiter: with time for one check only, it exits 3, not 4.
echo '<p>half written</p>' > "$SCREEN_DIR/partial.html"
status=0
waiter --timeout 0.001 >/dev/null 2>&1 || status=$?
[ "$status" = 3 ] || fail "one check of a screen without questions ended the waiter, exit $status"

# The agent leaves the waiter running in the background while it ends its turn. Once the agent
# pushes the waiting screen, which asks nothing, the waiter must end by itself with exit 4.
echo '<section data-question="concept"><div class="cards"></div></section><p>v3</p>' > "$SCREEN_DIR/concepts-v3.html"
sleep 0.5
waiter --timeout 15 >/dev/null 2>&1 &
background_waiter=$!
sleep 1.5
kill -0 "$background_waiter" 2>/dev/null || fail "the waiter stopped before the waiting screen showed"
echo '<p class="subtitle">Continuing in terminal...</p>' > "$SCREEN_DIR/waiting.html"
status=0
wait "$background_waiter" || status=$?
[ "$status" = 4 ] || fail "expected exit 4 once the waiting screen showed, got $status"

# A waiter still bound to the old session after a restart: a killed server leaves server-info behind,
# and its URL now reaches the new session's server. The waiter must exit 2, not read old events forever.
mkdir -p "$TMP/old-session/state" "$TMP/old-session/content"
cp "$STATE_DIR/server-info" "$TMP/old-session/state/server-info"
status=0
node "$SCRIPT_DIR/wait-answers.mjs" "$TMP/old-session/state" --timeout 3 >/dev/null 2>&1 || status=$?
[ "$status" = 2 ] || fail "a waiter for the old session followed the new server, exit $status"
echo "answers.test.sh: ok"
