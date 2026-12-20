# Pattern map: one intent, two native renderings

Decide the shared intent first, then render it on each platform. Keys resolve in `sources.md`. Component details are in `apple.md` and `google.md`.

## 1. Top-level navigation

Shared: 3–5 destinations named with short nouns. Each destination keeps its own navigation state.
- **iOS:** a tab bar at the bottom, on glass. Every tab has a label and a filled SF Symbol, and search may be the trailing tab. On iPad the tab bar sits at the top and can adapt to a sidebar. (A-tabbars, A-sidebars)
- **Android:**
  - Compact windows: a navigation bar at the bottom with 3–5 destinations.
  - Medium and wider windows: a navigation rail.
  - More than five destinations: a modal expanded navigation rail.
  - The navigation drawer is no longer recommended under M3 Expressive. (G-navbar, G-navrail, G-drawer)
- **Never:** a hamburger drawer as phone navigation, or an action presented as a destination.

## 2. The screen's primary action (for example compose)

Shared: one primary action per screen. It usually starts a task, such as writing a post.
- **iOS:**
  - Placement: a toolbar item on the trailing side with the prominent style. On a screen inside the tab bar, it goes in the top toolbar. (A-toolbars, judgment)
  - Symbol: compose uses `square.and.pencil`. (A-icons)
  - Result: it opens a full-height sheet with Cancel on the leading side and the confirming action (Post) on the trailing side. (A-sheets)
- **Android:**
  - Placement: a FAB for "the most important action on a screen", or an extended FAB when a label helps.
    - Show one at a time: a medium FAB on phones, at the lower right corner above the navigation bar.
    - Never pair the FAB with another emphasized button. (G-fab, G-efab, G-toolbars)
  - Several related creation actions: a FAB menu (2–6 items). (G-fabmenu)
  - Result: on phones, creation opens a full-screen dialog with a close icon and a confirming action (Save, Create, Post). (G-dialogs)
  - Secondary pages: the navigation bar appears on primary pages, and pages with actions use a toolbar instead, never both. (G-toolbars)
- **Never:** a FAB on iOS, compose as a tab, or two prominent actions on one screen.

## 3. Search

Shared: decide the scope (the whole app or this list) and say it in the placeholder. Show recent searches before typing and suggestions while typing.
- **iOS:** choose the entry point by scope (A-search, W26-292):
  - Global search in a tabbed app: a search tab, either the standard landing page or the prominent button appearance.
  - A screen without a tab bar: search in the bottom toolbar.
  - Search within one list: an inline field above the list.
- **Android:** choose the entry point by role (G-search, G-appbars):
  - Global search: a search app bar with hint text containing "Search". It opens the search view, full screen in compact windows and docked in larger ones.
  - Search within one view: a search bar.
  - Secondary search: a search icon button.

## 4. Switching sibling views or categories

- **iOS:**
  - Two to five closely related views: a segmented control.
  - Separate app sections: the tab bar.
  - A long list of categories: a pop-up button or menu showing the current choice. (A-segmented, A-popup)
- **Android:**
  - Sibling content destinations: primary tabs under the app bar, scrolling horizontally when there are many. Secondary tabs go below primary tabs, inside a content area. (G-tabs)
  - A few options that switch what the page shows: a connected button group. It replaces segmented buttons. (G-buttongroups, G-segmented)

## 5. Contextual actions on an item

- **iOS:** a context menu on touch and hold, with a preview, plus swipe actions on list rows. Every one of these actions is also reachable in the main interface, for example in the detail screen's toolbar. (A-contextmenus, A-lists)
- **Android:**
  - Context menus list extra actions for an item.
  - A long press enters selection mode.
  - Swiping a list item can reveal actions, but a swipeable item needs another path to the same actions, such as a "more" button.
  (G-menus, G-selection, G-gestures, G-lists)

## 6. Filter and sort

Shared: active filters stay visible. Changing a filter or sort clears the results region and shows its loading state. (house rule)
- **iOS:**
  - Sort: a pull-down button in the toolbar, with at least three options.
  - Filter: a menu with checkmarks, or a scope bar and tokens inside search. Use the standard Filter symbol. (A-pulldown, A-popup, A-menus, A-search, A-icons)
- **Android:**
  - Filters: a set of filter chips above the results, outside any card collection. A selected chip shows a checkmark, and all chip sets on a page share single-select or multi-select behavior. (G-chips, G-cards)
  - Sort: a menu. (G-menus, judgment)
  - Long filter forms: a modal bottom sheet. (G-bottomsheets)

## 7. Confirmation

| Situation | iOS | Android |
|---|---|---|
| Reversible action (archive, delete with undo) | No confirmation; offer undo (A-alerts, A-undo) | No confirmation; a snackbar with Undo (G-snackbar) |
| Choices after an intentional action (leaving a draft) | An action sheet from the control: Delete Draft (top, destructive), Save Draft, Cancel (A-actionsheets, A-sheets) | A dialog with explicit verb buttons, or save the draft automatically and say so in a snackbar (G-dialogs, judgment) |
| Unexpected, irreversible data loss | An alert with a specific title, a verb button and Cancel (A-alerts) | A basic dialog with a specific title and verb buttons (G-dialogs) |

## 8. Loading, empty and error states

Use the state rules in `SKILL.md`. Components per platform:
- **iOS:**
  - First load: an activity indicator or placeholder rows.
  - Pull to refresh: the refresh control.
  - Empty: a content-unavailable view with a next step.
  - Error with content cached: a non-intrusive status label, never an alert.
  - Known duration: a determinate progress view. (A-loading, A-progress, A-alerts)
- **Android:**
  - Waits under 200 ms: no indicator.
  - Waits of 200 ms to 5 s: the loading indicator, contained when it sits over content.
  - Waits over 5 s, or known progress: a linear or circular progress indicator.
  - Pull to refresh: the contained loading indicator, visible until the refresh finishes.
  - Loading more items: the indicator goes where the new items will appear.
  - Transient errors: a snackbar with Retry. (G-loading, G-progress, G-snackbar)

## 9. Forms

- **iOS:**
  - Labeled fields, in a grouped list inside a sheet (Cancel and Done) or in a pushed view.
  - Fields show the right keyboard and validate inline.
  - Done or Continue becomes available only when the required data is present. (A-entering, A-textfields, A-sheets)
- **Android:**
  - Text fields, all filled or all outlined within one form, with supporting and error text under each field.
  - On phones, create and edit flows use a full-screen dialog with Save. (G-textfields, G-dialogs; one style per form is judgment)

## 10. Profile and account entry

Shared: delay sign-in until people need an account. Account deletion is reachable inside the app. (A-accounts)
- **iOS:** a Profile tab when the account is a main destination. Otherwise an account button using `person.crop.circle` in the top toolbar. (A-icons, judgment)
- **Android:** a Profile destination in the navigation bar when it is a main destination. Otherwise the account avatar at the trailing end of the search app bar, which the spec allows next to up to two trailing icons. (G-appbars, G-search)

## 11. Back and dismissal

- **iOS:**
  - Pushed screens: the back chevron at the top leading edge, plus edge swipe.
  - Sheets: Cancel or Close, plus swipe down.
  - Never the word "Back". (A-toolbars, A-sheets)
- **Android:**
  - System back (gesture or button) with predictive back animations.
  - Pushed screens: a back arrow as the top app bar's navigation icon.
  - Full-screen dialogs: a close icon.
  - Never block back to keep people on a screen; save the draft instead. (G-back, G-appbars, G-dialogs, judgment)

## 12. Badges and status

- **iOS:** a badge on a tab only for critical information. Status in the toolbar beats an alert. (A-tabbars, A-feedback)
- **Android:** small or large badges on navigation destinations. (G-badges)
