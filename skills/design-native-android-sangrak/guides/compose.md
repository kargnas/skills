# Jetpack Compose lane

For native Android apps whose screens are built with Jetpack Compose (Kotlin, Compose BOM / Material 3 / Foundation, minSdk 30+). Values and behaviors follow Sangrak's Luma-inspired monochrome design system (`SettingsColors`, `SettingsStyles`, `SettingsComponents`, `SettingsOverlays`, `MochiSettings`, `SettingReset`, `SettingsHaptics`). Light-mode muted, section, value, footer, destructive, unselected-tab, and toast tokens are contrast-hardened so every readable text pair passes WCAG 4.5:1 (`scripts/check-colors.mjs`); footnotes note the original Luma-measured values.

## Contents

- [Color tokens](#color-tokens)
- [Theme and typography](#theme-and-typography)
- [Layout and grouped cards](#layout-and-grouped-cards)
- [Controls and rows](#controls-and-rows)
- [Menus, alerts, toast, and Undo bar](#menus-alerts-toast-and-undo-bar)
- [Floating tab bar, title bar, and two-pane layout](#floating-tab-bar-title-bar-and-two-pane-layout)
- [Per-setting reset and Modified badge](#per-setting-reset-and-modified-badge)
- [Motion, previews, and haptics](#motion-previews-and-haptics)
- [Verify](#verify)

## Color tokens

Declare one `CompositionLocal` monochrome palette (never `dynamicLightColorScheme` or `dynamicDarkColorScheme`, R1–R2). Every light token has an explicit dark counterpart (R4).

| Token | Light | Dark | Use |
|---|---|---|---|
| `background` | `#F6F7F9` | `#000000` | Page canvas, floating edge fade |
| `surface` | `#FFFFFF` | `#151515` | 26dp cards, capsule fields, secondary buttons, ink-button label |
| `inset` | `#EEEFF1` | `#262626` | `Modified` badge fill, progress bar track, preview canvas, avatar disc |
| `text` | `#151716` | `#FFFFFF` | Primary text, row titles, leading icons (`18.0:1` light / `18.3:1` dark on surface) |
| `muted` | `#6B6C6E` | `#CCCCCC` | Descriptions, subtitles, `Modified` badge ink (`4.57–5.26:1` light on inset/bg/surface; raw Luma: `#737373`) |
| `line` | `#F0F0F0` | `#252525` | Card row hairlines (`0.75dp`), two-pane `1dp` divider |
| `accent` | `#151716` | `#F4F4F4` | Primary capsule fill, switch-on track, slider fill, radio/checkbox fill, Undo bar fill, focus ring |
| `soft` | `#F0F1F3` | `#1F1F1F` | Compact select box fill, hover/focus row tint |
| `onSoft` | `#151716` | `#FFFFFF` | Text inside compact select box (never muted ink on soft fill, R14) |
| `selected` | `#EAEAEA` | `#2C2C2C` | Active destination row in two-pane start list |
| `disabled` | `#C5C5C6` | `#5C5C5E` | Disabled control text and disabled primary button fill |
| `sectionText` | `#6B6C6E` | `#A7A8A7` | Section headers outside cards (`4.90:1` light / `8.80:1` dark on bg; raw Luma: `#9C9D9F`) |
| `valueText` | `#707173` | `#B0B0B0` | Trailing values, empty-state text, reset icon tint (`4.89:1` light / `8.42:1` dark on surface; raw Luma: `#A2A3A2`) |
| `footerText` | `#6B6C6E` | `#8E8E93` | Group footers below cards (`4.90:1` light / `6.44:1` dark on bg; raw Luma: `#9B9C9E`) |
| `glyph` | `#C4C4C4` | `#6C6C70` | Decorative chevrons, up/down glyphs, unfocused option outlines |
| `placeholder` | `#767676` | `#8E8E93` | Field placeholder hints (`4.54:1` light / `5.60:1` dark on surface; raw Luma: `#C5C5C6` / `#6C6C70`) |
| `destructive` | `#A82221` | `#FF7E76` | Errors, destructive rows/menus/alert buttons (`4.62–7.20:1` light / `4.60–8.50:1` dark across alertButton/alertSurface/bg/surface; raw Luma: `#D24241` / `#FF6961`) |
| `success` | `#1E7B34` | `#1F7A33` | Top toast capsule fill with `#FFFFFF` text (`5.33:1` light / `5.40:1` dark; raw Luma: `#66BD48` / `#2F9B20`) |
| `positive` | `#1E7B34` | `#7BD88F` | Active `On` status text, permission granted check (`5.33:1` light / `10.49:1` dark on surface) |
| `positiveSoft` | `#E2F3E5` | `#1C3523` | Active preview pill fill, granted badge disc (`4.62:1` light / `7.62:1` dark with `positive`) |
| `switchOn` / `switchOff` | `#151716` / `#E5E5EA` | `#F4F4F4` / `#39393D` | Switch track On / Off |
| `switchKnobOn` / `switchKnobOff` | `#FFFFFF` / `#FFFFFF` | `#151515` / `#FFFFFF` | Switch knob (Off knob stays white in both themes) |
| `switchCheck` | `#151716` | `#F4F4F4` | Check stroke inside On knob |
| `radioRing` | `#E5E5E5` | `#404040` | Unchecked radio/checkbox `2dp` stroke |
| `menuSurface` / `menuRim` | `#FAFAFA` / `#FFFFFF` | `#1F1F1F` / `#4A4A4A` | Anchored pop-up menu fill and `1dp` rim |
| `alertSurface` / `alertButton` / `alertMessage` | `#EEEEEE` / `#CFCFCF` / `#626262` | `#222222` / `#3A3A3A` / `#D1D1D1` | Alert container, capsule button fill, body text |
| `tabBar` / `tabPill` | `#FEFEFE` / `#EAEAEA` | `#181818` / `#3A3A3A` | Floating bottom capsule tab bar and active pill |
| `tabSelected` / `tabUnselected` | `#0F0F10` / `#707173` | `#F5F5F5` / `#9C9C9C` | Tab icon/label tint (`4.84:1` light / `6.47:1` dark on `tabBar`; raw Luma light: `#A2A2A2`) |

## Theme and typography

```kotlin
val Pretendard = FontFamily(
    Font(R.font.pretendard_regular, FontWeight.W400),
    Font(R.font.pretendard_medium, FontWeight.W500),
    Font(R.font.pretendard_semibold, FontWeight.W600),
    Font(R.font.pretendard_semibold, FontWeight.W700),
)

private val NoFontPad = PlatformTextStyle(includeFontPadding = false)

data class AppTypography(
    val pageTitle: TextStyle = TextStyle(fontFamily = Pretendard, fontWeight = FontWeight.W600, fontSize = 22.sp, platformStyle = NoFontPad),
    val title: TextStyle = TextStyle(fontFamily = Pretendard, fontWeight = FontWeight.W600, fontSize = 20.sp, platformStyle = NoFontPad),
    val sectionHeader: TextStyle = TextStyle(fontFamily = Pretendard, fontWeight = FontWeight.W600, fontSize = 17.sp, platformStyle = NoFontPad),
    val body: TextStyle = TextStyle(fontFamily = Pretendard, fontWeight = FontWeight.W400, fontSize = 17.sp, platformStyle = NoFontPad),
    val navTitle: TextStyle = TextStyle(fontFamily = Pretendard, fontWeight = FontWeight.W500, fontSize = 17.sp, platformStyle = NoFontPad),
    val button: TextStyle = TextStyle(fontFamily = Pretendard, fontWeight = FontWeight.W500, fontSize = 17.sp, platformStyle = NoFontPad),
    val field: TextStyle = TextStyle(fontFamily = Pretendard, fontWeight = FontWeight.W400, fontSize = 16.sp, platformStyle = NoFontPad),
    val description: TextStyle = TextStyle(fontFamily = Pretendard, fontWeight = FontWeight.W400, fontSize = 15.sp, lineHeight = 20.sp, platformStyle = NoFontPad),
    val toast: TextStyle = TextStyle(fontFamily = Pretendard, fontWeight = FontWeight.W500, fontSize = 15.sp, lineHeight = 20.sp, platformStyle = NoFontPad),
    val subtitle: TextStyle = TextStyle(fontFamily = Pretendard, fontWeight = FontWeight.W400, fontSize = 13.sp, lineHeight = 18.sp, platformStyle = NoFontPad),
    val badge: TextStyle = TextStyle(fontFamily = Pretendard, fontWeight = FontWeight.W500, fontSize = 13.sp, lineHeight = 18.sp, platformStyle = NoFontPad),
)
```

- **Edge-to-edge (R2)**: Call `enableEdgeToEdge(statusBarStyle = ..., navigationBarStyle = ...)` in `ComponentActivity.onCreate` matching the resolved theme (`isLight = background.luminance() > 0.5f`), with `Color.TRANSPARENT` and `isNavigationBarContrastEnforced = false`.
- **Three-way theme (R2)**: Persist `System / Light / Dark` (`System` default) and resolve `darkTheme = when (mode) { SYSTEM -> isSystemInDarkTheme(); LIGHT -> false; DARK -> true }`.
- **Tabular numbers (R5)**: Append `.copy(fontFeatureSettings = "tnum")` on timings, percentages, counters, and live values.

## Layout and grouped cards

- **Page rhythm (R7)**: `LazyColumn` or vertical `Column` with `contentPadding = PaddingValues(start = 20.dp, top = 12.dp, end = 20.dp, bottom = 24.dp + bottomOverlayDp)` and `verticalArrangement = Arrangement.spacedBy(24.dp)` between groups.
- **Readable single-column flows (R11)**: Wrap onboarding, permissions, and standalone forms in `Box(Modifier.fillMaxWidth(), Alignment.TopCenter) { Column(Modifier.widthIn(max = 560.dp).fillMaxWidth()) { ... } }`.
- **Grouped card & dividers (R7–R8)**:
  - Render `SettingsGroup(header, footer, rows)`: return early (render nothing) when `rows` is empty so no empty card box paints.
  - Header: `Text(header, style = type.sectionHeader, color = colors.sectionText, modifier = Modifier.padding(horizontal = 16.dp).padding(bottom = 10.dp).semantics { heading() })`.
  - Card container: `Surface(shape = RoundedCornerShape(26.dp), color = colors.surface)` — clipping happens on the `Surface` so row ripples stop at the `26dp` corners.
  - Dividers: Insert `HorizontalDivider(modifier = Modifier.padding(start = row.textStartDp), thickness = max(0.75.dp, 1f.pxToDp), color = colors.line)` strictly between visible rows (`index < visibleRows.lastIndex`). `textStartDp` is `16.dp` for plain rows and `56.dp` (`16 + 28 + 12`) when a `28dp` leading icon is present.
  - Footer: `Text(footer, style = type.subtitle, color = colors.footerText, modifier = Modifier.padding(horizontal = 16.dp).padding(top = 10.dp))`.
- **Long lazy lists as one card (R8)**: For large lists (`LazyColumn`), give item `0` `RoundedCornerShape(topStart = 26.dp, topEnd = 26.dp)`, item `lastIndex` `RoundedCornerShape(bottomStart = 26.dp, bottomEnd = 26.dp)` (all 4 corners if `size == 1`), middle items `RectangleShape`, and draw the inset `0.75dp` divider only when `index < lastIndex`.

## Controls and rows

| Component | Compose recipe |
|---|---|
| Base row (R9, R32) | `Row(Modifier.fillMaxWidth().defaultMinSize(minHeight = 48.dp).focusRing(colors.accent).padding(horizontal = 16.dp), Alignment.CenterVertically)`. Text column carries `Modifier.weight(1f).padding(vertical = 14.dp)` with `4.dp` gap between `title` (`17sp`) and `subtitle` (`13sp`). |
| Leading icon (R10) | `Box(Modifier.padding(end = 12.dp).size(28.dp), Alignment.Center) { Icon(painter, contentDescription = null, modifier = Modifier.size(20.dp), tint = colors.text) }`. Use uniform Solar Bold icons; never place animated previews in tab rows. |
| Switch row (R9, R13, R31) | Apply `Modifier.toggleable(value = checked, enabled = enabled, role = Role.Switch, onValueChange = { emitToggleHaptic(it); onChange(it) })` on the **entire row**. Draw the custom `52×30dp` switch (`26dp` knob, `2dp` track padding, check glyph inside knob when `checked`, alpha `0.35`/`0.6` when disabled) with `Modifier.clearAndSetSemantics {}` and no clickable modifier of its own. |
| Radio / Check row (R9) | Put `Modifier.selectable(..., role = Role.RadioButton)` or `Modifier.toggleable(..., role = Role.Checkbox)` on the **entire row**; draw the `20dp` leading ink-disc/rounded-square check (or `2dp` `radioRing` outline) decoratively (`contentDescription = null`). |
| Value row (R6, R14) | Row with trailing `Text(selectedLabel, maxLines = 1, overflow = TextOverflow.Ellipsis, color = colors.valueText)` + `11dp` gap + `9.33×13dp` up/down glyph (`20dp` end padding). Use a custom `Layout` so the title keeps its desired width first, while guaranteeing the value at least `1/3` of the shared horizontal space. Tapping fires `CONFIRM` haptic and opens the anchored pop-up menu. |
| Compact select pill (R14) | `Surface(shape = RoundedCornerShape(18.dp), color = colors.soft)` with `12dp × 6dp` padding, `colors.onSoft` text, `8dp` gap, up/down glyph, `Role.DropdownList`, own click handler + `48dp` minimum touch target (`minimumInteractiveComponentSize()`). |
| Slider row (R13, R31) | Column inside the card (`14dp` top / `2dp` bottom padding): top line holds `title` (`16dp` start) + optional reset button (zero extra row height); second line holds `tnum` formatted value (`16dp` start); bottom spans full card width with `4dp` rounded track (`switchOff` / `accent`, no split gap) and `28dp` white disc thumb with subtle shadow. Expose `title` as slider `contentDescription` and formatted value as `stateDescription`; hide title/value texts with `clearAndSetSemantics {}`. Fire `CONFIRM` once in `onValueChangeFinished` (only if the value actually changed) and on key/a11y steps. |
| Capsule text field (R12) | Standalone `BasicTextField` on the canvas (outside cards) wrapped in `Surface(shape = RoundedCornerShape(24.dp), color = colors.surface, border = if (focused) BorderStroke(2.dp, colors.accent) else null)` with `defaultMinSize(minHeight = 48.dp)` and `PaddingValues(horizontal = 17.dp, vertical = 12.dp)`. Place validation error `Text` (`13sp`, `colors.destructive`, `padding(start = 16.dp, top = 10.dp)`, `semantics { liveRegion = LiveRegionMode.Polite }`) below the field (or card), expose `semantics { if (error != null) error(error) }` on the field, and clear on edit. |
| Primary / Secondary buttons (R16) | Primary: `48dp` min height, `RoundedCornerShape(26.dp)`, `colors.accent` fill (`colors.disabled` when disabled), `colors.surface` centered `17sp/500` label, `colors.surface.copy(alpha = 0.24f)` ripple, `2dp` `colors.valueText` focus stroke. Secondary: `colors.surface` fill, `colors.text` start-aligned (or centered in onboarding action bar) label. |
| Status & Empty rows (R18) | `StatusRow`: leading `20dp` `CircularProgressIndicator` (indeterminate) or `4dp` rounded `Canvas` progress bar below text (determinate; disable `liveRegion` while percentage updates). `EmptyState`: centered inside a `26dp` card (`24dp` horizontal, `28dp` vertical padding), `17sp/500` `valueText` title with `LiveRegionMode.Polite`, optional `15sp` body `6dp` below. |

## Menus, alerts, toast, and Undo bar

- **Pop-up menu (R14, R29)**: `DropdownMenu` (or custom `Popup`) styled with `RoundedCornerShape(26.dp)`, `colors.menuSurface`, `BorderStroke(1.dp, colors.menuRim)`, `9dp` vertical padding, `widthIn(min = 250.dp, max = screenWidth - 32.dp)`. Each row is `minHeight = 42.dp`, `padding(horizontal = 22.dp)`, with a fixed `12dp` leading slot + `10dp` gap so every label starts at `44dp` whether checked or not. Destructive items use `colors.destructive`. Enter: `180ms` alpha `0→1` + scale `0.96→1`; exit: `130ms` alpha `1→0` + scale `1→0.96` (instant when animators are disabled).
- **Alert dialog (R15)**: `Dialog` with `dimAmount = 0.2f`, `Surface(shape = RoundedCornerShape(35.dp), color = colors.alertSurface, border = BorderStroke(1.dp, colors.menuRim))`, wrapping `17sp/600` title, `15sp` `alertMessage` body, and `48dp` `RoundedCornerShape(24.dp)` `alertButton` capsules:
  - 2 buttons: `Row(horizontalArrangement = Arrangement.spacedBy(8.dp))` with `Modifier.weight(1f)` each.
  - 3 buttons: `Column(verticalArrangement = Arrangement.spacedBy(8.dp))` stacked full-width in `[Positive, Neutral, Negative]` order so Cancel is last.
  - Destructive action uses `colors.destructive` text color.
- **Top green toast (R17)**: Overlay aligned `Alignment.TopCenter` centered vertically on the title bar (`topPadding = statusBarTop + (titleBarHeight - 38.dp) / 2`), `RoundedCornerShape(19.dp)`, `minHeight = 38.dp`, `colors.success` fill, white check icon + `15sp/500` white text (`maxLines = 2`), `elevation = 2.dp`, `LiveRegionMode.Polite`, `LaunchedEffect` auto-dismiss after `2_500ms`, replacing any prior toast.
- **Bottom ink Undo bar (R17)**: Overlay aligned `Alignment.BottomCenter`, `widthIn(max = 480.dp).fillMaxWidth()`, `padding(horizontal = 16.dp, bottom = 16.dp + max(imeOrBarsBottom, dockedBottom) + tabBarOverlay)`, `RoundedCornerShape(24.dp)`, `minHeight = 48.dp`, `colors.accent` fill, `elevation = 6.dp`, `colors.surface` message + `48×48dp` `15sp/600` Undo action button, `LiveRegionMode.Polite`, `6_000ms` auto-dismiss.

## Floating tab bar, title bar, and two-pane layout

- **Optional Mochi library**: If using `io.github.feice11:mochi-ios`, ALWAYS configure `MochiIosTheme(textStyles = pretendardStyles, glass = false, blur = false)` (solid materials, R1) and pass `hapticProfile = MochiHapticProfile.Off` to `MochiTabBarDefaults.behavior` / `iconOnlyBehavior` so Mochi never double-fires haptics alongside your own `CONFIRM` haptic (R31).
- **Pure Compose floating tab bar (R19–R20)**:
  - Height `62.dp`, floating `21.dp` above bottom inset (`overlay = 83.dp`). Behind it, paint a bottom scroll-edge fade into `colors.background` (`solid = 52.dp`, `fade = 55.dp`).
  - Capsule (`colors.tabBar`, `CircleShape`, `4dp` inner padding) holds 3–4 tabs (`colors.tabPill` active indicator, `22dp` bold icon, `10sp/600` label) beside an `8dp`-separated circular search button (`62dp` diameter).
  - Measure labels with `rememberTextMeasurer()` against `maxWidth` and `LocalDensity.current` (which includes `fontScale`!):
    ```kotlin
    fun TextMeasurer.tabLabelsFit(labels: List<String>, width: Dp, density: Density): Boolean {
        val tab = min((width - 32.dp - 78.dp) / labels.size, 66.5.dp)
        val roomPx = with(density) { tab.toPx() }
        val style = TextStyle(fontFamily = Pretendard, fontSize = 10.sp, fontWeight = FontWeight.W600)
        return tab >= 48.dp && labels.all {
            measure(it, style, softWrap = false, maxLines = 1, density = density).size.width <= roomPx
        }
    }
    ```
    When `false`, switch to icon-only mode (`12dp` side margins, every tab ≥ `48dp`, localized `contentDescription`, `Role.Tab`).
- **Floating detail title bar (R21)**: Overlay at top with `44dp` circular back button (`24dp` auto-mirrored chevron, `CONFIRM` haptic) and centered `17sp/500` title. Interpolate background alpha from `0f` to `1f` over `scrollOffsetPx / 8.dp.toPx()`. Pad the scrollable content's top by the title bar height with `clipToPadding = false` (or `contentPadding.top`).
- **Two-pane adaptive layout (R23–R24)**:
  - Compute `val twoPanes = availableWidth >= 600.dp` from `BoxWithConstraints` (after system/cutout/IME insets).
  - Start pane width: `min(availableWidth / 2, 400.dp)`, followed by a `1.dp` `colors.line` vertical divider and `Modifier.weight(1f)` detail pane.
  - Hide the start pane's floating tab bar (and zero its bottom scroll padding and Undo-bar overlay offset) whenever the detail pane docks a bottom panel or the IME is visible while focus is in the detail pane. Keep the bar visible when the start pane's own search owns the IME.
  - Do not slide or predictive-back the persistent start pane when switching siblings or closing a detail pane in place; cross-fade/reveal only the detail pane (`alpha 0.4f → 1f`, `180ms` decelerate, or instant when animators are off, R29).

## Per-setting reset and Modified badge

- **Row structure (R26–R27)**:
  - Append an inline `Modified` capsule (`InlineTextContent` or custom chip after title text: `13sp/500`, `colors.muted` on `colors.inset`, `6dp` horizontal padding, full capsule) only when `isChanged == true`.
  - Place a `48×48dp` ghost `IconButton` (counter-clockwise reset icon, `36dp` hover/focus circle, `colors.valueText` tint, `contentDescription = stringResource(R.string.setting_reset_to_default, label)`) between the text column and the trailing control.
  - When `reserveSlot = true` (rows with a trailing control like Switch/Value/Slider), keep the hidden button occupying `48dp` with `Modifier.alpha(0f)` and disabled/unfocusable (never `AnimatedVisibility` removing width!) so the switch thumb never jumps sideways under the finger. When `reserveSlot = false` (summary/navigation rows), omit it when unchanged so trailing chevrons stay aligned.
  - Pressing Reset restores default immediately with no confirmation, calls `CONFIRM` haptic, updates dependent rows, moves focus/a11y focus to the reset control, and shows the `6s` Undo bar (only when Undo can faithfully restore the state).
  - Manually selecting the default value deletes the stored override key so `isChanged` becomes `false`.

## Motion, previews, and haptics

- **Animators check (R29)**: Read `ValueAnimator.areAnimatorsEnabled()` (cache or observe `Settings.Global.ANIMATOR_DURATION_SCALE != 0f`). When disabled, replace all durations with `0ms`, jump pane reveals straight to `alpha = 1f`, and freeze live previews on their final result frame.
- **Previews (R30)**: Draw previews in Compose `Canvas` (or native live components) — never GIFs/video. Follow the placement matrix in R30: looping On/Off toggle scenes (restarting on toggle) only where the effect visibly alters user-facing output; interactive practice controls with Play/Pause + Replay for timing/haptic/sound; non-looping live preview for size/appearance; permission rows; first-run onboarding tutorial.
- **Haptics (R31)**: Wrap `LocalView.current.performHapticFeedback(...)` instead of Compose's limited `HapticFeedbackType` enum when targeting API 30–37 so you get exact platform constants (`HapticFeedbackConstants.TOGGLE_ON` / `TOGGLE_OFF` on API 34+, `HapticFeedbackConstants.CONFIRM` everywhere else), gated by `isEnabled && appSettingsHapticsEnabled`. Never vibrate on `ACTION_DOWN`, drag ticks, cancel, dismiss, or programmatic state updates.

## Verify

Run every check that applies to the change:

| Check | Command or action |
|---|---|
| Compile & unit tests | `./gradlew :app:testDebugUnitTest` (or module test task) |
| Lint | `./gradlew :app:lintDebug` |
| Color contrast & parity (R4) | `node <this-skill-folder>/scripts/check-colors.mjs text '#FFFFFF' '#151716' '#6B6C6E' '#707173' '#A82221' '#1E7B34'` and the same for `'#F6F7F9'`, `'#EEEFF1'`, `'#EEEEEE'`, `'#CFCFCF'`, `'#FEFEFE'`, and Dark surfaces (`'#000000'`, `'#151515'`, `'#262626'`, `'#222222'`, `'#3A3A3A'`, `'#181818'`) |
| Widths & foldables (R11, R20, R23) | Compose UI / Robolectric tests at `w360dp`, `w600dp`, `w704dp`, `w840dp`, `w1280dp` checking two-pane split, `min(width/2, 400dp)` start pane, tab label measurement, and ≥ 48dp touch targets |
| Font scale & RTL (R6, R8, R20) | Test with `fontScale = 2f` and `LayoutDirection.Rtl`: no truncated labels, tab bar drops to icon-only cleanly, dividers and chevrons mirror |
| Reduced motion & haptics (R29, R31) | Test with `ANIMATOR_DURATION_SCALE = 0f` and verify haptics fire only on committed enabled interactions |
