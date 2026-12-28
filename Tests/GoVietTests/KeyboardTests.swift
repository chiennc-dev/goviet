import AppKit
import XCTest
import Carbon.HIToolbox
import VietCore
@testable import GoViet

final class KeyboardTests: XCTestCase {
    // These checks construct events in memory only. Nothing is posted to the system.
    func testUnicodeEventRoundTrip() throws {
        var session = TypingSession()
        let source = CGEventSource(stateID: .privateState)
        let input = InputSettings()
        var got = ""
        var selected = 0
        for key in "Tooi yeeu tieengs Vieetj! Xin chaof nis." {
            let edit = session.process(.character(key), settings: input)
            let events = try XCTUnwrap(Keyboard.events(for: edit, source: source))
            XCTAssertEqual(events.count, 2 * (edit.delete + (edit.insert.isEmpty ? 0 : 1)))
            for (i, event) in events.enumerated() {
                XCTAssertEqual(event.type, i.isMultiple(of: 2) ? .keyDown : .keyUp)
                if event.type == .keyDown {
                    let ns = try XCTUnwrap(NSEvent(cgEvent: event))
                    switch Int(ns.keyCode) {
                    case kVK_LeftArrow:
                        XCTAssertTrue(ns.modifierFlags.contains(.shift))
                        selected += 1
                    case kVK_Delete: got.removeLast()
                    default:
                        XCTAssertLessThanOrEqual(selected, got.count)
                        got = String(got.dropLast(selected)) + (ns.characters ?? "")
                        selected = 0
                    }
                }
            }
            if edit.forward { got.append(key) }
        }
        XCTAssertEqual(got, "Tôi yêu tiếng Việt! Xin chào ní.")
    }

    func testSelectAndReplaceAvoidsDestructiveKeyDowns() throws {
        for (count, text) in [(1, "á"), (2, "ưa"), (3, "ếng")] {
            let edit = TextEdit(delete: count, insert: text)
            let events = try XCTUnwrap(Keyboard.events(for: edit, source: nil))
            XCTAssertEqual(events.count, (count + 1) * 2)
            for (i, cg) in events.enumerated() {
                let ns = try XCTUnwrap(NSEvent(cgEvent: cg))
                XCTAssertNotEqual(Int(ns.keyCode), kVK_Delete)
                XCTAssertNotEqual(Int(ns.keyCode), kVK_ANSI_A)
                if i < 2 * count {
                    XCTAssertEqual(Int(ns.keyCode), kVK_LeftArrow)
                    XCTAssertTrue(ns.modifierFlags.contains(.shift))
                    XCTAssertEqual(ns.characters, "\u{F702}")
                } else {
                    XCTAssertFalse(ns.modifierFlags.contains(.shift))
                    // Key-up can be translated from the physical key code by
                    // AppKit. Only key-down should insert the intended text.
                    if cg.type == .keyDown { XCTAssertEqual(ns.characters, text) }
                    var units = [UniChar](repeating: 0, count: 20)
                    var count = 0
                    cg.keyboardGetUnicodeString(maxStringLength: units.count, actualStringLength: &count,
                                                unicodeString: &units)
                    XCTAssertEqual(String(decoding: units.prefix(count), as: UTF16.self), text, "event \(i)")
                }
            }
        }
        for id in ["com.apple.TextEdit", "com.apple.Notes"] {
            XCTAssertEqual(Keyboard.ReplacementMode.mode(for: id), .select)
        }
        XCTAssertEqual(Keyboard.ReplacementMode.mode(for: "com.apple.Terminal"), .backspace)
    }

    func testTerminalDeletesAndGraphemeSafeChunks() throws {
        let edit = TextEdit(delete: 1, insert: "á")
        let events = try XCTUnwrap(Keyboard.events(for: edit, source: nil, mode: .backspace))
        XCTAssertEqual(events.count, 4)
        let first = try XCTUnwrap(NSEvent(cgEvent: events[0]))
        XCTAssertEqual(Int(first.keyCode), kVK_Delete)
        XCTAssertEqual(first.characters, "\u{7F}")
        let macro = String(repeating: "a", count: 19) + "👩‍💻" + String(repeating: "ướ", count: 20)
        let nfd = macro.decomposedStringWithCanonicalMapping
        let insert = try XCTUnwrap(Keyboard.events(for: TextEdit(insert: nfd), source: nil))
        var joined = ""
        for event in insert where event.type == .keyDown {
            let segment = try XCTUnwrap(NSEvent(cgEvent: event)?.characters)
            XCTAssertLessThanOrEqual(segment.utf16.count, 20)
            XCTAssertTrue(nfd.hasPrefix(joined + segment))
            joined += segment
        }
        XCTAssertEqual(Array(joined.utf16), Array(nfd.utf16))
    }

    func testPhysicalWThatAlreadyCarriesAHorn() {
        XCTAssertEqual(KeyMap.key(code: CGKeyCode(kVK_ANSI_W), shifted: false, text: "ư"), .character("w"))
        XCTAssertEqual(KeyMap.key(code: CGKeyCode(kVK_ANSI_W), shifted: true, text: "Ư"), .character("W"))
        XCTAssertNil(KeyMap.key(code: 0, shifted: false, text: "ư"))
        var session = TypingSession()
        let settings = InputSettings()
        for letter in "chua" { _ = session.process(.character(letter), settings: settings) }
        let key = KeyMap.key(code: CGKeyCode(kVK_ANSI_W), shifted: false, text: "ư")!
        XCTAssertEqual(session.process(key, settings: settings), TextEdit(delete: 2, insert: "ưa"))
    }

    func testABCAndCapsLock() {
        let alphabet = "abcdefghijklmnopqrstuvwxyz"
        let codes = [0,11,8,2,14,3,5,4,34,38,40,37,46,45,31,35,12,15,1,17,32,9,13,7,16,6]
        for (ch, code) in zip(alphabet, codes) {
            for shift in [true, false] {
                for caps in [true, false] {
                    XCTAssertEqual(KeyMap.ansi(code: CGKeyCode(code), shifted: shift, caps: caps),
                                   caps != shift ? ch.uppercased() : String(ch))
                }
            }
        }
        XCTAssertEqual(KeyMap.ansi(code: 33, shifted: true, caps: false), "{")
        XCTAssertEqual(KeyMap.ansi(code: 50, shifted: true, caps: false), "~")
        XCTAssertEqual(KeyMap.ansi(code: 49, shifted: false, caps: false), " ")
        XCTAssertEqual(KeyMap.ansi(code: 123, shifted: false, caps: false), "")
    }

    func testNonWordKeys() {
        XCTAssertNil(KeyMap.key(code: 48, shifted: false, text: "\t"))
        XCTAssertNil(KeyMap.key(code: 123, shifted: false, text: ""))
        XCTAssertNil(KeyMap.key(code: 51, shifted: true, text: ""))
        XCTAssertEqual(KeyMap.key(code: 51, shifted: false, text: ""), .backspace)
        XCTAssertEqual(KeyMap.key(code: 53, shifted: false, text: ""), .restore)
        XCTAssertEqual(KeyMap.key(code: 49, shifted: true, text: " "), .literalSpace)
    }

    func testPerAppSettingsAndMacroSwitches() throws {
        var prefs = Preferences()
        prefs.remember = true
        prefs.modes["one"] = false
        prefs.macros["vn"] = "Việt Nam"
        prefs.useMacros = true
        XCTAssertTrue(prefs.input(for: "one").macros.isEmpty)
        XCTAssertFalse(prefs.input(for: "one").vietnamese)
        XCTAssertTrue(prefs.input(for: "two").vietnamese)
        XCTAssertEqual(prefs.input(for: "two").macros["vn"], "Việt Nam")
        prefs.macrosInEnglish = true
        XCTAssertEqual(prefs.input(for: "one").macros["vn"], "Việt Nam")
        let encoded = try JSONEncoder().encode(prefs)
        XCTAssertEqual(try JSONDecoder().decode(Preferences.self, from: encoded), prefs)
    }
}
