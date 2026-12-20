# Apple: Liquid Glass rules for iPhone and iPad (iOS/iPadOS 26–27)

Last verified 2026-10-12. Keys in parentheses resolve in `sources.md`. `(judgment)` marks a rule this skill adds; `(house rule)` marks a rule the skill owner set.

## Contents
1. Two layers: content and glass
2. Tab bar
3. Toolbars and the navigation bar
4. Search
5. Sheets, alerts, action sheets, menus
6. Buttons and controls
7. Typography
8. Color and SF Symbols
9. Layout and reach
10. Motion and haptics
11. Accessibility
12. iPad, resizing and iPhone Duo
13. API pins

## 1. Two layers: content and glass

- The interface has two layers. The content layer holds your content and your brand. The glass layer holds navigation and controls (tab bars, toolbars, sidebars, sheets) and floats above content. (A-materials, W26-251)
- Liquid Glass "is best reserved for the navigation layer". Never use it for content: cards, feed rows, list cells, backgrounds. Use a standard material (ultra-thin, thin, regular, thick) when content needs a material. Exception: sliders and toggles take on glass only while being touched. (W25-219, A-materials)
- "Always avoid glass on glass." Never stack a glass element on another glass element. (W25-219)
- Standard components adopt glass automatically. Apply glass to a custom control only for the few most important functional elements. (A-materials)
- Two variants, never mixed. Regular works everywhere and is what system components use. Clear is allowed only when all three hold: the element sits over media-rich content; a dimming layer will not harm that content; the content on top of the glass is bold and bright. Over bright content, add a dark dimming layer at about 35% opacity. (W25-219, A-materials)
- People choose how Liquid Glass looks: iOS 27 adds a Settings slider from fully clear to fully tinted, and accessibility settings change it too. Controls on glass must stay legible at both ends of that range. (A-materials, A-ios27-news)
- Glass has no color of its own. Tint only primary actions and status, tint the background rather than the symbol, and never tint several controls. Over colorful content, keep tab bar and toolbar labels monochrome. Tint conveys meaning, never decoration. (A-color, W25-219, W25-323)
- Brand color goes into the content layer, where it scrolls under the glass and gets picked up dynamically. Do not paint solid brand-colored bars. (A-branding, W26-251)
- Separate controls from content with the scroll edge effect, not a solid or semi-opaque bar background. Full-screen backgrounds extend under the bars; use the background extension effect under a sidebar. (A-layout)
- Scroll edge effect: keep the automatic style, use it only where a scroll view sits behind floating controls, and use one per view. It is not decoration. (A-scroll, W25-356)
- Shapes are concentric. There are three shape types: fixed radius, capsule (radius is half the height), and concentric (parent radius minus padding). On iPhone, a floating control is a capsule with extra margin from the screen edge. Custom components in bars need corner radii concentric with the bar. (W25-356, A-toolbars)
- Decide the app's anatomy once and keep it on every device; express hierarchy through layout and grouping, not decoration. (W25-356)

## 2. Tab bar

- A tab bar is for navigation between top-level sections, never for actions. Compose, add and checkout buttons are never tabs. (A-tabbars)
- The tab bar accessory (above the tab bar) holds persistent features only, such as a mini player. Screen-specific actions belong with their content: "a checkout button … belongs with the content it supports". (W25-356, A-tabbars)
- The tab bar stays visible in every section. Only a modal view may cover it. (A-tabbars)
- Use as few tabs as the app needs, avoid the overflow More tab, and keep a default of five or fewer where people can customize tabs. (A-tabbars)
- Never disable or hide a tab. If its section is empty, open the section and explain why. (A-tabbars)
- Label every tab, with a single word where possible. Use SF Symbols; tab bars prefer the filled variant. (A-tabbars, A-symbols)
- Badges mean critical new information only. (A-tabbars)
- On iPhone the tab bar floats at the bottom on glass. It can minimize while people scroll down (iPhone only); a tap on a tab or a scroll to the top restores it. (A-tabbars, A-docs)
- Search can be a dedicated tab at the trailing end. See section 4 for its two styles. (A-tabbars, A-search)
- iOS 27 adds a prominent tab role: a tab set apart from the others that stays visible when the tab bar collapses. Search uses it for the button appearance. (W26-269, W26-278, W26-292, A-docs)
  - A prominent tab is still a destination. Do not use it to launch compose or any other action. (judgment, from A-tabbars)
- iPad: the tab bar sits near the top and can convert to a sidebar (the sidebar-adaptable style). (A-tabbars, A-sidebars)

## 3. Toolbars and the navigation bar

- On iOS the navigation bar is the top toolbar. The HIG folded navigation bar guidance into Toolbars in June 2025. (A-toolbars)
- A toolbar holds three kinds of content: the view's title, navigation (back, forward, search), and actions. (A-toolbars)
- Title: a word or short phrase under 15 characters, never the app's name. A large title shrinks to a standard title on scroll. (A-toolbars)
- Back and Close use the standard symbols, never the words "Back" or "Close". (A-toolbars)
- Actions:
  - Prefer borderless system symbols. Use text only where no symbol fits, such as Edit. (A-toolbars)
  - Never put a text item next to a symbol item without fixed space between them; side by side they read as one button. (A-toolbars, W25-356)
- Groups: leading (back, title, document menu), center (common controls), trailing (important items, search, More menu, primary action). Group by function and frequency, and use at most three groups. (A-toolbars)
- Title menu: the menu attached to the title holds commands that affect the whole document or view, such as Duplicate, Rename and Move. Keep it to those commands. (A-toolbars)
- Primary action: one per view, on the trailing side, with the `.prominent` style. The system tints its background, for example a blue checkmark for Done. (A-toolbars, W25-356)
- Too many items:
  - Move secondary actions into a More menu. (A-toolbars, W25-356)
  - iOS 27 adds per-item visibility priority and an explicit overflow menu container, so the important items stay visible on narrow windows. (W26-269, A-docs)
- Do not add custom bar backgrounds or tinted controls; the content layer and the scroll edge effect give the toolbar its color. (A-toolbars)
- iOS 27: the navigation bar can minimize while people scroll. (W26-269, W26-278)
- Bottom toolbar on iPhone:
  - Use one on screens without a tab bar, for that screen's actions and search (Mail and Notes do this). (A-search, W26-292)
  - In a screen inside a tab bar, the bottom edge belongs to the tab bar and its accessory, so that screen's actions go in the top toolbar. (judgment, from A-tabbars and W25-356)

## 4. Search

Choose one entry point per scope (A-search, A-searching, W26-292):

| Entry point | Use when |
|---|---|
| Search tab, standard style | Search is a destination: a landing page with suggestions, categories and recent items before typing (Apple TV). |
| Search tab, button appearance (prominent) | People want a quick lookup: the keyboard opens at once, and leaving search returns to the previous tab. |
| Bottom toolbar field or button | The screen has a bottom toolbar and search is a priority (Mail, Notes, Settings). Start as a button when the toolbar has more than two other items. |
| Top toolbar button | Content at the bottom must stay visible, or there is no bottom toolbar. |
| Inline field above a list | Search filters only that list; pin it to the top toolbar while scrolling. |

- Give search a primary position when it matters, and keep one place that searches everything. (A-searching)
- Placeholder text states what is searchable, and the current scope stays visible through the placeholder, a scope bar or the title. (A-search, A-searching)
- Start searching as people type. Show recent searches inline when the field gets focus, and suggestions while typing. Let people clear search history. (A-search, A-searching, W26-292)
- Use scope bars for clearly defined categories, defaulting to the broadest scope. Use tokens for common filter terms. (A-search)
- iPad: search goes at the trailing side of the toolbar, at the top of the sidebar to filter it, or in a dedicated tab or sidebar item for discovery. (A-search)

## 5. Sheets, alerts, action sheets, menus

**Sheets** (A-sheets, A-modality, W25-356)
- A sheet is for a scoped task tied to the current context. Show one sheet at a time; close the first before opening a second.
- Long or multistep tasks (editing media, camera) use a full-screen modal instead.
- Single-view sheet: Cancel on the leading edge of the top toolbar, Done on the trailing edge. Never show Done without Cancel or Back, and never show Cancel, Done and Back together.
- Detents: large is full height, medium is about half. Support medium for progressive disclosure; compose sheets (Mail, Messages) open only at full height. Show a grabber on resizable sheets.
- Swipe down dismisses. If there are unsaved changes, ask with an action sheet.
- An interrupting sheet pairs glass with a dimming layer.

**Alerts** (A-alerts, A-feedback)
- Use alerts only for critical, actionable information, never at app launch, and never for common undoable actions, even destructive ones.
- The title describes the situation specifically, not "Error". Use at most three buttons.
- Button titles are verbs ("Delete", "Keep Editing"); use OK only in informational alerts. A cancel button is always titled "Cancel".
- The likely button goes on the trailing side or top. The destructive style marks only a destructive action people did not deliberately choose.

**Action sheets** (A-actionsheets, W25-356)
- Use an action sheet for choices that follow an action people started, such as Delete Draft / Save Draft when leaving a compose sheet. Do not use an alert or a menu for this.
- Destructive choices go at the top, Cancel at the bottom.
- The sheet springs from the control that triggered it.

**Menus and context menus** (A-menus, A-contextmenus, A-pulldown, A-popup)
- Menu item labels are verbs in title-style capitalization. End a label with an ellipsis when the action needs more input.
- Give icons to all items in a group or to none. Use at most one submenu level, with about five items.
- Context menus:
  - Keep them short (about three groups) and show only relevant actions; hide unavailable items rather than dimming them.
  - Put destructive items last and mark them.
  - Every context-menu action is also reachable in the main interface.
- A pull-down button holds related commands such as Sort or Add, with at least three items. Never hide a view's primary actions in one.
- A pop-up button holds mutually exclusive options, has a useful default, and shows the current choice.

## 6. Buttons and controls

**Buttons** (A-buttons, A-a11y)
- Hit region is at least 44×44 pt. A custom button always has a pressed state.
- Use one or two prominent buttons per view. Distinguish the preferred option by style, not by size.
- Roles are normal, primary, cancel and destructive. Never give the primary role to a destructive action.
- A delayed action shows an activity indicator inside the button, with a changed label ("Checking out…").

**Other controls** (A-segmented, A-lists)
- Segmented control:
  - Use it for closely related subviews or choices: about five segments at most on iPhone, equal widths, noun labels, and text or symbols but never both.
  - Separate app sections use the tab bar instead.
- Lists: rows drill in with a disclosure indicator. An info button only reveals details. Swipe actions offer row actions.

**Forms** (A-entering, A-textfields, A-writing)
- Every field has a label and placeholder text. Show the matching keyboard type and a Clear button.
- Validate as people type or when they leave the field, and show the error next to the field in words that say how to fix it.
- Offer choices (pickers, menus) instead of typing where possible, and fill in what the system already knows. Never prefill a password.

**Accounts** (A-accounts)
- Delay sign-in as long as possible and name the authentication method on the button ("Sign In with Face ID").
- Prefer passkeys when you don't use Sign in with Apple. Offer account deletion inside the app.

## 7. Typography

- The system font is SF Pro. Use the built-in text styles so Dynamic Type works. (A-type)
- Default sizes at the Large setting (A-type):

  | Style | pt / leading | Style | pt / leading |
  |---|---|---|---|
  | Large Title | 34/41 | Body | 17/22 |
  | Title 1 | 28/34 | Callout | 16/21 |
  | Title 2 | 22/28 | Subhead | 15/20 |
  | Title 3 | 20/25 | Footnote | 13/18 |
  | Headline (semibold) | 17/22 | Caption 1 / Caption 2 | 12/16, 11/13 |

- Body text defaults to 17 pt; nothing goes below 11 pt. Avoid Ultralight, Thin and Light weights. For emphasis, use the bold trait of a style rather than a new size. (A-type)
- Use as few typefaces as possible. A custom brand font fits headlines; body and captions stay in the system font. (A-type, A-branding)
- Map every text element to a text style; no free point sizes. A single screen rarely needs more than four styles. (judgment)
- Support every Dynamic Type size including the accessibility sizes (200% or more). (A-type, A-a11y)
  - At large sizes, stack side-by-side items, reduce columns and minimize truncation, keeping primary content at the top.
  - Text that should not grow, such as tab labels, need not scale.

## 8. Color and SF Symbols

**Color** (A-color)
- Use the semantic dynamic colors:
  - Text: label, secondaryLabel, tertiaryLabel, quaternaryLabel, placeholderText and link.
  - Separators: separator and opaqueSeparator.
  - Backgrounds: systemBackground with its secondary and tertiary variants, or the grouped set for grouped lists.
- Never hard-code system color values or reuse a color for another meaning (separator color as text, for example).
- Every custom color needs light and dark variants plus an increased-contrast variant, even if the app ships in one appearance.
- One color means one thing. Never convey information by color alone. (A-color, A-a11y)
- Contrast: 4.5:1 for text up to 17 pt, and 3:1 for 18 pt and larger or bold text. (A-a11y)

**SF Symbols** (A-symbols, A-menus, W25-356)
- Use SF Symbols for interface icons: the filled variant in tab bars, outline in toolbars and lists.
- Match symbol weight to adjacent text, and use the standard symbol for common actions (A-icons):

  | Action | Symbol | Action | Symbol |
  |---|---|---|---|
  | Compose | `square.and.pencil` | Add | `plus` |
  | Search | `magnifyingglass` | Filter | `line.3.horizontal.decrease` |
  | Share | `square.and.arrow.up` | More | `ellipsis` |
  | Account | `person.crop.circle` | Done | `checkmark` |
  | Delete | `trash` | Undo | `arrow.uturn.backward` |
- Animate symbols only to communicate. Give custom symbols accessibility labels.

## 9. Layout and reach

- Lay out by size class (compact or regular), never by device type or orientation. (A-layout)
  - Respect safe areas and layout margins, and avoid fixed widths.
  - Keep the same functions at every size; a larger space may show more of them (tab bar to sidebar, overflow items to visible).
- Order content by importance from the top leading corner. Group related items with spacing, containers or separators. Use progressive disclosure for secondary detail. (A-layout)
- Reach: frequent controls belong in the middle or bottom of the screen. Support swipe back and row swipe actions. (A-ios)
- Spacing between controls: about 12 pt around bezeled controls, about 24 pt around borderless ones. (A-a11y)
- Show partial content at an edge so people can tell more is there. Never nest scroll views on the same axis. (A-scroll)

## 10. Motion and haptics

**Motion** (A-motion, A-a11y)
- Add motion only for a purpose. Keep feedback brief and precise, and avoid custom motion on very frequent interactions.
- Motion must be cancellable: never make people wait for an animation.
- A view leaves the way it came in.
- Motion is never the only signal; pair it with haptics or sound.

**Haptics** (A-haptics)
- Standard controls already play haptics.
- For custom feedback, use system patterns only for their documented meaning: notification (success, warning, failure), impact (a physical collision or snap) and selection (a value changing).
- Keep haptics short, sparse, in step with the visual, and optional.

## 11. Accessibility

- System glass adapts automatically, and custom effects must match (W25-219):
  - Reduce Transparency makes glass frostier.
  - Increase Contrast makes it mostly black or white with a border.
  - Reduce Motion removes elasticity.
- With Reduce Motion, custom motion tightens springs, replaces x/y/z movement with fades, and avoids animating blur or depth. (A-a11y)
- Every icon-only control has a VoiceOver label. Every gesture has an on-screen alternative, such as a Close button in addition to swipe-down. (A-a11y)
- Avoid controls that auto-dismiss on a timer. (A-a11y)
- Control size: 44×44 pt by default, 28×28 pt absolute minimum. (A-a11y)

## 12. iPad, resizing and iPhone Duo

- iPad:
  - Prefer a tab bar. Offer the sidebar-adaptable style when there are more sections than fit, and keep the sidebar to two levels or use a split view for list-detail. (A-sidebars, A-tabbars)
  - A toolbar and the tab bar can share the top edge. (A-toolbars)
- iOS 27 makes iPhone apps resizable (iPhone Mirroring, multitasking), so every iPhone layout must work at any width. (W26-269, W26-278, A-layout)
- iPhone Duo is a foldable with an outer display (compact width) and an inner display (regular width). It was announced 2026-09-09 and goes on sale 2026-10-23 with iOS 27.1, so it was not yet on sale at verification. (A-duo-news, A-duo)
  - With system components, toolbars and tab bars move to the side automatically.
  - Back or Close sits at the top of the side bar, followed by prominent actions.
  - Give each toolbar item a title and a symbol. Reserve the ellipsis for the system overflow menu.
  - Keep functions and state identical across displays, and make small adjustments when folding instead of rearranging. (A-duo)

## 13. API pins

Name an API only where it fixes a pattern. Each name below was checked in Apple's developer documentation on 2026-10-12 (A-docs).

| Pattern | SwiftUI | UIKit | Since |
|---|---|---|---|
| Search tab | `Tab(role: .search)` (`TabRole.search`) | `UISearchTab` | iOS 18 |
| Prominent tab | `TabRole.prominent` | `UITabBarController.prominentTabIdentifier` | iOS 27 |
| Tab bar minimizes on scroll | `tabBarMinimizeBehavior(_:)` with `.onScrollDown` | `UITabBarController.tabBarMinimizeBehavior` | iOS 26 |
| Tab bar accessory | `tabViewBottomAccessory(content:)` | `UITabBarController.bottomAccessory` | iOS 26 |
| Tab bar that becomes a sidebar | `SidebarAdaptableTabViewStyle` | `UITabBarController.sidebar` | iOS 18 |
| Toolbar grouping | `ToolbarItemGroup`, `ToolbarSpacer` | `UIBarButtonItem.fixedSpace(_:)` | iOS 14 / 26 |
| Prominent primary action | (none verified) | `UIBarButtonItem.Style.prominent` | iOS 26 |
| Toolbar overflow control | `visibilityPriority(_:)`, `ToolbarOverflowMenu` | (none verified) | iOS 27 |
| Navigation bar minimizes on scroll | `toolbarMinimizationBehavior(_:for:)` | (none verified) | iOS 27 |
| Search in the bottom toolbar | `DefaultToolbarItem(kind:placement:)`, `searchToolbarBehavior(_:)` | (none verified) | iOS 26 |
| Glass on a custom control | `glassEffect(_:in:)`, `GlassEffectContainer`, `Glass.regular` / `.clear` | `UIGlassEffect` | iOS 26 |
| Glass buttons | `.glass`, `.glassProminent` button styles | `UIButton.Configuration.glass()`, `.prominentGlass()` | iOS 26 |
| Scroll edge effect | `scrollEdgeEffectStyle(_:for:)` | `UIScrollEdgeEffect` | iOS 26 |
| Background extension | `backgroundExtensionEffect()` | `UIBackgroundExtensionView` | iOS 26 |
| Concentric corners | `ConcentricRectangle` | (none verified) | iOS 26 |
| Navigation subtitle | `navigationSubtitle(_:)` | `UINavigationItem.subtitle` | iOS 26 |
| Title menu | `toolbarTitleMenu(content:)` | (none verified) | iOS 16 |
| Sheet detents | `presentationDetents(_:)` | `UISheetPresentationController.Detent` | iOS 16 / 15 |
| Action sheet | `confirmationDialog(_:isPresented:titleVisibility:actions:)` | `UIAlertController.Style.actionSheet` | iOS 16 / 8 |
| Context menu with preview | `contextMenu(menuItems:preview:)` | `UIContextMenuInteraction` | iOS 16 / 13 |
| Empty state | `ContentUnavailableView` | (none verified) | iOS 17 |
| Pull to refresh | `refreshable(action:)` | `UIRefreshControl` | iOS 15 / 6 |
| Haptic feedback | `sensoryFeedback(_:trigger:)` | `UIFeedbackGenerator` | iOS 17 / 10 |
