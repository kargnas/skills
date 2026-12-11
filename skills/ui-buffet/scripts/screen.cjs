// Which screen the preview shows, as one rule for server.cjs, which serves the screen, and for
// wait-answers.mjs, which waits for the answers sent from it. Two copies of the rule could
// disagree, and the waiter would then wait for a screen that the user never saw.
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

// Serve only regular files that really live in the content folder: no directories, and no
// symlinks or hard links that lead outside it.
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

// The newest .html file is the screen shown now. Its id is the file name plus a hash of its
// content, and every page event carries the id of the screen that the page shows. So answers
// count only while that exact content is shown: a new or rewritten file starts with no answers,
// and a restart that copies the same file into a new session keeps them.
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

// A screen asks a question when its HTML has a start tag with a data-question attribute, in any
// letter case as HTML reads it. Quoted attribute values may hold '>', and CSS or text that only
// mentions the word does not count. A block that only a script adds is not in the file, so screens
// write their question blocks in HTML. Tag and attribute names never hold '<', so a tag without
// its '>' cannot make the scan take time that grows with the square of the screen.
const QUESTION_ATTRIBUTE = /<[a-z][^\s<>/]*(?:\s+[^\s"'<>/=]+(?:\s*=\s*(?:"[^"]*"|'[^']*'|[^\s"'<>]+))?)*?\s+data-question(?=[\s=/>])/i;

function asksQuestions(raw) {
  return QUESTION_ATTRIBUTE.test(raw);
}

module.exports = { isRegularFileInsideContentDir, currentScreen, asksQuestions };
