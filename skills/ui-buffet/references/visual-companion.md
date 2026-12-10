# Browser Preview Guide

Show the concepts in the user's browser through a local server. It serves the newest screen, reloads the open tab when you push a new one, and receives the answers the user sends from the page.

## How It Works

**Content fragments vs full documents:** If your screen starts with `<!DOCTYPE` or `<html`, it is used as-is (the server still adds its helper script). Otherwise `scripts/frame-template.html` wraps it and adds the theme CSS, click handling, and the connection status. **Write content fragments by default.** Use a full document when the design needs complete control over the page.

**How answers reach you:** The server watches a directory for HTML files and serves the newest one. You write HTML to `screen_dir`. The user picks on the page and presses the send button at the bottom; the server appends the answers to `state_dir/events`, and `scripts/wait-answers.mjs` hands them to you.

## Starting the Server

```bash
# --open auto-opens the browser on the first screen. The user has approved the
# buffet by this point, so always pass it. --project-dir persists mockups and
# lets a restart reuse the same port.
scripts/start-server.sh --project-dir /path/to/project --open

# Returns: {"type":"server-started","port":52341,
#           "url":"http://localhost:52341/?key=ab12…",
#           "screen_dir":"/path/to/project/.agents/ai-tasks/ui-buffet/12345-1706000000/content",
#           "state_dir":"/path/to/project/.agents/ai-tasks/ui-buffet/12345-1706000000/state"}
```

Save `screen_dir` and `state_dir` from the response. Share the URL as a fallback too (headless or remote setups will not auto-open).

**The URL contains a session key (`?key=…`).** The server rejects any request without it, so always give the user the complete URL from the `url` field. After the first load the browser keeps the key in a cookie and in session storage. The WebSocket sends the stored key explicitly so it also works through a proxy that rewrites the host, such as Orca. When opening a proxy URL, keep the `?key=…` part for that first load too.

**Connection failures:** “Preview disconnected” means the live connection failed; the page retries automatically. Check both the server and the proxy connection if it persists. A screen with questions never shows that overlay until the page hears the server acknowledge its answers, so the user can still pick, send, and copy them.

**Finding connection info:** The server writes its startup JSON to `$STATE_DIR/server-info`. If you launched it in the background and lost stdout, read that file.

Pass the project root as `--project-dir` so files land in `.agents/ai-tasks/ui-buffet/`. The script writes a `.gitignore` there so session files never reach the project's commits.

**Launching by runtime:** run the server as your harness's own background task, so it stays up for the whole session. A host such as T3 Code kills every process an agent session started once the session goes idle, including a server that the script detaches with `nohup`.

- **Claude Code:** add `--foreground` and run the command as a Bash background task (`run_in_background: true`) with the longest timeout, then read `$STATE_DIR/server-info`. If the task stops before the session ends, restart the server as step 1 of The Loop says.
- **Codex and any other environment:** add `--foreground` and start the command as a background process of your harness, such as a Codex background terminal, then read `$STATE_DIR/server-info` on the next turn.

**User on another machine:** keep the server on `127.0.0.1`, the default. Read the port from `$STATE_DIR/server-info` and run `tailscale serve --https=<port> http://127.0.0.1:<port>` as a second background task, without `--bg`, so the Tailscale entry ends with the task. Give the user `https://<this machine's tailnet DNS name>:<port>/?key=…` with the key from `url`. Never use Tailscale Funnel, which opens the preview to the internet. Inside a container, `--host 0.0.0.0 --url-host localhost` lets the published port reach the server; publish it on the host's `127.0.0.1` only.

## The Loop

1. **Write the screen** to a new file in `screen_dir`.
   - Confirm that the server still answers with `curl -fsS -o /dev/null "<url>"`, using the `url` in `$STATE_DIR/server-info`. A killed server leaves `server-info` behind, so only the request proves that it runs. If `server-info` is gone or the request fails, restart with `start-server.sh` and the **same `--project-dir`**: it reuses the port and key, so the open tab reconnects on its own. When another process holds that port, the server starts on a random port with a new key instead, so compare the new `url` with the old one. When they differ, give the user the new complete URL, and over Tailscale stop the old `tailscale serve` task and start one for the new port. The restart opens a new session, so read the new `screen_dir` and `state_dir` from its output and copy the current screen and the files it loads into the new `screen_dir`; clicks now go to the new `state_dir/events`. Copy the screen unchanged: the open page keeps the user's picks and resends answers that the old server had not received, and those answers count only for the same content. Over Tailscale, request the tailnet URL the same way and start the `tailscale serve` task again when it fails. The server exits after 4 hours idle (`--idle-timeout-minutes`) or when the session ends.
   - Use semantic filenames: `concepts.html`, `concepts-v2.html`. **Never reuse a filename.**
   - Give every concept screen a `<title>` that names what you generated, e.g. `<title>Duo finder matching conditions</title>`. In a fragment, put it first at the top level, not inside a wrapper element; the frame shows it in the browser tab before the brand. In a full document, put it in `<head>`, because the server treats a file as a full document only when it starts with `<!DOCTYPE` or `<html`.
   - Write the file with your file-creation tool, or join drafted cards as [Cards Drawn by Subagents](#cards-drawn-by-subagents) describes. Never write HTML through a heredoc, which dumps the whole page into the terminal.
   - The server serves the newest file automatically.

2. **Tell the user what to expect, then wait for the answers:**
   - Repeat the URL every time, not only the first. The user must be able to read it before you start waiting: where your host shows text written before a tool call only as a summary, show this message with the host's tool for that (T3 Code: `send_to_user`).
   - Summarize what is on screen in one line.
   - Ask them to pick and press the send button at the bottom of the page.
   - Run `node scripts/wait-answers.mjs "$STATE_DIR" --timeout 300` in the foreground, and run it again each time it exits 3. It returns when the user sends the answers, prints them as one JSON line, and exits 0. Exit 2 means the server stopped answering: restart it as step 1 says, then run the waiter again. If your harness limits one command to less than 300 seconds, pass a little under that limit instead.
   - Keep each run short because many harnesses hand you a message the user writes in the conversation only between tool calls, so a reply there reaches you when a run ends. Stay in the foreground: a host such as T3 Code stops the session's processes, including the preview server, soon after your turn ends.

3. **Read the answers.** The JSON line holds one entry per question block (see Browser Events Format). A `UI Buffet answers:` line that the user pastes into the conversation holds the same JSON line, which the page offers when the server does not confirm the send; read it the same way. Like the waiter, count it only when its `screen` names the file shown now: a line from an earlier file answers that file, so ask in the conversation before you use it. The page sends it again when it reconnects, so the waiter may print the same submission (same `id`) later, which is not a second answer. When the user also wrote in the conversation, that message wins over the page. A question can come back with a note and no choices: the note is the user's own answer and replaces the listed choices, so do not ask them to pick one. With choices, the note adds to them. A pick can be cleared, so a question can also come back with no choices and no note: the user left it open, so ask in the conversation only when your next step depends on it. The concept question is the exception: without a pick, its note counts as the answer only when it settles on one concept, so a comment alone still needs an answer before you build (SKILL.md step 8).

4. **Iterate or advance.** If the answers change the current screen, write a new versioned file and wait again. Show a more detailed view when needed to resolve the design question. Begin implementation once the user makes their final concept choice.

5. **Unload when returning to the terminal.** Once a concept is chosen and you start implementing, push a waiting screen so the user is not staring at a resolved choice:

   ```html
   <!-- filename: waiting.html -->
   <div style="display:flex;align-items:center;justify-content:center;min-height:60vh">
     <p class="subtitle">Continuing in terminal...</p>
   </div>
   ```

## Presenting Concepts

Choose the presentation that makes the design decision clear: cards for compact comparisons, side-by-side mockups for layouts, or full-size screens for detailed inspection. Put all concepts in one screen file with in-page navigation (tabs, anchors, or scroll sections) so the user can inspect and revisit them before choosing: the server shows only the newest file, and answers sent from an earlier file no longer count. Write a new file only for a new iteration. Keep each concept's `data-choice` slug stable across views.

For a card comparison, place the mockup inside `.card-image` and the concept name and rationale in `.card-body`:

```html
<title>Matchup advice layout</title>
<h2>Q1. Which layout makes matchup advice easier to scan?</h2>
<p class="subtitle">Compare how each concept presents the opponent and recommended action.</p>

<section class="section" data-question="concept">
  <div class="cards">
    <div class="card" data-choice="recommended" onclick="toggleSelect(this, event)">
      <div class="card-image"><!-- mockup --></div>
      <div class="card-body">
        <h3>A. My recommendation</h3>
        <p>Why this fits our users</p>
      </div>
    </div>
    <!-- other concepts in this comparison -->
  </div>
</section>
```

Pass `event` to `toggleSelect`: a click inside `.card-image` tries the mockup and leaves the pick alone, so the user can try every mockup before picking one by its `.card-body`.

## Cards Drawn by Subagents

In Lite mode (SKILL.md step 6), subagents draw the concepts: each one writes one card to its own draft file, and you join the drafts into one screen. Keep the drafts in a `drafts` folder beside `screen_dir`, not inside it, because the server shows the newest file in `screen_dir`.

Before the subagents start, write three files:

- `drafts/head.html`: everything before the first card. That is the `<title>`, one `<style>` that sets the project's tokens on a class (here `.tokens`) and gives its buttons and inputs `font: inherit`, the `h2`, the subtitle, and the opening tags of the concept block. The frame's card column is at least 280px wide. When a mockup is wider, set the minimum to the mockup width here, for example `.cards { grid-template-columns: repeat(auto-fit, minmax(min(400px, 100%), 1fr)); }` for a 375px phone.
- `drafts/tail.html`: the closing tags of the concept block and the other question blocks.
- `drafts/brief.md`: the brief from SKILL.md step 6. It tells concept N's subagent that `drafts/cN.html` is the only file it may create or change, that it may read `head.html` for the token names, and that it starts no other agent. It also includes this contract, the card from [Presenting Concepts](#presenting-concepts) scoped to one concept:

```html
<div class="card" data-choice="cN" onclick="toggleSelect(this, event)">
  <div class="card-image"><div class="tokens cN-root"><!-- mockup --></div></div>
  <div class="card-body"><!-- letter and name (A for concept 1 through I for concept 9), explanation, badges, citation, Breaks, pros and cons --></div>
</div>
<style>/* every selector starts with .cN- or .cN-root */</style>
<script>(() => { const root = document.querySelector('.cN-root'); /* query only inside root */ })();</script>
```

A draft holds no `<!DOCTYPE>`, `<html>`, `<head>`, `<body>`, `<title>`, or external script, so nine cards share one page without clashing. Ask for a mockup that really responds to the interaction its concept is about, and for one re-read of the file to catch unbalanced tags.

When every subagent has finished, publish the page under a new file name, followed by the numbers of the concepts you started a subagent for, in page order:

```bash
node scripts/join-drafts.mjs "$SCREEN_DIR" <new page name> <concept numbers>
```

For example, `node scripts/join-drafts.mjs "$SCREEN_DIR" concepts.html 1 2 3 4 5 6 7 8 9` publishes nine concepts. Never list a number you did not start a subagent for or draw yourself.

It checks that each `drafts/cN.html` exists, closes its tags in order, holds one `<div class="card" data-choice="cN" onclick="toggleSelect(this, event)">` with a `card-image` and a `card-body` inside it, and keeps everything it adds inside its own card; its messages name any rule the draft breaks. It reads the text and never runs it, so it stops a subagent's mistake, not code written to get around it. When a draft fails, it publishes nothing and exits 1; draw each rejected card as SKILL.md step 6 says and run it again. Only when every draft passes does it join `head.html`, the drafts in the order given, and `tail.html`, and rename the page into `screen_dir`; both folders sit in the same session folder, so the server never shows half a page. It refuses a file name that `screen_dir` already holds, with exit 2. The script and the subagents' replies are the whole check: each subagent has re-read its own card, and the user is about to compare the cards on the page, so do not render or test them yourself.

## Questions and the Send Button

Every question on a screen sits in an element with a `data-question` slug: the concept pick and each question from SKILL.md step 3. Inside it, use the `.cards` or `.options` markup, and add `data-multiselect` to that container when several picks make sense. The helper ends every `.options` list with a write-in answer, so do not write an "Other" choice or a `<textarea>` for it. Typing there picks the write-in answer: in single choice it replaces the other picks, and in multiple choice it joins them. The helper also adds a comment box under every `.cards` list, so a concept pick can always carry the user's comment; do not write one yourself. Only the write-in answer and this comment box are read, so a text box inside a mockup never reaches the answers. A text question looks like this:

```html
<section class="section" data-question="trial-length">
  <h3>Q2. How long should the free trial last?</h3>
  <div class="options">
    <div class="option" data-choice="7-days" onclick="toggleSelect(this, event)">
      <div class="letter">A</div>
      <div class="content"><h3>7 days</h3><p>Shortest path to a paid decision</p></div>
    </div>
    <!-- other options -->
  </div>
</section>
```

Label every answer so the user can name it in the conversation, such as "Q1 D, Q2 B". Start each question heading with `Q1.`, `Q2.` in page order, counting from `Q1` on every screen. Label every answer with a letter in page order, starting from A in each question: concept cards start their `<h3>` with `A.`, `B.`, and each `.option` gets a `.letter` (A, B, C). The write-in answer takes the next letter.

A screen with a `data-question` element gets a send button below its content. The button sends every block's picks and text at once, then shows that the server received them; its label is Korean in a Korean browser and English otherwise. When the server has not confirmed them 3 seconds after the send, the page says the connection seems lost and shows the answers as one `UI Buffet answers: {…}` line with a copy button, for the user to paste into the conversation. It sends them again whenever it reconnects, and removes that notice once the server confirms them. Write the questions, choices, and placeholders in the user's language.

## Design Tips

- **Scale fidelity to the question.** Use wireframes for layout and structure and polished mockups for look and feel. Draw both with the project's design tokens (SKILL.md step 6) and representative assets.
- **Carry the tokens into the preview.** Mockups inherit the frame's font and colors, and the `.mock-*` elements carry the frame's own borders and corner radius, so set the project's tokens on each mockup and override those elements. Buttons and inputs ignore the inherited font, so give them `font: inherit`. The server serves only files in `screen_dir`, at `/files/<name>`: copy the token values into the screen's `<style>` and any font files they need into `screen_dir`.
- **Explain the decision on each page.** Ask a specific visual question so the user knows what to compare.
- **Use real content when it matters.** Representative text, data, and images reveal layout problems that placeholders obscure.
- **Keep the mockup focused.** Include the detail needed to judge the design question; the frame's mock elements are useful for wireframes.

## CSS Classes Available

Put every `.cards` or `.options` container inside a `data-question` block; picks outside one are not sent.

### Cards (selectable concepts)

```html
<div class="cards">
  <div class="card" data-choice="slug" onclick="toggleSelect(this, event)">
    <div class="card-image"><!-- mockup --></div>
    <div class="card-body"><h3>A. Name</h3><p>Description</p></div>
  </div>
</div>
```

Add `data-multiselect` to the container to allow several selections. The helper writes above each container whether it takes one pick or several, and a click on a picked choice unpicks it in both kinds, so do not write that hint yourself.

### Options (text A/B/C choices)

```html
<div class="options">
  <div class="option" data-choice="a" onclick="toggleSelect(this, event)">
    <div class="letter">A</div>
    <div class="content"><h3>Title</h3><p>Description</p></div>
  </div>
</div>
```

### Mockup container and split view

```html
<div class="mockup">
  <div class="mockup-header">Preview: Champion detail</div>
  <div class="mockup-body"><!-- mockup HTML --></div>
</div>

<div class="split">
  <div class="mockup"><!-- left --></div>
  <div class="mockup"><!-- right --></div>
</div>
```

### Pros/Cons

```html
<div class="pros-cons">
  <div class="pros"><h4>Pros</h4><ul><li>Benefit</li></ul></div>
  <div class="cons"><h4>Cons</h4><ul><li>Drawback</li></ul></div>
</div>
```

### Mock elements (wireframe building blocks)

```html
<div class="mock-nav">Logo | Home | About | Contact</div>
<div style="display: flex;">
  <div class="mock-sidebar">Navigation</div>
  <div class="mock-content">Main content area</div>
</div>
<button class="mock-button">Action Button</button>
<input class="mock-input" placeholder="Input field">
<div class="placeholder">Placeholder area</div>
```

### Typography and sections

- `h2` page title, `h3` section heading
- `.subtitle` secondary text below the title
- `.section` content block with bottom margin

## Browser Events Format

Clicks and the send are appended to `$STATE_DIR/events`, one JSON object per line. Each names the `screen` it came from: the file name and a hash of the file's content. The file keeps the events of earlier screens too.

```jsonl
{"type":"click","choice":"recommended","text":"A. My recommendation …","screen":"concepts.html#3b7f0c9e21aa","timestamp":1706000101}
{"type":"click","choice":"7-days","text":"A 7 days …","screen":"concepts.html#3b7f0c9e21aa","timestamp":1706000108}
{"type":"submit","id":"m2k7q1x9f3","screen":"concepts.html#3b7f0c9e21aa","answers":[{"question":"concept","choices":["recommended"],"note":""},{"question":"trial-length","choices":[],"note":"14 days for teams"}],"timestamp":1706000130}
```

`wait-answers.mjs` prints the newest `submit` line from the screen shown now. Answers sent from another file, or from this file before its content changed, do not count. Each `answers` entry is one `data-question` block: `choices` lists the `data-choice` slugs selected in it, and `note` holds the text of its write-in answer while that answer is picked, or the comment typed into its comment box. The clicks on the same screen before the send show the path the user took, and hesitation there can be worth asking about.

## Cleaning Up

```bash
scripts/stop-server.sh $SESSION_DIR
```

Sessions started with `--project-dir` keep their mockups on disk. Only `/tmp` sessions are deleted on stop. If you started a `tailscale serve` task for the server, stop it too.

## Reference

- Frame template (CSS reference): `scripts/frame-template.html`
- Client helper: `scripts/helper.js`
- Answer waiter: `scripts/wait-answers.mjs`
