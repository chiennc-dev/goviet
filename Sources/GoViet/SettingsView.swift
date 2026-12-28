import ServiceManagement
import SwiftUI
import VietCore

let blue = Color(nsColor: .init(name: nil) { appearance in
    appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        ? NSColor(srgbRed: 0.42, green: 0.65, blue: 1, alpha: 1)
        : NSColor(srgbRed: 0.11, green: 0.32, blue: 0.84, alpha: 1)
})
let surface = Color(nsColor: .init(name: nil) { appearance in
    appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        ? NSColor(white: 0.165, alpha: 1) : .white
})

struct Box<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View {
        VStack(alignment: .leading, spacing: 0, content: content)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(surface, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(.primary.opacity(0.1), lineWidth: 1))
    }
}

struct Line<Content: View>: View {
    let label: String
    var description: String?
    @ViewBuilder var content: () -> Content
    init(_ label: String, _ description: String? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.label = label
        self.description = description
        self.content = content
    }
    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(label).fontWeight(.medium)
                if let description { Text(description).font(.callout).foregroundStyle(.secondary) }
            }
            Spacer(minLength: 4)
            content()
        }
        .padding(.vertical, description == nil ? 9 : 10)
        .frame(minHeight: 40)
    }
}

struct SwitchLine: View {
    let label: String
    @Binding var value: Bool
    var body: some View {
        Line(label) {
            Toggle(label, isOn: $value).labelsHidden().toggleStyle(.switch).controlSize(.small)
        }
    }
}

struct SettingsView: View {
    @ObservedObject var model: Model
    @Environment(\.colorScheme) private var appearance

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider()
            VStack(alignment: .leading, spacing: 17) {
                HStack(alignment: .center) {
                    Text(model.panel.rawValue).font(.system(size: 26, weight: .bold))
                    Spacer()
                    Picker("Chế độ gõ", selection: $model.mode) {
                        Text("Tiếng Việt").tag(true)
                        Text("Tiếng Anh").tag(false)
                    }.pickerStyle(.segmented).labelsHidden().frame(width: 200)
                }
                switch model.panel {
                case .keyboard: KeyboardPane(model: model)
                case .macros: MacroPane(model: model)
                case .apps: ApplicationsPane(model: model)
                case .tools: ToolkitPane()
                case .help: HelpPane(model: model)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 30).padding(.top, 32).padding(.bottom, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(appearance == .dark ? Color(white: 0.12) : Color(red: 0.972, green: 0.976, blue: 0.986))
        }
        .frame(width: 824, height: 624)
        .tint(blue)
        .alert("Thêm bàn phím ABC", isPresented: $model.layoutError) {
            Button("Đã hiểu", role: .cancel) {}
        } message: {
            Text("Mở Cài đặt hệ thống › Bàn phím › Nguồn đầu vào › Sửa. Bấm +, chọn Tiếng Anh › ABC rồi bấm Thêm.")
        }
        .ignoresSafeArea()
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 9) {
                Image(nsImage: NSApplication.shared.applicationIconImage)
                    .resizable().interpolation(.high).frame(width: 49, height: 49)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Gõ Việt").font(.system(size: 20, weight: .bold, design: .rounded))
                    Text("Bộ gõ macOS").font(.callout).foregroundStyle(.secondary)
                }
            }
            .padding(.leading, 4).padding(.bottom, 19)
            ForEach(Panel.allCases, id: \.self) { panel in
                let active = model.panel == panel
                Button {
                    model.panel = panel
                } label: {
                    HStack(spacing: 11) {
                        Image(systemName: panel.symbol).frame(width: 21).font(.system(size: 16))
                        Text(panel.rawValue).font(.system(size: 14, weight: active ? .semibold : .regular))
                        Spacer()
                    }.padding(.horizontal, 13).frame(height: 38).contentShape(Rectangle())
                        .foregroundColor(active ? .white : .primary)
                        .background(active ? Color(red: 0.13, green: 0.34, blue: 0.89) : .clear,
                                    in: RoundedRectangle(cornerRadius: 9))
                }.buttonStyle(.plain)
            }
            Spacer()
            Divider().padding(.bottom, 11)
            HStack(spacing: 8) {
                Circle().fill(model.tapState == .active && model.layoutOK ? (model.isExcluded ? Color.gray : .green) : .orange)
                    .frame(width: 8, height: 8)
                Text(model.stateDescription).fontWeight(.medium)
            }.padding(.leading, 10)
            Text(model.prefs.method.title + "  ·  " + (model.prefs.encoding == .unicode ? "Unicode" : model.prefs.encoding.title))
                .font(.callout).foregroundStyle(.secondary).padding(.leading, 10).lineLimit(1)
        }
        .padding(.horizontal, 15).padding(.top, 41).padding(.bottom, 26)
        .frame(width: 205)
        .frame(maxHeight: .infinity)
        .background(appearance == .dark ? Color(white: 0.155) : Color(red: 0.921, green: 0.938, blue: 0.969))
    }
}

private struct KeyboardPane: View {
    @ObservedObject var model: Model
    @State private var resetID = 0
    var body: some View {
        if model.tapState != .active || !model.layoutOK || !model.otherKeyboards.isEmpty || model.isExcluded {
            notice
        }
        Box {
            Line("Kiểu gõ") {
                Picker("Kiểu gõ", selection: $model.prefs.method) {
                    ForEach(TypingMethod.allCases, id: \.self) { Text($0.title).tag($0) }
                }.labelsHidden().pickerStyle(.segmented).frame(width: 320)
            }
            Divider()
            Line("Bảng mã") {
                Picker("Bảng mã", selection: $model.prefs.encoding) {
                    ForEach(TextEncoding.allCases, id: \.self) { Text($0.title).tag($0) }
                }.labelsHidden().frame(width: 213)
            }
            Divider()
            Line("Phím chuyển Việt / Anh") {
                Picker("Phím chuyển", selection: $model.prefs.shortcut) {
                    ForEach(Shortcut.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }.labelsHidden().frame(width: 213)
            }
        }
        Box {
            SwitchLine(label: "Cho phép gõ dấu tự do", value: $model.prefs.flexible)
            Divider()
            SwitchLine(label: "Đặt dấu kiểu mới (hoà, thuý, khoẻ)", value: $model.prefs.modern)
            Divider()
            SwitchLine(label: "Tự khôi phục từ sai chính tả khi gõ xong", value: $model.prefs.autoRestore)
            Divider()
            SwitchLine(label: "Mở Gõ Việt khi đăng nhập", value: Binding(
                get: { model.launchStatus == .enabled || model.launchStatus == .requiresApproval },
                set: { model.setLogin($0) }))
        }
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("Gõ thử").font(.system(size: 14, weight: .semibold))
                Text(model.prefs.method.sample + "  →  Tiếng Việt")
                    .font(.callout).foregroundStyle(.secondary)
                Spacer()
                Button { resetID += 1 } label: { Text("Xóa").foregroundColor(blue) }.buttonStyle(.plain)
            }
            TrialEditor(settings: model.prefs.input(for: model.active?.id))
                .id(resetID)
                .frame(minHeight: 54, maxHeight: 110)
                .background(surface, in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(blue.opacity(0.32)))
            Text("Esc để khôi phục từ gốc. Shift + Space để giữ nguyên chữ và thêm khoảng trắng.")
                .font(.callout).foregroundStyle(.secondary)
        }
        .alert("Mở khi đăng nhập", isPresented: Binding(get: { model.loginError != nil },
                                                       set: { if !$0 { model.loginError = nil } })) {
            Button("Đóng", role: .cancel) {}
        } message: { Text(model.loginError ?? "") }
    }

    private var notice: some View {
        HStack(spacing: 12) {
            Image(systemName: model.tapState == .active ? "keyboard" : "lock.open")
                .font(.system(size: 18, weight: .medium)).foregroundColor(blue).frame(width: 23)
            VStack(alignment: .leading, spacing: 3) {
                if model.tapState == .permission {
                    Text("Bật Trợ năng để gõ trong các ứng dụng").fontWeight(.semibold)
                    Text(model.layoutOK ? "Chưa cấp quyền vẫn dùng được ô Gõ thử bên dưới." : "Chọn ABC để tránh gõ dấu hai lần.")
                } else if model.tapState == .failed {
                    Text("Chưa kết nối được bàn phím").fontWeight(.semibold)
                    Text("Kiểm tra quyền Trợ năng rồi mở lại Gõ Việt.")
                } else if !model.layoutOK {
                    Text("Chuyển nguồn nhập của macOS sang ABC").fontWeight(.semibold)
                    Text("Đang chọn " + model.layoutName + ". Gõ Việt đang tạm dừng.")
                } else if model.isExcluded {
                    Text("Đang bỏ qua " + (model.active?.name ?? "ứng dụng này")).fontWeight(.semibold)
                    Text("Có thể thay đổi trong mục Ứng dụng.")
                } else {
                    Text("Một bộ gõ khác đang chạy").fontWeight(.semibold)
                    Text("Tắt " + model.otherKeyboards.joined(separator: ", ") + " để tránh xung đột.")
                }
            }.font(.callout)
            Spacer(minLength: 0)
            if !model.layoutOK {
                Button("Chọn ABC") { model.selectABC() }
            }
            if model.tapState == .permission {
                Button("Mở Trợ năng") { model.accessibility() }.buttonStyle(.borderedProminent)
            } else if model.tapState == .failed {
                Button("Thử lại") { model.retry?() }
            } else if model.layoutOK {
                Button(model.isExcluded ? "Ứng dụng" : "Hướng dẫn") { model.panel = model.isExcluded ? .apps : .help }
            }
        }.padding(.horizontal, 14).frame(height: 61)
            .background(blue.opacity(0.085), in: RoundedRectangle(cornerRadius: 12))
    }
}
