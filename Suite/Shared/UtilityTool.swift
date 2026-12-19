import CoreFoundation
import Foundation

struct UtilityTool {
  let name: String
  let description: String
  let fields: [String: String]
  let required: [String]
  let read: Bool

  init(
    _ name: String, _ description: String, _ fields: [String: String] = [:],
    required: [String] = [], read: Bool = false
  ) {
    self.name = name
    self.description = description
    self.fields = fields
    self.required = required
    self.read = read
  }

  var schema: Object {
    let input: Object = [
      "type": "object", "properties": fields.mapValues { ["type": $0] },
      "required": required, "additionalProperties": false,
    ]
    return [
      "name": name, "description": description, "inputSchema": input,
      "annotations": ["readOnlyHint": read, "openWorldHint": false],
    ]
  }

  func accepts(_ arguments: Object) -> Bool {
    guard required.allSatisfy({ arguments[$0] != nil }) else { return false }
    return arguments.allSatisfy { key, value in
      switch fields[key] {
      case "string": return (value as? String).map { $0.utf8.count <= 4096 } ?? false
      case "boolean": return CFGetTypeID(value as CFTypeRef) == CFBooleanGetTypeID()
      case "integer": return CFGetTypeID(value as CFTypeRef) == CFNumberGetTypeID() && value is Int
      default: return false
      }
    }
  }
}
