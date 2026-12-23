# WebView lane

For HTML, CSS, and JS shown as a desktop app window: Tauri, Wails, Electron, or a `WKWebView` inside a native shell. Values come from magpie's `internal/gui/assets/app.css` (MIT, Copyright (c) 2026 yetone), with two changes: text sizes follow R13 instead of magpie's own px sizes, and light `--muted` is magpie's `--ctl-fg` (see the token table). Contrast numbers were measured with `scripts/check-colors.mjs`.

## Contents

- [Base stylesheet](#base-stylesheet): tokens, selection, cursor, focus ring
- [Chart palettes](#chart-palettes): default and color-blind series colors
- [Components](#components): buttons, pop-up buttons, menus, fields, rows, sidebar, dialogs, and R35's devices
- [Motion](#motion)
- [Behavior recipes](#behavior-recipes): R1–R3, R8, R9, R17–R22, R34, and R36 in a WebView
- [Edit menu](#edit-menu): the native menu behind ⌘C, ⌘V, and ⌘Z
- [Window chrome](#window-chrome): title bar, drag regions
- [Platform differences](#platform-differences): Windows and Linux WebViews
- [Verify](#verify)

## Base stylesheet

Put `<meta name="color-scheme" content="light dark">` in `<head>`, then start the stylesheet with this block. `data-theme="light"` or `"dark"` on `<html>` is the user's own pick; without it the system appearance decides (R27).

```css
:root {
  color-scheme: light;
  --bg: #f4f4f6; --card: #ffffff; --card-2: #f9f9fb;
  --pill: #f1f1f4; --pill-hover: #e9e9ee; --seg-track: #e6e6eb; --seg-thumb: var(--card);
  --line: #e3e3e8; --line-2: #ececf0;
  --fg: #1c1c21; --fg-2: #4b4b53; --muted: #63636b; --faint: #b9b9c2;
  --accent: #4f46e5; --accent-soft: #eeedfd; --accent-fg: #ffffff; --sel: #ecebfb; --mark: var(--fg);
  --green: #189a58; --green-soft: #e4f6ec; --red: #d64545; --red-soft: #fbe9e9; --amber: #b45309; --amber-soft: #fbf0df;
  --pop-bg: rgba(255, 255, 255, .94);
  --shadow: 0 16px 44px rgba(20, 22, 30, .16), 0 2px 8px rgba(20, 22, 30, .06), 0 0 0 .5px rgba(20, 22, 30, .1);
  --seg-edge: 0 1px 2px rgba(0, 0, 0, .14), 0 0 0 .5px rgba(0, 0, 0, .08);
  --font: -apple-system, BlinkMacSystemFont, "SF Pro Text", "Segoe UI", system-ui, sans-serif;
  --code: ui-monospace, "SF Mono", Menlo, Consolas, monospace;
  --text-large-title: 26px; --text-title-1: 22px; --text-title-2: 17px; --text-title-3: 15px;
  --text-body: 13px; --text-callout: 12px; --text-small: 11px; --text-footnote: 10px;
  --ease: cubic-bezier(.2, .8, .2, 1); --ease-out: cubic-bezier(.23, 1, .32, 1);
  --x-mark: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 10 10'%3E%3Cpath d='M2 2l6 6M8 2l-6 6' stroke='%23000' stroke-width='2.4' stroke-linecap='round'/%3E%3C/svg%3E");
}
@media (prefers-color-scheme: dark) {
  :root:not([data-theme="light"]) {
    color-scheme: dark;
    --bg: #1a1a1e; --card: #232327; --card-2: #1f1f23;
    --pill: #2d2d33; --pill-hover: #36363d; --seg-track: rgba(255, 255, 255, .035); --seg-thumb: rgba(255, 255, 255, .15);
    --line: #333339; --line-2: #2c2c32;
    --fg: #ededf1; --fg-2: #b9b9c1; --muted: #9c9ca6; --faint: #90909a;
    --accent: #a5b4fc; --accent-soft: #2b2c47; --accent-fg: #14142a; --sel: #33345a;
    --green: #6fd99b; --green-soft: #1e3a2b; --red: #f28b82; --red-soft: #45272a; --amber: #f2b544; --amber-soft: #3f3220;
    --pop-bg: rgba(38, 38, 43, .96);
    --shadow: 0 16px 44px rgba(0, 0, 0, .55), 0 2px 8px rgba(0, 0, 0, .3), 0 0 0 .5px rgba(255, 255, 255, .1);
    --seg-edge: inset 0 .5px 0 rgba(255, 255, 255, .08), 0 1px 2px rgba(0, 0, 0, .3);
  }
}
:root[data-theme="dark"] {
  color-scheme: dark;
  --bg: #1a1a1e; --card: #232327; --card-2: #1f1f23;
  --pill: #2d2d33; --pill-hover: #36363d; --seg-track: rgba(255, 255, 255, .035); --seg-thumb: rgba(255, 255, 255, .15);
  --line: #333339; --line-2: #2c2c32;
  --fg: #ededf1; --fg-2: #b9b9c1; --muted: #9c9ca6; --faint: #90909a;
  --accent: #a5b4fc; --accent-soft: #2b2c47; --accent-fg: #14142a; --sel: #33345a;
  --green: #6fd99b; --green-soft: #1e3a2b; --red: #f28b82; --red-soft: #45272a; --amber: #f2b544; --amber-soft: #3f3220;
  --pop-bg: rgba(38, 38, 43, .96);
  --shadow: 0 16px 44px rgba(0, 0, 0, .55), 0 2px 8px rgba(0, 0, 0, .3), 0 0 0 .5px rgba(255, 255, 255, .1);
  --seg-edge: inset 0 .5px 0 rgba(255, 255, 255, .08), 0 1px 2px rgba(0, 0, 0, .3);
}
body {
  margin: 0; background: var(--bg); color: var(--fg);
  font: 400 var(--text-body)/1.4 var(--font); -webkit-font-smoothing: antialiased;
  cursor: default; user-select: none; -webkit-user-select: none;
}
:where(p, pre, code, kbd, samp, dd, td, .hint, .error) { user-select: text; -webkit-user-select: text; }
:where(button, label, summary, nav, menu, [role="tab"], [role="menu"], [role="menuitem"], [role="option"], [role="switch"], [draggable="true"]),
:where(button, label, summary, nav, menu, [role="tab"], [role="menu"], [role="menuitem"], [role="option"], [role="switch"], [draggable="true"]) * { user-select: none; -webkit-user-select: none; }
:where(input, textarea, [contenteditable]) { user-select: text; -webkit-user-select: text; }
button { font: inherit; color: inherit; cursor: default; }
a[href] { cursor: pointer; }
:where(button, a, [role="button"], [role="tab"]):focus-visible { outline: 2px solid var(--accent); outline-offset: 1px; }
code, pre, kbd { font-family: var(--code); }
```

| Token | Use |
|---|---|
| `--bg` | Window background, sidebar |
| `--card`, `--card-2` | Lists, cards, dialogs; an editor opened inside a card |
| `--pill`, `--pill-hover` | Control fills and hover surfaces. Text on `--pill-hover` turns `--fg`: dark `--muted` measured 4.41:1 there, under R26. |
| `--seg-track`, `--seg-thumb`, `--seg-edge` | Segmented control track, sliding thumb, and its edge shadow |
| `--line`, `--line-2` | Borders; separators between rows |
| `--fg`, `--fg-2` | Text; secondary text in controls |
| `--muted` | Quiet text people read (R26): 4.92–5.95:1 light, 5.03–6.38:1 dark on every surface above except `--pill-hover`. Light `--muted` is magpie's `--ctl-fg`; magpie's own light `--muted` (`#85858d`) measured 3.33:1 on `--bg`. |
| `--faint` | Placeholders, chevrons, disabled text, idle dots |
| `--accent`, `--accent-soft`, `--accent-fg`, `--sel` | Primary action, focus ring, soft badge, highlighted menu row |
| `--mark` | Ink of what is chosen (selected sidebar icon, chosen segment): the text color, graphite like the macOS sidebar, until the user picks an accent |
| `--green`, `--amber`, `--red` and `-soft` pairs | Good, waiting, failed (R24) |
| `--pop-bg`, `--shadow` | Menus and popovers (R29) |

## Chart palettes

Series colors in display order, as `--c1` … `--c7`. Give each thing its slot by a hash of its id (taking the next free slot on a clash, in id order), never by its rank (R25).

| Palette | Light (card `#ffffff`) | Dark (card `#232327`) |
|---|---|---|
| Default | `#2563eb #d97706 #059669 #db2777 #0891b2 #7c3aed #64748b`: passes `series` | `#60a5fa #fbbf24 #34d399 #f472b6 #22d3ee #a78bfa #94a3b8`: passes `series` |
| Color-blind (`:root[data-colorblind="1"]`, Okabe–Ito) | `#0072b2 #e69f00 #009e73 #d55e00 #cc79a7 #56b4e9 #64748b`: fails `series` (`#e69f00` 2.25:1, `#56b4e9` 2.31:1, ΔE 31.8 between the last two), so lines MUST carry the dashes below | `#56b4e9 #fbbf24 #2dd4bf #fb7185 #e879f9 #f0e442 #94a3b8`: passes `series` |

Color-blind dash patterns by series index 0–6 (`stroke-dasharray`): solid, `8 4`, `3.5 4`, `12 4 3.5 4`, `3.5 4 3.5 9`, `16 4`, `12 4 3.5 4 3.5 4`. The legend shows a short sample of each line, not a dot.

## Components

| Component | Recipe |
|---|---|
| Text button | `--text-callout`, color `--muted`, padding 3px 7px, radius 6px. Hover: color `--fg`, background `--pill`. |
| Bordered button | Height 27px, padding 0 10px, 1px `--line`, background `--card`, color `--fg-2`, `box-shadow: 0 1px 1px rgba(0,0,0,.04)`. Hover: border `--muted`, background `--card-2`, color `--fg`. |
| Primary button | Background `--accent`, color `--accent-fg`, weight 500. Hover: `filter: brightness(1.08)`. One per view. |
| Destructive | A text button that turns `--red` on `--red-soft` on hover. In a confirmation, filled `--red`. |
| Icon button | 26×26px, radius 7px, color `--muted`. Hover or on: background `--pill`, color `--fg`. |
| Press | Buttons, chips, and segments: `:active { transform: scale(.96) }`; icon buttons `.9`. Sidebar and list rows darken (`background: color-mix(in srgb, var(--fg) 10%, transparent)`) and never shrink, as a Mac sidebar row does. |
| Pop-up button (R3) | Height 25px, padding 0 5px 0 8px, radius 6px, background `--pill`, `--text-callout`. Value weight 500 with `tabular-nums`; chevron `--faint`, `--muted` on hover or open. Hover `--pill-hover`; open `box-shadow: inset 0 0 0 1px var(--accent)`. Give buttons in one list the same width so their chevrons line up. |
| Menu, popover (R3, R29) | Width 262–320px, `max-height: min(360px, 70vh)`, radius 11px, background `--pop-bg` with `backdrop-filter: blur(24px)` (Mac only, see Platform differences), `box-shadow: var(--shadow)`. Rows 30px high (28px in right-click menus), padding 0 8px, radius 7px, `--text-body`. Highlighted row `--sel`; the current value has a check mark on the right in `--accent`. Group header 11px/600 in `--muted`. Shortcuts right-aligned, 11px, `--muted` (magpie's `--faint` is under R26). Separator 1px `--line-2` with 3px 6px margin. A long menu gets a search row on top, 36px high. Keyboard: ↑↓ move, Enter picks, Escape closes, typing a letter jumps to the first match. |
| Menu motion (R16) | Grows from the trigger's middle: `transform-origin: var(--ox) top`; in with a .14s fade and `.24s var(--ease-out)` from `translateY(-6px) scale(.94)`; out in .15s to `scale(.96)`. Under reduced motion it only fades. |
| Segmented control (R4) | Track `--pill` (`--seg-track` in a toolbar), padding 2px, radius 7px. Options 22px high, padding 0 10px, radius 5px, `--text-callout`, color `--muted`; hover `--fg-2`; chosen `--mark`. A thumb slides under the chosen option: radius 5px, background `--seg-thumb`, `box-shadow: var(--seg-edge)`. A focus ring inside the track uses `outline-offset: -2px`. |
| Text field | Height 27px, padding 0 9px, radius 7px, `--text-body`, 1px `--line`, background `--card`. Focus: `border-color: var(--accent); box-shadow: 0 0 0 3px color-mix(in srgb, var(--accent) 22%, transparent)` with a .12s transition. Placeholder `--faint`. No field keeps the browser's default inset box. |
| Checkbox | 14px, radius 4px, 1px `--faint` border; checked: `--accent` fill with a white check that scales in. |
| List | Background `--card`, 1px `--line`, radius 12px, `overflow: hidden`. Rows are separated by `.row + .row { border-top: 1px solid var(--line-2) }`. |
| Row | Window: min-height 48px, padding 7px 12px 7px 14px, gap 12px, icon 22px. Menu bar panel: 40px, padding 5px 9px 5px 11px, gap 9px, icon 18px. Name `--text-body`/500; sub-line `--text-small` in `--muted`, one line with an ellipsis in lists and wrapping in settings rows (R5). The text column gets `flex: 1 1 auto; min-width: 0`. |
| Icon beside two lines (R28) | `align-self: flex-start`, then a `margin-top` that puts the icon on the first line and the same negative `margin-bottom`, so the row keeps its height (magpie: 4.75px for a 22px icon beside 13px/1.4 text). |
| Sidebar | 212px wide (184px in a window under 860px), background `--bg`, a .5px `--line` right edge. Its edge drags it wider or narrower (an 8px handle, `cursor: col-resize`), and the handle is out of the Tab order, as a Mac split view's divider is. Group title 11px/500, `letter-spacing: .04em`, `--muted`. Items 30px high, padding 0 8px, radius 7px, `--text-body`, color `--fg-2`, gap 9px; hover `--pill`; chosen: background `--card` with `--seg-edge`, weight 500, icon in `--mark`. |
| Dialog (R12) | `width: min(600px, 100%)`, radius 14px, background `--card`, `box-shadow: 0 0 0 1px var(--line), 0 24px 60px rgba(0,0,0,.32), 0 2px 8px rgba(0,0,0,.12)`. Header and footer bars min-height 48px, padding 0 18px, separated by `--line-2`; only the body scrolls (padding 14px 18px). Scrim `rgba(0,0,0,.28)` with `backdrop-filter: blur(8px) saturate(1.1)`. While it is open, the header and sidebar get `inert`. |
| Confirmation | `width: min(420px, 100% - 32px)`, padding 22px, radius 14px, title `--text-title-3`, body `--fg-2` with line-height 1.6. |
| Tooltip | Background `--fg`, color `--bg`, padding 3px 8px, radius 6px, `--text-small`/500, max-width 260px; appears with a 90ms opacity and 140ms transform transition. It shows on hover and on `:focus-visible`, beside or below its trigger and never over it, and the trigger names it in `aria-describedby` (R35). |
| Badge | `--text-footnote`/600, padding 1px 5px, radius 4px, on a `-soft` background with the matching ink. Neutral (R35's `Optional`, after the name): `--pill` with `--muted`. |
| Order chips (R35) | An `<ol>` of neutral Badges, gap 4px, joined by `›` in `--faint` (`aria-hidden`). The one in effect: `--accent-soft` with `--accent`. A unit or fixed prefix is a `--muted` label inside the field's box, beside the input. |
| Notice box (R35) | Padding 8px 10px, radius 8px, background `--amber-soft`, `--red-soft`, or `--pill`. A 14px status icon in the matching ink on the first line (R28), then one sentence in `--fg`: light `--amber` and `--red` on their `-soft` pair measured 4.46:1 and 3.74:1, under R26 for text. No colored left edge (R23). |
| Right-click menu (R35) | `contextmenu` on the row opens the Menu row's menu at the pointer (right-click and ⌃-click; Shift+F10 off the Mac), and the row's `…` icon button opens the same one. A command that can't run: `aria-disabled="true"`, name in `--faint`, its reason on a second line in `--text-small` `--muted`. It stays in the ↑↓ order, so a screen reader reads the reason. |
| Info popover (R35) | An ⓘ icon button after the name opens the Menu row's surface with padding 10px 12px, `--text-small`, max-width 260px. Click or Enter opens it; Escape or a click outside closes it and returns focus. |
| Status dot (R24) | 6px circle: idle `--faint`, good `--green`, waiting `--amber` (blinking once a second), failed `--red` with `mask: var(--x-mark); border-radius: 0; transform: scale(1.5)`. |
| Scrollbars | Mac: 8px, thumb `--faint` with a 2px transparent border and `background-clip: padding-box`, radius 8px, hover `--muted`, no arrow buttons. Elsewhere: 10px with a 3px border. The page scroller keeps `overflow-y: scroll` and subtracts the measured bar width from its right padding, so content never shifts when the bar comes or goes. |

## Motion

- `--ease` for state changes in .12–.16s; `--ease-out` for things that arrive in .22–.26s (R16).
- A page enters in .24s from `translateY(5px)` with a fade.
- A theme switch cross-fades background, text, and border colors for .25s while a `theming` class is on `<html>`.
- Reduced motion: `@media (prefers-reduced-motion: reduce) { *, *::before, *::after { animation-duration: .01ms !important; animation-iteration-count: 1 !important; transition-duration: .01ms !important; } }`; menus then only fade.
- When the window is hidden (`document.visibilityState === "hidden"`), add a class that sets `animation-play-state: paused`, so a menu bar app costs nothing while closed.

## Behavior recipes

| Rule | How |
|---|---|
| R1 | The base stylesheet gives controls the arrow and `a[href]` the hand. Drag handles: `cursor: grab`, and `grabbing` while dragging. |
| R2 | The base stylesheet's three `:where()` rules. They have no specificity, so a view's own rule (a list being sorted) still wins. |
| R3 | One menu component (magpie: `openProtoMenu`) for every choice, with the keyboard handling in the Menu row. No `<select>` anywhere. |
| R8 | One handler takes Back: the visible element marked `data-back`, else the header's back button, and runs its `onclick` with the user's event, so its unsaved-changes check runs. Mouse side buttons: Chromium (WebView2) sends `button` 3 and 4 and would also go back in its own history on `mouseup`, so cancel that; Mac WebKit sends them as `mousedown`, `mouseup`, and `auxclick`. Ignore Back under a dialog or menu. |
| R9 | `keydown` for ⌘F (Ctrl+F off the Mac, where ⌃F moves the caret) calls `preventDefault()`, focuses the page's search field, and selects its text. In a browser tab (the same UI served on the web), leave the browser's own find alone. |
| R17 | Scroll only inside the handler of the user's own scroll action or a scroll button. On a click, record the clicked element's `getBoundingClientRect().top`; after the update renders (`requestAnimationFrame`), scroll by the difference unless the user scrolled meanwhile. A view at its top stays at its top. When a click leaves the page shorter, keep a spacer at its foot until the user scrolls. |
| R18 | Before measuring an auto-growing `textarea`, set its container's `min-height` to the current height; set the textarea to `height: auto`, read `scrollHeight`, set the height, then clear the `min-height`. |
| R19 | Keep the browser's scroll anchoring on (`overflow-anchor: auto`). Around a redraw, remember `scrollTop`; afterwards undo only a move against the user's last scroll direction (the browser clamping to a briefly shorter page), never a move in the direction the user is scrolling. |
| R20 | On `pointerover` and on each `wheel`, walk from the target up to the page scroller and add a `holds` class to every box that scrolls vertically and overflows (`scrollHeight > clientHeight`); CSS: `:where(.holds) { overscroll-behavior-y: contain; }`. A blanket `overscroll-behavior: contain` is wrong: Chromium holds the wheel in a contained box that doesn't overflow and in a sideways-only box (magpie's finding). Where `overscroll-behavior` is missing (Safari 15), cancel a wheel event that pushes past a `.holds` box's end. |
| R21 | Listen to `visibilitychange` and the window's `focus`; skip a read under 15 s after the last one or while a field has focus, a dialog or menu is open, or an action runs. Compare the new data with the drawn data before redrawing, and render lists by key so rows that remain keep their nodes. |
| R22 | A fixed capsule of two chevron buttons at the lower right, above sticky bars; a `ResizeObserver` on the page places it again when the page changes size. Load its script on the first scroll. |
| R34 | `<input>`, `<textarea>`, and `contenteditable` already have the moves and deletes (⇧⌥↑ and ⇧⌥↓ select to the same column one paragraph away in both engines: leave that). Every `keydown` handler returns before `preventDefault()` when `e.isComposing \|\| e.keyCode === 229`; an app-wide one also returns when the key is in R34's table and the target is inside `input, textarea, [contenteditable]`. On the Mac, app shortcuts test `e.metaKey`, never `e.ctrlKey \|\| e.metaKey`, which also takes ⌃A, ⌃E, and ⌃K. MUST NOT set `value` between `compositionstart` and `compositionend`. ⌘A, ⌘C, ⌘X, ⌘V, ⌘Z, and ⇧⌘Z need the [Edit menu](#edit-menu). |
| R36 | Render a field's error under that field only while it holds, with `role="alert"`. The page has no standing text about errors that may come. |

## Edit menu

On the Mac, ⌘A, ⌘C, ⌘X, ⌘V, ⌘Z, and ⇧⌘Z reach a WebView field through the app's Edit menu (R34). Tauri, Wails, and Electron add one while the app sets no menu of its own. A custom menu replaces it, so put Edit back:

| Stack | Edit menu in a custom menu |
|---|---|
| [Tauri 2](https://v2.tauri.app/learn/window-menu/) | A submenu with the predefined items: `SubmenuBuilder::new(app, "Edit").undo().redo().separator().cut().copy().paste().select_all().build()?`. MUST NOT call `.enable_macos_default_menu(false)` without one. |
| [Wails v2](https://v2.wails.io/docs/reference/menus) | `AppMenu.Append(menu.EditMenu())` when `runtime.GOOS == "darwin"` |
| [Wails v3](https://v3.wails.io/features/menus/application/) | `menu.AddRole(application.EditMenu)` |
| [Electron](https://www.electronjs.org/docs/latest/api/menu) | `{ role: 'editMenu' }` in the template. `Menu.setApplicationMenu(null)` removes the default menu. |

## Window chrome

- Mac window with a hidden title bar: header 50px high with 96px of left padding for the traffic-light buttons (magpie centers them 25.75pt from the top).
- The header is the window's drag region and every control in it is not: Wails `--wails-draggable: drag` and `no-drag`; Electron `-webkit-app-region: drag` and `no-drag`; Tauri the `data-tauri-drag-region` attribute on the header.
- While a dialog is open, the title bar still drags the window: a strip as high as the title bar sits above the scrim and takes the drag.
- Windows caption buttons: 46px wide, Segoe Fluent Icons at 10px, hover `color-mix(in srgb, var(--fg) 9%, transparent)`, close hover `#c42b1c` with a white glyph; the header keeps 146px free on the right.

## Platform differences

Set these classes before the first paint, from `navigator.platform`: `/^Mac/` → `body.mac`, `/^Linux/` → `body.linux`, `/^Win/` → `html.win`.

| Area | Mac (WKWebView) | Windows (WebView2) | Linux (WebKitGTK) |
|---|---|---|---|
| Backdrop blur | On | Off: a full-window filter stalls WebView2 while a dialog is open | Off: the blur repaints on the CPU every frame (magpie measured 25 ms against 16 ms per frame) |
| Grab cursors | System hands | `default`: Chromium draws its own small white hands, which vanish over light cards | System hands |
| UI font | `--font` above | `"Segoe UI Variable Text", "Segoe UI", "Microsoft YaHei UI", "Microsoft YaHei", system-ui, sans-serif` | `--font` above |
| Scrollbar | 8px | 10px | 10px |
| Menu bar panel | Translucent: the page paints a thin tint over the system's frosted view | No rule in magpie's notes | A solid window; the page paints `--bg` whole |

Every translucent surface stays at least 92% opaque (R29), so turning blur off changes almost nothing.

## Verify

| Check | Command or action |
|---|---|
| Both engines | `npx playwright test --project=chromium --project=webkit`, with both projects defined in `playwright.config` (Mac WKWebView is WebKit; Windows WebView2 is Chromium) |
| Languages | Run the suite once per supported language, switching the app's language before each run |
| Widths | Windows at 1180 and 420 wide (`page.setViewportSize`) |
| Clicks never scroll (R17) | A test that clicks each control on each page and asserts the page's `scrollTop` didn't change |
| Editing keys (R34) | On a Mac, a test for one `<input>` and one `<textarea>`: put the caret in the middle, `page.keyboard.press('Meta+ArrowUp')`, `'Meta+Backspace'`, `'Alt+ArrowLeft'`, and so on, then assert `value`, `selectionStart`, and `selectionEnd`. Playwright has no app menu and no input method, so in the real shell also press ⌘A, ⌘C, ⌘V, and ⌘Z, and type `한글` with a Korean input method, pressing ⌘← and Return before the last syllable is finished |
| Explanations (R35, R36) | Read every sub-line, hint, and notice on the changed screens: each holds one fact in one sentence, and none repeats what a control already shows. Tab to each tooltip trigger and right-click each changed item |
| Themes and motion | `page.emulateMedia({ colorScheme: 'dark' })`, `'light'`, and `{ reducedMotion: 'reduce' }` |
| Colors | `node <this-skill-folder>/scripts/check-colors.mjs series …` and `text …` for each theme |
| The real shell | Run the app once in Tauri, Wails, or Electron on each target OS: drag regions, traffic lights, and blur exist only there |
