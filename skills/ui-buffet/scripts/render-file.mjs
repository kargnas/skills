#!/usr/bin/env node
// File mode for the browser preview: builds one standalone HTML file from a
// screen, so the user can open the concepts without the preview server.
// A content fragment gets the same frame that server.cjs adds; a full document
// keeps its own markup. Nothing records clicks in a file, so a click on a card
// only highlights it and the user answers in the terminal.
//
// Usage: render-file.mjs <screen.html> --project-dir <path>
import { chmodSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { basename, dirname, extname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const args = process.argv.slice(2);
const dirFlag = args.indexOf('--project-dir');
const projectDir = dirFlag === -1 ? undefined : args[dirFlag + 1];
const screen = args.find((arg, i) => !arg.startsWith('--') && (dirFlag === -1 || i !== dirFlag + 1));
if (!screen || !projectDir) {
  console.error('usage: render-file.mjs <screen.html> --project-dir <path>');
  process.exit(2);
}

// The selection part of helper.js, without the click event that only the server records.
const selection = `<script>
window.toggleSelect = function (el) {
  const container = el.closest('.options') || el.closest('.cards');
  const multi = container && container.dataset.multiselect !== undefined;
  if (container && !multi) container.querySelectorAll('.option, .card').forEach((o) => o.classList.remove('selected'));
  if (multi) el.classList.toggle('selected');
  else el.classList.add('selected');
};
</script>
`;

// The built file lives in another folder than the screen, and browsers block fonts that a
// file:// page loads, so every local image or font goes into the page as a data URL.
const TYPES = {
  '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.gif': 'image/gif',
  '.webp': 'image/webp', '.avif': 'image/avif', '.svg': 'image/svg+xml',
  '.woff': 'font/woff', '.woff2': 'font/woff2', '.ttf': 'font/ttf', '.otf': 'font/otf',
};
const screenDir = dirname(resolve(screen));
function embed(url) {
  // data:, https:, protocol-relative, and in-page references (an SVG gradient's url(#id)) work as they are.
  if (/^([a-z][a-z0-9+.-]*:|\/\/|#)/i.test(url)) return url;
  const file = resolve(screenDir, decodeURI(url.split(/[?#]/)[0]));
  let data;
  try {
    data = readFileSync(file);
  } catch (err) {
    // A server path such as /files/<name> has no file here; stop instead of building a page with a broken asset.
    console.error(`render-file.mjs: cannot embed ${url} (${file}): ${err.code}`);
    process.exit(1);
  }
  return `data:${TYPES[extname(file).toLowerCase()] || 'application/octet-stream'};base64,${data.toString('base64')}`;
}

const raw = readFileSync(screen, 'utf-8')
  .replace(/(\bsrc\s*=\s*)(["'])(.*?)\2/gi, (_, attr, q, url) => attr + q + embed(url) + q)
  // srcset lists "<url> <descriptor>" candidates, split by commas and possibly over several lines. A URL
  // runs until whitespace, as in the HTML parser, so the comma inside a data URL stays part of it.
  .replace(/(\bsrcset\s*=\s*)(["'])([\s\S]*?)\2/gi, (_, attr, q, list) =>
    attr + q + list.replace(/(^|,)(\s*)([^\s,][^\s]*?)(?=,?(?:\s|$))/g, (__, sep, space, url) => sep + space + embed(url)) + q)
  .replace(/(url\(\s*)(["']?)([^"')]+?)\2(\s*\))/gi, (_, open, q, url, close) => open + q + embed(url) + q + close);
const head = raw.trimStart().toLowerCase();
let html = raw;
// Same test as isFullDocument() in server.cjs.
if (!head.startsWith('<!doctype') && !head.startsWith('<html')) {
  html = readFileSync(join(dirname(fileURLToPath(import.meta.url)), 'frame-template.html'), 'utf-8')
    // The status line reports the server connection, which a file never has.
    .replace(/<div class="status">[^<]*<\/div>/, '')
    .replace('<!-- CONTENT -->', () => raw);
}
// Like server.cjs with its helper, add the script to both kinds of screen. The last </body>
// is the page's own, even when the screen shows one inside an example.
const end = html.lastIndexOf('</body>');
html = end === -1 ? html + selection : html.slice(0, end) + selection + html.slice(end);

// Concepts can show unreleased work, so keep them owner-only, as start-server.sh does with umask 077.
process.umask(0o077);
const outDir = join(resolve(projectDir), '.agents', 'ai-tasks', 'ui-buffet');
mkdirSync(outDir, { recursive: true });
chmodSync(outDir, 0o700); // the folder can predate this script
// Session files stay out of the project's commits, as start-server.sh does.
writeFileSync(join(outDir, '.gitignore'), '*\n');
// Every session of a project builds into this folder. A path the user was given must keep
// showing what it showed, so a taken name gets a number instead of being overwritten.
const ext = extname(screen);
let out;
for (let n = 1; !out; n++) {
  const candidate = join(outDir, n === 1 ? basename(screen) : `${basename(screen, ext)}-${n}${ext}`);
  try {
    writeFileSync(candidate, html, { flag: 'wx' }); // creates the file, so umask 077 makes it 600
    out = candidate;
  } catch (err) {
    if (err.code !== 'EEXIST') throw err;
  }
}
console.log(out);
