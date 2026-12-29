import SwiftUI

/// 给一个厕所打分 + 在地图上钉一个点。
struct ReviewEditorView: View {
    var onSave: ((ToiletReview) -> Void)? = nil
    @Environment(ShittingStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var coordinate: Coordinate?
    @State private var placeName = ""
    @State private var cleanliness = 3
    @State private var odorLevel = 3
    @State private var comment = ""
    @State private var amenities: Set<ToiletAmenity> = []

    var body: some View {
        NavigationStack {
            Form {
                LocationPickerSection(coordinate: $coordinate, placeName: $placeName)
                ratingSection
                amenitiesSection
                commentSection
            }
            .navigationTitle("评价这个厕所")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(coordinate == nil)
                }
            }
        }
    }

    // MARK: - 评分

    private var ratingSection: some View {
        Section("蹲后感") {
            ScorePicker(
                title: "下得去脚吗？",
                icon: "sparkles",
                labels: ["yue", "有点脏", "还凑合", "挺干净", "能照脸"],
                tint: .green,
                value: $cleanliness
            )
            ScorePicker(
                title: "敢深呼吸吗？",
                icon: "wind",
                labels: ["没味儿", "一丝丝", "有点臭", "捏鼻子", "上氧气"],
                tint: .orange,
                value: $odorLevel
            )
            ToiletRatingLabel(rating: ToiletRating(cleanliness: cleanliness, odorLevel: odorLevel))
                .padding(.vertical, 6)
        }
    }

    // MARK: - 设施

    private var amenitiesSection: some View {
        Section("厕所里有什么（可选）") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 8)], spacing: 8) {
                ForEach(ToiletAmenity.allCases) { amenity in
                    AmenityChip(amenity: amenity, isSelected: amenities.contains(amenity)) {
                        if amenities.contains(amenity) {
                            amenities.remove(amenity)
                        } else {
                            amenities.insert(amenity)
                        }
                    }
                }
            }
            .padding(.vertical, 4)
        }
    }

    // MARK: - 文字评价

    private var commentSection: some View {
        Section("说两句（可选）") {
            ZStack(alignment: .topLeading) {
                if comment.isEmpty {
                    Text("例如：有纸有洗手液，香香的，但门锁是坏的……")
                        .font(.body)
                        .foregroundStyle(.tertiary)
                        .padding(.top, 8)
                        .padding(.leading, 5)
                        .allowsHitTesting(false)
                }
                TextEditor(text: $comment)
                    .frame(minHeight: 110)
            }
        }
    }

    // MARK: - 保存

    private func save() {
        guard let coordinate else { return }
        let review = ToiletReview(
            coordinate: coordinate,
            placeName: placeName,
            cleanliness: cleanliness,
            odorLevel: odorLevel,
            comment: comment,
            amenities: amenities
        )
        store.addReview(review)
        onSave?(review)
        dismiss()
    }
}
