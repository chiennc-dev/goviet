import AppKit
import SwiftUI
import VietCore

struct MacroPane: View {
    @ObservedObject var model: Model
    @State private var abbreviation = ""
    @State private var phrase = ""
    @State private var editing: String?
    private var phraseInput: InputSettings {
        var input = model.prefs.input(for: model.active?.id)
        input.macros = [:]
        input.encoding = .unicode
        return input
    }
    private var valid: Bool {
        (1...32).contains(abbreviation.count) &&
        abbreviation.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber) } &&
        (1...256).contains(phrase.utf16.count) &&
        !phrase.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !phrase.unicodeScalars.contains { CharacterSet.controlCharacters.contains($0) } &&
        phrase.allSatisfy { String($0).utf16.count <= 20 } &&
        (model.prefs.macros[abbreviation] == nil || editing == abbreviation)
    }

    var body: some View {
        Box {
            SwitchLine(label: "Bật gõ tắt", value: $model.prefs.useMacros)
            Divider()
            SwitchLine(label: "Cho phép gõ tắt khi đang ở chế độ tiếng Anh", value: $model.prefs.macrosInEnglish)
                .disabled(!model.prefs.useMacros)
        }
        VStack(alignment: .leading, spacing: 9) {
            Text(editing == nil ? "Thêm cụm từ" : "Sửa cụm từ").font(.headline)
            HStack {
                TextField("vd. vn", text: $abbreviation).frame(width: 98)
                Image(systemName: "arrow.right").foregroundStyle(.secondary)
                TrialEditor(settings: phraseInput, text: $phrase, submit: { if valid { save() } })
                    .frame(height: 27)
                    .background(surface, in: RoundedRectangle(cornerRadius: 7))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(.primary.opacity(0.18)))
                    .overlay(alignment: .leading) {
                        if phrase.isEmpty {
                            Text("Việt Nam").padding(.leading, 7).foregroundStyle(.tertiary).allowsHitTesting(false)
                        }
                    }
                if editing != nil { Button("Hủy") { clear() } }
                Button(editing == nil ? "Thêm" : "Lưu") { save() }
                    .disabled(!valid).buttonStyle(.borderedProminent)
            }.textFieldStyle(.roundedBorder).controlSize(.large).onSubmit { if valid { save() } }
            if editing != abbreviation && model.prefs.macros[abbreviation] != nil {
                Text("Từ gõ tắt này đã có. Chọn biểu tượng bút để chỉnh sửa.").foregroundColor(.orange).font(.callout)
            } else {
                Text("Dùng tối đa 32 chữ cái không dấu hoặc chữ số. Có phân biệt hoa và thường.")
                    .font(.callout).foregroundStyle(.secondary)
            }
        }
        if model.prefs.macros.isEmpty {
            EmptyArea(icon: "text.badge.plus", title: "Chưa có từ gõ tắt",
                      detail: "Thử thêm vn → Việt Nam rồi gõ vn và nhấn Space.")
        } else {
            Box {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(model.prefs.macros.keys.sorted(), id: \.self) { key in
                            HStack(spacing: 12) {
                                Text(key).font(.body.monospaced()).foregroundColor(blue).frame(width: 104, alignment: .leading)
                                Text(model.prefs.macros[key] ?? "").lineLimit(2)
                                Spacer()
                                Button {
                                    abbreviation = key
                                    phrase = model.prefs.macros[key] ?? ""
                                    editing = key
                                } label: { Image(systemName: "pencil") }.help("Sửa " + key)
                                Button {
                                    model.prefs.macros.removeValue(forKey: key)
                                    if editing == key { clear() }
                                } label: { Image(systemName: "trash") }.help("Xóa " + key)
                            }.padding(.vertical, 11).buttonStyle(.borderless)
                            Divider()
                        }
                    }
                }
            }
        }
        Text("Nhấn Space, Enter hoặc dấu câu để thay thế. Shift + Space để bỏ qua một lần.")
            .font(.callout).foregroundStyle(.secondary)
    }

    func clear() { editing = nil; abbreviation = ""; phrase = "" }
    func save() {
        var entries = model.prefs.macros
        if let editing { entries.removeValue(forKey: editing) }
        entries[abbreviation] = phrase
        model.prefs.macros = entries
        clear()
    }
}

private struct EmptyArea: View {
    let icon: String
    let title: String
    let detail: String
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon).font(.system(size: 32)).foregroundColor(blue)
            Text(title).font(.headline)
            Text(detail).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(surface, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct ApplicationsPane: View {
    @ObservedObject var model: Model
    var body: some View {
        Box {
            Line("Nhớ chế độ Việt / Anh cho từng ứng dụng", "Mỗi lần chuyển chế độ, Gõ Việt sẽ nhớ lựa chọn vừa dùng.") {
                Toggle("Ghi nhớ", isOn: $model.prefs.remember).labelsHidden().toggleStyle(.switch).controlSize(.small)
            }
            if model.prefs.remember, let active = model.active {
                Divider()
                Line(active.name) {
                    Text(model.mode ? "Tiếng Việt" : "Tiếng Anh").foregroundColor(blue)
                }
            }
        }
        HStack {
            Text("Ứng dụng bỏ qua").font(.headline)
            Spacer()
            Menu {
                Button("Chọn ứng dụng…") { browse() }
                Divider()
                ForEach(model.running.filter { model.prefs.excluded[$0.id] == nil }) { app in
                    Button(app.name) { model.prefs.excluded[app.id] = app.name }
                }
            } label: { Label("Thêm ứng dụng", systemImage: "plus") }.fixedSize()
        }
        if model.prefs.excluded.isEmpty {
            EmptyArea(icon: "macwindow", title: "Chưa bỏ qua ứng dụng nào",
                      detail: "Thêm trình soạn mã, trò chơi hoặc ứng dụng dùng bộ gõ riêng.")
        } else {
            Box {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(model.prefs.excluded.keys.sorted(), id: \.self) { id in
                            HStack(spacing: 12) {
                                if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) {
                                    Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                                        .resizable().frame(width: 29, height: 29)
                                }
                                Line(model.prefs.excluded[id] ?? id, id) {
                                    Button("Gỡ khỏi danh sách") { model.prefs.excluded.removeValue(forKey: id) }
                                }
                            }
                            Divider()
                        }
                    }
                }
            }
        }
        Text("Gõ Việt sẽ tạm dừng chuyển dấu, gõ tắt và phím chuyển trong các ứng dụng này.")
            .font(.callout).foregroundStyle(.secondary)
    }
    private func browse() {
        let picker = NSOpenPanel()
        picker.allowedContentTypes = [.applicationBundle]
        picker.directoryURL = URL(fileURLWithPath: "/Applications")
        picker.allowsMultipleSelection = true
        picker.prompt = "Thêm"
        guard picker.runModal() == .OK else { return }
        for url in picker.urls {
            guard let id = Bundle(url: url)?.bundleIdentifier, id != Bundle.main.bundleIdentifier else { continue }
            model.prefs.excluded[id] = url.deletingPathExtension().lastPathComponent
        }
    }
}

struct ToolkitPane: View {
    @State private var source = TextEncoding.tcvn3
    @State private var target = TextEncoding.unicode
    @State private var strip = false
    @State private var text = ""
    @State private var copied = false
    var result: String { TextToolkit.convert(text, from: source, to: target, stripMarks: strip) }

    var body: some View {
        Box {
            HStack(spacing: 13) {
                picker("Từ", $source)
                Button {
                    let tmp = source
                    source = target
                    target = tmp
                } label: { Image(systemName: "arrow.left.arrow.right") }.help("Đổi chiều chuyển mã")
                picker("Sang", $target)
            }.padding(.vertical, 11)
            Divider()
            SwitchLine(label: "Bỏ dấu tiếng Việt", value: $strip)
        }
        HStack {
            Text("Văn bản gốc").font(.headline)
            Spacer()
            Button("Xóa") { text = "" }.disabled(text.isEmpty)
            Button("Dán từ bộ nhớ tạm") {
                if let value = NSPasteboard.general.string(forType: .string) { text = value }
            }
        }
        TextEditor(text: $text).font(.system(size: 15)).scrollContentBackground(.hidden)
            .padding(9).background(surface, in: RoundedRectangle(cornerRadius: 9))
        HStack {
            Text("Kết quả").font(.headline)
            Spacer()
            Button(copied ? "Đã sao chép" : "Sao chép kết quả") {
                let board = NSPasteboard.general
                board.clearContents()
                copied = board.setString(result, forType: .string)
            }.disabled(text.isEmpty).buttonStyle(.borderedProminent)
        }
        ScrollView {
            Text(verbatim: result).font(.system(size: 15)).textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .topLeading).padding(12)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(surface, in: RoundedRectangle(cornerRadius: 9))
            .onChange(of: result) { _ in copied = false }
        Text("Chuyển văn bản thuần. Phông TCVN3 có thể làm mất phân biệt chữ hoa có dấu.")
            .font(.callout).foregroundStyle(.secondary)
    }

    func picker(_ label: String, _ selection: Binding<TextEncoding>) -> some View {
        Picker(label, selection: selection) {
            ForEach(TextEncoding.allCases, id: \.self) { Text($0.title).tag($0) }
        }.frame(maxWidth: .infinity)
    }
}

struct HelpPane: View {
    @ObservedObject var model: Model

    var body: some View {
        Box {
            Line("1. Chọn bàn phím ABC hoặc U.S.", "Tắt các bộ gõ khác. Nguồn nhập hiện tại là " + model.layoutName + ".") {
                if !model.layoutOK { Button("Chọn ABC") { model.selectABC() } }
            }
            Divider()
            Line("2. Cho phép Gõ Việt trong Trợ năng", "Cài đặt hệ thống › Quyền riêng tư & Bảo mật › Trợ năng") {
                if model.tapState == .active {
                    Image(systemName: "checkmark.circle.fill").foregroundColor(.green)
                } else { Button("Mở Trợ năng") { model.accessibility() } }
            }
            Divider()
            Line("3. Chọn V trên thanh menu rồi gõ thử", "Bấm V / E để đổi chế độ. Bấm chuột phải để mở menu.") {}
        }
        VStack(alignment: .leading, spacing: 9) {
            Text("Quy tắc gõ").font(.headline)
            Box {
                Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 10) {
                    GridRow {
                        Text("Ký tự").fontWeight(.semibold)
                        Text("Telex").fontWeight(.semibold)
                        Text("VNI").fontWeight(.semibold)
                        Text("VIQR").fontWeight(.semibold)
                    }
                    Divider()
                    GridRow {
                        Text("sắc, huyền, hỏi, ngã, nặng")
                        Text("s f r x j")
                        Text("1 2 3 4 5")
                        Text("' ` ? ~ .")
                    }
                    GridRow {
                        Text("ă â ê ô")
                        Text("aw aa ee oo")
                        Text("a8 a6 e6 o6")
                        Text("a( a^ e^ o^")
                    }
                    GridRow {
                        Text("ơ ư đ")
                        Text("ow uw dd")
                        Text("o7 u7 d9")
                        Text("o+ u+ dd")
                    }
                    GridRow {
                        Text("Bỏ dấu thanh")
                        Text("z"); Text("0"); Text("0")
                    }
                }.padding(.vertical, 14)
            }
            Text("Telex gọn giữ nguyên các phím w, [ và ] khi gõ riêng.").font(.callout).foregroundStyle(.secondary)
        }
        Text("Gõ Việt chèn thẳng ký tự vào ứng dụng, không tạo gạch chân khi ghép dấu. Nếu còn gạch đỏ, hãy kiểm tra tính năng soát lỗi của ứng dụng đang dùng.")
            .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        Text("Xử lý ngay trên máy. Chỉ giữ từ đang gõ trong bộ nhớ và lưu cài đặt cùng bảng gõ tắt.")
            .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }
}
