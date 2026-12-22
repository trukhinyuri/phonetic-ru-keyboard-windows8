// Compares macos-russian-qwerty.json with the layout that macOS itself uses.
// Run it on a Mac:  swift tests/check-macos.swift
import Carbon
import Foundation

struct Spec: Decodable {
    let keys: [[String: Value]]

    enum Value: Decodable {
        case text(String), number(Int)

        init(from decoder: Decoder) throws {
            let value = try decoder.singleValueContainer()
            if let number = try? value.decode(Int.self) { self = .number(number) } else { self = .text(try value.decode(String.self)) }
        }
    }
}

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

let id = "com.apple.keylayout.Russian-Phonetic"
let filter = [kTISPropertyInputSourceID as String: id] as CFDictionary
guard let source = (TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource])?.first,
      let property = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData)
else { fail("This Mac has no \(id).") }
let layout = Unmanaged<CFData>.fromOpaque(property).takeUnretainedValue() as Data

/// What macOS types, as "U+0451", or nil for a dead key.
func typed(key: Int, modifiers: Int) -> String? {
    var dead: UInt32 = 0
    var length = 0
    var units = [UniChar](repeating: 0, count: 8)
    let status = layout.withUnsafeBytes {
        UCKeyTranslate($0.bindMemory(to: UCKeyboardLayout.self).baseAddress!, UInt16(key), UInt16(kUCKeyActionDown),
                       UInt32(modifiers >> 8) & 0xFF, UInt32(LMGetKbdType()), 0, &dead, units.count, &length, &units)
    }
    guard status == noErr, dead == 0 else { return nil }
    return units[..<length].map { String(format: "U+%04X", $0) }.joined(separator: " ")
}

let states = ["base": 0, "shift": shiftKey, "caps": alphaLock, "capsShift": alphaLock | shiftKey, "option": optionKey,
              "shiftOption": shiftKey | optionKey, "capsOption": alphaLock | optionKey, "capsShiftOption": alphaLock | shiftKey | optionKey]
let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("macos-russian-qwerty.json")
let spec = try JSONDecoder().decode(Spec.self, from: Data(contentsOf: file))

var checked = 0, wrong = 0
for key in spec.keys {
    guard case .text(let name)? = key["key"], case .number(let code)? = key["macKeyCode"] else { fail("A key has no name or no macKeyCode.") }
    for (state, modifiers) in states.sorted(by: { $0.key < $1.key }) {
        guard case .text(let expected)? = key[state] else { fail("\(name) has no \(state).") }
        let actual = typed(key: code, modifiers: modifiers)
        checked += 1
        if actual != expected {
            wrong += 1
            print("\(name) \(state): the file says \(expected), macOS types \(actual ?? "a dead key")")
        }
    }
}
print("\(checked - wrong) of \(checked) values match macOS \(ProcessInfo.processInfo.operatingSystemVersionString)")
exit(wrong == 0 && checked > 0 ? 0 : 1)
