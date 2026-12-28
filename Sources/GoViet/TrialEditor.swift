import AppKit
import SwiftUI
import VietCore

/// Works without global accessibility access. Changes are applied only to the
/// in-app test view, using a normal replacement range rather than marked text.
final class TrialTextView: NSTextView {
    var settings = InputSettings() { didSet { if oldValue != settings { session.reset() } } }
    var onEdit: ((String) -> Void)?
    var submit: (() -> Void)?
    private var session = TypingSession()
    private var expectedCursor = NSNotFound

    override func didChangeText() {
        super.didChangeText()
        onEdit?(string)
    }

    func replaceContent(_ text: String) {
        guard text != string else { return }
        session.reset()
        string = text
        setSelectedRange(NSRange(location: text.utf16.count, length: 0))
    }

    override func mouseDown(with event: NSEvent) {
        session.reset()
        super.mouseDown(with: event)
    }

    override func resignFirstResponder() -> Bool {
        session.reset()
        return super.resignFirstResponder()
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.modifierFlags.contains(.command) { session.reset() }
        return super.performKeyEquivalent(with: event)
    }

    override func keyDown(with event: NSEvent) {
        let flags = event.modifierFlags
        if let submit, event.keyCode == 36 || event.keyCode == 76 {
            session.reset()
            submit()
            return
        }
        if submit != nil && event.keyCode == 48 {
            session.reset()
            if flags.contains(.shift) { window?.selectPreviousKeyView(self) }
            else { window?.selectNextKeyView(self) }
            return
        }
        let cursor = selectedRange()
        if cursor.length != 0 || cursor.location != expectedCursor { session.reset() }
        guard flags.intersection([.control, .option, .command, .function]).isEmpty,
              !hasMarkedText(),
              let key = KeyMap.key(code: event.keyCode, shifted: flags.contains(.shift),
                                   text: event.characters ?? "") else {
            session.reset()
            super.keyDown(with: event)
            return
        }
        let edit = session.process(key, settings: settings)
        if edit.delete > 0 || !edit.insert.isEmpty {
            let prior = (string as NSString).substring(to: cursor.location)
            guard prior.count >= edit.delete else {
                session.reset()
                super.keyDown(with: event)
                return
            }
            let length = prior.suffix(edit.delete).utf16.count
            let range = NSRange(location: cursor.location - length, length: cursor.length + length)
            insertText(edit.insert, replacementRange: range)
        }
        if edit.forward {
            switch key {
            case .character(let ch): insertText(String(ch), replacementRange: selectedRange())
            case .literalSpace: insertText(" ", replacementRange: selectedRange())
            case .backspace: deleteBackward(nil)
            case .restore: super.keyDown(with: event)
            }
        }
        expectedCursor = selectedRange().location
    }
}

struct TrialEditor: NSViewRepresentable {
    let settings: InputSettings
    var text: Binding<String>?
    var submit: (() -> Void)?
    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSScrollView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        let view = TrialTextView(frame: CGRect(origin: .zero, size: scroll.contentSize))
        view.isRichText = false
        view.allowsUndo = true
        view.isAutomaticQuoteSubstitutionEnabled = false
        view.isAutomaticDashSubstitutionEnabled = false
        view.isContinuousSpellCheckingEnabled = false
        view.isAutomaticSpellingCorrectionEnabled = false
        view.isAutomaticTextReplacementEnabled = false
        view.isAutomaticLinkDetectionEnabled = false
        view.isGrammarCheckingEnabled = false
        view.drawsBackground = false
        view.textColor = .labelColor
        view.font = .systemFont(ofSize: text == nil ? 19 : 13, weight: .regular)
        view.isVerticallyResizable = true
        view.isHorizontallyResizable = false
        view.textContainer?.widthTracksTextView = true
        view.autoresizingMask = [.width]
        view.textContainerInset = text == nil ? NSSize(width: 8, height: 10) : NSSize(width: 2, height: 5)
        view.setAccessibilityLabel(text == nil ? "Thử gõ tiếng Việt" : "Cụm từ thay thế")
        scroll.documentView = view
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        guard let view = scroll.documentView as? TrialTextView else { return }
        view.settings = settings
        if let text {
            view.submit = submit
            view.replaceContent(text.wrappedValue)
            view.onEdit = { text.wrappedValue = $0 }
        }
    }
}
