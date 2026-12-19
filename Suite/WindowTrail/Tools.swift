import Foundation

let utilityTools: [UtilityTool] = [
  UtilityTool(
    "windowtrail_status", "Read window control, Accessibility and shortcut status.", read: true),
  UtilityTool(
    "windowtrail_layouts", "List layouts, assigned keys and supported key choices.", read: true),
  UtilityTool(
    "windowtrail_settings",
    "Change modifiers (controlOptionCommand, controlOption, controlShiftOption or optionCommand), or provide layout (including undo) and key (off disables it).",
    ["modifiers": "string", "layout": "string", "key": "string"]),
  UtilityTool(
    "windowtrail_apply", "Move the focused window to a layout from windowtrail_layouts.",
    ["layout": "string"], required: ["layout"]),
  UtilityTool("windowtrail_undo", "Restore the focused window’s previous position and size."),
]
