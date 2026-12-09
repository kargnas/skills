#!/usr/bin/env bash
# Self-check for choice selection in helper.js: a click inside a card's mockup (.card-image) tries
# the mockup and leaves the pick alone, in single and multiple choice, while a click on the rest
# of the card picks it. A click on the picked card unpicks it, in single choice too. A call without
# an event still picks or unpicks the card. Each choice list in a question block gets a hint that
# names one pick or several, each text choice list ends with a write-in answer whose text is sent
# while it is picked, and each card block gets a comment box. helper.js runs in node on a small
# stand-in page.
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
  focus() { this.focused = true; }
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
vm.runInContext(fs.readFileSync(process.argv[2], 'utf8'), vm.createContext({
  window, document, WebSocket, navigator: { language: 'en' }, setTimeout: () => 0, clearTimeout: noop, setInterval: () => 0, console,
}));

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

// The rest runs helper.js on a whole page in each language.
function question(body, slug, kind, multiselect, choices, textarea) {
  const block = add('section', 'section', body, { question: slug });
  const list = add('div', kind, block, multiselect ? { multiselect: '' } : {});
  choices.forEach((choice, at) => {
    const item = add('div', kind === 'cards' ? 'card' : 'option', list, { choice });
    if (kind === 'options') add('div', 'letter', item).textContent = String.fromCharCode(65 + at);
  });
  if (textarea) add('textarea', '', block);
  return list;
}

// Each .options or .cards list in a [data-question] block gets one hint just before it, in the
// browser's language. Cards name the description, because a click in the mockup never unpicks.
// A block with a text box says that writing there without a pick also answers. Each .options list
// ends with a write-in answer: only its text picks it, in single choice it replaces the other
// picks, and its text is sent as the block's note only while it is picked. Each .cards block gets
// a comment box when it has none, so a concept pick can always carry a comment.
for (const [language, hints, own, comment] of [
  ['en-US', ['◯ Pick one · click again to clear', '☐ Pick any · click again to clear', '◯ Pick one · click a card description again to clear · or just write below', '◯ Pick one · click a card description again to clear · or just write below', '◯ Pick one · click again to clear · or just write below'], 'Write your own', 'Comments or anything to add'],
  ['ko-KR', ['◯ 하나만 선택 · 다시 누르면 해제', '☐ 여러 개 선택 가능 · 다시 누르면 해제', '◯ 하나만 선택 · 카드 설명을 다시 누르면 해제 · 고르지 않고 아래에 적기만 해도 됨', '◯ 하나만 선택 · 카드 설명을 다시 누르면 해제 · 고르지 않고 아래에 적기만 해도 됨', '◯ 하나만 선택 · 다시 누르면 해제 · 고르지 않고 아래에 적기만 해도 됨'], '직접 입력', '의견이나 덧붙일 말'],
]) {
  const body = new Node('body');
  const lists = [
    question(body, 'q1', 'options', false, ['a', 'b']),
    question(body, 'q2', 'options', true, ['c', 'd']),
    question(body, 'q3', 'cards', false, ['e']),
    question(body, 'q4', 'cards', false, ['f'], true),
    question(body, 'q5', 'options', false, ['g'], true),
  ];
  const sent = [];
  class Socket { send(data) { sent.push(JSON.parse(data)); } close() {} }
  const page = {
    currentScript: null, readyState: 'complete', addEventListener: noop, getElementById: () => null, body,
    createElement: (tag) => new Node(tag),
    querySelector: (selector) => body.querySelector(selector),
    querySelectorAll: (selector) => body.querySelectorAll(selector),
  };
  const pageWindow = { ...window };
  vm.runInContext(fs.readFileSync(process.argv[2], 'utf8'), vm.createContext({
    window: pageWindow, document: page, WebSocket: Socket, navigator: { language }, setTimeout: () => 0, clearTimeout: noop, setInterval: () => 0, console,
  }));
  lists.forEach((list, at) => {
    const siblings = list.parentNode.children;
    const hint = siblings[siblings.indexOf(list) - 1];
    if (!hint || hint.textContent !== hints[at]) fail(`${language} hint ${at} was: ${hint && hint.textContent}`);
  });

  const writeIns = body.querySelectorAll('.write-in');
  if (String(writeIns.map((option) => lists.indexOf(option.parentNode) + (option === option.parentNode.children.at(-1) ? '' : '?'))) !== '0,1,4') {
    fail(`${language}: the write-in answers are not the last answers of the three text lists`);
  }
  const [one, any, five] = writeIns;
  const [oneInput, anyInput, fiveInput] = writeIns.map((option) => option.querySelector('input'));
  if (one.querySelector('.letter').textContent !== 'C') fail(`${language}: the write-in letter was ${one.querySelector('.letter').textContent}`);
  if (oneInput.placeholder !== own || oneInput['aria-label'] !== own) fail(`${language}: the write-in placeholder or label was ${oneInput.placeholder}, ${oneInput['aria-label']}`);

  const boxes = lists.slice(2, 4).map((list) => list.parentNode.querySelectorAll('textarea'));
  if (boxes.some((found) => found.length !== 1)) fail(`${language}: card blocks have ${boxes.map((found) => found.length)} text boxes, not one each`);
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
  type(fiveInput, 'mine');
  lists[4].parentNode.querySelector('textarea').value = 'and a note';

  body.children.find((node) => node.tagName === 'button').onclick();
  const answers = JSON.stringify(sent.at(-1).answers);
  const expected = JSON.stringify([
    { question: 'q1', choices: [], note: '14 days for teams' },
    { question: 'q2', choices: ['c'], note: '' },
    { question: 'q3', choices: ['e'], note: 'bigger chart' },
    { question: 'q4', choices: [], note: 'keep the colors' },
    { question: 'q5', choices: [], note: 'mine\nand a note' },
  ]);
  if (answers !== expected) fail(`${language}: sent ${answers}`);
}
EOF

echo "select.test.sh: ok"
