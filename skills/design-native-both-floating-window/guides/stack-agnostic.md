# Stack-Agnostic Guide: Translucent Floating Desktop Window (macOS + Windows)

Principles, values, formulas, platform differences, the two windows, the sidebar, pitfalls, and checks for the translucent desktop chat panel in any desktop stack (SwiftUI/AppKit, Tauri, Wails, WinUI/WPF, Qt, or Electron). The round button that the panel shrinks into, and the throw that leads to it, are in [floating-button.md](floating-button.md).

## Contents

- [Measured Design Tokens & Geometry](#measured-design-tokens--geometry)
- [Translucency & Platform Parity (macOS vs Windows)](#translucency--platform-parity-macos-vs-windows)
- [Conversation Window & Composer Window](#conversation-window--composer-window)
- [Motion & Spring Physics](#motion--spring-physics)
- [Resizing, Auto-Fit & Composer-Only Collapse/Unfold](#resizing-auto-fit--composer-only-collapseunfold)
- [Bubble Stability, Scroll Anchoring & Under-Dock Blur](#bubble-stability-scroll-anchoring--under-dock-blur)
- [Hover, Focus, Click-Through & Cursor Rules](#hover-focus-click-through--cursor-rules)
- [Adding a Right-Hand Desktop Sidebar](#adding-a-right-hand-desktop-sidebar)
- [Don't Do: Battle-Tested Pitfalls](#dont-do-battle-tested-pitfalls)
- [Verification Checklist](#verification-checklist)

## Measured Design Tokens & Geometry

Every value below comes from real measurements and production iteration; keep the ratios when adapting to native toolkits.

### Window & box dimensions (R1, R7, R12, R13)

| Parameter | Value | Why |
|---|---|---|
| Default content box | `380 × 336 pt` | Fits 3–4 compact bubbles + two-row composer dock without crowding desktop work |
| Minimum content box | `300 × 220 pt` | Smallest width where dock controls (`close`, `attach`, `machine`, `model`, `send`) stay unbroken |
| Expanded height target | `max(572, userHeight + 236) pt` | Always gives meaningful vertical growth even after user manually resized taller |
| Transparent outer margins | `top 24, right 32, bottom 40, left 32 pt` | Native glass shadows spread ~32 pt and hang lower than the island (`40 pt` bottom avoids clipping) |
| Default position | Horizontally centered, `12 pt` above work-area bottom, on the display under the pointer; each display remembers its last position | Clears macOS Dock / Windows taskbar cleanly while anchoring islands low-center |
| Island gap | `6 pt` between bubbles, dock, and hover outline; `10 pt` between the chat column and the sidebar | Consistent rhythm inside the box |
| Hover box outline | `inset -6 pt`, `radius 26 pt` | Concentric with the `20 pt` dock corner (`20 + 6`); dual stroke `1 px white 55%` + outer `1 px black 22%` on one rounded path (border + `1 px` spread shadow) reads on any background |
| Hover top drag bar | `height 28 pt`, `radius 999 pt`, centered pill `32 × 4 pt` | Always gives a safe grab surface when focused messages fill the feed; dock caps at `boxHeight - 28 pt` |
| Resize handles | `10 px` thick (`8 px` out, `2 px` in); corners `18 × 18 px` | Spans the `6 px` hover outline so the visible border is the resize edge; split east handle adds inner `2 px` strip beside scrollbar |
| Off-screen drag grab strip | `>= 64 pt` visible inside some work area | Allows parking panels partially off-screen without ever losing them |

### Typography, radii & surfaces (R3, R5, R6, R19)

| Element | Size / Radius | Surface (macOS Native Glass) | Surface (Windows / CSS Fallback) |
|---|---|---|---|
| System UI font | `-apple-system, BlinkMacSystemFont, "Segoe UI", system-ui, sans-serif` | Native | Native |
| Mono font | `ui-monospace, "SF Mono", Menlo, Consolas, monospace` | Native | Native |
| Bubble body text | `12 px` (`leading-snug`), headings `13 px`, code `11 px`, tables `12 px` | Flat borderless semantic bubble, `box-shadow: none` | Flat borderless semantic bubble + drop shadow (`0 8px 22px -8px rgba(0,0,0,.24)` light, `0 10px 26px -8px rgba(0,0,0,.56)` dark) |
| Metadata / timestamps / pills | `11 px` labels, `10 px` timestamps & counters (`tabular-nums`) | Hover pill `popover 88%`, `1 px` subtle border, `6 px` radius | Same |
| User bubble | Max width `min(82%, 100% - 64 px)`, `16 px` radius, pad `6 × 10 px` | Theme primary fill + primary foreground | Same |
| Assistant bubble | Max width `78%` of the chat column, `86%` when the column is narrower than `640 px`; `16 px` radius, pad `6 × 10 px` | Theme grouped-card fill (copy button and timestamp use the free strip beside it) | Same |
| Error / pending cards | `12 px` radius, pad `6 × 10 px` (error) or `8 × 10 px` (pending) | Semantic danger/warning surface or native glass + `40%` warning rim | CSS glass island + `36%` warning border |
| Composer / dock island | `20 px` radius (native and CSS), pad `8 × 10 px` | Native glass behind + subtle `26%` light / `24%` dark tint + inner glow, no CSS blur, border, or shadow | `backdrop-filter: blur(19.2px light / 25.6px dark) saturate(1.60 light / 1.51 dark) brightness(1.03)`, `74%` light / `68%` dark tint clipped to the padding box, one even `1 px` border (`white 55%` light with `12%` contrast color mixed in, `white 15%` dark), inner glow, same drop shadow as bubbles |
| Island colors | Tint base: the app's window background in light mode, its card background in dark mode | Inner glow: a `155deg` linear gradient over the tint, white `32%` light / `6%` dark at the start, transparent at `48%`, white `4%` light / `2%` dark at the end | Same, transparent at `46%`, white `6%` light / `2%` dark at the end |
| Opaque island (R6) | Same radius and padding | Solid tint base + `1 px` border + the CSS drop shadow. Border: the app's border color for Reduce Transparency, its strongest foreground for Increase Contrast | Same |
| Sidebar island | `20 px` radius | Native glass behind + `42%` tint (light and dark) + `155deg` inner glow | Same `backdrop-filter`, border, and shadow as the dock, `82%` light / `78%` dark tint |
| Hover backdrop | Matches box outline (`-6 px`, `26 px` radius) | `NSVisualEffectView` Popover (`material 6`), `alpha 0.8`, `200 ms` fade, placed BELOW all glass views | Solid tint `72%` `--background`, NO `backdrop-filter` |
| Working indicator | `3` dots (`6 px`, `4 px` gap), `50%` idle opacity, `radius 999 px` | Highlight dot steps `3` positions in `1.2 s` (`2.5` repaints/s) | Same |

## Translucency & Platform Parity (macOS vs Windows)

| Concern | macOS (AppKit / SwiftUI / WebView shell) | Windows (WinUI / WPF / WebView2 / Electron) |
|---|---|---|
| Window type (both windows) | Non-activating floating panel (`NSPanel`, `hidesOnDeactivate = false`, `opaque = false`, `hasShadow = false`, `backgroundColor = .clear`). To let the margins and a throw pass the screen edge, return the input from `constrainFrameRect(_:to:)` (Electron: `enableLargerThanScreen`) | Frameless layered transparent window (`transparent = true`, `#00000000`, `skipTaskbar = true`) — **NEVER** enable DWM `acrylic` or `mica` on a multi-island window (fills the whole rectangle including shadow margins and air gaps) |
| Order while active (R31) | Composer window at level `.floating`, conversation window one level below it | Both topmost, composer window raised last |
| Order while sent back (R32) | Conversation window one level below ordinary windows (`.normal - 1`); composer window unchanged | Clear topmost on the conversation window, then `SetWindowPos(hwnd, HWND_BOTTOM, …, SWP_NOSIZE \| SWP_NOMOVE \| SWP_NOACTIVATE)`; composer window unchanged |
| Per-island glass | macOS 26+: `NSGlassEffectView` (`style = regular`, per-island `cornerRadius`). Older macOS: `NSVisualEffectView` (`material = hudWindow`, `blendingMode = behindWindow`, `state = active`, `layer.masksToBounds = true`). Cap pool at `40` (chrome first, newest bubbles first). | No per-island OS blur API on a transparent layered window; render CSS/shader translucent islands with one even border and drop shadows. |
| Virtual desktops / Spaces | Stay on shown Space (`IgnoresCycle \| FullScreenAuxiliary \| MoveToActiveSpace`); NEVER mix `CanJoinAllSpaces` with `MoveToActiveSpace` (AppKit exception). Check `isOnActiveSpace` on global shortcut. | Stay on active desktop; re-assert `alwaysOnTop` on every show because Windows drops topmost Z-order across hide/show cycles. |
| Foreground focus from global shortcut | Show the conversation window without activation, then `show()` + `focus()` the composer window. A non-activating panel accepts key focus without raising the main app window. | Show the conversation window without activation. Windows foreground lock blocks plain `focus()` from another app; reveal the composer window via `setAlwaysOnTop → show → moveTop → focus → AttachThreadInput(curTid, fgTid, true) + SetForegroundWindow(hwnd) + detach`. |
| First press on an unfocused window | macOS uses the first press only to activate a window that is not above ordinary windows. Accept it in both windows (`acceptsFirstMouse(for:)` → `true`), or the press that raises the conversation does nothing else. | The first press reaches the window. |
| Unfocused hover cursor | macOS WindowServer ignores cursor changes from inactive apps unless `SetsCursorInBackground` is enabled on the CGS connection: `CGSSetConnectionProperty(c, c, "SetsCursorInBackground", true)` with `c = CGSMainConnectionID()`, both from CoreGraphics. While it is on, every cursor the process sets shows over every app, so switch it on only while the pointer is over the panel. Re-apply the cursor on mouse move, and on leave/margin/focus/hide set `arrowCursor` and switch it off. It is private API: without it (Mac App Store), the arrow stays while another app is active. | Windows delivers standard hit-test cursors to transparent non-ignored areas natively. |
| Global drag / mouse-up detection | `NSEvent.pressedMouseButtons & 1` | `GetSystemMetrics(SM_SWAPBUTTON = 23)` → `GetAsyncKeyState(VK_LBUTTON or VK_RBUTTON) & 0x8000` |
| Top-edge resize bridge | One `CALayer` PNG snapshot per window (`zPosition = 1000`) over its hidden web/content layer while shifting bounds + glass views of both windows atomically inside `CATransaction` (`disableActions = true`). | Standard bounds update (or native WinUI layout resize without Chromium macOS top-left stale-frame pinning); keep composer-only height fitting active. |
| Global shortcut conflicts | Register accelerator; warn if taken. In a native app, `RegisterEventHotKey` reports a conflict (`eventHotKeyExistsErr`) only when both apps pass `kEventHotKeyExclusive`. (Platform API, not used by T3.) | Very common on Windows (IME / OEM overlays); verify registration return value and show a non-blocking toast linking to keybinding settings. |
| Accessibility | Follow `NSWorkspace.accessibilityDisplayShouldReduceMotion`, `prefers-reduced-transparency`, and `prefers-contrast: more`. Hide all native glass and the hover backdrop while `accessibilityDisplayShouldReduceTransparency` or `accessibilityDisplayShouldIncreaseContrast` is on. | Follow system animation settings (`prefersReducedMotion`), `prefers-reduced-transparency`, and Windows High Contrast (`prefers-contrast: more`). |

## Conversation Window & Composer Window

One OS window has one place in the window order. The text field must stay on top while the messages must stop covering the app the user works in, so the panel needs two windows.

1. **Layers (R31)**:

   | | Conversation window | Composer window |
   |---|---|---|
   | Draws | Feed, cards, sidebar, hover outline and backdrop, drag bar, resize handles, stash button | Dock (text field and its controls), dock menus, full-size image and file previews |
   | Native glass | Bubbles, cards, sidebar, stash button | Dock only |
   | On show | Shown without activation | Shown after it, takes keyboard focus |

   - Both windows have the same bounds, so one point has the same local coordinates in both. Position the dock at the bottom of the box in the composer window, with the chat column's width and a maximum height of `boxHeight - 28 pt`.
   - Put an invisible spacer with the dock's measured height in the conversation layout and update it in the frame the dock changes. All rules about `dockInset` and `composerOnlyHeight` then work as in one window.
   - Put every native operation behind one controller that acts on both windows: create, show, move, resize, set opacity, capture for the top-edge bridge, hide, and destroy. If one of the two closes, destroy the other.
   - Drive the open, stash, unfold, and fade animations from the composer window's frame callback. The engine can stop frames in the conversation window while another app covers it.
2. **Dimmed and sent back (R32)**: two states with one difference.

   | State | Condition | Effect |
   |---|---|---|
   | Sent back | `open && !stashed && !focused && !pointerActive && !popupOpen` | The conversation window goes behind other apps' windows, as in the platform table |
   | Dimmed | The same, and `!pointerInside` | The feed, the "Latest" pill, and the native glass of the bubbles fade to `0.35` |

   - `focused` is true when either window has focus. `pointerActive` covers a pressed button, a move, and a resize. `popupOpen` covers menus, dialogs, and previews in either window.
   - Hover ends only the dimming. A press anywhere on the panel (dock, message, empty space, drag bar), a focus change, or an opened popup changes the order. A pointer that only passes over the panel MUST NOT cover the app that the user works in.
   - Set the order at once, and the opacity `1` at once on the way back.
   - The part that no other app covers stays visible and takes hover and presses. The pointer and clicks over a covered part belong to the app in front. When the pointer leaves the dock while the conversation is sent back, clear the hover state: a covered window gets no leave event.
   - While the keyboard passes between the two windows, neither has the focus for a moment. Check the real focus of both windows before you send the conversation back, or it drops and rises on every such press.
   - Focus in the text field keeps the panel active, so the messages cover the app behind while the user types and go back when another app takes the focus, also with the pointer still over the panel.
   - Reorder without activation. The caret, selection, draft, and scroll position MUST stay as they are.
3. **Which window takes the mouse (R33)**:
   - The composer window lies over the whole box, so it ignores the mouse by default and forwards moves.
   - On every mouse event of either window, the main process tests the point against the dock's last known rounded rect (`hypot(beyondX, beyondY) <= cornerRadius` in the corners) and switches the composer window between taking and ignoring the mouse. An open dock popup makes it take the mouse everywhere.
   - While the primary button is down, keep the current window.
   - A press on the box takes focus from the composer window, and its blur event can arrive after the press. Keep a held press or drag through that blur; the release or the end of the pointer capture ends it.
   - One window reports a pointer leave when the other takes over. Clear the hover state only when the pointer left both.
4. **Which window has the keyboard (R42)**:
   - A focus that comes back within `200 ms` after either window lost it moved between the two windows. It is no new focus, so a drag on a message selects text instead of moving the panel (R25).
   - Remember whether the text field had the keyboard last. After a press that only moved or resized the panel, and after a preview closes, give the keyboard back to the composer window. Focusing the text field inside its window is not enough; the window itself must become the key window.
   - After the user selected text in a message, leave the focus there, so they can copy it.
5. **Menus and dialogs (R43)**:
   - Draw a context menu in the window that was pressed. macOS gives a window the keyboard on a left press only, so focus the window on a right press too; the arrow keys and `Escape` then reach the menu.
   - Keep the menu `4 pt` inside the box, not only inside the window with its transparent margins. Where it overlaps the dock's column, end it `4 pt` above the dock, because the composer window lies on top. A menu taller than the free space scrolls inside.
   - Show a confirmation dialog in the composer window and give that window the keyboard. In the conversation window the dock would cover it.

## Motion & Spring Physics

All interactive springs use a 4-substep RK4 damped harmonic oscillator parameterized by Apple's `dampingRatio` ($\zeta$) and `response` ($T$, seconds), with $\omega = 2\pi / \max(0.08, T)$, $k = \omega^2$, $c = 2\zeta\omega$, and frame $\Delta t$ clamped to $\le 0.05\text{ s}$:

| Motion | $\zeta$ | Response $T$ | Visual Mapping | Settle Threshold |
|---|---|---|---|---|
| Panel open / close (R1) | `1.0` | `0.22 s` | `translateY = (1 - x) * 18 px`, `scale = 0.94 + 0.06 * x`, `opacity = clamp(x, 0, 1)` | `|x - target| < 0.0008` and `|v| < 0.002` |
| Composer-only unfold (R11) | `1.0` | `0.22 s` | Same curve on feed container (`transform-origin: bottom`), started after top headroom clears (`100 ms` fallback) | Same |
| Panel to button (R15, R37) | `1.0` | `0.30 s` | See [floating-button.md](floating-button.md#shrinking-and-growing) | Same |
| Arrival glide (R18) | `1.0` | `0.22 s` | Whole feed content `translateY(x)` from `rise` to `0`; clamp `|x| <= viewportHeight` and carried `|v| <= (2π / 0.22) * |x|` | `|x| < 0.25 px` and `|v| < 10 px/s` |
| Inactive conversation fade (R32) | `1.0` | `0.18 s` | Feed and bubble-glass opacity `1 → 0.35`; the way back to `1` is instant, on hover too | Same; instant under Reduce Motion |
| Hover outline / backdrop / drag bar (R24) | CSS `ease-out` / `NSAnimationContext` | `200 ms` | Opacity `0 ↔ 1` (`0 ↔ 0.8` for native Popover backdrop) | Instant under Reduce Motion |
| Hover copy & timestamp (R25) | CSS `ease` | `150 ms` | Opacity `0 ↔ 1` (copy check feedback lasts `1400 ms`) | Instant under Reduce Motion |

## Resizing, Auto-Fit & Composer-Only Collapse/Unfold

1. **Logical box vs OS window (headroom model, R8–R9)**:
   - Maintain a logical `box` (user-sized islands + outer margins) and a signed `headroom`:
     - `headroom > 0`: temporary empty space above `box` during a macOS top-edge drag (window top = `box.y - headroom`, height = `box.height + headroom`).
     - `headroom < 0`: top-cropped window for a short conversation or composer-only state; content layout keeps full `box` height, `box` shifts up by `headroom` (`--floating-bot-cut = max(0, -headroom)`), and visible UI (`box-outline`, `drag-bar`, resize handles) starts at `insetTop + cut`.
   - When `headroom` changes from negative back to `0`, shift `box.y` into work-area bounds ONLY as needed (so a composer-only bar parked under the menu bar unfolds downward instead of off-screen, while intentional off-screen overhangs stay put).
2. **Zero-flash top-edge bridge (R8)**:
   - Compute overlapping screen rect between `current` and `next` window bounds (`captureRect` in top-down DIPs, `layerFrame` in bottom-up AppKit DIPs, `deltaCssY = current.y - next.y`).
   - Capture `captureRect` of both windows asynchronously (pre-warm capture pipeline with `1×1` capture on first show). Bridge only when both windows can.
   - Inside one `CATransaction` (`disableActions = true`): in each window display its `CGImage` on `snapshotLayer` (`zPosition = 1000`) and hide the web compositor view (`alpha = 0`), then call `setBounds` on both and shift all cached native glass rects + feed mask + backdrop by `deltaCssY`.
   - Ignore stale renderer glass frames until a frame's `interactiveRect` bottom aligns with `viewHeight - insetBottom` within `1 px` and its top matches `max(0, headroom) + insetTop`.
   - Swap `snapshotLayer` off and restore web compositor `alpha = 1` after `34 ms` (`17 ms` during active drag; `300 ms` hard timeout).
3. **Auto-fit state machine (R9)**:
   - Hold full box (`fitHeight = null`) when: open modal/menu/popover, image/file preview open, popped-out, stashed, or right-hand sidebar open. While active (working/preparing/pending send/non-empty draft), take the full box as soon as the conversation outgrows the shown height, and do not shrink.
   - Freeze fit state during active edge drags (`resizing = true`) and ignore transient `0 px` box height measurements.
   - After manual vertical resize (non-collapsed), save `minFitHeight = draggedHeight - insetHeight` so short conversations never shrink back on release; clear `minFitHeight` on hide, close, throw, or height toggle, and keep it when the sidebar opens or closes (R29).
4. **Composer-only collapse & unfold (R10–R11)**:
   - `composerOnlyHeight = dragBar (28) + gap (6) + composerHeight + (errorHeight ? errorHeight + 6 : 0)`.
   - `floor = min(ceil(composerOnlyHeight) + insetHeight, area.height)`.
   - Collapse when dragged height `<= collapseAt` (`max(floor, min(floor + 24, startHeight - 16))`, or `startHeight - 16` when the drag starts at or below `floor`); expand when `>= expandAt` (`collapseAt + 12` hysteresis, or `floor + 24` when starting collapsed).
   - Between the `220 pt` minimum and the snap point, the shown height follows the pointer. On release there, the box grows upward to the minimum height and is shown whole; only a short conversation on macOS keeps the dragged height (`minFitHeight`).
   - Keep pre-collapse height in `restoreHeight` (bottom-anchored). Sync `composerOnly` with an ack guard (`pendingComposerOnly`) so in-flight frames don't flip state back.
   - Unfold ONLY on user send, explicit Expand action/shortcut, opening the sidebar, or a vertical edge drag that makes the box taller — never on incoming messages.
   - After an edge drag, save only the dimension that the user changed. A width that the open sidebar added is not the user's width, also when the drag collapses the panel.

## Bubble Stability, Scroll Anchoring & Under-Dock Blur

1. **Identity & preview retention (R16–R17)**:
   - Key pending optimistic user bubbles by `messageId`, matching the committed server item's `messageId`.
   - Retain local `blob:` preview URLs on the bubble component across the pending→committed transition and revoke them only when the panel closes.
   - Merge consecutive identical errors (`count += 1`) and consecutive automation runs under the FIRST item's ID; look past only the other kind so a recurring failing automation stays two clean rows while `Error A, Error B, Error A` stays three rows.
2. **Scroll pinning & reading-place persistence (R20–R21)**:
   - Pin stays `true` while `distanceFromBottom <= 28 px`; set `false` ONLY when `scrollTop < lastScrollTop` and not actively jumping to latest.
   - Save `{ bubbleId, offsetTop: node.offsetTop - scroller.scrollTop, scrollHeight, scrollTop }` in an external map keyed by conversation ID whenever the feed unmounts while unpinned. Never use `getBoundingClientRect()` (distorted up to 6% by open/unfold scale).
   - Measure `dockInset` via owner-window `ResizeObserver` inside `flushSync`, and block initial scroll restoration until `dockReady` is true.
   - Skip feed rows that are off screen, except the newest `16`: an arrival glides by the real height of its row, and a short conversation gets its window height from them. A row that was never drawn stands in with `80 px`. Before a scroll to a saved place or a message, give the target row and one viewport height of rows on each side their real heights. Do not read layout inside a skipped row (R34).
   - Upward infinite load: top sentinel `IntersectionObserver` with `140 px` top `rootMargin`, plus up to `8` consecutive auto-fill loads while `scrollHeight <= clientHeight` and more history exists. Re-anchor via `scrollToAnchor` in layout effect before paint.
3. **Under-dock & under-drag-bar SVG band blur (R22–R23)**:
   - Keep dock outside the scroller (bottom overlay) and add a bottom spacer equal to `dockInset` inside the scroller so the newest bubble rests above the dock while older bubbles scroll underneath.
   - Apply an SVG filter on `.floating-bot-feed` for the dock band (`top = dock.offsetTop - scroller.offsetTop`, using layout `offsetTop`, NOT scaled `getBoundingClientRect()`!) and (only when hovered AND `scrollTop - glide > 0`) for the top drag-bar band (`top = 0`, `bottom = startInset - scroller.offsetTop`):
     1. `feFlood` for band rect → `feComposite in` (`SourceGraphic` clipped to band BEFORE blur) → `feGaussianBlur stdDeviation="8"` → `feComposite out` (unblurred rest) → `feMerge`.
   - Clipping to the band BEFORE blurring prevents pixels above the dock from bleeding downward, yielding a 0-pixel visual difference when the filter switches off at scroll bottom.
   - Mirror the 4 vertical fade stops (`top 28 px / bleed 14 px`, `bottom 16 px / bleed 22 px`, scaled so `top + bottom <= viewportHeight / 2`) between CSS `mask-image` and macOS `CAGradientLayer`. Crop bubble native glass rects to `[fadeInStart - 24, fadeOutEnd + 24]`.
4. **Sending (R35)**:
   - On send, snapshot the draft with its attachments and options, append a pending bubble, clear the draft, and keep the focus in the text field. The send button is disabled only while the draft is empty or an attachment is still being prepared.
   - Keep one delivery queue per conversation. A failed message shows `Failed · Retry` on its bubble and stops the queue; messages sent after it keep their pending bubbles and go out after the retry succeeds. The retry uses the same message ID, so the server never stores the message twice.

## Hover, Focus, Click-Through & Cursor Rules

1. **Click-through envelope (R24)**:
   - `interactiveRect` covers the entire islands' box (not just individual bubbles), so empty air between and beside bubbles, above the dock, and along the box edge drags the panel, while ONLY the outer `24/32/40/32 pt` shadow margin passes clicks through (`ignoreMouseEvents = true, forward = true`). The `16 px` of that margin next to the box still take the mouse, because the resize handles lie there and an approaching pointer must not lose its first press.
   - On `show`, test cursor against the outer margin immediately so clicks pass through even before the first `pointermove`.
   - Run a `16 ms` main-process hover-watch while ignored; un-ignore immediately when cursor enters `interactiveRect` + `16 px` pad OR leaves window bounds (prevents 2-hop async IPC click-drop races).
   - Keep `ignoreMouseEvents = false` while any gesture, spring animation, or modal/menu popup is active.
   - These points describe the conversation window. The composer window follows R33.
2. **Unfocused first-press & hover refresh (R25)**:
   - `focused` and `msSinceFocus` belong to the panel, not to one window: a press that only moves the focus from the composer window to the conversation window is no focusing press, so it selects text on a message (R42).
   - Press target classification (`air | message | other`):
     - Interactive controls (`button, a, input, textarea, label, [contenteditable='true'], [role='menuitem'], [role='button'], [role='radio'], video`, resize handles) → `"other"` (never drag; keep first click).
     - Sidebar island → `"other"` as a whole, text included.
     - Dock bare surface (verified with `currentTarget.contains(target)` so portaled menus are excluded) and box air (including the hover drag bar) → `"air"` (always drags, shows `grab`/`grabbing`).
     - Message bubbles → `"message"`: drags iff `!focused || (!pressedSinceFocus && msSinceFocus < 200)` (because OS `focus` fires ~1 ms before `pointerdown`); once focused, drags select text.
   - Re-evaluate `data-pointer-inside` and `data-press-moves` inside every geometry sync using `elementFromPoint(lastPointer)` (the dock in the composer window first, then the conversation window) whenever `buttons === 0` and no gesture is active; clear cached pointer coords on window resize.
3. **Bubble hover affordances (R25)**:
   - Copy button sits outside the assistant bubble (`left: 100%`, `4 px` gap, `20 × 20 px`), fading in over `150 ms` on bubble hover or `focus-within`.
   - Timestamps sit outside the bubble (`left` of user bubble, `right` of assistant bubble offset past the copy button), `tabular-nums`, `150 ms` fade. When the strip beside the copy button is `52 px` or narrower, the timestamp moves above the button. Time-only for today, month/day + time for same year, full date + time for prior years.

## Adding a Right-Hand Desktop Sidebar

Follow rules `R26`–`R30` and `R34` when attaching a right-hand to-do, work, or inspector sidebar inside this panel:

| Dimension | Specification |
|---|---|
| Window topology (R26) | Part of the conversation window, never an OS window of its own. Place a horizontal flex row in the box: `[chatColumn (flex-1, at least 300 px)] + [gap 10 px] + [sidebarIsland (280–340 px)]`. One `interactiveRect`, one `-6 px / 26 px` hover outline, one hover backdrop. The dock in the composer window keeps the chat column's width. |
| Glass role (R27) | Give the sidebar island a fixed-chrome glass role (`rects`, allocated before `feedRects`), `cornerRadius: 20` matching the dock. Inside the sidebar, use flat/subtle hover tints — NEVER nested glass views. On Windows, use the CSS glass of the dock with the stronger sidebar tint. |
| Width & horizontal anchor (R28) | Content box narrower than `640 px`: widen to `max(721, width + 341) px` (`331 px` sidebar + `10 px` gap at the default width) and give the sidebar only the added width. `640 px` or wider: keep the panel width; sidebar = `clamp(280, 46% of width, 340) px`. A chat column narrower than `371 px` grows to `371 px`, because the sidebar stops at `340 px`. Keep `chatColumn` stationary and grow the right edge; if it would pass the work area, shift left by the overflow only (`x = max(area.x, area.x + area.width - nextWidth)`). Store the pre-open `x` per display so closing returns to the exact prior `x` and width. Dragging a side edge while the sidebar is open makes the dragged width the user's own, and closing keeps it. |
| Narrow overlay (R28) | If an edge drag leaves the content box narrower than `640 px`, the sidebar covers the box below the drag bar. Keep the chat column and the dock mounted but hidden, with their glass off and no dock rect for the mouse test (R33). `Escape` closes the overlay first, then the panel. |
| Resize handles & scrollbars (R28) | Chat feed scrollbar stays at the right edge of `chatColumn` (not the outer window edge). East resize handles (`e`, `ne`, `se`) track the outer edge of the combined box, keeping the `2 px` inner fallback strip if the sidebar's scrollbar occupies the right overscan. |
| Height fit & state transitions (R29) | While sidebar is open, force `holdsWholeBox = true` (`fitHeight = null`, `headroom = 0`) so negative top crop never clips sidebar tabs or to-dos. Raise a box shorter than `480 px` to `480 px`, upward when there is room as the height toggle does, and restore the height on close, unless the user dragged it. Opening and closing keep the floor of a dragged height (`minFitHeight`). On composer-only collapse or throw-to-stash, auto-suspend the sidebar (remembering `sidebarWantedOpen`) and restore it on unfold/unstash. |
| Top drag bar & focus (R30) | Span the `28 px` hover drag bar across the full combined box and start the sidebar island `34 px` below the box top (bar + `6 px`), so its tabs never sit under the bar. Classify the whole island as `"other"` for presses, so unfocused first clicks act immediately and text stays selectable. |
| Scroll & popups (R30) | Sidebar scroller is a block container, not a flex column, and sets `overscroll-behavior-y: contain` ONLY when `scrollHeight > clientHeight` (avoid trapping wheel events when short). Context menus, pickers, and tooltips opened from sidebar rows MUST render inside the conversation window's `surface.popups` (contained within `surface.box`) so `hasOpenPopup` disables click-through and popups never clip off-window. The composer window lies above them, so keep them clear of the dock: a part over the dock is hidden and its clicks go to the dock. |
| Toggle speed (R34) | Build the closed sidebar `1 s` after the panel opens, with the width it will open with, and keep it mounted: not drawn, not focusable, not clickable, but with its layout kept. While it is closed, stop its polling and its streamed-text updates. On a toggle, lay out once for the width the window is about to have, and show the sidebar in the frame that has the wider window. The sidebar has no open or close animation of its own. |
| Chat column during a toggle (R34) | When the panel widens, the column's width stays the same to the pixel, so no message wraps again. In a box of `640 px` or wider, it gives up the sidebar's width in the one layout of the toggle. Width breakpoints of the chat and the dock follow the chat column; those of the sidebar and its popups follow the window. Change nothing on an ancestor of the conversation that its content inherits or matches. |

## Don't Do: Battle-Tested Pitfalls

Each entry comes from a real production bug fixed in the reference implementation. P12, P25, and P46–P53 concern the button and are in [floating-button.md](floating-button.md#dont-do).

| # | Don't Do | What Breaks | Do Instead |
|---|---|---|---|
| P1 | Set `backgroundMaterial: "acrylic"` or `"mica"` on a Windows multi-island transparent window | DWM fills the entire rectangular window (shadow margins + air gaps) with an opaque/acrylic slab | Keep `transparent: true`, `#00000000`, CSS glass islands, and `72%` hover fill (R5) |
| P2 | Reveal the composer window on Windows with plain `show(); focus()` | Windows drops topmost Z-order across hide/show and foreground lock rejects focus from global shortcuts | On the composer window: `setAlwaysOnTop(true, "floating") → show() → moveTop() → focus() → AttachThreadInput + SetForegroundWindow` (R5) |
| P3 | Combine `CanJoinAllSpaces` and `MoveToActiveSpace` on macOS, or call `setVisibleOnAllWorkspaces(true)` | AppKit throws `NSInternalInconsistencyException` and crashes; or panel stalks every Space switch | Replace subclass `setCollectionBehavior:` with plain superclass setter, then set `IgnoresCycle \| FullScreenAuxiliary \| MoveToActiveSpace` (R4) |
| P4 | Call raw AppKit activation or mutate `styleMask` after window creation | Re-enters Chromium/Electron `NativeWidgetNSWindowBridge` assertions (`SIGTRAP`) | Use window toolkit `show()`/`focus()` and `type: "panel"` at creation time (R4) |
| P5 | Pass autoreleased `NSString`/`NSNumber` to `CGSSetConnectionProperty("SetsCursorInBackground")` | Freed after runloop turn → `SIGTRAP`/`SIGSEGV` crash on mouse move | Retain with `alloc/init` for process lifetime (R4) |
| P6 | Resize the macOS windows on every top-edge drag step, OR hide with `setOpacity(0)` on release | Chromium pins stale frame top-left (3 pt/step bounce); `setOpacity(0)` causes a 21–55 ms full-window blink | Absorb drag in top headroom; bridge real top-edge moves with `CALayer` snapshot + shifted glass in `CATransaction` (R8) |
| P7 | Leave permanent drag headroom on an idle window | Single-window screenshots capture huge empty transparent space above the panel | Allocate drag headroom only during vertical drags; fit short conversations via negative headroom (R8, R9) |
| P8 | Update inherited CSS custom properties on `<html>` per drag or scroll frame | Triggers full-DOM style recalc (`8+ ms` on 2k nodes, blowing 120 Hz budget) | Register fade/mask vars with `@property { inherits: false }` and debounce root layout vars `100 ms` (R23) |
| P9 | Count on the CSS `backdrop-filter` of the dock or drag bar to blur the bubbles behind it in a transparent window | Transparent background lets sharp text bleed straight through the blurred copy | Use an SVG `<filter>` on the feed itself, clipping to the band (`feComposite in`) BEFORE `feGaussianBlur` (R22) |
| P10 | Place hover `NSVisualEffectView` backdrop above glass views, or fade it inside a `disableActions` `CATransaction` | Behind-window blur covers glass islands, or animation is silently suppressed | Insert backdrop BELOW `feedContainer`, and run `NSAnimationContext` fade AFTER committing `CATransaction` (R3, R24) |
| P11 | Pass `Math.round(-0.3)` (`-0`) to native `setPosition` / `setBounds` | Native int32 bridge rejects IEEE `-0` | Normalize every rounded coordinate with `+ 0` (R14) |
| P13 | Include either panel window in app-wide theme `setBackgroundColor` sync | Theme switches paint an opaque rectangle behind transparent islands | Skip both windows in appearance background sync; update only `NSAppearance` (R4) |
| P14 | Put floating 12 px Markdown overrides inside a lower CSS `@layer` than chat rules | Unlayered chat styles win; headings/code/tables silently render oversized | Place floating type overrides unlayered or with explicit custom property (`--font-size-code`) (R19) |
| P15 | Anchor scroll reading place with `getBoundingClientRect()` | Open spring `scale(0.94..1)` distorts rects by up to 6%, drifting position on every reopen | Use layout offset `node.offsetTop - scroller.scrollTop` after `dockReady` (R20) |
| P16 | Translate arriving bubbles downward inside a scroller without `overflow-y: clip`, or skip glide velocity clamping | Lengthens `scrollHeight` (cancelling glide), and removing working dots mid-glide overshoots ~5 px | Wrap content in `overflow-y: clip` and clamp `|v| <= (2π / 0.22) * |x|` (R18) |
| P17 | Force scroll-to-bottom on send while scrolled up, OR use `behavior: "smooth"` for programmatic bubble jumps | Yanks reader out of history; smooth jump gets cancelled on frame 1 when scroll flags re-stick to bottom | Keep reader's scroll place on send; use instant `scrollTop` assignment for programmatic jumps (R20, R21) |
| P18 | Change pending user bubble key (`optimistic:<id>` → server item ID) on confirmation | Remounts DOM node, drops local preview thumbnails for ~0.3 s, breaks scroll anchor | Share `messageId` key across pending and committed states; keep local preview URLs until panel closes (R16) |
| P19 | Omit `currentTarget.contains(target)` in dock drag handler, omit `video` / `[role='radio']` from `PRESS_CONTROL_SELECTOR`, or classify the sidebar island as a message | Dock pointer capture swallows portaled menu clicks; unfocused first clicks drag instead of clicking | Guard DOM containment, enumerate every interactive role in the exclusion selector, and exclude the sidebar island as a whole (R25, R30) |
| P20 | Update hover outline / grab cursor only inside `pointermove` | Scrolling, new bubbles, or height changes under a resting pointer leave stale cursor or backdrop | Re-evaluate via `elementFromPoint(lastPointer)` in geometry sync when no button is pressed (R24) |
| P21 | Leave native glass rects uncut past feed fade, OR cut them inside the visible fade | Tall bubbles extend off-window under menu bar; inside-fade cuts show sharp rounded corners | Crop bubble glass rects `24 px` (`> 16 px` radius) past the mask's outer transparent stops (R23) |
| P22 | Give hover drag bar a native glass rect role | Draws opaque native glass while bar is faded to `opacity: 0` and misclassifies it as a message | Keep drag bar out of native glass rects; style as CSS island over the hover backdrop (R24) |
| P23 | Use continuous 60/120 fps easing on an always-visible working indicator | Constantly repaints native glass layers and pegs GPU | Use stepped `1.2 s steps(3)` animation (`2.5` repaints/s) (R19) |
| P24 | Auto-unfold composer-only on incoming messages, OR forget `minFitHeight` after manual height drag | Jars the user while working elsewhere; short conversations snap back down on drag release | Unfold only on user action; hold `minFitHeight` until hide/close/throw/toggle (R9, R11) |
| P26 | Observe portal window elements with main-window `ResizeObserver` | Portal resizes stall when main window is hidden/unpainted | Always use `element.ownerDocument.defaultView.ResizeObserver` (R22) |
| P27 | Draw the conversation and the composer in one OS window | One window has one place in the window order: either the messages cover the app the user works in, or the text field disappears with them | Split into a conversation window and a composer window (R31, R32) |
| P28 | Let the page decide which of the two windows takes the mouse | A busy page answers late, and a press right after a move lands in the wrong window or in the app behind | Decide in the main process on every mouse event of either window (R33) |
| P29 | Pass clicks through in the empty space between bubbles | The hover backdrop shows a solid box, but its empty space no longer drags the panel | Pass clicks through only in the outer shadow margin (R24) |
| P30 | Cancel a press or drag when the composer window reports a blur | The press itself takes focus from the composer window, and the late blur ends the drag that just started | Keep the press until release or the end of the pointer capture (R33) |
| P31 | Test clicks and drags only with synthetic events sent to a chosen page | The event skips the OS decision about which window is under the pointer, so P28–P30 pass the test | Ask the OS which window a click at that point reaches, send the event to that window, and repeat it while the page is busy (R33) |
| P32 | Give the hover outline a radius that does not follow the dock corner, draw its second line as a separate outline, or keep native glass behind opaque accessibility borders | Corners show doubled or kinked curves | Use dock radius + inset, one rounded path, and no native glass under Reduce Transparency or Increase Contrast (R6, R24) |
| P33 | Run the panel's shared animations on the conversation window's frame callback | The engine stops frames while another app covers that window, and the open, close, and fade animations freeze | Use the composer window's frame callback (R31) |
| P34 | Unmount the closed sidebar, change its layout twice per toggle, let the chat column change by `1 px`, or toggle `inert`, `visibility`, `pointer-events`, or an inherited custom property above the conversation | Each toggle styles, lays out, or wraps the whole conversation again; a long one stops for more than `0.5 s` | Keep the closed sidebar laid out, lay out once for the final width, keep the chat width, and change only the element that differs (R34) |
| P35 | Scroll to a saved place or a message across skipped rows | Rows take their real height after the scroll and push the target away | Give the rows around the target their real heights first (R20, R21, R34) |
| P36 | Make the sidebar's scroller a flex column whose rows set a minimum height | Rows shrink below their content, and the second line of one row covers the next row | Use a block scroll container (R30) |
| P37 | Disable the composer while a message is being sent, or put a failed message's text back into the draft | The user cannot write the next message, or it mixes with the failed one | Queue pending bubbles and retry on the bubble (R35) |
| P38 | Tie the window order to the same condition as the dimming | A pointer that only passes over the panel puts the messages over the app the user works in | Hover ends the dimming; only a press, focus, or a popup changes the order (R32) |
| P39 | Count every focus event of a window as a new focus of the panel | With the text field focused, a drag on a message moves the panel instead of selecting text | A focus back within `200 ms` is a move between the two windows (R42) |
| P40 | Leave the keyboard in the conversation window after a move, a resize, or a closed preview, or only focus the text field inside its window | The user types and nothing appears | Make the composer window the key window again (R42) |
| P41 | Send the conversation window behind other apps and change nothing about its input | macOS swallows the first press on it, and a web engine drops its pointer moves, so hover and direct drags fail | Accept the first press, and pass the moves on from the composer window where the conversation is really the window under the pointer (R32, R33) |
| P42 | Pick the window for menus and dialogs by keyboard focus alone, or draw them under the dock | A right-click menu or a confirmation opens in the main window behind the panel, or the dock covers it | Focus on right press, use the pressed window for menus and the composer window for dialogs (R43) |
| P43 | Create a native container view with width `0` and let it stretch with the window | AppKit keeps the space beside such a view, so the window cannot get narrower than it was at that moment: the two windows differ in size, and the app quits when it shrinks or opens with a narrow saved size | Create the view with the window's current width, and test that both windows reach the minimum width (R3, R7) |
| P44 | Let the focused composer window keep handling moves where it ignores the mouse | macOS still sends it the moves, its web engine sets its own arrow each time, and the cursor flickers between arrow and resize cursor on every edge | While that window has the keyboard and ignores the mouse, cover its web view with an empty native view. Do not cover it without the keyboard: its moves then tell that the pointer reached the panel (R4, R33) |
| P45 | Use one resize request for the sidebar and the height toggle, or save the widened size on collapse | Opening the sidebar drops the height that the user dragged; closing it leaves the wide width behind | Mark the sidebar's request as keeping the dragged height, and save only what the user dragged (R9, R28, R29) |

## Verification Checklist

Run every applicable check in Step [S5]. After any check that opens a real window, pass or fail, follow [Clean up after live checks](../SKILL.md#clean-up-after-live-checks).

1. **Geometry & Resize (R1, R7–R12)**: Test `n, s, e, w, nw, ne, sw, se` drags on empty, 1-exchange, and tall conversations — zero full-window blink on release, dragged height preserved (`minFitHeight`, also after the sidebar opened and closed), both windows shrink to the minimum size and open with it after a restart, no-op handle click changes nothing, height toggle expands upward (downward near top bar) and collapses to exact prior `y`, composer-only snaps at `24 px` with `12 px` hysteresis and unfolds ONLY on send / expand / opening the sidebar / a drag that makes the box taller.
2. **Drag (R13)**: Drag past all 4 outer edges (`>= 64 pt` stays visible) and across a seam between displays. For the throw and the button, use the list in [floating-button.md](floating-button.md#verification).
3. **macOS & Windows Platform Parity (R2–R6)**:
   - macOS: verify `NSGlassEffectView` / `NSVisualEffectView` per island (dock glass only in the composer window), `NSVisualEffectView` Popover hover backdrop below islands, single-Space retention + `MoveToActiveSpace` without crash, theme switch preserves window transparency, unfocused hover shows `grab`/`I-beam`/`pointingHand`/resize cursors, and the resize cursor stays steady on all edges and corners while the text field has the focus.
   - Windows: verify fully transparent margins (no acrylic/mica slab), global shortcut brings panel topmost and focused over another app, swapped-button drag/throw works, shortcut conflict shows warning toast.
   - Accessibility: test `prefers-reduced-transparency`, `prefers-contrast: more`, and `prefers-reduced-motion` in both light and dark themes; no native glass or second border shows with the first two.
4. **Bubbles, Glide & Scroll Stability (R16–R23)**: Send with image attachments (no DOM remount or filename flash), send five messages while the first delivery is delayed and fail one (order kept, each stored once, retry on the bubble, current draft untouched; R35), trigger repeated errors/automations (in-place `×N` merge preserving `A, B, A`), verify arrival glide doesn't overshoot when working dots disappear, scroll up and send (position stays put, "Latest" pill shows when feed height `>= 48 px`), close and reopen mid-history and jump to an old message in a long conversation (exact bubble layout offset restored across skipped rows), scroll under dock and drag bar (0-pixel jump at bottom, `stdDeviation=8` blur under dock).
5. **Hover & Focus (R24–R25)**: Click outer margin immediately after open (reaches app below), hover box (outline + backdrop + drag bar fade in `200 ms`), scroll under stationary pointer (cursor updates), unfocused first-drag on message moves the panel while unfocused first-click on button/link/video/radio activates control, dock menus open above dock and take clicks.
6. **Right-Hand Sidebar (R26–R30, if present)**: Open sidebar near screen middle (expands rightward, chat stationary) and near right screen edge (shifts left by the overflow, closes back to prior `x`), drag the panel narrower than `640 px` (overlay; `Escape` closes it first), verify single hover outline/backdrop, full-box height hold (`fitHeight = null`, at least `480 px`), auto-suspend on composer-only/stash, unfocused first-click on to-do checkboxes/tabs, and portaled menus staying inside window bounds.
7. **Conversation & Composer Windows (R31–R33)**:
   - Put another app's window over part of the panel and focus that app: only the composer stays on top, the uncovered messages show at `0.35`, and a new message changes neither the order nor the focus. Move the pointer onto an uncovered part: the opacity returns at once and the order stays. Press there: the conversation comes to the front, and the same press already drags or clicks. Focus the other app with the pointer still over the panel: the conversation goes back at once. Draft, selection, and scroll position stay the same.
   - Drag from every empty area (between and beside bubbles, above the dock, box edge, drag bar): both windows move together and their bounds never differ, also after resize, collapse, throw, and stash. A stashed button stays on top.
   - With the text field focused, drag over message text: it is selected and the panel stays. Move the panel by an empty area, then type: the text field gets the keys (R42).
   - Right-click a message, a sidebar row, and a link, with the focus in the composer, in the conversation, and in another app: the menu opens at the pointer in the panel, clear of the dock, and takes the arrow keys and `Escape` (R43).
   - Press through the real OS window order: ask the OS which window a click at the point reaches (macOS: `NSWindow.windowNumber(at:belowWindowWithWindowNumber:)`), then deliver the press to that window. Repeat it with the page blocked for `120 ms` at a time and the press `16–80 ms` after the pointer moved from the dock to the box. Events sent directly to one page do not prove this check.
8. **Toggle Speed (R34, if a sidebar is present)**: In a production build with a long conversation (about `400` bubbles), record frame times from the press until the window and the sidebar have their final size on a `120 Hz` display: `100 fps` or more on average, also while a reply streams in. In automated tests, count restyled elements, layout passes, and the chat column's width instead of time.
