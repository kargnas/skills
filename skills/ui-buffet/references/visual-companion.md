# Browser Preview Guide

Show the eight UI concepts in the user's browser as one HTML file by default. A local server is optional: it reloads each new screen in the open tab and records which concept the user clicks.

## How It Works

**Content fragments vs full documents:** If your screen starts with `<!DOCTYPE` or `<html`, it is used as-is (the server still adds its helper script). Otherwise `scripts/frame-template.html` wraps it and adds the theme CSS, click handling, and, in server mode, the connection status. **Write content fragments by default.** Use a full document when the design needs complete control over the page.

**File mode (default):** Write the screen with your file-creation tool to a new file outside the project, then build it:

```bash
node scripts/render-file.mjs "$TMPDIR/concepts.html" --project-dir /path/to/project
# Prints: /path/to/project/.agents/ai-tasks/ui-buffet/concepts.html
```

Give the user the absolute path that the script prints; the file works without a server. The script never overwrites an earlier file: when the name is taken, it adds a number. Keep images and font files next to the screen and load them by relative path through `src`, `srcset`, or CSS `url()`: the script embeds those as data URLs, and it stops when a referenced file is missing. A click on a card only highlights it, because nothing records clicks, so the user replies in the terminal. The script writes a `.gitignore` in that folder so the files never reach the project's commits.

**Server mode (optional):** Start it only when the user asks for it or accepts your recommendation. The server watches a directory for HTML files and serves the newest one to the browser. You write HTML to `screen_dir`; the user sees it and clicks to select. Selections are appended to `state_dir/events`, which you read on your next turn. A new server starts with an empty `screen_dir`, so when you start it after the user saw the file, copy the file that `render-file.mjs` built into `screen_dir` before you give the URL; its images and fonts are already embedded.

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

**Connection failures:** “Preview disconnected” means the live connection failed; the page retries automatically. Check both the server and the proxy connection if it persists.

**Finding connection info:** The server writes its startup JSON to `$STATE_DIR/server-info`. If you launched it in the background and lost stdout, read that file.

Pass the project root as `--project-dir` so files land in `.agents/ai-tasks/ui-buffet/`. The script writes a `.gitignore` there so session files never reach the project's commits.

**Launching by runtime:** run the server as your harness's own background task, so it stays up for the whole session. A host such as T3 Code kills every process an agent session started once the session goes idle, including a server that the script detaches with `nohup`.

- **Claude Code:** add `--foreground` and run the command as a Bash background task (`run_in_background: true`) with the longest timeout, then read `$STATE_DIR/server-info`. If the task stops before the session ends, restart the server as step 1 of The Loop says.
- **Codex and any other environment:** add `--foreground` and start the command as a background process of your harness, such as a Codex background terminal, then read `$STATE_DIR/server-info` on the next turn.

**User on another machine:** keep the server on `127.0.0.1`, the default. Read the port from `$STATE_DIR/server-info` and run `tailscale serve --https=<port> http://127.0.0.1:<port>` as a second background task, without `--bg`, so the Tailscale entry ends with the task. Give the user `https://<this machine's tailnet DNS name>:<port>/?key=…` with the key from `url`. Never use Tailscale Funnel, which opens the preview to the internet. Inside a container, `--host 0.0.0.0 --url-host localhost` lets the published port reach the server; publish it on the host's `127.0.0.1` only.

## The Loop

1. **Write the screen** to a new file: build it with `render-file.mjs` in file mode, or write it to `screen_dir` in server mode.
   - Server mode: confirm that the server still answers with `curl -fsS -o /dev/null "<url>"`, using the `url` in `$STATE_DIR/server-info`. A killed server leaves `server-info` behind, so only the request proves that it runs. If `server-info` is gone or the request fails, restart with `start-server.sh` and the **same `--project-dir`**: it reuses the port and key, so the open tab reconnects on its own. When another process holds that port, the server starts on a random port with a new key instead, so compare the new `url` with the old one. When they differ, give the user the new complete URL, and over Tailscale stop the old `tailscale serve` task and start one for the new port. The restart opens a new session, so read the new `screen_dir` and `state_dir` from its output and copy the current screen and the files it loads into the new `screen_dir`; clicks now go to the new `state_dir/events`. Over Tailscale, request the tailnet URL the same way and start the `tailscale serve` task again when it fails. The server exits after 4 hours idle (`--idle-timeout-minutes`) or when the session ends.
   - Use semantic filenames: `concepts.html`, `concepts-v2.html`. **Never reuse a filename.**
   - Give every concept screen a `<title>` that names what you generated, e.g. `<title>Duo finder matching conditions</title>`. In a fragment, put it first at the top level, not inside a wrapper element; the frame shows it in the browser tab before the brand. In a full document, put it in `<head>`, because the server treats a file as a full document only when it starts with `<!DOCTYPE` or `<html`.
   - Write the file with your file-creation tool. A heredoc dumps the whole HTML into the terminal.
   - In server mode, the server serves the newest file automatically.

2. **Tell the user what to expect and end your turn:**
   - Repeat the path or URL every time, not only the first.
   - Summarize what is on screen in one line.
   - Ask them to reply in the terminal with the concept they pick.

3. **On your next turn**, in server mode, read `$STATE_DIR/events` if it exists and merge it with the user's terminal text. The terminal message is primary; events give the click trail.

4. **Iterate or advance.** If feedback changes the current screen, write a new versioned file. Show a more detailed view when needed to resolve the design question. Begin implementation once the user makes their final concept choice.

5. **Unload when returning to the terminal.** In server mode, once a concept is chosen and you start implementing, push a waiting screen so the user is not staring at a resolved choice:

   ```html
   <!-- filename: waiting.html -->
   <div style="display:flex;align-items:center;justify-content:center;min-height:60vh">
     <p class="subtitle">Continuing in terminal...</p>
   </div>
   ```

## Presenting Concepts

Choose the presentation that makes the design decision clear: cards for compact comparisons, side-by-side mockups for layouts, or full-size screens for detailed inspection. Put all eight concepts in one screen file with in-page navigation (tabs, anchors, or scroll sections) so the user can inspect and revisit them before choosing: the server frames and tracks clicks only on the newest file, and each new file clears the click trail. Write a new file only for a new iteration. Keep each concept's `data-choice` slug stable across views.

For a card comparison, place the mockup inside `.card-image` and the concept name and rationale in `.card-body`:

```html
<title>Matchup advice layout</title>
<h2>Which layout makes matchup advice easier to scan?</h2>
<p class="subtitle">Compare how each concept presents the opponent and recommended action.</p>

<div class="cards">
  <div class="card" data-choice="recommended" onclick="toggleSelect(this)">
    <div class="card-image"><!-- mockup --></div>
    <div class="card-body">
      <h3>1. My recommendation</h3>
      <p>Why this fits our users</p>
    </div>
  </div>
  <!-- other concepts in this comparison -->
</div>
```

## Design Tips

- **Scale fidelity to the question.** Use wireframes for layout and structure and polished mockups for look and feel. Draw both with the project's design tokens (SKILL.md step 6) and representative assets.
- **Carry the tokens into the preview.** Mockups inherit the frame's font and colors, and the `.mock-*` elements carry the frame's own borders and corner radius, so set the project's tokens on each mockup and override those elements. Buttons and inputs ignore the inherited font, so give them `font: inherit`. The server serves only files in `screen_dir`, at `/files/<name>`: copy the token values into the screen's `<style>` and any font files they need into `screen_dir`. In file mode, keep the font files next to the screen instead, as File mode describes.
- **Explain the decision on each page.** Ask a specific visual question so the user knows what to compare.
- **Use real content when it matters.** Representative text, data, and images reveal layout problems that placeholders obscure.
- **Keep the mockup focused.** Include the detail needed to judge the design question; the frame's mock elements are useful for wireframes.

## CSS Classes Available

### Cards (selectable concepts)

```html
<div class="cards">
  <div class="card" data-choice="slug" onclick="toggleSelect(this)">
    <div class="card-image"><!-- mockup --></div>
    <div class="card-body"><h3>Name</h3><p>Description</p></div>
  </div>
</div>
```

Add `data-multiselect` to the container to allow several selections.

### Options (text A/B/C choices)

```html
<div class="options">
  <div class="option" data-choice="a" onclick="toggleSelect(this)">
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

In server mode, clicks are appended to `$STATE_DIR/events`, one JSON object per line. The file is cleared when you push a new screen.

```jsonl
{"type":"click","choice":"recommended","text":"1. My recommendation …","timestamp":1706000101}
{"type":"click","choice":"unusual","text":"4. Unusual …","timestamp":1706000108}
```

The last `choice` is usually the final pick, but the trail can reveal hesitation worth asking about. If the file does not exist, the user did not click; use their terminal text only.

## Cleaning Up

```bash
scripts/stop-server.sh $SESSION_DIR
```

Sessions started with `--project-dir` keep their mockups on disk. Only `/tmp` sessions are deleted on stop. If you started a `tailscale serve` task for the server, stop it too.

## Reference

- Frame template (CSS reference): `scripts/frame-template.html`
- Client helper: `scripts/helper.js`
