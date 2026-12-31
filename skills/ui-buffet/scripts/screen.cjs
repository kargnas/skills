const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

function isRegularFileInsideContentDir(contentDir, filePath) {
  let stat, realContentDir, realFilePath;
  try {
    stat = fs.lstatSync(filePath);
    if (stat.isSymbolicLink()) return false;
    if (!stat.isFile()) return false;
    if (stat.nlink !== 1) return false;
    realContentDir = fs.realpathSync(contentDir);
    realFilePath = fs.realpathSync(filePath);
  } catch (e) {
    return false;
  }
  return realFilePath.startsWith(realContentDir + path.sep);
}

function currentScreen(contentDir) {
  const newest = fs.readdirSync(contentDir)
    .filter(f => !f.startsWith('.') && f.endsWith('.html'))
    .map(f => path.join(contentDir, f))
    .filter(fp => isRegularFileInsideContentDir(contentDir, fp))
    .map(fp => ({ fp, mtime: fs.statSync(fp).mtime.getTime() }))
    .sort((a, b) => b.mtime - a.mtime)[0];
  if (!newest) return { raw: null, id: '' };
  const raw = fs.readFileSync(newest.fp, 'utf-8');
  const hash = crypto.createHash('sha256').update(raw).digest('hex').slice(0, 12);
  return { raw, id: path.basename(newest.fp) + '#' + hash };
}

const QUESTION_ATTRIBUTE = /<[a-z][^\s<>/]*(?:\s+[^\s"'<>/=]+(?:\s*=\s*(?:"[^"]*"|'[^']*'|[^\s"'<>]+))?)*?\s+data-question(?=[\s=/>])/i;

function asksQuestions(raw) {
  return QUESTION_ATTRIBUTE.test(raw);
}

module.exports = { isRegularFileInsideContentDir, currentScreen, asksQuestions };
