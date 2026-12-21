# Stack-Agnostic Guide: Translucent Floating Desktop Window (macOS + Windows)

Technology-independent principles, exact measured values, physics formulas, platform parity matrix, right-hand sidebar architecture, bug-derived "Don't Do" catalog, and verification checklist for reproducing the Air-Float translucent desktop chat window in any desktop stack (SwiftUI/AppKit, Tauri, Wails, WinUI/WPF, Qt, or Electron).

## Contents

- [Measured Design Tokens & Geometry](#measured-design-tokens--geometry)
- [Translucency & Platform Parity (macOS vs Windows)](#translucency--platform-parity-macos-vs-windows)
- [Motion, Spring Physics & Throw-to-Stash Math](#motion-spring-physics--throw-to-stash-math)
- [Resizing, Auto-Fit & Composer-Only Collapse/Unfold](#resizing-auto-fit--composer-only-collapseunfold)
- [Bubble Stability, Scroll Anchoring & Under-Dock Blur](#bubble-stability-scroll-anchoring--under-dock-blur)
- [Hover, Focus, Click-Through & Cursor Rules](#hover-focus-click-through--cursor-rules)
- [Adding a Right-Hand Desktop Sidebar](#adding-a-right-hand-desktop-sidebar)
- [Don't Do: Battle-Tested Pitfalls](#dont-do-battle-tested-pitfalls)
- [Verification Checklist](#verification-checklist)

## Measured Design Tokens & Geometry

Every value below comes from real measurements and production iteration; keep the ratios when adapting to native toolkits.

### Window & box dimensions (R1, R7, R12, R15)

| Parameter | Value | Why |
|---|---|---|
| Default content box | `380 × 336 pt` | Fits 3–4 compact bubbles + two-row composer dock without crowding desktop work |
| Minimum content box | `300 × 220 pt` | Smallest width where dock controls (`close`, `attach`, `machine`, `model`, `send`) stay unbroken |
| Expanded height target | `max(572, userHeight + 236) pt` | Always gives meaningful vertical growth even after user manually resized taller |
| Transparent outer margins | `top 24, right 32, bottom 40, left 32 pt` | Native glass shadows spread ~32 pt and hang lower than the island (`40 pt` bottom avoids clipping) |
| Default bottom screen margin | `12 pt` above work-area bottom | Clears macOS Dock / Windows taskbar cleanly while anchoring islands low-center |
| Island vertical/column gap | `6 pt` | Consistent rhythm between bubbles, dock, hover outline, and attached sidebar |
| Hover box outline | `inset -6 pt`, `radius 30 pt` | Wraps islands by one gap; dual stroke `1 px white 55%` + outer `1 px black 22%` reads on any background |
| Hover top drag bar | `height 28 pt`, `radius 999 pt`, centered pill `32 × 4 pt` | Always gives a safe grab surface when focused messages fill the feed; dock caps at `boxHeight - 28 pt` |
| Resize handles | `10 px` thick (`8 px` out, `2 px` in); corners `18 × 18 px` | Spans the `6 px` hover outline so the visible border is the resize edge; split east handle adds inner `2 px` strip beside scrollbar |
| Stash button | `40 × 40 pt`, `radius 20 pt`, `6 pt` from landed edge | Compact hit target that stays inside the full unresized window's edge |
| Off-screen drag grab strip | `>= 64 pt` visible inside some work area | Allows parking panels partially off-screen without ever losing them |

### Typography, radii & surfaces (R3, R5, R6, R19)

| Element | Size / Radius | Surface (macOS Native Glass) | Surface (Windows / CSS Fallback) |
|---|---|---|---|
| System UI font | `-apple-system, BlinkMacSystemFont, "Segoe UI", system-ui, sans-serif` | Native | Native |
| Mono font | `ui-monospace, "SF Mono", Menlo, Consolas, monospace` | Native | Native |
| Bubble body text | `12 px` (`leading-snug`), headings `13 px`, code `11 px`, tables `12 px` | Flat borderless semantic bubble, `box-shadow: none` | Flat borderless semantic bubble + drop shadow (`0 8px 22px -8px rgba(0,0,0,.24)` light, `0 10px 26px -8px rgba(0,0,0,.56)` dark) |
| Metadata / timestamps / pills | `11 px` labels, `10 px` timestamps & counters (`tabular-nums`) | Hover pill `popover 88%`, `1 px` subtle border, `6 px` radius | Same |
| User bubble | Max width `min(82%, 100% - 64 px)`, `16 px` radius, pad `6 × 10 px` | Theme primary fill + primary foreground | Same |
| Assistant bubble | Max width `min(78%, 100% - 84 px)`, `16 px` radius, pad `6 × 10 px` | Theme grouped-card fill (leaves `84 px` for external copy button + timestamp) | Same |
| Error / pending cards | `12 px` radius, pad `6 × 10 px` | Semantic danger/warning surface or native glass + `40%` warning rim | CSS glass island + `36%` warning border |
| Composer / dock island | `20 px` native glass radius (`24 px` outer CSS `rounded-3xl`), pad `8 × 10 px` | Native glass behind + subtle `26%` light / `24%` dark tint + `155deg` inner glow, no CSS blur or shadow | `backdrop-filter: blur(19.2px light / 25.6px dark) saturate(1.60 light / 1.51 dark) brightness(1.03)`, `74%` light / `68%` dark tint, specular inset rims (`72%` top / `10%` bottom light; `26%` / `6%` dark) |
| Hover backdrop | Matches box outline (`-6 px`, `30 px` radius) | `NSVisualEffectView` Popover (`material 6`), `alpha 0.8`, `200 ms` fade, placed BELOW all glass views | Solid tint `72%` `--background`, NO `backdrop-filter` |
| Working indicator | `3` dots (`6 px`, `4 px` gap), `50%` idle opacity, `radius 999 px` | Highlight dot steps `3` positions in `1.2 s` (`2.5` repaints/s) | Same |

## Translucency & Platform Parity (macOS vs Windows)

| Concern | macOS (AppKit / SwiftUI / WebView shell) | Windows (WinUI / WPF / WebView2 / Electron) |
|---|---|---|
| Window type | Non-activating floating panel (`NSPanel`, `hidesOnDeactivate = false`, `opaque = false`, `hasShadow = false`, `backgroundColor = .clear`, `level = .floating`) | Frameless layered transparent topmost window (`transparent = true`, `#00000000`, `skipTaskbar = true`, `alwaysOnTop`) — **NEVER** enable DWM `acrylic` or `mica` on a multi-island window (fills the whole rectangle including shadow margins and air gaps) |
| Per-island glass | macOS 26+: `NSGlassEffectView` (`style = regular`, per-island `cornerRadius`). Older macOS: `NSVisualEffectView` (`material = hudWindow`, `blendingMode = behindWindow`, `state = active`, `layer.masksToBounds = true`). Cap pool at `40` (chrome first, newest bubbles first). | No per-island OS blur API on a transparent layered window; render CSS/shader translucent islands with specular rims and drop shadows. |
| Virtual desktops / Spaces | Stay on shown Space (`IgnoresCycle \| FullScreenAuxiliary \| MoveToActiveSpace`); NEVER mix `CanJoinAllSpaces` with `MoveToActiveSpace` (AppKit exception). Check `isOnActiveSpace` on global shortcut. | Stay on active desktop; re-assert `alwaysOnTop` on every show because Windows drops topmost Z-order across hide/show cycles. |
| Foreground focus from global shortcut | Non-activating panel accepts key focus cleanly via window `show()` + `focus()` without raising the main app window. | Windows foreground lock blocks plain `focus()` from another app; reveal via `setAlwaysOnTop → show → moveTop → focus → AttachThreadInput(curTid, fgTid, true) + SetForegroundWindow(hwnd) + detach`. |
| Unfocused hover cursor | macOS WindowServer ignores cursor changes from inactive apps unless `SetsCursorInBackground` is enabled on the CGS connection; re-apply cursor on mouse move and release to `arrowCursor` on leave/margin/focus/hide. | Windows delivers standard hit-test cursors to transparent non-ignored areas natively. |
| Global drag / mouse-up detection | `NSEvent.pressedMouseButtons & 1` | `GetSystemMetrics(SM_SWAPBUTTON = 23)` → `GetAsyncKeyState(VK_LBUTTON or VK_RBUTTON) & 0x8000` |
| Top-edge resize bridge | `CALayer` PNG snapshot (`zPosition = 1000`) over hidden web/content layer while shifting bounds + glass views atomically inside `CATransaction` (`disableActions = true`). | Standard bounds update (or native WinUI layout resize without Chromium macOS top-left stale-frame pinning); keep composer-only height fitting active. |
| Global shortcut conflicts | Register accelerator; warn if taken. | Very common on Windows (IME / OEM overlays); verify registration return value and show a non-blocking toast linking to keybinding settings. |
| Accessibility | Follow `NSWorkspace.accessibilityDisplayShouldReduceMotion`, `prefers-reduced-transparency`, and `prefers-contrast: more`. | Follow system animation settings (`prefersReducedMotion`), `prefers-reduced-transparency`, and Windows High Contrast (`prefers-contrast: more`). |

## Motion, Spring Physics & Throw-to-Stash Math

All interactive springs use a 4-substep RK4 damped harmonic oscillator parameterized by Apple's `dampingRatio` ($\zeta$) and `response` ($T$, seconds), with $\omega = 2\pi / \max(0.08, T)$, $k = \omega^2$, $c = 2\zeta\omega$, and frame $\Delta t$ clamped to $\le 0.05\text{ s}$:

| Motion | $\zeta$ | Response $T$ | Visual Mapping | Settle Threshold |
|---|---|---|---|---|
| Panel open / close (R1) | `1.0` | `0.22 s` | `translateY = (1 - x) * 18 px`, `scale = 0.94 + 0.06 * x`, `opacity = clamp(x, 0, 1)` | `|x - target| < 0.0008` and `|v| < 0.002` |
| Composer-only unfold (R11) | `1.0` | `0.22 s` | Same curve on feed container (`transform-origin: bottom`), started after top headroom clears (`100 ms` fallback) | Same |
| Stash morph (R15) | `1.0` | `0.30 s` | Panel `scale = 1 - 0.9 * p`, `opacity = max(0, 1 - p / 0.7)`; button `in = max(0, (p - 0.35) / 0.65)`, `scale = 0.6 + 0.4 * in`, `opacity = in` | Same |
| Arrival glide (R18) | `1.0` | `0.22 s` | Whole feed content `translateY(x)` from `rise` to `0`; clamp `|x| <= viewportHeight` and carried `|v| <= (2π / 0.22) * |x|` | `|x| < 0.25 px` and `|v| < 10 px/s` |
| Hover outline / backdrop / drag bar (R24) | CSS `ease-out` / `NSAnimationContext` | `200 ms` | Opacity `0 ↔ 1` (`0 ↔ 0.8` for native Popover backdrop) | Instant under Reduce Motion |
| Hover copy & timestamp (R25) | CSS `ease` | `150 ms` | Opacity `0 ↔ 1` (copy check feedback lasts `1400 ms`) | Instant under Reduce Motion |

### Throw-to-stash flight equations (R14)

1. **Release velocity**: Sample OS cursor at `8 ms` (`120 Hz`) ONLY while primary button is held; retain `250 ms` ring buffer. Walk back past jitter steps `< 2 pt`. Reject if resting `> 40 ms` (or `> 150 ms` when outer screen edge stopped the cursor). Compute velocity over last `50 ms` window (`span >= 24 ms`). Throw fires iff $\sqrt{v_x^2 + v_y^2} \ge 1400\text{ pt/s}$.
2. **Landing target**: Ray-march along unit velocity (`2 pt` step) against the union of all display placement areas to find the outer wall(s); if a single-wall hit still has orthogonal speed $\ge 1400\text{ pt/s}$, slide along that wall into the corner.
3. **Overshoot + return axis** (for each axis hitting a wall):
   - Coast at $v_0$ until reaching wall `to` ($t_{\text{coast}}$).
   - Quarter-sine overshoot past the wall with $\omega_{\text{out}} = \max(2\pi / 0.55, |v_0| / \sqrt{\text{maxPeak}^2 - u_0^2})$ where $\text{maxPeak} = 1.5 \times \text{panelExtent}$, reaching peak $u_{\text{peak}}$ at $t_{\text{peak}}$.
   - Critically damped return from $t_{\text{peak}}$ with $\omega_{\text{ret}} = 2\pi / 0.35$: $x(\tau) = \text{to} + u_{\text{peak}}(1 + \omega_{\text{ret}}\tau)e^{-\omega_{\text{ret}}\tau}$ (strictly monotonic back onto screen).
   - Unwalled orthogonal axis drifts smoothly with exponential decay $\lambda = 5\text{ s}^{-1}$.
   - Land when $|x - \text{to}| \le 1\text{ pt}$ and $|v| \le 12\text{ pt/s}$; normalize coordinates with `Math.round(v) + 0`.

## Resizing, Auto-Fit & Composer-Only Collapse/Unfold

1. **Logical box vs OS window (headroom model, R8–R9)**:
   - Maintain a logical `box` (user-sized islands + outer margins) and a signed `headroom`:
     - `headroom > 0`: temporary empty space above `box` during a macOS top-edge drag (window top = `box.y - headroom`, height = `box.height + headroom`).
     - `headroom < 0`: top-cropped window for a short conversation or composer-only state; content layout keeps full `box` height, `box` shifts up by `headroom` (`--floating-bot-cut = max(0, -headroom)`), and visible UI (`box-outline`, `drag-bar`, resize handles) starts at `insetTop + cut`.
   - When `headroom` changes from negative back to `0`, shift `box.y` into work-area bounds ONLY as needed (so a composer-only bar parked under the menu bar unfolds downward instead of off-screen, while intentional off-screen overhangs stay put).
2. **Zero-flash top-edge bridge (R8)**:
   - Compute overlapping screen rect between `current` and `next` window bounds (`captureRect` in top-down DIPs, `layerFrame` in bottom-up AppKit DIPs, `deltaCssY = current.y - next.y`).
   - Capture `captureRect` asynchronously (pre-warm capture pipeline with `1×1` capture on first show).
   - Inside one `CATransaction` (`disableActions = true`): display `CGImage` on `snapshotLayer` (`zPosition = 1000`), hide web compositor view (`alpha = 0`), call `setBounds`, and shift all cached native glass rects + feed mask + backdrop by `deltaCssY`.
   - Ignore stale renderer glass frames until a frame's `interactiveRect` bottom aligns with `viewHeight - insetBottom` within `1 px` and its top matches `max(0, headroom) + insetTop`.
   - Swap `snapshotLayer` off and restore web compositor `alpha = 1` after `34 ms` (`17 ms` during active drag; `300 ms` hard timeout).
3. **Auto-fit state machine (R9)**:
   - Hold full box (`fitHeight = null`) when: active (working/preparing/pending send/non-empty draft), open modal/menu/popover, image/file preview open, popped-out, stashed, or right-hand sidebar open.
   - Freeze fit state during active edge drags (`resizing = true`) and ignore transient `0 px` box height measurements.
   - After manual vertical resize (non-collapsed), save `minFitHeight = draggedHeight - insetHeight` so short conversations never shrink back on release; clear `minFitHeight` on hide, close, throw, or height toggle.
4. **Composer-only collapse & unfold (R10–R11)**:
   - `composerOnlyHeight = dragBar (28) + gap (6) + composerHeight + (errorHeight ? errorHeight + 6 : 0)`.
   - `floor = min(ceil(composerOnlyHeight) + insetHeight, area.height)`.
   - Collapse when dragged height `<= collapseAt` (`floor + 24`, or `startHeight - 16` when already short); expand when `>= expandAt` (`collapseAt + 12` hysteresis, or `floor + 24` when starting collapsed).
   - Keep pre-collapse height in `restoreHeight` (bottom-anchored). Sync `composerOnly` with an ack guard (`pendingComposerOnly`) so in-flight frames don't flip state back.
   - Unfold ONLY on user send, explicit Expand action/shortcut, or upward vertical drag — never on incoming messages.

## Bubble Stability, Scroll Anchoring & Under-Dock Blur

1. **Identity & preview retention (R16–R17)**:
   - Key pending optimistic user bubbles by `messageId`, matching the committed server item's `messageId`.
   - Retain local `blob:` preview URLs on the bubble component across the pending→committed transition and revoke them only when the panel closes or send fails.
   - Merge consecutive identical errors (`count += 1`) and consecutive automation runs under the FIRST item's ID; look past only the other kind so a recurring failing automation stays two clean rows while `Error A, Error B, Error A` stays three rows.
2. **Scroll pinning & reading-place persistence (R20–R21)**:
   - Pin stays `true` while `distanceFromBottom <= 28 px`; set `false` ONLY when `scrollTop < lastScrollTop` and not actively jumping to latest.
   - Save `{ bubbleId, offsetTop: node.offsetTop - scroller.scrollTop, scrollHeight, scrollTop }` in an external map keyed by conversation ID whenever the feed unmounts while unpinned. Never use `getBoundingClientRect()` (distorted up to 6% by open/unfold scale).
   - Measure `dockInset` via owner-window `ResizeObserver` inside `flushSync`, and block initial scroll restoration until `dockReady` is true.
   - Upward infinite load: top sentinel `IntersectionObserver` with `140 px` top `rootMargin`, plus up to `8` consecutive auto-fill loads while `scrollHeight <= clientHeight` and more history exists. Re-anchor via `scrollToAnchor` in layout effect before paint.
3. **Under-dock & under-drag-bar SVG band blur (R22–R23)**:
   - Keep dock outside the scroller (bottom overlay) and add a bottom spacer equal to `dockInset` inside the scroller so the newest bubble rests above the dock while older bubbles scroll underneath.
   - Apply an SVG filter on `.floating-bot-feed` for the dock band (`top = dock.offsetTop - scroller.offsetTop`, using layout `offsetTop`, NOT scaled `getBoundingClientRect()`!) and (only when hovered AND `scrollTop - glide > 0`) for the top drag-bar band (`top = 0`, `bottom = startInset - scroller.offsetTop`):
     1. `feFlood` for band rect → `feComposite in` (`SourceGraphic` clipped to band BEFORE blur) → `feGaussianBlur stdDeviation="8"` → `feComposite out` (unblurred rest) → `feMerge`.
   - Clipping to the band BEFORE blurring prevents pixels above the dock from bleeding downward, yielding a 0-pixel visual difference when the filter switches off at scroll bottom.
   - Mirror the 4 vertical fade stops (`top 28 px / bleed 14 px`, `bottom 16 px / bleed 22 px`, scaled so `top + bottom <= viewportHeight / 2`) between CSS `mask-image` and macOS `CAGradientLayer`. Crop bubble native glass rects to `[fadeInStart - 24, fadeOutEnd + 24]`.

## Hover, Focus, Click-Through & Cursor Rules

1. **Click-through envelope (R24)**:
   - `interactiveRect` covers the entire islands' box (not just individual bubbles), so empty air between bubbles is clickable/draggable while the outer `24/32/40/32 pt` shadow margin passes clicks through (`ignoreMouseEvents = true, forward = true`).
   - On `show`, test cursor against the outer margin immediately so clicks pass through even before the first `pointermove`.
   - Run a `16 ms` main-process hover-watch while ignored; un-ignore immediately when cursor enters `interactiveRect` + `16 px` pad OR leaves window bounds (prevents 2-hop async IPC click-drop races).
   - Keep `ignoreMouseEvents = false` while any gesture, spring animation, or modal/menu popup is active.
2. **Unfocused first-press & hover refresh (R25)**:
   - Press target classification (`air | message | other`):
     - Interactive controls (`button, a, input, textarea, label, [contenteditable='true'], [role='menuitem'], [role='button'], [role='radio'], video`, resize handles) → `"other"` (never drag; keep first click).
     - Dock bare surface (verified with `currentTarget.contains(target)` so portaled menus are excluded) and box air (including the hover drag bar) → `"air"` (always drags, shows `grab`/`grabbing`).
     - Message bubbles → `"message"`: drags iff `!focused || (!pressedSinceFocus && msSinceFocus < 200)` (because OS `focus` fires ~1 ms before `pointerdown`); once focused, drags select text.
   - Re-evaluate `data-pointer-inside` and `data-press-moves` inside every geometry sync using `elementFromPoint(lastPointer)` whenever `buttons === 0` and no gesture is active; clear cached pointer coords on window resize.
3. **Bubble hover affordances (R25)**:
   - Copy button sits outside the assistant bubble (`left: 100%`, `4 px` gap, `20 × 20 px`), fading in over `150 ms` on bubble hover or `focus-within`.
   - Timestamps sit outside the bubble (`left` of user bubble, `right` of assistant bubble offset past the copy button), `tabular-nums`, `150 ms` fade, time-only for today, month/day + time for same year, full date + time for prior years.

## Adding a Right-Hand Desktop Sidebar

Follow rules `R26`–`R30` when attaching a right-hand to-do, work, or inspector sidebar inside this floating window:

| Dimension | Specification |
|---|---|
| Window topology (R26) | Single OS window. Place a horizontal flex row inside `panelRef`: `[chatColumn (flex-1, min-w 300 px)] + [gap 6 px] + [sidebarIsland (240–320 px)]`. One `interactiveRect`, one `-6 px / 30 px` hover outline, one hover backdrop. |
| Glass role (R27) | Give the sidebar island a fixed-chrome glass role (`rects`, allocated before `feedRects`), `cornerRadius: 16` (or `20` matching dock). Inside the sidebar, use flat/subtle hover tints — NEVER nested glass views. On Windows, style with `.floating-bot-glass-island` CSS glass. |
| Width & horizontal anchor (R28) | Opening adds `sidebarWidth + 6 px` to window width, keeping `chatColumn` stationary on screen (growing right edge). If `box.x + nextWidth > area.x + area.width`, grow leftward instead and store `preSidebarX` per display so closing returns cleanly to the exact prior `x` and chat width. |
| Resize handles & scrollbars (R28) | Chat feed scrollbar stays at the right edge of `chatColumn` (not the outer window edge). East resize handles (`e`, `ne`, `se`) track the outer edge of the combined box, keeping the `2 px` inner fallback strip if the sidebar's scrollbar occupies the right overscan. |
| Height fit & state transitions (R29) | While sidebar is open, force `holdsWholeBox = true` (`fitHeight = null`, `headroom = 0`) so negative top crop never clips sidebar tabs or to-dos. On composer-only collapse or throw-to-stash, auto-suspend the sidebar (remembering `sidebarWantedOpen`) and restore it on unfold/unstash. |
| Top drag bar & focus (R30) | Either span the `28 px` hover drag bar across the full combined box (giving the sidebar a `28 px` top padding/inset so its tabs never sit under the bar) OR keep the drag bar over `chatColumn` with a dedicated `28 px` drag header in the sidebar. Add `[role='tab']`, `[role='checkbox']`, clickable rows, and disclosure buttons to `PRESS_CONTROL_SELECTOR` so unfocused first clicks act immediately. |
| Scroll & popups (R30) | Sidebar scroller sets `overscroll-behavior-y: contain` ONLY when `scrollHeight > clientHeight` (avoid trapping wheel events when short). Context menus, pickers, and tooltips opened from sidebar rows MUST render inside `surface.popups` (contained within `surface.box`) so `hasOpenPopup` disables click-through and popups never clip off-window. |

## Don't Do: Battle-Tested Pitfalls

Each entry comes from a real production bug fixed in the reference implementation:

| # | Don't Do | What Breaks | Do Instead |
|---|---|---|---|
| P1 | Set `backgroundMaterial: "acrylic"` or `"mica"` on a Windows multi-island transparent window | DWM fills the entire rectangular window (shadow margins + air gaps) with an opaque/acrylic slab | Keep `transparent: true`, `#00000000`, CSS glass islands, and `72%` hover fill (R5) |
| P2 | Reveal a Windows floating panel with plain `show(); focus()` | Windows drops topmost Z-order across hide/show and foreground lock rejects focus from global shortcuts | `setAlwaysOnTop(true, "floating") → show() → moveTop() → focus() → AttachThreadInput + SetForegroundWindow` (R5) |
| P3 | Combine `CanJoinAllSpaces` and `MoveToActiveSpace` on macOS, or call `setVisibleOnAllWorkspaces(true)` | AppKit throws `NSInternalInconsistencyException` and crashes; or panel stalks every Space switch | Replace subclass `setCollectionBehavior:` with plain superclass setter, then set `IgnoresCycle \| FullScreenAuxiliary \| MoveToActiveSpace` (R4) |
| P4 | Call raw AppKit activation or mutate `styleMask` after window creation | Re-enters Chromium/Electron `NativeWidgetNSWindowBridge` assertions (`SIGTRAP`) | Use window toolkit `show()`/`focus()` and `type: "panel"` at creation time (R4) |
| P5 | Pass autoreleased `NSString`/`NSNumber` to `CGSSetConnectionProperty("SetsCursorInBackground")` | Freed after runloop turn → `SIGTRAP`/`SIGSEGV` crash on mouse move | Retain with `alloc/init` for process lifetime (R4) |
| P6 | Resize macOS OS window on every top-edge drag step, OR hide with `setOpacity(0)` on release | Chromium pins stale frame top-left (3 pt/step bounce); `setOpacity(0)` causes a 21–55 ms full-window blink | Absorb drag in top headroom; bridge real top-edge moves with `CALayer` snapshot + shifted glass in `CATransaction` (R8) |
| P7 | Leave permanent drag headroom on an idle window | Single-window screenshots capture huge empty transparent space above the panel | Allocate drag headroom only during vertical drags; fit short conversations via negative headroom (R8, R9) |
| P8 | Update inherited CSS custom properties on `<html>` per drag or scroll frame | Triggers full-DOM style recalc (`8+ ms` on 2k nodes, blowing 120 Hz budget) | Register fade/mask vars with `@property { inherits: false }` and debounce root layout vars `100 ms` (R23) |
| P9 | Use CSS `backdrop-filter` on dock or drag bar to blur bubbles in a transparent window | Transparent background lets sharp text bleed straight through the blurred copy | Use an SVG `<filter>` on the feed itself, clipping to the band (`feComposite in`) BEFORE `feGaussianBlur` (R22) |
| P10 | Place hover `NSVisualEffectView` backdrop above glass views, or fade it inside a `disableActions` `CATransaction` | Behind-window blur covers glass islands, or animation is silently suppressed | Insert backdrop BELOW `feedContainer`, and run `NSAnimationContext` fade AFTER committing `CATransaction` (R3, R24) |
| P11 | Pass `Math.round(-0.3)` (`-0`) to native `setPosition` / `setBounds` | Native int32 bridge rejects IEEE `-0` | Normalize every rounded coordinate with `+ 0` (R14) |
| P12 | Resize OS window down to `40 × 40` when stashing | Triggers stale-frame flash and violates minimum window size | Keep full window size, morph UI into corner button, shrink `interactiveRect` to button (R15) |
| P13 | Include floating panel in app-wide theme `setBackgroundColor` sync | Theme switches paint an opaque rectangle behind transparent islands | Skip floating panel in appearance background sync; update only `NSAppearance` (R4) |
| P14 | Put floating 12 px Markdown overrides inside a lower CSS `@layer` than chat rules | Unlayered chat styles win; headings/code/tables silently render oversized | Place floating type overrides unlayered or with explicit custom property (`--font-size-code`) (R19) |
| P15 | Anchor scroll reading place with `getBoundingClientRect()` | Open spring `scale(0.94..1)` distorts rects by up to 6%, drifting position on every reopen | Use layout offset `node.offsetTop - scroller.scrollTop` after `dockReady` (R20) |
| P16 | Translate arriving bubbles downward inside a scroller without `overflow-y: clip`, or skip glide velocity clamping | Lengthens `scrollHeight` (cancelling glide), and removing working dots mid-glide overshoots ~5 px | Wrap content in `overflow-y: clip` and clamp `|v| <= (2π / 0.22) * |x|` (R18) |
| P17 | Force scroll-to-bottom on send while scrolled up, OR use `behavior: "smooth"` for programmatic bubble jumps | Yanks reader out of history; smooth jump gets cancelled on frame 1 when scroll flags re-stick to bottom | Keep reader's scroll place on send; use instant `scrollTop` assignment for programmatic jumps (R20, R21) |
| P18 | Change pending user bubble key (`optimistic:<id>` → server item ID) on confirmation | Remounts DOM node, drops local preview thumbnails for ~0.3 s, breaks scroll anchor | Share `messageId` key across pending and committed states; keep local preview URLs until panel closes (R16) |
| P19 | Omit `currentTarget.contains(target)` in dock drag handler, or omit `video` / `[role='radio']` / sidebar controls from `PRESS_CONTROL_SELECTOR` | Dock pointer capture swallows portaled menu clicks; unfocused first clicks drag instead of clicking | Guard DOM containment and enumerate every interactive role in the exclusion selector (R25, R30) |
| P20 | Update hover outline / grab cursor only inside `pointermove` | Scrolling, new bubbles, or height changes under a resting pointer leave stale cursor or backdrop | Re-evaluate via `elementFromPoint(lastPointer)` in geometry sync when no button is pressed (R24) |
| P21 | Leave native glass rects uncut past feed fade, OR cut them inside the visible fade | Tall bubbles extend off-window under menu bar; inside-fade cuts show sharp rounded corners | Crop bubble glass rects `24 px` (`> 16 px` radius) past the mask's outer transparent stops (R23) |
| P22 | Give hover drag bar a native glass rect role | Draws opaque native glass while bar is faded to `opacity: 0` and misclassifies it as a message | Keep drag bar out of native glass rects; style as CSS island over the hover backdrop (R24) |
| P23 | Use continuous 60/120 fps easing on an always-visible working indicator | Constantly repaints native glass layers and pegs GPU | Use stepped `1.2 s steps(3)` animation (`2.5` repaints/s) (R19) |
| P24 | Auto-unfold composer-only on incoming messages, OR forget `minFitHeight` after manual height drag | Jars the user while working elsewhere; short conversations snap back down on drag release | Unfold only on user action; hold `minFitHeight` until hide/close/throw/toggle (R9, R11) |
| P25 | Measure throw velocity over `>= 80 ms` or include non-held cursor samples | Normal `200 ms` placements trigger accidental throws | Sample only while primary button is held; average last `50 ms` (`>= 24 ms` span, `< 40 ms` rest) (R14) |
| P26 | Observe portal window elements with main-window `ResizeObserver` | Portal resizes stall when main window is hidden/unpainted | Always use `element.ownerDocument.defaultView.ResizeObserver` (R22) |

## Verification Checklist

Run every applicable check in Step [S5]:

1. **Geometry & Resize (R1, R7–R12)**: Test `n, s, e, w, nw, ne, sw, se` drags on empty, 1-exchange, and tall conversations — zero full-window blink on release, dragged height preserved (`minFitHeight`), no-op handle click changes nothing, height toggle expands upward (downward near top bar) and collapses to exact prior `y`, composer-only snaps at `24 px` with `12 px` hysteresis and unfolds ONLY on send / expand / upward drag.
2. **Drag & Throw-to-Stash (R13–R15)**: Drag past all 4 outer edges (`>= 64 pt` stays visible), cross multi-monitor seam, flick at `>= 1400 pt/s` to edges and corners (overshoots and springs back monotonically without `-0` errors), click and drag out of the `40×40` stash button, verify slow placement (`< 1400 pt/s` or `> 40 ms` rest) never throws.
3. **macOS & Windows Platform Parity (R2–R6)**:
   - macOS: verify `NSGlassEffectView` / `NSVisualEffectView` per island, `NSVisualEffectView` Popover hover backdrop below islands, single-Space retention + `MoveToActiveSpace` without crash, theme switch preserves window transparency, unfocused hover shows `grab`/`I-beam`/`pointingHand`/resize cursors.
   - Windows: verify fully transparent margins (no acrylic/mica slab), global shortcut brings panel topmost and focused over another app, swapped-button drag/throw works, shortcut conflict shows warning toast.
   - Accessibility: test `prefers-reduced-transparency`, `prefers-contrast: more`, and `prefers-reduced-motion` in both light and dark themes.
4. **Bubbles, Glide & Scroll Stability (R16–R23)**: Send with image attachments (no DOM remount or filename flash), trigger repeated errors/automations (in-place `×N` merge preserving `A, B, A`), verify arrival glide doesn't overshoot when working dots disappear, scroll up and send (position stays put, "Latest" pill shows when feed height `>= 48 px`), close and reopen mid-history (exact bubble layout offset restored), scroll under dock and drag bar (0-pixel jump at bottom, `stdDeviation=8` blur under dock).
5. **Hover & Focus (R24–R25)**: Click outer margin immediately after open (reaches app below), hover box (outline + backdrop + drag bar fade in `200 ms`), scroll under stationary pointer (cursor updates), unfocused first-drag on message moves window while unfocused first-click on button/link/video/radio activates control, dock menus open above dock and take clicks.
6. **Right-Hand Sidebar (R26–R30, if present)**: Open sidebar near screen middle (expands rightward, chat stationary) and near right screen edge (expands leftward, closes back to prior `x`), verify single hover outline/backdrop, full-box height hold (`fitHeight = null`), auto-suspend on composer-only/stash, unfocused first-click on to-do checkboxes/tabs, and portaled menus staying inside window bounds.
