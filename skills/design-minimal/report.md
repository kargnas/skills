# Report pages

A report page presents findings, an analysis, a status, or a decision to make to readers who were not part of the work. It is one HTML file with no app shell, router, or build step. Every rule in SKILL.md applies. This file adds how to style the page without shadcn or Tailwind, which device shows each kind of content, and how to write it.

## Options

Some rules are optional. The first four rows are rules in this file that shape the page, and each is recommended. Every other option is one file in `report/options/`, and each file there has one row in this table.

| Option | Checklist line | Offer when | Rule |
|---|---|---|---|
| Head facts | List the as-of date, what was examined, and the sources under the title | Always | Head in [Page frame](#page-frame) |
| Contents | Link the section titles in one row under the head | The page has five or more sections | Contents in [Page frame](#page-frame) |
| Conclusion first | Open with the conclusion or what to do now, and title each section with its point | The request and other instructions give no structure | [Sections](#sections) |
| Node graph | Draw linked parts and choices as node graphs | Parts of the content link to each other beyond a single chain or a hierarchy | [Node graph](#node-graph) |
| Inline translation | Show quotes in the page's language, with the original in a tooltip | The page quotes words in a language other than the page's language | [`report/options/inline-translation.md`](report/options/inline-translation.md) |

1. Before writing the page, check each row's "Offer when" against the content.
2. When one or more options apply, MUST ask the user once, with one checkbox per applicable option, labeled with its checklist line and marked as recommended when the option is. Each checkbox's description shows in a line or two what the option would put on this page, made from this content, such as the actual head lines, section titles, or graph nodes. Put at most four checkboxes in one question, and ask all the questions together. Wait for the answer. Skip the question only when the request already says which options to use, or says to use none.
3. Read the file of every checked option in full before writing the page. An unchecked option is not applied, and its file is not read.
4. A checked option's rules win where they differ from this file.

## Plain CSS

- All CSS sits in one `<style>` block. The markup carries no inline style except the width of a bar and the position of a limit line in a Bars block; page scripts may set runtime positions or scroll geometry (such as custom properties for a horizontal scroll thumb, a native scrollbar's height, or a checked option's tooltip) while the page runs. The page loads no CSS framework, utility-class runtime, or component library.
- The theme tokens keep their names and values from SKILL.md, declared as custom properties: light values and `color-scheme: light` on `:root`, dark values and `color-scheme: dark` on `:root:not([data-theme="light"])` inside `@media (prefers-color-scheme: dark)`, and the same dark values on `:root[data-theme="dark"]`. Only the tokens the page uses are declared.
- The type scale and `--shadow-card` from the `@theme` block in SKILL.md, and the two sizes in [Emphasis](#emphasis), are plain custom properties on `:root` here. The two dark rules set `--shadow-card: none`.
- `--font-sans` is Inter, then the Noto Sans family for the page's language, then system fonts. `--font-mono` is JetBrains Mono, then system monospace fonts. One Google Fonts stylesheet link loads weights 400, 500, and 700 of those families; the system fonts keep the page readable offline.
- Icons are inline Lucide SVGs, `16px` and `12px` inside a Badge, `stroke: currentColor`, with `aria-hidden`.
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

The theme table gives no value for the key phrase color, two status colors, and the chart colors. A report page has no preset or palette to take them from, so it uses these:

| Token | Light | Dark |
|---|---|---|
| `--emphasis` (a key phrase) | `oklch(0.46 0.19 275.206)` | `oklch(0.86 0.07 275.206)` |
| `--destructive` (critical) | `oklch(0.5 0.2 27.325)` | `oklch(0.87 0.07 19.571)` |
| `--warning` (amber) | `oklch(0.5 0.11 70)` | `oklch(0.86 0.13 85)` |
| `--chart-2` (a chart's second series) | `oklch(0.6 0.1 195)` | `oklch(0.72 0.11 195)` |
| `--chart-3` (a chart's third series) | `oklch(0.58 0.2 345)` | `oklch(0.7 0.17 345)` |

A chart's first series is `primary`. The chart colors fill marks only, and text beside a mark stays `text-foreground` or `text-muted-foreground`.

Radius is `8px` on cards, tables, and blocks, `6px` on controls, quotes, and code blocks, and `4px` on badges and inline code.

## Emphasis

A reader who only skims still gets the message, because importance shows in size, weight, and color. The steps follow Korean and Japanese documents: sizes stay close together, and weight and color carry most of the difference. A report page adds `--text-h1: 20px`, `--text-h2: 16px`, and weight 700 to the scale in SKILL.md, and does not use `text-kpi`. Nothing on the page is larger than `20px`.

| Level | What | Shape |
|---|---|---|
| Title | `h1` | `text-h1` weight 700 |
| Point | `h2`, and the conclusion or the decision asked for in its Callout | `text-h2` weight 700 |
| Subpoint | `h3`, and the name of an option or a selected node | `text-title` weight 700 |
| Key phrase | The few words of a sentence, list item, or cell that the reader must catch: a result, a number with its unit, a date, the chosen option, a blocker | `<strong>`, weight 700 at the size around it |
| Body | Every other sentence and cell | `text-body` weight 400 |
| Support | Sources, dates, labels, notes, the contents list | `text-caption`, weight 400 or 500, `text-muted-foreground` |

- Every section marks one to four key phrases in its sentences, lists, or cells: the words that change what the reader concludes or does next. The other sentences and cells stay plain, and a key phrase is never a whole sentence.
- Color comes on top of weight 700, on one or two key phrases per section: the status color on one that names a critical or warning state, and `--emphasis` on the one that carries the section's point. A conclusion at the Point level is bold throughout, so only its key phrase changes color, never the whole sentence.
- Titles take `line-height: 1.4` and stay in `text-foreground`.
- A large number keeps its unit small: the number at its own size, then the unit in `text-body` weight 500.
- Nothing is emphasized with italics, which Korean and Japanese fonts do not have, or with an underline, which means a link.

## Page frame

- `<html lang>` names the language the report is written in. The theme button's `aria-label` and tooltip use the same language.
- Top bar: sticky, full width, `h-12`, `px-4`, `bg-background`, `border-b`. It holds the report title in `text-title` weight 500 on one truncated line at the left, and the theme selector at the right.
- Column: the full width of the window, with `p-4`.
- Head: `h1`, then the head list: the lines that rules put in the head, without markers, in `text-caption text-muted-foreground`. With Head facts checked, it starts with the facts that place the page, such as its as-of date with time zone, what was examined, and which sources were read.
- Contents: with Contents checked, the page lists its `h2` titles as anchor links in one wrapping row under the head, in `text-caption text-muted-foreground`, with no title above the row.
- Section: every `h2` opens one card with `bg-card`, `border`, radius `8px`, `shadow-card`, `p-4`, and `mt-8` above it. `h2` has `mb-3`. `h3` has `mt-4` and `mb-2`.
- Body: `text-body` with `line-height: 1.65`. Paragraphs and lists end with `mb-3`. Inline code is `font-mono text-caption` on `bg-muted`.
- A page of long prose that is read once from start to finish may set its body text to `text-title` with `line-height: 1.75`. A CSS comment at the top of the `<style>` block records that exception, as the Density scale requires.
- Links in text are underlined and take `text-foreground`; hover thickens the underline to `2px`. `text-primary` is not used for running text, because it is too dim on the dark background.
- Print: `@media print` hides the top bar and the contents list, removes card borders, shadows, and padding, sets `break-inside: avoid` on cards, and lets tables grow to full width.

## Sections

The reader was not part of the work. The page exists so that this reader understands the subject in one reading, without asking anyone, and knows what to do next. Infer the structure from the content toward that goal: which sections the page needs, in what order, and under what names. Put a term or a setup before the section that relies on it. Leave out a section that would have nothing to say. With Conclusion first checked, start with what the reader needs first, usually the conclusion or what to do now, and give each section one point and a title that states that point. When the request or another instruction already gives a structure, use that one.

The file contains no HTML comments, because they travel with it.

## Visuals

A report shows before it tells. Whatever has a shape is drawn: amounts, order, links, people, states, and screens. A sentence carries only what no device can, such as the reasoning that leads from one block to the next. Before writing a paragraph or a list of sentences, find each of its facts in this table and build the device from [Blocks](#blocks):

| Content | Device |
|---|---|
| Amounts compared with each other, the parts of a total, or one share of a whole | Bars |
| A value at several points in time | Line chart |
| The figures the page rests on | Key figures, each with its change, target, or trend |
| Options or items judged by the same criteria | Table with one column per option and a status icon in each verdict cell |
| A choice the reader makes | Option cards. A choice whose options change other parts is also in the node graph |
| Steps in a single chain | Steps |
| Parts that block, feed, or branch into each other | Node graph, with that option checked |
| Events on dates | Timeline |
| The same measure in several cases, such as scenarios, segments, or periods | The same small device once per case, side by side and on one scale |
| Positions on two measures, messages between actors in order, or amounts that split and merge along a flow | A diagram of that kind (quadrant, sequence, flow widths), drawn as a Node graph is: one inline SVG in its box, under its three rules, with its node, arrow, and label shapes |
| What a person said or holds | Opinion |
| A state, a level, or a verdict | A Badge with a status icon |
| The kind of a thing, such as a cost, a risk, a person, a date, or a file | Its icon before the label |
| A screen or a control that the page talks about | UI sketch, or a Figure when a screenshot exists |
| A screenshot, photo, or scan that is evidence | Figure |
| The sentence the reader must not miss: the decision asked for, a deadline, a blocker | Callout |

- A device makes one point, and the `h2` or `h3` above it says that point. A second point is a second device.
- With Conclusion first checked, the first section gives the answer as devices: a Callout with the conclusion or the decision asked for, then the Option cards or Key figures behind it.
- Every section holds at least one device. Between two devices, text is at most one paragraph of three sentences or one list. Only a page that the request asks for as prose is exempt.
- Color marks meaning. `primary` is the recommended, selected, or new thing, `--emphasis` is a key phrase, the status colors are states, and `--chart-2` and `--chart-3` are a chart's second and third series. A thing keeps its color, letter, and icon in every block. A mark carries its label where it is drawn, not in a legend.
- A kind of thing has one icon everywhere on the page. Status icons differ in shape, such as a check, a triangle, and an octagon, so a status reads without its color.
- Motion goes on every device that has an order, an amount, a direction, or a change to show. When a device first scrolls into view, bars, lines, and sparklines grow from their start, and steps, arrows, nodes, markers, and opinions appear in their order. While a graph is hovered or focused, dashes run along its arrows in the direction of the flow. Hover and selection change with a `150ms` transition. One animation takes at most `600ms` and a sequence at most `2s`, and nothing else moves by itself. Numbers do not count up. The start state is a CSS rule that holds only under a class the script in `<head>` sets on `<html>`, inside `@media (prefers-reduced-motion: no-preference)` and not in print. An `IntersectionObserver` marks each device as seen, and a transition carries it to its final state. So every device shows its final state without the script, with reduced motion, and in print.
- A process with a note for each step (Steps, a Timeline, or a path through a node graph) gets a player: previous, play, and next icon buttons in a row above the device. They put the selection ring of a node graph's Details on one step at a time and show that step's note under the device. Play moves on every `2s` and stops at the last step. Under reduced motion there is no play button, and the other two still work.

## Blocks

A block sits inside a section card, so it has a border but no shadow.

| Block | Use | Shape |
|---|---|---|
| Key figures | The two to four figures the page rests on | Grid `repeat(auto-fit, minmax(min(240px, 100%), 1fr))` with `gap-3`. Each cell has `p-3`, `border`, and radius `8px`. Label: `text-caption` weight 500 `text-muted-foreground`. Value: `font-mono` weight 700 `tabular-nums`, in `text-h1` with a context under it, and in `text-h2` without one. Under the value goes its context when the source gives one: the change from the period before with a trend icon, the target, or a sparkline (an `aria-hidden` inline SVG, `64×20`, with a `1.5px` `primary` line). |
| Bars | Amounts compared with each other, the parts of one total, or one share of a whole | One grid with columns `minmax(0, 112px) minmax(0, 1fr) auto` and `gap-3`, so every track has the same width, and one row per amount: the label in `text-muted-foreground`, an `8px` track in `bg-muted` holding a block-level `bg-primary` bar, both with radius `4px`, and the value in `font-mono tabular-nums` aligned right. The bar's width is its share of the largest value, or of the whole for a share, set as an inline `style` percentage. The total row has `border-t`, weight 700, and an empty track cell. When one row is the recommended or current one, only its bar is `bg-primary`, and the other bars are `bg-muted-foreground`. A limit or target that the rows share is a `2px` line in `foreground` color across every track at its share, set as an inline `style` percentage and named once above the rows |
| Line chart | A value at several points in time, for up to three series | One inline SVG in a Node graph's box, under the three rules that always hold there. The box is only as wide as the chart (`width: fit-content`, `max-width: 100%`). Each series is a `1.5px` line with a dot at each point: `primary`, then `--chart-2`, then `--chart-3`. The second and third series also differ by a dashed line or a square dot. Each point has its value above it in `font-mono text-caption`, each period has its label below in `text-caption text-muted-foreground`, and the scale is hairlines in `border` color. A series' name sits at its last point |
| Timeline | Events in order | A list without markers. Each item is a grid with columns `8px minmax(0, 1fr)` and `gap-x-3`, and every item but the last has `pb-3`. The second column holds the date in `font-mono text-caption text-muted-foreground tabular-nums`, then one sentence for the event on the next line. The item's pseudo-elements draw the rest: in the first column, an `8px` round dot in `bg-muted-foreground` centered on the date's line, and a `2px` line in `border` color that runs behind the dots from each dot's center to the next one's, through the `pb-3` space. The line stops at the last dot |
| Steps | Steps in a single chain | An `<ol>` without markers in a wrapping row with `gap-2`, with an arrow icon in `text-muted-foreground` between items. Each step is a chip with `px-2 py-1`, `border`, and radius `6px`: its number in `font-mono text-caption text-muted-foreground`, then its name. A finished step shows a check icon in place of its number, and the current step has `bg-primary/10` |
| Node graph | Parts that link to each other: one blocks, feeds, or branches into another | One inline SVG in a box, as [Node graph](#node-graph) below describes |
| Option cards | A choice the reader makes | The Key figures grid with one card per option. A card holds the option's letter as a Badge, its name in `text-title` weight 700, the two or three figures that decide as rows of label and value, and what speaks for and against it as two short lists with a plus and a minus icon. The recommended card has a `1.5px` `primary` border and a Badge that says it is recommended |
| Table | Records | A wrapper with `border`, radius `8px`, `overflow: hidden`, an inner `overflow-x: auto` scroller, and the [horizontal scroll cues](#horizontal-scroll-cues) when its table overflows. A table with three or more columns keeps `min-width: 520px`, so a narrow screen scrolls it inside the wrapper instead of squeezing its columns. Header cells: `text-caption` weight 500 `text-muted-foreground` on `bg-muted`, on one line. Body cells: `px-4 py-2`, top-aligned, `border-t` between rows. Numbers, dates, and identifiers are `font-mono tabular-nums` on one line. A column of amounts is right-aligned together with its header; every other column is left-aligned. A status in a cell is a Badge; other cell text keeps `text-foreground`. In a table that compares options, each option is a column, a verdict cell holds a status icon before its word, and the recommended option's column has `bg-primary/10` |
| Badge | A status word beside an item | `font-mono text-micro`, `line-height: 18px`, `px-1.5`, radius `4px`, `border`, `bg-muted`, `text-muted-foreground`. A critical or warning badge keeps the `bg-muted` fill and takes its status color for the text and, mixed at 35% with transparent, for the border. The badge of the recommended or new thing has a `bg-primary` fill, `primary-foreground` text, and no border. A badge always holds a word, and a `12px` status icon may sit before it |
| Quote | Words taken from a source | Block: `p-3`, `bg-muted`, radius `6px`, no outer margin, then the speaker or source and the time in `text-caption text-muted-foreground`. Inline: quotation marks only. In both forms, the photo of a quoted person sits before the opening mark ([Wording](#wording)). Neither form has a left bar |
| Opinion | What a person said or holds | A grid with columns `28px minmax(0, 1fr)` and `gap-3`. First the head: a `28px` circle with `border` and `bg-muted` that holds the person's photo, or the person icon when no photo is available, never initials. A report draws the head even when nobody has a photo. Then the words in a bubble: `p-3`, `bg-muted`, radius `8px`, and an `8px` tail that points at the head. Under the bubble go the name in weight 500, the role and the time in `text-caption text-muted-foreground`, and a Badge for the person's stance when the source states it |
| UI sketch | A screen or a control that the page talks about | The part of the screen that matters, drawn with this page's tokens in a frame: `border`, radius `8px`, `bg-background`, `p-3`, at most `360px` wide. Its controls are shapes, not live controls, and the frame has `role="img"` with an `aria-label` that says what it shows. A new or changed part has a `1.5px` `primary` ring and a numbered marker: a `16px` `bg-primary` circle with its number in `font-mono text-micro` `primary-foreground`. A numbered list under the frame says what each marker shows. A change is two sketches under Badges for before and after, with an arrow icon between them |
| Figure | A screenshot, photo, or scan | A `<figure>`: the `<img>` with `border` and radius `8px`, embedded as a data URI with `alt` text, never a remote link. Then a `<figcaption>` in `text-caption text-muted-foreground` that says what it shows and where it comes from |
| Callout | The sentence the reader must not miss | A box with `p-3`, `border`, and radius `8px` that holds a grid with columns `16px minmax(0, 1fr)` and `gap-3`: an icon, then one sentence: the conclusion or the decision asked for at the Point level, any other in weight 500. A critical or warning callout colors its icon and border as a Badge does. It has no left bar and no colored fill |

### Node graph

With Node graph checked, draw a node graph whenever parts of the content link to each other: a decision or task that blocks others, a choice whose options change other parts or open other choices, work that branches and joins, or a system and what flows between its parts. A reader cannot follow such links in a table or a list, so they go in a graph, and the text of the list becomes node notes and details. A single chain is a Steps block, or a Timeline when it follows time, and a hierarchy of what belongs where stays a nested list or a table. Count only the links that the content states.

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
| Group | Nodes run in the same place | A `bg-muted` rectangle with radius `8px` and no border behind those nodes, with the group's name at a free corner in `text-caption` weight 500 `text-muted-foreground` |
| Change marks | The graph shows what a change did | New: `bg-primary` fill and `primary-foreground` text. Changed: a `1.5px` line in `primary` color. Removed: no fill, a dashed line in `muted-foreground` color, and the name in `text-muted-foreground`. A new arrow takes `primary` color, and a removed arrow is dashed. A key above the box names each mark in use, in `text-caption text-muted-foreground` |
| Details | A node has more to say than its note line holds | Only such a node is a button (`role="button"`, `tabindex="0"`, `aria-pressed`) that a click, Enter, or Space selects, and hover covers it with a rectangle in `accent` color. The selected node gets a `1.5px` ring in `foreground` color, `3px` outside it, so selection never reads as a change mark. Keyboard focus shows on the same ring, in `ring` color at `2px`. A panel under the box (`mt-3`, `p-3`, `border`, radius `8px`) shows the selected node's name in `text-title` weight 700, its mark or status as a Badge, and its details as rows of label and value, with labels in `text-caption` weight 500 `text-muted-foreground`. When the page opens, the first button with a change mark is selected, or the first button when none has a mark. Every node's panel is in the HTML: a script hides all but the selected one, and print shows them all |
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
- Every quote of a person's own words shows that person's profile photo beside it, as [`report/speaker-photos.md`](report/speaker-photos.md) describes. A speaker with no available photo gets the person icon, never another person's face or a generated one.
- A quote stays in its original language, with its speaker and time. A translation follows it when the readers do not read that language.
- Dates are `YYYY-MM-DD`, and the head names their time zone once.
- The whole page keeps one register.

## Before handing over

1. Read every paragraph and list again against the table in [Visuals](#visuals). A fact that has a device moves into it, and no section is left without a device.
2. With Node graph checked, read every table and list again. When its items block, feed, or branch into each other in more than a single chain, draw them as a node graph; when they are the options of a choice in a graph, draw them in it.
3. Open the file in a browser and run the width check from SKILL.md (Layout & Responsive), in light and in dark. Set the viewport width, not the window width, and look at a screenshot of each. Then emulate reduced motion and open print preview: every device shows its final state.
4. Confirm that the page does not scroll sideways and that every table, code block, and node graph scrolls inside its wrapper with visible overflow cues at 375px when clipped, and with no cues when it fits. With a mouse, a clipped table or code block shows one scrollbar under it, and the fade does not dim its ends. At 800 and 1280, no node graph scrolls. No arrow runs through a node or a label.
5. Add up every total again and compare every number on the page with its source.
6. Read only the titles, the bold words, and the colored words from top to bottom. They give the conclusion, the point of each section, and what to do next. Where they do not, move the emphasis; where a section has no key phrase, add one; where most of a block is bold, take it off.
7. Search the file for HTML comments and unfilled placeholders.
8. Run the checks in the file of every checked option, and in `report/speaker-photos.md` when the page quotes a person.

## Common Mistakes

| Mistake | Fix |
|---|---|
| Token values typed from memory, or renamed (`--bg`, `--ink`) | The names and values in the theme table in SKILL.md |
| A row of large numbers at the top of the page | Key figures at `text-h2`, and at `text-h1` only with a change, a target, or a trend |
| A quote or callout marked with a left bar | A `bg-muted` block |
| Emoji as icons | Inline Lucide SVGs, one icon per kind of thing |
| A section of paragraphs only, or options compared in sentences | The devices in [Visuals](#visuals) |
| A legend beside a chart, or series told apart by color only | A label at each mark, and a dashed line or another dot shape for the second and third series |
| A colored fill behind a status badge | The `bg-muted` fill; the status color goes on the text and border |
| Loading a CSS framework to save time | Plain CSS in the one `<style>` block |
