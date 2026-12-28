import AppKit
import Carbon.HIToolbox
import XCTest
import VietCore
@testable import GoViet

/// Feed the actual outbound keys to an isolated macOS text view. No event tap,
/// global event posting, clipboard access or Accessibility permission is used.
final class TextKitTests: XCTestCase {
    func testTrialEditorAndPhysicalW() async throws {
        try await MainActor.run {
            _ = NSApplication.shared
            let field = TrialTextView(frame: NSRect(x: 0, y: 0, width: 600, height: 90))
            let window = NSWindow(contentRect: field.bounds, styleMask: .titled, backing: .buffered, defer: false)
            window.contentView!.addSubview(field)
            window.makeFirstResponder(field)
            let steps: [(Int, String, String)] = [
                (kVK_ANSI_A, "a", "a"), (kVK_ANSI_S, "s", "á"), (kVK_Space, " ", "á "),
                (kVK_ANSI_C, "c", "á c"), (kVK_ANSI_H, "h", "á ch"), (kVK_ANSI_U, "u", "á chu"),
                (kVK_ANSI_A, "a", "á chua"), (kVK_ANSI_W, "ư", "á chưa"),
                (kVK_ANSI_S, "s", "á chứa")
            ]
            for (code, text, expected) in steps {
                let event = try XCTUnwrap(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [],
                    timestamp: 0, windowNumber: window.windowNumber, context: nil,
                    characters: text, charactersIgnoringModifiers: text, isARepeat: false, keyCode: UInt16(code)))
                field.keyDown(with: event)
                XCTAssertEqual(field.string, expected)
                XCTAssertFalse(field.hasMarkedText())
            }
        }
    }

    func testNaturalTypingInTextKit() async throws {
        try await MainActor.run {
            _ = NSApplication.shared
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 690, height: 200),
                                  styleMask: .titled, backing: .buffered, defer: false)
            let field = NSTextView(frame: window.contentView!.bounds)
            field.isAutomaticTextReplacementEnabled = false
            field.isAutomaticSpellingCorrectionEnabled = false
            field.isContinuousSpellCheckingEnabled = false
            window.contentView!.addSubview(field)
            window.makeFirstResponder(field)
            let source = CGEventSource(stateID: .privateState)
            let prefix = "Đã gõ 👩‍💻 "
            let suffix = " | cuối"
            let cases = [
                ("as", "á"), ("chuaw", "chưa"), ("chuwa", "chưa"), ("chwa", "chưa"),
                ("w aw ow uw", "ư ă ơ ư"), ("aws asw", "ắ ắ"), ("uwos", "ướ"),
                ("chuaws", "chứa"), ("chuawf", "chừa"), ("chuawx", "chữa"),
                ("chuawj", "chựa"), ("chuarw", "chửa"), ("chuaww", "chuaw"),
                ("AS CHUAW", "Á CHƯA"), ("asf asz ass", "à a as"),
                ("nuowcs dduwowngf", "nước đường"),
                ("as chuaw as chuaw as chuaw", "á chưa á chưa á chưa"),
                ("tooi uwng chuaw", "tôi ưng chưa"),
                ("Truaw nay chuaw awn, uoongs suawx chuaw?", "Trưa nay chưa ăn, uống sữa chưa?")
            ]
            let variants: [(Bool, Keyboard.ReplacementMode)] = [
                (false, .select), (true, .select), (false, .backspace), (true, .backspace)
            ]
            for (rich, mode) in variants {
                field.isRichText = rich
                for (raw, expected) in cases {
                    field.string = prefix + suffix
                    field.setSelectedRange(NSRange(location: prefix.utf16.count, length: 0))
                    var session = TypingSession()
                    let settings = InputSettings()
                    for ch in raw {
                        let edit = session.process(.character(ch), settings: settings)
                        let events = try XCTUnwrap(Keyboard.events(for: edit, source: source, mode: mode))
                        for event in events {
                            let ns = try XCTUnwrap(NSEvent(cgEvent: event))
                            let before = field.string
                            if event.type == .keyDown { field.keyDown(with: ns) }
                            else { field.keyUp(with: ns) }
                            if ns.keyCode == kVK_LeftArrow {
                                XCTAssertEqual(field.string, before, "Selection alone must not erase text for \(raw)")
                            }
                        }
                        if edit.forward {
                            field.insertText(String(ch), replacementRange: field.selectedRange())
                        }
                        XCTAssertFalse(field.hasMarkedText(), raw)
                    }
                    XCTAssertEqual(field.string, prefix + expected + suffix, "keys=\(raw), rich=\(rich)")
                    XCTAssertEqual(field.selectedRange(), NSRange(location: (prefix + expected).utf16.count, length: 0), raw)
                }
            }
        }
    }
}
