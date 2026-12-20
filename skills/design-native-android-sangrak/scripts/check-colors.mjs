#!/usr/bin/env node
import fs from 'node:fs';

const USAGE = `Usage:
  node check-colors.mjs text <background> <color> [<color> ...]
  node check-colors.mjs ui <background> <color> [<color> ...]
  node check-colors.mjs parity <light-colors.xml> <dark-colors.xml>

text:   readable text colors on one opaque surface (rule R4, >= 4.5:1 WCAG AA).
ui:     non-text UI controls, icons, focus rings, or large text on one surface (rule R4, >= 3.0:1).
parity: verifies every <color name="..."> in light XML exists in dark XML and vice versa (rule R4).

Colors accept #rgb, #rrggbb, or Android #aarrggbb (composited over <background>).
Exit code: 0 pass, 1 a check failed, 2 bad input.`;

const CONTRAST_MODES = {
  text: { minContrast: 4.5 },
  ui: { minContrast: 3.0 },
};

function fail(message) {
  console.error(`${message}\n\n${USAGE}`);
  process.exit(2);
}

function parseColor(hex) {
  const m = /^#([\da-f]{3}|[\da-f]{6}|[\da-f]{8})$/i.exec(hex);
  if (!m) fail(`not a #rgb, #rrggbb, or #aarrggbb color: ${hex}`);
  const raw = m[1];
  if (raw.length === 3) {
    const [r, g, b] = [...raw].map((d) => parseInt(d + d, 16));
    return { a: 1, r, g, b };
  }
  if (raw.length === 6) {
    return {
      a: 1,
      r: parseInt(raw.slice(0, 2), 16),
      g: parseInt(raw.slice(2, 4), 16),
      b: parseInt(raw.slice(4, 6), 16),
    };
  }
  return {
    a: parseInt(raw.slice(0, 2), 16) / 255,
    r: parseInt(raw.slice(2, 4), 16),
    g: parseInt(raw.slice(4, 6), 16),
    b: parseInt(raw.slice(6, 8), 16),
  };
}

function composite(fg, bg) {
  const a = fg.a;
  return {
    a: 1,
    r: fg.r * a + bg.r * (1 - a),
    g: fg.g * a + bg.g * (1 - a),
    b: fg.b * a + bg.b * (1 - a),
  };
}

const linear = (c) => {
  const v = c / 255;
  return v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4;
};

function luminance(c) {
  return 0.2126 * linear(c.r) + 0.7152 * linear(c.g) + 0.0722 * linear(c.b);
}

function contrast(fg, bg) {
  const x = luminance(composite(fg, bg));
  const y = luminance(bg);
  return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05);
}

function parseColorXml(filePath) {
  let xml;
  try {
    xml = fs.readFileSync(filePath, 'utf8');
  } catch (error) {
    fail(`cannot read ${filePath}: ${error.message}`);
  }
  const stripped = xml.replace(/<!--[\s\S]*?-->/g, '');
  const map = new Map();
  const re = /<color\s+[^>]*name="([^"]+)"[^>]*>([^<]+)<\/color>/g;
  for (const match of stripped.matchAll(re)) {
    const name = match[1].trim();
    const value = match[2].trim();
    if (!value.startsWith('@')) parseColor(value);
    map.set(name, value);
  }
  if (map.size === 0) fail(`no <color> elements found in ${filePath}`);
  return map;
}

const [modeName, ...rest] = process.argv.slice(2);
if (modeName === '-h' || modeName === '--help') {
  console.log(USAGE);
  process.exit(0);
}

if (modeName === 'parity') {
  if (rest.length !== 2) fail('parity needs <light-colors.xml> <dark-colors.xml>');
  const [lightPath, darkPath] = rest;
  const light = parseColorXml(lightPath);
  const dark = parseColorXml(darkPath);
  let failures = 0;

  for (const name of light.keys()) {
    if (!dark.has(name)) {
      failures += 1;
      console.log(`missing-dark   ${name}  (present in ${lightPath}, missing in ${darkPath})`);
    }
  }
  for (const name of dark.keys()) {
    if (!light.has(name)) {
      failures += 1;
      console.log(`missing-light  ${name}  (present in ${darkPath}, missing in ${lightPath})`);
    }
  }

  console.log(`tokens: light=${light.size} dark=${dark.size}`);
  console.log(`result: ${failures === 0 ? 'pass' : 'fail'} (${failures} failure${failures === 1 ? '' : 's'})`);
  process.exit(failures === 0 ? 0 : 1);
}

const mode = CONTRAST_MODES[modeName];
if (!mode) fail(`first argument must be "text", "ui", or "parity", got: ${modeName ?? '(nothing)'}`);

const [backgroundHex, ...colorHexes] = rest;
if (!backgroundHex) fail('give the background color');
if (colorHexes.length < 1) fail(`${modeName} needs at least 1 color after the background`);

const bg = parseColor(backgroundHex);
if (bg.a < 1) fail(`background must be opaque (#rgb or #rrggbb), got: ${backgroundHex}`);

let failures = 0;
for (const hex of colorHexes) {
  const fg = parseColor(hex);
  const ratio = contrast(fg, bg);
  const ok = ratio >= mode.minContrast;
  if (!ok) failures += 1;
  console.log(`${modeName.padEnd(8)} ${hex} on ${backgroundHex}  ${ratio.toFixed(2)}:1  ${ok ? 'ok' : `FAIL (< ${mode.minContrast}:1)`}`);
}

console.log(`result: ${failures === 0 ? 'pass' : 'fail'} (${failures} failure${failures === 1 ? '' : 's'})`);
process.exit(failures === 0 ? 0 : 1);
