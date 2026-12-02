#!/usr/bin/env node
// File mode for the browser preview: builds one standalone HTML file from a
// screen, so the user can open the concepts without the preview server.
// A content fragment gets the same frame that server.cjs adds; a full document
// keeps its own markup. Nothing records clicks in a file, so a click on a card
// only highlights it and the user answers in the terminal.
//
// Usage: render-file.mjs <screen.html> --project-dir <path>
import { chmodSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { basename, dirname, join, resolve } from 'node:path';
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

const raw = readFileSync(screen, 'utf-8');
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
const out = join(outDir, basename(screen));
writeFileSync(out, html);
chmodSync(out, 0o600); // writeFileSync keeps the mode of a file that already exists
console.log(out);
