# Settings screen

The standard for a screen where people find and change how the product works for them. It adds to SKILL.md, app.md, and [../components.md](../components.md), which still apply.

## One component tree

Phone and PC run the same components, routes, and markup:

- Width decides only how many panes show, through one container query on the settings root. There is no phone-only settings component, sheet, or route.
- Input method decides only control size, through the touch rules in SKILL.md (Accessibility). A settings screen is a screen for working through content, so under touch it keeps this layout and has no bottom action bar ([../components.md](../components.md), Buttons).

## Layout and routes

- The root is `@container`. From `@min-[600px]:` it shows two panes: the category list at `w-56` (224px) and the settings column beside it. 600px is that list plus 376px, so the settings column is never narrower than a phone screen. Below 600px it shows one pane at a time.
- Routes: `/settings` and `/settings/<category>`. On one pane, `/settings` shows the category list and a category route shows its settings. On two panes, `/settings` shows the list with the first category open, and choosing a category pushes its route. Back follows the fixed-hierarchy rule in [../components.md](../components.md) (Navigation): it goes to `/settings`.
- A search field sits at the top of the root, above both panes, at every width. `/` focuses it, with the badge from Keyboard hints in app.md. The query lives in the URL (`?q=`). It matches setting names, descriptions, and the words people use for them (`dark` and `night` find Theme). Results replace the settings column with working rows, each under its path (`Appearance › Theme`).
- Categories are named after what people want to do (Account, Notifications, Appearance, Privacy & Security), at most 8. Settings sit at most two levels deep: category, then setting. A setting that needs more than one row of controls opens its own route, `/settings/<category>/<setting>`. When a category holds rarely used settings, they go in one `Collapsible` named `Advanced` at its bottom.
- Account actions that are not settings (Sign out, Delete account) sit at the bottom of Account, under their own group title. An irreversible one asks in an `AlertDialog`.
- Loading follows Loading Scope in app.md: the first load shows a `Skeleton` shaped like the rows, and a category change replaces only the settings column.

## Rows

- A row holds the label (`text-body` weight 500), a one-line description (`text-caption text-muted-foreground`), and the control at the right. Rows sit in boxes under sentence-case group titles.
- The description ends with the default value whenever the setting has one: `Default: Auto`.
- The control follows Selection controls in [../components.md](../components.md). Every change applies at once, and the screen has no Save button. A text field saves on blur and on Enter, and shows pending and saved states at the field (Feedback in app.md).
- A setting that depends on another stays visible and disabled, and its description says how to enable it (`Turn on Notifications to change this`).
- When the product stores some settings per device, those rows carry a `This device` badge, and the rest carry none.

## Changed settings and reset

- A setting that has a default is changed when the product has a stored value for it. Choosing the default through the control deletes the stored value, so a setting never stays changed while it shows its default. A setting without a default (Name, Email) is never changed and has no reset.
- A changed setting shows a `Modified` status badge after its description, and a reset icon button between the description and the control, `gap-2` from the control:
  - `variant="ghost"`, 28×28 with a fine pointer, and under touch 36×36 with `relative touch-hit` (Accessibility in SKILL.md).
  - The icon set's rotate-counterclockwise icon in `text-muted-foreground`. The button is not destructive, because Undo brings the value back.
  - `aria-label` and a tooltip with the same text: `Reset Language to default (Auto)`.
  - Always visible while the setting is changed, never on hover only.
- Pressing it deletes that setting's stored value, applies the default at once, and shows an Undo toast (User control in app.md). It asks for no confirmation. Focus moves to the setting's control.
- Each reset control acts on exactly one setting. To return several settings, the person resets each one from the changed view.
- The category list shows `N changed` at the right of each category that has changed settings, in `text-caption text-muted-foreground`.
- `Show changed settings`, a link in each category header, opens `/settings/changed`: every changed setting as its full row, grouped by category. When nothing is changed, it shows the empty state `Every setting uses its default. Settings you change show up here.`
- When a setting is stored per device, its reset deletes only this device's value.
