import Foundation

public struct InputSettings: Equatable, Sendable {
    public var options = TypingOptions()
    public var encoding: TextEncoding = .unicode
    public var vietnamese = true
    public var autoRestore = false
    public var macros: [String: String] = [:]
    public init() {}
}

public enum TypingKey: Equatable, Sendable {
    case character(Character)
    case backspace
    case restore
    case literalSpace
}

/// The edit is relative to the insertion point. A forwarded key follows the edit,
/// allowing the application to handle Return, punctuation and spaces normally.
public struct TextEdit: Equatable, Sendable {
    public var delete: Int
    public var insert: String
    public var forward: Bool

    public init(delete: Int = 0, insert: String = "", forward: Bool = false) {
        self.delete = delete
        self.insert = insert
        self.forward = forward
    }
    public static let pass = TextEdit(forward: true)
}

public struct TypingSession {
    // Only the active word is kept in memory. Reset on cursor or focus changes.
    private var raw = ""
    private var visible = ""
    private var literal = false
    private var previous: InputSettings?
    public init() {}

    public mutating func reset() {
        raw = ""
        visible = ""
        literal = false
        previous = nil
    }

    public mutating func process(_ key: TypingKey, settings: InputSettings) -> TextEdit {
        if previous != settings {
            reset()
            previous = settings
        }
        if !settings.vietnamese && settings.macros.isEmpty { return .pass }
        let output = settings.encoding

        switch key {
        case .restore, .literalSpace:
            defer { reset() }
            guard raw != visible else { return .pass }
            return Self.change(from: visible, to: raw, encoding: output, forward: key == .literalSpace)
        case .backspace:
            guard !visible.isEmpty, !literal else { reset(); return .pass }
            let shorter = String(visible.dropLast())
            // Delete a visible letter, even if a tone was the most recent key.
            let prior = raw
            raw = shorter
            if !shorter.isEmpty {
                for index in prior.indices.reversed() {
                    var candidate = prior
                    candidate.remove(at: index)
                    if Self.render(candidate, settings) == shorter {
                        raw = candidate
                        break
                    }
                }
                if !raw.allSatisfy({ $0.isASCII }) {
                    var prefix = String(prior.dropLast())
                    while prefix.count >= shorter.count {
                        if Self.render(prefix, settings) == shorter { raw = prefix; break }
                        prefix.removeLast()
                    }
                }
            }
            let edit = Self.change(from: visible, to: shorter, encoding: output)
            visible = shorter
            return edit.delete == 1 && edit.insert.isEmpty ? .pass : edit
        case .character(let ch):
            let method = settings.options.method
            let special = settings.vietnamese && ((method == .telex && "[]{}".contains(ch))
                || (method == .viqr && "^(+`'?~.\\".contains(ch)))
            let number = ch.isASCII && ch.isNumber && (method == .vni || (method == .viqr && ch == "0")
                || settings.macros.keys.contains(where: { $0.hasPrefix(raw + String(ch)) }))
            let partOfWord = (ch.isASCII && ch.isLetter) || number || special
            guard partOfWord else {
                defer { reset() }
                guard !literal, !raw.isEmpty else { return .pass }
                if let expansion = settings.macros[raw] {
                    return Self.change(from: visible, to: expansion, encoding: output, forward: true)
                }
                if settings.vietnamese && settings.autoRestore && raw != visible &&
                    visible.count > 1 && visible.contains(where: { !$0.isASCII }) &&
                    raw.allSatisfy({ $0.isASCII }) && !VietnameseSpelling.isPlausible(visible) {
                    return Self.change(from: visible, to: raw, encoding: output, forward: true)
                }
                return .pass
            }
            guard !literal, raw.count < 32 else {
                reset()
                literal = true
                previous = settings
                return .pass
            }
            let nextRaw = raw + String(ch)
            // Numbers outside a VNI/VIQR sequence are literal. Keep digit macros usable.
            let next = Self.render(nextRaw, settings)
            if special && next == visible + String(ch) && ch != "\\" && !raw.hasSuffix("\\") {
                reset()
                return .pass
            }
            defer { raw = nextRaw; visible = next }
            if next == visible + String(ch) { return .pass }
            return Self.change(from: visible, to: next, encoding: output)
        }
    }

    private static func render(_ raw: String, _ settings: InputSettings) -> String {
        settings.vietnamese ? VietnameseConverter.convert(raw, options: settings.options) : raw
    }

    private static func change(from old: String, to new: String, encoding: TextEncoding,
                               forward: Bool = false) -> TextEdit {
        let before = TextToolkit.convert(old, from: .unicode, to: encoding)
        let after = TextToolkit.convert(new, from: .unicode, to: encoding)
        let common = zip(before, after).prefix { $0 == $1 }.count
        return TextEdit(delete: before.count - common, insert: String(after.dropFirst(common)), forward: forward)
    }
}

/// A modifier-only shortcut fires on release, so Control-Shift plus another
/// key (e.g. a selection or IDE shortcut) never changes the input mode.
public struct ModifierShortcut {
    private var armed = false
    private var cancelled = false
    public init() {}
    public mutating func cancel() { armed = false; cancelled = true }
    public mutating func update(control: Bool, shift: Bool, other: Bool) -> Bool {
        if other { cancel() }
        defer { if !control && !shift && !other { self = Self() } }
        if control && shift {
            armed = !cancelled
        } else if armed {
            cancel()
            return true
        }
        return false
    }
}
