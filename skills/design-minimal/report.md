# Report pages

A report page presents findings, an analysis, or a status to readers who were not part of the work. It is one HTML file with no app shell, router, or build step. Every rule in SKILL.md applies. This file adds how to style the page without shadcn or Tailwind, and how to write it.

## Options

Some rules are optional. The first four rows are rules in this file that shape the page, and each is recommended. Every other option is one file in `report/options/`, and each file there has one row in this table.

| Option | Checklist line | Offer when | Rule |
|---|---|---|---|
| Head facts | List the as-of date, what was examined, and the sources under the title | Always | Head in [Page frame](#page-frame) |
| Contents | Link the section titles in one row under the head | The page has five or more sections | Contents in [Page frame](#page-frame) |
| Conclusion first | Open with the conclusion or what to do now, and title each section with its point | The request and other instructions give no structure | [Sections](#sections) |
| Node graph | Draw linked parts and choices as node graphs | Parts of the content link to each other beyond a single chain or a hierarchy | [Node graph](#node-graph) |
| Inline translation | Show quotes in the page's language, with the original in a tooltip | The page quotes words in a language other than the page's language | [`report/options/inline-translation.md`](report/options/inline-translation.md) |
| Speaker photos | Put each speaker's photo before their quotes; the photos go inside the file | The page quotes people, and photos are available for more than half of them | [`report/options/speaker-photos.md`](report/options/speaker-photos.md) |

1. Before writing the page, check each row's "Offer when" against the content.
2. When one or more options apply, MUST ask the user once, with one checkbox per applicable option, labeled with its checklist line and marked as recommended when the option is. Each checkbox's description shows in a line or two what the option would put on this page, made from this content, such as the actual head lines, section titles, or graph nodes. Put at most four checkboxes in one question, and ask all the questions together. Wait for the answer. Skip the question only when the request already says which options to use, or says to use none.
3. Read the file of every checked option in full before writing the page. An unchecked option is not applied, and its file is not read.
4. A checked option's rules win where they differ from this file.

## Plain CSS

- All CSS sits in one `<style>` block. The markup carries no inline style except the width of a bar in a Bars block; page scripts may set runtime positions or scroll geometry (such as custom properties for a horizontal scroll thumb, a native scrollbar's height, or a checked option's tooltip) while the page runs. The page loads no CSS framework, utility-class runtime, or component library.
- The theme tokens keep their names and values from SKILL.md, declared as custom properties: light values and `color-scheme: light` on `:root`, dark values and `color-scheme: dark` on `:root:not([data-theme="light"])` inside `@media (prefers-color-scheme: dark)`, and the same dark values on `:root[data-theme="dark"]`. Only the tokens the page uses are declared.
- The type scale and `--shadow-card` from the `@theme` block in SKILL.md are plain custom properties on `:root` here. The two dark rules set `--shadow-card: none`.
- `--font-sans` is Inter, then the Noto Sans family for the page's language, then system fonts. `--font-mono` is JetBrains Mono, then system monospace fonts. One Google Fonts stylesheet link loads weights 400, 500, and 600 of those families; the system fonts keep the page readable offline.
- Icons are inline Lucide SVGs, `16px`, `stroke: currentColor`, with `aria-hidden`.
- The theme selector is a `28×28` `relative touch-hit` button in the top bar that cycles System, Light, Dark; a `data-choice` attribute on it picks which of its three SVGs CSS shows. A script in `<head>` copies a stored `light` or `dark` choice to `data-theme` on `<html>` before first paint; System removes the attribute. Every storage call sits in `try`/`catch`.
- `<head>` holds `<meta name="viewport" content="width=device-width, initial-scale=1">`. `html` sets `-webkit-text-size-adjust: 100%`, because iOS enlarges text in landscape otherwise; an app gets this from Tailwind's Preflight. `img` and `video` get `max-width: 100%` and `height: auto`.

SKILL.md writes sizes and colors as Tailwind names. In the page's CSS they read as follows.

| In SKILL.md | In the page |
|---|---|
| `p-4`, `gap-3`, `mt-8`, `h-12` | One unit is 4px: `16px`, `12px`, `32px`, `48px` |
| `text-body`, `text-caption` | `font-size: var(--text-body)`, `var(--text-caption)` |
| `bg-card`, `text-muted-foreground`, `border` | `var(--card)`, `var(--muted-foreground)`, `1px solid var(--border)` |
| `bg-primary/10 dark:bg-primary/14` | `color-mix(in oklch, var(--primary) 10%, transparent)`, and 14% in the two dark rules |
| `shadow-card dark:shadow-none` | `box-shadow: var(--shadow-card)` |
| `font-mono`, `tabular-nums` | `font-family: var(--font-mono)`, `font-variant-numeric: tabular-nums` |
| `text-balance`, `wrap-break-word`, `wrap-anywhere`, `min-w-0` | `text-wrap: balance`, `overflow-wrap: break-word`, `overflow-wrap: anywhere`, `min-width: 0` |
| `@container`, `@md:` | `container-type: inline-size` on the wrapper, `@container (max-width: …)` on its children |
| `pointer-coarse:` | `@media (pointer: coarse)` |
| `hover:` | `:hover` inside `@media (hover: hover)`, so a tap leaves no hover style behind |
| `any-pointer-coarse:` | `@media (any-pointer: coarse)` |
| `forced-colors:bg-[CanvasText]` | `background: CanvasText` inside `@media (forced-colors: active)` |
| `relative touch-hit` | `position: relative` on the control, and the utility's `::before` rule as `.touch-hit::before` inside `@media (any-pointer: coarse)` |
| The focus ring pair | `:focus-visible { outline: 2px solid var(--ring); outline-offset: 2px; }` |

SKILL.md names two status colors that the theme table gives no value for. A report page has no preset or palette to take them from, so it uses these:

| Token | Light | Dark |
|---|---|---|
| `--destructive` (critical) | `oklch(0.577 0.245 27.325)` | `oklch(0.808 0.114 19.571)` |
| `--warning` (amber) | `oklch(0.6 0.14 70)` | `oklch(0.78 0.14 80)` |

Radius is `8px` on cards, tables, and blocks, `6px` on controls, quotes, and code blocks, and `4px` on badges and inline code.

## Page frame

- `<html lang>` names the language the report is written in. The theme button's `aria-label` and tooltip use the same language.
- Top bar: sticky, full width, `h-12`, `px-4`, `bg-background`, `border-b`. It holds the report title in `text-title` weight 600 on one truncated line at the left, and the theme selector at the right.
- Column: the full width of the window, with `p-4`.
- Head: `h1` in `text-title` weight 600, then the head list: the lines that rules put in the head, without markers, in `text-caption text-muted-foreground`. With Head facts checked, it starts with the facts that place the page, such as its as-of date with time zone, what was examined, and which sources were read.
- Contents: with Contents checked, the page lists its `h2` titles as anchor links in one wrapping row under the head, in `text-caption`, with no title above the row. Each anchored heading gets a `scroll-margin-top` of the bar height plus `16px`.
- Section: every `h2` opens one card with `bg-card`, `border`, radius `8px`, `shadow-card`, `p-4`, and `mt-8` above it. `h2` is `text-title` weight 600 with `mb-3`. `h3` is `text-caption` weight 600 in `text-muted-foreground` with `mt-4` and `mb-2`.
- Body: `text-body` with `line-height: 1.65`. Paragraphs and lists end with `mb-3`. Inline code is `font-mono text-caption` on `bg-muted`.
- A page of long prose that is read once from start to finish may set its body text to `text-title` with `line-height: 1.75`. A CSS comment at the top of the `<style>` block records that exception, as the Density scale requires.
- Links are underlined and take `text-foreground`; hover thickens the underline to `2px`. `text-primary` is not used for running text, because it is too dim on the dark background.
- Print: `@media print` hides the top bar and the contents list, removes card borders, shadows, and padding, sets `break-inside: avoid` on cards, and lets tables grow to full width.

## Sections

The reader was not part of the work. The page exists so that this reader understands the subject in one reading, without asking anyone, and knows what to do next. Infer the structure from the content toward that goal: which sections the page needs, in what order, and under what names. Put a term or a setup before the section that relies on it. Leave out a section that would have nothing to say. With Conclusion first checked, start with what the reader needs first, usually the conclusion or what to do now, and give each section one point and a title that states that point. When the request or another instruction already gives a structure, use that one.

The file contains no HTML comments, because they travel with it.

## Blocks

A block sits inside a section card, so it has a border but no shadow.

| Block | Use | Shape |
|---|---|---|
| Key figures | The two to four figures the page rests on | Grid `repeat(auto-fit, minmax(min(240px, 100%), 1fr))` with `gap-3`. Each cell has `p-3`, `border`, and radius `8px`. Label: `text-caption` weight 600 `text-muted-foreground`. Value: `font-mono text-title` weight 600 `tabular-nums`. The value takes `text-kpi` only under the stat-tile rule in SKILL.md |
| Bars | Amounts compared with each other, or the parts of one total | One row per amount with columns `minmax(0, 112px) minmax(0, 1fr) auto` and `gap-3`: the label in `text-muted-foreground`, an `8px` track in `bg-muted` holding a block-level `bg-primary` bar, both with radius `4px`, and the value in `font-mono tabular-nums` aligned right. The bar's width is its share of the largest value, set as an inline `style` percentage. The total row has `border-t`, weight 600, and an empty track cell |
| Timeline | Events in order | A list without markers. Each item is a grid with columns `8px minmax(0, 1fr)` and `gap-x-3`, and every item but the last has `pb-3`. The second column holds the date in `font-mono text-caption text-muted-foreground tabular-nums`, then one sentence for the event on the next line. The item's pseudo-elements draw the rest: in the first column, an `8px` round dot in `bg-muted-foreground` centered on the date's line, and a `2px` line in `border` color that runs behind the dots from each dot's center to the next one's, through the `pb-3` space. The line stops at the last dot |
| Node graph | Parts that link to each other: one blocks, feeds, or branches into another | One inline SVG in a box, as [Node graph](#node-graph) below describes |
| Table | Records | A wrapper with `border`, radius `8px`, `overflow: hidden`, an inner `overflow-x: auto` scroller, and the [horizontal scroll cues](#horizontal-scroll-cues) when its table overflows. A table with three or more columns keeps `min-width: 520px`, so a narrow screen scrolls it inside the wrapper instead of squeezing its columns. Header cells: `text-caption` weight 500 `text-muted-foreground` on `bg-muted`, on one line. Body cells: `px-4 py-2`, top-aligned, `border-t` between rows. Numbers, dates, and identifiers are `font-mono tabular-nums` on one line. A column of amounts is right-aligned together with its header; every other column is left-aligned. A status in a cell is a Badge; other cell text keeps `text-foreground` |
| Badge | A status word beside an item | `font-mono text-micro`, `line-height: 18px`, `px-1.5`, radius `4px`, `border`, `bg-muted`, `text-muted-foreground`. A critical or warning badge keeps the `bg-muted` fill and takes its status color for the text and, mixed at 35% with transparent, for the border. A badge always holds a word |
| Quote | Words taken from a source | Block: `p-3`, `bg-muted`, radius `6px`, no outer margin, then the speaker or source and the time in `text-caption text-muted-foreground`. Inline: quotation marks only. Neither form has a left bar |

### Node graph

With Node graph checked, draw a node graph whenever parts of the content link to each other: a decision or task that blocks others, a choice whose options change other parts or open other choices, work that branches and joins, or a system and what flows between its parts. A reader cannot follow such links in a table or a list, so they go in a graph, and the text of the list becomes node notes and details. A single chain stays a list, or a Timeline when it follows time, and a hierarchy of what belongs where stays a nested list or a table. Count only the links that the content states.

Legibility decides every choice in a node graph. The content picks the direction and the parts: a part appears only when its "When" holds.

Three things always hold:

- The graph is one inline `<svg>` at its real size: `width` and `height` equal its `viewBox`, so its text stays on the type scale. The `viewBox` ends where the drawing ends, with no empty space around it. The markup holds geometry only, and colors come from classes in the `<style>` block.
- Nodes line up in rows and columns, and nothing overlaps: text stays inside its node, an arrow never runs through a node, a label, or a group name, and a label sits beside its arrow, clear of both nodes.
- The graph shows whole in the `800px` window of the width check: it is at most `691px` wide. That is the window less a `17px` scrollbar that takes up space, the column's padding, and the padding and borders of the section card and of the box: `800 - 17 - 32 - 34 - 26`. The box has `border`, radius `8px`, `overflow: hidden`, and an inner scroller with `p-3` and `overflow-x: auto`. The SVG is a block with `margin: 0 auto`, which centers a narrow graph and lets a wide one scroll from its left edge. On a narrower screen the graph scrolls inside the box and shows the [horizontal scroll cues](#horizontal-scroll-cues): edge fade on each hidden side, one nudge, and the minimap strip below the viewport, all hidden when the graph fits.

| Part | When | Shape |
|---|---|---|
| Direction | Always | Left to right or top to bottom, whichever reads better. Left to right holds about four nodes in a row; a longer flow, or one with long names, runs top to bottom |
| Node | Always | A rectangle with `bg-card` fill, a `1px` line in `input` color, and radius `6px`. It holds a name in `text-body` weight 500 and at most one note line in `text-caption text-muted-foreground`. A node with a status (SKILL.md, Status colors) writes the status word as its note, in the status color |
| Arrow | Always | A `1.5px` line in `muted-foreground` color with an arrowhead, straight or with right-angle turns. Its label names what moves along it, in `text-caption text-muted-foreground` |
| Group | Nodes run in the same place | A `bg-muted` rectangle with radius `8px` and no border behind those nodes, with the group's name at a free corner in `text-caption` weight 600 `text-muted-foreground` |
| Change marks | The graph shows what a change did | New: `bg-primary` fill and `primary-foreground` text. Changed: a `1.5px` line in `primary` color. Removed: no fill, a dashed line in `muted-foreground` color, and the name in `text-muted-foreground`. A new arrow takes `primary` color, and a removed arrow is dashed. A key above the box names each mark in use, in `text-caption text-muted-foreground` |
| Details | A node has more to say than its note line holds | Only such a node is a button (`role="button"`, `tabindex="0"`, `aria-pressed`) that a click, Enter, or Space selects, and hover covers it with a rectangle in `accent` color. The selected node gets a `1.5px` ring in `foreground` color, `3px` outside it, so selection never reads as a change mark. Keyboard focus shows on the same ring, in `ring` color at `2px`. A panel under the box (`mt-3`, `p-3`, `border`, radius `8px`) shows the selected node's name in `text-title` weight 600, its mark or status as a Badge, and its details as rows of label and value, with labels in `text-caption` weight 600 `text-muted-foreground`. When the page opens, the first button with a change mark is selected, or the first button when none has a mark. Every node's panel is in the HTML: a script hides all but the selected one, and print shows them all |
| Choice | The graph holds a choice | The choice branches into one node per option, and the recommended option's note says so. Arrows run from a choice or an option to what it changes. When the reader picks on the page, a click on an option node picks it, a dot marks each choice's pick, starting on the recommended option, and the panel under the box shows that choice with all its options |

These sizes read well: nodes `44px` tall with one shared width, arrows `40px` or longer, and a group edge `12px` from its nodes, with `26px` above them for the group's name.

### Horizontal scroll cues

A report is read once, often on a phone, where browsers hide the native scrollbar until a drag starts and blank margin near the edge makes hidden content look finished. So a table, code block, or node graph whose content is wider than its box shows three cues on top of its native scrollbar, updated on `scroll` and by a `ResizeObserver` that watches both the scroller and its content, because a late web font widens the content without resizing the scroller:

- Edge fade: `mask-image` fades each side that still hides content at `24px` depth, and a side that has reached its end has no fade. A second, opaque mask layer covers the strip of a native scrollbar that takes up space (the scroller's `offsetHeight - clientHeight`, kept in a custom property), so the fade never dims the scrollbar.
- One nudge: the first time the container is at least 60% inside the viewport, its `scrollLeft` grows by `32px` and returns (`scrollTo` with `behavior: 'smooth'`, back after `500ms`), so the content moves the way a real scroll moves it. Never fake it with `transform`. Each container nudges once per page load, and not when the reader has already scrolled it or `prefers-reduced-motion: reduce` matches.
- Footer strip below the scroll viewport, `border-t` on `bg-muted`. Under a node graph it is a minimap: an `aria-hidden` copy of the graph's SVG scaled to the strip width but never taller than 25% of the scroll viewport's height (scale = `min(stripWidth / graphWidth, 0.25 * viewportHeight / graphHeight)`, recomputed on resize; when the height limit applies, the copy is centered in the strip and taps map through the same scale and offset), without text, nodes filled with `muted-foreground` mixed at 35% with transparent and no stroke, arrows `1px` with `vector-effect: non-scaling-stroke`. A viewport rectangle (`1.5px` `primary` border, radius `4px`, `bg-primary/10`) marks the visible part. A tap or drag on the strip scrolls the graph so that point sits in the middle, and the strip keeps `touch-action: pan-y` so a vertical swipe still scrolls the page. Under a table or code block the strip holds an `aria-hidden` `3px` progress rail: a track in `border` with a proportional `muted-foreground` thumb and `forced-colors:bg-[CanvasText]`. The rail shows only under `@media (pointer: coarse)`. With a mouse or trackpad as the main pointer, the browser shows its own scrollbar, and a rail under it would be a second scrollbar.

Hide every cue when the content fits and in `@media print`. Toggle visibility with a class/data attribute or `[hidden] { display: none; }`, because an author `display` rule overrides the bare HTML `hidden` attribute.

## Wording

- Each sentence is one of three kinds, and its verb shows which: what a record or the data shows, what a person wrote or said, or what the author infers. An inference is marked as one.
- A number appears as its source writes it, with its unit and period, next to the total it belongs to.
- A sentence that says something was not found names what was searched.
- A quote stays in its original language, with its speaker and time. A translation follows it when the readers do not read that language.
- Dates are `YYYY-MM-DD`, and the head names their time zone once.
- The whole page keeps one register.

## Before handing over

1. With Node graph checked, read every table and list again. When its items block, feed, or branch into each other in more than a single chain, draw them as a node graph; when they are the options of a choice in a graph, draw them in it.
2. Open the file in a browser and run the width check from SKILL.md (Layout & Responsive), in light and in dark. Set the viewport width, not the window width, and look at a screenshot of each.
3. Confirm that the page does not scroll sideways and that every table, code block, and node graph scrolls inside its wrapper with visible overflow cues at 375px when clipped, and with no cues when it fits. With a mouse, a clipped table or code block shows one scrollbar under it, and the fade does not dim its ends. At 800 and 1280, no node graph scrolls. No arrow runs through a node or a label.
4. Add up every total again and compare every number on the page with its source.
5. Search the file for HTML comments and unfilled placeholders.
6. Run the checks in the file of every checked option.

## Common Mistakes

| Mistake | Fix |
|---|---|
| Token values typed from memory, or renamed (`--bg`, `--ink`) | The names and values in the theme table in SKILL.md |
| A row of large numbers at the top of the page | Key figures at `text-title`; `text-kpi` only under the stat-tile rule |
| A quote or callout marked with a left bar | A `bg-muted` block |
| Emoji or icons as section markers | Headings only |
| A colored fill behind a status badge | The `bg-muted` fill; the status color goes on the text and border |
| Loading a CSS framework to save time | Plain CSS in the one `<style>` block |
