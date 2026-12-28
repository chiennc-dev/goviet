import AppKit
import Carbon.HIToolbox
import ServiceManagement
import SwiftUI
import VietCore

extension TypingMethod {
    var title: String {
        switch self {
        case .telex: return "Telex"
        case .simpleTelex: return "Telex gọn"
        case .vni: return "VNI"
        case .viqr: return "VIQR"
        }
    }
    var sample: String {
        switch self {
        case .telex, .simpleTelex: return "Tieengs Vieetj"
        case .vni: return "Tie61ng Vie65t"
        case .viqr: return "Tie^'ng Vie^.t"
        }
    }
}

extension TextEncoding {
    var title: String {
        switch self {
        case .unicode: return "Unicode dựng sẵn"
        case .decomposed: return "Unicode tổ hợp"
        case .tcvn3: return "TCVN3 (ABC)"
        case .vniWindows: return "VNI Windows"
        }
    }
}

enum Shortcut: String, CaseIterable, Codable {
    case controlShift = "⌃ Control + ⇧ Shift"
    case optionZ = "⌥ Option + Z"
    case controlSpace = "⌃ Control + Space"
    case none = "Không dùng"
}

struct Preferences: Codable, Equatable {
    var enabled = true
    var method = TypingMethod.telex
    var encoding = TextEncoding.unicode
    var shortcut = Shortcut.controlShift
    var modern = false
    var flexible = true
    var autoRestore = false
    var useMacros = false
    var macrosInEnglish = false
    var macros = [String: String]()
    var excluded = [String: String]()
    var remember = false
    var modes = [String: Bool]()

    func input(for id: String?) -> InputSettings {
        var settings = InputSettings()
        settings.vietnamese = mode(for: id)
        settings.options = TypingOptions(method: method, modernTone: modern, freeMarking: flexible)
        settings.encoding = encoding
        settings.autoRestore = autoRestore
        if useMacros && (settings.vietnamese || macrosInEnglish) {
            settings.macros = macros
        }
        return settings
    }

    func mode(for id: String?) -> Bool {
        if remember, let id, let mode = modes[id] { return mode }
        return enabled
    }
}

enum Panel: String, CaseIterable {
    case keyboard = "Bàn phím"
    case macros = "Gõ tắt"
    case apps = "Ứng dụng"
    case tools = "Chuyển mã"
    case help = "Hướng dẫn"

    var symbol: String {
        switch self {
        case .keyboard: return "keyboard"
        case .macros: return "text.badge.plus"
        case .apps: return "square.grid.2x2"
        case .tools: return "arrow.left.arrow.right"
        case .help: return "questionmark.circle"
        }
    }
}

enum TapState { case permission, failed, active }

struct ActiveApp: Equatable, Identifiable {
    let id: String
    let name: String
}

final class Model: ObservableObject {
    static let preferencesKey = "preferences.v1"
    @Published var prefs: Preferences {
        didSet {
            guard oldValue != prefs else { return }
            if let bytes = try? JSONEncoder().encode(prefs) {
                UserDefaults.standard.set(bytes, forKey: Self.preferencesKey)
            }
            onChange?()
        }
    }
    @Published var tapState = TapState.permission
    @Published var layoutOK = false
    @Published var layoutName = ""
    @Published var layoutError = false
    @Published var panel = Panel.keyboard
    @Published var active: ActiveApp?
    @Published var launchStatus = SMAppService.mainApp.status
    @Published var loginError: String?
    @Published var otherKeyboards: [String] = []
    @Published var running: [ActiveApp] = []
    var onChange: (() -> Void)?
    var retry: (() -> Void)?
    var isExcluded: Bool { active.map { prefs.excluded[$0.id] != nil } ?? false }
    var mode: Bool {
        get { prefs.mode(for: active?.id) }
        set {
            if prefs.remember, let id = active?.id { prefs.modes[id] = newValue }
            else { prefs.enabled = newValue }
        }
    }
    var stateDescription: String {
        switch tapState {
        case .permission: return "Chưa có quyền"
        case .failed: return "Chưa kết nối"
        case .active:
            if !layoutOK { return "Cần chọn ABC" }
            if isExcluded { return "Đang bỏ qua" }
            return mode ? "Tiếng Việt" : "Tiếng Anh"
        }
    }

    init() {
        prefs = UserDefaults.standard.data(forKey: Self.preferencesKey)
            .flatMap { try? JSONDecoder().decode(Preferences.self, from: $0) } ?? Preferences()
    }

    func refreshApps() {
        var seen = Set<String>()
        var keyboards = [String]()
        let apps = NSWorkspace.shared.runningApplications.compactMap { app -> ActiveApp? in
            guard let id = app.bundleIdentifier, id != Bundle.main.bundleIdentifier,
                  let name = app.localizedName, seen.insert(id).inserted else { return nil }
            if ["openkey", "evkey", "gotiengviet", "bamboo", "unikey"].contains(name.lowercased()) {
                keyboards.append(name)
            }
            guard app.activationPolicy == .regular else { return nil }
            return ActiveApp(id: id, name: name)
        }.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        if running != apps { running = apps }
        if otherKeyboards != keyboards { otherKeyboards = keyboards }
    }

    func updateLayout() {
        guard let input = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() else {
            layoutOK = false
            layoutName = "không xác định"
            return
        }
        func string(_ key: CFString) -> String {
            guard let ptr = TISGetInputSourceProperty(input, key) else { return "" }
            return Unmanaged<CFString>.fromOpaque(ptr).takeUnretainedValue() as String
        }
        let name = string(kTISPropertyLocalizedName)
        let type = string(kTISPropertyInputSourceType)
        var ascii = false
        if let ptr = TISGetInputSourceProperty(input, kTISPropertyInputSourceIsASCIICapable) {
            ascii = CFBooleanGetValue(Unmanaged<CFBoolean>.fromOpaque(ptr).takeUnretainedValue())
        }
        let available = ascii && type == (kTISTypeKeyboardLayout as String)
        if layoutName != name { layoutName = name }
        if layoutOK != available { layoutOK = available }
        if available && layoutError { layoutError = false }
    }

    func selectABC() {
        // Change the current input source only at the user's explicit request.
        for id in ["com.apple.keylayout.ABC", "com.apple.keylayout.US"] {
            let match = [kTISPropertyInputSourceID as String: id] as CFDictionary
            guard let list = TISCreateInputSourceList(match, false)?.takeRetainedValue() as? [TISInputSource],
                  let source = list.first, TISSelectInputSource(source) == noErr else { continue }
            layoutError = false
            updateLayout()
            return
        }
        layoutError = true
    }

    func accessibility() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    func setLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
            loginError = nil
        } catch { loginError = "Không thể đổi thiết lập đăng nhập. " + error.localizedDescription }
        launchStatus = SMAppService.mainApp.status
        if launchStatus == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
    }
}
