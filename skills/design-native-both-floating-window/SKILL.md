---
name: design-native-both-floating-window
description: "Design and build rules for a floating button and a translucent Air-Float chat window on macOS and Windows desktops (no mobile), taken from a T3 Code fork: a round glass button that a panel thrown against a screen edge shrinks into (throw physics, click or drag, displays and Spaces, status dot, shortcut), NSGlassEffectView Liquid Glass, NSVisualEffectView, and Windows CSS glass, a conversation window that drops behind other apps while the composer window stays on top, flash-free resize, composer-only collapse, scroll and bubble stability, menus and keyboard focus across both windows, and a sidebar that toggles at 100+ fps. Has stack-neutral guides (SwiftUI, AppKit, Tauri, Wails, WinUI) and Electron+React guides. Triggers on 플로팅 버튼, 플로팅 창, 반투명 창, 리퀴드 글래스, floating button, floating window, translucent HUD, Air-Float, NSPanel. Full Mac windows go to design-native-mac-magpie, mobile FABs to design-mobile-native or design-native-android-sangrak, web pages to design-minimal."
---

# Floating Button and Translucent Window for Desktop (macOS + Windows)

Rules for a floating, multi-island ("Air-Float") translucent chat panel and for the round button it shrinks into, native on both macOS and Windows. Desktop only — mobile surfaces are out of scope. The reference app is a fork of T3 Code ("T3"). Rule IDs (`R1`–`R43`) are stable: cite them in specs, code reviews, and reports.

The panel is two OS windows with the same bounds (R31). The **conversation window** draws the message feed, cards, sidebar, hover outline, drag bar, resize handles, and stash button. The **composer window** lies above it and draws the dock: the island with the text field and its controls. "Panel" means both windows together, and the panel is focused when either window is. **Cards** are fixed items between the feed and the dock, such as errors and approval requests. **Stashed** means that the panel shows only as its button at a screen edge.

## Relation to sibling design skills

| Sibling skill | Boundary |
|---|---|
| `design-native-mac-magpie` | Standard Mac app windows, Settings screens, menu bars, charts, and macOS HIG controls. This skill governs translucent floating HUD/overlay windows and replaces standard opaque window chrome, hover surfaces, and floating-window resize/drag/scroll behavior inside them. |
| `design-minimal` | Websites, browser web apps, and HTML reports. Stop at [S1] and use `design-minimal` for browser-only UI. |
| `design-mobile-native`, `design-native-android-sangrak` | iOS and Android mobile apps. Stop at [S1] and route mobile requests there. |

## Procedure

MUST execute steps [S1] through [S6] in order. Do NOT skip any step.

### Step 1 [S1]: Detect the lane and the scope

**Action**: Run from the project root with the shell tool. Without a project on disk, skip both commands and decide from the request alone:

```bash
find . -maxdepth 3 -not -path '*/node_modules/*' \( -name 'package.json' -o -name '*.xcodeproj' -o -name '*.xcworkspace' -o -name 'Package.swift' -o -name 'tauri.conf.json*' -o -name 'wails.json' -o -name '*.csproj' \) -print
find . -maxdepth 3 -name package.json -not -path '*/node_modules/*' -exec grep -lE '"electron"|"react"' {} + | head -n 10
```

Take the first matching row from this table for the lane:

| Condition (command output and user request) | Lane |
|---|---|
| Target is iOS or Android mobile UI | None: STOP and route to `design-mobile-native` or `design-native-android-sangrak` |
| Target is a browser website, web app, or HTML report (no desktop floating window) | None: STOP and route to `design-minimal` |
| Target is a standard non-floating Mac app window, Settings screen, or menu bar app | None: STOP and route to `design-native-mac-magpie` |
| Task ports between Electron+React and another desktop stack, or audits both principles and Electron+React code | `Both` |
| Request explicitly targets SwiftUI/AppKit, Tauri, Wails, WinUI/WPF, Qt, or asks for a stack-agnostic guide/spec | `Stack-Agnostic` |
| Request explicitly targets Electron+React, OR project has `electron` AND `react` in `package.json` | `Electron+React` |
| Project has `.xcodeproj`, `.xcworkspace`, `Package.swift`, `tauri.conf.json*`, `wails.json`, or `.csproj` | `Stack-Agnostic` |
| No project files match and request names no stack | Default to `Stack-Agnostic` and state that assumption |

Then take the matching row from this table for the scope:

| The request is about | Scope |
|---|---|
| Only a floating button, launcher, or edge button; no panel is named, and the project has none | `Button` |
| A floating window that never becomes a button | `Window` |
| Both, a panel that can shrink into a button, or "floating UI" in general | `Button+Window` |

**VERIFY**: Plan or reply states exactly one lane (`Stack-Agnostic`, `Electron+React`, or `Both`) and exactly one scope (`Button`, `Window`, or `Button+Window`), or stops and names the replacement skill.
**IF BLOCKED**: `find` or `grep` unavailable → list the project root with the file-listing tool and match the same filenames.

### Step 2 [S2]: Load the matching guides

**Action**: With the file-reading tool, read the files for the scope and lane from [S1]. Read each file in full, unless the cell names sections. The lanes `Electron+React` and `Both` read both columns.

| Scope | Every lane | `Electron+React` and `Both` also |
|---|---|---|
| `Button` | [guides/floating-button.md](guides/floating-button.md); from [guides/stack-agnostic.md](guides/stack-agnostic.md) only the sections "Typography, radii & surfaces", "Translucency & Platform Parity", and "Motion & Spring Physics" | [guides/floating-button-electron-react.md](guides/floating-button-electron-react.md); from [guides/electron-react.md](guides/electron-react.md) only the sections "Wire Contract & Constants", "Electron Window Creation, Lifecycle & IPC", "macOS Native Glass, Space Swizzle, Background Cursor & Snapshot Bridge", and "Windows Transparency, Foreground Reveal & Mouse Polling" |
| `Window` | [guides/stack-agnostic.md](guides/stack-agnostic.md) | [guides/electron-react.md](guides/electron-react.md) |
| `Button+Window` | [guides/stack-agnostic.md](guides/stack-agnostic.md), [guides/floating-button.md](guides/floating-button.md) | [guides/electron-react.md](guides/electron-react.md), [guides/floating-button-electron-react.md](guides/floating-button-electron-react.md) |

The stack-agnostic guides own the sizes, surface values, and formulas. The Electron guides own the code. A value marked **Not in T3** in a guide is a product decision: MUST NOT present it as a T3 value.

Then write this exact single line in the plan or reply:

```
Checks for S5: {comma-separated applicable items from the Verification sections of the loaded guides}
```

**VERIFY**: Every file or section for the scope and lane from [S1] has been read AND the `Checks for S5:` line is written with concrete items from those files.
**IF BLOCKED**: Guide file cannot be read → report the missing path and stop; MUST NOT invent numeric constants from memory.

### Step 3 [S3]: Map touched elements to rule IDs

**Action**: Take the matching row from this table:

| What exists | Action |
|---|---|
| Existing files in workspace | With the file-reading tool, read every window, overlay, stylesheet, animation, resize, scroll, or sidebar file the task creates, edits, or reviews. |
| Greenfield spec or inline proposal (no target files on disk) | Use the components named in the request and the parts that the loaded guides need for them (no file-reading tool call required). |

Then write one line per touched file or planned component listing ONLY the rule IDs (`R1`–`R43`) from [Rules](#rules) its own code must meet:

```
{element_or_file} — {R-IDs that apply, or "none"}
```

**VERIFY**: Every element or file in scope has a mapped line citing rule IDs from [Rules](#rules).
**IF BLOCKED**: A target file cannot be read → list its path with `unreadable: <reason>` and map the remaining files.

### Step 4 [S4]: Build, specify, or review against rules and pitfalls

**Action**: Execute the single matching row from this table using the rule mapping from [S3] and the guides loaded in [S2]:

| Request type | Action |
|---|---|
| Build or edit code | With the file-editing tool, implement every rule ID from [S3] using the exact values and recipes in the guide(s) from [S2], and confirm zero violations of the "Don't Do" lists of the loaded guides. Report unrelated rule breaks as notes; MUST NOT edit untouched files. |
| Design spec or architecture plan | Write the spec covering every element in [S3] with exact numeric values, formulas, behavior on every target platform, and pitfall guards from [S2]. Mark each value that the guides do not give as your own choice. Put the spec in the reply, or in a file if the request asks for one. Edit no other files. |
| Code review or audit | Write findings as `path:line — R<n> — what to change`, most severe first, adding the violated pitfall from [S2] (`P<n>` or `E<n>`) after the rule ID. For code that is missing, cite the line it would replace or extend. Edit no files. |

**VERIFY**: Build: every rule ID from [S3] maps to code in the diff (or states why the target platform cannot satisfy it) AND zero "Don't Do" pitfalls from [S2] are violated. Spec/Review: every item or finding cites a rule ID (`R1`–`R43`) and exact target.
**IF BLOCKED**: Target codebase lacks a required platform hook or native bridge → implement the nearest compliant fallback from [S2] and note the gap in [S6].

### Step 5 [S5]: Run verification checks

**Action**: Execute the single matching row from this table for every item listed on `Checks for S5:` (from [S2]):

| Request type | Action |
|---|---|
| Build or edit code | Run each applicable command or check from `Checks for S5:` using the shell or test tool and capture its exit code or observed output. |
| Spec or review only | Run no build or test; record every item from `Checks for S5:` as `not run: spec/review only`. |

#### Clean up after live checks

A check that opens a real window MUST end with this cleanup, whether it passed, failed, or stopped early. Before the check, write down each process and window you start, each debug mark you add, and the old value of each setting you change. Afterwards:

1. Close every test window and quit every process you started for the check, helper windows behind or over the panel included. MUST NOT close windows or apps that were open before the check.
2. Remove every debug mark (color bars, outlines, labels, test backgrounds) and all temporary code from the project. Keep the automated tests that belong to the change.
3. Restore every temporary setting to its old value: test flags, saved panel positions and sizes, theme, accessibility options, and display resolution.
4. List the windows on screen and the running processes with the OS, and read the diff. No test window, test process, or debug mark may remain. If one does, repeat the matching step.

**VERIFY**: Every check listed on `Checks for S5:` has either a recorded exit code/observed result OR an explicit `not run: <reason>` entry. If a check opened a window, the result of cleanup step 4 is recorded too, as `cleanup → <result>`.
**IF BLOCKED**: Target OS, display server, or build tool is unavailable → record `not run: <reason>`. MUST NOT claim an unrun check passed. A test window, mark, or setting cannot be removed or restored → name it and where it is under `cleanup` in [S6].

### Step 6 [S6]: Report

**Action**: End the reply with this exact four-line block. Keep the labels as they are and write the values in the reply's language:

```
Lane: {Stack-Agnostic | Electron+React | Both}
Rules applied: {R-IDs from [S3]}
Checks run: {check → result, or "none"}
Not run: {check → reason, or "none"}
```

**VERIFY**: All four lines appear at the end of the reply with concrete values.

## Rules

### Window shell and platform translucency

- **R1** MUST: Build the panel from frameless, transparent, shadowless floating windows (`hasShadow: false`, `enableLargerThanScreen: true`, locked 100% zoom, pre-warmed hidden surfaces) that all have the same bounds: the content box (`380×336 pt` default, `300×220 pt` minimum, `12 pt` bottom work-area margin) plus outer transparent shadow margins (`top 24, right 32, bottom 40, left 32 pt`). The composer window is always on top; the conversation window is on top only while the panel is active (R32).
- **R2** MUST: Keep the panel open when another app takes focus — MUST NOT dismiss or hide it on blur or outside clicks. Close only on explicit user action (close button, `Escape` when no popup is open, `Cmd+W` on macOS or `Ctrl+W` on Windows while either panel window is focused, global toggle shortcut while focused on the active Space, or "Open in main window").
- **R3** MUST: On macOS, attach native per-island glass below the web/content layer of the window that draws the island (`NSGlassEffectView` on macOS 26+, `NSVisualEffectView` HUD fallback earlier). The composer window holds only the dock's glass; the conversation window pools up to `40` rects with fixed chrome allocated before newest-first scrolling bubbles. Render the hover box backdrop as a plain `NSVisualEffectView` (Popover material, `0.8` alpha) BELOW all glass islands of the conversation window — MUST NOT stack glass on glass. A native container view that stretches with the window MUST start at the window's width, never at `0`, or the window cannot get narrower.
- **R4** MUST: On macOS, keep both panel windows on the Space they were shown on (`IgnoresCycle | FullScreenAuxiliary | MoveToActiveSpace`, never `CanJoinAllSpaces` combined with `MoveToActiveSpace`), skip both in app-wide opaque background theme sync, and mirror non-key pointer cursors via `SetsCursorInBackground` using process-lifetime objects (never autoreleased). While the composer window has the keyboard and ignores the mouse, keep it from setting the cursor, or the resize cursor flickers.
- **R5** MUST: On Windows, keep both windows fully transparent (`#00000000`) with CSS glass islands and a `72%` hover box fill — MUST NOT set window-wide `acrylic` or `mica` material. Show the conversation window without activating it, then reveal the composer window via `setAlwaysOnTop → show → moveTop → focus → AttachThreadInput + SetForegroundWindow`. Poll primary mouse state respecting swapped buttons (`SM_SWAPBUTTON`), and warn non-blockingly when the global shortcut conflicts with another app.
- **R6** MUST: Honor `prefers-reduced-transparency` (opaque surfaces, no backdrop blur), `prefers-contrast: more` (opaque surfaces, high-contrast borders), and `prefers-reduced-motion` (instant springs, disabled hover fades and flight animation). While Reduce Transparency or Increase Contrast is on, hide the native glass and the native hover backdrop, so each island shows one border and its CSS drop shadow.

### Resizing, short-conversation fit, and composer-only collapse/unfold

- **R7** MUST: Provide 8-edge resize handles (`10 px` thick spanning the `6 px` hover outline; `18×18 px` corners; split east handle with an outer strip plus a `2 px` inner fallback strip clear of the scrollbar) tracked at `120 Hz` (`8 ms`) against OS screen cursor coordinates. A press on a handle with zero movement MUST change nothing.
- **R8** MUST: Eliminate macOS top-edge resize jank and release blink: absorb vertical drag movement inside top headroom (temporary empty window height above the box) without resizing the OS windows per step; whenever the visible top edge must move (headroom acquire/trim, height toggle, fit resize), bridge atomically by covering the hidden web compositor view of each panel window with that window's own opaque `CALayer` screenshot and shifting the native glass, inside one `CATransaction` (`34 ms` reveal / `17 ms` mid-drag / `300 ms` timeout), falling back to opacity masking only when bridging is unavailable.
- **R9** MUST: On macOS, crop empty space above short conversations via negative top headroom (the windows show only the bottom of the box) while keeping the bottom composer stationary. In an active state (working, pending send, non-empty draft), a conversation that outgrows the shown height takes the full box height at once; idle growth throttles to `250 ms`; shrink debounces `500 ms`; open popups, previews, stash button, or an open sidebar hold the full box; manual vertical drags persist a `minFitHeight` floor until hide, close, throw, or height toggle, but not until a sidebar toggle.
- **R10** MUST: Snap vertical edge drags into composer-only mode within `24 px` of `composerOnlyHeight` (`12 px` hysteresis, `16 px` minimum pull on already-short conversations), hiding the feed while keeping the composer mounted (focus and draft intact) and preserving pre-collapse box height. Horizontal drags stay composer-only.
- **R11** MUST: Unfold composer-only back to the full conversation ONLY on user send, explicit expand toggle/shortcut, opening the sidebar, or an edge drag that makes the box taller — MUST NOT unfold on incoming replies or questions. Hide the newly mounted feed at frame 0, clear negative headroom (shifting downward if parked under the menu bar), then animate with a critically damped RK4 spring (`damping 1.0`, `response 0.22 s`, `18 px` rise, `0.94 → 1` scale, `origin-bottom`).
- **R12** MUST: Height toggle (`Cmd/Ctrl+ArrowUp/Down` when editor is empty, or double-click bare dock surface) expands upward when room permits (`max(572, height + 236)`), downward near the top bar, and stores pre-expand `y` per display so collapsing returns to the exact prior top without ratcheting.

### Off-screen drag and throw-to-stash physics

- **R13** MUST: Allow drags (`3 px` threshold) across multi-monitor seams and past outer screen edges while keeping at least `64 pt` of shown islands inside a display work area, and recover unreachable or oversized panels automatically on display changes or reopen.
- **R14** MUST: Throw the panel only when the release velocity with the button held over the last `50 ms` (`>= 24 ms` span, at most `40 ms` rest or `150 ms` outer-edge hold) is `>= 1400 pt/s`. Coast to the edge at release speed, overshoot off-screen (quarter-sine `response 0.55 s`, capped at `1.5×` extent), then return monotonically on a critically damped spring (`response 0.35 s`), normalizing rounded coords with `+ 0` (no IEEE `-0`). A slower release leaves the panel where it is.
- **R15** MUST: Stash without resizing the OS windows: morph the islands of both windows (`scale 1 → 0.1`, same origin) into a `40×40 px` circular button `6 px` from the landed edge (`damping 1.0`, `response 0.30 s`), shrink click-through `interactiveRect` to the button alone, and keep the button above other apps at full opacity (R32 never applies to a stashed panel).

### Bubble stability, arrival glide, and motion

- **R16** MUST: Keep optimistic and committed user bubbles under the same `messageId` key so the DOM node never remounts on send confirmation, and keep local image previews pinned on the bubble until panel close so thumbnails never blink to filenames.
- **R17** MUST: Merge consecutive identical errors (`×N`) and consecutive automation prompts in place under the first entry's ID (skipping across only each other to preserve `A, B, A` order), and include merged counts in the feed layout key.
- **R18** MUST: Glide new bottom arrivals by translating the whole feed content container inside an `overflow-y: clip` wrapper with a critically damped RK4 spring (`damping 1.0`, `response 0.22 s`), clamping offset to viewport height and carried velocity to `rate × |offset|` (`rate = 2π / response`) so dot removal never overshoots. Sync native glass in the glide rAF; follow streaming growth immediately without gliding.
- **R19** MUST: Apply a `12 px` floating type scale (`13 px` headings, `11 px` code, `12 px` tables) above base chat rules, flat borderless dialogue bubbles (disabling CSS drop shadows when native glass renders), and a stepped working indicator (`3 dots`, `50%` idle opacity, `1.2 s steps(3)`) instead of continuous per-frame animations.

### Scroll stability, edge fades, and under-dock blur

- **R20** MUST: Unpin bottom-follow ONLY on genuine upward user scroll (`distanceFromBottom > 28 px`), never on content growth or viewport shrink. Sending while scrolled up keeps the reader's place. Persist reading place across close/reopen via layout offset (`node.offsetTop - scroller.scrollTop`, never scaled `getBoundingClientRect()`), restoring only after `dockInset` is measured and the skipped rows around the anchor have their real heights (R34).
- **R21** MUST: Load earlier history upward (`140 px` top sentinel + up to `8` auto-fill loads when hidden steps leave the feed unfilled), preserving reading position by top-visible bubble layout anchor. Programmatic bubble jumps MUST first give the skipped rows around the target their real heights (R34), then scroll instantly so scroll-flag reconciliation cannot cancel them.
- **R22** MUST: Sync `dockInset` on the same frame (`flushSync` + owner-window `ResizeObserver`), let bubbles scroll behind the floating dock and top drag bar, and blur covered bands via SVG `<filter>` (`feComposite in` BEFORE `feGaussianBlur stdDeviation=8`) rather than CSS `backdrop-filter`. Place the `6 px` hover-only scrollbar in the `6 px` right overscan (`margin-top: 26 px`, ending above `dockInset`), and show the "Latest" pill only when `distanceFromBottom > 72 px` and visible feed height `>= 48 px`.
- **R23** MUST: Synchronize CSS and native `CAGradientLayer` vertical fades (`28 px` top / `16 px` bottom, `14 px` / `22 px` idle bleed, which is how far the fade lies outside the feed's edges at rest; capped to half of a short feed), register scroll-updated mask CSS properties with `@property { inherits: false }`, and crop native bubble glass rects `24 px` (`> 16 px` corner radius) past the mask's outer transparent stops.

### Hover details, focus, and click-through

- **R24** MUST: Accept pointer events across the entire islands' box (`interactiveRect`), empty space between and beside bubbles included, and pass clicks through ONLY in the outer margin (`ignoreMouseEvents` + `forward: true`), beyond the `16 px` approach pad that holds the resize handles, backed by a `16 ms` main-process hover-watch and an initial margin check on show. Fade the dual-tone outline (`-6 px`; `26 px` radius, concentric with the `20 px` dock corner), hover backdrop, and `28 px` top drag bar (with NO native glass role; dock capped at `calc(100% - 28 px)` always) in `200 ms ease-out` on hover or `:focus-visible`, and refresh hover/cursor state when content moves under a stationary pointer.
- **R25** MUST: Allow dragging from box air, drag bar, and bare dock surface (checking `currentTarget.contains(target)` against portaled menus) at any time, and from message bubbles only while the panel is unfocused or within `200 ms` of the press that focuses it; keep first-click activation on every control (`button, a, input, textarea, label, [contenteditable='true'], [role='menuitem'], [role='button'], [role='radio'], video`, resize handles). Place assistant copy (`20×20 px`, `left-full`) and hover timestamps (`tabular-nums`, `150 ms`) beside bubbles without covering text, moving the timestamp above the copy button when `52 px` or less is free beside it; anchor dock menus to the dock above the input.

### Desktop right-hand sidebar attachment

- **R26** MUST: Mount a right-hand sidebar (to-dos, work list, inspector) inside the conversation window and islands' box (`10 px` gap right of the chat column) — never as an OS window of its own — sharing one `interactiveRect`, one `-6 px` / `26 px` hover outline, and one hover backdrop. It drops behind other apps together with the conversation (R32).
- **R27** MUST: Register the sidebar as a fixed-chrome glass island (`rects`, priority before `feedRects`, `20 px` radius like the dock) with zero nested glass-on-glass inside and a `42%` tint over native glass; on Windows render it as a CSS glass island (`82%` light / `78%` dark) inside the `72%` hover fill.
- **R28** MUST: Preserve the chat column minimum (`>= 300 px`, default `380 px`) and size the sidebar to `280–340 px` + `10 px` gap. When the content box is narrower than `640 px`, widen the panel to `max(721, width + 341) px` and give the sidebar the added width (a chat column narrower than `371 px` grows to `371 px`); at `640 px` or wider, keep the panel width and give the sidebar `46%` of it. Expand rightward (keeping chat stationary), shifting left only as far as the work area requires and remembering pre-open `x` per display so closing never ratchets horizontally. If an edge drag then leaves less than `640 px`, show the sidebar as an overlay over the chat, which `Escape` closes before the panel. Move outer east resize handles to the combined box right edge (keeping a `2 px` inner fallback strip beside the sidebar scrollbar).
- **R29** MUST: Hold full box height (`holdsWholeBox`, disabling negative top headroom crop) while the sidebar is open so headers and rows never clip, raise a shorter box to `480 px` until the sidebar closes (in the direction of the height toggle, R12), keep a height that the user dragged when the sidebar opens or closes, and automatically suspend the sidebar on composer-only collapse or throw-to-stash (restoring open state on unfold/unstash).
- **R30** MUST: Start the sidebar `34 px` below the box top (`28 px` hover drag bar + `6 px`), treat the whole sidebar island as an area that never moves the panel so unfocused first-clicks act immediately and its text stays selectable, isolate vertical sidebar scrolling (`overscroll-behavior-y: contain` only when overflowing), and portal sidebar popups/menus/tooltips into the conversation window's `popups` container inside `box`.

### Conversation window and composer window

- **R31** MUST: Split the panel into a conversation window and a composer window above it, both drawing one shared UI state. One controller MUST create, show, move, resize, hide, and destroy the two together. Show the conversation window without activating it and give keyboard focus to the composer window. Reserve the dock's measured height in the conversation layout, and run the shared animation loop on the composer window, because the browser engine stops frames in a covered window. A panel that has no composer to keep on top stays one window; R33 does not apply to it.
- **R32** MUST: Move ONLY the conversation window behind other apps' windows when the panel is not focused, no press or gesture is active, no popup or preview is open, and it is not stashed. While the pointer is outside the box too, fade the feed and its bubble glass to `0.35` opacity (critically damped, `response 0.18 s`); cards, the sidebar, and the dock keep full opacity. Hover restores the opacity at once and MUST NOT change the order; a press anywhere on the panel, focus, or a popup brings the conversation back to the front at once, and that first press MUST also act. Keyboard focus in the text field counts as active, so the messages stay in front while the user types. A pointer or click over a part that another app covers belongs to that app. Reordering MUST NOT take focus or remount content, and an incoming message MUST NOT raise the conversation window.
- **R33** MUST: Decide in the main process, on every mouse event of either window, which window takes the press — MUST NOT wait for the page, which can be busy. The composer window takes the mouse only over the dock's rounded shape or while one of its popups is open; everywhere else its clicks reach the conversation window. MUST NOT switch windows while the primary button is down. A press or drag in progress MUST survive a window blur and end only on release. Merge pointer and focus events of both windows into one panel state, ignoring the leave event one window reports when the other takes over. While the conversation window is behind other apps, pass it the pointer moves that the composer window gets over its uncovered part.

- **R42** MUST: Treat the keyboard as belonging to the panel, not to one window. A focus that returns within `200 ms` is a move between the two windows, not a new focus (R25). After a press that only moves or resizes the panel, and after a preview closes, make the composer window the key window again if the text field had the keyboard. Leave the focus on message text that the user selected.
- **R43** MUST: Open a context menu in the panel window that was pressed, also on a right press while another app has the focus, inside the box and clear of the dock. Open confirmation dialogs in the composer window with the keyboard. MUST NOT open either in the app's main window.

### Sidebar toggle speed and long conversations

Without a sidebar, only the last sentence of R34 applies.

- **R34** MUST: Keep sidebar open and close at `100 fps` or more on a `120 Hz` display in a long conversation. Build the closed sidebar `1 s` after the panel opens and keep it mounted (`content-visibility: hidden` + `clip-path`). Lay the page out once, for the width the window is about to have. Keep the chat column's width when the panel widens (except below `371 px`, R28), and make its width breakpoints follow the chat column, not the window. A toggle MUST NOT change an inherited property or ancestor state above the conversation. Skip off-screen feed rows (`content-visibility: auto`, `80 px` placeholder height) except the newest `16`.

### Sending without waiting

- **R35** MUST: Never block the composer on delivery. On send, move the text and attachments into a pending bubble at once, clear the draft, and keep the focus. Deliver the messages of one conversation in order, each with the options chosen when it was sent. Show upload progress and `Failed · Retry` on the message's own bubble, hold later messages until the retry succeeds, and reuse the same message ID. MUST NOT put failed text back into the draft.

### Floating button

Sizes, formulas, and what T3 does not have are in [guides/floating-button.md](guides/floating-button.md). For a standalone button, which opens something other than a stashed panel, "open the panel" in these rules means "run the click's action".

- **R36** MUST: Draw the button as one `40 × 40 pt` circle with the dock island's surface (native glass, or CSS glass with one border and a drop shadow), an `18 pt` icon, and a `6 pt` status dot. Show no hover outline, drag bar, resize handles, or hover backdrop around it; keep the platform's keyboard focus ring.
- **R37** MUST: Drive the panel and the button from one critically damped spring value (`response 0.30 s`) around the button's center. A press or landing in the middle changes only the target and keeps the value and its velocity. Keep both sides mounted until the spring rests, make the leaving side ignore clicks and keys, and set the end state at once with Reduce Motion.
- **R38** MUST: Tell a click from a drag by `3 pt` of movement. A click opens on release. A drag opens a stashed panel at once (a standalone button stays a button) and follows the cursor in screen coordinates. Accept keyboard and assistive activation through the same function, which MUST be safe to run twice. Hold the pointer capture on a view that outlives the button. A drag stops a flight at once; a landing reported during a held drag waits for its end; a drag cancelled with the button still down never throws.
- **R39** MUST: Land a thrown button `6 pt` from the edges of the work area, not of the display, on every display and in every corner. MUST NOT resize the box while stashed: refuse height and sidebar toggles. Remember positions per display, and after a display change keep the button itself reachable, not only the box around it.
- **R40** MUST: Show the state of the conversation (or of what the button opens) with the dot's color and say it in the button's accessible name. A new message MUST NOT open the panel.
- **R41** MUST: Make the global shortcut open a stashed panel on the current Space and give it the keyboard; MUST NOT close it or only focus it. `Escape` and the close shortcut close the panel from the button state too.
