#!/usr/bin/env node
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
    return null;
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
  const alive = tick % 10 !== 0 || (await serverAnswers());
  const screen = shownScreen();
  const answers = newestSubmit(screen?.id ?? null);
  if (answers) {
    console.log(answers);
    process.exit(0);
  }
  const asks = screen?.raw == null || screens.asksQuestions(screen.raw);
  if (!asks && screenWithoutQuestions === screen.id) {
    console.error(`wait-answers.mjs: ${screen.id.split('#')[0]} asks nothing, so no answers will come from it`);
    process.exit(4);
  }
  screenWithoutQuestions = asks ? null : screen.id;
  if (!alive) {
    console.error(`wait-answers.mjs: the preview server for ${stateDir} is not answering`);
    process.exit(2);
  }
  if (Date.now() - started >= timeoutMs) process.exit(3);
  await new Promise((resolve) => setTimeout(resolve, 1000));
}
