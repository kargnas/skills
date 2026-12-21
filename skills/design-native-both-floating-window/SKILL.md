---
name: design-native-both-floating-window
description: "Design and build rules for translucent Air-Float desktop chat windows on both macOS and Windows (desktop only, no mobile): macOS NSGlassEffectView Liquid Glass and NSVisualEffectView vibrancy, Windows transparent CSS glass and foreground reveal, zero-flash top-edge resize (CALayer snapshot bridge), 8-edge drag and composer-only collapse/unfold, off-screen drag and throw-to-stash physics, bubble stability and RK4 arrival glide, scroll anchoring and under-dock SVG band blur, hover outline/drag-bar/cursor/timestamp details, and right-hand desktop sidebar attachment. Includes a stack-agnostic guide (SwiftUI, Tauri, Wails, WinUI) and an Electron+React+CSS reference guide. Triggers on 플로팅 창, 반투명 플로팅 창, 리퀴드 글래스, floating window, translucent HUD, Air-Float, NSPanel. Full Mac windows go to design-native-mac-magpie; mobile goes to design-mobile-native or design-native-android-sangrak; web apps go to design-minimal."
---

# Translucent Floating Desktop Window (macOS + Windows)

Rules for always-on-top, multi-island ("Air-Float") translucent desktop chat windows that feel native on both macOS and Windows. Desktop only — mobile surfaces are out of scope. Rule IDs (`R1`–`R30`) are stable: cite them in specs, code reviews, and reports.

## Relation to sibling design skills

| Sibling skill | Boundary |
|---|---|
| `design-native-mac-magpie` | Standard Mac app windows, Settings screens, menu bars, charts, and macOS HIG controls. This skill governs translucent floating HUD/overlay windows and replaces standard opaque window chrome, hover surfaces, and floating-window resize/drag/scroll behavior inside them. |
| `design-minimal` | Websites, browser web apps, and HTML reports. Stop at [S1] and use `design-minimal` for browser-only UI. |
| `design-mobile-native`, `design-native-android-sangrak` | iOS and Android mobile apps. Stop at [S1] and route mobile requests there. |

## Procedure

MUST execute steps [S1] through [S6] in order. Do NOT skip any step.

### Step 1 [S1]: Detect the implementation lane

**Action**: Run from the project root with the shell tool:

```bash
find . -maxdepth 3 -not -path '*/node_modules/*' \( -name 'package.json' -o -name '*.xcodeproj' -o -name '*.xcworkspace' -o -name 'Package.swift' -o -name 'tauri.conf.json*' -o -name 'wails.json' -o -name '*.csproj' \) -print; grep -lE '"electron"|"react"' package.json apps/*/package.json 2>/dev/null | head -n 10
```

Take the first matching row from this table:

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

**VERIFY**: Plan or reply states exactly one lane (`Stack-Agnostic`, `Electron+React`, or `Both`), or stops and names the replacement skill.
**IF BLOCKED**: `find` or `grep` unavailable → list the project root with the file-listing tool and match the same filenames.

### Step 2 [S2]: Load the matching guide

**Action**: With the file-reading tool, read the guide(s) for the lane from [S1] in full from `guides/` next to this `SKILL.md`:

| Lane (from [S1]) | File(s) to read |
|---|---|
| `Stack-Agnostic` | [guides/stack-agnostic.md](guides/stack-agnostic.md) |
| `Electron+React` | [guides/electron-react.md](guides/electron-react.md) |
| `Both` | Both [guides/stack-agnostic.md](guides/stack-agnostic.md) and [guides/electron-react.md](guides/electron-react.md) |

Then write this exact single line in the plan or reply:

```
Checks for S5: {comma-separated applicable items from the loaded guide's Verification section}
```

**VERIFY**: The guide file(s) for [S1] have been read in full AND the `Checks for S5:` line is written with concrete items from the guide.
**IF BLOCKED**: Guide file cannot be read → report the missing path and stop; MUST NOT invent numeric constants from memory.

### Step 3 [S3]: Map touched elements to rule IDs

**Action**: Take the matching row from this table:

| Scope | Action |
|---|---|
| Existing files in workspace | With the file-reading tool, read every window, overlay, stylesheet, animation, resize, scroll, or sidebar file the task creates, edits, or reviews. |
| Greenfield spec or inline proposal (no target files on disk) | Use the components named in the request directly (no file-reading tool call required). |

Then write one line per touched file or planned component listing ONLY the rule IDs (`R1`–`R30`) from [Rules](#rules) its own code must meet:

```
{element_or_file} — {R-IDs that apply, or "none"}
```

**VERIFY**: Every element or file in scope has a mapped line citing rule IDs from [Rules](#rules).
**IF BLOCKED**: A target file cannot be read → list its path with `unreadable: <reason>` and map the remaining files.

### Step 4 [S4]: Build, specify, or review against rules and pitfalls

**Action**: Execute the single matching row from this table using the rule mapping from [S3] and the guide loaded in [S2]:

| Request type | Action |
|---|---|
| Build or edit code | With the file-editing tool, implement every rule ID from [S3] using the exact values and recipes in the guide(s) from [S2], and confirm zero violations of the loaded guide's "Don't Do" pitfall list. Report unrelated rule breaks as notes; MUST NOT edit untouched files. |
| Design spec or architecture plan | Write the spec covering every element in [S3] with exact numeric values, formulas, platform behaviors (macOS + Windows), pitfall guards, and sidebar rules from [S2]. Edit no files. |
| Code review or audit | Write findings as `path:line — R<n> — what to change`, most severe first, citing violated pitfalls from [S2]. Edit no files. |

**VERIFY**: Build: every rule ID from [S3] maps to code in the diff (or states why the target platform cannot satisfy it) AND zero "Don't Do" pitfalls from [S2] are violated. Spec/Review: every item or finding cites a rule ID (`R1`–`R30`) and exact target.
**IF BLOCKED**: Target codebase lacks a required platform hook or native bridge → implement the nearest compliant fallback from [S2] and note the gap in [S6].

### Step 5 [S5]: Run verification checks

**Action**: Execute the single matching row from this table for every item listed on `Checks for S5:` (from [S2]):

| Request type | Action |
|---|---|
| Build or edit code | Run each applicable command or check from `Checks for S5:` using the shell or test tool and capture its exit code or observed output. |
| Spec or review only | Run no build or test; record every item from `Checks for S5:` as `not run: spec/review only`. |

**VERIFY**: Every check listed on `Checks for S5:` has either a recorded exit code/observed result OR an explicit `not run: <reason>` entry.
**IF BLOCKED**: Target OS, display server, or build tool is unavailable → record `not run: <reason>`. MUST NOT claim an unrun check passed.

### Step 6 [S6]: Report

**Action**: End the reply with this exact four-line block in the reply's language:

```
Lane: {Stack-Agnostic | Electron+React | Both}
Rules applied: {R-IDs from [S3]}
Checks run: {check → result, or "none"}
Not run: {check → reason, or "none"}
```

**VERIFY**: All four lines appear at the end of the reply with concrete values.

## Rules

### Window shell and platform translucency

- **R1** MUST: Use a frameless, transparent, shadowless, always-on-top floating window (`hasShadow: false`, `enableLargerThanScreen: true`, locked 100% zoom, pre-warmed hidden surface) sized as content box (`380×336 pt` default, `300×220 pt` minimum, `12 pt` bottom work-area margin) plus outer transparent shadow margins (`top 24, right 32, bottom 40, left 32 pt`).
- **R2** MUST: Keep the floating window open when another app takes focus — MUST NOT dismiss on blur or outside clicks. Close only on explicit user action (close button, `Escape` when no popup is open, global toggle shortcut while focused on the active Space, or "Open in main window").
- **R3** MUST: On macOS, attach native per-island glass below the web/content layer (`NSGlassEffectView` on macOS 26+, `NSVisualEffectView` HUD fallback earlier), pooling up to `40` rects with fixed chrome allocated before newest-first scrolling bubbles. Render the hover box backdrop as a plain `NSVisualEffectView` (Popover material, `0.8` alpha) BELOW all glass islands — MUST NOT stack glass on glass.
- **R4** MUST: On macOS, keep the panel on the Space it was shown on (`IgnoresCycle | FullScreenAuxiliary | MoveToActiveSpace`, never `CanJoinAllSpaces` combined with `MoveToActiveSpace`), skip the panel in app-wide opaque background theme sync, and mirror non-key pointer cursors via `SetsCursorInBackground` using process-lifetime objects (never autoreleased).
- **R5** MUST: On Windows, keep the window fully transparent (`#00000000`) with CSS glass islands and a `72%` hover box fill — MUST NOT set window-wide `acrylic` or `mica` material. Reveal via `setAlwaysOnTop → show → moveTop → focus → AttachThreadInput + SetForegroundWindow`, poll primary mouse state respecting swapped buttons (`SM_SWAPBUTTON`), and warn non-blockingly when the global shortcut conflicts with another app.
- **R6** MUST: Honor `prefers-reduced-transparency` (opaque surfaces, no blur), `prefers-contrast: more` (high-contrast borders), and `prefers-reduced-motion` (instant springs, disabled hover fades and flight animation).

### Resizing, short-conversation fit, and composer-only collapse/unfold

- **R7** MUST: Provide 8-edge resize handles (`10 px` thick spanning the `6 px` hover outline; `18×18 px` corners; split east handle with an outer strip plus a `2 px` inner fallback strip clear of the scrollbar) tracked at `120 Hz` (`8 ms`) against OS screen cursor coordinates. A press on a handle with zero movement MUST change nothing.
- **R8** MUST: Eliminate macOS top-edge resize jank and release blink: absorb vertical drag movement inside top headroom without resizing the OS window per step; whenever the visible top edge must move (headroom acquire/trim, height toggle, fit resize), bridge atomically with an opaque `CALayer` screenshot over the hidden web compositor view plus shifted native glass inside one `CATransaction` (`34 ms` reveal / `17 ms` mid-drag / `300 ms` timeout), falling back to opacity masking only when bridging is unavailable.
- **R9** MUST: On macOS, crop empty space above short conversations via negative top headroom while keeping the bottom composer stationary. Active state (working, pending send, non-empty draft) takes full box height at once; idle growth throttles to `250 ms`; shrink debounces `500 ms`; open popups, previews, stash button, or an open sidebar hold the full box; manual vertical drags persist a `minFitHeight` floor until hide, close, throw, or height toggle.
- **R10** MUST: Snap vertical edge drags into composer-only mode within `24 px` of `composerOnlyHeight` (`12 px` hysteresis, `16 px` minimum pull on already-short conversations), hiding the feed while keeping the composer mounted (focus and draft intact) and preserving pre-collapse box height. Horizontal drags stay composer-only.
- **R11** MUST: Unfold composer-only back to the full conversation ONLY on user send, explicit expand toggle/shortcut, or upward edge drag — MUST NOT unfold on incoming replies or questions. Hide the newly mounted feed at frame 0, clear negative headroom (shifting downward if parked under the menu bar), then animate with a critically damped RK4 spring (`damping 1.0`, `response 0.22 s`, `18 px` rise, `0.94 → 1` scale, `origin-bottom`).
- **R12** MUST: Height toggle (`Cmd/Ctrl+ArrowUp/Down` when editor is empty, or double-click bare dock surface) expands upward when room permits (`max(572, height + 236)`), downward near the top bar, and stores pre-expand `y` per display so collapsing returns to the exact prior top without ratcheting.

### Off-screen drag and throw-to-stash physics

- **R13** MUST: Allow drags (`3 px` threshold) across multi-monitor seams and past outer screen edges while keeping at least `64 pt` of shown islands inside a display work area, and recover unreachable or oversized panels automatically on display changes or reopen.
- **R14** MUST: Launch throw-to-stash only when held-button release velocity over the last `50 ms` (`>= 24 ms` span, `< 40 ms` rest or `< 150 ms` outer-edge hold) is `>= 1400 pt/s`. Coast to the edge at release speed, overshoot off-screen (quarter-sine `response 0.55 s`, capped at `1.5×` extent), then return monotonically on a critically damped spring (`response 0.35 s`), normalizing rounded coords with `+ 0` (no IEEE `-0`).
- **R15** MUST: Stash without resizing the OS window: morph the panel (`scale 1 → 0.1`) into a `40×40 px` circular button `6 px` from the landed edge (`damping 1.0`, `response 0.30 s`), shrink click-through `interactiveRect` to the button alone, lock height toggles while stashed, and keep pointer capture on a parent element that outlives the button during drag-out unstash.

### Bubble stability, arrival glide, and motion

- **R16** MUST: Keep optimistic and committed user bubbles under the same `messageId` key so the DOM node never remounts on send confirmation, and keep local image previews pinned on the bubble until panel close so thumbnails never blink to filenames.
- **R17** MUST: Merge consecutive identical errors (`×N`) and consecutive automation prompts in place under the first entry's ID (skipping across only each other to preserve `A, B, A` order), and include merged counts in the feed layout key.
- **R18** MUST: Glide new bottom arrivals by translating the whole feed content container inside an `overflow-y: clip` wrapper with a critically damped RK4 spring (`damping 1.0`, `response 0.22 s`), clamping offset to viewport height and carried velocity to `rate × |offset|` so dot removal never overshoots. Sync native glass in the glide rAF; follow streaming growth immediately without gliding.
- **R19** MUST: Apply a `12 px` floating type scale (`13 px` headings, `11 px` code, `12 px` tables) above base chat rules, flat borderless dialogue bubbles (disabling CSS drop shadows when native glass renders), and a stepped working indicator (`3 dots`, `50%` idle opacity, `1.2 s steps(3)`) instead of continuous per-frame animations.

### Scroll stability, edge fades, and under-dock blur

- **R20** MUST: Unpin bottom-follow ONLY on genuine upward user scroll (`distanceFromBottom > 28 px`), never on content growth, viewport shrink, or sending while scrolled up. Persist reading place across close/reopen via layout offset (`node.offsetTop - scroller.scrollTop`, never scaled `getBoundingClientRect()`), restoring only after `dockInset` is measured.
- **R21** MUST: Load earlier history upward (`140 px` top sentinel + up to `8` auto-fill loads when hidden steps leave the feed unfilled), preserving reading position by top-visible bubble layout anchor. Programmatic bubble jumps MUST scroll instantly so scroll-flag reconciliation cannot cancel them.
- **R22** MUST: Sync `dockInset` on the same frame (`flushSync` + owner-window `ResizeObserver`), let bubbles scroll behind the floating dock and top drag bar, and blur covered bands via SVG `<filter>` (`feComposite in` BEFORE `feGaussianBlur stdDeviation=8`) rather than CSS `backdrop-filter`. Place the `6 px` hover-only scrollbar in the `6 px` right overscan (`margin-top: 30 px`, ending above `dockInset`), and show the "Latest" pill only when `distanceFromBottom > 72 px` and visible feed height `>= 48 px`.
- **R23** MUST: Synchronize CSS and native `CAGradientLayer` vertical fades (`28 px` top / `16 px` bottom, `14 px` / `22 px` idle bleed, capped to half of a short feed), register scroll-updated mask CSS properties with `@property { inherits: false }`, and crop native bubble glass rects `24 px` (`> 16 px` corner radius) past the mask's outer transparent stops.

### Hover details, focus, and click-through

- **R24** MUST: Accept pointer events across the entire islands' box (`interactiveRect`) while passing outer margin clicks through (`ignoreMouseEvents` + `forward: true`), backed by a `16 ms` main-process hover-watch (`16 px` approach pad) and an initial margin check on show. Fade the dual-tone outline (`-6 px`, `30 px` radius), hover backdrop, and `28 px` top drag bar (with NO native glass role; dock capped at `calc(100% - 28 px)` always) in `200 ms ease-out` on hover or `:focus-visible`, and refresh hover/cursor state when content moves under a stationary pointer.
- **R25** MUST: Allow dragging from box air, drag bar, bare dock surface (checking `currentTarget.contains(target)` against portaled menus), and message bubbles when unfocused or within `200 ms` of the focusing press; keep first-click activation on every control (`button, a, input, textarea, label, [contenteditable='true'], [role='menuitem'], [role='button'], [role='radio'], video`, resize handles). Place assistant copy (`20×20 px`, `left-full`) and hover timestamps (`tabular-nums`, `150 ms`) beside bubbles without covering text; anchor dock menus to the dock above the input.

### Desktop right-hand sidebar attachment

- **R26** MUST: Mount a right-hand sidebar (to-dos, work list, inspector) inside the SAME OS window and islands' box (`6 px` gap right of the chat column) — never as a separate OS window — sharing one `interactiveRect`, one `-6 px` / `30 px` hover outline, and one hover backdrop.
- **R27** MUST: Register the sidebar as a fixed-chrome glass island (`rects`, priority before `feedRects`, `16–20 px` radius) with zero nested glass-on-glass inside; on Windows render it as a CSS glass island (`74%` light / `68%` dark) inside the `72%` hover fill.
- **R28** MUST: Preserve the chat column minimum (`>= 300 px`, default `380 px`) and size the sidebar to `240–320 px` + `6 px` gap. Expand window width rightward (keeping chat stationary), flipping leftward when right work-area room is insufficient and remembering pre-open `x` per display so closing never ratchets horizontally. Move outer east resize handles to the combined box right edge (keeping a `2 px` inner fallback strip beside the sidebar scrollbar).
- **R29** MUST: Hold full box height (`holdsWholeBox`, disabling negative top headroom crop) while the sidebar is open so headers and rows never clip, and automatically suspend the sidebar on composer-only collapse or throw-to-stash (restoring open state on unfold/unstash).
- **R30** MUST: Keep the sidebar header clear of the `28 px` hover drag bar, add every interactive sidebar control (`[role='tab']`, `[role='checkbox']`, clickable rows, disclosure triggers) to the drag-exclusion selector so unfocused first-clicks act immediately, isolate vertical sidebar scrolling (`overscroll-behavior-y: contain` only when overflowing), and portal sidebar popups/menus/tooltips into the window's `popups` container inside `box`.
