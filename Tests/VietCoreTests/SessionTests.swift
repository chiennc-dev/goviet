import XCTest
@testable import VietCore

private struct Host {
    var session = TypingSession()
    var settings = InputSettings()
    var value = ""

    @discardableResult
    mutating func press(_ key: TypingKey, file: StaticString = #filePath, line: UInt = #line) -> TextEdit {
        let edit = session.process(key, settings: settings)
        XCTAssertLessThanOrEqual(edit.delete, value.count, file: file, line: line)
        value = String(value.dropLast(edit.delete)) + edit.insert
        if edit.forward {
            switch key {
            case .character(let letter): value.append(letter)
            case .literalSpace: value.append(" ")
            case .backspace: if !value.isEmpty { value.removeLast() }
            case .restore: break
            }
        }
        return edit
    }

    mutating func type(_ text: String) {
        for ch in text { press(.character(ch)) }
    }
}

final class SessionTests: XCTestCase {
    func testCompleteSentences() {
        for (method, input) in [(TypingMethod.telex, "Tooi yeeu tieengs Vieetj!"),
                                (.simpleTelex, "Tooi yeeu tieengs Vieetj!"),
                                (.vni, "To6i ye6u tie61ng Vie65t!"),
                                (.viqr, "To^i ye^u tie^'ng Vie^.t!")] {
            var host = Host()
            host.settings.options.method = method
            host.type(input)
            XCTAssertEqual(host.value, "Tôi yêu tiếng Việt!", method.rawValue)
        }
    }

    func testEditOnlyTheChangedSuffix() {
        var host = Host()
        host.type("xin cha")
        XCTAssertEqual(host.press(.character("o")), .pass)
        XCTAssertEqual(host.press(.character("f")), TextEdit(delete: 2, insert: "ào"))
        XCTAssertEqual(host.value, "xin chào")
        host.type(" 123dd.")
        XCTAssertEqual(host.value, "xin chào 123đ.")
    }

    func testEraseAndResume() {
        var host = Host()
        host.type("tieengs")
        host.press(.backspace)
        XCTAssertEqual(host.value, "tiến")
        host.press(.restore)
        XCTAssertEqual(host.value, "tieens")
        host.type(" Vieetj")
        host.press(.backspace)
        host.type("ts")
        XCTAssertEqual(host.value, "tieens Viết")
        host.type(" dduwowngf")
        host.press(.backspace)
        host.type("gs")
        XCTAssertEqual(host.value, "tieens Viết đướng")
    }

    func testRestoreAndBypass() {
        var host = Host()
        host.type("tieengs")
        XCTAssertFalse(host.press(.restore).forward)
        XCTAssertTrue(host.press(.restore).forward)
        host.type(" Vieetj")
        host.press(.literalSpace)
        XCTAssertEqual(host.value, "tieengs Vieetj ")
        host.type("a")
        host.session.reset()
        host.type("s")
        XCTAssertTrue(host.value.hasSuffix("as"))
    }

    func testShortcutsAndMacroModes() {
        var host = Host()
        host.settings.macros = ["vn": "Việt Nam", "as": "ánh sáng", "k2": "khóa 2"]
        host.type("vn, as k2\nVN vn")
        host.press(.literalSpace)
        XCTAssertEqual(host.value, "Việt Nam, ánh sáng khóa 2\nVN vn ")
        host.settings.vietnamese = false
        host.type("tieengs vn ")
        XCTAssertTrue(host.value.hasSuffix("tieengs Việt Nam "))
        host.settings.macros = [:]
        host.type("as vn ")
        XCTAssertTrue(host.value.hasSuffix("as vn "))
    }

    func testOptionalRestoration() {
        var host = Host()
        host.settings.autoRestore = true
        host.type("browser swift tieengs Vieetj. dd ass ")
        XCTAssertEqual(host.value, "browser swift tiếng Việt. đ as ")
    }

    func testEncodingAndErasure() {
        for encoding in TextEncoding.allCases {
            var host = Host()
            host.settings.encoding = encoding
            host.type("Tieengs Vieetj")
            let expected = TextToolkit.convert("Tiếng Việt", from: .unicode, to: encoding)
            XCTAssertEqual(Array(host.value.utf16), Array(expected.utf16), encoding.rawValue)
            host.press(.backspace)
            host.press(.backspace)
            let shorter = TextToolkit.convert("Tiếng Vi", from: .unicode, to: encoding)
            XCTAssertEqual(host.value, shorter)
        }
    }

    func testNoStaleEditAfterSettingsOrFocusChanges() {
        var host = Host()
        host.type("chao")
        host.settings.options.method = .vni
        host.type("2")
        XCTAssertEqual(host.value, "chao2")
        host.session.reset()
        host.type("d")
        host.session.reset()
        host.type("9")
        XCTAssertEqual(host.value, "chao2d9")
        host.type(" " + String(repeating: "p", count: 48) + "a1 a1")
        XCTAssertTrue(host.value.hasSuffix("a1 á"))
    }

    func testModifierShortcutDoesNotHijackOtherShortcuts() {
        var chord = ModifierShortcut()
        XCTAssertFalse(chord.update(control: true, shift: false, other: false))
        XCTAssertFalse(chord.update(control: true, shift: true, other: false))
        chord.cancel()
        XCTAssertFalse(chord.update(control: false, shift: true, other: false))
        XCTAssertFalse(chord.update(control: false, shift: false, other: false))
        XCTAssertFalse(chord.update(control: true, shift: true, other: false))
        XCTAssertTrue(chord.update(control: true, shift: false, other: false))
        XCTAssertFalse(chord.update(control: false, shift: false, other: false))
        XCTAssertFalse(chord.update(control: true, shift: true, other: true))
        XCTAssertFalse(chord.update(control: false, shift: false, other: false))
    }
}
