#!/usr/bin/env node
const USAGE = `Usage:
  node check-colors.mjs series <background> <color> <color> [<color> ...]
  node check-colors.mjs text <background> <color> [<color> ...]

series: chart series in display order on their card (rule R25). Each color
        needs 3:1 WCAG contrast on the background, and each pair of
        neighbours needs CIE76 delta E of 40 or more.
text:   quiet text colors on one surface (rule R26). Each color needs 4.5:1
        WCAG contrast on the background.

Colors are #rgb or #rrggbb. Exit code: 0 pass, 1 a check failed, 2 bad input.`;

const MODES = {
  series: { minContrast: 3, minDelta: 40, minColors: 2 },
  text: { minContrast: 4.5, minDelta: null, minColors: 1 },
};

function fail(message) {
  console.error(`${message}\n\n${USAGE}`);
  process.exit(2);
}

function rgb(hex) {
  const m = /^#([\da-f]{3}|[\da-f]{6})$/i.exec(hex);
  if (!m) fail(`not a #rgb or #rrggbb color: ${hex}`);
  const digits = m[1].length === 3 ? [...m[1]].map((d) => d + d).join('') : m[1];
  return [0, 2, 4].map((i) => parseInt(digits.slice(i, i + 2), 16));
}

const linear = (c) => {
  const v = c / 255;
  return v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4;
};

function luminance(hex) {
  const [r, g, b] = rgb(hex).map(linear);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

function contrast(a, b) {
  const x = luminance(a);
  const y = luminance(b);
  return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05);
}

function lab(hex) {
  const [r, g, b] = rgb(hex).map(linear);
  const x = (r * 0.4124 + g * 0.3576 + b * 0.1805) / 0.95047;
  const y = r * 0.2126 + g * 0.7152 + b * 0.0722;
  const z = (r * 0.0193 + g * 0.1192 + b * 0.9505) / 1.08883;
  const f = (v) => (v > 0.008856 ? Math.cbrt(v) : 7.787 * v + 16 / 116);
  return [116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z))];
}

function deltaE(a, b) {
  const [l1, a1, b1] = lab(a);
  const [l2, a2, b2] = lab(b);
  return Math.hypot(l1 - l2, a1 - a2, b1 - b2);
}

const [modeName, background, ...colors] = process.argv.slice(2);
if (modeName === '-h' || modeName === '--help') {
  console.log(USAGE);
  process.exit(0);
}
const mode = MODES[modeName];
if (!mode) fail(`first argument must be "series" or "text", got: ${modeName ?? '(nothing)'}`);
if (!background) fail('give the background color');
if (colors.length < mode.minColors) fail(`${modeName} needs at least ${mode.minColors} color(s) after the background`);
[background, ...colors].forEach(rgb);

let failures = 0;

for (const color of colors) {
  const ratio = contrast(color, background);
  const ok = ratio >= mode.minContrast;
  if (!ok) failures += 1;
  console.log(`contrast  ${color} on ${background}  ${ratio.toFixed(2)}:1  ${ok ? 'ok' : `FAIL (< ${mode.minContrast}:1)`}`);
}

if (mode.minDelta !== null) {
  for (let i = 1; i < colors.length; i += 1) {
    const d = deltaE(colors[i - 1], colors[i]);
    const ok = d >= mode.minDelta;
    if (!ok) failures += 1;
    console.log(`deltaE    ${colors[i - 1]} -> ${colors[i]}  ${d.toFixed(1)}  ${ok ? 'ok' : `FAIL (< ${mode.minDelta})`}`);
  }
}

console.log(`result: ${failures === 0 ? 'pass' : 'fail'} (${failures} failure${failures === 1 ? '' : 's'})`);
process.exit(failures === 0 ? 0 : 1);
