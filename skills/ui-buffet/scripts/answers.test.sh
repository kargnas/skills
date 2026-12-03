#!/usr/bin/env bash
# Self-check for the answer path: the served page names its screen (file name and content hash),
# and every page hears on connect which screen is shown now; the 'submit' event that the page's
# send button sends over the WebSocket lands in state/events; only the sending page gets the
# acknowledgement; and wait-answers.mjs prints the answers for the screen shown now. The waiter
# ignores files that the server never shows, keeps the answers when the same content is written
# again, and does not count them once the content changes or a new screen appears (exit 3 at
# --timeout). Once the server is gone it exits 2 instead of waiting forever.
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

started=$(bash "$SCRIPT_DIR/start-server.sh" --project-dir "$TMP" --background) || fail "start failed: $started"
STATE_DIR=$(field state_dir)
SCREEN_DIR=$(field screen_dir)
URL=$(field url)
SESSION_DIR=$(dirname "$STATE_DIR")
waiter() { node "$SCRIPT_DIR/wait-answers.mjs" "$STATE_DIR" "$@"; }

echo '<section data-question="concept"><div class="cards"></div></section>' > "$SCREEN_DIR/concepts.html"
sleep 0.5 # the server notices a new screen after a 100 ms debounce

jar="$TMP/cookies"
curl -s -o /dev/null -c "$jar" "$URL"
curl -s -b "$jar" "${URL%%\?*}" | grep -q 'data-screen="concepts.html#' || fail "the page does not name its screen"

status=0
waiter --timeout 1 >/dev/null || status=$?
[ "$status" = 3 ] || fail "expected exit 3 before any answer, got $status"

# Two open pages, as with the preview on a desktop and a phone. Page A sends what the send
# button sends; only A may hear the acknowledgement, and only for its own id.
node --input-type=module - "$URL" <<'NODE' || fail "the WebSocket check failed"
import crypto from 'node:crypto';
import http from 'node:http';

const url = new URL(process.argv[2]);
function connect() {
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
      resolve({ socket, frames });
    });
    req.on('error', reject);
    req.end();
  });
}
const a = await connect();
const b = await connect();
await new Promise((resolve) => setTimeout(resolve, 200));
const screen = a.frames.find((f) => f.type === 'screen')?.screen ?? '';
if (!screen.startsWith('concepts.html#')) {
  console.error('a connecting page did not hear the screen shown now: ' + JSON.stringify(a.frames));
  process.exit(1);
}
const payload = Buffer.from(JSON.stringify({
  type: 'submit', id: 'a1', screen, timestamp: Date.now(),
  answers: [{ question: 'concept', choices: ['recommended'], note: '답변 메모' }],
}));
// A browser masks every frame it sends; payloads from 126 bytes on carry a 16-bit length.
const length = payload.length < 126 ? [0x80 | payload.length] : [0x80 | 126, payload.length >> 8, payload.length & 0xff];
const mask = crypto.randomBytes(4);
a.socket.write(Buffer.concat([Buffer.from([0x81, ...length]), mask, payload.map((byte, i) => byte ^ mask[i % 4])]));
await new Promise((resolve) => setTimeout(resolve, 500));
const acked = a.frames.some((f) => f.type === 'answers-received' && f.id === 'a1');
const leaked = b.frames.some((f) => f.type === 'answers-received');
if (!acked || leaked) console.error('the acknowledgement did not reach only the sending page');
// Exit explicitly: the two open sockets would keep node running.
process.exit(acked && !leaked ? 0 : 1);
NODE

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

bash "$SCRIPT_DIR/stop-server.sh" "$SESSION_DIR" >/dev/null
SESSION_DIR=""
status=0
waiter --timeout 30 >/dev/null 2>&1 || status=$?
[ "$status" = 2 ] || fail "expected exit 2 after the server stopped, got $status"
echo "answers.test.sh: ok"
