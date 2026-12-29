import SwiftUI

// MARK: - 想法列表

struct ThoughtsView: View {
    let showOnMap: (VisitEvent) -> Void
    @Environment(ShittingStore.self) private var store
    @State private var showEditor = false
    @State private var editingLocation: ThoughtEntry?

    var body: some View {
        Group {
            if store.thoughts.isEmpty {
                ContentUnavailableView(
                    "还没有尤利卡时刻",
                    systemImage: "lightbulb",
                    description: Text("下次坐上马桶，灵光一闪就点右上角的小灯泡。")
                )
            } else {
                List {
                    ForEach(store.thoughts) { thought in
                        NavigationLink {
                            RecordDetailView(event: thought.event, showOnMap: showOnMap)
                        } label: {
                            ThoughtRow(thought: thought, lineLimit: 3)
                        }
                        .accessibilityIdentifier("thoughtRow")
                        .accessibilityHint("查看尤利卡详情")
                        .contextMenu {
                            Button { editingLocation = thought } label: {
                                Label(thought.coordinate == nil ? "添加位置" : "编辑位置", systemImage: "mappin.and.ellipse")
                            }
                        }
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                    }
                    .onDelete { offsets in
                        let ids = offsets.map { store.thoughts[$0].id }
                        ids.forEach { store.deleteThought(id: $0) }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .background(Color(.systemGroupedBackground))
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("尤利卡时刻")
        .toolbar(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showEditor = true } label: {
                    Label("尤利卡时刻", systemImage: "lightbulb")
                }
            }
        }
        .sheet(isPresented: $showEditor) {
            ThoughtEditorView()
        }
        .sheet(item: $editingLocation) { thought in
            ThoughtLocationEditor(thought: thought)
        }
    }
}

struct ThoughtRow: View {
    let thought: ThoughtEntry
    var lineLimit: Int? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(thought.mood.emoji)
                .font(.title2)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Color.accentColor.opacity(0.12)))
                .accessibilityLabel("心情：\(thought.mood.title)")
            VStack(alignment: .leading, spacing: 6) {
                Text(thought.text)
                    .font(.body)
                    .lineLimit(lineLimit)
                    .multilineTextAlignment(.leading)
                if thought.coordinate != nil {
                    Label(thought.mapTitle, systemImage: "mappin.and.ellipse")
                        .font(.footnote.weight(.medium))
                        .lineLimit(1)
                        .foregroundStyle(Color.accentColor)
                }
                HStack(spacing: 6) {
                    Text(thought.mood.title)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color.accentColor)
                    Text("·")
                        .foregroundStyle(.secondary)
                    Text(thought.createdAt, format: .dateTime.month().day().hour().minute())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.secondarySystemGroupedBackground))
        )
        .contentShape(Rectangle())
    }
}

struct ThoughtLocationEditor: View {
    @Environment(ShittingStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let thought: ThoughtEntry
    @State private var coordinate: Coordinate?
    @State private var placeName: String

    init(thought: ThoughtEntry) {
        self.thought = thought
        _coordinate = State(initialValue: thought.coordinate)
        _placeName = State(initialValue: thought.placeName ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Text("\(thought.mood.emoji)  \(thought.text)").lineLimit(3)
                LocationPickerSection(coordinate: $coordinate, placeName: $placeName)
                if thought.coordinate != nil {
                    Button("移除位置", role: .destructive) {
                        store.updateThoughtLocation(id: thought.id, coordinate: nil, placeName: nil)
                        dismiss()
                    }
                }
            }
            .navigationTitle(thought.coordinate == nil ? "添加位置" : "编辑位置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        store.updateThoughtLocation(id: thought.id, coordinate: coordinate, placeName: placeName)
                        dismiss()
                    }
                    .disabled(coordinate == nil)
                }
            }
        }
    }
}

// MARK: - 记录想法

struct ThoughtEditorView: View {
    @Environment(ShittingStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var text = ""
    @State private var mood: Mood = .calm
    @State private var attachLocation: Bool
    @State private var coordinate: Coordinate?
    @State private var placeName = ""
    private let onSave: ((ThoughtEntry) -> Void)?
    @FocusState private var isTextFocused: Bool

    init(attachLocation: Bool = false, onSave: ((ThoughtEntry) -> Void)? = nil) {
        _attachLocation = State(initialValue: attachLocation)
        self.onSave = onSave
    }

    private var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("此刻的心情") {
                    MoodPicker(selection: $mood)
                }
                Section("刚刚冒出了什么灵感？") {
                    TextEditor(text: $text)
                        .frame(minHeight: 112)
                        .focused($isTextFocused)
                        .accessibilityLabel("尤利卡时刻内容")
                }
                Section {
                    Toggle(isOn: $attachLocation) {
                        Label("附加位置", systemImage: "mappin.and.ellipse")
                    }
                    .onChange(of: attachLocation) { _, enabled in
                        isTextFocused = false
                        if !enabled {
                            coordinate = nil
                            placeName = ""
                        }
                    }
                } footer: {
                    if !attachLocation {
                        Text("开启后，这个尤利卡时刻会出现在你的地图上。")
                    }
                }
                if attachLocation {
                    LocationPickerSection(coordinate: $coordinate, placeName: $placeName)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("尤利卡时刻")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(trimmedText.isEmpty || (attachLocation && coordinate == nil))
                }
            }
            .task {
                guard !attachLocation else { return }
                // 等弹窗动画结束再聚焦键盘
                try? await Task.sleep(for: .milliseconds(350))
                if !Task.isCancelled && !attachLocation { isTextFocused = true }
            }
        }
    }

    private func save() {
        do {
            let thought = try store.addThought(
                text: text, mood: mood,
                coordinate: attachLocation ? coordinate : nil,
                placeName: attachLocation ? placeName : nil
            )
            onSave?(thought)
            dismiss()
        } catch {
            // “保存”按钮已经根据 trimmedText 禁用，正常不会走到这里
        }
    }
}
