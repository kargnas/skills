# Floating Button Guide (any desktop stack)

Look, position, motion, press handling, states, pitfalls, and checks for the round button that a floating panel shrinks into. The values come from the code of the reference app, a fork of T3 Code ("T3").

Three labels tell where a statement comes from:

| Label | Meaning |
|---|---|
| none | T3's code does this |
| **Not in T3** | T3 has no such behavior. It is a product decision: leave it out unless the request asks for it, and never report a value for it as measured |
| **T3 gap** | A weakness found by reading T3's code, not by running it. Build the fix that the text gives |

Coordinates are points with the origin at the top left and `y` pointing down. AppKit's screen coordinates start at the bottom left, so flip `y` before you use the formulas.

## Contents

- [Which button to build](#which-button-to-build)
- [Look](#look)
- [Position](#position)
- [Shrinking and growing](#shrinking-and-growing)
- [Throwing](#throwing)
- [Press, drag, and flight](#press-drag-and-flight)
- [Clicks beside the button](#clicks-beside-the-button)
- [Status and accessible name](#status-and-accessible-name)
- [Displays, Spaces, and memory](#displays-spaces-and-memory)
- [Shortcut, focus, and accessibility](#shortcut-focus-and-accessibility)
- [Not in T3](#not-in-t3)
- [Don't Do](#dont-do)
- [Verification](#verification)

## Which button to build

T3's button is a state of the panel, not a launcher: it shows only after the user throws the panel against a screen edge, and it brings that panel back. A button that is always on screen is **Not in T3**. Take the column that fits and state it in the plan: the panel button when the app has or gets a floating panel, otherwise the standalone button.

| Question | Panel button (T3) | Standalone button (**Not in T3**, starting points) |
|---|---|---|
| Shows when | The panel was thrown to an edge | The product decides |
| OS window | The panel's own windows at full size, never resized (R15) | If it opens a panel in the same place, use the first column and start with the panel shrunk. If it opens something else, give it one window: a `52 × 52` box (button + `6` on each side) plus the shadow margins `24/32/40/32` = `116 × 116` |
| Drag | The panel grows back and follows the cursor | The button follows the cursor with the drag rule of R13. The box is smaller than `64`, so all of it stays on screen |
| Slow release | The panel stays where it was released | The button stays where it was released. If it lies across two displays, move it into the work area that holds most of it |
| Fast release | The panel flies to the edge and shrinks (R14) | The button flies the same way and stays a button. Its box lands on the edge, so the gap is `6` |
| Press on it while it flies | See [Press, drag, and flight](#press-drag-and-flight) | A press that does not move is a click |
| Display changed | See [Displays, Spaces, and memory](#displays-spaces-and-memory) | The same edge of the nearest work area again. Without an edge, clamp the box into that work area |
| Shortcut | Grows the panel back | Runs the click's action, also when the button is on another Space |
| Show and hide | The panel opens and closes with its own motion | No animation |
| Rules | R13–R15, R36–R41 | R1 (window options), R2–R6, R13, R14, R24 (clicks beside it), R36, R38–R41 |

The starting points use T3's formulas, but T3 never ran them. Say so in the report.

A standalone button also needs product decisions that no value here answers. Make each one and state it: what a click opens, when the button shows, where it starts, how the user hides it and gets it back, the icon, and what the dot's states mean. The button can outlive every other window of the app, so keep the app running when the last one closes, and let the Dock or taskbar icon still open the click's target.

## Look

(R36)

| Part | Value |
|---|---|
| Shape | Circle, `40 × 40`, radius `20` |
| Surface | The dock island's surface, native or CSS: see the "Composer / dock island" row in [stack-agnostic.md](stack-agnostic.md#typography-radii--surfaces-r3-r5-r6-r19). With native glass: tint and inner glow only, no CSS blur, border, or shadow. Without it: tint, blur, one even `1 px` border, and the drop shadow |
| Native glass | One glass view in the window that draws the button (the conversation window for a panel button), allocated with the fixed parts. Every frame it gets the button's current scaled rect, its opacity, and the radius `min(20, width / 2, height / 2)` |
| Reduce Transparency, Increase Contrast | The opaque surface of the same row: fill, `1 px` border, and drop shadow; the native glass is hidden (R6) |
| Icon | `18 × 18`, centered, foreground color |
| Status dot | `6 × 6` circle, `8` from the top and the right of the button, drawn above the icon. It covers a `3 × 3` corner of the icon's box |
| Hover | The pointing-hand cursor only |
| Around it | No hover outline, drag bar, resize handles, or hover backdrop. Remove them when the shrinking starts, not when it ends |
| Keyboard focus | The platform's own focus ring, only for keyboard focus. T3 insets it by `2` |

## Position

(R39)

- The **box** is what the panel's visible parts fill. The **window** is the box plus the transparent shadow margins (`top 24, right 32, bottom 40, left 32`). The **work area** is the display without the menu bar, Dock, or taskbar.
- Grow each work area by the shadow margins and clamp the window inside the result. The box can then touch every edge of the work area while the margins hang over it.
- The landing reports one edge per axis: `x` is `left`, `right`, or none, and `y` is `top`, `bottom`, or none. The button's center in the box follows from it:

  ```
  center.x = left: 26 | right: box.width  - 26 | none: box.width  / 2     (26 = 6 gap + 20 radius)
  center.y = top:  26 | bottom: box.height - 26 | none: box.height / 2
  ```
- Two edges put the button in the corner, `6` from both.

## Shrinking and growing

(R15, R37)

One spring value `p` drives everything: `0` is the panel, `1` is the button. The spring is critically damped with response `0.30 s` (the integrator is in [Motion & Spring Physics](stack-agnostic.md#motion--spring-physics)).

| Element | Scale | Opacity |
|---|---|---|
| Panel (the parts of both windows) | `1 - 0.9 * p` | `max(0, 1 - p / 0.7)` |
| Button, with `in = max(0, (p - 0.35) / 0.65)` | `0.6 + 0.4 * in` | `in` |

- Scale both around the button's center, so the panel shrinks into the button's place.
- Timeline, computed with these formulas: the button starts to show at `0.07 s`, the panel is gone at `0.12 s`, `p` passes `0.95` at `0.23 s`, and the spring stops at `0.57 s`.
- **A press or a landing in the middle changes only the target.** Keep the current `p` and its velocity, so the motion turns around without a jump. No lock, no queue, no restart from an end.
- Keep both sides in the view tree while `p` moves, and make the leaving side ignore clicks and keys. When `p` rests at `1`, remove the panel's views. Keep the draft and the reading place of the feed outside those views (R20), so both survive.
- While `p` moves, the window takes the mouse everywhere. When it rests, only the button does.
- The panel flies whole and starts to shrink after it landed. A box that was cropped to a short conversation (R9) is whole from the first step of the flight.
- Closing from the button state plays the panel's normal close motion on whatever is shown, so the button fades with it.
- Stop the frame loop when the spring rests. With Reduce Motion, set `p` to the target at once.
- In SwiftUI, `.spring(response: 0.30, dampingFraction: 1.0)` has the same parameters, and a new target keeps the velocity. (Platform API, not used by T3.)

## Throwing

(R14)

1. **Release speed.** Every `8 ms`, sample the cursor in screen coordinates, only while the primary button is down, and keep `250 ms`. Walk back over the last steps shorter than `2 pt`; they are jitter. If the last real step is older than `40 ms`, the speed is `0`: the user put the panel down. The speed is the average over the `50 ms` before the last sample, and `0` when the samples span less than `24 ms`. When the cursor touches the outer edge of the screens (a point `1 pt` beside it lies on no display; use the full display, not the work area), allow `150 ms` and measure the `50 ms` before the last real step, because the edge stops the cursor while the hand still moves. A throw needs `hypot(vx, vy) >= 1400 pt/s`.
2. **Edge.** Clamp the window into the grown work areas, then step along the direction of the release by `2 pt` until clamping moves it. That axis has its edge. If the other axis has `>= 1400 pt/s` too, slide on along the edge into the corner. To **clamp** with several displays: limit `x` to the span from the leftmost to the rightmost area, then limit `y` to the span of the areas that the window overlaps at that `x`. So seams do not stop a throw.
3. **Path of an axis that flies to an edge** at `to`, from `from` with speed `v0`:
   - Keep `v0` until `to` (`coast = distance / |v0|`).
   - Overshoot on a quarter sine: `ω_out = max(2π / 0.55, |v0| / sqrt(maxPeak² - u0²))`, `maxPeak = 1.5 × window extent`, `u0 = 0`, or `from - to` when the window is already past the edge.
   - Return from the peak: `x(τ) = to + peak * (1 + ω * τ) * e^(-ω * τ)`, `ω = 2π / 0.35`. It never swings back.
4. **Path of an axis without an edge**: drift to `from + v0 / 5` with the decay `e^(-5t)`. If that place lies outside the work area, the axis flies to that edge as in 3, and the button lands in the corner.
5. **Path of an axis that must land against its movement**: a critically damped spring to `to`, response `0.35 s`, starting with `v0`. This happens when the window hangs over an edge, moves back in, and the drift of 4 would still end outside.
6. **Landing**: both axes within `1 pt` and `12 pt/s`. The whole box is then inside the work area. Round coordinates and add `0`, because native calls reject `-0`.

Check values, computed with T3's functions for a window `444` wide that starts `600` from its landing place: `1400 pt/s` → overshoot `123`, landed after `0.97 s`; `3000` → `263`, `0.79 s`; `6000` → `525`, `0.73 s`. For a window `116` wide: `123`, `0.97 s`; `174`, `0.72 s`; `174`, `0.57 s`.

**T3 gap**: the clamp of step 2 lets a window rest across a seam. Where one display ends and the other goes on, part of it is then on no display. With T3's functions, a `116` window thrown up beside a lower neighbor landed with `26` of the button's `40` outside. Clamp the landing place once more, into the one work area that holds most of the box, and let an axis that this moves fly there as in 3 or 5.

Move the window every `8 ms` from the elapsed time, not by a fixed step per tick. While it flies, stop the automatic height fit (R9). With Reduce Motion, place it on the landing point at once.

## Press, drag, and flight

(R38)

| Event | Result |
|---|---|
| Press and release within `3 pt` | The panel grows back in place, on release |
| The press moves `3 pt` or more | The panel starts to grow back and follows the cursor at the same time. The release can throw it again |
| Keyboard or assistive activation | Same as a click. A mouse click also fires the control's own action, so the open function must be safe to run twice |
| Right press | Nothing: no menu. **Not in T3** |
| Press on the flying panel without moving it | The flight goes on, and the release is not a click |
| Drag of the flying panel | The flight stops at its next step, and the panel follows the cursor |
| The landing is reported while the page still holds the old drag | Apply it after the drag ended. A new press before that discards it, and the panel stays whole |
| The drag is cancelled while the primary button is still down (panel closed, capture lost) | No throw |

- Give the flight a generation number. Every step compares it, so a new drag or a close stops the flight at once, also when its timer still has one step queued.
- Hold the pointer capture on a view that outlives the button. The button leaves the view tree while the panel grows.
- Follow the cursor in screen coordinates. Coordinates inside the window change as the window moves. Take the distance between cursor and window when the press becomes a drag, not at the press, so a window that flew in between does not jump.
- **T3 gap**: a press that catches the flying panel and moves only after the landing drags the button, because the panel shrank under the held press. Grow the panel back at the start of every drag, not only of one that began on the button.
- A slow release leaves the panel where it is. Snapping to the nearest edge is **Not in T3**.

## Clicks beside the button

(R15, R24)

- The rest rect that takes the mouse is the button's own rect, not the panel's box. Everything else in the full-size window passes clicks to the app behind.
- `16 pt` around the rect, the window already takes the mouse, so an approaching pointer does not lose its first press. A click in that zone does nothing, nor does one beside the circle in the corners of its rect.
- Poll the pointer every `16 ms` only while it is inside the window and the window ignores the mouse. When the pointer leaves the window, let the window take the mouse again and stop polling: its next move event starts the check. A button that is on screen all day then costs nothing while the pointer is elsewhere.
- The composer window takes no mouse at all while the panel is a button.
- The pointing hand must also show while another app has the focus. On macOS this needs the background cursor of R4.

## Status and accessible name

(R40)

The dot shows the one current state of the conversation, or of what a standalone button opens. It does not move, blink, or count.

| Meaning | T3 states | Color role |
|---|---|---|
| Not reachable | `offline` | Muted foreground, `50%` |
| Waiting for a connection or an approval | `connecting`, `reconnecting`, `waiting`, `approval` | Warning |
| Working | `working`, `preparing` | Info |
| Needs an answer from the user | `input`, `action`, `request` | Primary |
| Failed or limited | `failed`, `limited` | Error |
| Ready | all others | Success |

- **T3 gap**: the dot is hidden from assistive technology and the button is always named "Open floating bot", so a VoiceOver user does not learn the state. Put it into the accessible name ("Open chat, working") and update it when the state changes. Color alone also carries the state for a user who cannot tell the colors apart. When macOS asks to differentiate without color, show the same name as a tooltip.
- A new message neither opens the panel nor changes the button beyond this dot.

## Displays, Spaces, and memory

(R39)

| Case | T3 |
|---|---|
| Other apps | The button stays above them. The dimmed, sent-back state of R32 never applies to it |
| Spaces | It stays on the Space where the panel was shown (R4). It does not follow the user |
| Windows virtual desktops | T3 does not detect them: the shortcut treats the panel as if it were on the current desktop |
| Full-screen app | It can show over one when the user opens the panel there. It does not appear there by itself |
| Position memory | One offset per display ID, from the work area's origin, in memory only. After a restart the panel opens at its default place |
| Closed and opened again | The whole panel, never the button |
| Display removed, or its size or work area changed | If less than a `64 pt` strip of the panel's box is left on any display, or the box is larger than its display, move it into the nearest work area |
| Display removed during a flight | Stop the flight and show the whole panel on the nearest display |
| Size or work area changed during a drag or a flight | Ignored until it ends |

**T3 gap**: the display check tests the panel's box. While the panel is a button, most of that box is empty, so a display that gets smaller can leave the button alone outside the screen. While shrunk, test the button's rect, and land the box again on the same edge.

## Shortcut, focus, and accessibility

(R41)

| Input | Result while the panel is a button |
|---|---|
| Global shortcut (T3 default: Option/Alt + `` ` ``) | The panel grows back and takes the keyboard. It does not close, although it counts as open |
| Global shortcut on another Space | The panel comes to the current Space, whole |
| Global shortcut while the app's main window has the focus | T3 opens or closes the chat pane inside that window and leaves the button alone. In an app without such a pane, treat it like the first row |
| `Escape`, `Cmd+W` / `Ctrl+W` while a panel window has the focus | Closes the panel. An `Escape` that ends a Korean, Japanese, or Chinese composition does not |
| Height and sidebar toggles | Refused: a resized box would move the button off its edge |

- After the panel starts to grow back, focus the text field after `32 ms`, only if the panel has the focus. That sets the field inside its window. Give the composer window the keyboard as well (R42).
- **T3 gap**: shrinking leaves the keyboard focus in the composer window while the button lies in the conversation window, so Tab should not reach the button. When a panel that has the focus shrinks, move the focus to the button if its window can take it. Keep the global shortcut as the way that always works.
- Reduce Motion, Reduce Transparency, and Increase Contrast: see [Look](#look), [Shrinking and growing](#shrinking-and-growing), and [Throwing](#throwing).

## Not in T3

Hover or press effects beyond the cursor, tooltip (except the one in [Status and accessible name](#status-and-accessible-name)), context menu, unread badge or count, animated dot, progress ring, snapping on a slow release, hiding part of the button behind the edge, fading when idle, moving the button without opening the panel, a saved position, size options, more than one button.

## Don't Do

This is the full list for the button. `P` numbers are shared with [stack-agnostic.md](stack-agnostic.md#dont-do-battle-tested-pitfalls), so they have gaps here.

| # | Don't Do | What Breaks | Do Instead |
|---|---|---|---|
| P12 | Resize the OS windows down to `40 × 40` when stashing | The web engine shows the old frame pinned to the top left for a moment, and the panel's minimum size forbids it | Keep the full window size, shrink the content, and let only the button take the mouse (R15) |
| P25 | Measure the release speed over `80 ms` or more, or include samples without the button held | The window reaches back into the fast middle of a normal move, and a `300 pt` placement in `200 ms` becomes a throw | Average the last `50 ms` with the button held (R14) |
| P46 | Read a cursor that the screen edge stopped as a resting hand | A throw against a near edge has the speed `0` and does nothing | Allow `150 ms` at the outer edge and measure up to the step where it stopped (R14) |
| P47 | Fly for a fixed time | A long, slow throw has to speed up after the release | Start with the release speed and let the distance set the time (R14) |
| P48 | End every throw at the first edge it meets | A panel that already touches the top does not move when it is thrown left along the top | Slide on when the speed along the edge is `1400 pt/s` or more (R14) |
| P49 | Capture the pointer on the button | The button leaves the view tree as the panel grows, the capture ends, and the drag stops | Capture on a parent (R38) |
| P50 | Apply the landing as soon as the native side reports it | The native side can see the release before the page does, and the panel shrinks under a drag that the page still holds | Keep the landing until the drag ended; discard it on a new press (R38) |
| P51 | Turn every end of a drag into a throw | Closing the panel or losing the capture during a fast drag throws it | No throw while the primary button is still down (R38) |
| P52 | Change the box's size while the panel is a button | The button's place follows from the box, so it leaves the edge | Refuse height and sidebar toggles; hold the height fit (R39) |
| P53 | Treat the shrunk panel as an open one in the shortcut | The shortcut only moves the focus, or closes a panel that the user wants back | Grow back first, then focus (R41) |

## Verification

For a standalone button, read "the panel grows back" as "the click's action runs", and skip the parts about shrinking. After any check that opens a real window, pass or fail, follow [Clean up after live checks](../SKILL.md#clean-up-after-live-checks).

1. **Look**: light and dark, on a white and a black window behind, with and without native glass, and with Reduce Transparency and Increase Contrast. One border per circle, the icon centered, the dot readable.
2. **Position**: all four edges and four corners. The gap to the work area is `6 pt`, above the Dock or taskbar and below the menu bar.
3. **Motion**: record the screen while the panel shrinks and grows. Click the button before the shrinking ended, then throw again: no jump and no restart. With Reduce Motion there is no in-between frame.
4. **Throw**: a slow placement and a rest of more than `40 ms` stay in place; a flick lands on the edge; a diagonal flick lands in the corner; a flick along an edge that the panel touches moves it; a flick with the cursor stopped by the edge still throws. Compare unit tests with the check values in [Throwing](#throwing).
5. **Press**: click, click with `2 pt` of movement, drag out of the button, drag during the flight, close during a fast drag. Activate the button with the keyboard and with a screen reader.
6. **Clicks beside it**: click the app behind at `20 pt` and `100 pt` from the button, inside the area of the hidden panel (for a standalone button, at `20 pt`, inside its window). The app gets every click.
7. **Displays**: throw across a seam and along a seam between displays of different heights, unplug the display while the panel is a button and while it flies, change the resolution. The button or the panel stays reachable.
8. **Shortcut**: press it while the panel is a button on the same Space, on another Space, and over a full-screen app.
9. **Status**: go through every meaning in the status table and read the accessible name each time.

Checks that need a second display, a real trackpad, or the other OS are `not run: <reason>` when that hardware is missing. T3's own tests used scripted cursors for the throws.
