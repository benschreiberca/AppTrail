import Foundation

let utilityTools: [UtilityTool] = [
  UtilityTool(
    "bentosnap_status", "Read window control, Accessibility and shortcut status.", read: true),
  UtilityTool(
    "bentosnap_layouts", "List layouts, assigned keys and supported key choices.", read: true),
  UtilityTool(
    "bentosnap_settings",
    "Change modifiers (controlOptionCommand, controlOption, controlShiftOption or optionCommand), or provide layout (including undo) and key (off disables it).",
    ["modifiers": "string", "layout": "string", "key": "string"]),
  UtilityTool(
    "bentosnap_apply", "Move the focused window to a layout from bentosnap_layouts.",
    ["layout": "string"], required: ["layout"]),
  UtilityTool("bentosnap_undo", "Restore the focused window’s previous position and size."),
]
