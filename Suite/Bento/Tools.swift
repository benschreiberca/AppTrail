import Foundation

let utilityTools = [
  UtilityTool(
    "bento_status",
    "List the four utilities, availability and running state. No clipboard or window contents.",
    read: true),
  UtilityTool(
    "bento_request_open",
    "Ask locally to open BentoClean, BentoSnap, BentoClip or BentoBar by name. Each has separate permissions.",
    ["app": "string"], required: ["app"]),
]
