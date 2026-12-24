# Electron + React + CSS Reference Guide

Implementation guide for the reference desktop stack (Electron + React + TypeScript + Tailwind/CSS + Zustand + Koffi / `ffi-rs`), extracted directly from a production Air-Float floating bot window. File paths below name the reference fork layout as concrete examples; adapt paths to the target repository.

## Contents

- [Architecture & Reference File Map](#architecture--reference-file-map)
- [Wire Contract & Constants](#wire-contract--constants)
- [Electron Window Creation, Lifecycle & IPC](#electron-window-creation-lifecycle--ipc)
- [Two-Window Wrapper, Window Order, Mouse & Keyboard Routing](#two-window-wrapper-window-order-mouse--keyboard-routing)
- [macOS Native Glass, Space Swizzle, Background Cursor & Snapshot Bridge](#macos-native-glass-space-swizzle-background-cursor--snapshot-bridge)
- [Windows Transparency, Foreground Reveal & Mouse Polling](#windows-transparency-foreground-reveal--mouse-polling)
- [React Portal, Style Mirroring & RK4 Spring Loop](#react-portal-style-mirroring--rk4-spring-loop)
- [Feed Scroll Anchoring, Arrival Glide & SVG Band Blur](#feed-scroll-anchoring-arrival-glide--svg-band-blur)
- [CSS Islands, Hover Outline, Drag Bar & Scrollbar](#css-islands-hover-outline-drag-bar--scrollbar)
- [Right-Hand Sidebar Integration Recipe](#right-hand-sidebar-integration-recipe)
- [Don't Do: Electron + React + OS Pitfalls](#dont-do-electron--react--os-pitfalls)
- [Verification](#verification)

## Architecture & Reference File Map

In the reference code the conversation window is the `history` layer (window name `<name>`) and the composer window is the `dock` layer (window name `<name>:dock`). The app's main window owns both: its page opens them with `window.open` and draws both with one React tree, so it stays loaded while the panel exists.

This guide holds the code. Sizes, surface values, spring formulas, and the press table are in [stack-agnostic.md](stack-agnostic.md). The throw and the round button have their own code guide, [floating-button-electron-react.md](floating-button-electron-react.md).

| Layer | Reference file (example path) | Responsibility |
|---|---|---|
| Shared contract | `packages/contracts/src/ipc.ts` | Insets, default/min sizes, `FloatingBotGlassFrame`, `FloatingBotGesture`, `FloatingBotStash`, `BotShortcutTarget` |
| Desktop placement + native FFI | `apps/desktop/src/window/FloatingBotGlass.ts` | Pure geometry/physics, `createFloatingBotPlacementController`, two-window wrapper `wrapElectronFloatingBotWindow`, dock hit test `isPointOnFloatingBotDock`, macOS Koffi AppKit (`NSGlassEffectView`, `CALayer` snapshot bridge, `SetsCursorInBackground`, `ElectronNSPanel` swizzle), Windows `GetAsyncKeyState` + `SetWindowPos` + reveal helper |
| Desktop window host | `apps/desktop/src/window/DesktopWindow.ts` | `setWindowOpenHandler`, `did-create-window`, 120 Hz gesture fiber, 16 ms hover-watch fiber, mouse routing `syncFloatingBotDockMouse`, global shortcut, display recovery, zoom lock, appearance sync skip |
| Windows foreground FFI | `apps/desktop/src/electron/WindowsForeground.ts` | `AttachThreadInput` + `SetForegroundWindow` via `user32.dll` / `kernel32.dll` |
| Background throttling guard | `apps/desktop/src/window/backgroundThrottling.ts` | Reference-counted `setBackgroundThrottling(false)` on parent window while floating panel is visible |
| Preload & IPC | `apps/desktop/src/ipc/{channels,methods/window}.ts`, `apps/desktop/src/preload.ts` | Typed `desktopBridge` methods and push channels (`headroom`, `stash`, `composer-only`, `bot-shortcut`) |
| Portal & store | `apps/web/src/floatingBotStore.ts` | Two pre-warmed `window.open("about:blank", name, "popup")` layers (`surface` and `surface.dock`), stylesheet/theme mirroring, `box`/`root`/`popups` containers per layer, persisted size, `composerOnly` & sidebar state |
| Springs & glass framing | `apps/web/src/lib/floatingBotSpring.ts` | RK4 `stepSpring`, open/stash visuals, `isFloatingBotHistoryBehind`, `isFloatingBotHistoryInactive`, `resolveFloatingBotWorkLayout`, `buildFloatingBotGlassFrame`, `nextFloatingBotFit`, `floatingBotPressMovesPanel`, fade mask stops |
| Portal-safe utilities | `apps/web/src/lib/{observeResize,ownerWindow}.ts` | `flushSync` owner-window `ResizeObserver`, `OwnerWindowContext`, cross-window `isElementOfAnyWindow` |
| Menus and dialogs | `apps/web/src/{contextMenuFallback,confirmDialog,threadPopoutStore}.ts` | `focusedFloatingWindow`, `clampFloatingMenuPosition`, confirmation in the composer window |
| Toggle speed | `apps/web/src/lib/widthBreakpoints.ts`, `apps/web/src/hooks/usePrebuiltPanel.ts` | Width breakpoints that follow the chat column, closed sidebar kept laid out |
| Host & sub-components | `apps/web/src/components/FloatingBotHost.tsx`, `components/floatingBot/{FloatingBotFeed,FloatingBotComposer,FloatingBotDock,FloatingBotPendingRequests,FloatingBotAutomationRow,floatingBotTimeline,botMessageTimestamp,useBotBubbleThemeStyle}.tsx` | One React tree for both windows, rAF spring loop, resize handles, hover outline, drag bar, stash button, scroll anchoring, SVG band blur, bubble identity & merging |
| Sidebar | `apps/web/src/components/floatingBot/FloatingBotWorkSidebar.tsx` | Sidebar island, tabs, scroll areas |
| Send queue | `packages/client-runtime/src/state/bot.ts` (`createBotOutbox`) | Ordered delivery per conversation, failure and retry per message |
| Bubble palette & CSS | `packages/client-runtime/src/botBubbleColors.ts`, `apps/web/src/index.css` | Semantic bubble CSS vars, `@property` non-inheriting fade stops, `.floating-bot-glass-island`, `.floating-bot-feed`, `.floating-bot-box-outline`, `.floating-bot-drag-bar` |

## Wire Contract & Constants

Keep all geometry constants in one shared contracts module so main process and renderer never drift (R1, R3, R9, R10):

```ts
export const FLOATING_BOT_CONTENT_INSETS = { top: 24, right: 32, bottom: 40, left: 32 } as const;
export const FLOATING_BOT_DEFAULT_CONTENT_SIZE = { width: 380, height: 336 } as const;
export const FLOATING_BOT_MIN_CONTENT_SIZE = { width: 300, height: 220 } as const;

export interface FloatingBotGlassFrame {
  readonly historyBehind: boolean;                           // conversation window goes behind other apps
  readonly dockRect: FloatingBotGlassRect | null;            // composer window: glass + mouse hit test
  readonly rects: ReadonlyArray<FloatingBotGlassRect>;       // fixed chrome of the conversation window: pending, stash, sidebar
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
- Invoke (async): `allowFloatingBot(name)`, `showFloatingBot(): Promise<"liquid"|"vibrancy"|"none">`, `hideFloatingBot()`, `resizeFloatingBot({ width, height, keepsDraggedHeight? })`, `getFloatingBotContentSize()`, `setFloatingBotShortcut(accelerator): Promise<boolean>`.
- Send (one-way hot path): `setFloatingBotFrame(frame)`, `setFloatingBotMouseMode(layer: "history" | "dock", mode: "capture" | "margin")`, `setFloatingBotGesture(gesture | null)`. `"capture"` takes the mouse on the whole window; `"margin"` takes it only on what the window draws, and the main process follows the cursor.
- Types: `FloatingBotGesture` is `"move"` or one of the eight edges (`"n"` … `"nw"`). `FloatingBotInteractiveRect` is `{ x, y, width, height }`, and `FloatingBotGlassRect` adds `cornerRadius` and `opacity`. `FloatingBotFeedMask` is `{ fadeInStart, fadeInEnd, fadeOutStart, fadeOutEnd }`.
- `showFloatingBot()` returns `"none"` on Windows and when the native bindings do not load. The page then draws the CSS islands, and every native call is a no-op.
- Push (main → renderer): `onFloatingBotHeadroom(cb)`, `onFloatingBotStash(cb)`, `onFloatingBotComposerOnly(cb)`, `onBotShortcut(cb)`.

## Electron Window Creation, Lifecycle & IPC

### 1. Pre-warmed `BrowserWindow` options (R1, R5)

Create both windows with the same options. Admit only the exact pre-authorized `frameName` inside `window.webContents.setWindowOpenHandler`:

```ts
overrideBrowserWindowOptions: {
  ...bounds,
  show: false,
  frame: false,
  transparent: true,
  hasShadow: false,
  resizable: false,             // true for a whole edge drag, and around each other setBounds call
  enableLargerThanScreen: true, // lets transparent shadow margin overhang menu bar & edges
  minimizable: false,
  maximizable: false,
  fullscreenable: false,
  skipTaskbar: true,
  alwaysOnTop: true,
  acceptFirstMouse: true,       // macOS: the press that raises the conversation also reaches the page (R32)
  backgroundColor: "#00000000",
  ...(platform === "darwin" ? { type: "panel" as const } : {}),
  // NEVER set backgroundMaterial: "acrylic" / "mica" on win32
}
```

### 2. `did-create-window` hardening (R1, R2, R4, R31)

Apply every item to both windows:

- Reject a `:dock` window that has no conversation window of the same owner. When either window closes, destroy the other.
- Lock zoom permanently: `popout.webContents.setZoomLevel(0)`, `setVisualZoomLevelLimits(1, 1)`, and re-lock on `zoom-changed` (and exclude from host `zoomWindow`).
- Call `setAlwaysOnTop(true, "floating")` on the composer window only; the wrapper below orders the conversation window. Start the composer window with `setIgnoreMouseEvents(true, { forward: true })`.
- In `before-input-event`, call `webContents.setIgnoreMenuShortcuts(isCloseShortcut)` for `Cmd+W` (macOS) / `Ctrl+W` (Windows, Linux), so a menu accelerator does not swallow it before the page closes the panel. Prevent its auto-repeat, and reset the flag to `false` on hide.
- Prevent accidental navigation inside the portal (`will-navigate` → `preventDefault()` + safe external open).
- On `popout.on("blur")`, stop any active gesture ONLY if `glass?.isPrimaryMouseButtonDown() !== true` (never dismiss the panel on blur, and never drop a held drag: a press on the box blurs the composer window).
- On macOS, call `popout.focus()` in `before-mouse-event` for a right `mouseDown`. macOS gives a window the keyboard on a left press only, and the page opens its menu in the window that has it (R43).
- Hold parent window background throttling off while visible (`holdBackgroundThrottlingOff(main.webContents, "floating-bot", true)`) so rAF, timers, and `ResizeObserver` keep running while the main window is hidden behind other apps.
- Skip both windows in `syncAppearance` (`window === floatingBotWindow || window === floatingBotDock ? Effect.void : syncWindowAppearance(...)`) so theme switches never paint an opaque background color.

### 3. Gesture loop, hover watch & shortcut routing (R4, R7, R13–R15, R24)

- **120 Hz gesture fiber (`Schedule.spaced("8 millis")`)**: Polls `Electron.screen.getCursorScreenPoint()`. Checks `glass?.isPrimaryMouseButtonDown() === false` to catch releases outside the window. Appends held-button samples (`250 ms` ring buffer) for `move` gestures; calls `computeFloatingBotDraggedPosition` (allowing overhang up to `FLOATING_BOT_MIN_VISIBLE_EDGE = 64`) or `computeFloatingBotEdgeResizedBounds` (snapping `composerOnly` at `24 px` margin / `12 px` hysteresis / `16 px` min pull). What a release does is in [floating-button-electron-react.md](floating-button-electron-react.md#release-and-flight-in-the-main-process).
- **16 ms hover-watch fiber (`Schedule.spaced("16 millis")`)**: Active ONLY while the conversation window's mouse mode is `"margin"`. Checks `isPointInsideFloatingBotFrame(cursor, bounds, lastFrame, 16)` or outside bounds and immediately calls `setIgnoreMouseEvents(false)` on the conversation window directly from main process (zero 2-hop IPC click drop).
- **Global shortcut target**:
  - Focused window is main/popout (`focused !== null && focused !== floatingBotWindow && focused !== floatingBotDock`) → `"pane"`: T3 toggles the chat pane of its main window. An app without such a pane sends `"floating"` here.
  - Focused window is either panel window AND `glass?.isOnActiveSpace() === false` → `"floating-elsewhere"` (page calls `showFloatingBot()` to pull it to the current Space).
  - Otherwise → `"floating"` (page focuses the panel if it is open without the focus, else toggles it).
- **Display recovery**: Listen to `screen.on("display-removed")` and `screen.on("display-metrics-changed")` (`bounds` / `workArea`) and recover via `recoverFloatingBotBoundsForDisplays` only if visible islands drop below `64 pt` inside every display or exceed display bounds.

## Two-Window Wrapper, Window Order, Mouse & Keyboard Routing

### 1. One wrapper for both windows (R31, R32)

The placement controller, gestures, flights, and show/hide call one object that looks like a single window. `setBounds`, `setPosition`, `setResizable`, `setOpacity`, `hide`, and `capturePagePng` act on both windows, and the composer window copies the bounds the conversation window really got (`dock.setBounds(history.getBounds())`).

```ts
function show() {
  history.setAlwaysOnTop(true, "floating", platform === "darwin" ? -1 : 0);
  behind = false;
  history.showInactive();
  revealFloatingBotPanel(dock, platform); // takes the keyboard focus
}

function setHistoryBehind(requested: boolean) {
  // The page sees neither window focused for a moment while the keys pass between the two.
  const next = requested && !history.isFocused() && !dock.isFocused();
  if (next === behind) return;
  behind = next;
  if (platform === "darwin") {
    // One level below ordinary windows, or one below the composer window.
    history.setAlwaysOnTop(true, next ? "normal" : "floating", -1);
    return;
  }
  history.setAlwaysOnTop(!next, "floating");
  if (!next) dock.moveTop();
  else if (platform === "win32") {
    // HWND_BOTTOM, SWP_NOSIZE | SWP_NOMOVE | SWP_NOACTIVATE
    setWindowPos(hwndOf(history), 1, 0, 0, 0, 0, 0x13);
  }
}
```

Call `setHistoryBehind(frame.historyBehind)` for each frame that has an `interactiveRect` while the panel is visible. The page sends `historyBehind: false` while the panel is stashed, so the button stays on top.

### 2. Order and dimming in the page (R32)

- `isFloatingBotHistoryBehind` = `desktopPanel && open && !windowFocused && !pointerActive && !popupOpen` sets the order. `isFloatingBotHistoryInactive` = the same `&& !pointerInside` sets the dimming, so hover changes the opacity only. Keep `windowFocused` in one ref that `focus` and `blur` of both windows write, and look for open popups and previews in both documents.
- Target opacity is `0.35` when inactive, else `1`. Step the way down with `stepSpring(history, dt, 1.0, 0.18)`; set `x = 1, v = 0` at once on the way back and send the glass frame in the same task.
- Multiply the opacity into the feed element, `[data-floating-bot-history]` nodes (the "Latest" pill), and glass rects with the `bubble` role. Leave `pending`, `panel`, and the dock at `1`.

### 3. Mouse routing in the main process (R33)

```ts
for (const layer of [history, dock]) {
  layer.webContents.on("before-mouse-event", (_event, mouse) => {
    // One window reports a leave as the other takes the mouse over.
    if (mouse.type !== "mouseLeave") syncDockMouse(mouse);
    if (layer === dock) passMoveToHistory(mouse);
  });
}

// Chromium drops the moves of an unfocused window that is not above ordinary windows.
function passMoveToHistory(mouse: Electron.MouseInputEvent) {
  if (mouse.type === "mouseMove" && panel.isHistoryBehind() && glass?.isHistoryUnderPointer()) {
    history.webContents.sendInputEvent({ type: "mouseMove", x: mouse.x, y: mouse.y });
  }
}

function syncDockMouse(pointer: { x: number; y: number }) {
  if (glass?.isPrimaryMouseButtonDown() === true) return;
  const dockRect = placement.getLastFrame()?.dockRect ?? null;
  const takesMouse =
    dockMouseMode === "capture" || (dockRect !== null && isPointOnDock(pointer, dockRect));
  if (takesMouse === dockTakesMouse) return;
  dockTakesMouse = takesMouse;
  dock.setIgnoreMouseEvents(!takesMouse, { forward: true });
}
```

- `isHistoryUnderPointer` asks AppKit which window is on top at the pointer: `+[NSWindow windowNumberAtPoint:belowWindowWithWindowNumber:]` with `NSEvent.mouseLocation` and `0`, compared with the conversation window's `windowNumber`. A part that another app covers gets no move. T3 does this on macOS only.
- A covered conversation window hears neither a move nor a leave. When the pointer leaves the dock while the conversation is behind, set the cached pointer to `null` and clear the hover state.
- `isPointOnDock` tests the rounded rect, so the empty corners of the dock belong to the box behind it.
- The page sets the dock's mode to `"capture"` only while a popup of the composer window is open, and the conversation window's mode to `"margin"` only while the pointer is outside the box.
- Both windows have the same bounds, so `clientX`/`clientY` of either window's events mean the same point. Register `pointermove`, `pointerenter`, `pointerleave`, `pointerdown`, `pointerup`, `focus`, `blur`, and `keydown` on both. Skip a move that Electron forwards through the composer window while the pointer is not on the dock.
- On `blur`, never clear the press session, not even before the press has moved the `3 px` that start a drag. The pointer capture ends it.
- While the sidebar overlay covers the chat (R28) or the panel is stashed, send `dockRect: null`, so the hidden dock takes no clicks.

### 4. Keyboard between the two windows (R42)

```ts
const KEYS_PASS_MS = 200;

onBlur = () => { focusLostAt = performance.now(); windowFocused = false; /* ... */ };
onFocus = (event) => {
  if (performance.now() - focusLostAt > KEYS_PASS_MS) {   // not a move between the two windows
    focusGainedAt = performance.now();
    pressedSinceFocus = false;
  }
  if (event.currentTarget === dockWindow) composerHasKeys = true;
  windowFocused = true;
};

function giveDockKeys() {                                  // element.focus() does not move the keys to its window
  if (windowFocused && store.getState().open) void bridge.showFloatingBot();
}
```

- A press on the conversation that does not move the panel (text, a button) sets `composerHasKeys = false`. After a move or a resize ends, call `giveDockKeys()` when `composerHasKeys` is still true. Call it also when a preview closes and before the editor gets the focus from another part of the panel.
- `showFloatingBot()` on a visible panel changes the focus and the order, not the position.
- Update the `buttons` of the cached pointer on `pointerup`; an old value keeps `pointerActive` true.

### 5. Menus and dialogs (R43)

- `focusedFloatingWindow()` returns `{ window, box, root, popups, dock? }` of the panel window that has the focus. Append the menu to its `popups`.
- `clampFloatingMenuPosition` keeps the menu inside `box` minus the shadow margins and `4px`, at most `24rem` wide, and above `dock.top - 4` where it overlaps the dock horizontally. Write `left` and `top` relative to `box`, because a menu can make the window grow and the box then moves inside it.
- Place the menu at once. Do not wait for a `requestAnimationFrame` of the main window, whose next frame can come after the panel has painted.
- Mount a `ConfirmDialogHost` in both windows. Open the dialog in `floating.dock ?? floating` and call `showFloatingBot()`, so the dialog gets the keyboard.

## macOS Native Glass, Space Swizzle, Background Cursor & Snapshot Bridge

All macOS Obj-C calls live in `FloatingBotGlass.ts` via non-variadic `koffi` bindings (`void* objc_msgSend(...)` per signature for arm64 ABI safety). Attach the glass, the Space behavior, the cursor mirroring, and the snapshot layer to each of the two windows:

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

`feedContainer` starts at the window's width because AppKit keeps the space beside a width-sizable view. The composer window's container gets no later frame, so a width of `0` would hold that window at its first width: the two windows differ in size, and narrowing them quits the app (`SIGTRAP`).

The composer window gets a frame reduced to the dock (`rects: [dockRect]`, `feedRects: []`, `feedMask: null`, `backdrop: null`), so it uses only `chromePool`. Sublayer/subview order inside each `contentView` (bottom → top):
1. `backdropView`: `NSVisualEffectView` (`material = 6` Popover, `blendingMode = 0` behindWindow, `state = 1` active, `NS_VIEW_TOP_PINNED = 8n`, `alpha = 0`, `NS_WINDOW_BELOW` `feedContainer`). Fade via `NSAnimationContext` (`duration = 0.2`, `alpha = 0.8`) AFTER committing the frame's `CATransaction`.
2. `feedContainer`: `NSView` (created with the width `window.getContentSize()[0]`, never `0`; `wantsLayer = true`, `NS_VIEW_WIDTH_SIZABLE_TOP_PINNED = 2n | 8n`, `NS_WINDOW_BELOW` `null`) with retained `CAGradientLayer` mask (`[clear, clear, black, black, clear, clear]`, locations from `floatingBotFeedMaskLocations`). Holds `feedPool` glass views.
3. `chromePool` views: `NSGlassEffectView` (`style = 0` regular, macOS 26+) or `NSVisualEffectView` (`material = 13` HUD), added `NS_WINDOW_ABOVE` `feedContainer` (`NS_VIEW_TOP_PINNED = 8n`).
4. `ViewsCompositorSuperview` (Chromium web layer, discovered by `objectGetClassName`).
5. `snapshotLayer`: `CALayer` (`zPosition = 1000`, `hidden = true`) added to `contentView.layer`.
6. Composer window only: `cover`, an empty `NSView` above everything (autoresizing `2n | 16n`). Show it only while `dock.isFocused()` and the window ignores the mouse, and check that on `before-mouse-event` of both windows and on `focus` and `blur` of the dock. A covered web view does not answer moves, so Chromium does not put its own cursor over the conversation window's resize cursor.

Coordinate conversion: `toAppKitViewRect(rect, viewHeight, isFlipped)` flips `y = viewHeight - rect.y - rect.height` when `!isFlipped`. Validate all incoming frame numbers (`Math.abs(v) <= 1_000_000`) before passing to AppKit.

On every frame, read `NSWorkspace.accessibilityDisplayShouldReduceTransparency` and `accessibilityDisplayShouldIncreaseContrast`. While either is on, hide all pooled glass views and fade the backdrop out (R6).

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
- On first show, call `warmUp` (`capturePage({ x: 0, y: 0, width: 1, height: 1 })` on both windows) to prime Chromium's capture pipeline.
- When `platform === "darwin" && panel.isVisible() && current.y !== next.y && sizeChanged`:
  1. Compute `computeFloatingBotResizeSnapshot(current, next)` (`captureRect`, `layerFrame`, `deltaCssY`).
  2. `capturePagePng(captureRect)` captures both windows in parallel; each PNG → `NSData` → `NSImage` → `CGImage`. Without a bridge in both windows, use the opacity mask on both.
  3. Inside `CATransaction` (`setDisableActions: true`), in each window: set `snapshotLayer.contentsScale = backingScaleFactor`, `contents = cgImg`, `hidden = false`, `compositorView.alphaValue = 0`; then call the wrapper's `setBounds(next, false)` once, update both `snapshotLayer.frame`, and immediately `applyFrameGeometry(shiftFloatingBotGlassFrame(lastFrame, deltaCssY, nextHeadroom), viewSize)`.
  4. In `onFrame`: drop stale frames where `!floatingBotFrameFitsWindow(frame, viewHeight, transitionHeadrooms)`. Once a fitted frame arrives, schedule `endTopResizeBridge()` after `34 ms` (`17 ms` during active drag; `300 ms` safety timeout).

## Windows Transparency, Foreground Reveal & Mouse Polling

1. **Reveal sequence (`revealFloatingBotPanel`, R5)**, called with the composer window after `history.showInactive()`:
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
   - Call `allowFloatingBot(name)` → `window.open("about:blank", name, "popup")` for `<name>`, then for `<name>:dock`. If the second one fails, close the first. Do the next three steps for each window.
   - Bind `child.document.createElement*` to main `document` so custom elements / React DOM nodes match prototypes; mirror `<style>` and `<link rel="stylesheet">` via `MutationObserver`, copy `<html>` attributes (`data-floating-bot-window="true"`, stripping `.wco`), and sync runtime theme `CSSStyleSheet` via `child.adoptedStyleSheets`.
   - Create `box` (`className="fixed inset-0 overflow-hidden [contain:layout]"`) containing `root` and `popups` (`PortalContainerContext`). Because `box` has `contain: layout`, fixed dialogs/menus/tooltips stay inside the box below drag headroom.
   - Apply headroom synchronously in the push listener:
     ```ts
     for (const layer of [surface, surface.dock]) {
       layer.box.style.top = `${headroom}px`;
       layer.box.style.setProperty("--floating-bot-cut", `${Math.max(0, -headroom)}px`);
     }
     ```
   - Render one React tree. The conversation is a portal into `surface.root`, and the dock and the previews are a portal into `surface.dock.root` from the same component, so the draft, selection, and feed never remount when the window order changes.
2. **Owner-window discipline (`observeResize.ts`, `ownerWindow.ts`, R22)**:
   - Wrap the conversation portal in `<OwnerWindowContext value={surface.window}>` and `<PortalContainerContext value={surface.popups}>`, and the dock portal in the same contexts with `surface.dock.window` and `surface.dock.popups`.
   - Observe the dock's column in the composer window and write its `offsetHeight` to the spacer in the conversation window inside the same callback (R31).
   - Always create `ResizeObserver` on `element.ownerDocument.defaultView.ResizeObserver` and flush callbacks inside `flushSync`.
   - Use `isElementOfAnyWindow(node)` (`"nodeType" in node && node.nodeType === Node.ELEMENT_NODE`) instead of `instanceof Element` across window realms.
3. **Unified rAF spring loop (`FloatingBotHost.tsx`, R1, R11, R15)**:
   - Step `openSpring` (`1.0 / 0.22`), `stashSpring` (`1.0 / 0.30`), `unfoldSpring` (`1.0 / 0.22`, paused while `waitingForUnfoldHeadroomRef` awaits `headroom >= 0` with `100 ms` fallback), and `historyOpacitySpring` (`1.0 / 0.18`) in one `requestAnimationFrame` loop of the composer window (`surface.dock.window`), because Chromium stops frames in a covered window; stop loop completely on settle (zero idle rAF). Write the open and stash transforms to the islands of both windows in the same step.
   - Measure `[data-floating-glass-rect]` (`role: "bubble" | "pending" | "composer" | "panel"` + the computed corner radius, capped at `999`) in `syncGlassFrameNow`, and send the `composer` role as `dockRect`. Skip nodes where `checkVisibility({ contentVisibilityAuto: true })` is false, and nodes under `[data-floating-glass-suppressed]`. Measure `interactiveRect` from unscaled `offsetLeft`/`offsetTop`/`offsetWidth`/`offsetHeight` relative to `stack.parentElement` so `floatingBotFrameFitsWindow` matches even during open spring scale.
   - Build frame with `buildFloatingBotGlassFrame` (fixed `rects` first, reversed `feedRects` cropped to `[fadeInStart - 24, fadeOutEnd + 24]`, cap `40`).

## Feed Scroll Anchoring, Arrival Glide & SVG Band Blur

1. **Keying & layout key (`FloatingBotFeed.tsx`, `floatingBotTimeline.ts`, R16–R17)**:
   - Key user bubble by `item.messageId` for both optimistic and committed items.
   - Take `localPreviews` into state inside `FloatingBotUserBubble` while `bubble.pending` and keep showing them after the commit, falling back to server asset URLs only if no local preview exists; revoke `blob:` URLs on panel unmount.
   - `feedLayoutKey = "${firstBubbleId}|${lastBubbleId}|${bubbles.length}|${mergedCount}|${loading}|${showWorking}"`.
   - Give sibling Feed and Composer distinct React keys (`feed:${threadKey}`, never bare `threadKey`).
   - Send queue (R35): `enqueue(message, deliver)` appends the pending bubble and chains `deliver` onto the conversation's previous delivery. On failure it stores `{ messageId, detail, retry }` and waits for `retry`, which holds every later message. Send the same `messageId` as the command ID on each attempt.
2. **Scroll & arrival glide (`FloatingBotFeed.tsx`, R18, R20–R21)**:
   - `readingPlaces = new Map<string, ScrollAnchorSnapshot>()` outside component; anchor by `node.offsetTop - scroller.scrollTop`.
   - `followTail(arrival)`: measure `rise = content.offsetHeight - dockInset - anchor.offsetTop - previous.reach`. Ignore `|rise| < 2`. Clamp `glide.x` to `[-clientHeight, clientHeight]` and `glide.v` to `[-GLIDE_RATE * |glide.x|, GLIDE_RATE * |glide.x|]` (`GLIDE_RATE = 2π / 0.22`). Drive `content.style.translate` in rAF and call `onGeometryFrame()` every tick.
   - Streaming resize callback calls `followTail(false)` (no glide) + `scroller.scrollTop = scroller.scrollHeight` (if pinned) + `onGeometryFrame()`.
   - Wrap each bubble in a row that is a direct child of the content box. All rows but the newest `16` get `content-visibility: auto; overflow-clip-margin: 32px`, and every row gets `contain-intrinsic-block-size: auto 80px`. Before a scroll to a saved place or a message, set `contentVisibility = "visible"` on the target row and on one viewport height of rows on each side, and clear it two frames later. Read offsets from the rows only, and send the glass frame again on `contentvisibilityautostatechange` (R20, R21, R34).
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
Compute `dockBandTop = dock.offsetTop - scroller.offsetTop` and `startBandBottom = startInset - scroller.offsetTop`. Enable dock filter when `hasDock && distanceFromBottom + glide > 1`; enable start filter only while the pointer is in the box and `startInset > 0 && scroller.scrollTop - glide > 0`. The feed lies inside the chat column, which is inside a sibling of the box element, so select it with `[data-pointer-inside] ~ * .floating-bot-feed` and check in the running app that the rule matches.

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

/* 4. Hover-only 6px scrollbar inside right overscan, starting below 26px corner (R22) */
.floating-bot-feed:not([data-pane]) {
  --floating-bot-feed-overscan: 6px;
  margin: -6px -6px -6px -16px;
  padding: 6px max(0px, calc(6px - var(--floating-bot-feed-scrollbar, 0px))) 6px 16px;
}
.floating-bot-feed:not([data-pane])::-webkit-scrollbar-track {
  margin-top: 26px;
  margin-bottom: calc(var(--floating-bot-feed-overscan) + var(--floating-bot-feed-dock-inset));
}
.floating-bot-feed:not([data-pane], :hover)::-webkit-scrollbar-thumb { background: transparent; }

/* 5. Dual-tone hover outline + Windows 72% fallback fill (R5, R24) */
.floating-bot-box-outline {
  position: absolute; inset: -6px; z-index: -1;
  border-radius: 26px; /* 20px dock corner + 6px inset */
  border: 1px solid rgb(255 255 255 / 55%); background-clip: padding-box;
  box-shadow: 0 0 0 1px rgb(0 0 0 / 22%);
  opacity: 0; transition: opacity 200ms ease-out;
}
[data-pointer-inside] > .floating-bot-box-outline { opacity: 1; }
:where([data-floating-bot-surface]:not([data-native-glass="liquid"], [data-native-glass="vibrancy"]))
  .floating-bot-box-outline { background: color-mix(in srgb, var(--background) 72%, transparent); }

/* 6. Drag bar: sibling of boxRef, NO data-floating-glass-rect (R24) */
.floating-bot-drag-bar { opacity: 0; pointer-events: none; transition: opacity 200ms ease-out; }
[data-pointer-inside] ~ .floating-bot-drag-bar,
.floating-bot-drag-bar:has(:focus-visible) { opacity: 1; pointer-events: auto; }
```

Keep `.floating-bot-feed-glide-clip` (`margin-block: -6px; padding-block: 6px; overflow-y: clip;`) directly inside `.floating-bot-feed` around `contentRef` (R18). Under `[data-native-glass="liquid" | "vibrancy"]`, drop CSS `backdrop-filter`, border, and `box-shadow` on native-backed islands (keeping only the subtle `26%`/`24%` tint and `155deg` inner glow), while excluding `.floating-bot-drag-bar` (which has no native glass view) and dialogue bubbles (which paint flat semantic colors with `box-shadow: none` under native glass). Islands use `background-clip: padding-box` and one even `1 px` border, without inset rim shadows. Under `prefers-reduced-transparency` and `prefers-contrast: more`, paint islands and the outline opaque and bring their drop shadow back, because the native glass is hidden there (R6). Wrap the conditions of the `[data-native-glass]` and `72%` fill rules in `:where(...)`, which has no specificity, so the later accessibility rules win:

```css
.floating-bot-box-outline {
  :where([data-floating-bot-surface]:not([data-native-glass="liquid"], [data-native-glass="vibrancy"])) & {
    background: color-mix(in srgb, var(--background) 72%, transparent);
  }
  @media (prefers-reduced-transparency: reduce) { background: var(--background); }
}
```

## Right-Hand Sidebar Integration Recipe

The sidebar lives in the conversation window, inside `FloatingBotHost.tsx` (R26–R30, R34):

1. **Store**: Keep `workOpen` (persisted in `localStorage`), `workAutoWidened`, `workAutoHeightened`, and `resizingToWidth` in `useFloatingBotStore`. The two `Auto` flags say that opening the sidebar changed that dimension. An edge drag clears the flag of the dimension it changes, so closing keeps the dragged size. Refuse to toggle while stashed; opening from composer-only unfolds first. Send the toggle's resize with `keepsDraggedHeight: true`; every other `resizeFloatingBot` call clears `minFitHeight`. When an edge drag ends, compare the start and end size and save only the dimension that changed, also when it collapsed the panel.
2. **Target size** (`floatingBotTargetContentSize`): content narrower than `640` → `max(721, width + 341)`; height at least `480`. `computeFloatingBotResizedBounds` grows the right edge, shifts to `x = max(area.x, area.x + area.width - width)` when it would pass the work area, and restores `collapsedX`, which `DesktopWindow.ts` keeps per display next to `collapsedY`.
3. **Column widths** (`resolveFloatingBotWorkLayout`): after auto-widening, sidebar = `clamp(280, contentWidth - chatWidth - 10, 340)`; otherwise `clamp(280, round(contentWidth * 0.46), 340)`. Below `640`, `mode: "narrow"` makes the sidebar an overlay: hide the chat column with `CLOSED_PANEL_CLASS_NAME` and `data-floating-glass-suppressed`, make the dock `invisible` and `inert`, and let `Escape` close the overlay first.
4. **Layout inside `panelRef`**: a `flex-row` with `columnGap: 10`:
   - Chat column (`flex min-h-0 min-w-0 flex-1 flex-col gap-1.5`): `FloatingBotFeed` + dock spacer.
   - Sidebar column (`shrink-0`, `paddingTop: 28 + 6`): `<aside data-floating-glass-rect="panel" data-floating-glass-radius="20" className="floating-bot-glass-island pointer-events-auto flex min-h-0 flex-1 flex-col overflow-hidden rounded-3xl select-text">`. In the reference theme `rounded-3xl` is `20px` (`--radius: 0.5rem` + `12px`); with Tailwind's default theme write `rounded-[20px]`.
   - In the composer window, the dock's right inset is `sidebarWidth + 10` while the sidebar is beside the chat.
5. **Glass, fit & presses**: The `panel` role goes into `rects`. Tint: `42%` over native glass, `82%` light / `78%` dark without it. Include the open sidebar in `holdsWholeBox` so `fitHeight` returns `null`. Return `"other"` from `pressTargetAt` for the `panel` island, so no press in it moves the panel. Every sidebar dropdown/context-menu/tooltip uses `PortalContainerContext` (`surface.popups`).
6. **Toggle at 100+ fps** (R34):
   - `usePrebuiltPanel` builds the sidebar `1000 ms` after the panel opens, or on the first open. While closed it is out of the flow (`absolute`) with the width it will open with and `CLOSED_PANEL_CLASS_NAME` = `[clip-path:inset(50%)] [content-visibility:hidden]`: the first ends its clicks, the second keeps its styles and layout. Pass an `open` flag down to stop polling and streamed text.
   - Set `resizingToWidth` in the same state update as `workOpen` and lay out for that width at once. Keep the sidebar hidden until the measured width reaches it. Clear `resizingToWidth` when the page measures it, or after `400 ms`.
   - `createWidthBreakpoints` rewrites the width conditions of the mirrored stylesheets in both windows: the document follows the chat column + `64 px` side insets, and parts under `[data-wide-breakpoints]` (the sidebar, open popups) follow the whole window. Chromium restyles the whole document when a window crosses a breakpoint.
   - Do not hang the toggle on `group-data-*`, `peer-data-*`, `inert`, `invisible`, `pointer-events`, or an unregistered custom property above the conversation, and do not put it into a React context value that the conversation reads.

## Don't Do: Electron + React + OS Pitfalls

Self-contained pitfall list derived from real production bug fixes in the reference stack. E17 and E35–E38 concern the button and are in [floating-button-electron-react.md](floating-button-electron-react.md#dont-do).

| # | Don't Do | What Breaks | Do Instead |
|---|---|---|---|
| E1 | Set `backgroundMaterial: "acrylic"` or `"mica"` on `win32` | DWM fills the entire transparent rectangular window (margins + air gaps) with an opaque/acrylic slab | Keep `transparent: true`, `#00000000`, CSS glass islands, and `72%` `.floating-bot-box-outline` fill (R5) |
| E2 | Reveal the composer window on Windows with plain `show(); focus()` | Windows drops topmost Z-order across hide/show and foreground lock rejects global shortcut focus | On the composer window: `setAlwaysOnTop(true, "floating") → show() → moveTop() → focus() → AttachThreadInput + SetForegroundWindow` (R5) |
| E3 | Call `setVisibleOnAllWorkspaces(true)` or skip `ElectronNSPanel` `setCollectionBehavior:` swizzle | AppKit throws `NSInternalInconsistencyException` (`CanJoinAllSpaces` + `MoveToActiveSpace`), or panel stalks every Space | Restore `NSPanel` superclass setter and set `IgnoresCycle \| FullScreenAuxiliary \| MoveToActiveSpace` (R4) |
| E4 | Mutate `styleMask` after creation or call raw AppKit activation | Trips Electron `NativeWidgetNSWindowBridge` checks (`SIGTRAP`) | Use `type: "panel"` at creation and Electron `BrowserWindow.show()`/`focus()` (R4) |
| E5 | Use autoreleased `NSString`/`NSNumber` for `CGSSetConnectionProperty("SetsCursorInBackground")` | Freed after runloop turn → `SIGTRAP`/`SIGSEGV` crash | Allocate with `alloc/init` once for process lifetime (R4) |
| E6 | Resize the OS windows on every macOS top-edge drag step, or mask release with `setOpacity(0)` | Chromium pins stale frame top-left (3 pt/step bounce); `setOpacity(0)` causes 21–55 ms full-window blink | Absorb drag in top headroom; bridge real top-edge moves with `CALayer` PNG snapshot + shifted glass in `CATransaction` (R8) |
| E7 | Let main-window zoom propagate into either portal window | CSS DIP geometry drifts from native glass and OS cursor hit-testing | Lock `setZoomLevel(0)` + `setVisualZoomLevelLimits(1, 1)` on creation, `zoom-changed`, and host zoom (R1) |
| E8 | Include `floatingBotWindow` or `floatingBotDock` in `syncAppearance` background updates | Theme switches paint an opaque plate behind transparent islands | Skip both windows in appearance background sync; update only `NSAppearance` (R4) |
| E9 | Pass `Math.round(-0.3)` (`-0`) to `setPosition`/`setBounds`, or unbounded numbers to AppKit | Electron native int32 rejects IEEE `-0`; huge finite sums overflow to `Infinity` in CoreAnimation | Normalize coords with `+ 0`; validate `Math.abs(v) <= 1_000_000` in `parseFloatingBotGlassFrame` (R3, R14) |
| E10 | Write inherited CSS vars on `<html>` per drag/scroll tick, or rely on CSS `backdrop-filter` under dock/drag-bar | Full-DOM recalc (`8+ ms`/tick blows 120 Hz budget); `backdrop-filter` in transparent windows leaves sharp text bleeding through | Register `--floating-bot-fade-*` with `@property { inherits: false }`; use `FeedBandBlurFilter` SVG (`feComposite in` BEFORE `feGaussianBlur stdDeviation=8`) (R22, R23) |
| E11 | Put `backdropView` above glass views, fade it inside `CATransaction(disableActions=true)`, or give `.floating-bot-drag-bar` a `data-floating-glass-rect` | Blur covers islands, fade disappears, or hidden drag bar paints an opaque glass bar | Place `backdropView` below `feedContainer`; fade via `NSAnimationContext` after `CATransaction.commit`; keep drag bar out of native glass rects (R3, R24) |
| E12 | Crop bubble native glass rects inside the visible fade or leave them uncut | Rounded cut corners show inside fade, or tall bubbles extend off-window under menu bar | Crop bubble glass rects `24 px` (`> 16 px` corner radius) past mask outer transparent stops (R23) |
| E13 | Omit `event.currentTarget.contains(targetEl)` in `isDockSurface`, omit `video`/`[role='radio']` from `PRESS_CONTROL_SELECTOR`, or let the sidebar island fall through to `"message"` | Portaled dock menu clicks bubble in React and get swallowed by pointer capture; unfocused first clicks drag instead of acting | Guard DOM containment, list every interactive control role in `PRESS_CONTROL_SELECTOR`, and return `"other"` for the `panel` island (R25, R30) |
| E14 | Use main-window `ResizeObserver`, duplicate sibling React keys (`threadKey`), or change optimistic user bubble ID on confirmation | Portal resizes stall, stale Feed stays mounted on branch swap, or sent thumbnails flash to filenames for 0.3 s | Use `element.ownerDocument.defaultView.ResizeObserver` + `flushSync`, prefix keys (`feed:${threadKey}`), and keep `messageId` + local previews until panel close (R16, R22) |
| E15 | Anchor reading place with `getBoundingClientRect()`, glide without `overflow-y: clip` or velocity clamp, or smooth-scroll programmatic jumps | Open spring `scale(0.94..1)` drifts scroll by 6%; downward translate breaks pinning; dot removal overshoots 5 px; smooth jump gets cancelled on frame 1 | Use `node.offsetTop - scroller.scrollTop` after `dockReady`, wrap content in `.floating-bot-feed-glide-clip`, clamp `|v| <= (2π / 0.22) * |x|`, and assign `scrollTop` instantly for jumps (R18, R20, R21) |
| E16 | Auto-unfold composer-only on incoming replies, forget `minFitHeight` on manual vertical drag, or ignore `0 px` transient box heights | Interrupts user working in other apps; short feeds snap back after enlarging; out-of-order `window.resize` vs headroom IPC corrupts `fitRef` | Unfold only on user action; hold `minFitHeight` until hide/close/throw/toggle; ignore `offsetHeight <= 0` in `fitWindowHeight` (R9, R11) |
| E18 | Put 12 px floating Markdown overrides inside `@layer`, or run continuous 60 fps spin on working dots | Unlayered chat styles win; continuous repaints peg GPU over native glass | Keep `.floating-bot-md` overrides unlayered; use `1.2 s steps(3)` working dots (R19) |
| E19 | Draw the conversation and the dock in one `BrowserWindow` | `setAlwaysOnTop` orders the whole window: messages cover the app in use, or the text field goes behind with them | Two windows with one React tree and one wrapper (R31, R32) |
| E20 | Switch the composer window's `setIgnoreMouseEvents` from the renderer over IPC | A busy renderer answers late; a press `16–80 ms` after leaving the dock lands in the dock's empty window and is lost | Switch it in `before-mouse-event` of both windows in the main process (R33) |
| E21 | Set `setIgnoreMouseEvents(true)` on the conversation window between bubbles, or clear the drag session on `blur` | Presses on empty space reach the app behind, or a drag ends right after it started | Use `"margin"` only outside `interactiveRect`; keep the session until the pointer capture ends (R24, R33) |
| E22 | Prove click routing with `webContents.sendInputEvent` or DOM events | They go to the page you name and skip the window server | On macOS ask `+[NSWindow windowNumberAtPoint:belowWindowWithWindowNumber:]`, then post an `NSEvent` with that window number (R33) |
| E23 | Run the shared `requestAnimationFrame` loop on the conversation window | Chromium stops its frames while another app covers it; close and fade never finish | Use the composer window's `requestAnimationFrame` (R31) |
| E24 | Draw the hover outline with a radius other than dock corner + inset or with a CSS `outline`, or leave `NSGlassEffectView` visible under Reduce Transparency / Increase Contrast | Doubled or kinked corner curves | `26px` radius, `border` + `box-shadow`, hide native glass for both settings (R6, R24) |
| E25 | Mount the sidebar on open, wait for the window's `resize` before the wide layout, or let a Tailwind breakpoint flip with the window width | The conversation wraps and restyles twice per toggle (`5–6 fps` with `400` bubbles) | `usePrebuiltPanel`, `resizingToWidth`, `createWidthBreakpoints` (R34) |
| E26 | Search the feed with `querySelectorAll` in every frame, or read layout inside a skipped row | Each read lays the skipped row out and costs the whole conversation | Walk the content box's own children and read only the rows (R34) |
| E27 | Use `flex flex-col overflow-y-auto` for a sidebar list whose rows set `min-h-*` | An explicit `min-height` replaces the content minimum, so rows shrink and text overlaps the next row | Plain block scroll container (R30) |
| E28 | Send one flag for both the dimming and the window order | Hover raises the conversation window over the app in use | `historyBehind` without `pointerInside`, and the opacity with it (R32) |
| E29 | Move the keyboard between the two `BrowserWindow`s with `element.focus()`, or reset `focusGainedAt` on every `focus` event | Typed keys go nowhere after a drag; a drag on a message moves the panel instead of selecting text | `showFloatingBot()` for the keys, `KEYS_PASS_MS` for the events (R42) |
| E30 | Leave out `acceptFirstMouse`, or expect `pointermove` in a conversation window that is behind | macOS swallows the first press, and Chromium drops the moves: no hover, no direct drag | `acceptFirstMouse: true`, and pass the moves on from the composer window (R32, R33) |
| E31 | Write material rules as `[data-native-glass="…"] .island` next to accessibility media queries, or reach the feed with a sibling selector that a new wrapper breaks | The material rule wins: `72%` see-through fill and missing shadows under Reduce Transparency. The blur under the drag bar silently stops | `:where()` around the material condition, a descendant selector for the feed, and a browser test for both computed styles (R6, R22) |
| E32 | Create a width-sizable `NSView` with width `0` | The composer window cannot get narrower than at creation, and the app quits (`SIGTRAP`) on narrowing or on opening with a narrow saved size | Start with the content width. Test with a fake AppKit that both windows can reach the minimum width; `attachFloatingBotNativeGlass` takes the runtime loader as a parameter for this (R3, R7) |
| E33 | Rely on `setIgnoreMouseEvents(true)` to silence the focused composer window | AppKit still sends it moves, and Chromium sets the key window's arrow on each one: the resize cursor flickers | The `cover` view, only while the dock is focused and ignores the mouse (R4, R33) |
| E34 | Choose the window for a menu or a dialog from the main document or from thread pop-outs only, or place it in the main window's next frame | The menu opens in the main window behind the panel, or shows late at a wrong place | `focusedFloatingWindow()`, focus on right press, and placement in the same task (R43) |

## Verification

Run each applicable check in Step [S5] using the target repository's test and lint commands (reference fork commands shown as examples). After any check that opens a real window, pass or fail, follow [Clean up after live checks](../SKILL.md#clean-up-after-live-checks).

| Check | Command / Action |
|---|---|
| Geometry, physics, glass & placement unit tests | Run target repo's unit test suite for placement, springs, timeline merging, and timestamps (reference example: `vp test run apps/desktop/src/window/FloatingBotGlass.test.ts apps/web/src/lib/floatingBotSpring.test.ts apps/web/src/components/floatingBot/floatingBotTimeline.test.ts apps/web/src/components/floatingBot/botMessageTimestamp.test.ts`) |
| Format, lint & typecheck | Run target repo's formatter, linter, and typecheck on changed paths (reference example: `vp run check <changed-paths>`) |
| Two-window unit & browser tests | Run target repo's tests for the wrapper (only the conversation window changes level, never by hover; both move, resize, and hide together and reach the minimum width), focus moves between the two windows, right-press focus, menu placement, the dock hit test (rounded corners excluded), and empty-space drags with a late `blur` (reference example: `vp test run apps/desktop/src/window/DesktopWindow.test.ts apps/web/src/components/floatingBot/FloatingBotComposer.browser.test.tsx apps/web/src/components/floatingBot/FloatingBotWorkSidebar.browser.test.tsx`) |
| macOS live desktop pass | Launch Electron desktop app on macOS: verify `n/s/e/w` drags (0 `setOpacity(0)` release flashes, `minFitHeight` holds), short-conversation fit, composer-only collapse/unfold, a restart with the minimum size saved, a steady resize cursor on all edges while the text field has the focus, right-click menus, Space isolation, theme switch transparency, hover outline/drag-bar/cursor/timestamps, under-dock SVG blur, `Cmd+W` close |
| macOS window order (R31, R32) | Overlap the panel with another app's window and focus it: composer window stays at level `3`, conversation window goes `2 → -1`, stays at `-1` on hover and scroll, and goes back to `2` on a press; an incoming message changes neither level nor focus; both windows report equal bounds after every move, resize, and throw |
| macOS press routing (R24, R33) | For a grid of empty points in the box, ask `windowNumberAtPoint:belowWindowWithWindowNumber:` for the window, post an `NSEvent` press and drag to it, and repeat with the renderer blocked for `120 ms` at a time and the press `16–80 ms` after the pointer left the dock |
| Sidebar toggle speed (R34, if a sidebar is present) | Production web build, about `400` bubbles, `120 Hz` display: average `>= 100 fps` from the press until window and sidebar have their final size, also while a reply streams; in browser tests count restyled elements and layout passes instead of time |
| Windows live desktop pass | Launch Electron desktop app on Windows: verify transparent margins (no acrylic slab), global shortcut reveal & focus over another app, shortcut conflict warning toast, swapped-button drag/throw, CSS glass & `72%` hover fill, conversation window behind other apps while inactive, `Ctrl+W` close |
| Accessibility media checks | Verify light + dark under `prefers-reduced-transparency: reduce`, `prefers-contrast: more`, and `prefers-reduced-motion: reduce` |
