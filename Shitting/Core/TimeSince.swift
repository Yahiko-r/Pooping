import Foundation

/// 距离上一次上厕所经过了多久，拆成 天 / 小时 / 分钟 以及总小时数。
public struct TimeSince: Equatable, Sendable {
    public let days: Int
    public let hours: Int
    public let minutes: Int
    /// 向下取整后的总分钟数（不足 1 分钟为 0）
    public let totalMinutes: Int

    /// 计算 `last` 到 `now` 之间的间隔；如果 `last` 晚于 `now`（例如系统时间被调过），按 0 处理。
    public static func between(_ last: Date, and now: Date) -> TimeSince {
        let seconds = max(0, now.timeIntervalSince(last))
        let totalMinutes = Int(seconds / 60)
        let days = totalMinutes / (24 * 60)
        let hours = (totalMinutes % (24 * 60)) / 60
        let minutes = totalMinutes % 60
        return TimeSince(days: days, hours: hours, minutes: minutes, totalMinutes: totalMinutes)
    }

    /// 总小时数，保留一位小数（例如 1 天 3 小时 25 分 → 27.4）。
    public var totalHours: Double {
        (Double(totalMinutes) / 60 * 10).rounded() / 10
    }

    /// 例如 “1 天 3 小时 25 分钟”、“5 小时”、“23 分钟”、“刚刚”。
    public var text: String {
        guard totalMinutes > 0 else { return "刚刚" }
        var parts: [String] = []
        if days > 0 { parts.append("\(days) 天") }
        if hours > 0 { parts.append("\(hours) 小时") }
        if minutes > 0 { parts.append("\(minutes) 分钟") }
        return parts.joined(separator: " ")
    }

    /// 例如 “27.4 小时”。
    public var totalHoursText: String {
        String(format: "%.1f 小时", locale: Locale(identifier: "en_US_POSIX"), totalHours)
    }
}
