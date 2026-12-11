#!/usr/bin/env node
// Waits for the answers the user sends with the preview page's send button. The server
// appends them to <state_dir>/events as a 'submit' event that names the screen it was sent
// from; this prints the newest one for the screen shown now as one JSON line and exits 0.
//
// Exit 4: the screen shown now asks nothing, such as the waiting screen, so no answers can come.
// Exit 3: --timeout passed without answers; run it again to keep waiting.
// Exit 2: the server stopped answering; restart it and run this again.
//
// Usage: wait-answers.mjs <state_dir> [--timeout <seconds>]
import { readFileSync } from 'node:fs';
import { basename, join, resolve } from 'node:path';
import screens from './screen.cjs';

const args = process.argv.slice(2);
const flag = args.indexOf('--timeout');
const timeoutMs = flag === -1 ? Infinity : Number(args[flag + 1]) * 1000;
const stateDir = args.find((arg, i) => !arg.startsWith('--') && (flag === -1 || i !== flag + 1));
if (!stateDir || !(timeoutMs > 0)) {
  console.error('usage: wait-answers.mjs <state_dir> [--timeout <seconds>]');
  process.exit(1);
}

// The events file keeps earlier screens' events, so only a submission that names the screen
// shown now answers it. screen.cjs decides that screen for the server too. Reading the session's
// files instead of asking the server still finds answers that a server stopped after storing.
function shownScreen() {
  try {
    return screens.currentScreen(join(stateDir, '..', 'content'));
  } catch {
    return null;
  }
}

function newestSubmit(screenId) {
  let lines;
  try {
    lines = readFileSync(join(stateDir, 'events'), 'utf-8').trim().split('\n');
  } catch {
    return null; // nothing clicked or sent on this screen yet
  }
  return lines.reverse().find((line) => {
    try {
      const event = JSON.parse(line);
      return event.type === 'submit' && event.screen === screenId;
    } catch {
      return false;
    }
  }) ?? null;
}

// A killed server leaves server-info behind, so only a request proves that it runs. The answer must
// come from this session's server: a restart starts a new session on the same port and key, and pages
// then send to that session's events, which this waiter never reads. The request also counts as
// activity, so the server does not stop for idleness while the user decides.
async function serverAnswers() {
  try {
    const { url } = JSON.parse(readFileSync(join(stateDir, 'server-info'), 'utf-8'));
    const res = await fetch(url, { signal: AbortSignal.timeout(5000) });
    return res.ok && res.headers.get('x-preview-session') === basename(resolve(stateDir, '..'));
  } catch {
    return false;
  }
}

const started = Date.now();
let screenWithoutQuestions = null;
for (let tick = 0; ; tick++) {
  // Check the server before reading: it stores answers before it acknowledges them, so this read
  // still finds answers that it stored and acknowledged right before it stopped. A restart starts
  // a new session folder, where they would be lost.
  const alive = tick % 10 !== 0 || (await serverAnswers());
  const screen = shownScreen();
  const answers = newestSubmit(screen?.id ?? null);
  if (answers) {
    console.log(answers);
    process.exit(0);
  }
  // The page shows a send button only for a screen with a data-question block. A file can be read
  // halfway through its writing, so the same content must ask nothing on two checks in a row.
  if (screen?.raw != null && !screen.raw.includes('data-question')) {
    if (screenWithoutQuestions === screen.id) {
      console.error(`wait-answers.mjs: ${screen.id.split('#')[0]} asks nothing, so no answers will come from it`);
      process.exit(4);
    }
    screenWithoutQuestions = screen.id;
  } else {
    screenWithoutQuestions = null;
  }
  if (!alive) {
    console.error(`wait-answers.mjs: the preview server for ${stateDir} is not answering`);
    process.exit(2);
  }
  if (Date.now() - started >= timeoutMs) process.exit(3);
  await new Promise((resolve) => setTimeout(resolve, 1000));
}
