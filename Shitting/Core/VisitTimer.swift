import Foundation

/// 仅计时结束时生成。评价和尤利卡时刻是独立的记录。
public struct CompletedVisit: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let endedAt: Date
    public let duration: TimeInterval
}

/// 只在操作时更新状态，回到前台或重启后用时间戳算出本段时长。
public struct VisitTimer: Codable, Equatable, Sendable {
    public enum Phase: String, Codable, Sendable {
        case idle, running, paused, finished
    }

    public private(set) var phase: Phase = .idle
    private var accumulated: TimeInterval = 0
    private var runningSince: Date?

    public init() {}

    public func elapsed(at now: Date) -> TimeInterval {
        guard let runningSince else { return accumulated }
        return accumulated + max(0, now.timeIntervalSince(runningSince))
    }

    public mutating func start(at now: Date) {
        guard phase == .idle || phase == .finished else { return }
        accumulated = 0
        runningSince = now
        phase = .running
    }

    public mutating func pause(at now: Date) {
        guard phase == .running else { return }
        accumulated = elapsed(at: now)
        runningSince = nil
        phase = .paused
    }

    public mutating func resume(at now: Date) {
        guard phase == .paused else { return }
        runningSince = now
        phase = .running
    }

    public mutating func finish(at now: Date) {
        if phase == .running { pause(at: now) }
        guard phase == .paused else { return }
        phase = .finished
    }
}
