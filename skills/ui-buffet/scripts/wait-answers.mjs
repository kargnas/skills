#!/usr/bin/env node
// Waits for the answers the user sends with the preview page's send button. The server
// appends them to <state_dir>/events as a 'submit' event that names the screen it was sent
// from; this prints the newest one for the screen shown now as one JSON line and exits 0.
//
// Exit 3: --timeout passed without answers; run it again to keep waiting.
// Exit 2: the server stopped answering; restart it and run this again.
//
// Usage: wait-answers.mjs <state_dir> [--timeout <seconds>]
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { join } from 'node:path';

const args = process.argv.slice(2);
const flag = args.indexOf('--timeout');
const timeoutMs = flag === -1 ? Infinity : Number(args[flag + 1]) * 1000;
const stateDir = args.find((arg, i) => !arg.startsWith('--') && (flag === -1 || i !== flag + 1));
if (!stateDir || !(timeoutMs > 0)) {
  console.error('usage: wait-answers.mjs <state_dir> [--timeout <seconds>]');
  process.exit(1);
}

// The screen the server shows: the newest .html file in the session's content folder, the
// rule getNewestScreen() in server.cjs uses. The events file keeps earlier screens' events,
// so only a submission that names this screen answers it.
function currentScreen() {
  const dir = join(stateDir, '..', 'content');
  try {
    return readdirSync(dir)
      .filter((name) => !name.startsWith('.') && name.endsWith('.html'))
      .map((name) => ({ name, mtime: statSync(join(dir, name)).mtimeMs }))
      .sort((a, b) => b.mtime - a.mtime)[0]?.name ?? null;
  } catch {
    return null;
  }
}

function newestSubmit() {
  let lines;
  try {
    lines = readFileSync(join(stateDir, 'events'), 'utf-8').trim().split('\n');
  } catch {
    return null; // nothing clicked or sent on this screen yet
  }
  const screen = currentScreen();
  return lines.reverse().find((line) => {
    try {
      const event = JSON.parse(line);
      return event.type === 'submit' && event.screen === screen;
    } catch {
      return false;
    }
  }) ?? null;
}

// A killed server leaves server-info behind, so only a request proves that it runs. The
// request also counts as activity, so the server does not stop for idleness while the user decides.
async function serverAnswers() {
  try {
    const { url } = JSON.parse(readFileSync(join(stateDir, 'server-info'), 'utf-8'));
    return (await fetch(url, { signal: AbortSignal.timeout(5000) })).ok;
  } catch {
    return false;
  }
}

const started = Date.now();
for (let tick = 0; ; tick++) {
  const answers = newestSubmit();
  if (answers) {
    console.log(answers);
    process.exit(0);
  }
  if (tick % 10 === 0 && !(await serverAnswers())) {
    console.error(`wait-answers.mjs: the preview server for ${stateDir} is not answering`);
    process.exit(2);
  }
  if (Date.now() - started >= timeoutMs) process.exit(3);
  await new Promise((resolve) => setTimeout(resolve, 1000));
}
