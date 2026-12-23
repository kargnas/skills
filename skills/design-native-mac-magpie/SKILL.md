---
name: design-native-mac-magpie
description: "Design rules for Mac apps that should look and act like native macOS software, taken from the GUI rules of magpie (맥파이), an open-source desktop app that wrote each rule after a user report. Covers SwiftUI/AppKit apps, WebView apps (Tauri, Wails, Electron), and apps that draw their own controls (GPUI): macOS editing keys in text fields, arrow cursor on controls, selectable content but not chrome, pop-up buttons instead of web selects, macOS text sizes, System Settings-style rows, Off/On order, clicks and data loads that never move the scroll position, status shapes and color-blind-safe chart colors with a checker script, icon alignment, menu bar icons and panels, and Windows/Linux WebView differences. Triggers on 맥 앱, macOS 앱, 네이티브 앱 디자인, SwiftUI 화면, 메뉴바 앱, menu bar app, 데스크톱 앱 UI, magpie처럼. Websites, web app UI, and HTML report pages go to design-minimal."
metadata:
  upstream: "https://github.com/yetone/magpie (docs/code-standards.md GUI, docs/subsystems/gui-shell.md Shared UI rules, internal/gui/assets/app.css)"
  upstream-version: "531153f25045e445745a3f56ea69efa67ebc7f6c (2026-12-11)"
---

# Native Mac Design (from magpie)

Rules for app windows that should feel like native macOS software. They come from [magpie](https://github.com/yetone/magpie) (MIT, Copyright (c) 2026 yetone), a Go + Wails desktop app whose UI runs in the system WebView. magpie wrote each rule after a user report and pins it with a test. This skill keeps the rules that hold for any Mac app and leaves out magpie's product features. R34–R36 are the exceptions, and magpie has no such rules: R34 comes from macOS, and R35 and R36 from a report on screens that explained themselves in sentences. Rule IDs (R1–R36) are stable: cite them in plans, reviews, and reports.

## Relation to design-minimal

design-minimal owns websites, web app UI, and HTML report pages. When both skills are loaded for a desktop app window (for example React and Tailwind inside Tauri), use this table:

| design-minimal part | In a desktop app window |
|---|---|
| Theme tokens, Fonts, Status colors, Density scale, the shadow rule, the `cursor-pointer` rule, press feedback | Replaced by this skill and its lane guide |
| Keyboard hints (inline `<kbd>` badges) | Replaced: shortcuts show in the menu items that run them and in tooltips |
| Touch rules (44px targets, `text-field`, `pointer-coarse` chrome, bottom bars) | Skipped, unless the same UI also ships as a website |
| Explanations | Kept as R35 and R36; build each device with the lane guide |
| Everything else (focus ring, i18n, Loading Scope, UX laws, UI Copy, the left-border and gradient bans, color never alone) | Kept |

## Procedure

MUST run every step in order.

### Step 1 [S1]: Detect the lane

**Action**: Run from the project root:

```bash
find . -maxdepth 3 -not -path '*/node_modules/*' \( -name '*.xcodeproj' -o -name '*.xcworkspace' -o -name 'Package.swift' -o -name 'tauri.conf.json*' -o -name 'wails.json' \) -print; grep -l '"electron"' package.json 2>/dev/null
```

Take the first row of this table that matches:

| Output, and the screen being changed | Lane |
|---|---|
| The task changes both native screens and HTML screens | Both |
| `.xcodeproj`, `.xcworkspace`, or `Package.swift`; the screen is SwiftUI or AppKit | SwiftUI/AppKit |
| `tauri.conf.json*`, `wails.json`, or a `package.json` that names `electron`; or the screen is HTML inside a native shell | WebView |
| The app draws its own controls (for example GPUI or egui) | SwiftUI/AppKit: build each rule with the toolkit's own API |
| No match, and the project is a website or a web app (for example Next.js, Vite, Laravel) | None: STOP and use design-minimal |
| No match, no project yet, and the request names SwiftUI or AppKit | SwiftUI/AppKit |
| No match, no project yet, and the request names Tauri, Wails, or Electron | WebView |
| No match, no project yet, and the request names no stack | Ask the user: SwiftUI/AppKit or a WebView stack. MUST NOT guess. |

**VERIFY**: The plan or reply names exactly one lane (`SwiftUI/AppKit`, `WebView`, or `Both`), or says that this skill does not apply and names design-minimal.
**IF BLOCKED**: `find` is unavailable → list the project root with the file-listing tool and look for the same file names.

### Step 2 [S2]: Read the lane guide

**Action**: Read the guide for the lane from [S1] in full with the file-reading tool. The guides sit in the `guides/` folder next to this SKILL.md.

| Lane | Read |
|---|---|
| SwiftUI/AppKit | [guides/swiftui.md](guides/swiftui.md) |
| WebView | [guides/webview.md](guides/webview.md) |
| Both | Both files |

Then write this line in the plan or the reply:

```
Checks for S5: {the commands from the guide's Verify section that apply to this task}
```

**VERIFY**: The `Checks for S5:` line is written.

### Step 3 [S3]: Map the task to rules

**Action**: Read the files of the screens the task changes or reviews with the file-reading tool. Then write this list in the plan or the reply: one line per screen, window, or component the task creates or changes (build) or reviews (review). Leave out elements a build doesn't touch. Give each element only the rule IDs from [Rules](#rules) that its own code must meet.

```
{element} — {rule IDs that apply, or "none"}
```

**VERIFY**: Every element the task touches has a line.

### Step 4 [S4]: Build, or write review findings

| Request | Action |
|---|---|
| Build or change UI | With the file-editing tool, implement each rule ID from [S3] using the guide's recipe for that ID. Rule breaks you see in code the task doesn't touch go in the reply as notes; MUST NOT fix them. |
| Review or audit UI | Write findings as `path:line — R<n> — what to change`, most severe first. Change no files. |

**VERIFY**: Build: each rule ID from [S3] maps to code in the diff, or the reply names it with the reason it can't be met (for example, the project has no localization layer). Review: every finding cites a rule ID and a `path:line`.

### Step 5 [S5]: Run the checks

| Request | Action |
|---|---|
| Build or change UI | Run each command in the guide's Verify section that applies to the change |
| Review or audit UI | Run no build or test. Record the guide's other checks as `not run: review only` |

In both cases, when the target has custom chart colors or quiet-text colors, also run `scripts/check-colors.mjs` (in this skill's folder) for each theme:

```bash
node <this-skill-folder>/scripts/check-colors.mjs series <card-color> <series-1> <series-2> ...   # R25
node <this-skill-folder>/scripts/check-colors.mjs text <surface-color> <quiet-text-color> ...     # R26
```

The script prints one line per check and `result: pass` or `result: fail`. It exits 0 on pass, 1 on a failed check, and 2 on bad input.
**VERIFY**: Each check has a recorded result: an exit code or what you saw.
**IF BLOCKED**: A check cannot run here (no Xcode, no browser, no display) → record it as `not run: <reason>`. MUST NOT report it as passed.

### Step 6 [S6]: Report

**Action**: End the reply with this block, in the reply's language:

```
Lane: {SwiftUI/AppKit | WebView | Both}
Rules applied: {rule IDs}
Checks run: {check → result}
Not run: {check → reason, or "none"}
```

**VERIFY**: The reply ends with all four lines.

## Rules

### Platform conventions

- **R1** MUST: Controls (buttons, menu rows, tabs, segments, pickable rows) show the arrow cursor. Only links that open a URL or another place show the pointing hand. Drag handles show the open and closed grab hands. magpie's maintainer turned down a switch to the web convention (PR #921): "on macOS, native app controls show the arrow, and the hand is for links."
- **R2** MUST: Content can be selected and copied: values, messages, errors, hints, logs, code. Chrome cannot: buttons, labels, tabs, menus, navigation, grips. Text fields stay editable. Users paste errors into bug reports.
- **R3** MUST: A choice of one value is a pop-up button (the current value and a chevron) that opens a menu. A list of commands is a menu, opened from a `…` button or a right-click. In a WebView, MUST NOT use `<select>`.
- **R4** MUST: Two to four short exclusive options use a segmented control. A control with an off state puts Off (or Paused, Hide) first and On last, on the right, as a macOS switch does. Only a default Automatic may come before Off.
- **R5** MUST: Settings are grouped rows, as in macOS System Settings. A row shows its name alone when the name says enough. It gets one short line under the name only when the name doesn't make the setting clear or the setting has a consequence. That line holds one fact (R36) and wraps; MUST NOT cut it with an ellipsis. Changes apply at once with no Save button, and a text setting saves on Enter and when focus leaves it. Language is one pop-up button that shows the current language.
- **R6** MUST: Rarely used options sit in an Advanced disclosure under their section. It opens by itself when a value inside differs from its default, and otherwise stays as the user left it.
- **R7** MUST: A disclosure row opens and closes on a click anywhere on the row outside its own controls. A click that ends a text selection does nothing. The keyboard and screen readers use one real disclosure control.
- **R8** MUST: A sub-page has a back control at the start of its toolbar (`‹ Parent`). ⌘[ and ⌘] (Alt+← and Alt+→ off the Mac), the mouse's back and forward side buttons, and Escape (when no field, editor, menu, or dialog takes it) run that same control, so its unsaved-changes check runs too.
- **R9** MUST: ⌘F (Ctrl+F off the Mac) searches inside the app: it focuses the current page's search field and selects its text, or opens the app-wide search when the page has none. Over a dialog, it uses the dialog's search or does nothing.
- **R10** MUST: Anything the user reorders by dragging also moves with Option+↑ and Option+↓ (Alt off the Mac) while it has focus.
- **R34** MUST: Every text field, single-line or multi-line, supports the macOS editing keys:

  | Keys | Action |
  |---|---|
  | ⌘← ⌘→, ⌘↑ ⌘↓ | Move to the start or end of the line, of the whole text |
  | ⌥← ⌥→, ⌥↑ ⌥↓ | Move by word, by paragraph |
  | ⇧ with any move above | Select up to there |
  | ⌘⌫, ⌥⌫, ⌥⌦ | Delete to the start of the line, the word before, the word after |
  | ⌘A, ⌘C, ⌘X, ⌘V, ⌘Z, ⇧⌘Z | Select all, copy, cut, paste, undo, redo |
  | ⌃A ⌃E, ⌃K | Move to the start or end of the paragraph, delete to its end |
  | ⌃B ⌃F ⌃P ⌃N, ⌃H ⌃D, ⌃T, ⌃Y | Move left, right, up, down; delete back, forward; swap two letters; paste what ⌃K deleted |

  While a field has focus, no app shortcut takes these keys, R10's Option+↑ and Option+↓ included. While an input method composes text (Korean, Japanese, Chinese), no key handler acts and no code rewrites the field. System and WebView fields already have the moves and deletes, so the work is not to block them. An app that draws its own fields binds every key itself. Source: AppKit's `StandardKeyBinding.dict` and the standard Edit menu.

### Explanations

- **R35** MUST: A screen explains itself with its controls; a sentence is the last resort. Before writing a line under a name, a hint, or a notice, give each fact its device:

  | Fact | Device |
  |---|---|
  | Default value | The control's own value, or an empty field's placeholder |
  | Optional | `Optional` as the field's placeholder, or after its name when the placeholder shows a default |
  | Format, unit | An example as the placeholder; the unit as a label after the field |
  | Order, priority, fallback chain | Chips in order, numbered or joined by arrows, with the one in effect marked |
  | Several parallel facts | A table or grouped rows, one per fact |
  | A condition or consequence to know before acting | A box with a status icon and one sentence |
  | State | R24's shape and a short label |
  | What a state mark, icon, or button does, when its name can't say it | Its tooltip: the current state and what a click does. A screen reader reads it too. Never the only place for text the user must read to act (R26) |
  | What can be done with an item | R3's menu on a right-click, with the same commands on the item's `…` button, which the keyboard reaches. Each command names its action and shows its shortcut. One that can't run now stays, disabled, with its reason. Apple's context-menu guidance hides such commands and shortcuts; this rule shows them, because the menu is what explains the item |
  | Detail few people need | An ⓘ button that opens a popover, or R6's disclosure |

- **R36** MUST: Text that stays (an R5 line, a hint, a notice) holds one fact in one sentence. A second sentence gets a device from R35, or the reply says why it stays. Errors, limits, and expiry show when and where they happen, never as an explanation in advance. How the app is built (header names, internal paths, status codes) shows only where the user types, picks, or copies that value.

### Layout, type, and motion

- **R11** MUST: Page content is at most 1200pt wide, centered, with side margins of at least 16pt. Every page uses the same width.
- **R12** SHOULD: Dialogs and sheets are 600pt wide, confirmations 420pt, and long-text editors 880pt. An editor with many rows may grow with the window: 600pt until the window is 1071pt wide, then 56% of the window, at most 880pt. Height follows the content up to the window. System alerts keep their own size.
- **R13** MUST: Text uses only these sizes, measured from AppKit on macOS 26.6. magpie's own stylesheet drifted to 19 different px sizes; this table maps its roles onto the macOS sizes.

  | Size | macOS source | Use for |
  |---|---|---|
  | 26 | Large Title | One hero title, rarely |
  | 22, 17, 15 | Title 1, Title 2, Title 3 | Page, dialog, and section titles |
  | 13 | Body, Headline (bold), menu items, default control font | Body text, row names, menus, buttons, fields |
  | 12 | Callout, control content font | Values in pop-up buttons, segment labels, text buttons in dense views |
  | 11 | Subheadline, tooltips, small controls | Row sub-lines, captions, section labels, tooltips |
  | 10 | Footnote, Caption | Badges, footnotes |

- **R14** MUST: UI text uses the system font and code uses the system monospaced font. Numbers that change or sit in columns use tabular digits.
- **R15** SHOULD: A grid of cards packs them into columns: each next card goes to the column that ends highest, and each card is as tall as its content. The column count changes only when the cards change or the width fits a different count, so opening or folding a card never moves it.
- **R16** MUST: Motion uses one easing curve app-wide, durations of 120–260 ms, and small distances. A menu or popover grows out of the control it drops from. Under Reduce Motion, movement becomes a fade or a jump.

### The view never moves under the user

- **R17** MUST: A click never scrolls the window. Code scrolls only for the user's own scroll gesture or a control whose job is to scroll. When content appears above a clicked control, the control stays under the pointer. Rows that a control unrolls ("Show 7 more") open downward under it.
- **R18** MUST: Typing never moves the page. A text area that grows with its text keeps its container's height while it measures.
- **R19** MUST: When data arrives or a page redraws, the view stays where the user left it. A redraw never undoes a scroll the user is making.
- **R20** MUST: A scroll area inside a page keeps the wheel at its ends only while its content overflows vertically. A short list or a sideways-only scroller passes the wheel to the page.
- **R21** MUST: A background refresh keeps the rows that still exist in place, so a click that began before the refresh lands on its target. It redraws only when something changed, keeps the scroll, runs at most every 15 s when the window comes to the front, and waits while a field has focus, an editor, dialog, or menu is open, or an action runs.
- **R22** SHOULD: A page scrolled more than one screen shows a small pair of Scroll to top and Scroll to bottom buttons at its lower right. They never change the page height and stay clear of sticky bars at the bottom.

### Color and status

- **R23** MUST NOT: colored left-border stripes on cards, rows, or navigation. Show state with a dot or a color swatch.
- **R24** MUST: Status never relies on color alone. Idle, waiting, and good states are round dots; a failed state is an ✕ in the same box. Red and green dots look the same to a red-green color-blind reader.
- **R25** MUST: The default chart palette, in display order: each neighbour pair differs by CIE76 ΔE ≥ 40, and each series has ≥ 3:1 contrast on its card, in both themes (`check-colors.mjs series`). Offer a color-blind palette too; in it, line series also get their own dash patterns, because some color-blind-safe colors fall under 3:1 on a light card. Each thing keeps its color by a stable id, not its rank, so a re-sort, a metric change, or a reload never recolors it.
- **R26** MUST: Quiet text that people must read (captions, hints, help lines, labels of unselected options) in a color the app defines has ≥ 4.5:1 contrast on every surface it sits on, in both themes (`check-colors.mjs text`). macOS's own label colors are the platform's choice and darken under Increase Contrast, but text a user must read to act (an error, a required step) uses the primary label color: see the SwiftUI guide.
- **R27** MUST: Ship light and dark. Follow the system appearance unless the user picks one. Native controls, scrollbars, and embedded web content follow the theme shown.
- **R28** MUST: An icon's drawing is centered in its own box: fix the drawing, never nudge one use with an offset. Beside one line of text, an icon is centered on it. Beside two or more lines, it aligns with the top of the first line.
- **R29** MUST: Menus, popovers, and sheets float above the window with the system's shadow. A translucent surface stays at least 92% opaque, so it still reads where blur is off (Windows, Linux, Reduce Transparency).

### Menu bar apps

- **R30** MUST: The menu bar icon is a one-color template image, never a colored tile, so macOS can tint it for light, dark, and highlighted menu bars. Draw it for each size it shows at instead of scaling one large image down. Its tooltip is set and in the app's language.
- **R31** MUST: The menu bar panel is as tall as the tab it shows, shrinking as well as growing, within a minimum, a maximum, and the screen's room. Switching tabs animates the edge in 240 ms ease-out, or jumps under Reduce Motion.

### Language and tests

- **R32** MUST: Every user-visible string goes through the localization layer, tooltips and menu bar text included. Every supported language has every string with the same placeholders, and a test fails on a missing one.
- **R33** SHOULD: When a rule breaks once, add a test that fails on that break and names the rule. magpie pins each rule this way; its WebView tests run in both WebKit and Chromium, in every language, at 1180 and 420 wide.
