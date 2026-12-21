# Electron + React + CSS Reference Guide

Implementation guide for our desktop stack (Electron + React + TypeScript + Tailwind/CSS + Zustand + Koffi / `ffi-rs`), extracted directly from a production Air-Float floating bot window. File paths below name the reference fork layout as concrete examples; adapt paths to the target repository.

## Contents

- [Architecture & Reference File Map](#architecture--reference-file-map)
- [Wire Contract & Constants](#wire-contract--constants)
- [Electron Window Creation, Lifecycle & IPC](#electron-window-creation-lifecycle--ipc)
- [macOS Native Glass, Space Swizzle, Background Cursor & Snapshot Bridge](#macos-native-glass-space-swizzle-background-cursor--snapshot-bridge)
- [Windows Transparency, Foreground Reveal & Mouse Polling](#windows-transparency-foreground-reveal--mouse-polling)
- [React Portal, Style Mirroring & RK4 Spring Loop](#react-portal-style-mirroring--rk4-spring-loop)
- [Feed Scroll Anchoring, Arrival Glide & SVG Band Blur](#feed-scroll-anchoring-arrival-glide--svg-band-blur)
- [CSS Islands, Hover Outline, Drag Bar & Scrollbar](#css-islands-hover-outline-drag-bar--scrollbar)
- [Right-Hand Sidebar Integration Recipe](#right-hand-sidebar-integration-recipe)
- [Don't Do: Electron + React + OS Pitfalls](#dont-do-electron--react--os-pitfalls)
- [Verification](#verification)

## Architecture & Reference File Map

| Layer | Reference file (example path) | Responsibility |
|---|---|---|
| Shared contract | `packages/contracts/src/ipc.ts` | Insets, default/min sizes, `FloatingBotGlassFrame`, `FloatingBotGesture`, `FloatingBotStash`, `BotShortcutTarget` |
| Desktop placement + native FFI | `apps/desktop/src/window/FloatingBotGlass.ts` | Pure geometry/physics, `createFloatingBotPlacementController`, macOS Koffi AppKit (`NSGlassEffectView`, `CALayer` snapshot bridge, `SetsCursorInBackground`, `ElectronNSPanel` swizzle), Windows `GetAsyncKeyState` + reveal helper |
| Desktop window host | `apps/desktop/src/window/DesktopWindow.ts` | `setWindowOpenHandler`, `did-create-window`, 120 Hz gesture fiber, 16 ms hover-watch fiber, global shortcut, display recovery, zoom lock, appearance sync skip |
| Windows foreground FFI | `apps/desktop/src/electron/WindowsForeground.ts` | `AttachThreadInput` + `SetForegroundWindow` via `user32.dll` / `kernel32.dll` |
| Background throttling guard | `apps/desktop/src/window/backgroundThrottling.ts` | Reference-counted `setBackgroundThrottling(false)` on parent window while floating panel is visible |
| Preload & IPC | `apps/desktop/src/ipc/{channels,methods/window}.ts`, `apps/desktop/src/preload.ts` | Typed `desktopBridge` methods and push channels (`headroom`, `stash`, `composer-only`, `bot-shortcut`) |
| Portal & store | `apps/web/src/floatingBotStore.ts` | Pre-warmed `window.open("about:blank", name, "popup")`, stylesheet/theme mirroring, `box`/`root`/`popups` containers, persisted size & `composerOnly` |
| Springs & glass framing | `apps/web/src/lib/floatingBotSpring.ts` | RK4 `stepSpring`, open/stash visuals, `buildFloatingBotGlassFrame`, `nextFloatingBotFit`, `floatingBotPressMovesPanel`, fade mask stops |
| Portal-safe utilities | `apps/web/src/lib/{observeResize,ownerWindow}.ts` | `flushSync` owner-window `ResizeObserver`, `OwnerWindowContext`, cross-window `isElementOfAnyWindow` |
| Host & sub-components | `apps/web/src/components/FloatingBotHost.tsx`, `components/floatingBot/{FloatingBotFeed,FloatingBotComposer,FloatingBotDock,FloatingBotPendingRequests,FloatingBotAutomationRow,floatingBotTimeline,botMessageTimestamp,useBotBubbleThemeStyle}.tsx` | rAF spring loop, resize handles, hover outline, drag bar, stash button, scroll anchoring, SVG band blur, bubble identity & merging |
| Bubble palette & CSS | `packages/client-runtime/src/botBubbleColors.ts`, `apps/web/src/index.css` | Semantic bubble CSS vars, `@property` non-inheriting fade stops, `.floating-bot-glass-island`, `.floating-bot-feed`, `.floating-bot-box-outline`, `.floating-bot-drag-bar` |

## Wire Contract & Constants

Keep all geometry constants in one shared contracts module so main process and renderer never drift (R1, R3, R9, R10):

```ts
export const FLOATING_BOT_CONTENT_INSETS = { top: 24, right: 32, bottom: 40, left: 32 } as const;
export const FLOATING_BOT_DEFAULT_CONTENT_SIZE = { width: 380, height: 336 } as const;
export const FLOATING_BOT_MIN_CONTENT_SIZE = { width: 300, height: 220 } as const;

export interface FloatingBotGlassFrame {
  readonly rects: ReadonlyArray<FloatingBotGlassRect>;       // fixed chrome: dock, pending, stash, sidebar
  readonly feedRects: ReadonlyArray<FloatingBotGlassRect>;   // bubbles (reversed: newest first)
  readonly feedMask: FloatingBotFeedMask | null;             // 4 vertical fade stops in window DIPs
  readonly interactiveRect: FloatingBotInteractiveRect | null; // islands' box (or stash button)
  readonly backdrop: (FloatingBotInteractiveRect & { readonly cornerRadius: number }) | null;
  readonly fitHeight: number | null;                         // bottom crop target, null = full box
  readonly composerOnlyHeight: number | null;                // dragBar + gap + composer (+ error)
  readonly composerOnly: boolean;
  readonly isDark: boolean;
}
```

IPC surface (`preload.ts` / `channels.ts`):
- Invoke (async): `allowFloatingBot(name)`, `showFloatingBot(): Promise<"liquid"|"vibrancy"|"none">`, `hideFloatingBot()`, `resizeFloatingBot(size)`, `getFloatingBotContentSize()`, `setFloatingBotShortcut(accelerator): Promise<boolean>`.
- Send (one-way hot path): `setFloatingBotFrame(frame)`, `setFloatingBotIgnoreMouseEvents(ignore)`, `setFloatingBotGesture(gesture | null)`.
- Push (main → renderer): `onFloatingBotHeadroom(cb)`, `onFloatingBotStash(cb)`, `onFloatingBotComposerOnly(cb)`, `onBotShortcut(cb)`.

## Electron Window Creation, Lifecycle & IPC

### 1. Pre-warmed `BrowserWindow` options (R1, R5)

Admit only the exact pre-authorized `frameName` inside `window.webContents.setWindowOpenHandler`:

```ts
overrideBrowserWindowOptions: {
  ...bounds,
  show: false,
  frame: false,
  transparent: true,
  hasShadow: false,
  resizable: false,             // toggled true only during edge-resize / setBounds
  enableLargerThanScreen: true, // lets transparent shadow margin overhang menu bar & edges
  minimizable: false,
  maximizable: false,
  fullscreenable: false,
  skipTaskbar: true,
  alwaysOnTop: true,
  backgroundColor: "#00000000",
  ...(platform === "darwin" ? { type: "panel" as const } : {}),
  // NEVER set backgroundMaterial: "acrylic" / "mica" on win32
}
```

### 2. `did-create-window` hardening (R1, R2, R4)

- Lock zoom permanently: `popout.webContents.setZoomLevel(0)`, `setVisualZoomLevelLimits(1, 1)`, and re-lock on `zoom-changed` (and exclude from host `zoomWindow`).
- Call `popout.setAlwaysOnTop(true, "floating")`.
- Prevent accidental navigation inside the portal (`will-navigate` → `preventDefault()` + safe external open).
- On `popout.on("blur")`, stop any active gesture ONLY if `glass?.isPrimaryMouseButtonDown() !== true` (never dismiss the panel on blur).
- Hold parent window background throttling off while visible (`holdBackgroundThrottlingOff(main.webContents, "floating-bot", true)`) so rAF, timers, and `ResizeObserver` keep running while the main window is hidden behind other apps.
- Skip `floatingBotWindow` in `syncAppearance` (`window === floatingBotWindow ? Effect.void : syncWindowAppearance(...)`) so theme switches never paint an opaque background color.

### 3. Gesture loop, hover watch & shortcut routing (R4, R7, R13–R15, R24)

- **120 Hz gesture fiber (`Schedule.spaced("8 millis")`)**: Polls `Electron.screen.getCursorScreenPoint()`. Checks `glass?.isPrimaryMouseButtonDown() === false` to catch releases outside the window. Appends held-button samples (`250 ms` ring buffer) for `move` gestures; calls `computeFloatingBotDraggedPosition` (allowing overhang up to `FLOATING_BOT_MIN_VISIBLE_EDGE = 64`) or `computeFloatingBotEdgeResizedBounds` (snapping `composerOnly` at `24 px` margin / `12 px` hysteresis / `16 px` min pull).
- **16 ms hover-watch fiber (`Schedule.spaced("16 millis")`)**: Active ONLY while `floatingBotIgnoreMouse === true`. Checks `isPointInsideFloatingBotFrame(cursor, bounds, lastFrame, 16)` or outside bounds and immediately calls `panel.setIgnoreMouseEvents(false)` directly from main process (zero 2-hop IPC click drop).
- **Global shortcut target**:
  - Focused window is main/popout (`focused !== null && focused !== floatingBotWindow`) → `"pane"`.
  - Focused window is floating panel, `glass?.isOnActiveSpace() === false` → `"floating-elsewhere"` (page unstashes and calls `showFloatingBot()` to pull it to current Space).
  - Otherwise → `"floating"` (page unstashes/focuses if unfocused or stashed, else toggles).
- **Display recovery**: Listen to `screen.on("display-removed")` and `screen.on("display-metrics-changed")` (`bounds` / `workArea`) and recover via `recoverFloatingBotBoundsForDisplays` only if visible islands drop below `64 pt` inside every display or exceed display bounds.

## macOS Native Glass, Space Swizzle, Background Cursor & Snapshot Bridge

All macOS Obj-C calls live in `FloatingBotGlass.ts` via non-variadic `koffi` bindings (`void* objc_msgSend(...)` per signature for arm64 ABI safety):

### 1. Space collection behavior swizzle (R4)

`ElectronNSPanel` overrides `setCollectionBehavior:` to OR in `CanJoinAllSpaces`, which throws `NSInternalInconsistencyException` when combined with `MoveToActiveSpace`:

```ts
// Restore NSPanel's plain setCollectionBehavior: IMP on ElectronNSPanel; verify KVO subclass delegates to it.
const plainSetter = methodGetImplementation(classGetInstanceMethod(classGetSuperclass(panelClass), setter));
methodSetImplementation(classGetInstanceMethod(panelClass, setter), plainSetter);
const behavior = plainSetterActive
  ? (64n | 256n | 2n) // IgnoresCycle | FullScreenAuxiliary | MoveToActiveSpace
  : (64n | 256n);     // Fallback avoids crash
```

### 2. Native view hierarchy & glass pooling (R3, R23)

Sublayer/subview order inside `contentView` (bottom → top):
1. `backdropView`: `NSVisualEffectView` (`material = 6` Popover, `blendingMode = 0` behindWindow, `state = 1` active, `NS_VIEW_TOP_PINNED = 8n`, `alpha = 0`, `NS_WINDOW_BELOW` `feedContainer`). Fade via `NSAnimationContext` (`duration = 0.2`, `alpha = 0.8`) AFTER committing the frame's `CATransaction`.
2. `feedContainer`: `NSView` (`wantsLayer = true`, `NS_VIEW_WIDTH_SIZABLE_TOP_PINNED = 2n | 8n`, `NS_WINDOW_BELOW` `null`) with retained `CAGradientLayer` mask (`[clear, clear, black, black, clear, clear]`, locations from `floatingBotFeedMaskLocations`). Holds `feedPool` glass views.
3. `chromePool` views: `NSGlassEffectView` (`style = 0` regular, macOS 26+) or `NSVisualEffectView` (`material = 13` HUD), added `NS_WINDOW_ABOVE` `feedContainer` (`NS_VIEW_TOP_PINNED = 8n`).
4. `ViewsCompositorSuperview` (Chromium web layer, discovered by `objectGetClassName`).
5. `snapshotLayer`: `CALayer` (`zPosition = 1000`, `hidden = true`) added to `contentView.layer`.

Coordinate conversion: `toAppKitViewRect(rect, viewHeight, isFlipped)` flips `y = viewHeight - rect.y - rect.height` when `!isFlipped`. Validate all incoming frame numbers (`Math.abs(v) <= 1_000_000`) before passing to AppKit.

### 3. Background cursor over unfocused panel (R4)

```ts
// Process-lifetime alloc/init objects (NEVER autoreleased — autoreleased keys crash with SIGTRAP/SIGSEGV).
const key = msgSendPtrCStr(alloc("NSString"), sel("initWithUTF8String:"), "SetsCursorInBackground");
const on = msgSendPtrBool(alloc("NSNumber"), sel("initWithBool:"), true);
const off = msgSendPtrBool(alloc("NSNumber"), sel("initWithBool:"), false);
// On webContents `cursor-changed` + `before-mouse-event`, when !window.isFocused() && pointerInside && !ignoresMouseEvents:
setCursorInBackground(true);
msgSendVoid(nsCursorFor(type), sel("set")); // maps hand, text, grab, grabbing, and macOS 15+ frameResizeCursorFromPosition:inDirections:
// Release to arrowCursor + setCursorInBackground(false) on focus, leave, margin ignore, hide, or close.
```

### 4. Zero-flash top-edge `CALayer` snapshot bridge (R8)

In `createFloatingBotPlacementController`:
- On first show, call `warmUp` (`capturePage({ x: 0, y: 0, width: 1, height: 1 })`) to prime Chromium's capture pipeline.
- When `platform === "darwin" && panel.isVisible() && current.y !== next.y && sizeChanged`:
  1. Compute `computeFloatingBotResizeSnapshot(current, next)` (`captureRect`, `layerFrame`, `deltaCssY`).
  2. `capturePagePng(captureRect)` → `NSData` → `NSImage` → `CGImage`.
  3. Inside `CATransaction` (`setDisableActions: true`): set `snapshotLayer.contentsScale = backingScaleFactor`, `contents = cgImg`, `hidden = false`, `compositorView.alphaValue = 0`, call `setBounds(next, false)`, update `snapshotLayer.frame`, and immediately `applyFrameGeometry(shiftFloatingBotGlassFrame(lastFrame, deltaCssY, nextHeadroom), viewSize)`.
  4. In `onFrame`: drop stale frames where `!floatingBotFrameFitsWindow(frame, viewHeight, transitionHeadrooms)`. Once a fitted frame arrives, schedule `endTopResizeBridge()` after `34 ms` (`17 ms` during active drag; `300 ms` safety timeout).

## Windows Transparency, Foreground Reveal & Mouse Polling

1. **Reveal sequence (`revealFloatingBotPanel`, R5)**:
```ts
panel.setAlwaysOnTop(true, "floating");
panel.show();
panel.moveTop();
panel.focus();
if (platform === "win32") {
  void loadWindowsForegroundApi().then((api) => {
    if (!panel.isDestroyed() && panel.isVisible()) {
      activateWindowsForegroundWithApi(panel.getNativeWindowHandle(), api);
    }
  });
}
```
`activateWindowsForegroundWithApi` reads `HWND` (`readBigUInt64LE` on x64 / `readUInt32LE` on x86), attaches `GetCurrentThreadId()` to `GetWindowThreadProcessId(GetForegroundWindow())` via `AttachThreadInput(..., true)`, calls `SetForegroundWindow(targetHwnd)`, and detaches in `finally`.

2. **Primary mouse button polling (`createWindowsFloatingBotGlass`, R5, R14)**:
```ts
const primaryButton = runtime.getSystemMetrics(23 /* SM_SWAPBUTTON */) !== 0 ? 0x02 : 0x01;
return (runtime.getAsyncKeyState(primaryButton) & 0x8000) !== 0;
```

3. **Shortcut conflict feedback (R5)**:
- Check `globalShortcut.isRegistered(trimmed)` before unregistering/re-registering the same accelerator.
- Return `boolean` from `setFloatingBotShortcut`; when `false`, show a `12 s` warning toast naming the shortcut with an action button navigating to keybinding settings.

## React Portal, Style Mirroring & RK4 Spring Loop

1. **Portal setup (`floatingBotStore.ts`, R1, R22)**:
   - Call `allowFloatingBot(name)` → `window.open("about:blank", name, "popup")`.
   - Bind `child.document.createElement*` to main `document` so custom elements / React DOM nodes match prototypes; mirror `<style>` and `<link rel="stylesheet">` via `MutationObserver`, copy `<html>` attributes (`data-floating-bot-window="true"`, stripping `.wco`), and sync runtime theme `CSSStyleSheet` via `child.adoptedStyleSheets`.
   - Create `box` (`className="fixed inset-0 overflow-hidden [contain:layout]"`) containing `root` and `popups` (`PortalContainerContext`). Because `box` has `contain: layout`, fixed dialogs/menus/tooltips stay inside the box below drag headroom.
   - Apply headroom synchronously in the push listener:
     ```ts
     surface.box.style.top = `${headroom}px`;
     surface.box.style.setProperty("--floating-bot-cut", `${Math.max(0, -headroom)}px`);
     ```
2. **Owner-window discipline (`observeResize.ts`, `ownerWindow.ts`, R22)**:
   - Wrap portal tree in `<OwnerWindowContext value={surface.window}>` and `<PortalContainerContext value={surface.popups}>`.
   - Always create `ResizeObserver` on `element.ownerDocument.defaultView.ResizeObserver` and flush callbacks inside `flushSync`.
   - Use `isElementOfAnyWindow(node)` (`"nodeType" in node && node.nodeType === Node.ELEMENT_NODE`) instead of `instanceof Element` across window realms.
3. **Unified rAF spring loop (`FloatingBotHost.tsx`, R1, R11, R15)**:
   - Step `openSpring` (`1.0 / 0.22`), `stashSpring` (`1.0 / 0.30`), and `unfoldSpring` (`1.0 / 0.22`, paused while `waitingForUnfoldHeadroomRef` awaits `headroom >= 0` with `100 ms` fallback) in one `ownerWindow.requestAnimationFrame` loop; stop loop completely on settle (zero idle rAF).
   - Measure `[data-floating-glass-rect]` (`role: "bubble" | "pending" | "composer"` + `data-floating-glass-radius`) in `syncGlassFrameNow`. Measure `interactiveRect` from unscaled `offsetLeft`/`offsetTop`/`offsetWidth`/`offsetHeight` relative to `stack.parentElement` so `floatingBotFrameFitsWindow` matches even during open spring scale.
   - Build frame with `buildFloatingBotGlassFrame` (fixed `rects` first, reversed `feedRects` cropped to `[fadeInStart - 24, fadeOutEnd + 24]`, cap `40`).

## Feed Scroll Anchoring, Arrival Glide & SVG Band Blur

1. **Keying & layout key (`FloatingBotFeed.tsx`, `floatingBotTimeline.ts`, R16–R17)**:
   - Key user bubble by `item.messageId` for both optimistic and committed items.
   - Keep `localPreviews` state inside `FloatingBotUserBubble` while `bubble.pending`, falling back to server asset URLs only if no local preview exists; revoke `blob:` URLs on panel unmount or send failure.
   - `feedLayoutKey = "${firstBubbleId}|${lastBubbleId}|${bubbles.length}|${mergedCount}|${loading}|${showWorking}"`.
   - Give sibling Feed and Composer distinct React keys (`feed:${threadKey}`, never bare `threadKey`).
2. **Scroll & arrival glide (`FloatingBotFeed.tsx`, R18, R20–R21)**:
   - `readingPlaces = new Map<string, ScrollAnchorSnapshot>()` outside component; anchor by `node.offsetTop - scroller.scrollTop`.
   - `followTail(arrival)`: measure `rise = content.offsetHeight - dockInset - anchor.offsetTop - previous.reach`. Ignore `|rise| < 2`. Clamp `glide.x` to `[-clientHeight, clientHeight]` and `glide.v` to `[-GLIDE_RATE * |glide.x|, GLIDE_RATE * |glide.x|]` (`GLIDE_RATE = 2π / 0.22`). Drive `content.style.translate` in rAF and call `onGeometryFrame()` every tick.
   - Streaming resize callback calls `followTail(false)` (no glide) + `scroller.scrollTop = scroller.scrollHeight` (if pinned) + `onGeometryFrame()`.
3. **SVG band blur (`FeedBandBlurFilter`, R22)**:
```tsx
function FeedBandBlurFilter({ id, top, bottom }: { id: string; top: number; bottom?: number }) {
  const height = bottom === undefined ? undefined : bottom - top;
  return (
    <filter id={id} x="0" y="0" width="100%" height="100%" colorInterpolationFilters="sRGB">
      <feFlood y={top} height={height} result="band" />
      <feComposite in="SourceGraphic" in2="band" operator="in" result="behind" />
      <feGaussianBlur in="behind" stdDeviation={8} y={top} height={height} result="blurred" />
      <feComposite in="SourceGraphic" in2="band" operator="out" result="clear" />
      <feMerge>
        <feMergeNode in="clear" />
        <feMergeNode in="blurred" />
      </feMerge>
    </filter>
  );
}
```
Compute `dockBandTop = dock.offsetTop - scroller.offsetTop` and `startBandBottom = startInset - scroller.offsetTop`. Enable dock filter when `hasDock && distanceFromBottom + glide > 1`; enable start filter only on `[data-pointer-inside] ~ [data-floating-bot-feed-viewport] > .floating-bot-feed` when `startInset > 0 && scroller.scrollTop - glide > 0`.

## CSS Islands, Hover Outline, Drag Bar & Scrollbar

Key rules from `apps/web/src/index.css` (R3, R5, R6, R19, R22–R25):

```css
/* 1. Non-inheriting scroll fade variables prevent full-DOM recalc on scroll (R23) */
@property --floating-bot-fade-in-start { syntax: "<length>"; inherits: false; initial-value: 0px; }
@property --floating-bot-fade-in-end   { syntax: "<length>"; inherits: false; initial-value: 0px; }
@property --floating-bot-fade-out-start { syntax: "<length>"; inherits: false; initial-value: 0px; }
@property --floating-bot-fade-out-end   { syntax: "<length>"; inherits: false; initial-value: 0px; }
@property --floating-bot-feed-mask      { syntax: "*"; inherits: false; }

/* 2. Transparent portal root + unlayered 12px Markdown scale (R1, R19) */
html[data-floating-bot-window="true"],
html[data-floating-bot-window="true"] body { background: transparent !important; overflow: hidden; }
.chat-markdown.floating-bot-md { --font-size-code: 0.6875rem; }
.chat-markdown.floating-bot-md table { font-size: 0.75rem; }
.chat-markdown.floating-bot-md :is(h1, h2, h3, h4, h5, h6) { font-size: 0.8125rem; }

/* 3. Stepped working dots: 2.5 repaints/s over native glass (R19) */
@keyframes floating-bot-working { to { translate: 1.875rem 0; } } /* 3 * (6px dot + 4px gap) */
/* class: motion-safe:animate-[floating-bot-working_1.2s_steps(3)_infinite] */

/* 4. Hover-only 6px scrollbar inside right overscan, starting below 30px corner (R22) */
.floating-bot-feed:not([data-pane]) {
  --floating-bot-feed-overscan: 6px;
  margin: -6px -6px -6px -16px;
  padding: 6px max(0px, calc(6px - var(--floating-bot-feed-scrollbar, 0px))) 6px 16px;
}
.floating-bot-feed:not([data-pane])::-webkit-scrollbar-track {
  margin-top: 30px;
  margin-bottom: calc(var(--floating-bot-feed-overscan) + var(--floating-bot-feed-dock-inset));
}
.floating-bot-feed:not([data-pane], :hover)::-webkit-scrollbar-thumb { background: transparent; }

/* 5. Dual-tone hover outline + Windows 72% fallback fill (R5, R24) */
.floating-bot-box-outline {
  position: absolute; inset: -6px; border-radius: 30px; z-index: -1;
  border: 1px solid rgb(255 255 255 / 55%); outline: 1px solid rgb(0 0 0 / 22%);
  opacity: 0; transition: opacity 200ms ease-out;
}
[data-pointer-inside] > .floating-bot-box-outline { opacity: 1; }
[data-floating-bot-surface]:not([data-native-glass="liquid"], [data-native-glass="vibrancy"])
  .floating-bot-box-outline { background: color-mix(in srgb, var(--background) 72%, transparent); }

/* 6. Drag bar: sibling of boxRef, NO data-floating-glass-rect (R24) */
.floating-bot-drag-bar { opacity: 0; pointer-events: none; transition: opacity 200ms ease-out; }
[data-pointer-inside] ~ .floating-bot-drag-bar,
.floating-bot-drag-bar:has(:focus-visible) { opacity: 1; pointer-events: auto; }
```

Keep `.floating-bot-feed-glide-clip` (`margin-block: -6px; padding-block: 6px; overflow-y: clip;`) directly inside `.floating-bot-feed` around `contentRef` (R18). Under `[data-native-glass="liquid" | "vibrancy"]`, drop CSS `backdrop-filter`, border, and `box-shadow` on native-backed islands (keeping only the subtle `26%`/`24%` tint and `155deg` inner glow), while excluding `.floating-bot-drag-bar` (which has no native glass view) and dialogue bubbles (which paint flat semantic colors with `box-shadow: none` under native glass).

## Right-Hand Sidebar Integration Recipe

When adding a right-hand desktop sidebar (e.g., `BotWorkSidebar` to-dos / agents / questions) inside `FloatingBotHost.tsx` (R26–R30):

1. **Store & width contract**: Add `sidebarOpen: boolean` (persisted in `localStorage`) and `sidebarWidth = 280` (range `240–320 px`) to `useFloatingBotStore`, plus a `sidebarGap = 6`. Store `preSidebarXByDisplay` in `DesktopWindow.ts` alongside `floatingBotCollapsedYByDisplay`.
2. **Window width transition**: Add a helper parallel to `computeFloatingBotResizedBounds` that grows width by `+(sidebarWidth + 6)` rightward when `box.x + nextWidth <= area.x + area.width`, else leftward (`x = max(area.x, box.x + box.width - nextWidth)`), saving `preSidebarX` and restoring it on close.
3. **Layout inside `panelRef`**: Change `panelRef` to `flex min-h-0 flex-1 flex-row gap-1.5`:
   - Left column (`flex min-h-0 min-w-[300px] flex-1 flex-col gap-1.5`): existing `FloatingBotFeed` + `dock`.
   - Right column (mounted when `sidebarOpen && !isComposerOnly && stash === null`): `<aside data-floating-glass-rect="pending" data-floating-glass-radius="16" className="floating-bot-glass-island pointer-events-auto flex min-h-0 w-[280px] shrink-0 flex-col overflow-hidden rounded-2xl pt-7">` (the `pt-7` = `28 px` clears the hover drag bar if spanning full width).
4. **Update `holdsWholeBox` & selectors**:
   - Include `sidebarOpen` in `holdsWholeBox` in `FloatingBotHost.tsx` so `fitHeight` returns `null`.
   - Extend `DOCK_CONTROL_SELECTOR` / `PRESS_CONTROL_SELECTOR` with `[role='tab'], [role='checkbox'], [data-sidebar-interactive]` so unfocused first-clicks activate sidebar controls instead of starting a move.
   - Ensure every sidebar dropdown/context-menu/tooltip uses `PortalContainerContext` (`surface.popups`).

## Don't Do: Electron + React + OS Pitfalls

Self-contained pitfall list derived from real production bug fixes in the reference stack:

| # | Don't Do | What Breaks | Do Instead |
|---|---|---|---|
| E1 | Set `backgroundMaterial: "acrylic"` or `"mica"` on `win32` | DWM fills the entire transparent rectangular window (margins + air gaps) with an opaque/acrylic slab | Keep `transparent: true`, `#00000000`, CSS glass islands, and `72%` `.floating-bot-box-outline` fill (R5) |
| E2 | Reveal on Windows with plain `panel.show(); panel.focus()` | Windows drops topmost Z-order across hide/show and foreground lock rejects global shortcut focus | `setAlwaysOnTop(true, "floating") → show() → moveTop() → focus() → AttachThreadInput + SetForegroundWindow` (R5) |
| E3 | Call `setVisibleOnAllWorkspaces(true)` or skip `ElectronNSPanel` `setCollectionBehavior:` swizzle | AppKit throws `NSInternalInconsistencyException` (`CanJoinAllSpaces` + `MoveToActiveSpace`), or panel stalks every Space | Restore `NSPanel` superclass setter and set `IgnoresCycle \| FullScreenAuxiliary \| MoveToActiveSpace` (R4) |
| E4 | Mutate `styleMask` after creation or call raw AppKit activation | Trips Electron `NativeWidgetNSWindowBridge` checks (`SIGTRAP`) | Use `type: "panel"` at creation and Electron `BrowserWindow.show()`/`focus()` (R4) |
| E5 | Use autoreleased `NSString`/`NSNumber` for `CGSSetConnectionProperty("SetsCursorInBackground")` | Freed after runloop turn → `SIGTRAP`/`SIGSEGV` crash | Allocate with `alloc/init` once for process lifetime (R4) |
| E6 | Resize OS window on every macOS top-edge drag step, or mask release with `setOpacity(0)` | Chromium pins stale frame top-left (3 pt/step bounce); `setOpacity(0)` causes 21–55 ms full-window blink | Absorb drag in top headroom; bridge real top-edge moves with `CALayer` PNG snapshot + shifted glass in `CATransaction` (R8) |
| E7 | Let main-window zoom propagate into portal window | CSS DIP geometry drifts from native glass and OS cursor hit-testing | Lock `setZoomLevel(0)` + `setVisualZoomLevelLimits(1, 1)` on creation, `zoom-changed`, and host zoom (R1) |
| E8 | Include `floatingBotWindow` in `syncAppearance` background updates | Theme switches paint an opaque plate behind transparent islands | Skip `floatingBotWindow` in appearance background sync; update only `NSAppearance` (R4) |
| E9 | Pass `Math.round(-0.3)` (`-0`) to `setPosition`/`setBounds`, or unbounded numbers to AppKit | Electron native int32 rejects IEEE `-0`; huge finite sums overflow to `Infinity` in CoreAnimation | Normalize coords with `+ 0`; validate `Math.abs(v) <= 1_000_000` in `parseFloatingBotGlassFrame` (R3, R14) |
| E10 | Write inherited CSS vars on `<html>` per drag/scroll tick, or rely on CSS `backdrop-filter` under dock/drag-bar | Full-DOM recalc (`8+ ms`/tick blows 120 Hz budget); `backdrop-filter` in transparent windows leaves sharp text bleeding through | Register `--floating-bot-fade-*` with `@property { inherits: false }`; use `FeedBandBlurFilter` SVG (`feComposite in` BEFORE `feGaussianBlur stdDeviation=8`) (R22, R23) |
| E11 | Put `backdropView` above glass views, fade it inside `CATransaction(disableActions=true)`, or give `.floating-bot-drag-bar` a `data-floating-glass-rect` | Blur covers islands, fade disappears, or hidden drag bar paints an opaque glass bar | Place `backdropView` below `feedContainer`; fade via `NSAnimationContext` after `CATransaction.commit`; keep drag bar out of native glass rects (R3, R24) |
| E12 | Crop bubble native glass rects inside the visible fade or leave them uncut | Rounded cut corners show inside fade, or tall bubbles extend off-window under menu bar | Crop bubble glass rects `24 px` (`> 16 px` corner radius) past mask outer transparent stops (R23) |
| E13 | Omit `event.currentTarget.contains(targetEl)` in `isDockSurface`, or omit `video`/`[role='radio']`/sidebar roles from `PRESS_CONTROL_SELECTOR` | Portaled dock menu clicks bubble in React and get swallowed by pointer capture; unfocused first clicks drag instead of acting | Guard DOM containment and list every interactive control role in `PRESS_CONTROL_SELECTOR` (R25, R30) |
| E14 | Use main-window `ResizeObserver`, duplicate sibling React keys (`threadKey`), or change optimistic user bubble ID on confirmation | Portal resizes stall, stale Feed stays mounted on branch swap, or sent thumbnails flash to filenames for 0.3 s | Use `element.ownerDocument.defaultView.ResizeObserver` + `flushSync`, prefix keys (`feed:${threadKey}`), and keep `messageId` + local previews until panel close (R16, R22) |
| E15 | Anchor reading place with `getBoundingClientRect()`, glide without `overflow-y: clip` or velocity clamp, or smooth-scroll programmatic jumps | Open spring `scale(0.94..1)` drifts scroll by 6%; downward translate breaks pinning; dot removal overshoots 5 px; smooth jump gets cancelled on frame 1 | Use `node.offsetTop - scroller.scrollTop` after `dockReady`, wrap content in `.floating-bot-feed-glide-clip`, clamp `|v| <= (2π / 0.22) * |x|`, and assign `scrollTop` instantly for jumps (R18, R20, R21) |
| E16 | Auto-unfold composer-only on incoming replies, forget `minFitHeight` on manual vertical drag, or ignore `0 px` transient box heights | Interrupts user working in other apps; short feeds snap back after enlarging; out-of-order `window.resize` vs headroom IPC corrupts `fitRef` | Unfold only on user action; hold `minFitHeight` until hide/close/throw/toggle; ignore `offsetHeight <= 0` in `fitWindowHeight` (R9, R11) |
| E17 | Resize OS window to `40×40` on stash, or measure throw velocity over `>= 80 ms` | Stale-frame flash + violates min window size; normal `200 ms` drags accidentally throw | Keep full window size on stash and shrink `interactiveRect` to button; sample held-button velocity over last `50 ms` (`>= 1400 pt/s`, `< 40 ms` rest) (R14, R15) |
| E18 | Put 12 px floating Markdown overrides inside `@layer`, or run continuous 60 fps spin on working dots | Unlayered chat styles win; continuous repaints peg GPU over native glass | Keep `.floating-bot-md` overrides unlayered; use `1.2 s steps(3)` working dots (R19) |

## Verification

Run each applicable check in Step [S5] using the target repository's test and lint commands (reference fork commands shown as examples):

| Check | Command / Action |
|---|---|
| Geometry, physics, glass & placement unit tests | Run target repo's unit test suite for placement, springs, timeline merging, and timestamps (reference example: `vp test run apps/desktop/src/window/FloatingBotGlass.test.ts apps/web/src/lib/floatingBotSpring.test.ts apps/web/src/components/floatingBot/floatingBotTimeline.test.ts apps/web/src/components/floatingBot/botMessageTimestamp.test.ts`) |
| Format, lint & typecheck | Run target repo's formatter, linter, and typecheck on changed paths (reference example: `vp run check <changed-paths>`) |
| macOS live desktop pass | Launch Electron desktop app on macOS: verify `n/s/e/w` drags (0 `setOpacity(0)` release flashes, `minFitHeight` holds), short-conversation fit, composer-only collapse/unfold, throw-to-stash + drag-out, Space isolation, theme switch transparency, hover outline/drag-bar/cursor/timestamps, under-dock SVG blur |
| Windows live desktop pass | Launch Electron desktop app on Windows: verify transparent margins (no acrylic slab), global shortcut reveal & focus over another app, shortcut conflict warning toast, swapped-button drag/throw, CSS glass & `72%` hover fill |
| Accessibility media checks | Verify light + dark under `prefers-reduced-transparency: reduce`, `prefers-contrast: more`, and `prefers-reduced-motion: reduce` |
