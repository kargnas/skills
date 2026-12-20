# Google: Material 3 Expressive rules for Android (16+)

Last verified 2026-10-12. Keys in parentheses resolve in `sources.md`. `(judgment)` marks a rule this skill adds. When m3.material.io and an older developer.android.com guide disagree, m3.material.io wins: several Compose guides still describe the small FAB, the baseline medium and large app bars, and drawers.

## Contents
1. What M3 Expressive is
2. Foundations: color, type, shape, motion
3. Layout, edge-to-edge and back
4. Navigation: bar, rail, drawer
5. App bars and search
6. Toolbars
7. FAB, extended FAB, FAB menu
8. Buttons, button groups, split buttons
9. Sheets, dialogs, snackbars, menus
10. Chips, tabs, lists, cards, text fields
11. Loading and progress
12. Accessibility and haptics
13. API pins

## 1. What M3 Expressive is

- Material 3 Expressive is "an evolution of the Material 3 design system", announced 2025-05-13: new features, updated components and tactics for emotionally impactful UX. It "isn't a new version", so it is not M4 and does not deprecate M3. (G-blog)
- It complements the Android 16 visual style and system UI. (G-compose-m3)
  - Android 16 shipped on 2025-06-10 without it.
  - The Expressive system UI arrived on Pixel devices on 2025-09-03 (Android 16 QPR1). (G-newness)
- The announcement counts fourteen new or updated components (G-blog):
  - New: button groups, FAB menu, split button, toolbars.
  - Updated: app bars, common buttons, extended FAB, FABs, navigation bar, navigation rail, progress indicators, sliders.
- The loading indicator is also new. (G-loading)
- Updated after Android 16: menus (vertical menus, 2025-11) and lists (segmented style, 2025-12). (G-menus, G-lists)
- "Stick to one or two hero moments in your product". Expressive emphasis is rationed, not spread over every screen. (G-blog)
- Several components are no longer recommended; do not design new screens with them:

  | Retired | Use instead | Key |
  |---|---|---|
  | Navigation drawer | Expanded navigation rail | G-drawer |
  | Baseline navigation rail | Collapsed or expanded rail | G-navrail |
  | Baseline medium and large top app bars | Medium flexible and large flexible app bars | G-appbars |
  | Bottom app bar | Docked toolbar | G-toolbars |
  | Small FAB | FAB, medium FAB or large FAB | G-fab |
  | Baseline extended FAB and surface-colored extended FABs | Small, medium or large extended FAB | G-efab |
  | Segmented buttons | Connected button group | G-segmented |
  | Speed dial and stacked small FABs | FAB menu | G-fabmenu |

## 2. Foundations: color, type, shape, motion

**Color** (G-color, G-a11y)
- Design with roles (tokens), never fixed color values.
- Sources:
  - Dynamic color (Android 12+) builds the whole scheme from one source color.
  - The source is user-generated (the wallpaper) when personalization suits the product, or content-based (in-app imagery) when content is front and center.
  - Content-based color belongs on elements near the source image.
  - Always define a static fallback scheme for devices without dynamic color.
- Roles come in accessible pairs, so use them only in their documented pairs:
  - **Container** roles are fills, never text.
  - **On** roles are text and icons on their paired color.
  - **Variant** roles are the lower-emphasis alternative.
- Which role for what:
  - **Primary:** the most important actions and elements, such as a FAB to start a new message. Primary container is the "standout fill color against surface, for key components like FAB".
  - **Secondary:** elements that need no emphasis, such as a selected navigation icon or a dismissive button.
  - **Tertiary:** small elements that need special emphasis, such as a badge.
  - **Error:** error states only. It stays static under dynamic color.
- Surfaces:
  - Surface is the default background. Surface containers (lowest, low, default, high, highest) build hierarchy.
  - The most common pairing is surface for the background and surface container for a navigation area.
  - Region-to-role mappings stay the same at every breakpoint.
  - Text and icons use on-surface, or on-surface-variant for lower emphasis.
- Lines:
  - Outline marks important boundaries, such as a text field.
  - Outline variant is for decorative dividers. It never marks a target's boundary, and outline is never used for dividers or cards.
- Fixed roles keep one tone in light and dark themes and easily fail contrast; avoid them where contrast matters.
- Contrast:
  - People can choose standard, medium (3:1) or high (7:1) contrast. A screen built on roles follows the choice automatically.
  - Targets: 4.5:1 for small text, 3:1 for large text and graphics, 3:1 for containers such as buttons against their background. Disabled states are exempt.

**Typography** (G-type, G-blog, G-a14font)
- The type scale has five roles (display, headline, title, body, label) in three sizes each: 15 baseline styles. Baseline sizes in sp (G-type, Compose tokens):

  | Role | Large | Medium | Small |
  |---|---|---|---|
  | Display | 57 | 45 | 36 |
  | Headline | 32 | 28 | 24 |
  | Title | 22 | 16 | 14 |
  | Body | 16 | 14 | 12 |
  | Label | 14 | 12 | 11 |

- The Expressive update added 15 emphasized styles: the same sizes in a heavier weight. Use them for selection, primary actions, headlines and editorial moments (badges, extended FAB, selected list or menu items), never for body copy.
  - Components use baseline styles by default.
- Do not change type sizes when customizing a theme; components reflow around them. Display styles suit short text on large screens; headlines suit short, high-emphasis text on phones.
- Use tabular figures where numbers change in place.
- Korean, Japanese and Chinese need the "medium" language height (about 7% taller); ignoring it causes overlapping text.
- Scaling:
  - Text and line heights are in sp, so text follows the user's font size. Padding stays in dp.
  - Since Android 14 the font scale reaches 200% on a nonlinear curve. Test every screen at 200%.

**Shape** (G-shape)
- The shape system has original shapes (a library of 35), a corner radius scale and built-in shape morphing.
- Corner radius scale: none 0 dp, extra small 4, small 8, medium 12, large 16, large increased 20, extra large 28, extra large increased 32, extra extra large 48, and full (fully rounded). Buttons default to full.
- Inner radius = outer radius minus padding, so nested corners stay optically concentric.
- Never put large or full corners on information-dense components such as cards, and never put library shapes on text-heavy containers.
- Use expressive shapes sparingly, for emphasis and delight. A shape never carries a fixed meaning.
- Use shape morphing to communicate:
  - an interaction state (a selected button);
  - an action in progress (loading);
  - a change in the environment.
- Shape never replaces a label.

**Motion** (G-motion, G-compose-ref)
- The Expressive update replaced easing-and-duration motion with a spring-based motion physics system, and products "should migrate" to it.
- Two preset schemes:
  - Expressive: Material's recommended scheme, especially for hero moments and key interactions.
  - Standard: functional, with minimal bounce; for utilitarian products and routine UI.
  - Most motion in a product uses one scheme. A product may swap schemes only to emphasize key moments.
- Each scheme has spatial and effects tokens at fast, default and slow speeds.
  - Spatial springs move things (position, rotation, size, corners) and may overshoot and bounce into place.
  - Effects springs animate color and opacity, with no overshoot.
  - Use default speed for most motion, fast for small elements (switches, buttons), and slow for full-screen changes.
- Springs handle gestures and interruption: an animation retargets from its current state instead of restarting.
- Honor the system's reduced-animation setting ("Remove animations"): remove parallax and decorative movement, and keep state changes visible. (G-transitions, G-a11y)

## 3. Layout, edge-to-edge and back

**Breakpoints** (G-wsc, G-breakpoints)
- M3 renamed window size classes to "breakpoints" in May 2026.
- Width breakpoints: compact (under 600 dp), medium (600–839), expanded (840–1199), large (1200–1599), extra-large (1600 and up).
- Design for the window, not the device: a breakpoint is never an "is tablet" test.
- Panes:
  - Compact: 1.
  - Medium: 1 recommended (2 only for light content).
  - Expanded and large: 2 recommended.
  - Extra-large: up to 3.
- Navigation: the navigation bar in compact windows, the rail from medium up.
- Margins are 16 dp from the leading and trailing edges in compact windows.

**Large screens and resizing** (G-a16, G-a17)
- Apps targeting Android 16 (API 36) lose their orientation, resizability and aspect-ratio restrictions on displays at least 600 dp wide (smallest width).
- Android 17 (API 37, released 2026-06-16) removes the opt-out; games are exempt.
- Design every screen to work at any window size and posture, including split screen and floating windows.

**Edge-to-edge** (G-a16, G-e2e)
- Android 15 enforced edge-to-edge for apps targeting API 35, and Android 16 removed the opt-out for API 36. Content draws behind the status bar and the navigation bar.
- System bars:
  - System bars are transparent. Three-button navigation gets a translucent scrim; use it over scrolling content.
  - Pad interactive content by the system insets so nothing tappable sits under a bar.

**Back** (G-a16, G-gestures, G-appbars)
- Predictive back:
  - For apps targeting API 36 on Android 16, the predictive back animations (back-to-home, cross-task, cross-activity) are on by default.
  - The system no longer calls the old back callback.
  - A back gesture previews where it leads.
- Back reaches a predictable destination from every screen.
- Pushed screens show a back arrow in the app bar's leading slot.
- Never place touch gestures or drag targets inside the system gesture areas at the screen edges.
- Bottom sheets, side sheets, search and the modal expanded rail have their own predictive back animations. (G-back, G-navrail)
- Keep the user's work by saving drafts instead of intercepting back to hold people on a screen. (judgment)

## 4. Navigation: bar, rail, drawer

**Navigation bar** (compact windows; G-navbar, G-breakpoints)
- Three to five destinations at the bottom of the window. Each one has an icon and a label, and labels are always shown.
- The Expressive bar is shorter (64 dp instead of 80 dp). In windows 600 dp and wider, items can sit horizontally (icon beside label).
- Selection uses more than color: a filled icon, or a heavier icon when no filled version exists.
- Labels stay fully visible at 2× text size and may wrap.
- Badges come in small (a dot) and large (a count).

**Navigation rail** (medium and wider windows; G-navrail)
- Variants: collapsed (3–7 destinations plus an optional FAB, never hidden) or expanded (standard beside content, or modal over content with a scrim).
  - The expanded rail opens from a menu icon.
  - The menu icon and FAB are top-aligned; the rail is always vertical.
- Never show a navigation rail and a navigation bar at the same time.
- Choosing between them:
  - Compact windows use the navigation bar.
  - Medium windows use the rail, or keep the bar when there are few destinations.
  - More than five destinations: use a modal expanded rail.
- Every item has a one-word label. Destinations stay fixed while content scrolls.

**Navigation drawer** (G-drawer)
- "No longer recommended in the Material 3 Expressive update". The expanded navigation rail replaces it.
- A hamburger that opens a drawer is not a phone navigation pattern.

## 5. App bars and search

**App bars** (the component was renamed from "top app bar" to "app bar"; G-appbars)

| Variant | Use | Headline style |
|---|---|---|
| Search app bar | Home pages where search is key | Body large (hint text) |
| Small | Dense layouts, or after scrolling | Title large |
| Medium flexible | A larger headline; collapses to small on scroll | Headline medium |
| Large flexible | Emphasizing the page headline | Display small |

- Actions:
  - Show one action, two if necessary: the essentials for this page.
  - Avoid an overflow menu in the app bar when possible.
  - Never use several filled or tonal buttons in an app bar.
- Navigation: the leading slot holds navigation such as Back or a menu icon.
- Color: the app bar starts in the background color and fills with a contrasting color when content scrolls under it.
  - Keep the default height and the full window width.
- Flexible bars can show a subtitle and wrap the headline to two lines. Once collapsed, they stay small until the page scrolls back to the top.
- Never let an app bar turn into a search app bar on scroll.

**Search** (G-search, G-appbars)
- Choose the entry point by role:
  - Search is the primary, global function: a search app bar.
  - Search covers one view ("Search your messages"): a search bar.
  - Search is secondary: a search icon button.
- The search app bar opens the search view: full screen in compact windows, docked (a list below the bar with a scrim) in larger windows.
- The hint text includes the word "Search".
- Trailing items:
  - A search app bar on mobile: up to two trailing icons, plus an optional avatar.
  - A search bar: one or two trailing icon buttons, or an avatar plus at most one icon.
- The search bar scrolls away with content and returns when people scroll up.
- The back icon releases focus, dismisses results, and restores the bar.

## 6. Toolbars

(G-toolbars)

**Variants**
- Docked toolbar: spans the full width at the bottom, for global actions that stay the same across pages. It replaces the bottom app bar, and its container has no rounded corners.
- Floating toolbar: floats above content, for contextual actions on this page.
  - Horizontal toolbars keep at least 16 dp from the window edge.
  - Vertical toolbars keep at least 24 dp and are not for compact windows.
- Color: standard (low emphasis, keeps attention on content) or vibrant (high emphasis; can signal a temporary mode such as editing).

**Placement**
- Never show a toolbar and a navigation bar at the same time. "Show the navigation bar on primary pages, and toolbars on subsequent pages with actions."
- Use one toolbar in compact windows. When more actions are needed, use an overflow menu instead of hiding the container off-screen.

**Size and targets**
- Toolbars are 64 dp tall with at least 16 dp of outside padding.
- Every element has a 48×48 dp target.

**Emphasis**
- Emphasize one action at a time. A FAB may sit next to a floating toolbar as the single high-emphasis action.
- Never pair an emphasized button with a FAB.

**Scrolling**
- A floating toolbar may stay, leave the screen, or collapse into a single high-emphasis action.
- It never both collapses and leaves.

## 7. FAB, extended FAB, FAB menu

**FAB** (G-fab)
- Use it for "the most important action on a screen" (Create, Reply).
- Show at most one per screen. Not every screen needs one.
- Never use it for minor or destructive actions, for toolbar-style controls, or on individual cards.
- Sizes:
  - The FAB.
  - The medium FAB: "most recommended"; the size for mobile layouts.
  - The large FAB: tablets and large screens.
  - The small FAB is no longer recommended.
- Placement:
  - Phones: the lower right corner, above the navigation bar (or nested in it).
  - Large screens: the upper left, in the navigation rail.
- Behavior:
  - It uses a filled icon and keeps its position while content scrolls.
  - When tabs switch, it briefly disappears and returns.

**Extended FAB** (G-efab, G-fab)
- Use it instead of a FAB when a label is needed to understand the action. Show one at a time.
- Sizes: small 56 dp, medium 80 dp, large 96 dp. Margins are 16 dp.
- It can collapse into a FAB while content scrolls and expand again at the end of the content.
- Its accessibility label starts with the same word as its visible label.

**FAB menu** (G-fabmenu)
- It opens from a FAB to show 2–6 related actions in the same place as the FAB.
- It replaces the speed dial. Never open one from an extended FAB.

## 8. Buttons, button groups, split buttons

**Buttons** (G-buttons)
- Expressive buttons:
  - Sizes: XS, S (default), M, L, XL.
  - Shapes: round or square.
  - Shapes morph on press and on selection.
- Emphasis:
  - The filled button is "the most prominent button after the FAB", for final or unblocking actions.
  - Tonal is less prominent. Elevated appears only when a patterned background needs separation.
  - Outlined is for important non-primary actions; text for non-essential actions.
- Arrangement: "Each screen should contain a single prominent button for the primary action." Put buttons side by side when there is room, and use no more than three in one arrangement.
- Icon buttons: XS 32 dp, S 40 dp (default), M 56 dp, L 96 dp, XL 136 dp.
  - Extra-small and small icon buttons keep a 48×48 dp target.
  - A toggle icon button shows selection by a shape change, not by color alone.

**Button groups** (G-buttongroups, G-segmented)
- A standard button group shows several key actions.
- A connected button group shows related options and switches what the page shows. It replaces segmented buttons and supports single-select, multi-select and selection-required.
- Each button keeps a 48×48 dp target.

**Split buttons** (G-split)
- A leading button performs the action, and a trailing menu button offers related options.
- Every split button has a trailing menu icon and a 48 dp tall target.

## 9. Sheets, dialogs, snackbars, menus

**Bottom sheets** (G-bottomsheets)
- Use them for secondary content, not the app's main content.
- Modal sheets block the rest of the app until confirmed or dismissed. Standard sheets coexist with the main content (for example a player).
- Shape and size:
  - 28 dp top corners and a maximum width of 640 dp.
  - Above 640 dp, keep 56 dp top and side margins.
  - An optional drag handle has a 48 dp target.
- On mobile, a modal sheet can replace a menu or a simple dialog when there are many actions or actions need descriptions.

**Dialogs** (G-dialogs, G-breakpoints)
- Basic dialogs interrupt with urgent information or decisions, such as a confirmation.
- Full-screen dialogs host a series of tasks, such as create or edit on phones. They confirm with Save or Create and close with an icon.
- Use dialogs sparingly. Less critical information appears without blocking, in the flow of content.
- On Android, a headline still fits in four lines at 200% text size.

**Snackbars** (G-snackbar)
- A snackbar is a short, non-blocking update at the bottom: one at a time, one action at most (Undo for reversible changes).
- Content:
  - One line, two at most in compact windows.
  - No icons, no links, and no filled or elevated action buttons.
- Placement: above the FAB and never in front of navigation components. It never moves the FAB with it.
- Timing: without an action it dismisses after 4–10 seconds; with an action it stays until people act or dismiss.
- Accessibility: announce politely and never move focus. The snackbar is never the only way to reach a core function.

**Menus** (G-menus)
- A menu shows a temporary set of actions. Vertical menus are recommended for new designs.
- Use vibrant menus sparingly and at most one or two gaps per menu. Targets are 48×48 dp.
- On small screens, adapt menus into bottom sheets.
- Context menus list extra actions for an item. A long press on an item enters selection mode. (G-menus, G-selection)

## 10. Chips, tabs, lists, cards, text fields

**Chips** (G-chips)
- Chips come in sets, never alone. They help people enter information, make selections, filter content, or trigger actions.
- Filter chips filter content. A selected filter chip shows a leading checkmark.
- All chip sets on a page are single-select or all are multi-select.
- Labels have 20 characters or fewer, with 8 dp between chips and a 48 dp target.
- Chips support the current task. Buttons move people forward.

**Tabs** (G-tabs)
- Primary tabs sit under the app bar and show the main content destinations.
- Secondary tabs separate related content inside a content area, below primary tabs.

**Lists** (G-lists, G-gestures)
- Lists come in standard and segmented styles.
  - Contained lists use gaps. Dividers appear only where stronger separation is needed.
- Supporting text runs one to three lines. Lists run edge to edge in compact windows.
- A swipe can reveal item actions only if another path reaches the same actions.

**Cards** (G-cards)
- Use cards to contain related elements.
- Don't force content into cards when spacing, headlines or dividers give a simpler hierarchy.
- Filter and sort controls sit outside the card collection.

**Text fields** (G-textfields)
- Text fields are filled or outlined; use one style per form. (judgment)
- Supporting text and error text sit under the field.

## 11. Loading and progress

(G-loading, G-progress)

**Choosing an indicator**

| Expected wait | Indicator |
|---|---|
| Under 200 ms | None |
| 200 ms to 5 s | Loading indicator (a looping shape morph) |
| Over 5 s, or progress known | Progress indicator (linear or circular, determinate when progress is known) |

**Loading indicator rules**
- Never turn a loading indicator into a progress indicator.
- Size: 48 dp by default, from 24 to 240 dp depending on placement. Use the contained version over other content.
- Loading more items: place the indicator where the new content will appear.
- Pull to refresh:
  - It uses the contained loading indicator, for dynamic content that updates often.
  - The pull must pass a threshold, and the indicator stays visible until the refresh finishes.
- Inside buttons: a loading indicator may replace a button's content while its action runs.

**Progress indicators**
- Expressive progress indicators can be wavy (for longer processes) with a thicker track.

## 12. Accessibility and haptics

**Accessibility** (G-structure, G-a11y, G-a14font, G-navbar, G-snackbar, G-efab)
- Touch targets:
  - Every target is at least 48×48 dp, including extra-small and small buttons, chips and toolbar items.
  - Keep 8 dp or more between targets.
- Text:
  - Text scales to 200%. Navigation labels stay fully visible at 2× and may wrap.
  - Dialog headlines fit in four lines at 200%.
- Selection and state never rely on color alone: use a filled or heavier icon, a checkmark, or a shape change.
- Screen readers:
  - Every icon-only control has a label describing its purpose (Search, not "magnifying glass"), without the role word ("button").
  - Labels in a list are unique. Decorative images are hidden. Related content is grouped so it reads as one item.
  - Headings and pane titles are marked.
  - An extended FAB's label starts with its visible word. Snackbars are announced politely without moving focus.
- Contrast: 4.5:1 for small text; 3:1 for large text, graphics and button containers against their background.
- Expressive tactics never stack: too many at once distract. (G-usability)

**Haptics** (G-haptics)
- Haptics have three purposes: notify, confirm a state change after an action, and delight. Too much vibration is annoying and leads people to turn haptics off.
- Use the platform's action-oriented haptic constants so effects match the action across the device. The platform also falls back when a device cannot play a richer effect.
- Prefer clear and rich haptics. "Given the choice of buzzy haptics or no haptics for touch feedback, choose no haptics." Avoid long legacy one-shot vibrations.
- "Less is more":
  - Very frequent events (scrolling, moving a text handle) get very subtle effects.
  - Important events (refreshing, submitting) get stronger ones than toggles.
  - The same interaction always gets the same effect.
- Design the visual, audio and haptic feedback for an event together; haptics out of sync with the visuals feel unsettling.
- Material itself has no dedicated haptics guidance beyond this platform page. (G-haptics)

## 13. API pins

Name an API only where it fixes a pattern. Material on Android is Compose-first: the Views library (MDC-Android) is in maintenance mode, and 1.14 is its final stable release. (G-compose-first)

Release status of Compose Material 3 on 2026-10-12 (G-compose-rel):
- 1.4.0 is the stable line; 1.5.0-beta01 shipped on 2026-10-07.
- The 1.4.x line removed every API tagged `@ExperimentalMaterial3ExpressiveApi`, so the Expressive components ship in 1.5.0.
- The table lists, from each signature in the 1.5.0-beta01 reference (G-compose-ref), whether the symbol still needs an experimental opt-in.

| Pattern | Compose Material 3 | Opt-in needed |
|---|---|---|
| Flexible navigation bar | `ShortNavigationBar`, `ShortNavigationBarItem` | No |
| Navigation rail (collapsed or expanded; modal) | `WideNavigationRail`, `ModalWideNavigationRail` | No |
| Bar or rail chosen by window size | `NavigationSuiteScaffold` (adaptive navigation suite artifact) | No |
| Small app bar | `TopAppBar`, `CenterAlignedTopAppBar` | No |
| Flexible app bars | `MediumFlexibleTopAppBar`, `LargeFlexibleTopAppBar` | No |
| Search app bar | `AppBarWithSearch` | Yes (`@ExperimentalMaterial3Api`) |
| Search bar and search view | `SearchBar`, `ExpandedFullScreenSearchBar`, `ExpandedDockedSearchBar` | Some `SearchBar` overloads |
| Docked toolbar | `FlexibleBottomAppBar` (the closest match; inference) | No |
| Floating toolbar | `HorizontalFloatingToolbar`, `VerticalFloatingToolbar` | No |
| FAB sizes | `FloatingActionButton`, `MediumFloatingActionButton`, `LargeFloatingActionButton` | No |
| Extended FAB | `SmallExtendedFloatingActionButton`, `MediumExtendedFloatingActionButton`, `LargeExtendedFloatingActionButton` | No |
| FAB menu | `FloatingActionButtonMenu` with `ToggleFloatingActionButton` | No |
| Toggle buttons that morph | `ToggleButton` | No |
| Button group | `ButtonGroup` | No |
| Split button | `SplitButtonLayout` (the 1.5.0 release notes deprecate it for a `SplitButton` whose reference page was not found) | No |
| Modal bottom sheet | `ModalBottomSheet` | Yes (`@ExperimentalMaterial3Api`) |
| Loading indicator | `LoadingIndicator`, `ContainedLoadingIndicator` | Yes (`@ExperimentalMaterial3ExpressiveApi`) |
| Wavy progress | `LinearWavyProgressIndicator`, `CircularWavyProgressIndicator` | No |
| Pull to refresh | `PullToRefreshBox` | No |
| Filter chips | `FilterChip` | No |
| Primary and secondary tabs | `PrimaryTabRow`, `SecondaryTabRow` | No |
| Expressive theme | `MaterialExpressiveTheme` | No |
| Motion schemes and springs | `MotionScheme.expressive()`, `MotionScheme.standard()`; `defaultSpatialSpec()`, `defaultEffectsSpec()` with fast and slow variants | No |
| Haptic feedback | `HapticFeedbackType` (`Confirm`, `Reject`, `ToggleOn`, `ToggleOff`, `LongPress`, `ContextClick`, `SegmentTick`, `GestureThresholdActivate`, …) in Compose UI | No |
