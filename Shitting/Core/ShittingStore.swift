import Foundation
import Observation

public enum StoreError: Error, LocalizedError, Equatable, Sendable {
    case emptyThoughtText
    case reviewNotFound

    public var errorDescription: String? {
        switch self {
        case .emptyThoughtText:
            return "尤利卡时刻的内容不能为空。"
        case .reviewNotFound:
            return "找不到这条厕所评价。"
        }
    }
}

/// 计时、评价和尤利卡时刻分别记录，放在同一份本地快照中。
@MainActor
@Observable
public final class ShittingStore {
    public private(set) var timer = VisitTimer()
    public private(set) var pendingVisit: CompletedVisit?
    public private(set) var completedVisits: [CompletedVisit] = []
    /// 按时间倒序（最新的在前）
    public private(set) var reviews: [ToiletReview] = []
    /// 按时间倒序（最新的在前）
    public private(set) var thoughts: [ThoughtEntry] = []
    /// 最近一次读写本地文件失败时的提示；正常为 nil
    public private(set) var persistenceError: String?

    @ObservationIgnored public var sharingService: any ToiletSharingService
    @ObservationIgnored private let fileURL: URL?

    private struct Snapshot: Codable {
        var schemaVersion: Int
        var reviews: [ToiletReview]
        var thoughts: [ThoughtEntry]
        // 旧版快照只有评价和想法。
        var timer: VisitTimer?
        var pendingVisit: CompletedVisit?
        var completedVisits: [CompletedVisit]?
    }

    public init(fileURL: URL?, sharingService: any ToiletSharingService = UnavailableSharingService(),
                legacyTimer: VisitTimer? = nil) {
        self.fileURL = fileURL
        self.sharingService = sharingService
        timer = legacyTimer ?? VisitTimer()
        load()
    }

    /// App 实际使用的实例：数据存在 Application Support/Shitting/store.json。
    public static func live() -> ShittingStore {
        let fileManager = FileManager.default
        let directory = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("Shitting", isDirectory: true)
        var url: URL?
        if let directory {
            try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
            url = directory.appendingPathComponent("store.json")
        }
        // 旧版计时器没有结束时间，保留其状态和时长，不推算历史次数。
        let legacy = UserDefaults.standard.data(forKey: "visitTimer").flatMap {
            try? JSONDecoder().decode(VisitTimer.self, from: $0)
        }
        return ShittingStore(fileURL: url, legacyTimer: legacy)
    }

    // MARK: - 如厕计时

    public func startVisit(at now: Date = .now) {
        guard pendingVisit == nil, timer.phase == .idle || timer.phase == .finished else { return }
        timer.start(at: now)
        persist()
    }

    public func pauseVisit(at now: Date = .now) {
        guard timer.phase == .running else { return }
        timer.pause(at: now)
        persist()
    }

    public func resumeVisit(at now: Date = .now) {
        guard timer.phase == .paused else { return }
        timer.resume(at: now)
        persist()
    }

    public func finishVisit(at now: Date = .now) {
        guard timer.phase == .running || timer.phase == .paused else { return }
        timer.finish(at: now)
        // 先停表，等待用户决定的时间不计入用时。
        pendingVisit = CompletedVisit(id: UUID(), endedAt: now, duration: timer.elapsed(at: now))
        persist()
    }

    public func savePendingVisit() {
        guard let visit = pendingVisit else { return }
        pendingVisit = nil
        let index = completedVisits.firstIndex { $0.endedAt <= visit.endedAt } ?? completedVisits.endIndex
        completedVisits.insert(visit, at: index)
        persist()
    }

    public func discardPendingVisit() {
        guard pendingVisit != nil else { return }
        pendingVisit = nil
        timer = VisitTimer()
        persist()
    }

    public func deleteVisit(id: UUID) {
        guard let index = completedVisits.firstIndex(where: { $0.id == id }) else { return }
        if index == 0, timer.phase == .finished, pendingVisit == nil { timer = VisitTimer() }
        completedVisits.remove(at: index)
        persist()
    }

    public func timeSinceLast(now: Date = .now) -> TimeSince? {
        guard let last = completedVisits.first else { return nil }
        return TimeSince.between(last.endedAt, and: now)
    }

    // MARK: - 写入

    /// 新增一条厕所评价，返回保存后的评价。
    @discardableResult
    public func addReview(_ review: ToiletReview) -> ToiletReview {
        let index = reviews.firstIndex { $0.createdAt < review.createdAt } ?? reviews.endIndex
        reviews.insert(review, at: index)
        persist()
        return review
    }

    /// 新增一条想法。内容为空会抛出 `StoreError.emptyThoughtText`。
    @discardableResult
    public func addThought(
        text: String,
        mood: Mood,
        coordinate: Coordinate? = nil,
        placeName: String? = nil,
        at date: Date = .now
    ) throws -> ThoughtEntry {
        let entry = ThoughtEntry(
            createdAt: date, text: text, mood: mood, coordinate: coordinate, placeName: placeName
        )
        guard !entry.text.isEmpty else { throw StoreError.emptyThoughtText }
        let index = thoughts.firstIndex { $0.createdAt < entry.createdAt } ?? thoughts.endIndex
        thoughts.insert(entry, at: index)
        persist()
        return entry
    }

    /// 给已有想法补充或调整位置，传入 nil 坐标时一并清除地名。
    public func updateThoughtLocation(id: UUID, coordinate: Coordinate?, placeName: String?) {
        guard let index = thoughts.firstIndex(where: { $0.id == id }) else { return }
        thoughts[index].setLocation(coordinate, placeName: placeName)
        persist()
    }

    public func deleteReview(id: UUID) {
        let before = reviews.count
        reviews.removeAll { $0.id == id }
        if reviews.count != before { persist() }
    }

    public func deleteThought(id: UUID) {
        let before = thoughts.count
        thoughts.removeAll { $0.id == id }
        if thoughts.count != before { persist() }
    }

    // MARK: - 评价与尤利卡时刻

    /// 最近发布的内容，与计时历史无关。
    public var lastEvent: VisitEvent? {
        recentEvents(limit: 1).first
    }

    /// 合并后的最近事件列表，按时间倒序（时间相同优先厕所评价）。
    public func recentEvents(limit: Int = 5) -> [VisitEvent] {
        guard limit > 0 else { return [] }
        let all = reviews.map { VisitEvent(date: $0.createdAt, kind: .toiletReview($0)) }
            + thoughts.map { VisitEvent(date: $0.createdAt, kind: .thought($0)) }
        let sorted = all.sorted { lhs, rhs in
            if lhs.date != rhs.date { return lhs.date > rhs.date }
            switch (lhs.kind, rhs.kind) {
            case (.toiletReview, .thought): return true
            default: return false
            }
        }
        return Array(sorted.prefix(limit))
    }

    // MARK: - 联网分享（预留）

    /// 发布一条评价到线上。现在默认会抛出 `SharingError.notAvailable`。
    public func publishReview(id: UUID) async throws {
        guard let review = reviews.first(where: { $0.id == id }) else {
            throw StoreError.reviewNotFound
        }
        let published = try await sharingService.publish(review)
        guard let index = reviews.firstIndex(where: { $0.id == id }) else {
            throw StoreError.reviewNotFound
        }
        reviews[index] = published
        persist()
    }

    /// 拉取附近别人分享的评价。只返回结果，不写入本地“我的评价”。
    public func fetchSharedReviews(near center: Coordinate, radiusMeters: Double = 5000) async throws -> [ToiletReview] {
        try await sharingService.sharedReviews(near: center, radiusMeters: radiusMeters)
    }

    // MARK: - 持久化

    private func persist() {
        guard let fileURL else { return }
        do {
            let snapshot = Snapshot(schemaVersion: 2, reviews: reviews, thoughts: thoughts,
                                    timer: timer, pendingVisit: pendingVisit, completedVisits: completedVisits)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            let data = try encoder.encode(snapshot)
            try data.write(to: fileURL, options: .atomic)
            persistenceError = nil
        } catch {
            persistenceError = "保存失败：\(error.localizedDescription)"
        }
    }

    private func load() {
        guard let fileURL, FileManager.default.fileExists(atPath: fileURL.path) else { return }
        do {
            let data = try Data(contentsOf: fileURL)
            let snapshot = try JSONDecoder().decode(Snapshot.self, from: data)
            reviews = snapshot.reviews.sorted { $0.createdAt > $1.createdAt }
            thoughts = snapshot.thoughts.sorted { $0.createdAt > $1.createdAt }
            if let savedTimer = snapshot.timer { timer = savedTimer }
            pendingVisit = snapshot.pendingVisit
            completedVisits = (snapshot.completedVisits ?? []).sorted { $0.endedAt > $1.endedAt }
        } catch {
            reviews = []
            thoughts = []
            persistenceError = "读取本地数据失败，已从空白开始。"
        }
    }
}
