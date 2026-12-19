import Foundation

let utilityTools: [UtilityTool] = [
  UtilityTool(
    "bartrail_status",
    "Read controls and every shortcut group, including hidden groups and members, in order. Positions start at 1.",
    read: true),
  UtilityTool(
    "bartrail_apps",
    "List available application names and bundle IDs. Optional search by name or ID. Does not open applications.",
    ["search": "string"], read: true),
  UtilityTool(
    "bartrail_settings",
    "Set enabled, collapsed (hide icons left of the divider), delay (0 for manual, 1–120 seconds to hide again), or style (compact, names, icons, both).",
    ["enabled": "boolean", "collapsed": "boolean", "delay": "integer", "style": "string"]),
  UtilityTool(
    "bartrail_create_group",
    "Create an empty shortcut group with a unique name up to 24 characters. Returns groupID.",
    ["name": "string"], required: ["name"]),
  UtilityTool(
    "bartrail_edit_group",
    "Change a group’s name, visibility, symbol (see symbols in status), or 1-based position including hidden groups.",
    [
      "groupID": "string", "name": "string", "visible": "boolean", "symbol": "string",
      "position": "integer",
    ], required: ["groupID"]),
  UtilityTool(
    "bartrail_delete_group", "Remove a group and its shortcuts. Installed apps are untouched.",
    ["groupID": "string"], required: ["groupID"]),
  UtilityTool(
    "bartrail_add_app",
    "Append an installed app shortcut by bundleID from bartrail_apps. Does not launch it.",
    ["groupID": "string", "bundleID": "string"], required: ["groupID", "bundleID"]),
  UtilityTool(
    "bartrail_edit_app",
    "Change shortcut visibility or 1-based position within a group, counting hidden shortcuts.",
    ["groupID": "string", "bundleID": "string", "visible": "boolean", "position": "integer"],
    required: ["groupID", "bundleID"]),
  UtilityTool(
    "bartrail_remove_app", "Remove a shortcut from a group without changing the installed app.",
    ["groupID": "string", "bundleID": "string"], required: ["groupID", "bundleID"]),
]
