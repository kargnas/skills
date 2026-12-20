# Review checklist

Run this checklist against every frame, mockup, screenshot or screen description, one platform at a time.
- Report each failure as `[iOS|Android|both] problem — rule (source key) — fix`, most severe first.
- "N/A" is a valid answer; a skipped item is not.

Severity:
- **High:** a navigation or primary-action error, unreadable text, an inaccessible target, or data shown wrongly.
- **Medium:** a pattern or state error.
- **Low:** polish.

## A. Job and structure (both)

- [ ] The screen's job fits in one sentence, and exactly one primary action is visually dominant. (A-principles, A-buttons)
- [ ] The most important content sits at the top leading area. Secondary detail sits one level deeper (progressive disclosure). (A-layout)
- [ ] Both platforms show the same destinations, content order and functions. Only components and placement differ. (W25-356)
- [ ] No frame mixes platforms: no iOS controls in an Android frame, no Material controls in an iOS frame. (judgment)
- [ ] The spec names native components only. No cross-platform toolkit, hybrid shell, embedded web content or web code is proposed or named. (house rule)

## B. Content and states (both)

- [ ] First load: bars render at once, and the content region shows a loading indicator or placeholders. There is no blank screen and no whole-screen spinner. (A-loading, house rule)
- [ ] Pull to refresh keeps rows and shows the platform refresh indicator. A changed filter, sort, scope or query clears the affected region and shows its loading state. (A-progress, house rule)
- [ ] The empty state explains why and offers a next step. "Nothing yet" and "no results" have different copy. (A-writing)
- [ ] Errors: with nothing cached, the region shows an error state with retry. With content, the content stays and a non-blocking label or message appears. No alert is used for information. (A-alerts)
- [ ] Every async action shows progress where it was triggered. A delayed button shows its own activity indicator. (A-buttons, A-progress)
- [ ] No metric, stat or KPI tiles. (house rule)
- [ ] No colored left accent border on any card, row or navigation item. (house rule)
- [ ] Copy uses verbs on buttons, specific error text placed next to the problem, and no "Error" or "OK" for a choice. (A-writing, A-alerts)

## C. Layout, type and color (both)

- [ ] Margins and padding match across sibling components with the same purpose. A component has equal padding on opposite sides unless the platform component defines otherwise. (house rule, A-layout)
- [ ] Every text element maps to a platform text style or type-scale role, with no free sizes. A screen usually uses 4 roles or fewer. (A-type, judgment)
- [ ] Text scales: iOS Dynamic Type including accessibility sizes, Android font scale up to 200%. The layout stacks or wraps instead of truncating. (A-type, A-a11y)
- [ ] Colors are semantic or role-based, with light and dark variants. Color is never the only signal. (A-color, A-a11y)
- [ ] Contrast is at least 4.5:1 for body text and 3:1 for large or bold text and essential icons. (A-a11y)
- [ ] Every icon-only control has an accessible label. Every gesture has a visible alternative. (A-a11y)

## D. iOS and iPadOS (Liquid Glass)

- [ ] Glass appears only on navigation and controls: tab bar, toolbars, sidebar, sheets, floating controls. It never appears on cards, rows or backgrounds, and never glass on glass. (A-materials, W25-219)
- [ ] The clear glass variant appears only over media-rich content with a dimming layer and bold, bright foreground; regular is used everywhere else. The two never mix. (W25-219)
- [ ] The tab bar has destinations only, all labeled, none disabled or hidden, with no compose, add or checkout tab. The accessory holds only a persistent feature. (A-tabbars, W25-356)
- [ ] A prominent tab (iOS 27) is a destination, such as Search with the button appearance, never an action. (A-tabbars, judgment)
- [ ] The primary action is a single `.prominent` item on the trailing side of a toolbar. There is no floating action button. (A-toolbars)
- [ ] Toolbar:
  - [ ] It has at most three groups.
  - [ ] Text items are not adjacent to symbol items.
  - [ ] Symbols are borderless.
  - [ ] Back and Close use the standard symbols, not words.
  - [ ] The title is under 15 characters and is not the app name.
  - (A-toolbars)
- [ ] Bars have no custom solid or tinted background. The scroll edge effect separates bars from content, with one effect per view. Brand color lives in the content layer. (A-toolbars, A-scroll, A-branding)
- [ ] Search uses one clear entry point (tab, bottom toolbar, top toolbar or inline) that matches its scope. Placeholder text names the scope. (A-search)
- [ ] Sheets:
  - [ ] One sheet at a time; Cancel on the leading side and Done on the trailing side.
  - [ ] A grabber appears when the sheet is resizable.
  - [ ] A compose sheet opens at full height.
  - [ ] Dismissing with unsaved changes asks with an action sheet.
  - (A-sheets)
- [ ] Destructive confirmation follows the right pattern:
  - [ ] An undoable action has no alert.
  - [ ] Choices after an intentional action use an action sheet with the destructive choice on top.
  - [ ] The alert title is specific, with verb buttons and "Cancel".
  - (A-alerts, A-actionsheets)
- [ ] Context menu:
  - [ ] It has at most about three groups.
  - [ ] Destructive items come last and are marked.
  - [ ] Every item also exists in the main interface.
  - (A-contextmenus)
- [ ] Type uses SF Pro text styles, nothing below 11 pt, and no Ultralight, Thin or Light weights. (A-type)
- [ ] Touch targets are at least 44×44 pt, with about 12 pt spacing around bezeled controls and about 24 pt around borderless ones. (A-buttons, A-a11y)
- [ ] Icons are SF Symbols, filled in the tab bar and outline in toolbars, using standard symbols for common actions. (A-symbols)
- [ ] Reduce Transparency, Increase Contrast and Reduce Motion each produce a usable screen. Custom motion uses fades under Reduce Motion. (W25-219, A-a11y)
- [ ] iPad and resizing:
  - [ ] Layout follows size class, not device.
  - [ ] Functions stay the same at every width.
  - [ ] The tab bar can adapt to a sidebar where useful.
  - [ ] On iPhone Duo, toolbars and tab bars stay system components so they can move to the side.
  - (A-layout, A-sidebars, A-duo)

## E. Android (Material 3 Expressive)

- [ ] No retired component appears: navigation drawer, baseline rail, baseline medium or large app bar, bottom app bar, small FAB, segmented buttons, speed dial. (G-blog, google.md section 1)
- [ ] Navigation:
  - [ ] Compact windows use a navigation bar with 3–5 labeled destinations; medium and wider use a navigation rail.
  - [ ] More than five destinations use a modal expanded rail.
  - [ ] A rail and a bar never appear together. (G-navbar, G-navrail)
- [ ] Secondary pages with actions use a toolbar instead of the navigation bar, never both at once. Only one toolbar appears in compact windows. (G-toolbars)
- [ ] Primary action:
  - [ ] At most one FAB, used for the most important, non-destructive action, at the lower right on phones (a medium FAB). An extended FAB appears when a label is needed.
  - [ ] No other emphasized button competes with the FAB. (G-fab, G-efab, G-toolbars)
- [ ] App bar:
  - [ ] It carries one action, two if necessary, and avoids an overflow menu.
  - [ ] The navigation icon is in the leading slot.
  - [ ] It starts in the background color and fills on scroll.
  - [ ] Flexible bars collapse to small on scroll. (G-appbars)
- [ ] Search:
  - [ ] Global search uses a search app bar whose hint includes "Search".
  - [ ] It opens a full-screen search view in compact windows.
  - [ ] Trailing items stay within limits: one or two icons, or an avatar plus one. (G-search, G-appbars)
- [ ] Switching views:
  - [ ] Sibling content destinations use primary tabs.
  - [ ] Options that change what the page shows use a connected button group.
  - [ ] Filters use a set of filter chips, all single-select or all multi-select. (G-tabs, G-buttongroups, G-chips)
- [ ] Confirmation:
  - [ ] Reversible actions use a snackbar with Undo: one at a time, above the FAB, never over navigation.
  - [ ] Blocking decisions use a basic dialog.
  - [ ] Create and edit flows on phones use a full-screen dialog with Save. (G-snackbar, G-dialogs)
- [ ] Loading:
  - [ ] No indicator under 200 ms. A loading indicator covers 200 ms to 5 s.
  - [ ] A progress indicator covers longer or measurable work, and a loading indicator never turns into one.
  - [ ] Pull to refresh uses the contained loading indicator. (G-loading)
- [ ] Every interactive element, chip and toolbar item has a 48×48 dp target. Chips keep 8 dp spacing. (G-toolbars, G-chips, G-structure)
- [ ] Cards hold related content only. Filter and sort controls sit outside the card collection. (G-cards)
- [ ] Expressive emphasis (large type, shape morphs, vibrant color) appears in at most one or two hero moments in the product. (G-blog)
- [ ] Colors come from roles: surface, the surface containers, on-surface and on-surface-variant for text, primary container for the FAB, outline-variant for dividers. The screen works with dynamic color, with no fixed values in components. (G-color)
- [ ] Type uses the M3 type scale in sp. Emphasized styles appear only on selection, actions, headlines and editorial moments, never on body copy. The screen works at 200% font scale. (G-type, G-a14font)
- [ ] Edge-to-edge:
  - [ ] Content draws behind transparent system bars, with interactive content padded by the insets.
  - [ ] Three-button navigation keeps its translucent scrim over scrolling content.
  - (G-a16, G-e2e)
- [ ] Back:
  - [ ] Every screen has a predictable back destination for predictive back.
  - [ ] Pushed screens show a back arrow in the app bar's leading slot.
  - [ ] Unsaved work is kept as a draft rather than blocking back. (G-a16, G-appbars, judgment)
- [ ] Every screen works at any window size and orientation; there is no orientation lock on large screens. Medium and wider windows get a rail and, where useful, two panes. (G-a16, G-a17, G-wsc)
- [ ] Motion:
  - [ ] One scheme serves most of the product: expressive by default, standard for utilitarian products. Swaps happen only to emphasize key moments.
  - [ ] Spatial springs move bounds and shape; effects springs change color and opacity.
  - [ ] The reduced-animation setting removes decorative motion. (G-motion, G-transitions)
- [ ] Haptics use the platform's action-oriented constants, and there is no buzzy vibration for touch feedback. (G-haptics)
- [ ] No iOS idioms: no glass bars, no iOS chevron, no iOS segmented control or action sheet styling. (judgment)
