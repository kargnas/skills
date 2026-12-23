# SwiftUI and AppKit lane

Native controls already follow most rules in SKILL.md. The work here is to keep that behavior and to add what AppKit doesn't give for free. Every Swift API below type-checked with Swift 6.2.4 and the macOS 26.2 SDK (R34: Swift 6.3.3, macOS 26.5 SDK) for a macOS 14 target. APIs marked 15+ need macOS 15; wrap them in `if #available(macOS 15, *)` when the app supports macOS 14.

## Recipes by rule

| Rule | SwiftUI / AppKit |
|---|---|
| R1 | Buttons and menus already show the arrow. MUST NOT add the hand to a `Button`. Give a `Link` the hand with `.pointerStyle(.link)` (15+); on macOS 14 use `.onHover { $0 ? NSCursor.pointingHand.push() : NSCursor.pop() }`. |
| R2 | Put `.textSelection(.enabled)` on the content `Text` views (values, errors, logs), not on a container that also holds labels: it reaches every `Text` inside. |
| R3 | A value: `Picker(...)` with `.pickerStyle(.menu)` (an `NSPopUpButton`). Commands: `Menu` or `.contextMenu`. |
| R4 | `Picker(...)` with `.pickerStyle(.segmented)`; order the tags Off … On. A `Toggle` with `.toggleStyle(.switch)` also fits R4. |
| R5 | A `Settings { }` scene (⌘, opens it). Inside: `Form { Section { … } }.formStyle(.grouped)`. A row's short line: `Text(line).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)` under the name in the control's label, so it wraps. Store values with `@AppStorage` so they apply at once. |
| R6 | `DisclosureGroup("Advanced", isExpanded: $open)`. Start `open` as true when any value inside differs from its default; otherwise read the last state from `@AppStorage`. |
| R7 | Prefer `DisclosureGroup`. A custom row gets `.contentShape(Rectangle()).onTapGesture { expanded.toggle() }`, and keeps a real disclosure `Button` for the keyboard and VoiceOver. Buttons inside the row keep their own actions. |
| R8 | A back `Button` in `.toolbar { ToolbarItem(placement: .navigation) { … } }` with `.keyboardShortcut("[", modifiers: .command)`; forward uses `"]"`. Escape: `.onExitCommand { goBack() }`. Side buttons arrive as `.otherMouseDown`: add `NSEvent.addLocalMonitorForEvents(matching: .otherMouseDown)` and map `event.buttonNumber` (3 and 4 on common mice; log it once with the target mouse). |
| R9 | `.searchable(text:)` with a `@FocusState` bound through `.searchFocused($searching)` (15+). Add `CommandGroup(after: .textEditing) { Button("Find in App") { searching = true }.keyboardShortcut("f", modifiers: .command) }` to the scene's `.commands`. |
| R10 | `List { ForEach(items) { … }.onMove(perform: move) }` for drag. Keyboard: `.onKeyPress(.upArrow, phases: .down) { press in guard press.modifiers.contains(.option) else { return .ignored }; moveSelectedUp(); return .handled }`, and the same for `.downArrow`. |
| R11 | `content.frame(maxWidth: 1200).frame(maxWidth: .infinity).padding(.horizontal, 16)` |
| R12 | `.sheet { Editor().frame(width: 600) }`; `.presentationSizing(.fitted)` (15+) sizes the sheet to it. `.alert` and `.confirmationDialog` stay system-sized. |
| R13 | `.font(.largeTitle)`, `.title`, `.title2`, `.title3`, `.headline`, `.body`, `.callout`, `.subheadline`, `.footnote`, `.caption`. MUST NOT use `.font(.system(size:))` for UI text. In a dense view, `.controlSize(.small)` gives native controls their small size (AppKit's small control font measured 11pt). |
| R14 | The system font is the default. Code: `.font(.system(.body, design: .monospaced))` or `.monospaced()`. Changing numbers: `.monospacedDigit()`. |
| R15 | A custom `Layout` whose `placeSubviews` puts each card in the column that ends highest, with the column count from the proposed width (magpie: as many 260pt columns as fit). |
| R16 | `withAnimation(.easeOut(duration: 0.24))` or `.animation(reduceMotion ? nil : .easeOut(duration: 0.24), value: state)` with `@Environment(\.accessibilityReduceMotion)`. System menus and popovers already grow from their control. |
| R17 | Call `ScrollViewProxy.scrollTo` or set a scroll position only from the user's own scroll action or a scroll button. Keep the clicked row in place with `.scrollPosition(id: $visibleID)` on a `LazyVStack` marked `.scrollTargetLayout()`. |
| R18 | `TextField(axis: .vertical)` and `TextEditor` grow in place. MUST NOT scroll in `onChange` of the text. |
| R19 | Keep the `.scrollPosition(id:)` binding across reloads, and give rows stable `id`s so a reload doesn't reset it. |
| R20 | Give inner scroll views `.scrollBounceBehavior(.basedOnSize)`, then check by hand that a short inner list passes the wheel to the page. |
| R21 | `.onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification))`, skipped when the last read is under 15 s old, a field has focus, or a sheet is open. Assign new data only when it differs, and keep row `id`s stable. |
| R22 | `.overlay(alignment: .bottomTrailing)` with two buttons that call `proxy.scrollTo`. Show them from `.onScrollGeometryChange(for:of:action:)` (15+) once the offset passes one screen. |
| R23 | A dot: `Circle().fill(color).frame(width: 6, height: 6)`. No leading `Rectangle` stripes. |
| R24 | Failed: `Image(systemName: "xmark")` at the dot's size in red. Other states: the `Circle` dot. |
| R25 | Swift Charts: `.foregroundStyle(by: .value("Series", item.id))` with `.chartForegroundStyleScale(domain: ids, range: colors)`, where `ids` is sorted by id, not by rank. Color-blind palette: switch to it from an app setting or when `@Environment(\.accessibilityDifferentiateWithoutColor)` is true, and add `.lineStyle(StrokeStyle(lineWidth: 1.5, dash: […]))` per series. Palette values: see the palette table in [webview.md](webview.md#chart-palettes). |
| R26 | Supporting lines use `.foregroundStyle(.secondary)`; text a user must read to act (an error, a required step) uses the primary style, because `secondaryLabelColor` on a white window measured 3.95:1 in light mode (see [System colors](#system-colors-for-check-colors)). Keep `.tertiary` for placeholders and disabled text. Check every custom quiet color with `check-colors.mjs text`. |
| R27 | System colors follow the appearance: `Color(nsColor: .windowBackgroundColor)`, `.controlBackgroundColor`, `.labelColor`, `.secondaryLabelColor`, `.separatorColor`. A custom color lives in the asset catalog with an Any and a Dark appearance. HTML in a `WKWebView` declares `color-scheme` as in webview.md. |
| R28 | SF Symbols are drawn centered. Beside text of two or more lines, use `HStack(alignment: .firstTextBaseline)`, or a `Label`. |
| R29 | System menus, popovers, and sheets already float. A custom floating panel: `.background(.regularMaterial)`, and an opaque `Color(nsColor: .windowBackgroundColor)` when `@Environment(\.accessibilityReduceTransparency)` is true. |
| R30 | `MenuBarExtra { … } label: { Image("MenuBarIcon") }` with the asset set to Render As: Template Image, or AppKit: `NSStatusBar.system.statusItem(withLength:)` with `image.isTemplate = true`. Provide drawings for 1x and 2x, not one large image. Tooltip: `statusItem.button?.toolTip = String(localized: …)`; with `MenuBarExtra`, hover to check that a tooltip shows, and use an `NSStatusItem` when it doesn't. |
| R31 | `.menuBarExtraStyle(.window)` sizes the panel to its content; keep the content's height from its content, within `.frame(minHeight:maxHeight:)`. Animate tab changes as in R16. |
| R32 | A String Catalog (`Localizable.xcstrings`) with `String(localized:)` and string literals in `Text`. Test: read the catalog's JSON (`strings.<key>.localizations.<language>.stringUnit.value`) and fail when a supported language is missing or its placeholders (`%@`, `%lld`, `%1$@` …) differ from the source. |
| R33 | Swift Testing or XCTest, run with `xcodebuild test`. |
| R34 | `TextField`, `TextEditor`, `NSTextField`, and `NSTextView` already have the moves and deletes. MUST NOT give one of these keys to a `.keyboardShortcut`; an `.onKeyPress` or `NSEvent` monitor passes them on (`.ignored`, or the event itself) while `NSApp.keyWindow?.firstResponder is NSTextView`. ⌘A, ⌘C, ⌘X, ⌘V, ⌘Z, and ⇧⌘Z come from the Edit menu: keep SwiftUI's, with no empty `CommandGroup(replacing:)` for `.pasteboard`, `.undoRedo`, or `.textEditing`. An AppKit app that builds its menu in code adds Edit items for `undo:`, `redo:`, `cut:`, `copy:`, `paste:`, and `selectAll:`. MUST NOT change the bound text in `onChange` while the text view's `hasMarkedText()` is true. GPUI and other self-drawn fields: see [Self-drawn text fields](#self-drawn-text-fields). |
| R35 | Default and format: the control's value, or `TextField("Server", text: $url, prompt: Text("https://example.com"))`. Optional: `prompt: Text("Optional")`. Unit: `LabeledContent("Timeout") { HStack(spacing: 4) { TextField("Timeout", value: $seconds, format: .number).labelsHidden().frame(width: 56); Text("seconds").foregroundStyle(.secondary) } }`. Order: an `HStack(spacing: 4)` of `Text(name).font(.callout).padding(.horizontal, 7).padding(.vertical, 2).background(.quaternary, in: Capsule())` joined by `Image(systemName: "chevron.right").font(.caption2).foregroundStyle(.tertiary).accessibilityHidden(true)`, with `.fontWeight(.semibold)` on the one in effect. Condition: its own row, `Label(line, systemImage: "exclamationmark.triangle.fill")`. Tooltip: `.help("On. Click to pause syncing.")`, which also sets the accessibility hint. Menu: write the buttons once in a `@ViewBuilder` and give them to both `.contextMenu { … }` and a `Menu { … } label: { Image(systemName: "ellipsis") }` on the row. In it, `.keyboardShortcut("d", modifiers: .command)` shows ⌘D on the item, and the key itself runs from the same command in the menu bar (`.commands`). A command that can't run: `Button { } label: { Text("Delete"); Text(reason) }.disabled(true)`; the second `Text` shows under the title on macOS 14.4+ (measured: it becomes `NSMenuItem.subtitle`). Detail: `Button { showInfo = true } label: { Label("About the order", systemImage: "info.circle").labelStyle(.iconOnly) }.buttonStyle(.borderless).popover(isPresented: $showInfo, arrowEdge: .trailing) { … }`. |
| R36 | An R5 line or a hint is one `Text` holding one sentence. An error shows only while it holds, under the field it belongs to, in the primary style (R26): `if let failed { Label(failed, systemImage: "xmark.circle.fill") }`. |

## Self-drawn text fields

A toolkit that draws its own fields gives them no macOS editing keys (R34). GPUI drops the command macOS names for a key and passes on only the keystroke, and its [input example](https://github.com/zed-industries/gpui/blob/main/crates/gpui/examples/input.rs) binds just Backspace, Delete, ←, →, Home, End, and ⌘A, ⌘C, ⌘X, ⌘V. So:

- Bind every key in R34's table to an action, in the field's own key context, so it wins over app-wide bindings: `KeyBinding::new("cmd-up", MoveToStart, Some("TextInput"))`, `"cmd-backspace"`, `"alt-left"`, `"alt-shift-left"`, `"alt-delete"`, `"ctrl-k"`.
- ⌘← and ⌘⌫ stop at the start of the wrapped line; ⌃A, ⌃E, and ⌃K use the paragraph. ⌥↑ steps one character back, then to the start of that paragraph, so a second press reaches the paragraph above; ⌥↓ mirrors it. Move and delete by whole characters (grapheme clusters), and find words with Unicode word boundaries, so Korean, Japanese, and emoji stay whole.
- Keep an undo stack per field for ⌘Z and ⇧⌘Z.
- Input methods: implement `EntityInputHandler` and pass it to `window.handle_input`. Return the composing range from `marked_text_range`: while it is set, GPUI sends every key to the input method first, ⌘ and ⌃ keys included.

## Verify

Run each line that applies to the change:

| Check | Command or action |
|---|---|
| Build | `xcodebuild -scheme <Scheme> -destination 'platform=macOS' build`, or `swift build` for a package |
| Tests | `xcodebuild -scheme <Scheme> -destination 'platform=macOS' test`, or `swift test` |
| Both themes | Previews with `.preferredColorScheme(.light)` and `.dark`, or switch System Settings › Appearance |
| Accessibility settings | By hand, in System Settings › Accessibility › Display: Increase contrast, Reduce transparency, Differentiate without color; and Reduce motion under Motion |
| Custom colors | `node <this-skill-folder>/scripts/check-colors.mjs series …` and `text …` for each theme, with the background from [System colors](#system-colors-for-check-colors) when the view sits on a system background |
| Editing keys (R34) | Run the app. In one single-line and one multi-line field, type `one two three` (two such lines in the multi-line one), put the caret inside `two`, and press each key in R34's table. Then type `한글` with a Korean input method and press ⌘←, ⌥⌫, and Return before the last syllable is finished: no letter is lost or doubled. Self-drawn fields also get a test per key (GPUI: `cx.simulate_keystrokes("cmd-up")`) |
| Explanations (R35, R36) | Read every line under a name, hint, and notice on the changed screens: each holds one fact in one sentence, and none repeats what a control already shows. Right-click each changed item |
| Menu bar | Run the app; check the icon on a light and a dark menu bar, its tooltip, and the panel height on each tab |

## System colors for check-colors

`check-colors.mjs` takes solid `#rrggbb` colors. These are macOS's system colors measured with `NSColor.usingColorSpace(.sRGB)` under the Aqua and Dark Aqua appearances on macOS 26.6. The label colors are translucent, so the table gives them already blended over the window background.

| Color | Light | Dark |
|---|---|---|
| `windowBackgroundColor`, `controlBackgroundColor` | `#ffffff` | `#1e1e1e` |
| `labelColor` (black or white at 85%) | `#262626`: 15.13:1 | `#dddddd` |
| `secondaryLabelColor` (50% light, 55% dark) | `#808080`: 3.95:1, under R26 | `#9a9a9a`: 5.92:1 |
| `tertiaryLabelColor` (26% light, 25% dark) | `#bdbdbd` | `#565656` |

A chart on a system background uses the first row as its card color in each theme: `check-colors.mjs series '#ffffff' …` and `check-colors.mjs series '#1e1e1e' …`.
