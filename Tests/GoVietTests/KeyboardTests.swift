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
        for key in "Tooi yeeu tieengs Vieetj! Xin chaof nis." {
            let edit = session.process(.character(key), settings: input)
            let events = try XCTUnwrap(Keyboard.events(for: edit, source: source))
            XCTAssertEqual(events.count, 2 * (edit.delete + edit.insert.count))
            for (i, event) in events.enumerated() {
                XCTAssertEqual(event.type, i.isMultiple(of: 2) ? .keyDown : .keyUp)
                if event.type == .keyDown {
                    let ns = try XCTUnwrap(NSEvent(cgEvent: event))
                    if ns.keyCode == kVK_Delete { got.removeLast() }
                    else { got += ns.characters ?? "" }
                }
            }
            if edit.forward { got.append(key) }
        }
        XCTAssertEqual(got, "Tôi yêu tiếng Việt! Xin chào ní.")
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
