import Foundation

// MARK: - 坐标

/// 与 MapKit / CoreLocation 解耦的经纬度值类型，方便在 Core 里做单元测试。
public struct Coordinate: Codable, Hashable, Sendable {
    public var latitude: Double
    public var longitude: Double

    public init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }
}

// MARK: - 厕所评价

/// 厕所里有哪些设施 / 便利项。
public enum ToiletAmenity: String, Codable, CaseIterable, Identifiable, Sendable {
    case toiletPaper
    case soap
    case handDryer
    case hook
    case doorLock
    case seated
    case squat
    case accessible
    case babyChanging

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .toiletPaper: return "有纸巾"
        case .soap: return "有洗手液"
        case .handDryer: return "有烘手机"
        case .hook: return "有挂钩"
        case .doorLock: return "门锁完好"
        case .seated: return "坐便"
        case .squat: return "蹲便"
        case .accessible: return "无障碍"
        case .babyChanging: return "母婴台"
        }
    }

    public var icon: String {
        switch self {
        case .toiletPaper: return "scroll"
        case .soap: return "drop.fill"
        case .handDryer: return "wind"
        case .hook: return "hanger"
        case .doorLock: return "lock.fill"
        case .seated: return "toilet.fill"
        case .squat: return "figure.stand"
        case .accessible: return "figure.roll"
        case .babyChanging: return "figure.and.child.holdinghands"
        }
    }
}

/// 编辑时和查看旧记录时，都从两项原始评价得出同一个称号。
public struct ToiletRating: Equatable, Sendable {
    public let score: Double
    public let emoji: String
    public let title: String
    public let quip: String

    public init(cleanliness: Int, odorLevel: Int) {
        // 异味越轻越好。保留原来的半分档，地图图钉仍按分值着色。
        let clean = min(5, max(1, cleanliness))
        let odor = min(5, max(1, odorLevel))
        score = Double(clean + 6 - odor) / 2
        (emoji, title, quip) = switch score {
        case 1:   ("☢️", "星际禁蹲区", "向母星报告，建议封锁这颗星球。")
        case 1.5: ("🚨", "提裤就跑", "裤子可以上了飞船再系。")
        case 2:   ("🆘", "非急勿入", "膀胱说能等，我就再找找。")
        case 2.5: ("⏱️", "速蹲速撤", "这次连手机都没掏出来。")
        case 3:   ("🌍", "地球普通坑", "平平无奇，胜在出现得及时。")
        case 3.5: ("🛰️", "星际补给站", "下次路过，还在这儿停。")
        case 4:   ("📍", "值得绕路蹲", "导航，多绕两条街也行。")
        case 4.5: ("🚀", "跨星系也来", "飞船加满油，专程来一趟。")
        default:  ("🪐", "星球独占厕所", "这颗星球我买了，谁也别来。")
        }
    }
}

/// 对一个厕所的评价，带着地图上的一个点。
public struct ToiletReview: Identifiable, Codable, Equatable, Hashable, Sendable {
    public let id: UUID
    public var createdAt: Date
    public var coordinate: Coordinate
    public var placeName: String
    /// 干净程度：1（很脏）~ 5（非常干净）
    public var cleanliness: Int
    /// 异味程度：1（无异味）~ 5（异味很重），数值越大越臭
    public var odorLevel: Int
    public var comment: String
    public var amenities: Set<ToiletAmenity>
    /// 是否已经发布到线上广场（联网功能，现在恒为 false）
    public var isPublished: Bool

    public static let cleanlinessDescriptions = ["很脏", "较脏", "一般", "干净", "非常干净"]
    public static let odorDescriptions = ["无异味", "轻微异味", "一般", "异味明显", "异味很重"]
    public static let defaultPlaceName = "未命名厕所"

    public init(
        id: UUID = UUID(),
        createdAt: Date = .now,
        coordinate: Coordinate,
        placeName: String,
        cleanliness: Int,
        odorLevel: Int,
        comment: String = "",
        amenities: Set<ToiletAmenity> = [],
        isPublished: Bool = false
    ) {
        let trimmedPlace = placeName.trimmingCharacters(in: .whitespacesAndNewlines)
        self.id = id
        self.createdAt = createdAt
        self.coordinate = coordinate
        self.placeName = trimmedPlace.isEmpty ? Self.defaultPlaceName : trimmedPlace
        self.cleanliness = min(5, max(1, cleanliness))
        self.odorLevel = min(5, max(1, odorLevel))
        self.comment = comment.trimmingCharacters(in: .whitespacesAndNewlines)
        self.amenities = amenities
        self.isPublished = isPublished
    }

    public var rating: ToiletRating {
        ToiletRating(cleanliness: cleanliness, odorLevel: odorLevel)
    }

    public var score: Double { rating.score }

    public var scoreText: String {
        String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), score)
    }

    public var cleanlinessDescription: String {
        Self.cleanlinessDescriptions[cleanliness - 1]
    }

    public var odorDescription: String {
        Self.odorDescriptions[odorLevel - 1]
    }
}

// MARK: - 想法与心情

/// 上厕所时的心情，分数越高心情越好。
public enum Mood: String, Codable, CaseIterable, Identifiable, Sendable {
    case blissful
    case relaxed
    case calm
    case irritable
    case painful
    case straining
    case sweating
    case urgent
    case numb
    case ecstatic

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .blissful: return "畅快"
        case .relaxed: return "轻松"
        case .calm: return "平静"
        case .irritable: return "烦躁"
        case .painful: return "痛苦"
        case .straining: return "使劲中"
        case .sweating: return "狂冒汗"
        case .urgent: return "憋不住"
        case .numb: return "腿麻了"
        case .ecstatic: return "爽翻了"
        }
    }

    public var emoji: String {
        switch self {
        case .blissful: return "😌"
        case .relaxed: return "🙂"
        case .calm: return "😐"
        case .irritable: return "😤"
        case .painful: return "😣"
        case .straining: return "😖"
        case .sweating: return "🥵"
        case .urgent: return "😫"
        case .numb: return "🫠"
        case .ecstatic: return "🤩"
        }
    }

    public var score: Int {
        switch self {
        case .blissful, .ecstatic: return 5
        case .relaxed: return 4
        case .calm: return 3
        case .irritable, .straining, .numb: return 2
        case .painful, .sweating, .urgent: return 1
        }
    }
}

/// 上厕所时记下的一条想法。
public struct ThoughtEntry: Identifiable, Codable, Equatable, Hashable, Sendable {
    public let id: UUID
    public var createdAt: Date
    public var text: String
    public var mood: Mood
    public private(set) var coordinate: Coordinate?
    public private(set) var placeName: String?

    public init(
        id: UUID = UUID(),
        createdAt: Date = .now,
        text: String,
        mood: Mood,
        coordinate: Coordinate? = nil,
        placeName: String? = nil
    ) {
        self.id = id
        self.createdAt = createdAt
        self.text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        self.mood = mood
        setLocation(coordinate, placeName: placeName)
    }

    mutating func setLocation(_ coordinate: Coordinate?, placeName: String?) {
        self.coordinate = coordinate
        let trimmedPlace = placeName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self.placeName = coordinate == nil || trimmedPlace.isEmpty ? nil : trimmedPlace
    }
}

// MARK: - 评价和尤利卡时刻

/// 供地图和最近动态展示，不参与如厕次数统计。
public struct VisitEvent: Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        case toiletReview(ToiletReview)
        case thought(ThoughtEntry)
    }

    public let date: Date
    public let kind: Kind

    public init(date: Date, kind: Kind) {
        self.date = date
        self.kind = kind
    }
}
