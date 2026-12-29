import Foundation
import Testing
@testable import ShittingCore

private let now = Date(timeIntervalSince1970: 1_800_000_000)

private func since(_ secondsAgo: Int) -> TimeSince {
    TimeSince.between(now.addingTimeInterval(-TimeInterval(secondsAgo)), and: now)
}

@Suite("距离上一次上厕所的时间")
struct TimeSinceTests {
    @Test func underOneMinuteIsJustNow() {
        let t = since(30)
        #expect(t.text == "刚刚")
        #expect(t.totalMinutes == 0)
        #expect(t.totalHours == 0)
        #expect(t.totalHoursText == "0.0 小时")
    }

    @Test func secondsFiftyNineIsStillJustNow() {
        #expect(since(59).text == "刚刚")
    }

    @Test func oneMinute() {
        let t = since(60)
        #expect(t.text == "1 分钟")
        #expect(t.days == 0)
        #expect(t.hours == 0)
        #expect(t.minutes == 1)
        #expect(t.totalMinutes == 1)
    }

    @Test func minutesOnly() {
        let t = since(23 * 60)
        #expect(t.text == "23 分钟")
        #expect(t.days == 0)
        #expect(t.hours == 0)
        #expect(t.minutes == 23)
    }

    @Test func hoursAndMinutes() {
        let t = since(5 * 3600 + 12 * 60)
        #expect(t.text == "5 小时 12 分钟")
        #expect(t.days == 0)
        #expect(t.hours == 5)
        #expect(t.minutes == 12)
    }

    @Test func wholeHourOmitsMinutes() {
        #expect(since(3600).text == "1 小时")
    }

    @Test func dayHoursMinutesAndTotalHours() {
        let t = since(24 * 3600 + 3 * 3600 + 25 * 60)
        #expect(t.days == 1)
        #expect(t.hours == 3)
        #expect(t.minutes == 25)
        #expect(t.text == "1 天 3 小时 25 分钟")
        #expect(t.totalMinutes == 1645)
        #expect(abs(t.totalHours - 27.4) < 0.000_001)
        #expect(t.totalHoursText == "27.4 小时")
    }

    @Test func exactDay() {
        let t = since(24 * 3600)
        #expect(t.text == "1 天")
        #expect(t.totalHoursText == "24.0 小时")
    }

    @Test func dayAndMinutesSkipsZeroHours() {
        #expect(since(24 * 3600 + 5 * 60).text == "1 天 5 分钟")
    }

    @Test func manyDays() {
        let t = since(12 * 86400 + 5 * 3600)
        #expect(t.days == 12)
        #expect(t.hours == 5)
        #expect(t.minutes == 0)
        #expect(t.text == "12 天 5 小时")
        #expect(t.totalHoursText == "293.0 小时")
    }

    @Test func totalHoursRoundsToOneDecimal() {
        #expect(since(90 * 60).totalHoursText == "1.5 小时")
        #expect(since(80 * 60).totalHoursText == "1.3 小时")
        #expect(since(50 * 60).totalHoursText == "0.8 小时")
    }

    @Test func hourBoundaries() {
        #expect(since(59 * 60 + 59).text == "59 分钟")
        #expect(since(23 * 3600 + 59 * 60).text == "23 小时 59 分钟")
        #expect(since(24 * 3600 - 1).text == "23 小时 59 分钟")
    }

    @Test func futureDateClampsToZero() {
        let t = TimeSince.between(now.addingTimeInterval(3600), and: now)
        #expect(t == TimeSince.between(now, and: now))
        #expect(t.text == "刚刚")
        #expect(t.totalMinutes == 0)
    }
}
