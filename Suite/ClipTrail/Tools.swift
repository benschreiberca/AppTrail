import Foundation

let utilityTools: [UtilityTool] = [
  UtilityTool("cliptrail_status", "Check capture, macOS access and history settings. Never returns clipboard contents.", read: true),
  UtilityTool("cliptrail_pause", "Pause capture. Only the user can start or resume it in ClipTrail."),
  UtilityTool("cliptrail_settings", "Set the history limit (10, 25, 50, 100 or 200) or retention in minutes (15, 60, 240, 1440 or 0 until quit). Changes that would immediately remove clips require local adjustment.",
              ["limit": "integer", "minutes": "integer"]),
]
