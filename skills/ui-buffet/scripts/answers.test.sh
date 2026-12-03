#!/usr/bin/env bash
# Self-check for the answer path: the served page names its screen; the 'submit' event that
# the page's send button sends over the WebSocket lands in state/events; only the sending
# page gets the acknowledgement; and wait-answers.mjs prints the answers for the screen shown
# now. Without answers the waiter exits 3 at --timeout, answers from an older screen do not
# count, and once the server is gone it exits 2 instead of waiting forever.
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
curl -s -b "$jar" "${URL%%\?*}" | grep -q 'data-screen="concepts.html"' || fail "the page does not name its screen"

status=0
waiter --timeout 1 >/dev/null || status=$?
[ "$status" = 3 ] || fail "expected exit 3 before any answer, got $status"

# Two open pages, as with the preview on a desktop and a phone. Page A sends what the send
# button sends; only A may hear the acknowledgement, and only for its own id.
node --input-type=module - "$URL" <<'NODE' || fail "the acknowledgement did not reach only the sending page"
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
    req.on('upgrade', (res, socket) => {
      const frames = [];
      socket.on('data', (frame) => frames.push(JSON.parse(frame.subarray(2).toString())));
      resolve({ socket, frames });
    });
    req.on('error', reject);
    req.end();
  });
}
const a = await connect();
const b = await connect();
const payload = Buffer.from(JSON.stringify({
  type: 'submit', id: 'a1', screen: 'concepts.html', timestamp: Date.now(),
  answers: [{ question: 'concept', choices: ['recommended'], note: '답변 메모' }],
}));
// A browser masks every frame it sends; payloads from 126 bytes on carry a 16-bit length.
const length = payload.length < 126 ? [0x80 | payload.length] : [0x80 | 126, payload.length >> 8, payload.length & 0xff];
const mask = crypto.randomBytes(4);
a.socket.write(Buffer.concat([Buffer.from([0x81, ...length]), mask, payload.map((byte, i) => byte ^ mask[i % 4])]));
await new Promise((resolve) => setTimeout(resolve, 500));
const acked = a.frames.some((f) => f.type === 'answers-received' && f.id === 'a1');
const leaked = b.frames.some((f) => f.type === 'answers-received');
process.exit(acked && !leaked ? 0 : 1);
NODE

answers=$(waiter --timeout 5) || fail "expected the waiter to print the answers"
case "$answers" in
  *'"type":"submit"'*'"screen":"concepts.html"'*'"question":"concept"'*'"choices":["recommended"]'*'"note":"답변 메모"'*) ;;
  *) fail "unexpected answers: $answers" ;;
esac

# A new screen: the previous screen's answers stay in the file and must not count.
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
