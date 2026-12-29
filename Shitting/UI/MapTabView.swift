import MapKit
import SwiftUI

/// 地图只展示附带位置的记录。分享接口仅接收厕所评价。
struct MapTabView: View {
    private enum Editor: String, Identifiable {
        case review, thought
        var id: String { rawValue }
    }

    private enum Filter: String, CaseIterable {
        case all = "全部", reviews = "厕所评价", thoughts = "尤利卡时刻"

        func includes(_ item: VisitEvent) -> Bool {
            switch item.kind {
            case .toiletReview: return self != .thoughts
            case .thought: return self != .reviews
            }
        }
    }

    @Environment(ShittingStore.self) private var store
    @Binding var mapRequest: VisitEvent?
    @State private var cameraPosition: MapCameraPosition = .userLocation(fallback: .automatic)
    @State private var selectedID: UUID?
    @State private var filter = Filter.all
    @State private var editor: Editor?
    @State private var sharedReviews: [ToiletReview] = []
    @State private var isShowingShared = false
    @State private var alertMessage: String?
    @State private var location = LocationProvider()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                mapArea
                if let failure = location.failureText {
                    Label(failure, systemImage: "location.slash")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(8)
                }
                recordPanel
            }
            .navigationTitle("我的地图")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { toggleShared() } label: {
                        Label(isShowingShared ? "只看我的" : "他人分享",
                              systemImage: isShowingShared ? "person.fill" : "globe")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button { editor = .review } label: {
                            Label("评价厕所", systemImage: "toilet")
                        }
                        Button { editor = .thought } label: {
                            Label("尤利卡时刻", systemImage: "lightbulb")
                        }
                    } label: {
                        Label("添加记录", systemImage: "plus")
                    }
                }
            }
            .sheet(item: $editor) { editor in
                switch editor {
                case .review:
                    ReviewEditorView { review in select(review) }
                case .thought:
                    ThoughtEditorView(attachLocation: true) { thought in
                        select(thought.event)
                    }
                }
            }
            .alert("提示", isPresented: alertBinding) {
                Button("知道了", role: .cancel) { alertMessage = nil }
            } message: {
                Text(alertMessage ?? "")
            }
            .onAppear {
                location.requestLocation()
                // 想法的位置可能已在另一个标签页更改或移除。
                if mapRequest == nil, selectedID != nil, selectedReview == nil {
                    if let selectedThought {
                        select(selectedThought.event)
                    } else {
                        selectedID = nil
                    }
                }
            }
            .onChange(of: mapRequest, initial: true) { _, request in
                guard let request else { return }
                select(request)
                mapRequest = nil
            }
        }
    }

    private var alertBinding: Binding<Bool> {
        Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )
    }

    // MARK: - 地图

    private var mapArea: some View {
        Map(position: $cameraPosition) {
            UserAnnotation()
            if filter != .thoughts {
                ForEach(store.reviews) { review in
                    reviewPin(review, shared: false)
                }
                if isShowingShared {
                    ForEach(sharedReviews) { review in
                        reviewPin(review, shared: true)
                    }
                }
            }
            if filter != .reviews {
                ForEach(store.thoughts) { thought in
                    if let coordinate = thought.coordinate {
                        // 与上方的厕所图钉分开，方便点到同一地点的两种记录。
                        Annotation(thought.mapTitle, coordinate: coordinate.clCoordinate, anchor: .top) {
                            Button { select(thought.event) } label: {
                                Text(thought.mood.emoji)
                                    .font(.title3)
                                    .frame(width: 36, height: 36)
                                    .background(.white, in: Circle())
                                    .overlay(Circle().stroke(Color.accentColor, lineWidth: 2))
                                    .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
                                    .scaleEffect(selectedID == thought.id ? 1.15 : 1)
                                    .padding(.top, 4)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("尤利卡时刻，\(thought.mood.title)，\(thought.mapTitle)")
                        }
                        .annotationTitles(.hidden)
                    }
                }
            }
        }
        .mapControls {
            MapUserLocationButton()
            MapCompass()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func reviewPin(_ review: ToiletReview, shared: Bool) -> some MapContent {
        Annotation(review.placeName, coordinate: review.clCoordinate, anchor: .bottom) {
            Button { select(review) } label: {
                ReviewPin(score: review.score, isShared: shared, isSelected: selectedID == review.id)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("厕所评价，\(review.placeName)，\(review.rating.title)")
        }
        .annotationTitles(.hidden)
    }

    // MARK: - 记录与详情

    private var recordPanel: some View {
        VStack(spacing: 0) {
            if let review = selectedReview {
                ScrollView { reviewCard(review) }
            } else if let thought = selectedThought {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label(thought.mapTitle, systemImage: "mappin.and.ellipse")
                                .font(.headline)
                            Spacer()
                            closeButton
                        }
                        HStack {
                            Text("\(thought.mood.emoji) \(thought.mood.title)")
                            Text(thought.createdAt, format: .dateTime.year().month().day().hour().minute())
                                .foregroundStyle(.secondary)
                        }
                        .font(.subheadline)
                        Text(thought.text)
                            .textSelection(.enabled)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                }
            } else {
                Picker("地图记录", selection: $filter) {
                    ForEach(Filter.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.top, 10)
                recordList
            }
        }
        .frame(maxHeight: 264)
        .background(Color(.systemGroupedBackground))
    }

    private var closeButton: some View {
        Button { selectedID = nil } label: {
            Image(systemName: "xmark.circle.fill")
                .font(.title2)
                .foregroundStyle(.secondary)
                .frame(minWidth: 36, minHeight: 36)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("返回记录列表")
    }

    private var selectedReview: ToiletReview? {
        guard let selectedID else { return nil }
        return store.reviews.first { $0.id == selectedID }
            ?? (isShowingShared ? sharedReviews.first { $0.id == selectedID } : nil)
    }

    private var selectedThought: ThoughtEntry? {
        guard let selectedID else { return nil }
        return store.thoughts.first { $0.id == selectedID && $0.coordinate != nil }
    }

    private func reviewCard(_ review: ToiletReview) -> some View {
        let isMine = store.reviews.contains { $0.id == review.id }
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(review.placeName)
                        .font(.headline)
                    Text(review.createdAt, format: .dateTime.year().month().day().hour().minute())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                closeButton
            }

            ToiletRatingLabel(rating: review.rating)

            HStack(spacing: 12) {
                Label("干净：\(review.cleanlinessDescription)", systemImage: "sparkles")
                Label("异味：\(review.odorDescription)", systemImage: "wind")
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            if !review.comment.isEmpty {
                Text(review.comment)
                    .font(.subheadline)
            }

            if !review.amenities.isEmpty {
                Text(review.amenities.sorted { $0.title < $1.title }.map(\.title).joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack {
                if isMine {
                    if review.isPublished {
                        Label("已发布", systemImage: "checkmark.seal.fill")
                            .font(.caption)
                            .foregroundStyle(.green)
                    } else {
                        Button {
                            publish(review)
                        } label: {
                            Label("发布到广场（即将推出）", systemImage: "paperplane")
                        }
                        .font(.caption.weight(.medium))
                    }
                } else {
                    Label("他人分享", systemImage: "globe")
                        .font(.caption)
                        .foregroundStyle(.purple)
                }
                Spacer()
                if isMine {
                    Button(role: .destructive) {
                        store.deleteReview(id: review.id)
                        selectedID = nil
                    } label: {
                        Image(systemName: "trash")
                    }
                    .font(.caption)
                }
            }
        }
        .padding()
    }

    @ViewBuilder
    private var recordList: some View {
        let items = store.recentEvents(limit: .max).filter { $0.coordinate != nil && filter.includes($0) }
        if items.isEmpty {
            ContentUnavailableView(
                filter == .thoughts ? "还没有带位置的尤利卡时刻" : filter == .reviews ? "还没有厕所评价" : "还没有地图记录",
                systemImage: "mappin.slash",
                description: Text("点右上角的 + 添加评价或带位置的尤利卡时刻。")
            )
            .frame(maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(items) { item in
                        Button { select(item) } label: {
                            switch item.kind {
                            case .toiletReview(let review):
                                ReviewRow(review: review)
                            case .thought(let thought):
                                ThoughtRow(thought: thought, lineLimit: 2)
                            }
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button(role: .destructive) {
                                switch item.kind {
                                case .toiletReview: store.deleteReview(id: item.id)
                                case .thought: store.deleteThought(id: item.id)
                                }
                            } label: {
                                Label("删除", systemImage: "trash")
                            }
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 10)
            }
        }
    }

    // MARK: - 操作

    private func select(_ review: ToiletReview) {
        select(VisitEvent(date: review.createdAt, kind: .toiletReview(review)))
    }

    private func select(_ event: VisitEvent) {
        guard let coordinate = event.coordinate else { return }
        if !filter.includes(event) { filter = .all }
        selectedID = event.id
        withAnimation {
            cameraPosition = .region(MKCoordinateRegion(
                center: coordinate.clCoordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.008, longitudeDelta: 0.008)
            ))
        }
    }

    /// “他人分享”：现在会提示即将推出；未来接入 `ToiletSharingService` 后即可显示别人分享的评价。
    private func toggleShared() {
        if isShowingShared {
            isShowingShared = false
            return
        }
        let center = location.coordinate
            ?? store.reviews.first?.coordinate
            ?? Coordinate(latitude: 39.9042, longitude: 116.4074)
        Task { @MainActor in
            do {
                let fetched = try await store.fetchSharedReviews(near: center, radiusMeters: 5000)
                sharedReviews = fetched
                isShowingShared = true
                if fetched.isEmpty {
                    alertMessage = "附近暂时没有其他人分享的厕所评价。"
                }
            } catch {
                alertMessage = error.localizedDescription
            }
        }
    }

    private func publish(_ review: ToiletReview) {
        Task { @MainActor in
            do {
                try await store.publishReview(id: review.id)
            } catch {
                alertMessage = error.localizedDescription
            }
        }
    }
}

// MARK: - 列表行

struct ReviewRow: View {
    let review: ToiletReview

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(review.placeName)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Spacer()
                ToiletRatingLabel(rating: review.rating, compact: true)
                    .layoutPriority(1)
            }
            HStack(spacing: 12) {
                Label(review.cleanlinessDescription, systemImage: "sparkles")
                Label(review.odorDescription, systemImage: "wind")
                Spacer()
                Text(review.createdAt, format: .dateTime.month().day().hour().minute())
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            if !review.comment.isEmpty {
                Text(review.comment)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.secondarySystemGroupedBackground))
        )
        .contentShape(Rectangle())
    }
}
