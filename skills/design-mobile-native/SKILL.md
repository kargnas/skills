---
name: design-mobile-native
description: Use when designing, mocking up, specifying, or reviewing native iPhone, iPad, or Android app screens and flows, such as navigation, tab bars, toolbars, FABs, sheets and search placement. Covers Liquid Glass (iOS 26+), Material 3 Expressive (Android 16+), and HIG/Material conformance. Not for web UI or web motion.
---

# Design Mobile Native

## Overview

Design each screen once as an information architecture, then render it natively on each platform: Apple's Human Interface Guidelines with Liquid Glass on iPhone and iPad (iOS/iPadOS 26 and 27), and Google's Material 3 Expressive on Android (16 and later). The two platforms share structure and content, and each uses its own components, placement, type, color and motion.

**Last verified: 2026-10-12.** Every rule in `references/` carries a source key from `references/sources.md`, or is marked `(judgment)` or `(house rule)`.

## When to Use

Use this skill for:
- App concepts, wireframes, mockups and screen or flow specs for native iOS and/or Android apps.
- Reviewing a mockup, screenshot or screen description for platform conformance.
- Deciding where navigation, the primary action, search, filters or confirmations go.

Do not use it for:
- Web or responsive web UI. Use design-minimal.
- Web motion and gesture physics.
- App icons or implementation code.

## Output Rules

- Describe every screen in platform-native terms: HIG and Material component names, and, only where an API fixes the pattern, the SwiftUI, UIKit, Jetpack Compose or Material Components name from the pins tables in `references/`.
- The deliverable targets native apps. Never recommend building with a cross-platform toolkit, a hybrid shell, embedded web content or web code, and never name such tools, even when the project's code or instructions use one.
- Keep the two platforms apart. An iOS frame contains only iOS components, and an Android frame contains only Material components.
- Mark a rule that you could not trace to a source as `(judgment)`.

## Workflow

1. **Clarify the job.** For each screen, state in one sentence what people come to do. Name its single primary action, what content comes first, and how often people return. Ask when the primary action is unclear: every placement decision depends on it.
2. **Check freshness.** If today is later than 2026-10-12:
   - Open Apple's design What's new page and Material's update sources (listed in `references/sources.md`).
   - Read every guidance entry dated after 2026-10-12 that touches a component you plan to use.
   - Newer official guidance overrides this skill; say so in the deliverable.
   - Without web access, label the deliverable "guidance as of 2026-10-12".
3. **Decide the information architecture once**, for both platforms:
   - top-level destinations (3–5 nouns);
   - the primary action per screen;
   - the search scope;
   - the hierarchy depth;
   - which tasks are modal;
   - the order of content on each screen.
4. **Map each intent to native patterns** with `references/patterns.md`. For component details, read `references/apple.md` and `references/google.md`.
5. **Produce the deliverable** in the matching shape below.
6. **Run `references/checklist.md`** against every frame. Fix failures before delivering, and list any rule you broke on purpose with its reason.

## Deliverable Shapes

**Concepts:** 2–4 options. Each option gives:
- its structure on iOS and on Android;
- what it optimizes;
- what it costs;
- the rule that decides between the options.

**Mockup:** one frame per platform at phone width (add iPad, foldable or tablet frames when relevant).
- Draw regions top to bottom and label each element with its component name.
- Show the primary action and the floating layer (glass bars on iOS; app bars, FAB and navigation bar on Android).

**Screen spec:**

```
Screen: <name>. Job: <one sentence>. Primary action: <one>.
Content order: <highest priority first>
iOS: <regions top to bottom with component names>; primary action; search; text styles; colors; motion and haptics; accessibility
Android: <same fields>
States: first load | pull to refresh | changed filter or query | empty (new user / no results) | error (nothing cached / content cached) | offline
Judgment calls and open questions
```

**Review:** findings ranked by severity. Each finding gives `[iOS|Android|both]`, the problem, the rule with its source key, and a concrete fix.

## Core Rules

| Intent | iOS (Liquid Glass) | Android (M3 Expressive) |
|---|---|---|
| Top-level navigation | Tab bar: destinations only, labeled, never hidden or disabled | Navigation bar with 3–5 destinations in compact windows; navigation rail in medium and wider; never both |
| Screen's primary action | One `.prominent` toolbar item on the trailing side; on a tab screen, it goes in the top toolbar | One FAB per screen (a medium FAB on phones, lower right), or an extended FAB when a label is needed |
| Secondary page actions | Toolbar items, a More menu for the rest | A toolbar replaces the navigation bar on secondary pages; never both |
| Search | Search tab (standard or prominent), bottom or top toolbar, or an inline field | Search app bar opening the search view (global); a search bar (one view); an icon button (secondary) |
| Floating layer | Glass for navigation and controls only; never on content, never stacked | Opaque Material surfaces: the app bar fills with color on scroll; never imitate glass |
| Type | Text styles with Dynamic Type; default 17 pt, minimum 11 pt | M3 type scale (15 baseline and 15 emphasized styles) in sp |
| Color | Semantic system colors; tint only the primary action and status | Dynamic color with color roles (surface, primary, containers); never fixed hex values |
| Touch targets | 44×44 pt | 48×48 dp |
| Back | Standard back chevron and edge swipe; never the word "Back" | System back with predictive back; a back arrow in the app bar's leading slot |

## Recent Changes to Apply (through 2026-10-12)

**Apple** (A-toolbars, A-search, A-principles, W26-269, W26-278, A-ios27-news, A-duo-news)
- Liquid Glass arrived with iOS 26 in 2025: a dedicated search tab at the trailing end of the tab bar, tab bar minimization and the tab bar accessory.
- The HIG folded navigation bars into Toolbars in June 2025.
- iOS 27 (announced 2026-06-08, released 2026-09-14):
  - A Settings slider that lets people set Liquid Glass anywhere from fully clear to fully tinted.
  - A prominent tab role.
  - Two search tab styles, a standard landing page or a button appearance.
  - Navigation bar minimization on scroll.
  - Toolbar visibility priorities and an explicit overflow menu.
  - Resizable iPhone apps.
  - The design principles are back in the HIG.
- iPhone Duo (on sale 2026-10-23) moves toolbars and tab bars to the side of the screen.

**Google** (G-blog, G-a16, G-a17, G-breakpoints, G-compose-rel)
- M3 Expressive (announced May 2025, on Pixel devices since September 2025) retired several components: the navigation drawer, the bottom app bar, the small FAB and segmented buttons.
- Edge-to-edge and predictive back are the default for apps targeting Android 16.
- Android 17 (June 2026) makes large-screen resizability mandatory for apps targeting API 37.
- M3 renamed window size classes to "breakpoints" in May 2026.
- The Expressive Compose APIs ship in Compose Material 3 1.5.0, which was in beta at verification.

## Loading and Data States (both platforms)

- **First load** (no data yet): the bars render at once, and the content region shows a loading indicator or placeholder rows. Never show a blank screen. (A-loading)
- **Pull to refresh** (same request): keep the rows and show the platform refresh indicator at the top until the refresh finishes. On failure, keep the rows and show a non-blocking message. (A-progress, G-loading, house rule)
- **Changed request** (new filter, sort, scope, query, account or board): clear the affected region at once and show its loading state. Old results never sit under new filter labels. (house rule)
- **Scope:** only the region that is loading shows an indicator. Bars, navigation and unrelated regions stay usable. (house rule)
- **Empty:** say why the region is empty and offer the next step. Write different copy for "nothing yet" and "no results for this filter". (A-writing)
- **Error with nothing cached:** an error state with a retry action inside the region. **Error with content:** keep the content and show a non-blocking label or message, never an alert. (A-alerts)

## Anti-patterns

| Never | Why | Instead |
|---|---|---|
| An action (compose, add, checkout) as a tab or in the tab bar accessory | Tabs and the accessory are navigation and persistent features (A-tabbars, W25-356) | iOS: a toolbar item. Android: a FAB |
| Liquid Glass on cards, rows or backgrounds, or glass on glass | Glass belongs to the navigation layer, and stacking muddles the hierarchy (A-materials, W25-219) | Content on system backgrounds or standard materials |
| A FAB on iOS | iOS puts actions in toolbars; a FAB adds a second floating layer over the tab bar (judgment, from A-toolbars) | A `.prominent` toolbar item |
| Android bars that imitate iOS glass, iOS chevrons or iOS controls | Android users expect Material anatomy and back behavior (judgment, from A-principles familiarity and G-appbars) | Material app bar, navigation bar, back arrow and opaque surfaces |
| A hamburger menu as primary phone navigation | It hides destinations behind a tap. The HIG prefers tab bars, and M3 Expressive no longer recommends the drawer (A-tabbars, G-drawer) | Tab bar or navigation bar; navigation rail when wide |
| Free point sizes or many sizes on one screen | It breaks hierarchy and text scaling (A-type, G-type) | Text styles and type scale roles, usually 4 or fewer per screen (judgment) |
| Inconsistent margins or padding between siblings | Misalignment reads as broken and fights system margins (A-layout) | System margins and equal padding for components with the same purpose (house rule) |
| A colored left accent border on cards, rows or nav items | Color alone carries meaning, and it is decoration (house rule, A-color) | A text label or icon, with color only as support |
| Metric, stat or KPI tiles. Never propose them; in a review, flag existing ones for removal rather than polishing them | They push content down and repeat numbers without a decision attached (house rule) | Put each number where it is used: an inline count, a list row, or the profile screen |
| Stale results visible while a new request loads | People act on wrong data (house rule) | Clear the affected region; only same-request pull to refresh keeps rows |
| The same spinner for first load and refresh, or a whole-screen spinner | It hides what is happening and blocks the UI (house rule, A-loading) | First-load placeholder in the region; refresh indicator for refreshes |
| Alerts for routine, undoable or informational events | Alerts interrupt, and people learn to dismiss them (A-alerts, A-feedback) | Undo, inline status, a snackbar on Android |

## References

- `references/apple.md`: Liquid Glass layers, tab bar, toolbars, search, sheets and menus, controls, type, color, layout, motion, haptics, accessibility, iPad and iPhone Duo, API pins.
- `references/google.md`: dynamic color, type scale, shape, motion springs, navigation components, app bars and search, toolbars, FABs, buttons, sheets, loading, edge-to-edge, predictive back, accessibility, haptics, API pins.
- `references/patterns.md`: each intent mapped from iOS to Android.
- `references/checklist.md`: the review checklist.
- `references/sources.md`: official URLs, verification dates, how to fetch the HIG, and claims that could not be verified.
