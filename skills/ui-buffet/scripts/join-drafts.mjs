#!/usr/bin/env node
// Usage: node join-drafts.mjs <screen_dir> <page name> <concept number>...
// Checks drafts/c<N>.html beside screen_dir for each number, joins head.html, the drafts in the
// order given, and tail.html, and renames the page into screen_dir under a name it never had.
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
const TAGS = [
  ['div', /<div[\s>]/g, /<\/div>/g],
  ['style', /<style[\s>]/g, /<\/style>/g],
  ['script', /<script[\s>]/g, /<\/script>/g],
];
const count = (text, pattern) => (text.match(pattern) ?? []).length;
const problems = [];
const read = (name) => {
  const file = path.join(draftsDir, name);
  if (fs.existsSync(file)) return fs.readFileSync(file, 'utf8');
  problems.push(`${name}: missing`);
  return '';
};

const head = read('head.html');
const cards = numbers.map((n) => {
  const name = `c${n}.html`;
  const text = read(name);
  if (!text) return '';
  for (const [tag, open, close] of TAGS) {
    const opened = count(text, open);
    const closed = count(text, close);
    if (opened !== closed) problems.push(`${name}: ${opened} <${tag}> opened, ${closed} closed`);
  }
  if (count(text, new RegExp(`data-choice="c${n}"`, 'g')) !== 1) problems.push(`${name}: needs exactly one data-choice="c${n}"`);
  return text;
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
