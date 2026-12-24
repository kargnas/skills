# Floating Button: Electron + React

The T3 Code fork's implementation of the button in [floating-button.md](floating-button.md), which owns the sizes, formulas, states, and the labels **Not in T3** and **T3 gap**. The windows, the IPC surface, the native glass, and the frame loop are in [electron-react.md](electron-react.md). File paths are examples from T3; adapt them.

## Contents

- [Where the code is](#where-the-code-is)
- [State](#state)
- [Button element](#button-element)
- [Shrinking and growing](#shrinking-and-growing)
- [Press and drag](#press-and-drag)
- [Release and flight in the main process](#release-and-flight-in-the-main-process)
- [Mouse area](#mouse-area)
- [Shortcut and focus](#shortcut-and-focus)
- [Button without a panel](#button-without-a-panel)
- [Don't Do](#dont-do)
- [Verification](#verification)

## Where the code is

| Part | File | Names |
|---|---|---|
| Landed edges, shortcut target | `packages/contracts/src/ipc.ts` | `FloatingBotStash`, `BotShortcutTarget` |
| Release speed, flight, work areas, display check | `apps/desktop/src/window/FloatingBotGlass.ts` | `computeFloatingBotReleaseVelocity`, `isCursorOnScreenEdge`, `planFloatingBotThrow`, `floatingBotThrowBoxAt`, `floatingBotPlacementArea`, `recoverFloatingBotBoundsForDisplays` |
| Running a flight, position memory, hover watch | `apps/desktop/src/window/DesktopWindow.ts` | `releaseFloatingBotGesture`, `startFloatingBotFlight`, `stopFloatingBotGesture`, `rememberFloatingBotOffset`, `startFloatingBotHoverWatch` |
| Button state | `apps/web/src/floatingBotStore.ts` | `stash`, `stashFloatingBot`, `unstashFloatingBot` |
| Motion | `apps/web/src/lib/floatingBotSpring.ts` | `stepSpring`, `computeFloatingBotStashVisuals` |
| Button, press handling, frame loop | `apps/web/src/components/FloatingBotHost.tsx` | `FloatingBotStashButton`, `stashButtonCenter`, `startPanelDrag`, `handlePanelDragMove`, `handleStackPointerUp`, `clearActiveGesture` |
| Dot color | `apps/web/src/components/floatingBot/FloatingBotDock.tsx` | `resolveStatusDotClass` |
| Surface | `apps/web/src/index.css` | `.floating-bot-glass-island` |

## State

(R15, R37)

```ts
interface FloatingBotStash {
  readonly x: "left" | "right" | null; // null: centered on that axis
  readonly y: "top" | "bottom" | null;
}

const stash = useFloatingBotStore((state) => state.stash);  // what the user wants
const [stashView, setStashView] = useState<FloatingBotStash | null>(null); // where the spring last rested
const buttonStash = stash ?? stashView;                     // button mounted: shrunk, or still growing
const panelMounted = stash === null || stashView === null;  // panel mounted: whole, or still shrinking
```

- `stashFloatingBot` does nothing while the panel is closed. `unstashFloatingBot` sets `stash` to `null` only when it is set, so a click may call it twice. Closing keeps `stash` until the close motion ended, so the button fades out as a button.
- `setFloatingBotExpanded` and `setFloatingBotWorkOpen` return early while `stash !== null` (R39).
- `holdsWholeBox` includes `buttonStash !== null`, so the page reports `fitHeight: null` until the panel is whole again (R9).

## Button element

(R36, R40)

```tsx
const offset = "26px"; // 6px edge gap + 20px radius
const center = {
  x: stash.x === "left" ? offset : stash.x === "right" ? `calc(100% - ${offset})` : "50%",
  y: stash.y === "top" ? offset : stash.y === "bottom" ? `calc(100% - ${offset})` : "50%",
};

<div className="pointer-events-none absolute" style={{ inset: PANEL_PADDING }}>
  <button
    ref={stashButtonRef}
    type="button"
    aria-label={openLabelWithStatus}         // T3 gap: T3 always says "Open floating bot"
    inert={stash === null || undefined}      // the panel is growing back
    data-floating-glass-rect="pending"       // fixed-chrome glass
    data-floating-glass-radius={20}
    onClick={unstashFloatingBot}             // keyboard and assistive technology
    className="floating-bot-glass-island pointer-events-auto absolute flex cursor-pointer items-center justify-center rounded-full"
    style={{ left: `calc(${center.x} - 20px)`, top: `calc(${center.y} - 20px)`, width: 40, height: 40 }}
  >
    <BotIcon aria-hidden className="size-4.5" />
    <span aria-hidden className={cn("absolute top-2 right-2 size-1.5 rounded-full", dotClass)} />
  </button>
</div>
```

`PANEL_PADDING` is the shadow margin `24px 32px 40px 32px`, so the wrapper is the box. Leave out the outline, the drag bar, and the resize handles while `buttonStash !== null`.

## Shrinking and growing

(R37)

- An effect on `stash` sets `stashSpring.target = stash === null ? 0 : 1` and starts the shared `requestAnimationFrame` loop. It never touches `x` or `v`.
- Each frame calls `stepSpring(stashSpring, dt, 1.0, 0.3)` with `dt` from the frame timestamps (`1 / 120` for the first frame, at most `0.05`), then writes `transform` and `opacity` to the elements directly, without a React render:

```ts
const visuals = computeFloatingBotStashVisuals(stashSpring.x);
for (const panel of [historyPanel, dockPanel]) {        // same transformOrigin: the button's center
  panel.style.transform = `scale(${visuals.panelScale})`;
  panel.style.opacity = `${visuals.panelOpacity}`;
}
button.style.transform = `scale(${visuals.buttonScale})`;
button.style.opacity = `${visuals.buttonOpacity}`;
```

- The glass frame of the same tick carries the button's `getBoundingClientRect()` and `buttonOpacity` in `rects`. `backdrop` is `null` as soon as `stashSpring.x > 0`, and `historyBehind` is `false` while `stash` is set.
- When the spring rests, set `stashView` to `stash` (at `1`) or `null` (at `0`) and end the loop.

## Press and drag

(R38)

```ts
function onStackPointerDown(event) {
  if (stashButtonRef.current?.contains(event.target)) {
    if (event.button === 0) startPanelDrag(event, true); // onStashButton
    return;
  }
  // presses on the panel: see electron-react.md
}

function startPanelDrag(event, onStashButton) {
  event.preventDefault();
  landedStashRef.current = null;                          // a press that catches the panel keeps it whole
  session.current = { id: event.pointerId, x: event.clientX, y: event.clientY, onStashButton, dragging: false };
  event.currentTarget.setPointerCapture(event.pointerId); // the stack, which outlives the button
}

function onStackPointerMove(event) {
  const s = session.current;
  if (!s || s.id !== event.pointerId || s.dragging) return;
  if (Math.hypot(event.clientX - s.x, event.clientY - s.y) < 3) return;
  s.dragging = true;
  gestureRef.current = "move";
  bridge.setFloatingBotGesture("move");                   // main follows the cursor from here
  unstashFloatingBot();                                   // T3 gap: T3 calls it only for s.onStashButton
}
```

A press that catches the flying panel has `onStashButton: false`. If the landing arrives before the press moves, `gestureRef` is still `null`, so the panel shrinks. The call at the start of every drag grows it back; it does nothing when `stash` is `null`.

On `pointerup`, release the capture. End the gesture if it was a drag; otherwise call `unstashFloatingBot()` when the press began on the button.

The landing arrives over IPC and can beat the page's own `pointerup`:

```ts
bridge.onFloatingBotStash((edges) => {
  if (gestureRef.current === null) stashFloatingBot(edges);
  else landedStashRef.current = edges; // clearActiveGesture() applies it after the drag
});
```

## Release and flight in the main process

(R14, R39)

- The `120 Hz` gesture loop collects the samples. A move ends through the page (`setFloatingBotGesture(null)`) or through the main process seeing the button up; both call one release function. When the page ends the move while `isPrimaryMouseButtonDown()` is still true, stop it without a throw.
- `planFloatingBotThrow` returns the whole flight (one path per axis, landing box, edges, duration) or `null`. The loop only evaluates it:

```ts
function startFlight(flight) {
  const generation = ++flightGeneration;   // stopGesture() raises it too
  placement.holdForThrow();                // no height fit until the page reports the button
  const startedAt = performance.now();
  const reduced = systemPreferences.getAnimationSettings().prefersReducedMotion;
  every(8, () => {
    if (generation !== flightGeneration || panel.isDestroyed()) return false;
    const elapsed = reduced ? flight.seconds : (performance.now() - startedAt) / 1000;
    const landed = placement.place(panel, floatingBotThrowBoxAt(flight, elapsed), 0); // 0: no top crop
    if (elapsed < flight.seconds) return true;
    rememberOffset(screen.getDisplayMatching(landed), landed);
    owner.send("floating-bot-stash", flight.stash);
    return false;
  });
}
```

- `rememberOffset` stores `{ x, y }` from the grown work area's origin in a `Map` keyed by `display.id`. It lives as long as the process.
- `display-removed` during a flight: stop it and place the whole panel on `getDisplayMatching(box)`. `display-metrics-changed` during a drag or a flight: return.
- **T3 gap**: `recoverFloatingBotBoundsForDisplays` tests the box. The main process already has what the fix needs: `interactiveRect` of the last frame is the button's rect while `stash` is set, and the edges are in the flight that landed. Test that rect, and put the box into the nearest work area on the same edges.
- **T3 gap**: `planFloatingBotThrow` can land across a seam, see [Throwing](floating-button.md#throwing). Clamp `to` into the area that holds most of the box, and plan the moved axis again.

## Mouse area

(R15)

- While `stash` is set, send the button's `getBoundingClientRect()` as `interactiveRect`. The page's margin mode, the `16 ms` hover watch, and the `16 px` pad of [electron-react.md](electron-react.md#3-gesture-loop-hover-watch--shortcut-routing-r4-r7-r13r15-r24) then work without a special case. `floatingBotFrameFitsWindow` would refuse a frame with this rect, but it runs only while a height change is bridged, and R39 refuses those here.
- `dockRect` is `null`, so the composer window ignores the mouse.
- Set the mouse mode of the conversation window to `"capture"` while the spring moves.

## Shortcut and focus

(R41)

```ts
bridge.onBotShortcut((target) => {
  if (target === "pane") return toggleBotPane(router); // T3's main window has a chat pane; leave this out without one
  const { open, stash } = store.getState();
  if (open && (stash !== null || target === "floating-elsewhere" || !panelHasFocus())) {
    unstashFloatingBot();
    return bridge.showFloatingBot();      // current Space, on top, keyboard to the composer window
  }
  return toggleFloatingBot();
});
```

- The page owns this decision, because only the page knows `stash`. The main process reports the case and shows nothing by itself.
- After `stash` becomes `null`, a `32 ms` timer focuses the editor if a panel window has the focus. When a click grew the panel back, `giveDockKeys()` on `pointerup` makes the composer window the key window again if it had the keyboard before ([electron-react.md](electron-react.md), R42).
- **T3 gap**: to reach the button with the keyboard, call `popout.focus()` on the conversation window in the main process after the landing, then `stashButtonRef.current?.focus()`. Do both only if a panel window has the focus.
- Accelerator: ``Alt+` `` in Electron syntax.

## Button without a panel

**Not in T3.** Use one `BrowserWindow` with the options of [electron-react.md](electron-react.md#1-pre-warmed-browserwindow-options-r1-r5), content `116 × 116`, and the same `did-create-window` hardening. Keep `insets` at `24/32/40/32` and let the page report the button's rect as `interactiveRect`. The native glass needs one entry in `rects`; `feedRects`, `feedMask`, `backdrop`, and `dockRect` stay empty. A landing only sets the window's position; there is no shrinking spring and no `stash`. A press that does not move, and the shortcut, send one "open" message to the main process. Its product decisions are in [Which button to build](floating-button.md#which-button-to-build).

## Don't Do

`E` numbers continue the list in [electron-react.md](electron-react.md#dont-do-electron--react--os-pitfalls).

| # | Don't Do | What Breaks | Do Instead |
|---|---|---|---|
| E17 | Resize the OS windows to `40 × 40` on stash, or measure the release speed over `80 ms` or more | Chromium shows the old frame pinned to the top left, and the minimum size forbids it; normal `200 ms` drags throw | Keep the window size and send the button as `interactiveRect`; average the last `50 ms` with the button held (R14, R15) |
| E35 | Call `setPointerCapture` on the button | React unmounts the button during the drag, `lostpointercapture` ends the move | Capture on the stack element (R38) |
| E36 | Rely on interrupting the timer or fiber to stop a flight | One queued step still moves the window after the new drag started | Compare a generation number in every step (R38) |
| E37 | Handle only `pointerup`, or only `onClick` | Without `onClick`, Enter, Space, and VoiceOver do nothing. The stack captures the press, so do not count on a `click` at the button | Use both with a function that is safe to run twice (R38) |
| E38 | Let the main process show the panel on the shortcut | It cannot know about `stash`, so it moves the button to the current Space instead of opening the panel | Send the case to the page (R41) |

## Verification

After any check that opens a real window, pass or fail, follow [Clean up after live checks](../SKILL.md#clean-up-after-live-checks).

| Check | Command / Action |
|---|---|
| Flight and release speed | Unit tests over the pure functions (T3: `vp test run apps/desktop/src/window/FloatingBotGlass.test.ts`): slow placement, resting hand, cursor stopped by the edge, all edges and corners, a throw along an edge, a start partly off screen, a seam between displays. Add the check values of [floating-button.md](floating-button.md#throwing) |
| Button in the page | T3 has no automated test for it. Test with a fake bridge: a landing during a held drag, click, `2 px` and `4 px` of movement, Enter, a second landing before the spring rests, height and sidebar toggles refused |
| Real window | Run the desktop app and go through the list in [floating-button.md](floating-button.md#verification). Post presses to the window that the OS names for the point (E22) |
