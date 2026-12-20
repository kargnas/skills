---
name: design-native-android-sangrak
description: "Design rules for native Android apps following Sangrak's Luma-inspired monochrome design system (solid surfaces, pure-black OLED dark mode, Pretendard typography, 26dp grouped cards, ink check-knob switches, floating capsule tab bar with search, adaptive foldable two-pane layout, action-committed haptics, and per-setting reset with Undo). Covers Jetpack Compose and Android Views/Hybrid apps. Triggers on 안드로이드 앱, Android 앱, Android 디자인, 안드로이드 디자인 가이드, 안드로이드 설정 화면, Compose 화면, Sangrak 스타일, Luma 스타일. Cross-platform Material 3 Expressive or HIG specs go to design-mobile-native; websites and HTML reports go to design-minimal; macOS apps go to design-native-mac-magpie."
---

# Native Android Design (Sangrak)

Rules for native Android apps in Sangrak's Luma-inspired monochrome design language: solid neutral surfaces, pure-black OLED dark mode, Pretendard typography, 26dp grouped cards with inset hairlines, full-row interactive targets, floating capsule tabs with search, foldable two-pane layouts, action-committed haptics, and per-setting reset with Undo. Rules come from production Android app chrome, design decision records, and Robolectric tests, keeping only rules valid for any Android app. Rule IDs (R1–R34) are stable: cite them in plans, reviews, and reports.

## Relation to design-mobile-native and design-minimal

| Sibling skill | Replaced by this skill | Kept |
|---|---|---|
| `design-mobile-native` | Monochrome light + OLED black palette (no Dynamic Color), Pretendard 7-role scale, 26dp cards + 0.75dp dividers, ink check-knob switches, pop-up value menus, 35dp capsule alerts, floating solid bottom tab bar + search circle (no M3 NavigationBar/Rail/FAB), top green toast + bottom ink Undo bar | 48×48dp targets, 200% font scaling, edge-to-edge bars + insets, predictive back (single-pane/root), non-blocking loading/empty/error states, `>= 600dp` breakpoints, no stat tiles or left borders, platform haptics, TalkBack semantics |
| `design-minimal` | Web stack, hover rules, desktop `<kbd>` hints. Websites and HTML reports stop at [S1] and use `design-minimal` | Per-setting reset (`Modified` badge + Undo), immediate apply without Save buttons, inline field errors, scoped loading, anti-slop bans, zero hardcoded strings |
| `design-native-mac-magpie` | macOS rules (`SwiftUI/AppKit`, macOS WebViews) | Sibling structure: lane detection, stable rule IDs, color checker script |

## Procedure

MUST run every step in order.

### Step 1 [S1]: Detect the lane

**Action**: Run from the project root:

```bash
find . -maxdepth 4 -not -path '*/build/*' -not -path '*/.gradle/*' \( -name 'build.gradle*' -o -name 'AndroidManifest.xml' \) -print; grep -rn 'compose\s*=\s*true\|androidx\.compose' . --include='*.gradle*' --include='*.toml' 2>/dev/null | head -n 10
```

Take the first row that matches:

| Output, and the screen being changed | Lane |
|---|---|
| Target screen is a website, web app, or HTML report (even inside a multi-platform repo) | None: STOP and use `design-minimal` |
| Target screen is iOS-only or macOS-only (even inside a multi-platform repo) | None: STOP and use `design-mobile-native` (iOS) or `design-native-mac-magpie` (macOS) |
| Android project changing both Compose and Android Views/XML screens (or hybrid chrome + View body) | Hybrid |
| Android project with Compose enabled, and the target screen is pure Compose | Compose |
| Android project without Compose, or the target screen is Android Views/XML | Views |
| No project yet, and the request names Compose | Compose |
| No project yet, and the request names Views/XML | Views |
| No project yet, and the request names Android with no UI toolkit | Default to `Compose` and state that assumption |

**VERIFY**: The plan or reply names one lane (`Compose`, `Views`, or `Hybrid`), or stops and names the replacement skill.
**IF BLOCKED**: `find` or `grep` is unavailable → inspect the project root and Gradle files directly.

### Step 2 [S2]: Read the lane guide

**Action**: Read the guide(s) for [S1] in full from `guides/` next to this `SKILL.md`:

| Lane | Read |
|---|---|
| Compose | [guides/compose.md](guides/compose.md) |
| Views | [guides/views.md](guides/views.md) |
| Hybrid | Both [guides/compose.md](guides/compose.md) and [guides/views.md](guides/views.md) |

Then write this line in the plan or reply:

```
Checks for S5: {the commands from the guide's Verify section that apply to this task}
```

**VERIFY**: The `Checks for S5:` line is written.

### Step 3 [S3]: Map the task to rules

**Action**: Read every screen or component file the task creates, edits, or reviews. Write one line per touched element (omit untouched elements) with only the rule IDs from [Rules](#rules) its code must satisfy:

```
{element} — {rule IDs that apply, or "none"}
```

**VERIFY**: Every touched element has a line.

### Step 4 [S4]: Build, or write review findings

| Request | Action |
|---|---|
| Build or change UI | Implement every rule ID from [S3] using the lane guide's recipe. Note unrelated rule breaks in the reply; MUST NOT edit untouched files. |
| Review or audit UI | Write findings as `path:line — R<n> — what to change` (or element name for specs), most severe first. Change no files. |

**VERIFY**: Build: each rule ID from [S3] maps to code in the diff (or explains why it cannot be met). Review: every finding cites a rule ID and location.

### Step 5 [S5]: Run the checks

| Request | Action |
|---|---|
| Build or change UI | Run each applicable command from the lane guide's Verify section |
| Review or audit UI | Run no build or test; record those checks as `not run: review only` |

Whenever colors are added or changed, also run `scripts/check-colors.mjs` (in this skill's folder) for both themes:

```bash
node <this-skill-folder>/scripts/check-colors.mjs text <surface> <fg-1> <fg-2> ...            # R4 readable text (>= 4.5:1)
node <this-skill-folder>/scripts/check-colors.mjs ui <surface> <color-1> <color-2> ...        # R4 controls/icons (>= 3.0:1)
node <this-skill-folder>/scripts/check-colors.mjs parity <light-colors.xml> <dark-colors.xml> # R4 light/dark token parity
```

Exit codes: `0` pass, `1` failed check, `2` bad input.
**VERIFY**: Every check has a recorded exit code or observed result.
**IF BLOCKED**: Record `not run: <reason>`. MUST NOT claim it passed.

### Step 6 [S6]: Report

**Action**: End the reply with this four-line block in the reply's language:

```
Lane: {Compose | Views | Hybrid}
Rules applied: {rule IDs}
Checks run: {check → result}
Not run: {check → reason, or "none"}
```

**VERIFY**: All four lines appear at the end of the reply.

## Rules

### Theme, color, and typography

- **R1** MUST: Isolate app chrome from OEM skins and glass effects. Inherit from AOSP `Theme.Material(.Light).NoActionBar` in Views (never `Theme.DeviceDefault`) or define an explicit monochrome theme in Compose (never wallpaper Dynamic Color). Keep chrome opaque/solid (`glass = false, blur = false` in Mochi).
- **R2** MUST: Ship Light (`#F6F7F9` canvas, `#FFFFFF` cards, `#151716` ink accent) and pure-black OLED Dark (`#000000` canvas, `#151515` cards, `#F4F4F4` ink accent) behind a persisted `System / Light / Dark` setting (default `System`). Draw edge-to-edge behind transparent system bars with `isNavigationBarContrastEnforced = false` and bar icon appearance derived from canvas luminance (`> 0.5`).
- **R3** MUST: Restrict chromatic color to semantic states: `destructive` red, `positive` green, and `success` green. Never rely on color alone (pair with text or a glyph). MUST NOT use colored left-border stripes, decorative gradients, or stat/KPI tiles.
- **R4** MUST: Readable text tokens achieve **≥ 4.5:1** WCAG contrast on every surface in both themes (`check-colors.mjs text`). Essential icons, control bounds, and focus rings achieve **≥ 3:1** (`check-colors.mjs ui`). Every light token has a dark counterpart (`check-colors.mjs parity`).
- **R5** MUST: Bundle **Pretendard** (400, 500, 600; map bold/700 to 600 with no synthetic bolding), set `includeFontPadding = false`, and use only this 7-role type scale:

  | Role | Size / Weight | Line height | Use |
  |---|---|---|---|
  | PageTitle | 22sp / 600 | — | Tab screen titles, onboarding headlines |
  | Title | 20sp / 600 | — | Inline sub-screen titles |
  | SectionHeader | 17sp / 600 | — | Group headers outside cards (muted) |
  | Body / NavTitle / Button | 17sp / 400 (500 nav & btn) | — | Row titles, values, switches, menus, buttons, title bar |
  | Field | 16sp / 400 | — | Text inputs |
  | Description / AlertBody / Toast / Bar | 15sp / 400 (500 toast) | 20sp | Intro paragraphs, alert body, toast, Undo bar |
  | Subtitle / Footer / Caption | 13sp / 400 (500 badge) | 18sp | Subtitles, footers, field errors, `Modified` badge |

  Live-updating numbers, timings, and percentages use tabular numerals (`fontFeatureSettings = "tnum"`).
- **R6** MUST: Use `sp` for text/line heights and `dp` for spacing; verify at **200% font scale**. Titles, descriptions, footers, and alert headlines wrap cleanly. Only trailing value readouts ellipsize — after keeping the row title's width and preserving at least one-third of shared horizontal room for the value.

### Grouped cards, rows, and spacing

- **R7** MUST: Group related controls in **26dp-radius solid cards** (`20dp` page side padding, `12dp` top, `24dp` bottom, `24dp` gap between groups). Clip children to card outline. Hide a group (`GONE`) whenever its card has zero visible rows so no blank box paints.
- **R8** MUST: Place section headers above cards (`16dp` side inset, `10dp` below, `isAccessibilityHeading = true`) and footers below (`16dp` side inset, `10dp` above). The card draws `~0.75dp` (≥ 1px) dividers between visible rows (never after the last), starting under text (`16dp` plain, `56dp` after a `28dp` icon) to the card's end edge (mirrored in RTL). Long recycled lists clip top corners on item `0`, bottom corners on item `count - 1`, and suppress trailing dividers.
- **R9** MUST: Rows are **≥ 48dp** tall (`16dp` side padding, `14dp` vertical text padding → `48dp` one-line, `~68dp` with subtitle); every interactive target is **≥ 48×48dp**. On switch, radio, and checkbox rows, the **entire row** is the single click target and single TalkBack node (`Switch`, `RadioButton`, or `CheckBox` semantics); the drawn indicator itself is non-clickable, non-focusable, and ignored by accessibility.
- **R10** MUST: Top-level navigation rows carry a uniform **28dp** leading static icon (`20dp` bold monochrome glyph in `4dp` padding, e.g., Solar Bold; text at `56dp`) and a trailing chevron (`6.67×11.67dp`, `13dp` after values). Never put animated thumbnails or mismatched illustrations in list rows.
- **R11** MUST: Cap single-column focused flows (onboarding, permissions, standalone forms) and their bottom action bars to a centered **560dp** max width on wide screens.
- **R12** MUST: Text fields are standalone **48dp capsule inputs** (`24dp` radius, `17dp` side padding) on the canvas with a `2dp` ink focus border. Show validation errors as a **red caption below the field (or card)** with polite live-region and accessibility error semantics (`isContentInvalid`, `error`), clearing on edit. MUST NOT use `EditText.error` popups.

### Controls, dialogs, and overlays

- **R13** MUST: Switches are **52×30dp** monochrome capsules: ink track when On with an inverted `26dp` check knob; gray track with white knob when Off; disabled tracks lower alpha (`0.35` on / `0.6` off). Sliders span the full card width with a `4dp` continuous track (`splitTrack = false`) and a `28dp` white disc thumb with a subtle shadow, under the title and `tnum` value.
- **R14** MUST: Single-choice rows show trailing value + up/down glyph (`9.33×13dp`) and open an anchored **pop-up menu** (`250dp` min width expanding by measured row width up to window minus `32dp`, `26dp` corners + `1dp` rim, `42dp` rows, `12dp` check slot at `22dp` so all labels start at `44dp`). Tint destructive items red; dismiss on anchor detach or window hide. Inline pickers inside a row use an `18dp` soft pill with primary text ink (never muted gray on gray fill).
- **R15** MUST: Alerts use **35dp corners**, `1dp` rim, `20%` dim scrim, wrapping `17sp/600` title, `15sp` body, and **48dp capsule buttons** (`24dp` radius): 2 buttons split equally (`8dp` gap); 3 buttons stack vertically full-width in `[Positive, Neutral, Negative]` order so Cancel is last. Tint destructive buttons red.
- **R16** MUST: Primary standalone buttons are centered `48dp` ink capsules (`26dp` radius, surface-colored text, `24%` surface ripple, `2dp` focus ring). Secondary standalone buttons match a one-row white capsule. Destructive card actions are red text rows.
- **R17** MUST: Confirm routine success with a **top green capsule toast** (`38dp` tall, white check + `15sp/500` text, centered on title bar, `2.5s`, polite live region, replacing prior toasts). Confirm undoable changes with a **bottom ink capsule Undo bar** (`48dp` tall, `24dp` radius, max `480dp` wide, `6s`, polite live region) above system bars, IME, docked panels, and floating tab bars.
- **R18** MUST: Show states inline without whole-screen blocking spinners: status rows display a `20dp` spinner or `4dp` determinate capsule bar (turning off live-region spam during progress ticks) and become `VISIBLE` *before* setting text; empty states sit inside a card (centered `17sp/500` polite live-region title + optional `15sp` body) distinguishing "nothing yet" from "no match"; errors stay inline with Retry.

### Navigation, search, and adaptive layout

- **R19** MUST: Place 3–4 top-level tabs in a **floating solid bottom capsule tab bar** (`62dp` tall, `21dp` above bottom inset) beside a detached search circle over a bottom edge fade into canvas (`solid = 52dp`, `fade = 55dp`). Pad scrolling content by the `83dp` overlay height with `clipToPadding = false`.
- **R20** MUST: Measure every tab label at the active locale and `fontScale`. Show labels only when every label fits one line inside its tab AND every tab stays **≥ 48dp** wide; otherwise switch to icon-only tabs (`12dp` side margin) with `Role.Tab` and localized `contentDescription`. Never hardcode a language-specific dp cutoff.
- **R21** MUST: Detail screens show a **44dp circular back button** (RTL-mirrored chevron) and centered `17sp/500` title in a floating title bar fading from transparent to canvas over the first `8dp` of scroll. Preserve selected tab, search query, and per-tab scroll offsets across switches, recreation, and fold/unfold.
- **R22** MUST: Directory search matches category, section, title, summary, aliases, and nested controls (disambiguating duplicates as `Parent › Control`), opens the destination, and focuses/scrolls to the target control. Dedicated list pickers pin a single-line capsule search field above the list and group checked items in a top card above unchecked items.
- **R23** MUST: Switch single-pane vs two-pane by available window width (`>= 600dp` two-pane). Start pane width is **`min(availableWidth / 2, 400dp)`** beside a `1dp` divider and flexible detail pane. Mark the open row selected and non-clickable; picking a sibling replaces the detail in place.
- **R24** MUST: In two-pane mode, **hide the start pane's floating tab bar** (and clear its bottom padding and overlay offset) whenever the detail pane docks a bottom panel/keyboard or opens the IME — keeping it visible only while directory search owns the IME. Block auto-focus on restored search panes (`FOCUS_BLOCK_DESCENDANTS` until user touch, key, or a11y action).

### Settings ownership, reset, and logs

- **R25** MUST: Apply setting changes immediately with no Save button (except multi-field forms or destructive limit cuts requiring confirmation). Define each setting once (key, type, default, labels, section, destination) for tabs, search, and deep links.
- **R26** MUST: Give every changeable setting a `48×48dp` ghost **Reset to default** icon button (`36dp` hover/focus circle, `contentDescription` + `tooltipText` = `"Reset <Name> to default"`) and an inline **`Modified` capsule badge** after its title, shown only when non-default. Keep the hidden button `INVISIBLE` (`reserveSlot = true`) beside trailing controls so switch thumbs never shift; use `GONE` (`reserveSlot = false`) on navigation rows so chevrons align. For multi-choice sections, put reset on the section header (`translationZ = 1f`, baseline-preserving margins).
- **R27** MUST: Reset restores only that setting's default immediately with no confirmation, updates dependent rows, moves a11y focus to the control, and shows the **Undo bar** (`R17`) — omitting Undo when external files or non-preference data are affected. Manually picking the default removes the stored override so `Modified` clears.
- **R28** SHOULD: Consolidate all on-device logs into one **Privacy → Logs** section showing recording state (`On` positive green, `Off` or `Always` value gray) at row end, with no duplicate entry points elsewhere. Separate reversible setting resets from destructive data wipes and OS permission changes.

### Motion, live previews, and haptics

- **R29** MUST: Honor `ValueAnimator.areAnimatorsEnabled()` everywhere; never add a duplicate in-app animation switch. Single-pane push/pop uses `300ms` horizontal slide (mirrored in `anim-ldrtl/`); two-pane sibling switch and in-place back use **zero window animation** (no predictive-back window slide carrying the start pane) + `180ms` alpha reveal (`0.4 → 1.0`) on the detail pane only; menus/dialogs use `180ms` enter / `130ms` exit alpha+scale (`0.96 ↔ 1.0`). When animators are off, skip transitions and show static final frames.
- **R30** MUST: Draw behavior previews natively in code (never GIF/video) ONLY on: (1) edit screens where the effect visibly changes live output (looping On/Off scenes restarting on toggle; interactive practice panels with Play/Pause + Replay for timing/haptic/sound; non-looping live appearance/size previews), (2) first-run tutorials using real interactive controls, and (3) permission rows showing the OS prompt/toggle flow. Omit previews on storage/backup/account/privacy-control rows and global master switches.
- **R31** MUST: Emit action-oriented haptics by default (honoring system touch feedback and an app settings-haptics toggle): `TOGGLE_ON`/`TOGGLE_OFF` on API 34+ (`CONFIRM` on API 30–33) for switches; `CONFIRM` for clicks, menu choices, tab switches, search open, resets, and **once on slider commit** (release with changed value, key step, or a11y step). Silent on `ACTION_DOWN`, scroll, cancel, dismiss, disabled controls, drag ticks, and programmatic refreshes. Never use `VIRTUAL_KEY` or buzzy legacy vibrations on app chrome.
- **R32** MUST: Keep every interactive control keyboard- and TalkBack-accessible: visible `2dp` focus ring, unique `contentDescription` on icon buttons, `isAccessibilityHeading` on page/section titles, `labelFor` on input headers, `stateDescription` on sliders/value rows, and polite live regions on transient status, errors, empty states, and toasts.

### Localization and tests

- **R33** MUST: Route every user-visible string (labels, subtitles, plurals, `contentDescription`, `tooltipText`, search aliases, errors) through Android resources (`values/` English default + every supported `values-<lang>/`) with matching placeholders. Zero hardcoded copy.
- **R34** SHOULD: Pin UI invariants with fast JVM tests (Robolectric or Compose UI Test) covering light/dark tokens, `360dp` and two-pane (`600dp`, `704dp`, `840dp`, `1280dp`) widths, `200%` font scale, RTL, animators-off, commit-only haptics, and per-setting reset + Undo.
