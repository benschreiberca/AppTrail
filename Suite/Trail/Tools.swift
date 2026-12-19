import Foundation

let utilityTools = [
  UtilityTool(
    "trail_status",
    "List the four utilities, availability and running state. No clipboard or window contents.",
    read: true),
  UtilityTool(
    "trail_request_open",
    "Ask locally to open AppTrail, WindowTrail, ClipTrail or BarTrail by name. Each has separate permissions.",
    ["app": "string"], required: ["app"]),
]
