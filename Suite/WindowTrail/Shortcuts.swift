import Carbon
import Foundation

enum WindowModifiers: String, CaseIterable {
  case controlOptionCommand, controlOption, controlShiftOption, optionCommand
  var flags: UInt32 {
    switch self {
    case .controlOptionCommand: UInt32(controlKey | optionKey | cmdKey)
    case .controlOption: UInt32(controlKey | optionKey)
    case .controlShiftOption: UInt32(controlKey | shiftKey | optionKey)
    case .optionCommand: UInt32(optionKey | cmdKey)
    }
  }
  var symbols: String {
    switch self {
    case .controlOptionCommand: "⌃⌥⌘"
    case .controlOption: "⌃⌥"
    case .controlShiftOption: "⌃⇧⌥"
    case .optionCommand: "⌥⌘"
    }
  }
}

final class WindowShortcuts {
  static let codes: [String: Int] = [
    "←": kVK_LeftArrow, "→": kVK_RightArrow, "↑": kVK_UpArrow, "↓": kVK_DownArrow,
    "↩": kVK_Return, "1": kVK_ANSI_1, "2": kVK_ANSI_2, "3": kVK_ANSI_3,
    "4": kVK_ANSI_4, "5": kVK_ANSI_5, "6": kVK_ANSI_6, "7": kVK_ANSI_7,
    "8": kVK_ANSI_8, "9": kVK_ANSI_9, "0": kVK_ANSI_0,
    "A": kVK_ANSI_A, "B": kVK_ANSI_B, "C": kVK_ANSI_C, "D": kVK_ANSI_D,
    "E": kVK_ANSI_E, "F": kVK_ANSI_F, "G": kVK_ANSI_G, "H": kVK_ANSI_H,
    "I": kVK_ANSI_I, "J": kVK_ANSI_J, "K": kVK_ANSI_K, "L": kVK_ANSI_L,
    "M": kVK_ANSI_M, "N": kVK_ANSI_N, "O": kVK_ANSI_O, "P": kVK_ANSI_P,
    "Q": kVK_ANSI_Q, "R": kVK_ANSI_R, "S": kVK_ANSI_S, "T": kVK_ANSI_T,
    "U": kVK_ANSI_U, "V": kVK_ANSI_V, "W": kVK_ANSI_W, "X": kVK_ANSI_X,
    "Y": kVK_ANSI_Y, "Z": kVK_ANSI_Z,
  ]
  static let choices = ["off"] + codes.keys.sorted()
  static let defaults = [
    "left": "←", "right": "→", "top": "↑", "bottom": "↓",
    "topLeft": "U", "topRight": "I", "bottomLeft": "J", "bottomRight": "K",
    "firstThird": "1", "middleThird": "2", "lastThird": "3",
    "maximize": "↩", "center": "C", "undo": "Z",
  ]

  private var handler: EventHandlerRef?
  private var refs: [EventHotKeyRef] = []
  private var actions: [UInt32: String] = [:]
  private var sequence: UInt32 = 0
  private static let signature: UInt32 = 0x5754_524C
  var onAction: ((String) -> Void)?

  func stop() {
    refs.forEach { UnregisterEventHotKey($0) }
    refs.removeAll()
    actions.removeAll()
    if let handler { RemoveEventHandler(handler) }
    handler = nil
  }

  deinit { stop() }

  func register(_ keys: [String: String], modifiers: WindowModifiers) -> Set<String> {
    stop()
    var type = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    let installed = InstallEventHandler(
      GetApplicationEventTarget(),
      { _, event, context in
        var key = EventHotKeyID()
        guard let event, let context,
          GetEventParameter(
            event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
            nil, MemoryLayout<EventHotKeyID>.size, nil, &key) == noErr,
          key.signature == WindowShortcuts.signature
        else { return OSStatus(eventNotHandledErr) }
        let owner = Unmanaged<WindowShortcuts>.fromOpaque(context).takeUnretainedValue()
        if let action = owner.actions[key.id] { owner.onAction?(action) }
        return noErr
      }, 1, &type, Unmanaged.passUnretained(self).toOpaque(), &handler)
    var conflicts = Set<String>()
    for (action, key) in keys {
      guard let code = Self.codes[key] else { continue }
      sequence &+= 1
      let id = EventHotKeyID(signature: Self.signature, id: sequence)
      var ref: EventHotKeyRef?
      if installed == noErr,
        RegisterEventHotKey(
          UInt32(code), modifiers.flags, id, GetApplicationEventTarget(),
          UInt32(kEventHotKeyExclusive), &ref) == noErr,
        let ref
      {
        actions[sequence] = action
        refs.append(ref)
      } else {
        conflicts.insert(action)
      }
    }
    return conflicts
  }
}
