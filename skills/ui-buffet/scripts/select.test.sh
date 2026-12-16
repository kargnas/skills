#!/usr/bin/env bash
# Self-check for choice selection in helper.js: a click on a card's mockup, below the wrapper in
# .card-image, tries the mockup and leaves the pick alone, in single and multiple choice, while a
# click on .card-image, the wrapper, or the rest of the card picks it once, even when a mockup script
# stops the click at the wrapper. A click on the picked card unpicks it, in single choice too. A call without
# an event still picks or unpicks the card. Each choice list in a question block gets a hint that
# names one pick or several, each text choice list ends with a write-in answer whose text is sent
# while it is picked, and each card block gets a comment box. Until the server acknowledges the
# answers, the overlay of a lost connection stays off the page, before and after the send. When the
# acknowledgement has not come 3 seconds after the send, the page shows the answers for the user to
# paste, tells screen readers about the notice and the copy result, sends them again on reconnect,
# and removes the notice once they arrive. A send waits while the socket is still connecting.
# Answers acknowledged in time get no notice, and the notice's copy button says whether the line was
# copied. helper.js runs in node on a small stand-in page.
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)

node - "$SCRIPT_DIR/helper.js" <<'EOF'
const fs = require('node:fs');
const vm = require('node:vm');

const noop = () => {};
const fail = (message) => { console.error(`select.test.sh: ${message}`); process.exit(1); };

// A selector is one or more comma-separated chains of compounds such as `.a.b`, `input`, or
// `[data-choice].selected`.
class Node {
  constructor(tag) {
    Object.assign(this, { tagName: tag, classes: new Set(), dataset: {}, style: {}, children: [], parentNode: null, value: '', textContent: '' });
    this.classList = {
      add: (name) => this.classes.add(name),
      remove: (name) => this.classes.delete(name),
      contains: (name) => this.classes.has(name),
      toggle: (name, force = !this.classes.has(name)) => (force ? this.classes.add(name) : this.classes.delete(name)),
    };
  }
  set className(value) { this.classes = new Set(value.split(' ')); }
  setAttribute(name, value) { this[name] = value; }
  appendChild(child) { child.parentNode = this; this.children.push(child); return child; }
  insertBefore(child, before) { child.parentNode = this; this.children.splice(this.children.indexOf(before), 0, child); return child; }
  remove() { this.parentNode.children.splice(this.parentNode.children.indexOf(this), 1); this.parentNode = null; }
  focus() { this.focused = true; }
  select() { this.selected = true; }
  is(compound) {
    return compound.match(/\.?[\w-]+|\[[\w-]+\]/g).every((part) =>
      part[0] === '.' ? this.classes.has(part.slice(1)) : part[0] === '[' ? part.slice(6, -1) in this.dataset : this.tagName === part);
  }
  closest(selector) {
    for (let at = this; at; at = at.parentNode) if (at.is(selector)) return at;
    return null;
  }
  querySelectorAll(selector) {
    const below = (node) => node.children.flatMap((child) => [child, ...below(child)]);
    return below(this).filter((node) => selector.split(',').some((chain) => {
      const parts = chain.trim().split(/\s+/);
      if (!node.is(parts.pop())) return false;
      for (let at = node.parentNode; parts.length && at; at = at.parentNode) if (at.is(parts[parts.length - 1])) parts.pop();
      return parts.length === 0;
    }));
  }
  querySelector(selector) { return this.querySelectorAll(selector)[0] || null; }
}
function add(tag, className, parent, data = {}) {
  const node = new Node(tag);
  if (className) node.className = className;
  Object.assign(node.dataset, data);
  return parent ? parent.appendChild(node) : node;
}

const window = { location: { protocol: 'http:', host: 'test', reload: noop }, sessionStorage: { getItem: () => null, setItem: noop }, addEventListener: noop };
const captureClicks = [];
const document = {
  currentScript: null, readyState: 'loading', querySelector: () => null, querySelectorAll: () => [],
  addEventListener: (type, listener, capture) => { if (type === 'click' && capture) captureClicks.push(listener); },
};
class WebSocket { send() {} close() {} }
const load = (overrides) => vm.runInContext(fs.readFileSync(process.argv[2], 'utf8'), vm.createContext({
  window, document, WebSocket, navigator: { language: 'en' }, setTimeout: () => 0, clearTimeout: noop, setInterval: () => 0, console, ...overrides,
}));
load({});

function card(container, choice) {
  const root = add('div', 'card', container, { choice });
  const image = add('div', 'card-image', root);
  const stage = add('div', '', image);
  return { root, image, stage, button: add('button', '', add('div', 'phone', stage)), body: add('div', 'card-body', root) };
}
// A click reaches the document's capture listeners first, then the card's own handler unless a mockup
// script stopped it on the way up.
function click(part, root, stoppedInMockup = false) {
  const event = { target: part };
  captureClicks.forEach((listener) => listener(event));
  if (!stoppedInMockup) window.toggleSelect(root, event);
}
const picked = (...cards) => cards.filter((c) => c.root.classes.has('selected')).map((c) => c.root.dataset.choice).join(' ');

const single = add('div', 'cards');
const [a, b] = [card(single, 'a'), card(single, 'b')];
click(a.body, a.root);
click(b.button, b.root);
if (picked(a, b) !== 'a') fail(`a click in b's mockup changed the pick to: ${picked(a, b)}`);
click(b.stage.children[0], b.root);
if (picked(a, b) !== 'a') fail(`a click on b's mockup surface changed the pick to: ${picked(a, b)}`);
click(b.stage, b.root);
if (picked(a, b) !== 'b') fail(`a click on the wrapper around b's mockup did not pick b: ${picked(a, b)}`);
click(a.image, a.root);
if (picked(a, b) !== 'a') fail(`a click on a's mockup area did not pick a: ${picked(a, b)}`);
click(b.stage, b.root, true);
if (picked(a, b) !== 'b') fail(`a click on b's wrapper that its mockup script stopped did not pick b: ${picked(a, b)}`);
click(b.button, b.root, true);
if (picked(a, b) !== 'b') fail(`a click in b's mockup that its script stopped changed the pick to: ${picked(a, b)}`);
click(a.image, a.root);
click(b.body, b.root);
if (picked(a, b) !== 'b') fail(`a click on b's text did not pick b: ${picked(a, b)}`);
window.toggleSelect(a.root);
if (picked(a, b) !== 'a') fail(`a call without an event did not pick a: ${picked(a, b)}`);
click(a.body, a.root);
if (picked(a, b) !== '') fail(`a second click on a did not clear the single choice: ${picked(a, b)}`);
click(b.body, b.root);
if (picked(a, b) !== 'b') fail(`a click after clearing did not pick b: ${picked(a, b)}`);

const multi = add('div', 'cards', null, { multiselect: '' });
const [c, d] = [card(multi, 'c'), card(multi, 'd')];
click(c.body, c.root);
click(d.body, d.root);
click(c.button, c.root);
if (picked(c, d) !== 'c d') fail(`a click in c's mockup changed the multiple choice to: ${picked(c, d)}`);
window.toggleSelect(c.root);
if (picked(c, d) !== 'd') fail(`a call without an event did not unpick c: ${picked(c, d)}`);
window.toggleSelect(c.root);
if (picked(c, d) !== 'c d') fail(`a second call without an event did not pick c again: ${picked(c, d)}`);

// The rest runs helper.js on a whole page in each language.
function question(body, slug, kind, multiselect, choices) {
  const block = add('section', 'section', body, { question: slug });
  const list = add('div', kind, block, multiselect ? { multiselect: '' } : {});
  choices.forEach((choice, at) => {
    const item = add('div', kind === 'cards' ? 'card' : 'option', list, { choice });
    if (kind === 'options') add('div', 'letter', item).textContent = String.fromCharCode(65 + at);
  });
  return list;
}

// Runs helper.js on a page around `body`. Timers run only when a check runs them, and the clock moves
// only when a check moves it. The old copy command fails unless a check says it works.
function openPage(body, language, navigatorExtras = {}, copyCommandWorks = false) {
  const run = { body, sent: [], sockets: [], timers: [], clock: 0, window: { ...window } };
  class Socket {
    static OPEN = 1;
    constructor() { this.readyState = Socket.OPEN; run.sockets.push(this); }
    send(data) { run.sent.push(JSON.parse(data)); }
    close() {}
  }
  const page = {
    currentScript: null, readyState: 'complete', addEventListener: noop, getElementById: () => null, body,
    createElement: (tag) => new Node(tag),
    querySelector: (selector) => body.querySelector(selector),
    querySelectorAll: (selector) => body.querySelectorAll(selector),
    execCommand: () => copyCommandWorks,
  };
  load({
    window: run.window, document: page, WebSocket: Socket, navigator: { language, ...navigatorExtras },
    setTimeout: (fn, ms) => run.timers.push({ fn, ms }), Date: { now: () => run.clock },
  });
  run.button = body.children.find((node) => node.tagName === 'button');
  return run;
}

// Each .options or .cards list in a [data-question] block gets one hint just before it, in the
// browser's language. Cards say a click outside the mockup picks, because a click on the mockup never does.
// A card block says that writing in its comment box without a pick also answers. Each .options list
// ends with a write-in answer: only its text picks it, in single choice it replaces the other
// picks, and its text is sent as the block's note only while it is picked. Each .cards block gets
// a comment box, so a concept pick can always carry a comment, even when a mockup holds its own
// text box, and a mockup's text never goes out as the note.
for (const [language, hints, own, comment, send, received, lost] of [
  ['en-US', ['◯ Pick one · click again to clear', '☐ Pick any · click again to clear', '◯ Pick one · click outside the mockup to pick, again to clear · or just write below', '◯ Pick one · click outside the mockup to pick, again to clear · or just write below'], 'Write your own', 'Comments or anything to add', 'Send answers', 'Sent ✓', 'The connection to the server seems lost. Copy the answers below and paste them into your conversation with the agent.'],
  ['ko-KR', ['◯ 하나만 선택 · 다시 누르면 해제', '☐ 여러 개 선택 가능 · 다시 누르면 해제', '◯ 하나만 선택 · 목업 바깥을 누르면 선택, 다시 누르면 해제 · 고르지 않고 아래에 적기만 해도 됨', '◯ 하나만 선택 · 목업 바깥을 누르면 선택, 다시 누르면 해제 · 고르지 않고 아래에 적기만 해도 됨'], '직접 입력', '의견이나 덧붙일 말', '답변 보내기', '보냈습니다 ✓', '서버 연결이 끊긴 것 같습니다. 아래 답변을 복사해 에이전트와 나누는 대화에 직접 붙여넣어 주세요.'],
]) {
  const body = new Node('body');
  const lists = [
    question(body, 'q1', 'options', false, ['a', 'b']),
    question(body, 'q2', 'options', true, ['c', 'd']),
    question(body, 'q3', 'cards', false, ['e']),
    question(body, 'q4', 'cards', false, ['f']),
  ];
  const mockup = add('textarea', '', add('div', 'card-image', lists[3].children[0]));
  const run = openPage(body, language);
  const { window: pageWindow, sent, sockets, timers, button } = run;
  lists.forEach((list, at) => {
    const siblings = list.parentNode.children;
    const hint = siblings[siblings.indexOf(list) - 1];
    if (!hint || hint.textContent !== hints[at]) fail(`${language} hint ${at} was: ${hint && hint.textContent}`);
  });

  const writeIns = body.querySelectorAll('.write-in');
  if (String(writeIns.map((option) => lists.indexOf(option.parentNode) + (option === option.parentNode.children.at(-1) ? '' : '?'))) !== '0,1') {
    fail(`${language}: the write-in answers are not the last answers of the two text lists`);
  }
  const [one, any] = writeIns;
  const [oneInput, anyInput] = writeIns.map((option) => option.querySelector('input'));
  if (one.querySelector('.letter').textContent !== 'C') fail(`${language}: the write-in letter was ${one.querySelector('.letter').textContent}`);
  if (oneInput.placeholder !== own || oneInput['aria-label'] !== own) fail(`${language}: the write-in placeholder or label was ${oneInput.placeholder}, ${oneInput['aria-label']}`);

  const boxes = lists.slice(2).map((list) => list.parentNode.querySelectorAll('textarea.comment'));
  if (boxes.some((found) => found.length !== 1)) fail(`${language}: card blocks have ${boxes.map((found) => found.length)} comment boxes, not one each`);
  if (boxes[0][0].placeholder !== comment) fail(`${language}: the comment placeholder was ${boxes[0][0].placeholder}`);

  const pick = (list) => list.children.filter((node) => node.classes.has('selected')).map((node) => node.dataset.choice || 'own').join(' ');
  const type = (input, text) => { input.value = text; input.oninput(); };
  const a = lists[0].children[0];
  pageWindow.toggleSelect(a, { target: a });
  one.onclick({ target: one });
  one.onclick({ target: oneInput });
  if (pick(lists[0]) !== 'a') fail(`a click on the empty write-in answer changed the single pick: ${pick(lists[0])}`);
  if (!oneInput.focused) fail('a click on the empty write-in answer did not move the cursor into it');
  type(oneInput, '14 days');
  if (pick(lists[0]) !== 'own') fail(`typing did not replace the single pick with the write-in answer: ${pick(lists[0])}`);
  one.onclick({ target: oneInput });
  if (pick(lists[0]) !== 'own') fail(`a click in the write-in text unpicked it: ${pick(lists[0])}`);
  one.onclick({ target: one });
  if (pick(lists[0]) !== '') fail(`a click beside the picked write-in text did not unpick it: ${pick(lists[0])}`);
  one.onclick({ target: one });
  if (pick(lists[0]) !== 'own') fail(`a click beside the write-in text did not pick it again: ${pick(lists[0])}`);
  type(oneInput, ' ');
  if (pick(lists[0]) !== '') fail(`emptying the write-in text left it picked: ${pick(lists[0])}`);
  type(oneInput, '14 days');
  pageWindow.toggleSelect(a, { target: a });
  if (pick(lists[0]) !== 'a') fail(`a click on a did not replace the write-in answer: ${pick(lists[0])}`);
  type(oneInput, '14 days for teams');
  if (pick(lists[0]) !== 'own') fail(`typing did not pick the write-in answer again: ${pick(lists[0])}`);

  pageWindow.toggleSelect(lists[1].children[0], { target: lists[1].children[0] });
  type(anyInput, 'and annual plans');
  if (pick(lists[1]) !== 'c own') fail(`the write-in answer did not join the multiple choice: ${pick(lists[1])}`);
  any.onclick({ target: any });
  if (pick(lists[1]) !== 'c') fail(`a click beside the write-in text did not unpick it: ${pick(lists[1])}`);

  pageWindow.toggleSelect(lists[2].children[0], { target: lists[2].children[0] });
  boxes[0][0].value = 'bigger chart';
  boxes[1][0].value = ' keep the colors ';
  mockup.value = 'typed in the mockup';

  // The connection is lost before the send, for longer than the wait before the overlay. The overlay
  // stays off, so the user can still send the answers and then copy them.
  if (disconnected(run)) fail(`${language}: the disconnected overlay covered answers not sent yet`);
  if (button.textContent !== send) fail(`${language}: the send button said ${button.textContent}`);
  button.onclick();

  // No acknowledgement within 3 seconds: the answers appear for the user to paste, and still no overlay
  // covers them.
  const ackTimer = timers.find((timer) => timer.ms === 3000);
  if (!ackTimer) fail(`${language}: the send started no 3-second wait for the acknowledgement`);
  ackTimer.fn();
  const notice = body.children.at(-1);
  const [message, paste, copy] = notice.children;
  if (message.textContent !== lost) fail(`${language}: the paste notice said ${message.textContent}`);
  if (message.role !== 'alert' || copy['aria-live'] !== 'polite') fail(`${language}: a screen reader would not read the notice or the copy result`);
  if (disconnected(run)) fail(`${language}: the disconnected overlay covered the answers to paste`);

  // A reconnect sends the submission. The paste holds that same submission, as the JSON line that
  // wait-answers.mjs prints, and its acknowledgement removes the notice.
  timers.find((timer) => timer.ms === 500).fn();
  sockets.at(-1).onopen();
  const submission = sent.at(-1);
  const answers = JSON.stringify(submission.answers);
  const expected = JSON.stringify([
    { question: 'q1', choices: [], note: '14 days for teams' },
    { question: 'q2', choices: ['c'], note: '' },
    { question: 'q3', choices: ['e'], note: 'bigger chart' },
    { question: 'q4', choices: [], note: 'keep the colors' },
  ]);
  if (answers !== expected) fail(`${language}: sent ${answers}`);
  if (paste.value !== 'UI Buffet answers: ' + JSON.stringify(submission)) fail(`${language}: the paste held ${paste.value}`);
  sockets.at(-1).onmessage({ data: JSON.stringify({ type: 'answers-received', id: submission.id }) });
  if (body.children.includes(notice) || button.textContent !== received) fail(`${language}: a late acknowledgement left the paste notice or the button said ${button.textContent}`);
  if (!disconnected(run)) fail(`${language}: once the answers arrived, a lost connection showed no overlay`);
}

// Closes the page's socket and keeps it closed for 15 seconds, then says whether the overlay of a lost
// connection covers the page.
function disconnected(run) {
  const socket = run.sockets.at(-1);
  socket.onclose();
  run.clock += 15000;
  socket.onclose();
  return run.body.children.some((node) => node.id === 'bs-tombstone');
}

// A screen without questions has nothing to send, so the overlay covers it.
if (!disconnected(openPage(new Node('body'), 'en-US'))) fail('a lost connection showed no overlay on a screen without questions');

function onePage(navigatorExtras, copyCommandWorks) {
  const body = new Node('body');
  question(body, 'q1', 'options', false, ['a']);
  return openPage(body, 'en-US', navigatorExtras, copyCommandWorks);
}

function sendOne(navigatorExtras, copyCommandWorks) {
  const run = onePage(navigatorExtras, copyCommandWorks);
  run.button.onclick();
  return run;
}

// A send while the socket still connects waits until it opens, because a browser throws on send() then.
const early = onePage();
const [opening] = early.sockets;
opening.readyState = 0;
early.button.onclick();
if (early.sent.length) fail('the answers went out on a socket that was still connecting');
opening.readyState = 1;
opening.onopen();
if (early.sent.length !== 1) fail('the answers did not go out once the socket opened');

// Answers acknowledged within 3 seconds leave nothing to paste when the wait ends.
const onTime = sendOne();
onTime.sockets[0].onmessage({ data: JSON.stringify({ type: 'answers-received', id: onTime.sent[0].id }) });
onTime.timers.find((timer) => timer.ms === 3000).fn();
if (onTime.body.children.at(-1) !== onTime.button) fail('answers acknowledged in time still got the paste notice');

// The copy button says whether the line was copied, through the clipboard API or, without it, the old
// copy command. When both fail, it leaves the line selected and asks the user to copy it by hand.
async function copyResult(navigatorExtras, copyCommandWorks) {
  const run = sendOne(navigatorExtras, copyCommandWorks);
  run.timers.find((timer) => timer.ms === 3000).fn();
  const [, paste, copy] = run.body.children.at(-1).children;
  copy.onclick();
  await new Promise((resolve) => setImmediate(resolve));
  return { label: copy.textContent, selected: paste.selected, line: paste.value };
}
(async () => {
  const copied = [];
  const clipboard = await copyResult({ clipboard: { writeText: async (text) => { copied.push(text); } } });
  if (clipboard.label !== 'Copied ✓' || copied[0] !== clipboard.line) fail(`a clipboard copy said ${clipboard.label} and copied ${copied[0]}`);
  const command = await copyResult({}, true);
  if (command.label !== 'Copied ✓') fail(`a copy through the old command said ${command.label}`);
  const byHand = await copyResult({});
  if (byHand.label !== 'Press ⌘C or Ctrl+C to copy the selected text' || !byHand.selected) fail(`a failed copy said ${byHand.label}`);
})();
EOF

echo "select.test.sh: ok"
