> Historical Trail 1.x design record. See the [current Bento release](../../Current-State.md) and [vision](../../Vision.md).

# Trail on macOS

The user chose separate utilities with a parent launcher. Ship a portable folder of five sibling applications. Each has an independent process, identity and permission boundary. Trail starts only the requested app. Closing Trail leaves running tools alone. Keep the existing AppTrail identity, file review and opt-in session controls. Avoid embedding privileged utilities in a monolithic process.

WindowTrail snaps and restores the focused window using macOS Accessibility and configurable shortcut controls. ClipTrail keeps a bounded, searchable, private text history with favorites, pause, exclusions and clear. Recording starts only after local opt-in. BarTrail provides a movable menu bar divider and configurable shortcut groups, multiple styles, order, visibility and agent control. Show the distinction between shortcuts and other apps’ original menu items. Reuse the native typography, semantic colors, compact footer and controls. Use Swift 5 language mode and macOS 14 or newer. Never auto-grant permissions, enable agent access, or change installed incumbents during development.
