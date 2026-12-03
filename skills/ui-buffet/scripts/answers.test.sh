#!/usr/bin/env bash
# Self-check for the answer path: the 'submit' event that the page's send button sends
# over the WebSocket lands in state/events, the server acknowledges it, and
# wait-answers.mjs prints it. Without answers the waiter exits 3 at --timeout, and
# once the server is gone it exits 2 instead of waiting forever.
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
URL=$(field url)
SESSION_DIR=$(dirname "$STATE_DIR")
waiter() { node "$SCRIPT_DIR/wait-answers.mjs" "$STATE_DIR" "$@"; }

status=0
waiter --timeout 1 >/dev/null || status=$?
[ "$status" = 3 ] || fail "expected exit 3 before any answer, got $status"

# Send what the send button sends, and wait for the server's acknowledgement.
node --input-type=module - "$URL" <<'NODE' || fail "the server did not acknowledge the answers"
import crypto from 'node:crypto';
import http from 'node:http';

const url = new URL(process.argv[2]);
const req = http.request({
  hostname: '127.0.0.1', port: url.port, path: '/?key=' + url.searchParams.get('key'),
  headers: {
    Connection: 'Upgrade', Upgrade: 'websocket', 'Sec-WebSocket-Version': '13',
    'Sec-WebSocket-Key': crypto.randomBytes(16).toString('base64'),
  },
});
req.on('upgrade', (res, socket) => {
  const payload = Buffer.from(JSON.stringify({
    type: 'submit', timestamp: Date.now(),
    answers: [{ question: 'concept', choices: ['recommended'], note: '답변 메모' }],
  }));
  // A browser masks every frame it sends; payloads from 126 bytes on carry a 16-bit length.
  const length = payload.length < 126 ? [0x80 | payload.length] : [0x80 | 126, payload.length >> 8, payload.length & 0xff];
  const mask = crypto.randomBytes(4);
  socket.write(Buffer.concat([Buffer.from([0x81, ...length]), mask, payload.map((byte, i) => byte ^ mask[i % 4])]));
  socket.on('data', (frame) => {
    if (JSON.parse(frame.subarray(2).toString()).type === 'answers-received') process.exit(0);
  });
});
req.on('error', (error) => { console.error(error.message); process.exit(1); });
setTimeout(() => process.exit(1), 5000);
req.end();
NODE

answers=$(waiter --timeout 5) || fail "expected the waiter to print the answers"
case "$answers" in
  *'"type":"submit"'*'"question":"concept"'*'"choices":["recommended"]'*'"note":"답변 메모"'*) ;;
  *) fail "unexpected answers: $answers" ;;
esac

bash "$SCRIPT_DIR/stop-server.sh" "$SESSION_DIR" >/dev/null
SESSION_DIR=""
rm -f "$STATE_DIR/events"
status=0
waiter --timeout 30 >/dev/null 2>&1 || status=$?
[ "$status" = 2 ] || fail "expected exit 2 after the server stopped, got $status"
echo "answers.test.sh: ok"
