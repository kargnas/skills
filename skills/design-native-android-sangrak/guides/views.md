# Android Views and Hybrid lane

For native Android apps built with Android Views + XML resources (`minSdk 30+`), or hybrid apps that pair AOSP Material Views with Jetpack Compose navigation chrome (such as `MochiTabBar` and `MochiTitleBar`). Every recipe below comes from a production Android Views/Hybrid implementation (`SettingsWindowTheme`, `SettingsComponents.kt`, `SettingsOverlays.kt`, `SettingReset.kt`, `SettingsHaptics.kt`, `SettingsDestinationActivity.kt`, `MochiSettings.kt`, `MenuAnimations.kt`) and its Robolectric test suite. Light-mode muted, section, value, footer, destructive, unselected-tab, and toast tokens are contrast-hardened so every readable text pair passes WCAG 4.5:1 (`scripts/check-colors.mjs`); footnotes note the original Luma-measured values.

## Contents

- [Color resources (light and dark)](#color-resources-light-and-dark)
- [Window theme and typography XML](#window-theme-and-typography-xml)
- [Drawable recipes and Android pitfalls](#drawable-recipes-and-android-pitfalls)
- [Components and overlays](#components-and-overlays)
- [Two-pane Activity shell and Compose chrome](#two-pane-activity-shell-and-compose-chrome)
- [Per-setting reset, haptics, and animations](#per-setting-reset-haptics-and-animations)
- [Verify](#verify)

## Color resources (light and dark)

Define every name in both `res/values/settings_colors.xml` and `res/values-night/settings_colors.xml` (verify with `scripts/check-colors.mjs parity`, R4).

| Resource name | Light (`values/`) | Dark (`values-night/`) | Role |
|---|---|---|---|
| `settings_nav_background` | `#F6F7F9` | `#000000` | Window canvas, edge fade |
| `settings_nav_surface` | `#FFFFFF` | `#151515` | 26dp cards, capsule fields, secondary buttons, ink-button label |
| `settings_nav_inset` | `#EEEFF1` | `#262626` | `Modified` badge fill, progress track, preview backdrop |
| `settings_nav_text` | `#151716` | `#FFFFFF` | Primary text, leading icons |
| `settings_nav_muted` | `#6B6C6E` | `#CCCCCC` | Descriptions, subtitles, `Modified` badge ink (raw Luma light: `#737373`) |
| `settings_nav_line` | `#F0F0F0` | `#252525` | Card `0.75dp` hairlines, two-pane `1dp` divider |
| `settings_nav_accent` | `#151716` | `#F4F4F4` | Primary capsule fill, slider fill, check/radio fill, Undo bar fill, focus stroke |
| `settings_nav_soft` | `#F0F1F3` | `#1F1F1F` | Select-box capsule fill, hover/focus row tint |
| `settings_nav_on_soft` | `#151716` | `#FFFFFF` | Select-box text ink |
| `settings_nav_selected` | `#EAEAEA` | `#2C2C2C` | Open destination row in two-pane start pane |
| `settings_nav_disabled` | `#C5C5C6` | `#5C5C5E` | Disabled text and disabled primary button fill |
| `settings_section_text` | `#6B6C6E` | `#A7A8A7` | Section headers (raw Luma light: `#9C9D9F`) |
| `settings_value_text` | `#707173` | `#B0B0B0` | Trailing values, empty state, reset tint (raw Luma light: `#A2A3A2`) |
| `settings_footer_text` | `#6B6C6E` | `#8E8E93` | Group footers (raw Luma light: `#9B9C9E`) |
| `settings_glyph` | `#C4C4C4` | `#6C6C70` | Chevrons, up/down glyphs |
| `settings_placeholder` | `#767676` | `#8E8E93` | Hint text (raw Luma light/dark: `#C5C5C6` / `#6C6C70`) |
| `settings_destructive` | `#A82221` | `#FF7E76` | Errors, destructive rows/alert buttons (passes 4.5:1 on alertButton/alertSurface/bg/surface; raw Luma: `#D24241` / `#FF6961`) |
| `settings_success` | `#1E7B34` | `#1F7A33` | Top toast capsule fill with `#FFFFFF` text (raw Luma: `#66BD48` / `#2F9B20`) |
| `settings_positive` | `#1E7B34` | `#7BD88F` | `On` state text, granted icon |
| `settings_positive_soft` | `#E2F3E5` | `#1C3523` | Active preview pill, granted disc |
| `settings_switch_on` / `settings_switch_off` | `#151716` / `#E5E5EA` | `#F4F4F4` / `#39393D` | Switch track On / Off |
| `settings_switch_knob_on` / `settings_switch_check` | `#FFFFFF` / `#151716` | `#151515` / `#F4F4F4` | Switch On knob & check stroke (Off knob stays `#FFFFFF` in `color/settings_switch_knob.xml`) |
| `settings_radio_ring` | `#E5E5E5` | `#404040` | Unchecked radio/checkbox `2dp` stroke |
| `settings_menu_surface` / `settings_menu_rim` | `#FAFAFA` / `#FFFFFF` | `#1F1F1F` / `#4A4A4A` | Pop-up menu surface & `1dp` rim |
| `settings_alert_surface` / `settings_alert_button` / `settings_alert_message` | `#EEEEEE` / `#CFCFCF` / `#626262` | `#222222` / `#3A3A3A` / `#D1D1D1` | Alert window, button capsule, body text |
| `settings_tab_bar` / `settings_tab_pill` | `#FEFEFE` / `#EAEAEA` | `#181818` / `#3A3A3A` | Floating bottom tab bar & active pill |
| `settings_tab_selected` / `settings_tab_unselected` | `#0F0F10` / `#707173` | `#F5F5F5` / `#9C9C9C` | Tab tint (raw Luma light unselected: `#A2A2A2`) |

Required `res/color/` state lists:
- `settings_control_text.xml`: `state_enabled="false"` → `settings_nav_disabled`, default → `settings_nav_text`.
- `settings_button_primary_fill.xml`: `state_enabled="false"` → `settings_nav_disabled`, default → `settings_nav_accent`.
- `settings_ripple_tint.xml`: `settings_nav_accent` at `alpha="0.14"`.
- `settings_on_accent_ripple.xml`: `settings_nav_surface` at `alpha="0.24"` (an ink ripple is invisible on an ink capsule).
- `settings_switch_track.xml`: disabled+checked `settings_switch_on` `alpha="0.35"`, disabled `settings_switch_off` `alpha="0.6"`, checked `settings_switch_on`, default `settings_switch_off`.

## Window theme and typography XML

Inherit from AOSP Material — NEVER `Theme.DeviceDefault` — so Samsung/OEM skins cannot alter switches, dialogs, or menus (R1):

```xml
<!-- res/values/settings_styles.xml -->
<style name="SettingsPlatformTheme" parent="@android:style/Theme.Material.Light.NoActionBar" />
<!-- res/values-night/settings_styles.xml -->
<style name="SettingsPlatformTheme" parent="@android:style/Theme.Material.NoActionBar" />
```

Wire all widget defaults and Pretendard into `SettingsWindowTheme` (R5):

```xml
<dimen name="settings_type_page">22sp</dimen>
<dimen name="settings_type_title">20sp</dimen>
<dimen name="settings_type_section">17sp</dimen>
<dimen name="settings_type_body">17sp</dimen>
<dimen name="settings_type_description">15sp</dimen>
<dimen name="settings_type_caption">13sp</dimen>
<dimen name="settings_type_field">16sp</dimen>
<dimen name="settings_line_description">20sp</dimen>
<dimen name="settings_line_caption">18sp</dimen>
```

- `res/font/pretendard.xml`: declare ONLY weights `400`, `500`, `600` (`pretendard_regular`, `pretendard_medium`, `pretendard_semibold`). Android resolves `700` to `600` without synthetic bolding.
- Helper `TextView.settingsType(style, lineHeight = 0)` applies `setTextAppearance(style)`, sets **`includeFontPadding = false`** (critical so 17sp text lands at ~20.3dp and single-line rows hit 48dp), and sets `this.lineHeight` in code because `TextAppearance` ignores `lineHeight` before API 34.
- Apply `SettingsTheme` override in `attachBaseContext`: if user picked Light or Dark instead of System, call `applyOverrideConfiguration(Configuration().apply { uiMode = theme.nightMode })`.
- In `onCreate`: `setTheme(R.style.SettingsWindowTheme)`, `window.setDecorFitsSystemWindows(false)`, transparent status & navigation bars, `isNavigationBarContrastEnforced = false`, `isStatusBarContrastEnforced = false`; after `setContentView`, set `APPEARANCE_LIGHT_STATUS_BARS | APPEARANCE_LIGHT_NAVIGATION_BARS` iff `Color.luminance(getColor(R.color.settings_nav_background)) > .5f`.

## Drawable recipes and Android pitfalls

Android's View framework has several subtle drawable traps. Follow these exact patterns:

| Drawable | Exact recipe and pitfall avoided |
|---|---|
| `settings_card.xml` (R7) | `<shape><solid color="settings_nav_surface"/><corners radius="26dp"/></shape>`. Set `clipToOutline = true` on `SettingsCard` so row ripples and selection fills never bleed past the 26dp corners. |
| `settings_card_row_background.xml` (R7, R32) | Transparent ripple with `state_focused` (`settings_nav_soft` + `2dp` `settings_nav_accent` stroke), `state_selected` (`settings_nav_selected` for open two-pane row), `state_hovered` (`settings_nav_soft`). Ignore `state_checked` because radio/check rows draw their own check mark. |
| `settings_switch_track.xml` + `settings_switch_thumb.xml` (R13) | Track: `52×30dp`, `15dp` radius, `paddingLeft="4dp" paddingRight="4dp"`. Thumb: `layer-list` with `paddingLeft="2dp" paddingRight="2dp"`, a `30×30dp` radial shadow with negative `-2dp` side insets (keeps shadow out of thumb width math!), `26×26dp` knob oval, and `20×20dp` centered check vector (`settings_switch_check_mark` transparent when unchecked). `Switch` subtracts thumb padding from width, placing the `26dp` knob cleanly `2dp` inside both ends (`x 2..28` off, `24..50` on). |
| `settings_slider_track.xml` + `settings_slider_thumb.xml` (R13) | `4dp` rounded `layer-list` track (`@android:id/background` + scaled `@android:id/progress`), `splitTrack="false"` (continuous track behind knob), `28dp` white disc thumb over `32dp` radial shadow (`1dp` vertical offset so the white knob separates from white cards), `progressTint="@null"`, `thumbTint="@null"`. |
| `settings_menu_selector.xml` (R14) | **Pitfall**: NEVER wrap a `ListView`/`ListPopupWindow` selector in `<inset>` — `<inset>` reports padding that `ListView` adds to itself, shrinking every menu row by `16dp` and causing unexpected wrapping. Instead put `android:left="8dp" android:right="8dp"` directly on the `<ripple>` mask item (`14dp` corners). |
| `settings_menu_check.xml` (R14) | `<selector android:constantSize="true">` with a `12×12dp` check vector when `state_checked="true"` and a `12×12dp` transparent `<shape>` otherwise, paired with `22dp` start padding + `10dp` compound drawable padding so every label aligns at `44dp`. |
| `settings_alert_window.xml` + `settings_alert_button.xml` (R15) | Window inset (`24dp` sides, `12dp` top/bottom), `35dp` corners, `settings_alert_surface` fill, `1dp` `settings_menu_rim` stroke; `backgroundDimAmount = 0.2`. Alert buttons: `24dp` corners, `minHeight="48dp"`, `layout_marginStart/End="4dp"` (`8dp` gap). Drop single-line cap on `SettingsAlertTitle` so long translations wrap. |
| `settings_field.xml` (R12) | Standalone `24dp`-radius white capsule (`48dp` minHeight, `17dp` side padding), `2dp` `settings_nav_accent` stroke when `state_focused="true"`. |
| `setting_reset_background.xml` (R26) | `<inset android:inset="6dp">` around an oval ripple (`36dp` visible hover/focus circle inside the `48×48dp` `ImageButton`), `16dp` image padding for a `16dp` glyph (or `12dp` for `24dp`). |

## Components and overlays

- **`SettingsGroup` & `SettingsCard` (R7–R8)**:
  - `SettingsGroup` holds optional `header` (`10dp` bottom margin), `card`, optional `footer` (`10dp` top margin). `addSettingsGroup()` adds `24dp` top margin when `childCount > 0`. Call `refreshVisibility()` to set `GONE` when no child row is visible.
  - `SettingsCard.dispatchDraw` draws `thickness = (density * 0.75f).roundToInt().coerceAtLeast(1)` separators under every visible child except the last visible one, starting at `(row as? SettingsRow)?.textStart ?: dp(16)` (mirrored in RTL).
  - `ListView.useSettingsCardRows(separatorStart)`: transparent `selector`, `LayerDrawable(surface, InsetDrawable(line, start))` divider, `addFooterView(View(context), null, false)` + `setFooterDividersEnabled(false)` (suppresses Android's stray divider under the last row), and `SettingsListRow.place(position, count)` clipping via a `ViewOutlineProvider` (`CardRowOutline` extending `-radius` past non-terminal edges).
- **Full-row interactive nodes (R9, R13–R14)**:
  - `SettingsSwitchRow`: inner `Switch` has `isClickable = false`, `isFocusable = false`, `IMPORTANT_FOR_ACCESSIBILITY_NO`. Row overrides `performClick()` to call `switch.toggle()` before `super.performClick()`, exposes `Switch::class.java.name`, `isCheckable = true`, `isChecked`.
  - `SettingsChoiceRow` / `SettingsCheckRow`: implement `Checkable`, merge `android.R.attr.state_checked`, set `isDuplicateParentStateEnabled = true` on the leading `20dp` mark, expose `RadioButton` / `CheckBox` class name.
  - `SettingsValueRow`: overrides `onMeasure` to measure `Layout.getDesiredWidth(title.text, title.paint)` first and clamp trailing `value` width to `maxOf(room - titleWidth, room / 3)` so long translated choices ellipsize without crushing the title. Dismisses its `ListPopupWindow` in `onWindowVisibilityChanged` and `onDetachedFromWindow`.
  - `SettingsSliderRow`: zero outer row padding so the `SeekBar` (with its built-in `16dp` thumb padding) aligns its track with the `16dp`-padded title and value lines. Places its `48×48dp` reset button in `titleLine` with `-14dp` top/bottom margins (`clipChildren = false`) so the slider keeps full card width and the title line does not grow taller.
- **Field errors (R12)**: `EditText.showSettingsFieldError(message)` inserts a `13sp` `settings_destructive` caption `10dp` below the field's enclosing `SettingsCard` (or below the field itself), marked `ACCESSIBILITY_LIVE_REGION_POLITE`, hooks `TextWatcher` to hide on typing, and sets an `AccessibilityDelegate` populating `info.isContentInvalid = true` + `info.error`. Never call `EditText.setError()`.
- **Pop-up menu width (R14)**: Measure every menu item view with `MeasureSpec.UNSPECIFIED` inside a throwaway `FrameLayout` (measuring text alone misses check/padding!), then clamp `popup.setContentWidth(widest.coerceIn(dp(250), widthPixels - dp(32)))`.
- **Alerts (R15)**: `AlertDialog.Builder.showSettingsAlert(destructive, destructiveNeutral)` removes the platform spacer `Space`, sets `12dp/8dp/12dp/12dp` bar padding, splits 2 visible buttons equally (`width = MATCH_PARENT, weight = 1f`), or reparents 3 buttons into a vertical `LinearLayout` in `[POSITIVE, NEUTRAL, NEGATIVE]` order (because Android's own button-bar stacking reverses children!).
- **Status row (R18)**: `SettingsStatusRow.show(text, busy, percent)` sets `visibility = VISIBLE` *before* assigning `title.text` (Android drops live-region announcements on hidden views), toggles between `20dp` `ProgressBar` and `4dp` capsule `SettingsProgressBar`, and sets `ACCESSIBILITY_LIVE_REGION_NONE` while percentage ticks update.

## Two-pane Activity shell and Compose chrome

`SettingsDestinationActivity` implements the adaptive shell (R19–R24, R29):

1. **Insets & bottom overlays (R2, R24)**: `setOnApplyWindowInsetsListener` pads the root `Panes` container by `systemBars | displayCutout | ime`, detects `imeVisible`, extends detail `ScrollView` bottom padding by `(bottomWindowHeight - safe.bottom).coerceAtLeast(0)` when a bottom panel/keyboard is docked, and sets `start.bottomMargin` similarly.
2. **Width breakpoint (R23)**: In `Panes.onMeasure`, `wide = available >= dp(600)`. Start pane width is `minOf(available / 2, dp(400))` when `wide`, else `available`; `1dp` divider and companion pane show only when `wide`. Set `isBaselineAligned = false` on the horizontal `Panes` `LinearLayout` so Android's baseline probe doesn't measure the weighted child unconstrained.
3. **Start-pane tab bar hiding (R24)**: Hide the start pane's `MochiTabBar` (`showTabBar = false`, clearing scroll bottom padding and `R.id.settings_bottom_overlay` tag) whenever `docksBottomKeyboard || bottomWindowHeight > 0`, OR when `imeVisible && detailPane != null` unless directory search owns the IME (`(directoryOwnsIme || searching) && detailPane?.hasFocus() != true`).
4. **Preventing keyboard pop-up on return (R24)**: Set `descendantFocusability = ViewGroup.FOCUS_BLOCK_DESCENDANTS` on a restored start pane (plus an `AccessibilityDelegate` unlocking on `TYPE_VIEW_ACCESSIBILITY_FOCUSED` / `TYPE_VIEW_CLICKED`), unlocking to `FOCUS_BEFORE_DESCENDANTS` on `ACTION_DOWN` touch or key event.
5. **Two-pane transitions & predictive back (R29)**:
   - Single-pane push/pop: `settings_open_enter/exit` and `settings_close_enter/exit` (`300ms` slide, mirrored in `res/anim-ldrtl/`), skipping (`0, 0`) when `!menuMotionEnabled()`.
   - Two-pane sibling switch (`showsTwoPanes`) and in-place close (`closesInPlace = showsTwoPanes && !isTaskRoot && !isHome`): pass `(0, 0)` window animations and enable an `OnBackPressedCallback` calling `finish()` so Android's predictive-back window preview does not drag the persistent start pane away. Play a `180ms` alpha reveal (`0.4f → 1f`, `DecelerateInterpolator`) on the detail view only.
6. **Compose chrome in Hybrid apps (R1, R19–R21)**: Wrap `MochiTabBar` + `mochiScrollEdgeFade` + `MochiTitleBar` in `MochiIosTheme(textStyles = pretendardStyles, glass = false, blur = false)` with `MochiHapticProfile.Off`. Give `MochiSettingsHome` `isSaveFromParentEnabled = false` (avoids framework ID collisions with detail search fields) and give a companion start pane its own isolated `OnBackPressedDispatcherOwner` so Mochi's search bar doesn't swallow the detail screen's Back press.

## Per-setting reset, haptics, and animations

- **Header reset without baseline shift (R26)**: `SettingsGroup.addHeaderReset()` wraps `header` in `withSettingReset`, sets `line.translationZ = 1f` (so the `48dp` target wins touches overlapping the card top), sets `(parent as? ViewGroup)?.clipToPadding = false`, and compensates `topMargin` + `bottomMargin` in `onMeasure` by `(line.measuredHeight - text.measuredHeight) / 2`.
- **Inline `Modified` badge (R26)**: Append `' ' + getString(R.string.setting_modified)` with a custom `ReplacementSpan` (`13sp/500`, `settings_nav_muted` on `settings_nav_inset` capsule, vertically centered on glyph ascent/descent). The leading space keeps TalkBack word-splitting and line-wrapping intact.
- **Undo bar (R17, R27)**: Snapshot `prefs.all.toMap()` before `reset()`, diff keys after, and show a `6s` floating ink capsule (`R.id.setting_reset_undo`) at `bottomMargin = dp(16) + max(insetsBottom, bottomWindowHeight) + bottomOverlay`, width `minOf(content.width - dp(32), dp(480))`. On Undo, `edit.commit()` and `activity.recreate()` so all cached fields rebuild cleanly. Pass `undoable = false` when reset removes external files.
- **Action-committed haptics (R31)**:
  ```kotlin
  internal fun View.performSettingsHaptic() {
      if (!isEnabled || !settingsHapticsEnabled(context)) return
      val switch = this as? Switch ?: (this as? SettingsSwitchRow)?.switch
      val effect = if (switch != null && Build.VERSION.SDK_INT >= 34) {
          if (switch.isChecked) HapticFeedbackConstants.TOGGLE_ON else HapticFeedbackConstants.TOGGLE_OFF
      } else HapticFeedbackConstants.CONFIRM
      performHapticFeedback(effect)
  }
  ```
  Wire clicks via `setOnSettingsClickListener` (fires only on committed click, never on `ACTION_DOWN` or scroll cancel). Subclass `SeekBar` (`SettingsSeekBar`) to record `progressOnDown` on `ACTION_DOWN` and call `performSettingsHaptic()` once on `ACTION_UP`, `onKeyDown`, or `performAccessibilityAction` only when `progress != before`.
- **Reduced motion (R29)**: Gate every window transition, popup animation (`menuWindowAnimation()`), `revealMenu()`, and custom `Canvas` preview loop on `ValueAnimator.areAnimatorsEnabled()`.

## Verify

Run each check that applies to the change:

| Check | Command or action |
|---|---|
| Unit & Robolectric tests | `./gradlew :app:testDebugUnitTest` (pin widths `w360dp`, `w600dp`, `w704dp`, `w840dp`, `w1280dp`, `fontScale = 2f`, `ANIMATOR_DURATION_SCALE = 0f`, haptics, reset + Undo) |
| Lint & compile | `./gradlew :app:compileDebugKotlin :app:compileDebugUnitTestKotlin :app:lintDebug` |
| Color parity (R4) | `node <this-skill-folder>/scripts/check-colors.mjs parity <res/values/settings_colors.xml> <res/values-night/settings_colors.xml>` |
| Color contrast (R4) | `node <this-skill-folder>/scripts/check-colors.mjs text <surface-hex> <text-hex...>` and `ui <surface-hex> <control-hex...>` for both Light and Dark |
| Emulator visual check (R2, R6, R23) | Check Light & Dark, phone (`360dp`) & unfolded foldable (`>= 600dp`), RTL, TalkBack focus traversal, and `Settings > Accessibility > Remove animations` |
