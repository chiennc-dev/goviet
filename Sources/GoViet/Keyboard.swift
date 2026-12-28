import AppKit
import Carbon.HIToolbox
import VietCore

enum KeyMap {
    static func key(code: CGKeyCode, shifted: Bool, text: String) -> TypingKey? {
        switch Int(code) {
        case kVK_Delete: return shifted ? nil : .backspace
        case kVK_Escape: return shifted ? nil : .restore
        case kVK_Space: return shifted ? .literalSpace : .character(" ")
        case kVK_Return, kVK_ANSI_KeypadEnter: return shifted ? nil : .character("\n")
        case kVK_Tab: return nil
        default:
            // Some layouts report the already shaped letter for a physical W.
            // A literal ư supplied by any other key remains untouched.
            if code == kVK_ANSI_W, text == "ư" || text == "Ư" {
                return .character(text == "Ư" ? "W" : "w")
            }
            guard text.count == 1, let ch = text.first, ch.isASCII,
                  let byte = ch.asciiValue, (32...126).contains(byte) else { return nil }
            return .character(ch)
        }
    }

    // Some keyboard events have no Unicode payload. The fallback is only used
    // for an ABC or U.S. layout, and never for navigation or function keys.
    static func ansi(code: CGKeyCode, shifted: Bool, caps: Bool) -> String {
        let plain = Array("asdfhgzxcv§bqweryt123465=97-80]ou[ip\rlj'k;\\,/nm.\t `")
        let upper = Array("ASDFHGZXCV±BQWERYT!@#$^%+(&_*)}OU{IP\rLJ\"K:|<?NM>\t ~")
        guard code < plain.count, code != 10 else { return "" }
        let i = Int(code)
        let ch = plain[i]
        return String((ch.isLetter ? shifted != caps : shifted) ? upper[i] : ch)
    }

    static func read(_ event: CGEvent, code: CGKeyCode, allowFallback: Bool) -> TypingKey? {
        let flags = event.flags
        let shifted = flags.contains(.maskShift)
        var size = 0
        var buffer = [UniChar](repeating: 0, count: 8)
        event.keyboardGetUnicodeString(maxStringLength: buffer.count, actualStringLength: &size,
                                       unicodeString: &buffer)
        var value = String(decoding: buffer.prefix(size), as: UTF16.self)
        if value.isEmpty && allowFallback {
            value = ansi(code: code, shifted: shifted, caps: flags.contains(.maskAlphaShift))
        }
        return key(code: code, shifted: shifted, text: value)
    }
}

final class Keyboard {
    private let model: Model
    private var port: CFMachPort?
    private var source: CFRunLoopSource?
    private var session = TypingSession()
    private var chord = ModifierShortcut()
    private var swallowed = Set<CGKeyCode>()
    private var lastTime: UInt64 = 0
    private var observer: AXObserver?
    private(set) var targetPID: pid_t?
    private let eventSource = CGEventSource(stateID: .privateState)
    private static let marker: Int64 = 0x476F56696574

    init(model: Model) { self.model = model }

    func checkSecureInput() {
        if IsSecureEventInputEnabled() { reset() }
    }

    func setTarget(_ pid: pid_t?) {
        reset()
        if let observer {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
            self.observer = nil
        }
        targetPID = pid
        guard let pid, port != nil else { return }
        // Listen only for focus changes. Never request the field's text.
        var newObserver: AXObserver?
        guard AXObserverCreate(pid, { _, _, _, context in
            guard let context else { return }
            Unmanaged<Keyboard>.fromOpaque(context).takeUnretainedValue().reset()
        }, &newObserver) == .success, let newObserver else { return }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.05)
        for notification in [kAXFocusedUIElementChangedNotification, kAXFocusedWindowChangedNotification] {
            AXObserverAddNotification(newObserver, app, notification as CFString, Unmanaged.passUnretained(self).toOpaque())
        }
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(newObserver), .commonModes)
        observer = newObserver
    }

    func reset() {
        session.reset()
        chord = ModifierShortcut()
        lastTime = 0
    }

    func stop() {
        setTarget(nil)
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        if let port { CFMachPortInvalidate(port) }
        port = nil
        source = nil
        swallowed.removeAll()
        reset()
    }

    func connect() -> TapState {
        guard AXIsProcessTrusted() else {
            if port != nil { stop() }
            return .permission
        }
        if let port, CFMachPortIsValid(port) {
            if !CGEvent.tapIsEnabled(tap: port) { CGEvent.tapEnable(tap: port, enable: true) }
            return CGEvent.tapIsEnabled(tap: port) ? .active : .failed
        }
        stop()
        let types: [CGEventType] = [.keyDown, .keyUp, .flagsChanged, .leftMouseDown, .rightMouseDown, .otherMouseDown]
        let mask = types.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
        guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                                          options: .defaultTap, eventsOfInterest: mask,
                                          callback: { proxy, type, event, context in
            guard let context else { return Unmanaged.passUnretained(event) }
            let keyboard = Unmanaged<Keyboard>.fromOpaque(context).takeUnretainedValue()
            let forward = keyboard.handle(proxy, type, event)
            return forward ? Unmanaged.passUnretained(event) : nil
        }, userInfo: Unmanaged.passUnretained(self).toOpaque()),
              let runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        else { return .failed }
        port = tap
        source = runLoopSource
        CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return CGEvent.tapIsEnabled(tap: tap) ? .active : .failed
    }

    private func handle(_ proxy: CGEventTapProxy, _ type: CGEventType, _ event: CGEvent) -> Bool {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            reset()
            swallowed.removeAll()
            if let port { CGEvent.tapEnable(tap: port, enable: true) }
            return true
        }
        if event.getIntegerValueField(.eventSourceUserData) == Self.marker { return true }
        if type == .leftMouseDown || type == .rightMouseDown || type == .otherMouseDown {
            reset()
            return true
        }
        let code = CGKeyCode(truncatingIfNeeded: event.getIntegerValueField(.keyboardEventKeycode))
        if type == .keyUp { return swallowed.remove(code) == nil }
        if IsSecureEventInputEnabled() { reset(); return true }

        let flags = event.flags
        let ctrl = flags.contains(.maskControl)
        let shift = flags.contains(.maskShift)
        let alt = flags.contains(.maskAlternate)
        let meta = flags.contains(.maskCommand)
        let fn = flags.contains(.maskSecondaryFn)
        if type == .flagsChanged {
            if model.prefs.shortcut == .controlShift,
               chord.update(control: ctrl, shift: shift, other: alt || meta || fn) {
                if !model.isExcluded || NSApp.isActive { model.mode.toggle() }
            }
            if ctrl || alt || meta || fn { session.reset() }
            return true
        }
        guard type == .keyDown else { return true }
        swallowed.remove(code)
        if ctrl || shift || alt || meta || fn { chord.cancel() }
        let shortcut = model.prefs.shortcut
        if !meta && !shift && !fn && (!model.isExcluded || NSApp.isActive) &&
            ((shortcut == .optionZ && alt && !ctrl && code == kVK_ANSI_Z) ||
             (shortcut == .controlSpace && ctrl && !alt && code == kVK_Space)) {
            if event.getIntegerValueField(.keyboardEventAutorepeat) == 0 { model.mode.toggle() }
            swallowed.insert(code)
            return false
        }
        // The settings window uses its own local test editor. No text is read
        // in excluded apps, non-Latin input methods or command shortcuts.
        guard !ctrl, !alt, !meta, !fn, !NSApp.isActive, !model.isExcluded, model.layoutOK,
              let targetPID, NSWorkspace.shared.frontmostApplication?.processIdentifier == targetPID,
              model.mode || (model.prefs.useMacros && model.prefs.macrosInEnglish) else {
            session.reset()
            return true
        }
        let now = event.timestamp
        if now < lastTime || now - lastTime > 15_000_000_000 { session.reset() }
        lastTime = now
        guard let key = KeyMap.read(event, code: code, allowFallback: ["ABC", "U.S.", "US"].contains(model.layoutName)) else {
            session.reset()
            return true
        }
        let edit = session.process(key, settings: model.prefs.input(for: model.active?.id))
        guard emit(edit, proxy: proxy) else { session.reset(); return true }
        if !edit.forward { swallowed.insert(code) }
        return edit.forward
    }

    // Terminals can interpret Shift-Left as a shell escape sequence.
    enum ReplacementMode: CaseIterable {
        case select, backspace

        static func mode(for bundle: String?) -> Self {
            switch bundle {
            case "com.apple.Terminal", "com.googlecode.iterm2", "com.mitchellh.ghostty",
                 "dev.warp.Warp-Stable", "net.kovidgoyal.kitty", "org.alacritty",
                 "com.github.wez.wezterm":
                return .backspace
            default: return .select
            }
        }
    }

    // Prepare the complete edit before posting anything. Post at the current
    // tap so the edit precedes the original separator key.
    private func emit(_ edit: TextEdit, proxy: CGEventTapProxy) -> Bool {
        if edit.delete == 0 && edit.insert.isEmpty { return true }
        let mode = ReplacementMode.mode(for: model.active?.id)
        guard let events = Self.events(for: edit, source: eventSource, mode: mode) else { return false }
        for event in events { event.tapPostEvent(proxy) }
        return true
    }

    static func events(for edit: TextEdit, source: CGEventSource?,
                       mode: ReplacementMode = .select) -> [CGEvent]? {
        var events = [CGEvent]()
        func pair(_ code: Int, _ text: String, flags: CGEventFlags = []) -> Bool {
            let units = Array(text.utf16)
            for down in [true, false] {
                guard let e = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(code), keyDown: down) else {
                    return false
                }
                e.flags = flags
                e.setIntegerValueField(.eventSourceUserData, value: marker)
                // AppKit can process keycode-only editing keys differently
                // from Unicode text. Give both halves of every key its payload.
                e.keyboardSetUnicodeString(stringLength: units.count, unicodeString: units)
                events.append(e)
            }
            return true
        }

        // Keep the original text until the replacement arrives. For chuaw
        // this selects "ua" and commits "ưa" in a single text event.
        let select = mode == .select && !edit.insert.isEmpty
        for _ in 0..<edit.delete {
            if select {
                guard pair(kVK_LeftArrow, "\u{F702}", flags: [.maskShift, .maskSecondaryFn, .maskNumericPad])
                else { return nil }
            } else if !pair(kVK_Delete, "\u{7F}") { return nil }
        }

        // Keep each grapheme intact, including NFD and emoji in macros.
        // Use a non-letter carrier so a held physical A does not collide
        // with the replacement event for 'as' or 'chuaw'.
        var chunk = ""
        for ch in edit.insert {
            let size = String(ch).utf16.count
            guard size <= 20 else { return nil }
            if !chunk.isEmpty && (mode == .backspace || chunk.utf16.count + size > 20) {
                guard pair(kVK_Space, chunk) else { return nil }
                chunk = ""
            }
            chunk.append(ch)
        }
        if !chunk.isEmpty && !pair(kVK_Space, chunk) { return nil }
        return events
    }
}
