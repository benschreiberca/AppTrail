# Utility family design

Trail is the four-card launcher. The window starts at 840 × 570 pt with a 760 × 556 pt minimum. Its status strip reports launcher access only. Each app owns a separate process and its own macOS permissions. Each utility remains usable independently. A user should be able to switch tools without relearning where to find settings, permission status, or the primary action.

## Shared presentation

The reference implementation is in [SuiteUI.swift](../SuiteUI.swift). The shared primitives are SuiteStyle, SuiteSymbol, SuiteSurface and SuiteStatus. Keep scanner-specific types separate from those primitives when moving them to a module.

| Element | Default | Behavior |
|---|---|---|
| Window | 1000 × 710 pt, minimum 860 × 570 | Resize the detail pane. Keep the sidebar and status strip stable. |
| Sidebar | 254 pt, regular material | Search first, Launcher second, local tools or apps below. Command-F focuses search. |
| Content | 20 pt outer inset, 12–16 pt between sections | Show a title, a summary and a primary action before the scrolling region. |
| Typography | System title, headline, body, callout, caption | Use monospaced digits for totals. Keep paths selectable with middle truncation and a full tooltip. |
| Surfaces | 12 pt corners, control background, 1 pt quaternary stroke | One surface per logical group. Rows use separators. |
| Category symbol | 27 pt tile, 8 pt corners, 13 pt SF Symbol | Match the icon with a text heading. Use consistent semantic colors. |
| Status | 28 pt bottom strip, 12 pt system text | Visible in launcher, detail and result screens. Link-style commands, accessible status text. |
| Actions | System accent, native buttons | Name the operation. Use an ellipsis if another decision follows. Reserve destructive styling for confirmation. |

Use system palette and materials for dark mode and light mode. Small colored symbols help distinguish categories. Blue identifies the app, indigo identifies data, orange indicates caches or attention, teal indicates saved state, purple indicates shared data. A dot always has an adjacent text status. Do not use green as a guarantee that deletion is safe.

## Layout contract

1. AppTrail lists installed apps with **Open** and **Review Files** as separate actions. A module may add a dedicated home view, but should retain the same sidebar and status strip.
2. The detail header gives identity, totals or activity, and close or refresh. Global actions stay visible above the scroll area. Group actions stay next to their group.
3. The action footer reports the exact selection. Show a lower bound or an unavailable indicator for partial measurements. Never infer that a missing last-use date means an app is unused.
4. The status strip displays effective permissions, agent access and a path to details. A conditional setup message explains why access is useful. Keep permission state separate from data-selection safeguards.
5. Opt in to agent access per launch. A user can shut it off in one action. Require local confirmation to launch an app or move or restore files. Document which settings and actions each enabled utility exposes directly.
6. Preserve keyboard navigation and VoiceOver labels. Test the minimum window, long localized strings, mixed access, empty results, asynchronous errors and reduced transparency.

## Utility patterns

| Module | Shared pattern | Additional requirements |
|---|---|---|
| Windows | Shortcut list, layout preview, restore | Show Accessibility status. Handle monitors, wake and Spaces. |
| Clipboard | Searchable history, pinned items, pause | Show recording status continuously. Exclude concealed data. Restrict agents to settings by default. |
| Menu bar | Visible and hidden groups, per-display controls | Explain any screen or accessibility access separately. |
| Storage and stats | Category totals and drill-down | Use bounded scans. Suspend work when no view or monitor needs it. |
| Dictation | Device and model selection | Visible microphone status, clear retention controls and a stop action. |

New modules should declare a stable ID, title, symbol, settings schema, launch action, permission descriptions and agent tools. Future utilities should reuse the same components and vocabulary. This document describes a family direction. The current build ships Trail, AppTrail, WindowTrail, ClipTrail and BarTrail. Storage, statistics and dictation are future ideas.
