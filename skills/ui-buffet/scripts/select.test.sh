#!/usr/bin/env bash
# Self-check for card selection in helper.js: a click inside a card's mockup (.card-image) tries
# the mockup and leaves the pick alone, in single and multiple choice, while a click on the rest
# of the card picks it. A click on the picked card unpicks it, in single choice too. A call without
# an event still picks or unpicks the card. Each choice list in a question block gets a hint that
# names one pick or several. helper.js runs in node with stand-ins for the few browser objects it
# touches.
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)

node - "$SCRIPT_DIR/helper.js" <<'EOF'
const fs = require('node:fs');
const vm = require('node:vm');

const noop = () => {};
const all = [];
function element(classes, parent, choice) {
  const node = {
    parent,
    classes: new Set(classes),
    dataset: choice ? { choice } : {},
    classList: {
      add: (name) => node.classes.add(name),
      remove: (name) => node.classes.delete(name),
      contains: (name) => node.classes.has(name),
      toggle: (name, force = !node.classes.has(name)) => (force ? node.classes.add(name) : node.classes.delete(name)),
    },
    closest(selector) {
      for (let at = node; at; at = at.parent) if (at.classes.has(selector.slice(1))) return at;
      return null;
    },
    querySelectorAll(selector) {
      const names = selector.split(',').map((part) => part.trim().slice(1));
      return all.filter((candidate) => {
        for (let at = candidate.parent; at; at = at.parent) if (at === node) return names.some((name) => candidate.classes.has(name));
        return false;
      });
    },
  };
  all.push(node);
  return node;
}
function card(container, choice) {
  const root = element(['card'], container, choice);
  const image = element(['card-image'], root);
  return { root, button: element([], image), body: element(['card-body'], root) };
}

const window = { location: { protocol: 'http:', host: 'test', reload: noop }, sessionStorage: { getItem: () => null, setItem: noop }, addEventListener: noop };
const document = { currentScript: null, readyState: 'loading', addEventListener: noop, querySelector: () => null, querySelectorAll: () => [] };
class WebSocket { send() {} close() {} }
vm.runInContext(fs.readFileSync(process.argv[2], 'utf8'), vm.createContext({
  window, document, WebSocket, navigator: { language: 'en' }, setTimeout: () => 0, clearTimeout: noop, setInterval: () => 0, console,
}));

const fail = (message) => { console.error(`select.test.sh: ${message}`); process.exit(1); };
const click = (part, root) => window.toggleSelect(root, { target: part });
const picked = (...cards) => cards.filter((c) => c.root.classes.has('selected')).map((c) => c.root.dataset.choice).join(' ');

const single = element(['cards'], null);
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

const multi = element(['cards'], null);
multi.dataset.multiselect = '';
const [c, d] = [card(multi, 'c'), card(multi, 'd')];
click(c.body, c.root);
click(d.body, d.root);
click(c.button, c.root);
if (picked(c, d) !== 'c d') fail(`a click in c's mockup changed the multiple choice to: ${picked(c, d)}`);
window.toggleSelect(c.root);
if (picked(c, d) !== 'd') fail(`a call without an event did not unpick c: ${picked(c, d)}`);
window.toggleSelect(c.root);
if (picked(c, d) !== 'c d') fail(`a second call without an event did not pick c again: ${picked(c, d)}`);

// Each .options or .cards list in a [data-question] block gets one hint just before it, in the
// browser's language. Cards name the description, because a click in the mockup never unpicks.
// A block with a text box says that writing there without a pick also answers.
function list(kind, multiselect, writable) {
  const block = { querySelector: (selector) => (selector === 'textarea' && writable ? {} : null) };
  const container = {
    classList: { contains: (name) => name === kind },
    dataset: multiselect ? { multiselect: '' } : {},
    closest: (selector) => (selector === '[data-question]' ? block : null),
  };
  container.parentNode = {
    insertBefore(hint, before) {
      if (before !== container) fail(`a hint went before another element than its ${kind} list`);
      container.hints = (container.hints || []).concat(hint.textContent);
    },
  };
  return container;
}
for (const [language, expected] of [
  ['en-US', ['◯ Pick one · click again to clear', '☐ Pick any · click again to clear', '◯ Pick one · click a card description again to clear', '◯ Pick one · click again to clear · or just write below']],
  ['ko-KR', ['◯ 하나만 선택 · 다시 누르면 해제', '☐ 여러 개 선택 가능 · 다시 누르면 해제', '◯ 하나만 선택 · 카드 설명을 다시 누르면 해제', '◯ 하나만 선택 · 다시 누르면 해제 · 고르지 않고 아래에 적기만 해도 됨']],
]) {
  const lists = [list('options', false), list('options', true), list('cards', false), list('options', false, true)];
  const page = {
    currentScript: null, readyState: 'complete', addEventListener: noop, getElementById: () => null,
    body: { appendChild: noop },
    createElement: () => ({ style: {} }),
    querySelector: (selector) => (selector === '[data-question]' ? {} : null),
    querySelectorAll: (selector) => (selector === '[data-question] .options, [data-question] .cards' ? lists : []),
  };
  vm.runInContext(fs.readFileSync(process.argv[2], 'utf8'), vm.createContext({
    window: { ...window }, document: page, WebSocket, navigator: { language }, setTimeout: () => 0, clearTimeout: noop, setInterval: () => 0, console,
  }));
  lists.forEach((one, at) => {
    if (String(one.hints) !== expected[at]) fail(`${language} hint ${at} was: ${one.hints}`);
  });
}
EOF

echo "select.test.sh: ok"
