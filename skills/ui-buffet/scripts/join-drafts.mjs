#!/usr/bin/env node
// Usage: node join-drafts.mjs <screen_dir> <page name> <concept number>...
// Checks drafts/c<N>.html beside screen_dir for each number, including that its CSS, scripts, and inline
// handlers stay inside its own card, joins head.html, the drafts in the order given, and tail.html, and renames the
// page into screen_dir under a name it never had.
// Any problem publishes nothing. Exit codes: 0 published, 1 a draft failed the check, 2 bad arguments.
import fs from 'node:fs';
import path from 'node:path';

const usage = (message) => {
  console.error(`${message}\nusage: node join-drafts.mjs <screen_dir> <page name> <concept number>...`);
  process.exit(2);
};
const [screenDir, pageName, ...numbers] = process.argv.slice(2);
if (!screenDir || numbers.length === 0) usage('missing arguments');
if (!/^[\w-]+\.html$/.test(pageName)) usage(`page name must look like concepts.html: ${pageName}`);
if (numbers.some((n) => !/^[1-9]\d*$/.test(n)) || new Set(numbers).size !== numbers.length) usage('concept numbers must be distinct positive integers');
const target = path.join(screenDir, pageName);
if (fs.existsSync(target)) usage(`${target} already exists; give this screen a new name`);

const draftsDir = path.join(path.dirname(path.resolve(screenDir)), 'drafts');
const TAG = /<(\/?)(div|style|script)\b[^>]*>/gi;
const withClass = (name) => `class="(?:[^"]*\\s)?${name}(?:\\s[^"]*)?"`;
const WHOLE_PAGE_ONLY = /<!doctype|<html\b|<head\b|<body\b|<title\b|<link\b|<script\b[^>]*\bsrc=/i;
const PICK_HANDLER = /\bonclick="toggleSelect\(\s*this\s*,\s*event\s*\)"/;
const KEYFRAME_STEP = /^(from|to|\d+(\.\d+)?%)$/i;
const DOCUMENT_USE = /\bdocument\b(?:\s*\.\s*(\w+)(\s*\(\s*(?:(['"`])([^'"`]*)\3)?)?)?/g;
const CREATES_NODE = /^create(Element|ElementNS|TextNode|DocumentFragment)$/;
const CLIMBS_OUT = /\.parent(?:Element|Node)\s*\??\.\s*parent(?:Element|Node)\b|\.ownerDocument\b|\.getRootNode\b|\.closest\s*\(\s*(['"`])[^'"`]*(?:\.cards?\b|\[data-(?:choice|question)\b)[^'"`]*\1/g;
const INLINE_HANDLER = /\son[a-z]+\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'=<>`]+))/gi;
const markupOf = (html) =>
  html.replace(/<!--[\s\S]*?-->/g, '').replace(/<(script|style)\b[^>]*>[\s\S]*?<\/\1>/gi, '');

const cardContent = (markup, cardTag) => {
  const start = markup.indexOf(cardTag);
  if (start < 0) return null;
  const inner = markup.slice(start + cardTag.length);
  let depth = 0;
  for (const tag of inner.matchAll(/<(\/?)div\b[^>]*>/gi)) {
    if (!tag[1]) depth += 1;
    else if (depth === 0) return inner.slice(0, tag.index);
    else depth -= 1;
  }
  return null;
};
const problems = [];

const cardTags = (html) => {
  const found = [];
  for (const [tag] of html.matchAll(/<[a-z][^>]*>/gi)) {
    const choice = tag.match(/\sdata-choice\s*=\s*["']?([^"'\s>]+)/i)?.[1] ?? null;
    const classes = tag.match(/\sclass\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'>]+))/i);
    const isCard = (classes?.[1] ?? classes?.[2] ?? classes?.[3] ?? '').split(/\s+/).includes('card');
    if (choice !== null || isCard) found.push({ tag, choice, isCard });
  }
  return found;
};
const read = (name) => {
  const file = path.join(draftsDir, name);
  if (fs.existsSync(file)) return fs.readFileSync(file, 'utf8');
  problems.push(`${name}: missing`);
  return null;
};

const nestingProblem = (html) => {
  let openDivs = 0;
  let rawTag = null;
  for (const [, closing, name] of html.replace(/<!--[\s\S]*?-->/g, '').matchAll(TAG)) {
    const tag = name.toLowerCase();
    if (rawTag) {
      if (closing && tag === rawTag) rawTag = null;
    } else if (tag !== 'div') {
      if (closing) return `</${tag}> without <${tag}>`;
      rawTag = tag;
    } else if (!closing) {
      openDivs += 1;
    } else if (openDivs-- === 0) {
      return '</div> closes a tag outside the card';
    }
  }
  if (rawTag) return `<${rawTag}> never closed`;
  return openDivs > 0 ? `${openDivs} <div> never closed` : null;
};

const reachProblems = (code, ownRoot, n) => {
  const found = [];
  for (const [use, member = '', call, , query] of code.matchAll(DOCUMENT_USE)) {
    const startsAtOwnRoot = /^querySelector(All)?$/.test(member) && ownRoot.test(query ?? '');
    if (!(startsAtOwnRoot || (CREATES_NODE.test(member) && call))) found.push(`reaches outside .c${n}-root: ${use.trim()}`);
  }
  for (const [climb] of code.matchAll(CLIMBS_OUT)) found.push(`climbs above .c${n}-root: ${climb}`);
  return found;
};

const isolationProblems = (html, markup, n) => {
  const found = [];
  const ownRoot = new RegExp(`^\\.c${n}-root(\\s[^,]*)?$`);
  const wholePage = html.match(WHOLE_PAGE_ONLY);
  if (wholePage) found.push(`holds ${wholePage[0]}, which only a whole page may hold`);
  for (const [, rawCss] of html.matchAll(/<style\b[^>]*>([\s\S]*?)<\/style>/gi)) {
    const css = rawCss.replace(/\/\*[\s\S]*?\*\//g, '');
    const imported = css.match(/@import\b[^;{}]*/i);
    if (imported) found.push(`style holds ${imported[0].trim()}, which loads a page-level stylesheet`);
    for (const [, prelude] of css.matchAll(/([^{};]+)\{/g)) {
      const selectors = prelude.trim();
      if (selectors.startsWith('@')) continue;
      for (const selector of selectors.split(',').map((one) => one.trim())) {
        if (!selector.startsWith(`.c${n}-`) && !KEYFRAME_STEP.test(selector)) found.push(`selector "${selector}" does not start with .c${n}-`);
      }
    }
  }
  for (const [, js] of html.matchAll(/<script\b[^>]*>([\s\S]*?)<\/script>/gi)) {
    for (const problem of reachProblems(js, ownRoot, n)) found.push(`script ${problem}`);
  }
  for (const [, doubleQuoted, singleQuoted, unquoted] of markup.matchAll(INLINE_HANDLER)) {
    for (const problem of reachProblems(doubleQuoted ?? singleQuoted ?? unquoted ?? '', ownRoot, n)) found.push(`inline handler ${problem}`);
  }
  return [...new Set(found)];
};

const head = read('head.html');
const cards = numbers.map((n) => {
  const name = `c${n}.html`;
  const html = read(name);
  if (html === null) return '';
  const nesting = nestingProblem(html);
  if (nesting) problems.push(`${name}: ${nesting}`);
  const markup = markupOf(html);
  for (const problem of isolationProblems(html, markup, n)) problems.push(`${name}: ${problem}`);
  const found = cardTags(markup);
  const cards = found.filter((one) => one.isCard);
  const rootCard = cards.length === 1 && /^<div\b/i.test(cards[0].tag) ? cards[0] : null;
  if (cards.length > 1) problems.push(`${name}: needs exactly one card root, and it holds other card elements`);
  else if (!rootCard) problems.push(`${name}: needs one <div class="card" data-choice="c${n}">`);
  else if (rootCard.choice === null) problems.push(`${name}: the card has no data-choice="c${n}"`);
  else if (rootCard.choice !== `c${n}`) problems.push(`${name}: the card holds data-choice="${rootCard.choice}" instead of "c${n}"`);
  else if (found.filter((one) => one.choice !== null).length > 1) problems.push(`${name}: needs exactly one data-choice, and it holds others`);
  else if (!PICK_HANDLER.test(rootCard.tag)) problems.push(`${name}: the card needs onclick="toggleSelect(this, event)"`);
  const content = rootCard ? cardContent(markup, rootCard.tag) : null;
  for (const part of ['card-image', 'card-body']) {
    if (content !== null && !new RegExp(withClass(part)).test(content)) problems.push(`${name}: needs a ${part} inside the card`);
  }
  return html;
});
const tail = read('tail.html');

if (problems.length > 0) {
  console.error(problems.join('\n'));
  console.error('Nothing was published.');
  process.exit(1);
}

const joined = path.join(draftsDir, pageName);
fs.writeFileSync(joined, head + cards.join('') + tail);
fs.renameSync(joined, target);
console.log(`published ${target}: ${numbers.map((n) => `c${n}`).join(' ')}`);
