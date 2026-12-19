# WindowTrail

WindowTrail arranges the focused window in another app. It starts with window control off. Its menu bar icon looks like a rectangle split in two.

1. Open WindowTrail and choose **Open Accessibility Settings…**. In System Settings, allow WindowTrail if you want it to move windows. Only you can grant this access.
2. Turn on **Window control**. Choose a modifier combination and assign keys in the layout catalog. Select **Off** on an individual row to release that shortcut.
3. Focus a window in another app and press a shortcut or choose a layout from the menu bar. Choose **Undo** while that same window is focused to restore its last position and size.

Turn off **Window control** to release all shortcuts and block window changes from the menu, keyboard and MCP. The menu bar icon still opens WindowTrail. Quit from the menu to end the process and clear undo history. Your shortcut preferences and window control setting persist.

## Default shortcuts

Hold Control, Option and Command (⌃⌥⌘) together with the key below. Letters and numbers refer to physical US keyboard positions.

| Layout | Key |
| --- | --- |
| Left, right, top, bottom half | ←, →, ↑, ↓ |
| Top left, top right | U, I |
| Bottom left, bottom right | J, K |
| Left, middle, right third | 1, 2, 3 |
| Maximize in the usable screen area | Return |
| Center at the current size, shrinking if needed to fit | C |
| Undo for the focused window | Z |

WindowTrail registers specific modified shortcuts through Carbon. It does not monitor ordinary typing. If macOS rejects a shortcut, the app marks that row and keeps the other shortcuts working. Choose another key or modifier combination, or release the conflicting shortcut in the other app and click **Retry Shortcuts**. Some apps use other ways of intercepting keyboard events. If Rectangle or another utility also responds, give the apps different shortcuts. WindowTrail leaves other apps and their settings alone.

## Displays and undo

The layout uses the visible area of the display containing the largest portion of the window, excluding the menu bar and Dock. A fully off-screen window uses the nearest display. Maximize stays on the desktop. Exit native full screen first.

Undo remembers one previous frame per window, for up to 50 recently changed windows in this process. It matches the original Accessibility window object, without saving window titles. An unavailable original display or an app-enforced size constraint can prevent exact restoration. Reconnect the display or remove the constraint and retry. Some windows cannot be moved or resized. Apps that adjust their frames asynchronously may report a mismatch.

## Local MCP access

The footer offers separate, session-only MCP access to five tools.

- `windowtrail_status` reports window control and Accessibility status, modifier preset, keys and failed registrations.
- `windowtrail_layouts` lists layout IDs, assigned keys and supported key choices.
- `windowtrail_settings` accepts a `modifiers` preset, a `layout` and `key` pair, or both. Valid presets are `controlOptionCommand`, `controlOption`, `controlShiftOption` and `optionCommand`. Use `undo` for the undo shortcut or `off` as a key to disable a shortcut. Settings persist.
- `windowtrail_apply` takes a `layout` ID and acts on the window focused when the request runs.
- `windowtrail_undo` restores the focused window if it has a saved frame.

MCP cannot grant Accessibility access or turn on window control. While MCP is enabled, local processes running as your Mac user can change shortcut preferences, including while window control is off. The tools do not return window titles or content.
