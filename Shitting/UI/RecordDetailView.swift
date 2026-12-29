import SwiftUI

struct ReviewHistoryView: View {
    let showOnMap: (VisitEvent) -> Void
    @Environment(ShittingStore.self) private var store
    @State private var showEditor = false

    var body: some View {
        List(store.reviews) { review in
            NavigationLink {
                RecordDetailView(event: VisitEvent(date: review.createdAt, kind: .toiletReview(review)),
                                 showOnMap: showOnMap)
            } label: {
                ReviewRow(review: review)
            }
            .accessibilityIdentifier("reviewRow")
            .accessibilityHint("查看评价详情")
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Color(.systemGroupedBackground))
        .overlay {
            if store.reviews.isEmpty {
                ContentUnavailableView("还没有厕所评价", systemImage: "toilet",
                                       description: Text("点右上角的 +，记下第一篇蹲后感。"))
            }
        }
        .navigationTitle("厕所评价")
        .toolbar(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showEditor = true } label: {
                    Label("评价厕所", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showEditor) { ReviewEditorView() }
    }
}

/// 从统计卡、最近动态和尤利卡页进入同一份详情，按 ID 读取最新位置。
struct RecordDetailView: View {
    let event: VisitEvent
    let showOnMap: (VisitEvent) -> Void
    @Environment(ShittingStore.self) private var store
    @State private var editingLocation: ThoughtEntry?

    var body: some View {
        Group {
            switch event.kind {
            case .toiletReview(let original):
                if let review = store.reviews.first(where: { $0.id == original.id }) {
                    reviewDetails(review)
                        .navigationTitle("评价详情")
                } else {
                    missingRecord
                }
            case .thought(let original):
                if let thought = store.thoughts.first(where: { $0.id == original.id }) {
                    thoughtDetails(thought)
                        .navigationTitle("尤利卡详情")
                } else {
                    missingRecord
                }
            }
        }
        .toolbar(.visible, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editingLocation) { thought in
            ThoughtLocationEditor(thought: thought)
        }
    }

    private var missingRecord: some View {
        ContentUnavailableView("这条记录已删除", systemImage: "doc.questionmark")
    }

    private func reviewDetails(_ review: ToiletReview) -> some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(review.placeName).font(.title2.bold()).textSelection(.enabled)
                    timestamp(review.createdAt)
                }
                .padding(.vertical, 6)
                mapButton(VisitEvent(date: review.createdAt, kind: .toiletReview(review)))
            }
            Section("这坑的称号") {
                ToiletRatingLabel(rating: review.rating)
                    .padding(.vertical, 4)
                LabeledContent("干净程度", value: review.cleanlinessDescription)
                LabeledContent("异味程度", value: review.odorDescription)
            }
            if !review.amenities.isEmpty {
                Section("设施") {
                    ForEach(ToiletAmenity.allCases.filter { review.amenities.contains($0) }) { amenity in
                        Label(amenity.title, systemImage: amenity.icon)
                    }
                }
            }
            if !review.comment.isEmpty {
                Section("我的评语") {
                    Text(review.comment).textSelection(.enabled)
                }
            }
        }
    }

    private func thoughtDetails(_ thought: ThoughtEntry) -> some View {
        List {
            Section {
                HStack(spacing: 12) {
                    Text(thought.mood.emoji).font(.largeTitle)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(thought.mood.title).font(.headline)
                        timestamp(thought.createdAt)
                    }
                }
                .padding(.vertical, 4)
                Text(thought.text)
                    .lineSpacing(5)
                    .textSelection(.enabled)
                    .padding(.vertical, 8)
            }
            Section("位置") {
                if thought.coordinate != nil {
                    Label(thought.mapTitle, systemImage: "mappin.and.ellipse")
                    mapButton(thought.event)
                }
                Button { editingLocation = thought } label: {
                    Label(thought.coordinate == nil ? "添加位置" : "编辑位置", systemImage: "pencil")
                }
            }
        }
    }

    private func mapButton(_ item: VisitEvent) -> some View {
        Button { showOnMap(item) } label: {
            Label("在地图上查看", systemImage: "map")
        }
    }

    private func timestamp(_ date: Date) -> some View {
        Text(date, format: .dateTime.year().month().day().hour().minute())
            .font(.subheadline)
            .foregroundStyle(.secondary)
    }
}
