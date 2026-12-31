#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)

node - "$SCRIPT_DIR/helper.js" "$SCRIPT_DIR/frame-template.html" <<'EOF'
const fs = require('node:fs');
const vm = require('node:vm');

const noop = () => {};
const fail = (message) => { console.error(`select.test.sh: ${message}`); process.exit(1); };

class Node {
  static TEXT_NODE = 3;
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
  get childNodes() { return [{ nodeType: Node.TEXT_NODE, data: this.text }, ...this.children]; }
  get textContent() { return this.text + this.children.map((child) => child.textContent).join(''); }
  set textContent(value) { this.text = value; this.children = []; }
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
const document = { currentScript: null, readyState: 'loading', addEventListener: noop, querySelector: () => null, querySelectorAll: () => [] };
class WebSocket { send() {} close() {} }
const load = (overrides) => vm.runInContext(fs.readFileSync(process.argv[2], 'utf8'), vm.createContext({
  window, document, Node, WebSocket, navigator: { language: 'en' }, setTimeout: () => 0, clearTimeout: noop, setInterval: () => 0, console, ...overrides,
}));
load({});

function card(container, choice) {
  const root = add('div', 'card', container, { choice });
  return { root, button: add('button', '', add('div', 'card-image', root)), body: add('div', 'card-body', root) };
}
const click = (part, root) => window.toggleSelect(root, { target: part });
const picked = (...cards) => cards.filter((c) => c.root.classes.has('selected')).map((c) => c.root.dataset.choice).join(' ');

const single = add('div', 'cards');
const [a, b] = [card(single, 'a'), card(single, 'b')];
click(a.body, a.root);
click(b.button, b.root);
if (picked(a, b) !== 'a') fail(`a click in b's mockup changed the pick to: ${picked(a, b)}`);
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

function question(body, slug, kind, multiselect, choices) {
  const block = add('section', 'section', body, { question: slug });
  const list = add('div', kind, block, multiselect ? { multiselect: '' } : {});
  choices.forEach((choice, at) => {
    const item = add('div', kind === 'cards' ? 'card' : 'option', list, { choice });
    if (kind === 'options') add('div', 'letter', item).textContent = String.fromCharCode(65 + at);
  });
  return list;
}

function openPage(body, language, navigatorExtras = {}, copyCommandWorks = false) {
  const run = { body, head: new Node('head'), sent: [], sockets: [], timers: [], clock: 0, window: { ...window } };
  class Socket {
    static OPEN = 1;
    constructor() { this.readyState = Socket.OPEN; run.sockets.push(this); }
    send(data) { run.sent.push(JSON.parse(data)); }
    close() {}
  }
  const page = {
    currentScript: null, readyState: 'complete', addEventListener: (type, listener) => { run[type] = listener; }, getElementById: () => null, body, head: run.head,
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

for (const [language, hints, own, comment, send, received, lost, marks] of [
  ['en-US', ['◯ Pick one · click again to clear', '☐ Pick any · click again to clear', '◯ Pick one · click a description box to pick, again to clear · or just write below\n※ The mockup area is for trying only; clicking it never picks', '◯ Pick one · click a description box to pick, again to clear · or just write below\n※ The mockup area is for trying only; clicking it never picks'], 'Write your own', 'Comments or anything to add', 'Send answers', 'Sent ✓', 'The connection to the server seems lost. Copy the answers below and paste them into your conversation with the agent.', 'Try only|Pick this concept|✓ Picked · click again to clear'],
  ['ko-KR', ['◯ 하나만 선택 · 다시 누르면 해제', '☐ 여러 개 선택 가능 · 다시 누르면 해제', '◯ 하나만 선택 · 설명 상자를 누르면 선택, 다시 누르면 해제 · 고르지 않고 아래에 적기만 해도 됨\n※ 목업 영역은 체험용이며 눌러도 선택되지 않습니다', '◯ 하나만 선택 · 설명 상자를 누르면 선택, 다시 누르면 해제 · 고르지 않고 아래에 적기만 해도 됨\n※ 목업 영역은 체험용이며 눌러도 선택되지 않습니다'], '직접 입력', '의견이나 덧붙일 말', '답변 보내기', '보냈습니다 ✓', '서버 연결이 끊긴 것 같습니다. 아래 답변을 복사해 에이전트와 나누는 대화에 직접 붙여넣어 주세요.', '체험 전용|이 시안 선택|✓ 선택됨 · 다시 누르면 해제'],
]) {
  const body = new Node('body');
  const lists = [
    question(body, 'q1', 'options', false, ['a', 'b']),
    question(body, 'q2', 'options', true, ['c', 'd']),
    question(body, 'q3', 'cards', false, ['e']),
    question(body, 'q4', 'cards', false, ['f']),
  ];
  const marked = lists[3].children[0];
  const mockup = add('textarea', '', add('div', 'card-image', marked));
  add('div', 'card-body', marked);
  const run = openPage(body, language);
  const marks4 = [...marked.querySelectorAll('.try-tag'), ...marked.querySelectorAll('.pick-bar span')].map((node) => node.textContent).join('|');
  if (marks4 !== marks) fail(`${language}: the card's try-only tag and pick bar said ${marks4}`);
  const styles = run.head.children.filter((node) => node.tagName === 'style' && node.textContent.includes('.pick-bar'));
  if (styles.length !== 1) fail(`${language}: the helper added ${styles.length} pick row stylesheets, not one`);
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

  if (disconnected(run)) fail(`${language}: the disconnected overlay covered answers not sent yet`);
  if (button.textContent !== send) fail(`${language}: the send button said ${button.textContent}`);
  button.onclick();

  const ackTimer = timers.find((timer) => timer.ms === 3000);
  if (!ackTimer) fail(`${language}: the send started no 3-second wait for the acknowledgement`);
  ackTimer.fn();
  const notice = body.children.at(-1);
  const [message, paste, copy] = notice.children;
  if (message.textContent !== lost) fail(`${language}: the paste notice said ${message.textContent}`);
  if (message.role !== 'alert' || copy['aria-live'] !== 'polite') fail(`${language}: a screen reader would not read the notice or the copy result`);
  if (disconnected(run)) fail(`${language}: the disconnected overlay covered the answers to paste`);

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
  const buttonStyles = [button.style.cssText, copy.style.cssText, button.style.background].join(';');
  if (buttonStyles.includes('var(')) fail(`${language}: white button text sits on a color that the page can make pale: ${buttonStyles}`);
  if (!/background:transparent;color:inherit/.test(paste.style.cssText)) fail(`${language}: the answers to paste do not use the page's own pair of text and background: ${paste.style.cssText}`);
  if (!disconnected(run)) fail(`${language}: once the answers arrived, a lost connection showed no overlay`);
}

function disconnected(run) {
  const socket = run.sockets.at(-1);
  socket.onclose();
  run.clock += 15000;
  socket.onclose();
  return run.body.children.some((node) => node.id === 'bs-tombstone');
}

if (!disconnected(openPage(new Node('body'), 'en-US'))) fail('a lost connection showed no overlay on a screen without questions');

const lookalike = new Node('body');
const [outerCard] = question(lookalike, 'q1', 'cards', false, ['a', 'b']).children;
const shot = add('div', 'card-image', outerCard);
const innerCard = add('div', 'card selected', add('div', 'cards', shot), { choice: 'inner' });
add('div', 'card-body', innerCard).textContent = 'Aatrox 51% ';
const innerOptions = add('div', 'options', shot);
add('textarea', 'comment', shot).value = 'typed in the mockup';
const description = add('div', 'card-body', outerCard);
description.textContent = 'A. My recommendation';
const lookalikeRun = openPage(lookalike, 'en-US');
const parentsOf = (selector) => lookalike.querySelectorAll(selector).map((node) => node.parentNode);
if (parentsOf('.pick-bar').length !== 1 || parentsOf('.pick-bar')[0] !== description) fail('the pick bar is not in the description alone when the mockup has a card-body of its own');
if (parentsOf('.try-tag').length !== 1 || parentsOf('.try-tag')[0] !== shot) fail('the try-only tag is not on the mockup alone when the mockup has cards of its own');
if (innerOptions.children.length || shot.querySelector('p')) fail('the helper added a hint or a write-in answer to a list inside a mockup');
if (innerCard.classes.has('pick-card')) fail('the helper marked a card inside a mockup');
const [{ textContent: pickRowCss }] = lookalikeRun.head.children;
if (/\.card(-body|-image)?(?![\w-])/.test(pickRowCss)) fail('the pick row styles reach a card inside a mockup');
const frameCss = fs.readFileSync(process.argv[3], 'utf8').replace(/\.mock-[\w-]+ \{[^}]*\}/g, '');
const paleRisks = (pickRowCss + frameCss).split('}').filter((rule) => /[^-]color: (#fff|white)/.test(rule) && /background: var\(/.test(rule));
if (paleRisks.length) fail(`white text sits on a color that the page can make pale: ${paleRisks.map((rule) => rule.trim())}`);
lookalikeRun.window.toggleSelect(outerCard, { target: description });
if (!innerCard.classes.has('selected')) fail('a pick cleared the selected card inside the mockup');
add('button', 'pick-bar', shot).textContent = 'Lock in ';
lookalikeRun.click({ target: description });
const { text: clickText } = lookalikeRun.sent.at(-1);
if (clickText !== 'Aatrox 51% Lock in A. My recommendation') fail(`a click on a card did not record exactly the text the agent wrote: ${clickText}`);
lookalikeRun.button.onclick();
const lookalikeAnswers = JSON.stringify(lookalikeRun.sent.at(-1).answers);
if (lookalikeAnswers !== '[{"question":"q1","choices":["a"],"note":""}]') fail(`a mockup with class names of the card contract sent ${lookalikeAnswers}`);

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

const early = onePage();
const [opening] = early.sockets;
opening.readyState = 0;
early.button.onclick();
if (early.sent.length) fail('the answers went out on a socket that was still connecting');
opening.readyState = 1;
opening.onopen();
if (early.sent.length !== 1) fail('the answers did not go out once the socket opened');

const onTime = sendOne();
onTime.sockets[0].onmessage({ data: JSON.stringify({ type: 'answers-received', id: onTime.sent[0].id }) });
onTime.timers.find((timer) => timer.ms === 3000).fn();
if (onTime.body.children.at(-1) !== onTime.button) fail('answers acknowledged in time still got the paste notice');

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
