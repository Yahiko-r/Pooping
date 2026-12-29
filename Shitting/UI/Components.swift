import SwiftUI

// MARK: - 事件描述的便捷属性

extension VisitEvent: Identifiable {
    public var id: UUID {
        switch kind {
        case .toiletReview(let review): return review.id
        case .thought(let thought): return thought.id
        }
    }

    var coordinate: Coordinate? {
        switch kind {
        case .toiletReview(let review): return review.coordinate
        case .thought(let thought): return thought.coordinate
        }
    }

    var iconName: String {
        switch kind {
        case .toiletReview: return "toilet.fill"
        case .thought: return "lightbulb.fill"
        }
    }

    var title: String {
        switch kind {
        case .toiletReview(let review): return "厕所评价 · \(review.placeName)"
        case .thought(let thought):
            return "尤利卡时刻 · \(thought.mood.title)" + (thought.placeName.map { " · \($0)" } ?? "")
        }
    }
}

extension ThoughtEntry {
    var mapTitle: String {
        if let placeName { return placeName }
        guard let coordinate else { return "未附加位置" }
        return String(format: "%.5f, %.5f", coordinate.latitude, coordinate.longitude)
    }

    var event: VisitEvent { VisitEvent(date: createdAt, kind: .thought(self)) }
}

// MARK: - 厕所称号

struct ToiletRatingLabel: View {
    let rating: ToiletRating
    var compact = false

    var body: some View {
        HStack(spacing: compact ? 4 : 12) {
            Text(rating.emoji)
                .font(compact ? .subheadline : .largeTitle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(rating.title)
                    .font(compact ? .caption.weight(.semibold) : .headline)
                if !compact {
                    Text(rating.quip)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - 干净程度 / 异味程度

struct ScorePicker: View {
    let title: String
    let icon: String
    let labels: [String]
    let tint: Color
    @Binding var value: Int
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let columns = typeSize.isAccessibilitySize ? 2 : (typeSize > .xLarge ? 3 : labels.count)
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .tint(tint)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: columns), spacing: 6) {
                ForEach(labels.indices, id: \.self) { index in
                    let selected = value == index + 1
                    Button {
                        value = index + 1
                    } label: {
                        Text(labels[index])
                            .font(.footnote.weight(selected ? .bold : .medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .padding(.horizontal, 2)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(tint.opacity(selected ? 0.24 : 0.08), in: RoundedRectangle(cornerRadius: 10))
                            .overlay {
                                if selected {
                                    RoundedRectangle(cornerRadius: 10).strokeBorder(tint, lineWidth: 2)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(title)\(labels[index])")
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - 心情选择器

struct MoodPicker: View {
    @Binding var selection: Mood
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let columns = typeSize.isAccessibilitySize ? 2 : (typeSize > .xLarge ? 3 : 5)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: columns), spacing: 8) {
            ForEach(Mood.allCases) { mood in
                let isSelected = selection == mood
                Button {
                    selection = mood
                } label: {
                    VStack(spacing: 4) {
                        Text(mood.emoji)
                            .font(.title)
                        Text(mood.title)
                            .font(.caption.weight(isSelected ? .bold : .regular))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(isSelected ? Color.accentColor.opacity(0.18) : Color.clear)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(isSelected ? Color.accentColor : Color(.separator), lineWidth: isSelected ? 2 : 1)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("心情：\(mood.title)")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - 设施标签

struct AmenityChip: View {
    let amenity: ToiletAmenity
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: amenity.icon)
                    .font(.caption)
                Text(amenity.title)
                    .font(.footnote)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ? Color.accentColor.opacity(0.18) : Color(.secondarySystemBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 1.5)
            )
            .foregroundStyle(isSelected ? Color.accentColor : Color.primary)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - 地图图钉

struct ReviewPin: View {
    let score: Double
    let isShared: Bool
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 0) {
            Image(systemName: isShared ? "globe.asia.australia.fill" : "toilet.fill")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(Circle().fill(color))
                .overlay(Circle().stroke(.white, lineWidth: 2.5))
                .shadow(color: .black.opacity(0.25), radius: 3, y: 1)
                .scaleEffect(isSelected ? 1.2 : 1.0)
            Image(systemName: "triangle.fill")
                .font(.system(size: 8))
                .foregroundStyle(.white)
                .rotationEffect(.degrees(180))
                .offset(y: -3)
        }
    }

    private var color: Color {
        if isShared { return .purple }
        if score >= 4 { return .green }
        if score >= 2.5 { return .orange }
        return .red
    }
}
