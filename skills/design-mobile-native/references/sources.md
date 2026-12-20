# Sources

All entries were verified on **2026-10-12** unless a row says otherwise.
- "Page updated" is the date shown in the source's own change log.
- Keys are cited in the other reference files.

## How to fetch official guidance

- HIG pages render on the client. Fetch the page as structured JSON instead: `https://developer.apple.com/tutorials/data/design/human-interface-guidelines/<page>.json`.
  - Read `primaryContentSections`.
  - `metadata.customMetadata["alert-date"]` holds the page's last update.
- Apple API symbols: `https://developer.apple.com/tutorials/data/documentation/<swiftui|uikit>/<symbol-path>.json`. `metadata.platforms` lists the `introducedAt` versions.
- WWDC session pages (`https://developer.apple.com/videos/play/<event>/<id>/`) include the full transcript in the HTML.
- Freshness check, Apple: https://developer.apple.com/design/whats-new/ lists every HIG change by date.
  - Read entries newer than 2026-10-12.
- m3.material.io also renders on the client, and page fetches return only the title.
  - Its site search returns official text snippets: `https://m3.material.io/search_api?mv=m3&q=<words>` (JSON; read `items[].link` and `items[].snippet`).
  - The Material Components Android docs on GitHub (`docs/components/*.md`) and the developer.android.com pages fetch normally.
- Freshness check, Google: read entries newer than 2026-10-12 in each of these:
  - the Material blog: https://m3.material.io/blog
  - the "M3 Expressive update" notes on each component's overview page
  - the Compose Material 3 release notes: https://developer.android.com/jetpack/androidx/releases/compose-material3
  - the Android Developers Blog: https://android-developers.googleblog.com/

## Apple: Human Interface Guidelines

Base URL: `https://developer.apple.com/design/human-interface-guidelines/`

| Key | Page (slug) | Page updated |
|---|---|---|
| A-principles | Design principles (`design-principles`) | 2026-06-08 |
| A-ios | Designing for iOS (`designing-for-ios`) | none listed |
| A-duo | Designing for iPhone Duo (`designing-for-iphone-duo`) | 2026-09-09 |
| A-materials | Materials (`materials`) | 2025-09-09 |
| A-color | Color (`color`) | 2025-12-16 |
| A-branding | Branding (`branding`) | 2026-09-09 |
| A-layout | Layout (`layout`) | 2026-09-09 |
| A-type | Typography (`typography`) | 2025-12-16 |
| A-symbols | SF Symbols (`sf-symbols`) | 2025-07-28 |
| A-icons | Icons, with the table of standard symbols for common actions (`icons`) | 2025-06-09 |
| A-motion | Motion (`motion`) | 2025-09-09 |
| A-haptics | Playing haptics (`playing-haptics`) | 2024-05-07 |
| A-a11y | Accessibility (`accessibility`) | 2025-06-09 |
| A-tabbars | Tab bars (`tab-bars`) | 2026-06-08 |
| A-toolbars | Toolbars, which include navigation bar guidance (`toolbars`) | 2025-12-16 |
| A-search | Search fields (`search-fields`) | 2026-06-08 |
| A-searching | Searching (`searching`) | 2026-06-08 |
| A-sheets | Sheets (`sheets`) | 2026-03-24 |
| A-alerts | Alerts (`alerts`) | 2024-02-02 |
| A-actionsheets | Action sheets (`action-sheets`) | none listed |
| A-menus | Menus (`menus`) | 2026-06-08 |
| A-contextmenus | Context menus (`context-menus`) | 2023-12-05 |
| A-pulldown | Pull-down buttons (`pull-down-buttons`) | none listed |
| A-popup | Pop-up buttons (`pop-up-buttons`) | 2023-10-24 |
| A-buttons | Buttons (`buttons`) | 2025-12-16 |
| A-scroll | Scroll views (`scroll-views`) | 2026-06-08 |
| A-segmented | Segmented controls (`segmented-controls`) | 2023-06-21 |
| A-sidebars | Sidebars (`sidebars`) | 2026-06-08 |
| A-lists | Lists and tables (`lists-and-tables`) | 2023-06-21 |
| A-entering | Entering data (`entering-data`) | 2023-06-21 |
| A-textfields | Text fields (`text-fields`) | 2023-06-05 |
| A-accounts | Managing accounts (`managing-accounts`) | none listed |
| A-feedback | Feedback (`feedback`) | none listed |
| A-modality | Modality (`modality`) | 2023-12-05 |
| A-undo | Undo and redo (`undo-and-redo`) | none listed |
| A-writing | Writing (`writing`) | 2025-12-16 |
| A-loading | Loading (`loading`) | 2025-06-09 |
| A-progress | Progress indicators, which include refresh controls (`progress-indicators`) | 2023-09-12 |

The HIG has no `navigation-bars` page any more: it returns 404, and Toolbars "incorporated navigation bar guidance" on 2025-06-09.

## Apple: sessions, news, documentation

| Key | Source | URL |
|---|---|---|
| W25-219 | WWDC25 "Meet Liquid Glass" | https://developer.apple.com/videos/play/wwdc2025/219/ |
| W25-356 | WWDC25 "Get to know the new design system" | https://developer.apple.com/videos/play/wwdc2025/356/ |
| W25-323 | WWDC25 "Build a SwiftUI app with the new design" | https://developer.apple.com/videos/play/wwdc2025/323/ |
| W26-292 | WWDC26 "Design intuitive search experiences" | https://developer.apple.com/videos/play/wwdc2026/292/ |
| W26-251 | WWDC26 "Communicate your brand identity on iOS" | https://developer.apple.com/videos/play/wwdc2026/251/ |
| W26-269 | WWDC26 "What's new in SwiftUI" | https://developer.apple.com/videos/play/wwdc2026/269/ |
| W26-278 | WWDC26 "Modernize your UIKit app" | https://developer.apple.com/videos/play/wwdc2026/278/ |
| A-ios27-news | Apple Newsroom, "Major updates for Apple's software platforms are now available" (2026-09-14): iOS 27 rollout, Liquid Glass refinements and the clear-to-tinted slider | https://www.apple.com/newsroom/2026/09/major-updates-for-apples-software-platforms-are-now-available/ |
| A-duo-news | Apple Newsroom, "Apple unveils iPhone Duo" (2026-09-09): available 2026-10-23 with iOS 27.1 | https://www.apple.com/newsroom/2026/09/apple-unveils-iphone-duo/ |
| A-whatsnew | Apple Design, What's new | https://developer.apple.com/design/whats-new/ |
| A-docs | Apple Developer Documentation (symbol pages below) | https://developer.apple.com/documentation/ |

Symbols checked under A-docs, with the iOS version that introduced each:
- `swiftui/tabrole/search` (18.0), `swiftui/tabrole/prominent` (27.0)
- `swiftui/view/tabbarminimizebehavior(_:)` (26.0); `swiftui/tabbarminimizebehavior/onscrolldown` (26.0; "Minimizing is supported for tab bars on only iPhone")
- `swiftui/view/tabviewbottomaccessory(content:)` (26.0), `swiftui/sidebaradaptabletabviewstyle` (18.0)
- `swiftui/toolbaritemgroup` (14.0), `swiftui/toolbarspacer` (26.0), `swiftui/toolbaroverflowmenu` (27.0), `swiftui/toolbaritemvisibilitypriority` (27.0)
- `swiftui/view/toolbarminimizationbehavior(_:for:)` (27.0), `swiftui/defaulttoolbaritem/init(kind:placement:)` (26.0), `swiftui/view/searchtoolbarbehavior(_:)` (26.0)
- Glass: `swiftui/view/glasseffect(_:in:)`, `swiftui/glasseffectcontainer`, `swiftui/glass/regular`, `swiftui/glass/clear` (all 26.0)
- Glass buttons: `swiftui/primitivebuttonstyle/glass`, `swiftui/primitivebuttonstyle/glassprominent` (26.0)
- `swiftui/view/scrolledgeeffectstyle(_:for:)`, `swiftui/view/backgroundextensioneffect()`, `swiftui/concentricrectangle`, `swiftui/view/navigationsubtitle(_:)` (all 26.0); `swiftui/view/toolbartitlemenu(content:)` (16.0)
- `swiftui/view/presentationdetents(_:)` (16.0), `swiftui/view/confirmationdialog(_:ispresented:titlevisibility:actions:)` (16.0), `swiftui/view/contextmenu(menuitems:preview:)` (16.0)
- `swiftui/contentunavailableview` (17.0), `swiftui/view/refreshable(action:)` (15.0), `swiftui/view/sensoryfeedback(_:trigger:)` (17.0)
- `uikit/uisearchtab` (18.0), `uikit/uitabbarcontroller/prominenttabidentifier` (27.0), `uikit/uitabbarcontroller/tabbarminimizebehavior` (26.0), `uikit/uitabbarcontroller/bottomaccessory` (26.0), `uikit/uitabbarcontroller/sidebar-swift.property` (18.0)
- `uikit/uibarbuttonitem/style-swift.enum/prominent` (26.0), `uikit/uibarbuttonitem/fixedspace(_:)` (14.0), `uikit/uinavigationitem/subtitle` (26.0)
- `uikit/uiglasseffect`, `uikit/uibutton/configuration-swift.struct/glass()`, `uikit/uibutton/configuration-swift.struct/prominentglass()`, `uikit/uiscrolledgeeffect`, `uikit/uibackgroundextensionview` (all 26.0)
- `uikit/uisheetpresentationcontroller/detent` (15.0), `uikit/uialertcontroller/style/actionsheet` (8.0), `uikit/uicontextmenuinteraction` (13.0), `uikit/uirefreshcontrol` (6.0), `uikit/uifeedbackgenerator` (10.0)

## Google: Material 3 (m3.material.io) and Material Components

Component pages live under `https://m3.material.io/components/<name>/<overview|guidelines|specs|accessibility>`. MDC means `https://github.com/material-components/material-components-android/blob/master/docs/components/<File>.md`.

| Key | Source |
|---|---|
| G-blog | "Building with M3 Expressive", 2025-05-13: https://m3.material.io/blog/building-with-m3-expressive |
| G-color | Color: https://m3.material.io/styles/color/roles, https://m3.material.io/styles/color/dynamic/content-based-source, https://m3.material.io/styles/color/advanced/apply-colors |
| G-type | Typography: https://m3.material.io/styles/typography, https://m3.material.io/styles/typography/type-scale-tokens, https://m3.material.io/styles/typography/applying-type; baseline sizes from the Compose token source `compose/material3/.../tokens/TypeScaleTokens.kt` (android.googlesource.com, androidx-main) |
| G-shape | Shape: https://m3.material.io/styles/shape/corner-radius-scale, https://m3.material.io/styles/shape/overview-principles |
| G-motion | Motion: https://m3.material.io/styles/motion/overview/how-it-works, https://m3.material.io/styles/motion/easing-and-duration, https://m3.material.io/blog/m3-expressive-motion-theming (2025-05-20) |
| G-transitions | Reduced motion: https://m3.material.io/styles/motion/transitions/applying-transitions |
| G-wsc | Window size classes: https://developer.android.com/develop/ui/views/layout/use-window-size-classes |
| G-a14font | Android 14 nonlinear font scaling to 200%: https://developer.android.com/about/versions/14/features |
| G-a16 | Android 16 behavior changes (edge-to-edge, predictive back, large screens): https://developer.android.com/about/versions/16/behavior-changes-16 |
| G-a17 | Android 17 (API 37, released 2026-06-16): https://android-developers.googleblog.com/2026/06/Android-17.html, https://developer.android.com/about/versions/17/behavior-changes-17 |
| G-e2e | Edge-to-edge and system bars: https://developer.android.com/develop/ui/views/layout/edge-to-edge, https://developer.android.com/design/ui/mobile/guides/foundations/system-bars |
| G-a11y | Accessibility: https://developer.android.com/guide/topics/ui/accessibility/apps, https://developer.android.com/design/ui/mobile/guides/foundations/accessibility |
| G-haptics | Haptics design principles: https://developer.android.com/develop/ui/views/haptics/haptics-principles; constants: https://developer.android.com/reference/kotlin/androidx/compose/ui/hapticfeedback/HapticFeedbackType |
| G-back | Predictive back design: https://developer.android.com/design/ui/mobile/guides/patterns/predictive-back, MDC `docs/foundations/PredictiveBack.md` |
| G-usability | Expressive usability: https://m3.material.io/foundations/usability, https://design.google/library/expressive-material-design-google-research |
| G-newness | Release dates: Android 16 (2025-06-10) https://android-developers.googleblog.com/2025/06/android-16-is-here.html; M3 Expressive on Pixel (2025-09-03) https://blog.google/products-and-platforms/devices/pixel/september-2025-pixel-drop/; Compose-first (2026-05-19) https://android-developers.googleblog.com/2026/05/android-ui-development-is-compose-first.html |
| G-navbar | Navigation bar: m3 `navigation-bar` (accessibility), MDC `BottomNavigation.md`, https://m3.material.io/foundations/layout/scaffold/bars |
| G-navrail | Navigation rail: m3 `navigation-rail` (overview, guidelines, accessibility), MDC `NavigationRail.md` |
| G-drawer | Navigation drawer: m3 `navigation-drawer` (overview, specs), MDC `NavigationDrawer.md` |
| G-appbars | App bars: m3 `app-bars` (overview, guidelines, specs, accessibility) |
| G-search | Search: m3 `search` (guidelines) |
| G-toolbars | Toolbars: m3 `toolbars` (overview, guidelines, specs), MDC `BottomAppBar.md` |
| G-fab | FAB: m3 `floating-action-button` (overview, guidelines), MDC `FloatingActionButton.md` |
| G-efab | Extended FAB: m3 `extended-fab` (overview, specs, accessibility), MDC `ExtendedFloatingActionButton.md` |
| G-fabmenu | FAB menu: m3 `fab-menu` (specs, accessibility), MDC `FloatingActionButtonMenu.md` |
| G-buttons | Buttons: https://m3.material.io/components/all-buttons, m3 `icon-buttons` (guidelines, specs), MDC `CommonButton.md` |
| G-buttongroups | Button groups: m3 `button-groups` (overview, accessibility), MDC `ButtonGroup.md` |
| G-split | Split button: m3 `split-button` (accessibility), MDC `SplitButton.md` |
| G-segmented | Segmented buttons: m3 `segmented-buttons` (guidelines), MDC `ToggleButtonGroup.md` |
| G-bottomsheets | Bottom sheets: m3 `bottom-sheets` (overview, specs, accessibility), MDC `BottomSheet.md` |
| G-dialogs | Dialogs: m3 `dialogs` (guidelines, accessibility), MDC `Dialog.md` |
| G-snackbar | Snackbar: m3 `snackbar` (guidelines, accessibility) |
| G-menus | Menus: m3 `menus` (overview, guidelines) |
| G-chips | Chips: m3 `chips` (overview, guidelines) |
| G-tabs | Tabs: m3 `tabs` (guidelines), MDC `Tabs.md` |
| G-lists | Lists: m3 `lists` (overview, guidelines, accessibility) |
| G-cards | Cards: m3 `cards` (overview, guidelines) |
| G-textfields | Text fields: m3 `text-fields` (guidelines), MDC `TextField.md` |
| G-badges | Badges: m3 `badges` (guidelines) |
| G-loading | Loading indicator: m3 `loading-indicator` (overview, guidelines, specs), MDC `LoadingIndicator.md` |
| G-progress | Progress indicators: MDC `ProgressIndicator.md`, https://developer.android.com/develop/ui/compose/components/progress |
| G-breakpoints | Designing across breakpoints: https://m3.material.io/foundations/layout/breakpoints/overview |
| G-selection | Selection: https://m3.material.io/foundations/interaction/selection |
| G-gestures | Gestures, including swipe and predictive back: https://m3.material.io/foundations/interaction/gestures |
| G-structure | Designing structure (touch targets): https://m3.material.io/foundations/designing/structure |
| G-compose-m3 | Material Design 3 in Compose: https://developer.android.com/develop/ui/compose/designsystems/material3 |
| G-compose-rel | Compose Material 3 release notes: https://developer.android.com/jetpack/androidx/releases/compose-material3 (1.4.0 stable; 1.5.0-beta01 on 2026-10-07) |
| G-compose-ref | Compose Material 3 reference: `https://developer.android.com/reference/kotlin/androidx/compose/material3/<Name>.composable`; `MotionScheme` at `.../material3/MotionScheme` |
| G-compose-first | Compose-first: https://m3.material.io/develop/android/jetpack-compose, https://m3.material.io/develop/android/mdc-android, https://android-developers.googleblog.com/2026/07/five-years-of-jetpack-compose.html (2026-07-28) |

## Could not verify (as of 2026-10-12)

**Apple**
- Whether a SwiftUI toolbar item gets the tinted prominent style from `ToolbarItemPlacement.confirmationAction` or `ButtonRole.confirm`. Only UIKit's `UIBarButtonItem.Style.prominent` is pinned.
- A UIKit name for navigation-bar minimization in iOS 27. The `UINavigationItem` topics list only a "navigationBarMinimization" group.
- iPhone Duo was announced, but it was not yet on sale at verification (on sale 2026-10-23, with iOS 27.1). Its HIG page is final guidance.
  - `ArrangementView` and `toolbarVerticalCompressionBehavior(_:)` are iOS 27.1 APIs, so they are left out of the pins.
- No official Apple source fixes the account-button placement or the empty-state layout. Those rows in `patterns.md` are marked judgment.

**Google**
- Bodies of the Material blog posts from Google I/O 2026 (2026-05-19): the pages render on the client. Only their titles and summaries were read.
- The M3 text field, tabs, dialog guidelines and progress indicator guidelines pages render only their titles.
  - The rules used come from MDC docs, accessibility tabs and site-search snippets.
  - "One text field style per form" is marked judgment.
- The navigation bar's selected-label weight: the M3 accessibility tab and the MDC docs disagree.
- Medium-breakpoint navigation: the breakpoint overview and the medium page disagree on bar versus rail. This skill follows the navigation rail guidance (a rail from medium up; a bar may stay when there are few destinations).
- Dp heights for the five common button sizes, FAB container sizes, and app bar heights: their spec tabs did not render.
- The Compose composable for the docked toolbar: `FlexibleBottomAppBar` is the closest match, by inference.
- `SplitButton`: the release notes deprecate `SplitButtonLayout` in its favor, but its reference page did not load reliably.
- An Android 17 QPR1 stable date on an official page, and any design-guidance change in Android 17 beyond large-screen resizability.
- Whether Compose animations follow the system "Remove animations" setting without app code.
