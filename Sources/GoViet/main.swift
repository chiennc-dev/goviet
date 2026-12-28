import AppKit
import Carbon.HIToolbox
import ServiceManagement
import SwiftUI
import VietCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = Model()
    lazy var keyboard = Keyboard(model: model)
    private var window: NSWindow?
    private var status: NSStatusItem?
    private var heartbeat: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        installEditMenu()
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        status = item
        item.button?.target = self
        item.button?.action = #selector(statusClicked)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        model.onChange = { [weak self] in self?.keyboard.reset(); self?.updateButton() }
        model.retry = { [weak self] in self?.keyboard.stop(); self?.checkState() }

        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didActivateApplicationNotification, NSWorkspace.didWakeNotification,
                     NSWorkspace.sessionDidBecomeActiveNotification, NSWorkspace.sessionDidResignActiveNotification] {
            workspace.addObserver(self, selector: #selector(contextChanged), name: name, object: nil)
        }
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            workspace.addObserver(self, selector: #selector(appListChanged), name: name, object: nil)
        }
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(layoutChanged),
            name: Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String), object: nil)
        contextChanged()
        appListChanged()
        checkState()
        heartbeat = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in self?.checkState() }
        heartbeat?.tolerance = 0.35
        if model.tapState != .active || !UserDefaults.standard.bool(forKey: "openedSettings") {
            show(.keyboard)
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        show(.keyboard)
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        heartbeat?.invalidate()
        keyboard.stop()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        DistributedNotificationCenter.default().removeObserver(self)
    }

    @objc private func appListChanged() { model.refreshApps() }

    @objc private func contextChanged() {
        keyboard.reset()
        let front = NSWorkspace.shared.frontmostApplication
        if let front, front.processIdentifier != ProcessInfo.processInfo.processIdentifier {
            model.active = front.bundleIdentifier.map { ActiveApp(id: $0, name: front.localizedName ?? $0) }
            keyboard.setTarget(front.processIdentifier)
        } else {
            keyboard.setTarget(nil)
        }
        layoutChanged()
        if NSApp.isActive { model.launchStatus = SMAppService.mainApp.status }
    }

    @objc private func layoutChanged() {
        keyboard.reset()
        model.updateLayout()
        updateButton()
    }

    private func checkState() {
        let state = keyboard.connect()
        if model.tapState != state {
            model.tapState = state
            contextChanged()
        }
        let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier
        if pid != ProcessInfo.processInfo.processIdentifier && pid != keyboard.targetPID { contextChanged() }
        keyboard.checkSecureInput()
    }

    private func updateButton() {
        guard let button = status?.button else { return }
        let symbol: String
        if model.tapState != .active || !model.layoutOK { symbol = "exclamationmark.circle" }
        else if model.isExcluded { symbol = "pause.circle" }
        else { symbol = model.mode ? "v.square.fill" : "e.square" }
        button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: "Gõ Việt • " + model.stateDescription)?
            .withSymbolConfiguration(.init(pointSize: 16, weight: .medium))
        button.toolTip = "Gõ Việt · " + model.stateDescription + " · " + model.prefs.method.title +
            "\nBấm để đổi chế độ. Bấm chuột phải để mở menu."
    }

    @objc private func statusClicked(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true ||
           event?.modifierFlags.contains(.option) == true {
            optionsMenu().popUp(positioning: nil, at: NSPoint(x: 0, y: sender.bounds.minY - 4), in: sender)
        } else if model.tapState != .active || !model.layoutOK {
            show(.keyboard)
        } else if model.isExcluded {
            show(.apps)
        } else {
            model.mode.toggle()
        }
    }

    private func optionsMenu() -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        let title = menu.addItem(withTitle: "Gõ Việt  ·  " + model.stateDescription, action: nil, keyEquivalent: "")
        title.isEnabled = false
        let toggle = menu.addItem(withTitle: model.mode ? "Chuyển sang tiếng Anh" : "Chuyển sang tiếng Việt",
                                  action: #selector(toggleMode), keyEquivalent: "")
        toggle.target = self
        toggle.isEnabled = !model.isExcluded
        menu.addItem(.separator())
        for method in TypingMethod.allCases {
            let option = menu.addItem(withTitle: method.title, action: #selector(methodClicked), keyEquivalent: "")
            option.target = self
            option.representedObject = method.rawValue
            option.state = model.prefs.method == method ? .on : .off
        }
        if let app = model.active {
            menu.addItem(.separator())
            let skip = menu.addItem(withTitle: "Bỏ qua " + app.name, action: #selector(toggleExcluded), keyEquivalent: "")
            skip.target = self
            skip.state = model.isExcluded ? .on : .off
            skip.representedObject = app
        }
        menu.addItem(.separator())
        for panel in Panel.allCases {
            let item = menu.addItem(withTitle: panel == .keyboard ? "Cài đặt…" : panel.rawValue + "…",
                                    action: #selector(panelClicked), keyEquivalent: panel == .keyboard ? "," : "")
            item.target = self
            item.representedObject = panel.rawValue
            item.image = NSImage(systemSymbolName: panel.symbol, accessibilityDescription: nil)
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Thoát Gõ Việt", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q").target = NSApp
        return menu
    }

    @objc private func toggleMode() { model.mode.toggle() }

    @objc private func toggleExcluded(_ item: NSMenuItem) {
        if let app = item.representedObject as? ActiveApp {
            model.prefs.excluded[app.id] = model.prefs.excluded[app.id] == nil ? app.name : nil
        }
    }

    @objc private func methodClicked(_ item: NSMenuItem) {
        if let value = item.representedObject as? String, let method = TypingMethod(rawValue: value) {
            model.prefs.method = method
        }
    }

    @objc private func panelClicked(_ item: NSMenuItem) {
        if let value = item.representedObject as? String, let panel = Panel(rawValue: value) { show(panel) }
    }

    private func show(_ panel: Panel) {
        model.panel = panel
        model.refreshApps()
        model.updateLayout()
        if window == nil {
            let pane = SettingsView(model: model)
            let frame = NSRect(x: 0, y: 0, width: 824, height: 624)
            let window = NSWindow(contentRect: frame, styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
                                  backing: .buffered, defer: false)
            window.title = "Gõ Việt"
            window.titleVisibility = .hidden
            window.titlebarAppearsTransparent = true
            window.isMovableByWindowBackground = true
            window.isReleasedWhenClosed = false
            let host = NSHostingView(rootView: pane)
            host.sizingOptions = []
            if #available(macOS 13.3, *) { host.safeAreaRegions = [] }
            window.contentView = host
            window.setContentSize(frame.size)
            window.center()
            self.window = window
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        UserDefaults.standard.set(true, forKey: "openedSettings")
    }

    private func installEditMenu() {
        let bar = NSMenu()
        let main = NSMenu()
        bar.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = main
        main.addItem(withTitle: "Đóng cửa sổ", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        main.addItem(withTitle: "Thoát Gõ Việt", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let edit = NSMenu(title: "Sửa")
        bar.addItem(withTitle: "Sửa", action: nil, keyEquivalent: "").submenu = edit
        for (name, command, key) in [("Hoàn tác", "undo:", "z"), ("Làm lại", "redo:", "Z"),
                                     ("Cắt", "cut:", "x"), ("Sao chép", "copy:", "c"),
                                     ("Dán", "paste:", "v"), ("Chọn tất cả", "selectAll:", "a")] {
            edit.addItem(withTitle: name, action: NSSelectorFromString(command), keyEquivalent: key)
        }
        NSApp.mainMenu = bar
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
